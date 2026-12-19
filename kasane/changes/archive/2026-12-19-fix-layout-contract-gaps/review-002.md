# レビュー結果: fix-layout-contract-gaps (002 回目)

**日付**: 2026-12-19
**判定**: APPROVED

## サマリー

review-001 の指摘 1〜3 は解消した。直した文は実装と合っていて、新しい食い違いも見つからなかった。修正の範囲 (`63d39e0..abbba1c`) で変わったのは concepts の 2 文書の文言だけで、コードとテストに変更は無い。

## 照合した規約

- handbook: `cross/comment-policy.md` (always) のみ
- concepts の決まり: `kasane/concepts/rules.md`、ksn-core の `concepts.md`・`doc-structure.md`
- 決定: core/ADR-0015・cross/ADR-0014

ロードしたスキル: 追加なし (config の code-review は空)
相手の拠り所: 節なし

## 確認した観点

### 前回の指摘の解消

| 前回の指摘 | 直した箇所 | 実装との突き合わせ | 結果 |
|---|---|---|---|
| 1 (Minor): 「書き換えた添付は採用される」が show 引数の場合を含んで読める | `kasane/concepts/core/api/layout-semantics.md:98`・`:269` | show 引数の置き場所があれば、3 実装とも添付の置き場所を読まない (`ios/Sources/KsDialogs/Layout/DialogLayout.swift:44`、`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutSnapshot.kt:45`、`maui/KsDialogs.Maui/Internals/DialogGateway.cs:119`)。269 行目は、どちらを採るかと、添付の値をいつの時点で見るかが別の文に分かれ、添付が show 引数に勝つとは読めなくなった | 解消 |
| 2 (Suggestion): SwiftUI の並んだ View の扱いが書かれていない | 同 `:90` | 合流の順に左右される動き (`ios/Sources/KsDialogs/SwiftUI/DialogAttributeAttachment.swift` の `reduce`) を約束せず、「規定していない」と書いた。固定するテストも無いので合っている | 解消 |
| 3 (Suggestion): Compose の案内が `transition` に触れていない | `kasane/concepts/android/api/layout-surface.md:85` | `KsDialogAttributes` の 3 引数は同じ扱い (`android/ksdialogs/src/main/kotlin/jp/kamusoft/ksdialogs/compose/DialogAttributeCollector.kt` の `supply`) | 解消 |
| 4 (Suggestion): Loading と Toast の用語表が ViewModel にも添付できると書いている | 直していない | 変更前からの食い違いで範囲の外。前回も修正を求めていない | 申し送りのまま |

### そのほか

- 新しい食い違い: registration-show-semantics、iOS の layout-surface・dialog-surface の「外側が勝つ」は入れ子の場合に限って書かれていて、足した「並んだ View は規定していない」と矛盾しない。優先順位の節とも合う
- core の識別子: 足された文に platform 固有の識別子のバッククォートは無い
- 範囲: 修正の範囲に、指摘と関係のない変更は無い
- lint: `scripts/` の 8 本を実行し、違反なし
- テスト: 文言だけの修正なので流していない (前回の実行結果がそのまま有効)

## 指摘事項

なし

## アクションプラン

1. 蒸留か ksn-drift への申し送り: 前回の指摘 4 (`loading-semantics.md:21`・`toast-semantics.md:22`) と、指摘 3 のうち決定事項の対象外だった Android の dialog-surface・transition-surface への案内の追加
2. 蒸留への申し送り: layout-semantics の散文は 15611 字で、構造 lint が分割の検討を促している (違反ではない)
