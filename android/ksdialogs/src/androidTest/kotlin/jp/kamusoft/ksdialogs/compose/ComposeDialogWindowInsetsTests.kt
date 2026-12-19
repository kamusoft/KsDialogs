package jp.kamusoft.ksdialogs.compose

import android.app.Activity
import android.os.Build
import android.view.View
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.imeAnimationSource
import androidx.compose.foundation.layout.imeAnimationTarget
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.systemBars
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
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
import jp.kamusoft.ksdialogs.compose.support.KeyboardObservation
import jp.kamusoft.ksdialogs.compose.support.ObserveHostView
import jp.kamusoft.ksdialogs.compose.support.PRESENTATION_TIMEOUT_MILLIS
import jp.kamusoft.ksdialogs.compose.support.ReadableKeyboard
import jp.kamusoft.ksdialogs.compose.support.awaitPresented
import jp.kamusoft.ksdialogs.compose.support.onMain
import jp.kamusoft.ksdialogs.compose.support.rectInWindowLayout
import jp.kamusoft.ksdialogs.support.InstrumentedStateSettling
import jp.kamusoft.ksdialogs.support.StateHistory
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.atomic.AtomicReference

/**
 * 宣言的 UI の中身が `WindowInsets` で読む値を確かめる。
 *
 * - システムバーの幅: 従来 View 系の中身に届く値と同じ意味 (ウィンドウ全体に対するバーの幅) になる
 * - キーボードの高さ: OS のバージョンによらず届き、届いても器の置き場は変わらない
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

    @Test
    fun 中身の_composable_から読めるキーボードの高さは出している間だけ届く() = runBlocking {
        withKeyboardDialog(DialogLayoutArea.VISIBLE_AREA) { dialog ->
            dialog.keyboard.assertSettled(shown = false, "キーボードを出す前")
            dialog.keyboard.requestShow()
            dialog.keyboard.assertSettled(shown = true, "キーボードを出した後")
            dialog.keyboard.requestHide()
            dialog.keyboard.assertSettled(shown = false, "キーボードを引っ込めた後")
        }
    }

    @Test
    fun キーボードを出しているダイアログの上に重ねた中身にも高さが届く() = runBlocking {
        withKeyboardDialog(DialogLayoutArea.VISIBLE_AREA) { lower ->
            lower.keyboard.requestShow()
            lower.keyboard.assertSettled(shown = true, "下のダイアログでキーボードを出した後")

            // Android 10 以下では、キーボードが出たまま宛先だけが上のダイアログへ移り、
            // 上のウィンドウの見えている範囲が一度も変わらないことがある
            withKeyboardDialog(DialogLayoutArea.VISIBLE_AREA, focusesOnOpen = true) { upper ->
                upper.keyboard.requestShow()
                upper.keyboard.assertSettled(shown = true, "キーボードを出しているダイアログの上に重ねた後")
            }
        }
    }

    @Test
    fun キーボードの出入りで器の置き場は変わらず入力欄は見えている() = runBlocking {
        for (layoutArea in listOf(DialogLayoutArea.VISIBLE_AREA, DialogLayoutArea.WINDOW)) {
            withKeyboardDialog(layoutArea) { dialog ->
                val before = dialog.contentRectInWindow()
                val fieldBottomBefore = dialog.keyboard.fieldRectOnScreen().bottom

                dialog.keyboard.requestShow()
                // 置き場は、高さが中身に配り終わってから比べる
                dialog.keyboard.assertSettled(shown = true, "$layoutArea: キーボードを出した後")
                val visible = dialog.keyboard.visibleFrame()
                val field = dialog.keyboard.fieldRectOnScreen()
                assertTrue(
                    "$layoutArea: 前提: 入力欄がもともとキーボードに隠れない位置にある ($fieldBottomBefore / $visible)",
                    fieldBottomBefore > visible.bottom,
                )
                assertEquals("$layoutArea: キーボードを出すと器の置き場が変わる", before, dialog.contentRectInWindow())
                assertTrue(
                    "$layoutArea: 入力欄の上端が見えている範囲に入らない ($field / $visible)",
                    field.top >= visible.top && field.top < visible.bottom,
                )

                dialog.keyboard.requestHide()
                dialog.keyboard.assertSettled(shown = false, "$layoutArea: キーボードを引っ込めた後")
                assertEquals("$layoutArea: 引っ込めた後に器の置き場が戻らない", before, dialog.contentRectInWindow())
            }
        }
    }

    /**
     * 一番下に入力欄を持つ中身を、基準領域の下端に付けて1枚出し、[verify] のあとに閉じる。
     *
     * 入力欄は、フォーカスとキーボードの要求をテストから起こせるよう従来 View の部品を使う。
     *
     * @param focusesOnOpen 中身が組み立てられた時点で入力欄にフォーカスし、キーボードを求めるか
     */
    @OptIn(ExperimentalLayoutApi::class)
    private suspend fun withKeyboardDialog(
        layoutArea: DialogLayoutArea,
        focusesOnOpen: Boolean = false,
        verify: suspend (KeyboardDialog) -> Unit,
    ) = coroutineScope {
        val notifier = CompletableDeferred<DialogNotifier<Boolean>>()
        val inputField = CompletableDeferred<EditText>()
        val observation = ComposeContentObservation()
        val readableKeyboard = AtomicReference(ReadableKeyboard(height = -1, animationStart = -1, animationEnd = -1))
        val showTask = async {
            Dialog.instance.showCompose(ComposeInlineTestDialogViewModel()) { _, supplied ->
                KsDialogAttributes(
                    options = DialogOptions(layoutArea = layoutArea),
                    placement = DialogPlacement(verticalAlignment = DialogAlignment.END),
                )
                ObserveHostView(observation)
                CaptureNotifier(supplied, notifier)
                val density = LocalDensity.current
                val keyboard = ReadableKeyboard(
                    height = WindowInsets.ime.getBottom(density),
                    animationStart = WindowInsets.imeAnimationSource.getBottom(density),
                    animationEnd = WindowInsets.imeAnimationTarget.getBottom(density),
                )
                SideEffect { readableKeyboard.set(keyboard) }
                val screen = LocalConfiguration.current
                Box(Modifier.size((minOf(screen.screenWidthDp, screen.screenHeightDp) / 2).dp)) {
                    AndroidView(
                        factory = { context ->
                            EditText(context).apply {
                                imeOptions = KeyboardObservation.INLINE_INPUT_OPTIONS
                                if (focusesOnOpen) {
                                    post {
                                        requestFocus()
                                        context.getSystemService(InputMethodManager::class.java)
                                            .showSoftInput(this, 0)
                                    }
                                }
                                inputField.complete(this)
                            }
                        },
                        modifier = Modifier.fillMaxWidth().height(48.dp).align(Alignment.BottomCenter),
                    )
                }
            }
        }
        observation.firstDrawnRect.awaitPresented()
        val dialog = KeyboardDialog(
            keyboard = KeyboardObservation(inputField.awaitPresented(), readableKeyboard::get),
            contentView = observation.contentView.get(),
        )
        try {
            verify(dialog)
        } finally {
            // 途中で落ちた回も、キーボードとウィンドウを次のテストへ残さない
            dialog.keyboard.requestHide()
            notifier.awaitPresented().complete(true)
            withTimeout(PRESENTATION_TIMEOUT_MILLIS) { showTask.await() }
        }
    }

    /** キーボードの出入りを確かめる1枚。 */
    private class KeyboardDialog(val keyboard: KeyboardObservation, private val contentView: View) {

        /** 中身の外形 (ウィンドウの中の位置)。 */
        fun contentRectInWindow() = onMain { contentView.rectInWindowLayout() }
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
