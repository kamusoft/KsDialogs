# テスト実行の記録 (2026-12-19)

## 全件実行

| ルート | コマンド | 件数と結果 | 起点との差 |
|---|---|---|---|
| ios/ (Simulator: iPhone 17 / iOS 27、`<udid>`) | `xcodebuild test -scheme KsDialogs -destination 'platform=iOS Simulator,id=<udid>' -collect-test-diagnostics never` | Swift Testing: `Test run with 422 tests in 69 suites passed after 37.095 seconds` / XCTest: `Executed 0 tests` / `** TEST SUCCEEDED **` | 421 → 422 (+1) |
| maui/macios/native/ (同じ Simulator) | `xcodebuild test -project KsDialogsMauiBridge.xcodeproj -scheme KsDialogsMauiBridge -destination 'platform=iOS Simulator,id=<udid>' -collect-test-diagnostics never` | Swift Testing: `Test run with 17 tests in 7 suites passed after 7.515 seconds` / `** TEST SUCCEEDED **` | — (`ios/` をローカルパッケージとして取り込むため) |

この項目では実行していないルート: android/・android/ (instrumented)・kmp/・maui/・maui/android/native/。変更は ios/ の内部実装とテストだけで、公開 API を変えていない。これらは統合確認が回す。

足したテストは `DialogTransitionTests` の「撤去の完了通知を待つ間に器が解放されてもラッチ済みの結果は配送される」。

## 繰り返し実行

`-only-testing:KsDialogsTests/DialogTransitionTests -test-iterations 10` を 1 回の `xcodebuild` で実行した。`Test run with 36 tests in 1 suite passed after 113.833 seconds`。結果バンドルの `Repetition` は、引数つきの PB-TR-27 (結果が引数ごとにまとまる) を除く 35 本すべてで 10 回とも `Passed`。この後に変えたのは本体のコメントの文面だけ。

## 機構を外すと落ちることの確認

本体を一時的に書き換えて `DialogTransitionTests` (36 本) を 1 回実行し、元に戻した。

| 外したもの | 落ちたテスト |
|---|---|
| 完了通知の閉包の `[weak self]` (強参照にした) | 「撤去の完了通知を待つ間に器が解放されてもラッチ済みの結果は配送される」(器が解放されない) |
| `beginPresentation()` の先頭のガードの `!isResultSettled` | 「提示が動き出す前の報告では…」「観察が付かないまま確定した場合も…」 |

PB-TR-19 は 2 つ目の書き換えでも通る。factory の中で確定した結果は、結果チャネルの観察からの `handleSettled()` が先に撤去するため。一本化したガードの判定を固定しているのは、上の 2 本。
