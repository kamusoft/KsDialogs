# Exploration: align-android-content-insets-meaning

## 課題 / 動機

ロードマップ `ios-safe-area-and-kmp-int-result` の phase-1 (iOS の器の中の SwiftUI に安全領域を届ける) の論点「Android の器の中の Compose の中身から、システムバーの insets がどう見えるか」の調査で見つかった差 (2026-10-20、コードの読みによる。実機では未実測)。Android 側の変更はこのロードマップの非ゴールのため起票に留める。

- Android の器 (Dialog・Loading・Toast) は全画面の別ウィンドウで、edge-to-edge にしてある (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogWindowSystemBars.kt`)。器の View (`DialogLayoutHost.kt`・`DialogContentHolder.kt`) は insets を消費も加工もしないので、中身にはウィンドウ全体のシステムバーの insets がそのまま届くと読める
- その値は中身の位置に関係しない。画面中央に置いた中身にもステータスバーの高さがまるごと届く。View の中身と Compose の中身 (`DialogComposeContentView.kt`) で差は見当たらない
- iOS では、UIView の中身に「中身の矩形と安全領域の重なり」が届く (phase-1 の実測で確認、`kasane/changes/deliver-swiftui-content-safe-area-ios/evidence/safe-area-sizing-probe.md`)。中央に置いた中身では 0 になる
- そのため、中身から見えるシステムの領域の意味が両 OS で違う。共有コードの中身を書く KMP の利用者や、両 OS で同じ中身を書く利用者が、OS ごとに違う読み方を強いられる可能性がある
- 中身から insets を読むテストは Android に無い (器のウィンドウに insets が届くことは `DialogPresentedWindowTests` が確かめている)

調査 (ksn-autopilot 2026-12-19、起点 6eb3669):

- 原因: 器は提示先と別の全画面ウィンドウで (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogWindowSystemBars.kt:40`)、届いた insets を、器の View (`DialogLayoutHost.kt`・`DialogContentHolder.kt`) も Compose のホスト (`android/ksdialogs/src/main/kotlin/jp/kamusoft/ksdialogs/compose/DialogComposeContentView.kt`) も消費・加工しない。起票のときの読みどおりだった
- 実測 (API 36 と API 29 のエミュレータ、`evidence/insets-probe.md`): 中央・上端・下端・両端のどこに置いても、View の中身に届く値と Compose の `WindowInsets.systemBars` は、ウィンドウ全体に対するバーの幅で同じ。Loading と Toast の器でも同じ。API 29 では、提示先の Activity が edge-to-edge でないときも、そうしたときも同じ値だった
- 提示先がバーを隠した状態で出したときだけ、OS のバージョンで違った。API 36 では隠れた辺が 0 になり、API 29 ではバーが出ているときの幅のまま届く (View と Compose で同じ)。Android 11 未満の器が `SYSTEM_UI_FLAG_LAYOUT_STABLE` を足すため
- insets の分の余白を付けた中身は、要求する大きさがその分増えて器も大きくなる (View の `fitsSystemWindows` と Compose の `windowInsetsPadding` の両方で確認)。iOS の SwiftUI の中身は器の大きさが変わらないので、ここも OS で違う
- 測っていないこと: API 24〜28 と API 30〜35 でバーを隠した提示先、API 30〜34 で edge-to-edge でない Activity (API 36 のエミュレータでは、targetSdk 36 のテスト APK が常に edge-to-edge になる)、横向き、分割画面、移動量を付けた中身。どれも器の側の作りは同じで、値を変える分岐はコードに無い

## 検討した選択肢 (却下案と理由を含む)

- Android の中身に届く insets を、iOS と同じく中身の矩形との重なりに加工して渡す案は採らない。今 insets を使っている中身の見た目が変わり、レイアウトが決まってから insets を作り直す往復も要る。委任状の「iOS に揃える実装はしない」にも当たる
- 文書だけを直して、テストを足さない案は採らない。この値を固定するテストが無く、器が insets を消費・加工するように変わっても気づけない
- 比較の表を core に置く案は採らない。比べるには各 OS の公開名が要り、core には置けない (cross/ADR-0014)。core には「OS で意味が違う」の 1 段落だけを置き、条件と使い分けは各 OS の公開面へリンクする
- KMP の案内を `kmp/api/ios-host-integration.md` に置く案は採らない。Android の host の話で、`kmp/api/dialog-surface.md` の「Android ホスト側の見え方」のほうが読む場面に合う

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 本体の動きは変えず、今の意味を仕様として文書に書く。この項目は文書の修正が変更の中身なので、concepts の編集を実装として行う (蒸留送りにしない)
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): `kasane/concepts/android/api/layout-surface.md` に節「中身から見えるシステムバーの insets」を足し、届く値・iOS との違い・置き方ごとの使い分け・コード例を書く。`kasane/concepts/android/index.md` の 1 行説明も合わせる
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・2 (cross/ADR-0014)): `kasane/concepts/core/api/layout-semantics.md` に OS の公開名を使わない 1 段落を、`kasane/concepts/kmp/api/dialog-surface.md` に案内の 1 段落を足す
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 届く値を固定する instrumented テストを 2 件足す。View の中身は既存の `DialogPresentedWindowTests`、Compose の中身は新しい `ComposeDialogWindowInsetsTests` (`:ksdialogs` に同じ対象のテストが無いため)
- キーボード (ime) の insets は別の項目 (`android-dialog-window-ime-api29`) の範囲なので、文書にもテストにも入れない
- 蒸留時に反映: concepts — `log.md` への記録と、触った 3 文書の `timestamp` の扱い

## ADR 候補 (作成済み: なし / 未起票: なし)

なし。今の動きを書き留めるだけで、代わりの案を選んだわけではなく、公開 API も変えない。

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

なし

## 変更級の推奨: S

変えるのは concepts の文書とテスト 2 件だけで、公開 API も本体の動きも変えないため。独立レビューは行う。
