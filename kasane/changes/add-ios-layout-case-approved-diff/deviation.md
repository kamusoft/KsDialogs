# Deviation: add-ios-layout-case-approved-diff

- 蒸留時に反映: concepts・`core/architecture/layout-case-table.md`「OS 差の統制 (`approvedDiff`)」 — 記録の欠けたエントリを「無効」とだけ書いている。両 OS のローダーが自分の OS のエントリだけを検査し、`reason` / `approvedBy` が無い・空文字・`null` なら表の読み込みごとテストを失敗させること (無視して共通の期待値を使うのではないこと) を書き足す
