# Exploration: fix-android-scroll-content-keyboard-shift

## 課題 / 動機

Android 10 以下で、`ScrollView` や `RecyclerView` のようにスクロールする View を含む中身のダイアログを出し、入力欄にフォーカスしてキーボードを出すと、可視領域を基準にしたダイアログがキーボードの分だけ上へ動く。API 29 のエミュレータの実測で、中央に置いた器の上端が 703 → 361 px になった。API 36 では動かない。

- 契約との食い違い: `kasane/concepts/core/api/layout-semantics.md` は「ライブラリはキーボードに合わせてダイアログを動かさない」と定めている。この動きは、OS がウィンドウごとずらす動きとは違い、ライブラリの置き場の計算が位置を変えている。今は `kasane/concepts/android/api/layout-surface.md` の「キーボードが出ているときの器の動き」に、事実として書いてある
- 原因: 器が `softInputMode` を指定していないので、スクロールする View があると OS が自分で `adjustResize` 相当を選ぶ。API 29 以下ではこのとき `systemWindowInsetBottom` にキーボードの高さが入り (実測 132 → 817)、置き場の計算 (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutHost.kt` の `windowVisibleAreaInsets`) がその値をそのまま可視領域の余白に使う。API 30 以上はシステムバーの種別だけを読むので混ざらない
- 前からある動きで、キーボードの高さを中身へ届ける修正 (android/ADR-0002) の前後で変わっていない

発見の文脈: ksn-autopilot の起票消化 backlog-20261219 の `android-dialog-window-ime-api29` の実装中の実測。「位置は直す前と変わらない」がオーナーの判断だったので、その change では直さなかった。記録は `kasane/changes/archive/2026-12-19-android-dialog-window-ime-api29/evidence/redelivery-measurement.md`。

## 検討した選択肢 (却下案と理由を含む)

## 決定事項

## ADR 候補 (作成済み: なし / 未起票: なし)

## 未決の論点

- 未探索 (簡易起票)
- 直し方の候補: API 29 以下の下辺を `min(systemWindowInsetBottom, stableInsetBottom)` にする。器のウィンドウを `adjustResize` にした試作では、これで器と中身の位置がキーボードの前後で変わらなかった (`kasane/changes/archive/2026-12-19-android-dialog-window-ime-api29/evidence/ime-measurement.md`)。スクロールする View を含む中身では試していない
- 直すと、器が動かない代わりに、低い位置の入力欄がキーボードに隠れうる (`adjustResize` 相当では OS がウィンドウをずらさないため。API 30 以上は今もこの動き)。今は見えている入力欄が隠れることを受け入れるか
- Compose のスクロール (`verticalScroll`・`LazyColumn`) でも OS が `adjustResize` 相当を選ぶか (未確認)
- 基準領域が「表示中のページ」のときも動くか (コードの読みでは動く。未実測)
- API 24〜28 の動き (未確認)
- `fix-android-hidden-bars-dialog-offset` と同じ `windowVisibleAreaInsets` を触る見込みなので、まとめて扱うか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: S (暫定。直す箇所は API 29 以下の余白の読み方 1 か所の見込み。入力欄の見え方が変わるので、判断しだいで M)
