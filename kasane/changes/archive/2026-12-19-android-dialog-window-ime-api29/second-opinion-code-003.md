# セカンドオピニオン: android-dialog-window-ime-api29 (code-003)
**相方**: codex / **label**: so-code-android-dialog-window-ime-api29-003 / **日付**: 2026-12-19 / **対象**: 全体 `6f46ffc..d49d31b`、修正の範囲 `3f92a55..d49d31b`
---
# レビュー結果 — android-dialog-window-ime-api29（003 回目）

**日付** 2026-12-19  
**判定** CHANGES_REQUESTED  
**指摘** Critical 0 / Major 1 / Minor 1 / Suggestion 0

## サマリー

API 24〜29 に限った insets の再配送は、`softInputMode` と配置計算を維持するオーナー判断に沿っている。修正差分では重ね出しの下側も Compose の高さを待つようになったが、次の IME 操作に進む前にアニメーションが終了したことを判定できない。MAUI の外形は追加ログまで追えるようになったが、通常サイズの測定では、比較時に IME が表示されていたことを記録から確認できない。

## 照合した規約

| 規約 | 確認した内容 |
|---|---|
| `kasane/handbook/cross/comment-policy.md` | 常時適用。実装とテストのコメントが単独で意味を持つこと |
| `kasane/handbook/cross/test-execution.md` | テスト結果の件数、API 別 skip、修正後の再実行範囲 |
| `kasane/handbook/cross/runtime-behavior-verification.md` | 実 IME での A/B、変更前後の測定値と抜粋ログ |
| `kasane/handbook/cross/ci-flaky-test-policy.md` | 終端状態の合意・非進行・安定、UI スレッド上での観測 |
| `kasane/handbook/cross/verification-ci.md` | IME の表示中に出した非表示要求が取りこぼされる既知の経路 |
| `kasane/handbook/cross/aiforms-origin-reference.md` | 移植元との関係と、ライブラリによるキーボード回避を追加しない範囲 |

レビュー規律は `ksn-review`。パッケージで解決された追加スキルはなし。相手の拠り所は該当なし。Android・core・cross の関連 ADR と概念、および `kasane/lessons/code-review.md` を照合した。

## 確認した観点

- `3f92a55..d49d31b` を中心に、`6f46ffc..d49d31b` の製品側の取り付けと関連テストを確認した。API 29 以下への限定、最初の配送、可視範囲が同じ場合の抑止、detach 時の解除、Compose 非依存を確認した。公開 API、配置計算、API 30 以上の製品経路に差分はない。
- 3 要件・6 Scenario とタスクを照合した。提案とデルタ仕様は実装差分で変更されていない。API 24〜28 の未検証と OS の `WindowInsets` を直接読む経路の制限は、蒸留草稿に記載されている。
- 前回の突き合わせで挙がった 4 点を確認した。skip 14 件の内訳と、スクロールする View の表示状態が変わったときの説明は追記済み。待ち条件と MAUI 証跡の残りは下記のとおり。

### テスト証跡

`evidence/test-results.md` によるホスト実行結果。全件の Android 結果は `3f92a55` のもの。修正後は対象 2 クラスを API 29 と API 36 で各 3 回実行し、毎回 7 件通過している。このレビューは静的確認で、ビルド・テスト・端末操作は実施していない。

| 規約上の実行ルート | 証跡 |
|---|---|
| `ios/` | 未実行。統合確認の対象 |
| `android/` JVM | 109 件、失敗 0 |
| `android/` instrumented | API 29 は 447 件、skip 14、失敗 0。API 36 は 447 件、skip 1、失敗 0 |
| `kmp/` | 未実行。統合確認の対象 |
| `maui/` | 未実行。統合確認の対象 |
| `maui/android/native/` | 未実行。統合確認の対象 |
| `maui/macios/native/` | 未実行。統合確認の対象 |

## 指摘事項

### [🟠 Major] 高さが一致しても IME の遷移終了を確認できない

**該当箇所** `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/support/KeyboardObservation.kt:57`

**問題点**  
`assertSettled` は、可視範囲から求めた高さと Compose が読む整数の高さが一致し、300 ms 変わらなければ成功する。これでデルタ仕様の高さの安定は判定できるが、IME のアニメーションが走っているかは観測していない。API 36 の実測で途中の高さが変わったことは、その実行で進行を追えた証拠になる。終端と同じ整数値を先に読んだ場合も、現在の述語は終了通知を待たずに成立する。直後に `requestHide()` を呼ぶテストには、表示中に非表示要求を出して取りこぼす経路が残る。`ci-flaky-test-policy.md:27` は非進行を独立した条件にしている。 [Android の insets アニメーション通知](https://developer.android.com/reference/android/view/WindowInsetsAnimation.Callback)

**推奨修正**  
API 30 以上では、既存の `ImeSettleWaiting` が持つ IME の進行観測と通知欠落の扱いを再利用し、次の操作に進む条件へ加える。Compose への配送を保ち、API 29 での可視範囲との一致と 300 ms の安定判定も維持する。失敗履歴には、高さの不一致と遷移中を区別できる情報を残す。

### [🟡 Minor] MAUI の通常サイズで IME 表示後の比較だと確認できない

**該当箇所** `evidence/redelivery-maui-measurement.log:3`

**問題点**  
追加ログで、表に載る器と `Entry` の座標を追跡できる。360×560dp では `Entry` と背景が 51 px 移動したことも読める。一方、393×829dp の 2 ビルドでは、「前」と「後」で記録された全座標が同じで、IME の境界や可視範囲の値がない。この記録では、IME が表示されたまま位置が変わらなかった場合と、IME が出ていなかった場合を区別できない。

**推奨修正**  
393×829dp の両ビルドについて、同じ測定回の IME 上端またはウィンドウの可視範囲の下端を抜粋ログに追記する。その観測値から、IME が表示され、`Entry` が見えている状態で座標を比較したことをたどれるようにする。

## アクションプラン

1. IME の非進行を確認してから次の要求に進むようテストを修正し、API 29 と API 36 で対象テストを再確認する。
2. MAUI の通常サイズの比較に、IME が表示されていたことを示す同じ測定回の観測値を補う。

## 突き合わせ結果

ホスト側は `review-003.md` (APPROVED、Suggestion 1)。Major の 1 件で両者の判断が割れた (ホスト側は「そろって動かないことを見れば足りる」)。

| 指摘 | 採否 | 対応 |
|---|---|---|
| Major: 高さが一致しても、動きの終わりを確認できない | 採用 | 自律判断 (根拠: 判断の優先順 2 — `kasane/handbook/cross/ci-flaky-test-policy.md` が、動きが走っていないことを独立した条件にしている)。観測してみると、API 29 では高さが終わりの値に届いてから動きが終わるまで 58 ミリ秒あり、指摘のとおりだった。Compose が持つ動きの始めと終わりの高さ (`imeAnimationSource` / `imeAnimationTarget`) が同じになることを、待ちの条件に足した。OS の通知を自分で受ける形 (`ImeSettleWaiting`) より短く、API 29 でも同じ形で読める。観測した値は `evidence/keyboard-transition-observation.log` |
| Minor: MAUI の通常サイズで、キーボードが出ていたことが分からない | 採用 | 測り直し、キーボードの有無と上端を `evidence/redelivery-maui-measurement.log` に足した |

採用 2・降格 0・未解決 0。ホスト側の Suggestion (実測の行を evidence に残す) も上のログで満たした。

レビューの回数は上限の 3 回に達した。残っていた Major は上のとおり規約に沿って直したので、修正の範囲だけをもう 1 回確かめて終える。
