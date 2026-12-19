package jp.kamusoft.ksdialogs.compose.support

import android.graphics.Rect
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import androidx.test.platform.app.InstrumentationRegistry
import jp.kamusoft.ksdialogs.support.InstrumentedStateSettling
import jp.kamusoft.ksdialogs.support.StateHistory
import org.junit.Assert.assertTrue
import java.util.concurrent.atomic.AtomicReference

/**
 * 入力欄を通したソフトキーボードの出し入れと、OS が報告する「見えている範囲」の観測。
 *
 * キーボードの有無は、ウィンドウの見えている範囲から読む。API 29 には IME の見えを直接読む口が無く、
 * 見えている範囲はどの API でも同じ意味で読めるため。中身が insets から読む値とは別の口なので、
 * 中身に届いた値の期待値に使える。
 *
 * @param readable 中身が insets から読んでいるキーボードの状態
 */
internal class KeyboardObservation(
    private val inputField: EditText,
    private val readable: () -> ReadableKeyboard,
) {

    private val history = StateHistory()

    /** 入力欄にフォーカスしてキーボードを出すよう要求する。入力欄が入力の宛先になってから要求する。 */
    suspend fun requestShow() {
        InstrumentedStateSettling.assertWindowFocused(inputField, "入力欄のウィンドウが入力の宛先にならない")
        onMain { inputField.requestFocus() }
        val served = InstrumentedStateSettling.awaitSettled(TIMEOUT_MILLIS) {
            onMain { inputMethodManager().isActive(inputField) }
        }
        assertTrue("入力欄がキーボードの宛先にならない", served)
        onMain { history.record("showSoftInput を呼んだ (戻り値 ${inputMethodManager().showSoftInput(inputField, 0)})") }
    }

    /** キーボードを引っ込めるよう要求する。 */
    fun requestHide() = onMain {
        val accepted = inputMethodManager().hideSoftInputFromWindow(inputField.windowToken, 0)
        history.record("hideSoftInputFromWindow を呼んだ (戻り値 $accepted)")
    }

    /**
     * キーボードが目的の見えになり、中身から読める高さが実際の高さにそろい、出入りの動きが終わるまで待つ。
     * 時間切れなら観測履歴を添えて落とす。
     *
     * 出入りの途中で先へ進むと、続く要求が取りこぼされることがあるので、どの待ちもここを通す。
     * 見えている範囲は出入りの動きの初めに最後の値へ変わるため、それだけでは動きの終わりが分からない。
     * 終わりは、Compose が追っている動きの始めの高さと終わりの高さが同じになったことで見分ける。
     */
    suspend fun assertSettled(shown: Boolean, moment: String) {
        var previousHeight: Int? = null
        val settled = InstrumentedStateSettling.awaitSettled(TIMEOUT_MILLIS, STABLE_MILLIS) {
            onMain {
                val height = keyboardHeight()
                val readable = readable()
                val unchanged = height == previousHeight
                previousHeight = height
                history.recordChange("キーボードの高さ=$height 中身から読む状態=$readable")
                unchanged && (height > 0) == shown &&
                    readable.height == height && !readable.isAnimating
            }
        }
        assertTrue(
            "$moment: 中身から読めるキーボードの高さが、実際の高さに落ち着かない (キーボードが出ている見込み: $shown)\n" +
                "観測履歴 (数値は観測開始からの経過ミリ秒):\n${history.format()}",
            settled,
        )
    }

    /** 入力欄の外形 (画面座標・px)。OS がウィンドウごとずらした分を含む。 */
    fun fieldRectOnScreen(): Rect = onMain { inputField.rectOnScreen() }

    /** ウィンドウの見えている範囲 (画面座標・px)。 */
    fun visibleFrame(): Rect = onMain { Rect().also(inputField::getWindowVisibleDisplayFrame) }

    /**
     * キーボードの高さ (px)。画面の下端まで占めるウィンドウで測る。
     *
     * 隠れている幅がナビゲーションバーの幅までなら、キーボードは出ていない。
     */
    private fun keyboardHeight(): Int {
        val root = inputField.rootView
        val frame = Rect().also(root::getWindowVisibleDisplayFrame)
        @Suppress("DEPRECATION")
        val barHeight = root.rootWindowInsets?.stableInsetBottom ?: 0
        val covered = root.height - frame.bottom
        return if (covered > barHeight) covered else 0
    }

    private fun inputMethodManager(): InputMethodManager =
        inputField.context.getSystemService(InputMethodManager::class.java)

    companion object {
        /** キーボードの出し入れを待つ上限 (ミリ秒)。 */
        private const val TIMEOUT_MILLIS = 10_000L

        /** 高さが変わらないまま続いたら、出入りが終わったと認める時間 (ミリ秒)。 */
        private const val STABLE_MILLIS = 300L

        /** 横長の画面でも全画面の入力に切り替わらない設定。切り替わるとダイアログごと覆われて測れない。 */
        const val INLINE_INPUT_OPTIONS: Int =
            EditorInfo.IME_FLAG_NO_EXTRACT_UI or EditorInfo.IME_FLAG_NO_FULLSCREEN
    }
}

/**
 * 中身の composable が insets から読む、キーボードの状態の一時点。
 *
 * @property height キーボードの高さ (px)。動いている間は途中の値になる
 * @property animationStart 出入りの動きの始めの高さ (px)。動いていなければ [animationEnd] と同じ
 * @property animationEnd 出入りの動きの終わりの高さ (px)
 */
internal data class ReadableKeyboard(val height: Int, val animationStart: Int, val animationEnd: Int) {

    /** 出入りの動きが続いているか。 */
    val isAnimating: Boolean
        get() = animationStart != animationEnd
}

/**
 * ウィンドウの中での外形 (px)。
 *
 * OS がウィンドウごとずらした分を含まないので、器が中身を置き直したかどうかだけを見分けられる。
 */
internal fun View.rectInWindowLayout(): Rect {
    val rect = Rect(0, 0, width, height)
    (rootView as ViewGroup).offsetDescendantRectToMyCoords(this, rect)
    return rect
}

/** 値を main で読む。 */
internal fun <T> onMain(block: () -> T): T {
    val value = AtomicReference<T>()
    InstrumentationRegistry.getInstrumentation().runOnMainSync { value.set(block()) }
    return value.get()
}
