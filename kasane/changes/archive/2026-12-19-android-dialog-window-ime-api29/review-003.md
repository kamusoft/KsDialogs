# レビュー結果: android-dialog-window-ime-api29 (3 回目)

**日付**: 2026-12-19
**判定**: APPROVED
**対象**: 修正の範囲 `3f92a55..HEAD` (`d49d31b`)。全体の範囲は `6f46ffc..HEAD`

## サマリー
review-002 の 2 件と、相方レビュー code-002 で採用・一部採用した指摘は、どれも解消している。修正はテストの待ち方・証跡・蒸留の草稿だけで、製品コードと足場は変わっていない。Critical・Major・Minor は無く、待ち方の根拠にした実測値の置き場について Suggestion が 1 件ある。

## 照合した規約
- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/ci-flaky-test-policy.md` (状態遷移を観測する instrumented テストの待ち方を直した)
- `kasane/handbook/cross/test-execution.md` (全件の結果と skip の内訳の報告)
- `kasane/handbook/cross/runtime-behavior-verification.md` (IME が絡む修正の証跡)
- `kasane/lessons/code-review.md` の L-001・L-002

ロードしたスキル: なし (パッケージの解決結果が「なし」)
相手の拠り所: 節なし

## 前回の指摘の確認

| 出どころ | 指摘 | 結果 |
|---|---|---|
| review-002 Minor、code-002 Minor | 草稿が、OS が扱いを選ぶ時点をダイアログを開いたときに限っている | 解消。`distill-drafts.md:38` が、開いた後に View の表示・非表示が切り替わったときも挙げている |
| review-002 Suggestion | 重ね出しの下のダイアログだけ、中身の値を見ずに進む | 解消。見えている範囲だけを見る待ちが無くなり、高さの待ちはすべて `KeyboardObservation.assertSettled` の 1 つになった |
| code-002 Major (一部採用) | 高さが安定しても、キーボードの動きの終わりを確認できない | 採用した範囲は解消。動きの通知を取り付けない判断も妥当と見る (下の「待ち方」) |
| code-002 Minor | MAUI の表を元の測定行まで追えない | 解消。`evidence/redelivery-maui-measurement.log` の 8 行と表の値がすべて一致する。ずれ −51 は、器・`Entry`・ボタン・地色の View のどれから求めても同じ。`Entry` の値は、直す前に別に測った `evidence/ime-measurement.log:78-83` とも一致する |
| code-002 Minor | API 29 の skip の理由を一括にしている | 解消。`assumeTrue` の条件をテストコードで数え直し、API 30 以上が 11 件 (Dialog 5・明暗 1・Loading 2・Toast 2・Toast の IME 1)、API 31 以上が 1 件、API 35 以上が 2 件で、合計 14 件と一致した。API 36 の 1 件も合う |

## テストの結果の突き合わせ
端末は使っていない (依頼どおりの静的レビュー)。instrumented テストのコードが 2 つのモジュールともコンパイルできることだけ確かめた。`evidence/test-results.md` を `test-execution.md` の全件実行の表と行ごとに突き合わせた。

| ルート | 記録 |
|---|---|
| ios/ | 流していないと明記 (統合確認が流す) |
| android/ (JVM) | 109 件、skip 0、失敗 0。その後に変わったのは instrumented テストのコードだけ |
| android/ (instrumented) | 全件は `3f92a55` の時点。API 29: 391 + 56 件、skip 14、失敗 0。API 36: 391 + 56 件、skip 1、失敗 0。HEAD では、足したテストのクラス 2 つ (3 件 + 4 件) を両方の API で 3 回ずつ流し、毎回通ったと記録 |
| kmp/ | 流していないと明記 (同上) |
| maui/ | 流していないと明記 (同上) |
| maui/android/native/ | 流していないと明記 (同上) |
| maui/macios/native/ | 流していないと明記 (同上) |

HEAD での instrumented の全件は流れていない。記録にそう書いてあり、直した補助を使うのは流し直した `ComposeDialogWindowInsetsTests` だけなので、指摘にしない。この change の完了は、HEAD を含む統合確認の全ルートの結果で判定する。

## 確認した観点
- **仕様充足**: 修正の範囲で製品コード・`proposal.md`・`specs/`・`tasks.md` は変わっていない。deviation.md は無く、記録の無い乖離も見つからない。オーナーの判断 (案 A) とも食い違わない
- **待ち方**: 述語は「キーボードの有無が目的どおり」「高さが前回の読みと同じ」「中身が読む高さが実際の高さと同じ」の 3 つが 300 ミリ秒続くこと。3 つ目と 2 つ目から、中身が読む高さも動いていないことになる。Compose の高さが動きに合わせて変わる間は実際の高さとそろわないので、出る途中でも引っ込む途中でも成立しない。`ci-flaky-test-policy.md` の「合意・非進行・安定」を満たす
- **判別力**: 取り付けを外したビルドでは、API 29 で実際の高さ 817 に対して中身の高さが 0 のままなので、この述語は成り立たない。最初の 1 回の配り直しだけを外した場合も、下のダイアログは見えている範囲の変化で届いて通り、上のダイアログで落ちる。どちらの A/B の結論も、待ちを 1 つにした後で変わらない
- **テストの規約**: 共通の待ちと観測履歴を使い、時間切れには両方の高さの履歴を添える。skip・無効化の印は無い。重なるテストや旧い表明は無い
- **コメント**: KDoc は実装と合い、単独で読める。作業文書への参照や履歴の記述は無い。使われなくなった import も無い
- **設計品質**: 引数で述語と説明を渡す形が無くなり、補助が単純になった。配り直しの仕組みと ADR の照合は、製品コードが変わっていないのでやり直していない
- **lint**: comment-policy・ci-skip・local-path・identity で違反なし

## 指摘事項

### [🔵 Suggestion] 待ち方の根拠にした API 36 の実測が evidence に無い
**該当箇所**: `second-opinion-code-002.md` の「突き合わせ結果」の 1 行目、`android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/support/KeyboardObservation.kt:54`
**問題点**: 動きの通知を取り付けない判断は、「Compose が読む高さは動きに合わせて少しずつ変わる」ことに基づく。その実測 (0 → 38 → 205 → … → 883) は突き合わせ結果の文中にだけあり、`evidence/` には測定行も測った条件も無い。判断の結論は変わらない。
**推奨修正**: 観測履歴の抜粋 (見えている範囲から求めた高さと中身の高さ、経過時間) が手元に残っていれば、`evidence/test-results.md` に数行足す。任意で、測り直しは要らない。

## アクションプラン
1. 統合確認で、HEAD を含む全ルートの結果を確かめる (もともとの取り決め)
2. 実測の抜粋を evidence に足すのは任意
