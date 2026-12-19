package jp.kamusoft.ksdialogs

import android.content.Context
import android.graphics.Rect
import android.os.Build
import android.view.View
import android.view.ViewTreeObserver
import androidx.test.ext.junit.rules.ActivityScenarioRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import jp.kamusoft.ksdialogs.support.DialogLayoutTestActivity
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.atomic.AtomicReference

/**
 * insets の配り直しが、見えている範囲の変化と、画面に載っている間と、要る OS だけに限られることを確かめる。
 *
 * 見えている範囲はテストから差し替え、配り直しは要求の回数で数える。
 * 中身に高さが届くことは、実際のキーボードを出すテストが確かめる。
 */
@RunWith(AndroidJUnit4::class)
class DialogKeyboardInsetsRedeliveryTests {

    @get:Rule
    val activityRule: ActivityScenarioRule<DialogLayoutTestActivity> =
        ActivityScenarioRule(DialogLayoutTestActivity::class.java)

    @Test
    fun 見えている範囲が変わったときだけ配り直す() = runBlocking {
        val view = attachObservedView()
        layOut()
        assertEquals("載った最初のレイアウトで1回だけ配り直す", 1, view.redeliveries)

        layOut()
        assertEquals("範囲が同じレイアウトでは配り直さない", 1, view.redeliveries)

        view.visibleFrame = KEYBOARD_SHOWN
        layOut()
        assertEquals("範囲が狭まったら配り直す", 2, view.redeliveries)
        layOut()
        assertEquals("狭まったままのレイアウトでは配り直さない", 2, view.redeliveries)

        view.visibleFrame = KEYBOARD_HIDDEN
        layOut()
        assertEquals("範囲が戻ったら配り直す", 3, view.redeliveries)
    }

    @Test
    fun 画面から外れたら監視を残さない() = runBlocking {
        val view = attachObservedView()
        layOut()
        assertEquals("載っている間は配り直す", 1, view.redeliveries)

        activityRule.scenario.onActivity { it.hostContainer.removeView(view) }
        val readsBeforeLayout = view.frameReads
        view.visibleFrame = KEYBOARD_SHOWN
        layOut()
        assertEquals("外れた後は、範囲が変わっても配り直さない", 1, view.redeliveries)
        assertEquals("外れた後は、範囲を読みにも来ない", readsBeforeLayout, view.frameReads)
    }

    @Test
    fun 配り直しは_Android_10_以下でだけ取り付く() = runBlocking {
        val view = attachObservedView(DialogKeyboardInsetsRedelivery::installIfNeeded)
        layOut()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            assertEquals("Android 10 以下では配り直す", 1, view.redeliveries)
        } else {
            assertEquals("Android 11 以上では配り直さない", 0, view.redeliveries)
            assertEquals("Android 11 以上では範囲を読みにも来ない", 0, view.frameReads)
        }
    }

    /** [install] で配り直しの仕組みを取り付けた View を画面に載せる。 */
    private fun attachObservedView(
        install: (View) -> Unit = DialogKeyboardInsetsRedelivery::install,
    ): ObservedView {
        val view = AtomicReference<ObservedView>()
        activityRule.scenario.onActivity { activity ->
            view.set(ObservedView(activity))
            install(view.get())
            activity.hostContainer.addView(view.get())
        }
        return view.get()
    }

    /** 画面のレイアウトを1回起こし、その通知がすべての受け手に届き終わるまで待つ。 */
    private suspend fun layOut() {
        val laidOut = CompletableDeferred<Unit>()
        activityRule.scenario.onActivity { activity ->
            val observer = activity.hostContainer.viewTreeObserver
            observer.addOnGlobalLayoutListener(
                object : ViewTreeObserver.OnGlobalLayoutListener {
                    override fun onGlobalLayout() {
                        observer.removeOnGlobalLayoutListener(this)
                        activity.hostContainer.post { laidOut.complete(Unit) }
                    }
                },
            )
            activity.hostContainer.requestLayout()
        }
        withTimeout(LAYOUT_TIMEOUT_MILLIS) { laidOut.await() }
    }

    /** 見えている範囲をテストから決められ、配り直しの要求を数える View。 */
    private class ObservedView(context: Context) : View(context) {

        @Volatile
        var visibleFrame: Rect = KEYBOARD_HIDDEN

        @Volatile
        var redeliveries: Int = 0
            private set

        /** 見えている範囲が読まれた回数。 */
        @Volatile
        var frameReads: Int = 0
            private set

        override fun getWindowVisibleDisplayFrame(outRect: Rect) {
            frameReads++
            outRect.set(visibleFrame)
        }

        override fun requestApplyInsets() {
            redeliveries++
        }
    }

    private companion object {
        /** レイアウトの通知を待つ上限 (ミリ秒)。 */
        const val LAYOUT_TIMEOUT_MILLIS = 5_000L

        /** 見えている範囲。値そのものに意味はなく、2 つが違うことだけを使う。 */
        val KEYBOARD_HIDDEN = Rect(0, 0, 100, 200)
        val KEYBOARD_SHOWN = Rect(0, 0, 100, 120)
    }
}
