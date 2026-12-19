# レビュー結果: strip-adr-ids-from-ios-public-docs (2 回目)

**日付**: 2026-12-19
**判定**: APPROVED

## サマリー

review-001 の指摘は解消した。修正で変わったのは `evidence/test-result.md` の記載と `review-001.md` の追加だけで、ソースは変わっていない。新しい指摘は無い。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/test-execution.md` (テスト結果の報告・変更の完了判定)
- `kasane/lessons/code-review.md` (L-002)

ロードしたスキル: ksn-review
相手の拠り所: 節なし

## 確認した観点

見たのは修正の範囲 (`111e56c..ef3b09a`) だけ。ソースの判定は review-001 の結果をそのまま使い、テストは流し直していない。

### 前回の指摘の解消

| review-001 の指摘 | 確認した結果 |
|---|---|
| instrumented テストの「スキップ 0 件」が事実と合わない | 解消。`evidence/test-result.md:3` は「失敗は 0 件」に、`:9` の skipped は「集計していない」になった。集計していない理由と、`PB_SB_04` が API 30 以上で必ずスキップされることは `:17` にある |
| API 29 の未実行が書かれていない | 解消。`:18` に、API 36 だけで流したことと、API 29 で流していない理由がある |

### 修正が持ち込んだ問題

- 直した記載は、review-001 で確かめたログとテストのコードに合っている
- 件数・failures とほかのルートの行は変わっていない

### テスト結果の扱い

全件実行表の 7 ルートは、件数と failures がそろっている。instrumented テストは API 36 の結果だけで、API 29 は未実行のまま残る。変更が doc コメントだけなので、この change の承認には API 29 の実行を求めない。この承認は、API 29 を含めた全件成功を認めるものではない。

## 指摘事項

なし

## アクションプラン

なし
