# 自律実行の状態: backlog-20261219

実行: 1 回目 (開始 2026-12-19 / 起点 `develop` `6d66949`)

| 項目 | 状態 | ブランチ | マージの SHA | 備考 |
|---|---|---|---|---|
| android-dialog-window-ime-api29 | 完了 | `autopilot/backlog-20261219--android-dialog-window-ime-api29` | `0ee95ab` | Android 10 以下では、キーボードが出ても OS が insets を配り直さず、ダイアログの中身が読むキーボードの高さが 0 のままだった。見えている範囲が変わったら Dialog の器が配り直すようにし、Android 11 以上と同じく高さが届くようにした (保留のあと、オーナーが案 A を選んだ) |
| tidy-ios-presentation-internals | 完了 | `autopilot/backlog-20261219--tidy-ios-presentation-internals` | `8a283e8` | 提示前に閉じられたときの撤去の判定が 2 か所にあったのを 1 か所にまとめ、撤去の完了を待つ間に器が解放されても結果が届くことをテストで固定した |
| add-ios-layout-case-approved-diff | 完了 | `autopilot/backlog-20261219--add-ios-layout-case-approved-diff` | `8cb895d` | iOS のレイアウトのテストが共通ケース表の `approvedDiff` を読み飛ばしていた。書かれたフィールドだけを上書きし、記録の欠けは失敗させ、両 OS の自己テストで固定した |
| docs-refresh-scribe-unfilled-report | 完了 | `autopilot/backlog-20261219--docs-refresh-scribe-unfilled-report` | `af6edc8` | docs-refresh にサブエージェントが未記入で返した箇所を受け取る段が無かった。報告項目に「未記入の箇所とその理由」を足し、1 回の再委譲・ユーザーへの確認・ハッシュの旧値保持・完了サマリの一覧で拾うようにした |
| fix-wait-published-unreachable-arm | 完了 | `autopilot/backlog-20261219--fix-wait-published-unreachable-arm` | `9f97e18` | Maven Central の公開待ちが、照会の 1 回の失敗でリリースを失敗させていた。照会の失敗を状態値 `UNRESOLVED` で返し、公開待ちだけが同じ deployment の連続 2 回までを吸収し、3 回目で失敗する |
| add-release-script-selftests-to-lint | 完了 | `autopilot/backlog-20261219--add-release-script-selftests-to-lint` | `1810f6f` | `release.yml` の書き間違いが本番のリリースまで見つからなかった。lint job に全 workflow の構文検査 (actionlint) を足した。タグ照合のスクリプト化は取り下げた |
| fix-layout-contract-gaps | 完了 | `autopilot/backlog-20261219--fix-layout-contract-gaps` | `a0acf04` | レイアウトの契約のあいまいな 3 か所 (比率の無限大・添付を書き換えて効く期限・どこに付けた添付が読まれるか) を今の動きに合わせて文書で確定し、比率の無限大が未指定になることを両 OS のテストで固定した |
| map-multi-display-scenario-ids | 完了 | `autopilot/backlog-20261219--map-multi-display-scenario-ids` | `5b9378f` | 重ね出しの契約で 2 つのケースに 3 つの Scenario ID がまとめて書かれ、対応が読めなかった。ID ごとの「ID / 操作 / 観察結果」の表にした |
| align-android-content-insets-meaning | 完了 | `autopilot/backlog-20261219--align-android-content-insets-meaning` | `c9ce0b1` | Android の中身には、器の位置によらずウィンドウ全体に対するシステムバーの幅が届き、重なりが届く iOS と意味が違うことが、どこにも書かれていなかった。違いと使い分けを文書に書き、届く値を View と Compose のテストで固定した |
| strip-adr-ids-from-ios-public-docs | 蒸留中 | `autopilot/backlog-20261219--strip-adr-ids-from-ios-public-docs` | `4aa6cbb` | 利用者から見える doc コメントに、開発用の設計判断の番号 (ADR ID) が残っていた。4 形態 (MAUI の橋渡しと KMP 委譲用の Interop クラスを含む) の 233 宣言・278 行から消し、機能と契約の説明だけにした |
