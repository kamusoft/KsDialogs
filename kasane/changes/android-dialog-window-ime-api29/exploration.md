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

## 検討した選択肢 (却下案と理由を含む)

## 決定事項

## ADR 候補 (作成済み: なし / 未起票: なし)

## 未決の論点

- 未探索 (簡易起票)
- `adjustResize` にしたとき、Android 10 と Android 11 以上で置き場がどう変わるか (器の窓の高さが縮むか・`WindowInsets.ime` が届くか) を、実機かエミュレータで測る
- キーボードを避ける置き場を契約に足すなら、iOS・MAUI・KMP の 4 形態でどう揃えるか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: 未判定
