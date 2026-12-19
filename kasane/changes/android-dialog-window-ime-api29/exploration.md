# Exploration: android-dialog-window-ime-api29

## 課題 / 動機

起票元: ../Remorica/kasane/changes/learning-range-number-input-android/

- 何が起きたか (2026-12-17、Remorica のエミュレータでの確かめ): Android 10 (API 29) で、Dialog の器 (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogContainer.kt`) の中身にした Compose の文字の欄にフォーカスしてキーボードを出しても、中身の Compose の `WindowInsets.ime` が 0 のままで、中身がキーボードの高さを知れない。器のウィンドウの `softInputMode` を読むと `adjust=pan` だった (器が `softInputMode` を指定していないので、システムの既定になる)。Android 16 のエミュレータでは同じ中身に `WindowInsets.ime` が届いた
- 器の作り (コードの読み): 器は全画面の `android.app.Dialog` (`Theme_Translucent_NoTitleBar`・`MATCH_PARENT`) で、Android 11 以上では `setDecorFitsSystemWindows(false)`、Android 10 では `SYSTEM_UI_FLAG_LAYOUT_*` の古い指定で edge-to-edge にしている (`DialogWindowSystemBars.kt`)。Android 10 で Compose がキーボードの高さを受け取るには、ウィンドウが `adjustResize` であることが要る
- 関わること: 器の置き場の計算は、システムバーの余白だけを引き、キーボードの高さは引かない (`DialogLayoutHost.kt` の `windowVisibleAreaInsets`)。置き場の値 (`DialogPlacement.offsetY` を含む) は最初のレイアウトが終わった時点で固定される (`DialogLayoutSnapshot.kt`) ので、キーボードが出たあとに利用者が置き場を変えることもできない。そのため、キーボードを避けたい利用者は中身の側で `WindowInsets.ime` を読むしかなく、Android 10 ではその手が効かない
- 利用者での影響: Remorica の数値の入力のダイアログ (文字の欄と OS のホイールと OK を縦に並べた中身) は、画面の低い端末でキーボードが OK を隠し、確定できなかった。Remorica は Android 11 以上を中身の側で避ける形で直し、Android 10 は開くときにキーボードの高さの見込みから `offsetY` を決める仮の手当てにした (KsDialogs が直れば外す)
- 提案する対応 (判断は KsDialogs に委ねる):
  - Android 10 でも、器のウィンドウから中身へキーボードの高さが届くようにする (例: 器のウィンドウを `SOFT_INPUT_ADJUST_RESIZE` にする。ウィンドウの高さが縮むと置き場の計算の窓の高さも変わるので、Android 11 以上との振る舞いの差をどう揃えるかが要る)
  - あわせて、キーボードを避ける置き場を器の契約として持つか (可視領域からキーボードの高さを引く基準を足す、など) を検討する。今は契約に無く、利用者ごとに中身の側で避けている
- ほかの利用者 (コードの読み、2026-12-17): KsAppKMP の Core の標準ダイアログの文字の入力・パスワードの入力 (`../KsAppKMP/core/src/androidMain/kotlin/jp/kamusoft/app/core/foundation/dialogs/StandardDialogContents.kt`) も、開くと文字の欄にフォーカスしてキーボードを出し、置き場は固定の `offsetY` だけで決めている。画面の低い端末で同じことが起きうる (端末では確かめていない)
- 近い change: `kasane/changes/align-android-content-insets-meaning/` (中身に届くシステムバーの insets の意味の両 OS の差)。キーボードの insets は扱っていない

調査 (ksn-autopilot 2026-12-19、起点 6eb90b5):

- 再現した。API 29 のエミュレータで、Compose の中身が読む `WindowInsets.ime` はキーボードを出しても 0 のまま。API 36 では 883px が届く (`evidence/ime-measurement.md`)
- 原因: 器が `softInputMode` を指定せず (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogContainer.kt:123`)、API 29 では `adjust=pan` で動く。pan ではキーボードが出てもウィンドウの余白が変わらないので、中身に余白が配り直されない
- 置き場の計算: API 29 以下は `systemWindowInset*` を読む (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutHost.kt:325`)。`adjustResize` にするとキーボードの高さが下辺に混ざり、可視領域を基準にした中身が動く。下辺を `min(systemWindowInsetBottom, stableInsetBottom)` にすれば、可視領域とウィンドウ全体のどちらの基準でも、器と中身の位置と大きさは変わらない
- 入力欄: `adjustResize` にすると OS がウィンドウをずらさなくなり、View の `EditText` がキーボードに隠れる。画面の低い条件だけでなく通常の画面 (393×829dp) でも起きる (高さ 300dp の中身の一番下の入力欄で、中央なら 132px 中 65px、末尾寄せなら全部)。MAUI の `Entry` は、Sample の Text Input Dialog では 393×829dp と 360×640dp で隠れず、360×560dp で 124px 中 51px が隠れる。今の動き (pan) ではどれも OS が見える位置へずらしている
- API 36 では、キーボードの高さが届くことと OS がウィンドウをずらすことが同時に起きている。API 29 でも、見えている範囲が変わったときに器が余白を配り直すだけで (`softInputMode` は変えない) 同じ動きになった
- 契約の記述との食い違い: `kasane/concepts/core/api/layout-semantics.md` は「キーボードが出てもダイアログは動かない」と書くが、Android では今、API 29 と API 36 のどちらでも、入力欄が隠れるときに OS がウィンドウごとずらす

## 検討した選択肢 (却下案と理由を含む)

| 案 | 中身に届くキーボードの高さ (API 29) | 入力欄 | 評価 |
|---|---|---|---|
| A: pan のまま、見えている範囲が変わったら器が余白を配り直す (API 24〜29 だけ) | 届く (817px) | 今と同じく OS が見える位置へずらす | 推奨。API 30 以上の今の動きと揃い、隠れる入力欄が出ない。器の見かけの位置は今と同じくずれる。androidx の insets を通さずに OS の `WindowInsets` を直接読む中身には届かない。API 24〜28 は未確認 |
| B: `adjustResize` にして置き場の計算からキーボード分を除く (委任状の前倒しの判断) | 届く (817px) | 低い位置の入力欄が隠れる | 器の位置は動かない。キーボードを自分で避けない中身は、今は見えている入力欄が見えなくなる |
| C: 直さない | 届かない | 今と同じ | 利用者が開くときに `offsetY` を見込みで決める手当てが残る |

キーボードを避ける置き場を契約に足す案は、委任状で範囲の外。

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 1・委任状の「対象」の表の前倒しの判断): 通常の入力欄が隠れると実測で分かったので、実装せずに保留にする

## ADR 候補 (作成済み: なし / 未起票: なし)

## 未決の論点

- 保留 (ksn-autopilot 2026-12-19): API 29 で `adjustResize` にすると通常の入力欄がキーボードに隠れる。A (今のずらす動きを残して余白を配り直す)・B (隠れることを受け入れて `adjustResize` にする)・C (直さない) のどれにするか — 推奨: A。API 30 以上の今の動きと揃い、隠れる入力欄が出ないため
- A を採るなら、実装のときに API 24〜28 での動きをどう確かめるか (端末が無ければ、確かめていないと記録するか)
- Loading の器に同じ変更が要るか (A・B のどちらを採るかが決まってから調べる)
- キーボードを避ける置き場を契約に足すなら、iOS・MAUI・KMP の 4 形態でどう揃えるか (今回の範囲の外)

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: M

API 24〜29 で中身に届く余白が変わり、利用者から見える動きの契約に掛かるため (A・B とも)。公開 API の形は変わらない。
