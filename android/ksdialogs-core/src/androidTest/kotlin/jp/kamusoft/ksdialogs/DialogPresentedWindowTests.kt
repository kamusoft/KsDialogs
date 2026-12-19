package jp.kamusoft.ksdialogs

import android.app.Activity
import android.graphics.Rect
import android.os.Build
import android.util.DisplayMetrics
import android.view.View
import android.view.WindowInsets
import android.widget.TextView
import androidx.test.ext.junit.rules.ActivityScenarioRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import jp.kamusoft.ksdialogs.support.DialogLayoutTestActivity
import jp.kamusoft.ksdialogs.support.FixedContentSizeView
import jp.kamusoft.ksdialogs.support.InstrumentedStateSettling
import jp.kamusoft.ksdialogs.support.StateHistory
import jp.kamusoft.ksdialogs.support.SystemBarsObservation.readOnMain
import jp.kamusoft.ksdialogs.support.attach
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * 提示したダイアログのウィンドウが、契約どおりの基準領域を持つことを確かめる。
 *
 * 共通ケース表の検証は画面条件を入力として与えるため、実際のウィンドウに割り当てられた範囲までは見ていない。
 * 基準領域 `window` が画面全体を指し、システム領域が insets として届くことは、
 * 実際に提示したウィンドウでしか確かめられない。
 */
@RunWith(AndroidJUnit4::class)
class DialogPresentedWindowTests {

    @get:Rule
    val activityRule: ActivityScenarioRule<DialogLayoutTestActivity> =
        ActivityScenarioRule(DialogLayoutTestActivity::class.java)

    @Test
    fun 基準領域は画面全体になる() {
        val display = displayBounds()
        val container = presentContainer()
        val host = awaitLaidOutLayoutHost(container)

        val location = IntArray(2)
        val size = AtomicReference<Rect>()
        activityRule.scenario.onActivity {
            host.getLocationOnScreen(location)
            size.set(Rect(0, 0, host.width, host.height))
        }
        dismiss(container)

        assertEquals("ウィンドウの左上が画面の左上と一致しない", 0, location[0])
        assertEquals("ウィンドウの左上が画面の左上と一致しない", 0, location[1])
        assertEquals("ウィンドウの幅が画面全体でない", display.width(), size.get().width())
        assertEquals("ウィンドウの高さが画面全体でない", display.height(), size.get().height())
    }

    @Test
    fun システム領域は_insets_として届く() {
        val expected = AtomicReference(0)
        activityRule.scenario.onActivity { activity ->
            expected.set(systemBarsTop(activity))
        }
        val container = presentContainer()
        awaitLaidOutLayoutHost(container)

        val actual = AtomicReference(-1)
        activityRule.scenario.onActivity {
            val windowInsets = requireNotNull(container.window).decorView.rootWindowInsets
            actual.set(topInset(requireNotNull(windowInsets)))
        }
        dismiss(container)

        assertTrue("提示先の画面でシステム領域が観測できていない", expected.get() > 0)
        assertEquals("ダイアログ側に届くシステム領域が提示先と食い違う", expected.get(), actual.get())
    }

    @Test
    fun 可視領域基準の上寄せはシステム領域と余白の分だけ下がる() {
        val statusBarTop = AtomicReference(0)
        val density = AtomicReference(1f)
        activityRule.scenario.onActivity { activity ->
            statusBarTop.set(systemBarsTop(activity))
            density.set(activity.resources.displayMetrics.density)
        }

        // 基準領域と余白は既定値 (可視領域・全辺 0) のまま、上寄せだけを添付する
        val container = presentContainer(
            DialogPlacement(verticalAlignment = DialogAlignment.START),
        )
        awaitLaidOutLayoutHost(container)
        val contentTop = AtomicReference(-1)
        activityRule.scenario.onActivity {
            val location = IntArray(2)
            container.contentView.getLocationOnScreen(location)
            contentTop.set(location[1])
        }
        dismiss(container)

        // 可視領域 (システム領域の内側) の上端から、余白の分だけ下がった位置になる (既定の余白は 0)
        val expected = statusBarTop.get() +
            (DEFAULT_MARGIN_DP * density.get()).roundToInt()
        assertTrue("提示先の画面でシステム領域が観測できていない", statusBarTop.get() > 0)
        assertTrue(
            "システム領域と余白が位置に反映されていない (期待 $expected 実測 ${contentTop.get()})",
            abs(contentTop.get() - expected) <= POSITION_TOLERANCE_PIXELS,
        )
    }

