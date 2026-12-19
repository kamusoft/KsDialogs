---
scope: impl
kind: pain
severity: normal
count: 1
first-seen: 2026-12-19
last-seen: 2026-12-19
evidence:
  - strip-adr-ids-from-ios-public-docs (instrumented テストの結果を `am instrument` の `OK (N tests)` から集計し、スキップの数が出力に無いのに証跡へ「0 件」と書いた。review-001 の指摘 1 で、API 36 では必ずスキップされるテストが少なくとも 1 件あると分かった)
---

## ルール文

テスト結果の表に failures・skipped の数を書くときは、使ったコマンドの出力か結果ファイルにその数が出ていることを確かめてから書く。数が出ない実行方法 (`am instrument` の `OK (N tests)` など) の欄は 0 にせず「集計していない」と書き、必ずスキップされると分かっているテストと、流していない API レベルを添える。守れたかは、表の数がすべてログか結果ファイルの行を指せることから判定する。

## 経緯

- 2026-12-19 strip-adr-ids-from-ios-public-docs: 変更は doc コメントだけで結果には影響しなかったが、archive に残る記録が「旧経路のテストも通った」と読める状態だった。近縁: code-review L-002 (全件実行表との行ごとの突き合わせ。この誤りはその突き合わせで見つかった)、impl L-001 (証跡の説明文を実体から書く)
