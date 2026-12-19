# レビュー結果: map-multi-display-scenario-ids (1 回目)

**日付**: 2026-12-19
**判定**: APPROVED
**対象**: `bed0992..66bcf1c` (`kasane/concepts/core/api/multi-display-semantics.md` のみ)

## サマリー

`PB-MD-01`〜`PB-MD-03` を「ID / 操作 / 観察結果」の 3 行の表にし、まとめ書きの括弧を外す、という決定事項のとおりの変更になっている。表の 3 行は、両 OS の同名テストと仕様の Scenario の操作・期待値に一致する。契約の意味は変わっておらず、指摘は無い。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` (always)。コメント構文を持つファイルは触っていないので、違反の対象は無い
- `kasane/concepts/rules.md`「契約と公開面の振り分け」、cross/ADR-0014 (core の本文に platform 固有の識別子を書かない)
- core/ADR-0016 (Scenario ID でテストと文書を結ぶ)、core/ADR-0006 (多段表示の契約の範囲)
- ksn-core の `references/concepts.md` (概念文書の書き方)
- `kasane/lessons/code-review.md`

ロードしたスキル: ksn-review のみ (config の code-review / domain は空。core への割り当ても無い)
相手の拠り所: 節なし

## 確認した観点

### 表とテスト・仕様の一致

iOS は `ios/Tests/KsDialogsTests/DialogMultiDisplayTests.swift`、Android は `android/ksdialogs-core/src/test/kotlin/jp/kamusoft/ksdialogs/DialogMultiDisplayTests.kt`、仕様は `kasane/changes/archive/2026-08-22-add-presentation-behavior/specs/dialog-contract/spec.md` を読んで照合した。

| ID | iOS | Android | 仕様 | 照合結果 |
|---|---|---|---|---|
| `PB-MD-01` | `:35` | `:39` | `:180` | 一致。上だけに報告し、上の show が報告した値で完了する。表示中は 1 枚、確定済みの結果は 1 件で、下が未確定で残ることも確かめている |
| `PB-MD-02` | `:51` | `:56` | `:185` | 一致。上に true、下に false を順に報告し、それぞれの show が自分の値を返す。最後に表示中は 0 枚になる |
| `PB-MD-03` | `:68` | `:74` | `:190` | 一致。上の show が cancelled を返し、下は表示されたまま未確定で残る。「外側タップによるキャンセルが有効なとき」という条件は仕様の前提と同じで、両 OS の実装もこの属性が無効なら何もしない |

「どれもダイアログを 2 枚重ねて表示した状態から始める」も、両 OS のテストの共通の準備処理 (2 枚の表示を待ってから本体に入る) と仕様の GIVEN に一致する。

仕様の `PB-MD-02` にある「ちょうど1回」は表に書かれていないが、保証 2 が参照する結果通知のルールが定めているので、契約から落ちてはいない。

### 契約の意味と前後のつじつま

- 保証 4 点の文言は変わっていない。実測の段落も、末尾の括弧を外しただけで事実の記述は残っている
- 表は保証 2・3 の具体例にとどまり、新しい保証を足していない
- `PB-MD-04` (上から順以外の閉じ方は保証しない) とは、`PB-MD-02` が上から順に限っているので矛盾しない
- `PB-MD-05` の段落は ID も文も変わらず、表の後ろに続けて読める
- 冒頭の「`PB-MD-01`〜`PB-MD-05` が振られている」という記述に対し、5 つの ID すべての対応先が本文中で読めるようになった

### 文書の決まりと読みやすさ

- 足した行のバッククォートは Scenario ID だけで、platform 固有の識別子は無い
- 操作と観察結果が列で分かれていて、`PB-MD-01` (下が残ること) と `PB-MD-02` (結果を取り違えないこと) の違いが表だけで読み取れる。新しい造語も無い
- `timestamp` と `kasane/concepts/log.md` の更新は、exploration.md の「蒸留時に反映」の行で申し送られている

### スコープ

- 変更は 1 ファイルで、テスト・ソース・ほかの足場には触れていない。無断の逸脱も無い

### 検査の実行結果

| コマンド | 結果 |
|---|---|
| `python3 scripts/doc-structure-lint.py` (全体と、対象ファイルを `--paths` で指定した場合) | 成功 (対象ファイルの違反なし) |
| `python3 scripts/scenario-id-coverage.py` | 成功 (未網羅なし) |
| `python3 scripts/scenario-id-coverage.py --require-mirror` | 成功 (未網羅なし) |
| `python3 scripts/local-path-lint.py` / `python3 scripts/identity-lint.py` | 成功 |

ソースとテストは変わっていないので、ビルドとテストは実行していない。テストはコードを読んで照合した。

## 指摘事項

なし

## アクションプラン

なし。蒸留で exploration.md の申し送り (`log.md` への記録と `timestamp` の判断) を処理する。
