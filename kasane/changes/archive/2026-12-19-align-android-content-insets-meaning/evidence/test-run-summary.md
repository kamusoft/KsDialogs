# テスト実行の記録 (2026-12-19)

## 実行した範囲

| ルート | コマンド | 件数と結果 |
|---|---|---|
| android/ (instrumented、エミュレータ API 36 を 2 台) | 2 つの APK (`:ksdialogs-core`・`:ksdialogs`) を `am instrument -e numShards 2 -e shardIndex <0〜1>` で分けて全件 | 4 回の実行がすべて `OK` (173 + 215 + 29 + 24 = 441 件、失敗 0)。実行に約 10 分 |
| android/ (instrumented、エミュレータ API 29) | `am instrument -e class <クラス>` で、足したテストのある 2 クラスだけ | `DialogPresentedWindowTests` は `OK (4 tests)`、`ComposeDialogWindowInsetsTests` は `OK (1 test)` |

この項目では実行していないルート: ios/・android/ (JVM)・kmp/・maui/・maui/android/native/・maui/macios/native/ と、API 29 の instrumented の全件。本体のコードを変えておらず、変えたのは concepts の文書と instrumented のテスト 2 件だけのため。統合確認と、委任状の完了条件 3 が回す。

足したテスト:

- `DialogPresentedWindowTests.中身の_View_に届くシステムバーの幅は置き場所によらずウィンドウ全体の値になる`
- `ComposeDialogWindowInsetsTests.中身の_composable_から読めるシステムバーの幅は置き場所によらずウィンドウ全体の値になる`

## 器が insets を加工すると落ちることの確認

`DialogContentHolder` に、上のバーの分を差し引いた insets を中身へ渡す処理を一時的に入れて (中身が上のバーと重ならないときに、iOS と同じ「重なり」を渡した形)、足したテストのある 2 クラスを API 36 と API 29 で 1 回ずつ流し、元に戻した。どちらの API でも足した 2 件だけが落ち、届いた値は API 36 で上 0・下 63 (期待は上 132・下 63)、API 29 で上 0・下 132 (期待は上 83・下 132) だった。既存の 3 件は通り、この違いを見分けない。この確認の後に変えたのは、Compose のテストの中身の大きさを画面から計算する形にした点だけで、判定は同じである。

## lint

`scripts/` の 8 本 (local-path-lint・identity-lint・comment-policy-lint・doc-structure-lint・scenario-id-coverage・ci-skip-lint・readme-example-lint・install-example-lint) はすべて違反なし。

## 修正サイクル

review-001 の指摘の修正は文書と実測の記録だけで、テストと本体のコードは変えていない。上の実行結果をそのまま使う。lint は流し直し、8 本とも違反なし。
