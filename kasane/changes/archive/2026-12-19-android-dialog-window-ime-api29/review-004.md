# レビュー結果: android-dialog-window-ime-api29 (4 回目)

**日付**: 2026-12-19
**判定**: APPROVED
**対象**: 修正の範囲 `d49d31b..HEAD` (`bd32be6`)。全体の範囲は `6f46ffc..HEAD`

## サマリー
相方レビュー code-003 で採用した 2 件と、review-003 の Suggestion 1 件は、どれも解消している。修正は instrumented テストの待ちの条件と証跡だけで、製品コードと足場は変わっていない。Critical・Major・Minor は無く、Suggestion が 2 件ある。

## 照合した規約
- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/ci-flaky-test-policy.md` (状態遷移を観測する instrumented テストの待ち方を直した)
- `kasane/handbook/cross/test-execution.md` (全件の結果の報告)
- `kasane/handbook/cross/runtime-behavior-verification.md` (IME が絡む修正の証跡)
- `kasane/handbook/cross/verification-ci.md` (IME 系テストの既知の落ち方、CI の実行条件)
- `kasane/lessons/code-review.md` の L-001・L-002

ロードしたスキル: なし (パッケージの解決結果が「なし」)
相手の拠り所: 節なし

## 前回の指摘の確認

| 出どころ | 指摘 | 結果 |
|---|---|---|
| code-003 Major (採用) | 高さが一致しても、動きの終わりを確認できない | 解消。`assertSettled` の条件に、Compose が持つ動きの始めと終わりの高さが同じであることが加わった。`evidence/keyboard-transition-observation.log` の API 29 では、高さが 817 に届いた +630ms ではまだ動きの途中 (始め 0・終わり 817) で、+688ms に終わる。前の条件なら +630ms から安定を数え始め、新しい条件は +688ms から数える |
| code-003 Minor (採用) | MAUI の通常サイズで、キーボードが出ていたことが分からない | 解消。`evidence/redelivery-maui-measurement.log` の 8 行すべてにキーボードの有無があり、出ているときは上端もある。393×829dp の上端 1463 と 360×560dp の上端 789 は、別に測った `evidence/ime-measurement.log` の見えている範囲の下端と一致する。部品の座標は前の版から変わっていない |
| review-003 Suggestion | API 36 の実測が evidence に無い | 解消。上の観測ログに API 29 と 36 の全行がある |

## テストの結果の突き合わせ
端末は使っていない (依頼どおりの静的レビュー)。instrumented テストのコードが 2 つのモジュールともコンパイルできることだけ確かめた。`evidence/test-results.md` を `test-execution.md` の全件実行の表と行ごとに突き合わせた。

| ルート | 記録 |
|---|---|
| ios/ | 流していないと明記 (統合確認が流す) |
| android/ (JVM) | 109 件、skip 0、失敗 0。その後に変わったのは instrumented テストのコードだけ |
| android/ (instrumented) | 全件は `3f92a55` の時点。API 29: 391 + 56 件、skip 14、失敗 0。API 36: 391 + 56 件、skip 1、失敗 0。直した版では、足したテストのクラス 2 つ (3 件 + 4 件) を両方の API で 3 回ずつ流し、毎回通ったと記録 |
| kmp/ | 流していないと明記 (同上) |
| maui/ | 流していないと明記 (同上) |
| maui/android/native/ | 流していないと明記 (同上) |
| maui/macios/native/ | 流していないと明記 (同上) |

HEAD での instrumented の全件は流れていない。直した補助を使うのは流し直した `ComposeDialogWindowInsetsTests` だけなので、指摘にしない。この change の完了は、HEAD を含む統合確認の全ルートの結果で判定する。

## 確認した観点
- **仕様充足**: 修正の範囲で製品コード・`proposal.md`・`specs/`・`tasks.md` は変わっていない。deviation.md は無く、記録の無い乖離も見つからない
- **待ちの条件**: 「合意」(見えている範囲の高さと中身の高さの一致)・「非進行」(動きの始めと終わりが同じ)・「安定」(300 ミリ秒) が別々の条件としてそろい、`ci-flaky-test-policy.md` の 3 要素に対応する
- **条件が満たされないまま残らないか**: 使っている版 (Compose 1.8.1) の処理をバイトコードで読んだ。中身の高さを最後の値にする経路では、動きの始めの高さも同じ insets で更新される。例外は長さ 0 の動きが終わる場合だが、そのときは中身の高さも更新されない。動いていないのに始めと終わりが食い違ったまま残り、新しい条件だけが原因で時間切れになる経路は見つからなかった
- **早すぎる成立が無いか**: 動きの準備から insets の配送までの間は、始めと終わりが同じ値になる。観測ログの API 36 の +496ms と +1142ms がこれに当たる。このとき中身の高さは古いままで、見えている範囲の高さと食い違うので成立しない
- **API 29 で引っ込めるとき**: Compose は動きを経ずに 0 になる (観測ログの +1047ms)。この場面の非進行の条件は常に成り立ち、判定は合意と 300 ミリ秒の安定による。表示中に出した非表示の要求が取りこぼされる既知の経路は、出し終わりの待ちで防げているので、問題としない
- **判別力**: 条件は足しただけなので、取り付けを外したビルドや最初の配り直しを外したビルドで落ちる結論は変わらない。取り付けが無いと中身の高さが 0 のままで、合意が成り立たない
- **`ImeSettleWaiting` を使わない判断**: あちらは API 30 以上に限られ、通知の受け口を画面の `decorView` に付ける。Compose の値を読む形は API 29 でも同じに書け、insets の配送に手を加えないので妥当と見る
- **診断**: 履歴に中身の高さ・動きの始めと終わりが残り、高さの不一致と動きの途中を区別できる
- **テストの規約**: skip・無効化の印は無い。重なるテストや旧い表明は無い。値の読み取りは main の上で行う
- **コメント**: 単独で読め、作業文書への参照や履歴の記述は無い (1 か所の言葉の古さは下の Suggestion)
- **lint**: comment-policy・ci-skip・local-path・identity で違反なし

## 指摘事項

### [🔵 Suggestion] アニメーションを切った条件で、新しい待ちを確かめた記録が無い
**該当箇所**: `.github/workflows/verify-android-instrumented.yml:211`、`kasane/changes/android-dialog-window-ime-api29/evidence/keyboard-transition-observation.log`
**問題点**: CI の instrumented は API 36 で、アニメーションを無効にして走る。新しい条件は動きの状態を読むが、手元の観測ログは動きがある条件のもので、3 回ずつの実行がどちらの条件かも記録に無い。コードの読みでは無効にしても成立するが、実測ではない。
**推奨修正**: API 36 でアニメーションの倍率を 0 にして `ComposeDialogWindowInsetsTests` を 1 回流し、件数を `evidence/test-results.md` に 1 行足す。無効のときに始めと終わりの高さが食い違ったまま残るなら、時間切れで落ちるので結果が分かれる。任意で、統合確認か CI の結果で代えてもよい。

### [🔵 Suggestion] 安定の時間の説明が、前の条件のまま残っている
**該当箇所**: `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/support/KeyboardObservation.kt:103`
**問題点**: `STABLE_MILLIS` の説明は「高さが変わらないまま続いたら、出入りが終わったと認める時間」とあり、終わりを安定の時間で見分けるように読める。`assertSettled` の説明では、終わりは動きの始めと終わりの高さで見分ける。
**推奨修正**: 「落ち着いたと認めるまでに、待ちの条件が成り立ち続ける時間 (ミリ秒)」のように、条件の全体に掛かる説明にする。

## アクションプラン
1. 統合確認で、HEAD を含む全ルートの結果を確かめる (もともとの取り決め)
2. アニメーションを切った条件での 1 回の確認と、説明の 1 行の直しは任意
