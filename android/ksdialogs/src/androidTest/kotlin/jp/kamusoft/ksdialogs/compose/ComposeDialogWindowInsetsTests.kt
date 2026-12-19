package jp.kamusoft.ksdialogs.compose

import android.app.Activity
import android.os.Build
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBars
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.rules.ActivityScenarioRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import jp.kamusoft.ksdialogs.Dialog
import jp.kamusoft.ksdialogs.DialogAlignment
import jp.kamusoft.ksdialogs.DialogLayoutArea
import jp.kamusoft.ksdialogs.DialogNotifier
import jp.kamusoft.ksdialogs.DialogOptions
import jp.kamusoft.ksdialogs.DialogPlacement
import jp.kamusoft.ksdialogs.compose.support.CaptureNotifier
import jp.kamusoft.ksdialogs.compose.support.ComposeContentObservation
import jp.kamusoft.ksdialogs.compose.support.ComposeDialogTestActivity
import jp.kamusoft.ksdialogs.compose.support.ComposeInlineTestDialogViewModel
import jp.kamusoft.ksdialogs.compose.support.ObserveHostView
import jp.kamusoft.ksdialogs.compose.support.PRESENTATION_TIMEOUT_MILLIS
import jp.kamusoft.ksdialogs.compose.support.awaitPresented
import jp.kamusoft.ksdialogs.support.InstrumentedStateSettling
import jp.kamusoft.ksdialogs.support.StateHistory
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.atomic.AtomicReference

/**
 * 宣言的 UI の中身から `WindowInsets` で読めるシステムバーの幅が、従来 View 系の中身に届く値と
 * 同じ意味 (ウィンドウ全体に対するバーの幅) になることを確かめる。
 *
 * 提示は公開 API だけを使い、実際のダイアログのウィンドウを出す経路で行う。
 */
@RunWith(AndroidJUnit4::class)
class ComposeDialogWindowInsetsTests {

    @get:Rule
    val activityRule: ActivityScenarioRule<ComposeDialogTestActivity> =
        ActivityScenarioRule(ComposeDialogTestActivity::class.java)

    @Test
    fun 中身の_composable_から読めるシステムバーの幅は置き場所によらずウィンドウ全体の値になる() = runBlocking {
        val expected = AtomicReference<BarHeights>()
        activityRule.scenario.onActivity { activity -> expected.set(barHeights(activity)) }
        assertTrue(
            "提示先の画面で上下のシステムバーが観測できていない (${expected.get()})",
            expected.get().top > 0 && expected.get().bottom > 0,
        )

        assertReadableBars(DialogLayoutArea.VISIBLE_AREA, DialogAlignment.CENTER, expected.get())
        assertReadableBars(DialogLayoutArea.WINDOW, DialogAlignment.CENTER, expected.get())
        assertReadableBars(DialogLayoutArea.WINDOW, DialogAlignment.END, expected.get())
    }

    /** 指定した置き場所で1枚出し、中身から読める上下のバーの幅が [expected] に落ち着くことを確かめて閉じる。 */
    private suspend fun assertReadableBars(
        layoutArea: DialogLayoutArea,
        verticalAlignment: DialogAlignment,
        expected: BarHeights,
    ) {
        val position = "$layoutArea / $verticalAlignment"
        val notifier = CompletableDeferred<DialogNotifier<Boolean>>()
        val observation = ComposeContentObservation()
        val readable = AtomicReference<BarHeights>()

        coroutineScope {
            val showTask = async {
                Dialog.instance.showCompose(ComposeInlineTestDialogViewModel()) { _, supplied ->
                    KsDialogAttributes(
                        options = DialogOptions(layoutArea = layoutArea),
                        placement = DialogPlacement(verticalAlignment = verticalAlignment),
                    )
                    ObserveHostView(observation)
                    CaptureNotifier(supplied, notifier)
                    val density = LocalDensity.current
                    val bars = WindowInsets.systemBars.let { BarHeights(it.getTop(density), it.getBottom(density)) }
                    SideEffect { readable.set(bars) }
                    val screen = LocalConfiguration.current
                    Box(Modifier.size((minOf(screen.screenWidthDp, screen.screenHeightDp) / CONTENT_SIZE_DIVISOR).dp))
                }
            }
            val contentRect = observation.firstDrawnRect.awaitPresented()
            val history = StateHistory()
            val settled = InstrumentedStateSettling.awaitSettled(PRESENTATION_TIMEOUT_MILLIS) {
                history.recordChange("${readable.get()}")
                readable.get() == expected
            }
            notifier.awaitPresented().complete(true)
            withTimeout(PRESENTATION_TIMEOUT_MILLIS) { showTask.await() }

            // 中身はどの置き場所でも上のバーと重ならない。重なりが届く作りなら上は 0 になる
            assertTrue("$position: 前提: 中身が上のバーと重なっている ($contentRect)", contentRect.top >= expected.top)
            assertTrue(
                "$position: 中身から読めるシステムバーの幅がウィンドウ全体の値 $expected にならない\n" +
                    "観測履歴 (数値は観測開始からの経過ミリ秒):\n${history.format()}",
                settled,
            )
        }
    }

    /** 提示先の画面に重なる上下のシステムバーの幅。 */
    private fun barHeights(activity: Activity): BarHeights {
        val windowInsets = requireNotNull(activity.window.decorView.rootWindowInsets)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            windowInsets.getInsets(android.view.WindowInsets.Type.systemBars()).let { BarHeights(it.top, it.bottom) }
        } else {
            @Suppress("DEPRECATION")
            BarHeights(windowInsets.systemWindowInsetTop, windowInsets.systemWindowInsetBottom)
        }
    }

    /** 上下のシステムバーの幅 (px)。 */
    private data class BarHeights(val top: Int, val bottom: Int)

    private companion object {
        /** 中央に置いた中身がバーと重ならないよう、画面の短辺をこの数で割った大きさにする。 */
        const val CONTENT_SIZE_DIVISOR = 3
    }
}