    /**
     * 中身の View に届くのは、中身の矩形とシステムバーの重なりではなく、ウィンドウ全体に対するバーの幅になる。
     *
     * 中央に置いた中身は上下どちらのバーとも重ならず、下端に付けた中身は上のバーと重ならない。
     * それでも届く値が上下ともウィンドウ全体の値であることを見る。
     */
    @Test
    fun 中身の_View_に届くシステムバーの幅は置き場所によらずウィンドウ全体の値になる() = runBlocking<Unit> {
        val expected = AtomicReference<BarHeights>()
        activityRule.scenario.onActivity { activity ->
            expected.set(barHeights(requireNotNull(activity.window.decorView.rootWindowInsets)))
        }
        assertTrue(
            "提示先の画面で上下のシステムバーが観測できていない (${expected.get()})",
            expected.get().top > 0 && expected.get().bottom > 0,
        )
        val contentSize = displayBounds().let { minOf(it.width(), it.height()) / CONTENT_SIZE_DIVISOR }

        for ((layoutArea, verticalAlignment) in CONTENT_INSETS_POSITIONS) {
            val position = "$layoutArea / $verticalAlignment"
            val delivered = AtomicReference<BarHeights>()
            val container = presentContainer(
                placement = DialogPlacement(verticalAlignment = verticalAlignment),
                options = DialogOptions(layoutArea = layoutArea),
            ) { activity ->
                FixedContentSizeView(activity, contentSize, contentSize).apply {
                    setOnApplyWindowInsetsListener { _, windowInsets ->
                        delivered.set(barHeights(windowInsets))
                        windowInsets
                    }
                }
            }
            val host = awaitLaidOutLayoutHost(container)
            val history = StateHistory()
            val settled = InstrumentedStateSettling.awaitSettled(INSETS_TIMEOUT_MILLIS) {
                readOnMain {
                    history.recordChange("${delivered.get()}")
                    delivered.get() == expected.get()
                }
            }
            val contentRect = readOnMain {
                val location = IntArray(2)
                container.contentView.getLocationOnScreen(location)
                location[1]..(location[1] + container.contentView.height)
            }
            val windowHeight = readOnMain { host.height }
            dismiss(container)

            assertTrue("$position: 前提: 中身が上のバーと重なっている ($contentRect)", contentRect.first >= expected.get().top)
            if (verticalAlignment == DialogAlignment.CENTER) {
                assertTrue(
                    "$position: 前提: 中身が下のバーと重なっている ($contentRect)",
                    contentRect.last <= windowHeight - expected.get().bottom,
                )
            }
            assertTrue(
                "$position: 中身に届くシステムバーの幅がウィンドウ全体の値 ${expected.get()} にならない\n" +
                    "観測履歴 (数値は観測開始からの経過ミリ秒):\n${history.format()}",
                settled,
            )
        }
    }

    /** ダイアログを1枚出す。 */
    private fun presentContainer(
        placement: DialogPlacement? = null,
        options: DialogOptions? = null,
        createContentView: (Activity) -> View = { TextView(it).apply { text = "ウィンドウの確認" } },
    ): DialogContainer {
        val container = AtomicReference<DialogContainer>()
        activityRule.scenario.onActivity { activity ->
            DialogContainer(
                context = activity,
                contentView = createContentView(activity).attach(options = options, placement = placement),
                resultChannel = DialogResultChannel(),
            ).also {
                container.set(it)
                it.show()
            }
        }
        return container.get()
    }

    /** 覆いの面がレイアウトを終えるまで待つ。 */
    private fun awaitLaidOutLayoutHost(container: DialogContainer): DialogLayoutHost {
        val host = requireNotNull(container.layoutHost) { "覆いの面が組み立てられていない" }
        val laidOut = CountDownLatch(1)
        activityRule.scenario.onActivity {
            if (host.isLaidOut) {
                laidOut.countDown()
                return@onActivity
            }
            host.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> laidOut.countDown() }
        }
        check(laidOut.await(LAYOUT_TIMEOUT_SECONDS, TimeUnit.SECONDS)) { "レイアウトが完了しなかった" }
        return host
    }

    private fun dismiss(container: DialogContainer) {
        activityRule.scenario.onActivity { container.dismiss() }
    }

    /** システムバーを含めた画面全体の大きさ。 */
    private fun displayBounds(): Rect {
        val bounds = AtomicReference<Rect>()
        activityRule.scenario.onActivity { activity ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                bounds.set(Rect(activity.windowManager.currentWindowMetrics.bounds))
            } else {
                val metrics = DisplayMetrics()
                @Suppress("DEPRECATION")
                activity.windowManager.defaultDisplay.getRealMetrics(metrics)
                bounds.set(Rect(0, 0, metrics.widthPixels, metrics.heightPixels))
            }
        }
        return bounds.get()
    }

    private fun systemBarsTop(activity: Activity): Int {
        val windowInsets = activity.window.decorView.rootWindowInsets ?: return 0
        return topInset(windowInsets)
    }

    private fun topInset(windowInsets: WindowInsets): Int = barHeights(windowInsets).top

    private fun barHeights(windowInsets: WindowInsets): BarHeights =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            windowInsets.getInsets(WindowInsets.Type.systemBars()).let { BarHeights(it.top, it.bottom) }
        } else {
            @Suppress("DEPRECATION")
            BarHeights(windowInsets.systemWindowInsetTop, windowInsets.systemWindowInsetBottom)
        }

    /** 上下のシステムバーの幅 (px)。 */
    private data class BarHeights(val top: Int, val bottom: Int)

    private companion object {
        const val LAYOUT_TIMEOUT_SECONDS = 10L

        /** 位置の比較で許す差 (px)。丸めの分だけを見込む。 */
        const val POSITION_TOLERANCE_PIXELS = 2

        /** 契約が定める余白の既定値 (dp)。全辺 0 (core/ADR-0039)。 */
        const val DEFAULT_MARGIN_DP = 0.0

        /** 中身に届く値が落ち着くのを待つ上限 (ミリ秒)。 */
        const val INSETS_TIMEOUT_MILLIS = 10_000L

        /** 中央に置いた中身がバーと重ならないよう、画面の短辺をこの数で割った大きさにする。 */
        const val CONTENT_SIZE_DIVISOR = 3

        /** 中身に届くシステムバーの幅を比べる置き場所。どれも中身は上のバーと重ならない。 */
        val CONTENT_INSETS_POSITIONS: List<Pair<DialogLayoutArea, DialogAlignment>> = listOf(
            DialogLayoutArea.VISIBLE_AREA to DialogAlignment.CENTER,
            DialogLayoutArea.WINDOW to DialogAlignment.CENTER,
            DialogLayoutArea.WINDOW to DialogAlignment.END,
        )
    }
}
