# レビュー結果: tidy-ios-presentation-internals (1 回目)

**日付**: 2026-12-19
**判定**: APPROVED

## サマリー

対象は `fb02dba..HEAD` (本体 1 ファイル・テスト 1 ファイル・証跡 1 ファイル)。exploration.md の決定事項どおり、提示前の撤去を `beginPresentation()` の仕事の先頭のガードへ一本化し、撤去の完了を待つ間の器の解放を固定するテストを 1 本足している。挙動の変化は見つからず、足したテストは対象の機構を外すと落ちる。指摘は無い。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/test-execution.md` (テストの実行と結果の報告)
- `kasane/handbook/cross/ci-flaky-test-policy.md` (`ios/Tests/**` で状態遷移を観測するテスト)
- `kasane/handbook/cross/runtime-behavior-verification.md` (表示 / dismiss に関わる変更。不具合の修正ではないので、実環境での再現の要求は対象外と判断)
- `kasane/decisions/core/0017-animation-hooks-transition-attachment.md` (accepted)
- `kasane/lessons/code-review.md` (L-001・L-002)

ロードしたスキル: ksn-review のみ (config で解決した追加のスキルは無し)
相手の拠り所: 節なし

## 実行したテスト

| 実行 | 結果 |
|---|---|
| ios/ 全件 (iOS Simulator) | Swift Testing: 422 tests in 69 suites passed / XCTest: 0 tests / TEST SUCCEEDED |
| 改変 1: 完了通知の閉包の `[weak self]` を強参照にし、`DialogTransitionTests` を実行 | 36 本中 1 本が失敗。足したテストの「完了通知の保留は器を生かし続けない」の待ち |
| 改変 2: 先頭のガードから `!isResultSettled` を外し、`DialogTransitionTests` を実行 | 36 本中 2 本が失敗。「提示が動き出す前の報告では…」「観察が付かないまま確定した場合も…」 |

改変はリポジトリの外に置いた複製で行い、作業ツリーのコードは変えていない。落ちたテストは `evidence/test-run-summary.md` の記述と一致した。

全件実行表の残りのルートは、このレビューでは実行していない。

| ルート | 扱い |
|---|---|
| maui/macios/native/ | 実装側の証跡に 17 tests passed とある。再実行はしていない |
| android/・android/ (instrumented)・kmp/・maui/・maui/android/native/ | 未実行。委任状の取り決めで統合確認が回す。証跡も未実行と明記しており、全件成功とは主張していない |

## 確認した観点

**仕様充足**
- 決定事項の 1 (一本化): `beginLifecycle()` の確定済みの分岐と `scheduleImmediateRemoval()` は消えており、参照も残っていない。「1 度譲ってから撤去する」理由のコメントはガードへ移っている (`ios/Sources/KsDialogs/Presentation/DialogContainerViewController.swift:361`)
- 決定事項の 4 (テスト): 完了通知を保留したまま器を手放し、配送の時点で器が解放済みであることを確かめている (`ios/Tests/KsDialogsTests/DialogTransitionTests.swift:582`)
- 行わないと決めた 2 (覆いの同期開始) と 3 (実描画テスト) には手を付けていない
- 足場の exploration.md は実装のコミットで書き換えられていない。無断の逸脱も無い

**挙動が変わっていないこと**
- 撤去の時期: 変更前も変更後も `Task { @MainActor }` で 1 度譲ってから `finishRemoval()` へ進む
- 撤去の回数: 仕事が動き出す前に `handleSettled()`・`handleCallerCancellation()`・`handleHostLost()` が先に撤去しても、`isRemovalRequested` が 2 回目を止める
- 仕事が `lifecycleTask` に入ったことで、`finishRemoval()` が実行中の自分を取り消す。その後に中断点は無く、`onDismissRequest` の先で同期に `Task.isCancelled` を読む箇所も無いので、影響しない
- core/ADR-0017 の「提示前 (created / attached) の閉鎖信号は両フックとも実行せず演出なしで撤去・配送する」を保っている

**テスト**
- 既存の「器が解放されてもラッチ済みの結果は配送される」は撤去を要求する前の解放、PB-TR-10 は器が生きている間の保留を見ている。足したテストの要求後の解放とは重ならない
- 置き場は同じ対象の既存のスイートで、待ち合わせは共通の `DialogTestWaiting` を使っている。「配送されない」「配送が重ならない」は記録の件数で見ている
- テストの手抜き・スキップの追加は無い

**設計品質**
- 新しい抽象や公開 API の変更は無く、分岐とメソッドが 1 つずつ減っている
- コメントは単独で読め、禁止された参照・履歴記述を足していない。`scripts/comment-policy-lint.py` は禁止 0 件で、要確認の行に今回足した行は無い
- 入力検証・機密情報に関わる変更は無い。器を強く保持し続ける経路も増えていない

## 指摘事項

なし

## アクションプラン

なし。未実行のルートは統合確認で件数を確かめる。
