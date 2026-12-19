# レビュー結果: android-dialog-window-ime-api29 (2 回目)

**日付**: 2026-12-19
**判定**: APPROVED
**対象**: 修正の範囲 `e31fead..HEAD` (`3f92a55`)。全体の範囲は `6f46ffc..HEAD`

## サマリー
前回の指摘 (review-001 の Minor 1 件と、相方レビュー code-001 で採用した 4 件) は、どれも解消している。修正はテストの待ち方・証跡・蒸留の草稿だけで、製品コードは変わっていない。修正が持ち込んだ重い問題は無く、新しい指摘は蒸留の草稿の Minor 1 件と、テストの Suggestion 1 件。

## 照合した規約
- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/ci-flaky-test-policy.md` (状態遷移を観測する instrumented テストの待ち方を直した)
- `kasane/handbook/cross/test-execution.md` (全件の結果と skip の内訳の報告)
- `kasane/handbook/cross/runtime-behavior-verification.md` (IME が絡む修正の証跡)
- `kasane/lessons/code-review.md` の L-001・L-002 (review-001 は「無い」と書いているが、実際にはある。今回あてた)

ロードしたスキル: なし (パッケージの解決結果が「なし」)
相手の拠り所: 節なし

## 前回の指摘の確認

| 出どころ | 指摘 | 結果 |
|---|---|---|
| review-001 Minor | 使っていない `ViewGroup` の import | 解消。import が消えている |
| review-001 Suggestion | `onMain` が 2 つある | 残っている。この change で直さなくてよいとした任意の指摘なので、問題にしない |
| code-001 Major | キーボードの高さが変わり続けていても「落ち着いた」と判定できる | 解消。前回の読みと高さが違う回は述語が偽になり、`InstrumentedStateSettling.awaitSettled` がそこから 300 ミリ秒を数え直す。中身が読む値との一致も同じ間続くことを求める。1 か所だけ、中身の値を見ない待ちが残る (下の Suggestion) |
| code-001 Major | MAUI の前後の証跡に器の位置が無い | 解消。器の画面上とウィンドウの中の上下端・ウィンドウのずれ・`Entry` の上下端が、2 つの画面 × 2 つのビルドで並んだ。−51 のずれは器・`Entry`・ナビゲーションバーの地色のどれとも合い、`Entry` の値は直す前の `evidence/ime-measurement.log` とも一致する |
| code-001 Minor | 件数に skip が混ざる | 解消。モジュールと API ごとに総数・判定した数・skip・失敗が分かれた。skip の数はテストコードの `assumeTrue` から数えた数 (API 29 で 14 件、API 36 で 1 件) と一致する |
| code-001 Minor | 草稿が `adjustResize` を選ぶ条件を広く書いている | 指摘の点は解消 (表示中のスクロールする器に限った)。書き直した文の時点の条件に、新しい指摘が 1 件ある (下の Minor) |

## テストの結果の突き合わせ
このレビューではテストもビルドも流していない (依頼どおりの静的レビュー)。`evidence/test-results.md` を `test-execution.md` の全件実行の表と行ごとに突き合わせた。

| ルート | 記録 |
|---|---|
| ios/ | 流していないと明記 (統合確認が流す) |
| android/ (JVM) | 109 件、skip 0、失敗 0 |
| android/ (instrumented) | API 29: 391 + 56 件、skip 14、失敗 0。API 36: 391 + 56 件、skip 1、失敗 0 |
| kmp/ | 流していないと明記 (同上) |
| maui/ | 流していないと明記 (同上) |
| maui/android/native/ | 流していないと明記 (同上) |
| maui/macios/native/ | 流していないと明記 (同上) |

流していない 5 ルートは、統合確認が全ルートを流す取り決めなので指摘にしない。この change の完了は、その結果を待って判定する。

## 確認した観点
- **仕様充足**: 全体の範囲で `proposal.md`・`specs/` は変わっていない。`tasks.md` はチェックだけが変わり、2.2 の MAUI の条件は今回の証跡で満たされた。deviation.md は無く、記録の無い乖離も見つからない。製品コードは `e31fead` のままで、オーナーの判断 (案 A) とも食い違わない
- **待ち方の修正**: 期待値の決め方と時間 (300 ミリ秒・10 秒) は spec のまま。述語は厳しくなる方向にだけ変わったので、直す前のビルドで落ちることを示した記録 (高さ 0 のまま一致しない) の判別力は失われない。最初の 1 回は必ず偽になるが、待ちが 1 周延びるだけ。高さの読みと記録は main で行っている
- **テストの規約**: 共通の待ちと観測履歴を使い、時間切れには履歴を添える。skip・無効化の印は無い。足したテストは同じ対象のファイルにあり、重なるテストや旧い表明は無い
- **コメント**: 直した KDoc と定数の説明は実装と合い、単独で読める。作業文書への参照や履歴の記述は無い
- **lint**: comment-policy・ci-skip・local-path・identity で違反なし
- **ADR**: 修正の範囲に設計の変更が無いため、前回の照合 (衝突なし) をやり直していない

## 指摘事項

### [🟡 Minor] 草稿が、OS が扱いを選ぶのは「ダイアログを開いた時点」だけと読める
**該当箇所**: `distill-drafts.md:38`
**問題点**: 書き直した文は「ダイアログを開いた時点で中身に表示されていると」を条件にしている。OS の `ViewRootImpl` は、最初のレイアウトのほかに、ウィンドウの中の View の表示状態 (`visibility`) が変わったときにも、表示中のスクロールする器の有無を見て選び直す (`mFirst || mAttachInfo.mViewVisibilityChanged` の分岐。手元の API 37 の SDK のソースで確かめた。API 29 のソースと端末では確かめていない)。開いた後に一覧を表示に切り替える中身では、途中から `adjustResize` 相当に変わりうるが、この文からは変わらないと読める。文書の事実の範囲の問題で、実装と spec には影響しない。
**推奨修正**: 蒸留で反映するときに、「開いた時点」に限る書き方をやめ、「中身に表示されていると、OS は〜を選ぶ。開いた後に View の表示・非表示を切り替えたときにも選び直す」のように書く。

### [🔵 Suggestion] 重ね出しのテストの下のダイアログだけ、中身の値を見ずに次へ進む
**該当箇所**: `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/ComposeDialogWindowInsetsTests.kt:99`
**問題点**: `lower.keyboard.assertSettled` は、見えている範囲から求めた高さだけを見る。Android 11 以上で見えている範囲が先に最後の値になる場合、出る動きの途中で上のダイアログを重ねうる。相方レビューへの対応の説明 (中身が読む値との一致も求めるので、動いている間は抜けない) は、この 1 か所には当たらない。上のダイアログの判定は落ち着いた値で行うので、誤って通ることはない。
**推奨修正**: `lower.assertReadableKeyboard(shown = true, …)` に替えると、ほかの待ちと同じ条件に揃う。任意。

## アクションプラン
1. 蒸留で `distill-drafts.md` を反映するときに、選び直しの条件を直す (実装への差し戻しは要らない)
2. 下のダイアログの待ちを揃えるのは任意
