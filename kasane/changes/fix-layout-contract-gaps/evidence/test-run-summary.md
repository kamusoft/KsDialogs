# テスト実行の記録 (2026-12-19)

## 全件実行

| ルート | コマンド | 件数と結果 | 起点との差 |
|---|---|---|---|
| ios/ (Simulator: iPhone 17 / iOS 27) | `xcodebuild test -scheme KsDialogs -destination 'platform=iOS Simulator,id=<udid>' -collect-test-diagnostics never` | Swift Testing: `Test run with 423 tests in 69 suites passed after 35.576 seconds` / XCTest: `Executed 0 tests` / `** TEST SUCCEEDED **` | 422 → 423 (+1) |
| android/ (instrumented、エミュレータ API 36 を 2 台) | 2 つの APK (`:ksdialogs-core`・`:ksdialogs`) を `am instrument -e numShards 2 -e shardIndex <0〜1>` で分けて全件 | 4 回の実行がすべて `OK` (171 + 213 + 28 + 24 = 436 件、失敗 0)。APK のビルドを含めて 9 分 12 秒 | 435 → 436 (+1) |

この項目では実行していないルート: android/ (JVM)・kmp/・maui/・maui/android/native/・maui/macios/native/。本体のコードを変えておらず、変えたのは concepts の文書と、上の 2 ルートのテスト 1 件ずつだけのため。API 29 のエミュレータでの instrumented も回していない。これらは統合確認と、委任状の完了条件 3 が回す。

足したテスト:

- iOS `DialogAttributeSupplyTests`「比率の無限大は 1 へ丸めず未指定として扱われる」
- Android `DialogAttributeSupplyTests.比率の無限大は_1_へ丸めず未指定として扱われる`

## 判定の順序を変えると落ちることの確認

両 OS の `DialogLayout` で、比率の丸めから非有限の判定だけを一時的に外して (+Infinity が 1 に丸められる状態にして) `DialogAttributeSupplyTests` (各 9 件) を 1 回実行し、元に戻した。落ちたのはどちらの OS でも足したテスト 1 件だけで、Android では期待 `(x 60.0, y 310.0, w 280.0, h 180.0)` に対して実測 `(x 0.0, y 0.0, w 400.0, h 800.0)` だった。既存の無効値のテストが使う NaN は、この順序の違いを見分けない。

## lint

`scripts/` の 8 本 (local-path-lint・identity-lint・comment-policy-lint・doc-structure-lint・scenario-id-coverage・ci-skip-lint・readme-example-lint・install-example-lint) はすべて違反なし。

## 修正サイクル

review-001 の指摘の修正は concepts の文言だけなので、上の全件実行の結果をそのまま使う (流し直していない)。
