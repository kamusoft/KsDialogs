package jp.kamusoft.ksdialogs

import android.graphics.Rect
import android.os.Build
import android.view.View
import android.view.ViewTreeObserver

/**
 * キーボードの出入りに合わせて、器のウィンドウの insets を中身へ配り直す仕組み (Android 10 以下だけ)。
 *
 * Android 10 以下の器のウィンドウは、キーボードが出るとウィンドウごと上へずらされるだけで、
 * insets の値は変わらない。OS は値が変わらない insets を配り直さないので、androidx の insets
 * (Compose の `WindowInsets.ime` を含む) を読む中身は、キーボードが出たことを知る機会が無い。
 * androidx は配られた時点の「見えている範囲」からキーボードの高さを求めるため、
 * 見えている範囲が変わったときに配り直せば、中身に高さが届く。
 *
 * 配り直すだけで、insets の値・ウィンドウの設定・中身の配置は変えない。配り直した insets で
 * 中身が組み直されても、見えている範囲は変わらないので、配り直しが次の配り直しを呼ぶことはない。
 *
 * Android 11 以上では OS がキーボードの出入りを insets として配るため、何もしない。
 */
internal class DialogKeyboardInsetsRedelivery private constructor(
    private val decorView: View,
) : View.OnAttachStateChangeListener, ViewTreeObserver.OnGlobalLayoutListener {

    /** 直近に配り直したときの、見えている範囲。まだ配り直していなければ null。 */
    private var deliveredFrame: Rect? = null

    /** 見えている範囲の読み出し先。レイアウトのたびに作らないよう使い回す。 */
    private val currentFrame = Rect()

    override fun onViewAttachedToWindow(view: View) {
        view.viewTreeObserver.addOnGlobalLayoutListener(this)
    }

    override fun onViewDetachedFromWindow(view: View) {
        view.viewTreeObserver.removeOnGlobalLayoutListener(this)
        view.removeOnAttachStateChangeListener(this)
    }

    /**
     * 見えている範囲が前回と違えば、insets を配り直す。
     *
     * 最初の1回は必ず配り直す。キーボードを出しているダイアログの上に、開くと同時に入力欄へ
     * フォーカスするダイアログを重ねると、キーボードは出たまま宛先だけが移り、見えている範囲は
     * 一度も変わらない。OS が最初に配った insets にはその高さが入っていないので、ここで配らないと
     * 中身は高さを知れない。
     */
    override fun onGlobalLayout() {
        decorView.getWindowVisibleDisplayFrame(currentFrame)
        if (currentFrame == deliveredFrame) {
            return
        }
        deliveredFrame = Rect(currentFrame)
        decorView.requestApplyInsets()
    }

    companion object {

        /** 配り直しが要る OS なら、ウィンドウが画面に載っている間だけ働くように取り付ける。 */
        fun installIfNeeded(decorView: View) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                install(decorView)
            }
        }

        /** OS のバージョンによらず取り付ける。画面に載せる前に呼ぶ。 */
        fun install(decorView: View) {
            decorView.addOnAttachStateChangeListener(DialogKeyboardInsetsRedelivery(decorView))
        }
    }
}
