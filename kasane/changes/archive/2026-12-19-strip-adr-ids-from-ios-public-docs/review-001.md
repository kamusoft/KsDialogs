# レビュー結果: strip-adr-ids-from-ios-public-docs (1 回目)

**日付**: 2026-12-19
**判定**: CHANGES_REQUESTED

## サマリー

ソースの変更は合意したスコープどおりで、ソースへの指摘は無い。公開メンバーの doc コメントに ADR ID の取りこぼしは無く、公開でない宣言の doc コメントとコメント以外の行も変わっていない。
直す必要があるのは `evidence/test-result.md` の記載だけ。instrumented テストの「スキップ 0 件」が事実と合わず、API 29 の端末で流していないことも書かれていない。記載の修正で済み、ソースの変更とテストの流し直しは要らない。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/test-execution.md` (テスト結果の報告・変更の完了判定)
- `kasane/lessons/code-review.md` (L-001・L-002)

ロードしたスキル: ksn-review (config の code-review / domain は空。変更が doc コメントの文だけなので、言語別の実装スキルは読んでいない)
相手の拠り所: 節なし

## 確認した観点

### 公開メンバーの取りこぼし

`evidence/` のスクリプトとは別の方法で確かめ、取りこぼしは 0 件だった。

- 全言語: インデントから宣言と外側の型をたどる判定を別に書き、HEAD に残る ADR ID 入りの doc コメント 262 件を全部出した。宣言か外側の型に internal / private が付くもののほかは、Swift の修飾子なし (既定 internal) の型とそのメンバー、C# の internal な型の中のメンバー、`@OptIn` の行で止まった Kotlin の宣言だけで、どれも公開ではない
- iOS: `swiftc -emit-symbol-graph` を起点と HEAD の両方で実行した。ADR ID を含む公開シンボルは 75 → 0 で、`evidence/scan-result.md` と一致する
- 対象の 7 ルートの外: 残りは `api-surface-check`・テスト用の共有ソース・ビルド設定だけで、配布するライブラリのソースには無い。MAUI の Binding プロジェクトにも無い

### 変更が公開メンバーの doc コメントに限られているか

- 差分の追加行・削除行はすべて doc コメントの行だった
- 変わった doc コメントの宣言は、外側の型まで含めてすべて公開だった

### 直した文

- 273 か所の差分のうち 238 か所は、括弧ごと ADR ID を消しただけの変更。残り 35 か所は 1 件ずつ読んだ
- 空の括弧・二重の句点・途中で切れた文は無い。文の途中の参照を消した箇所も、句点で区切られて意味が通る

### `//` へ移した根拠が 0 件という判断

妥当と判断した。ルートごとに、消した ADR ID と残っている参照を突き合わせ、参照が 1 件も残らなくなった ID の文を全部読んだ。毎回新規に生成する・入口が違っても状態を共有する・KMP 委譲専用の面である、といった壊してはいけない条件は、どれも doc の文に残っている。
`maui/KsDialogs.Maui/Contract/DialogOptions.cs:17` で消した設計の理由も、公開プロパティ `IKsLoading.Options` の型なので internal にはできず、`//` に残す必要は無い。

### `evidence/` の件数

| 主張 | 確かめた結果 |
|---|---|
| 直す前 233 宣言 / 278 行、直した後 0 | 一致 (別の数え方でも 233 宣言) |
| 公開 doc コメントの総数 830 | 同梱スクリプトの再実行で一致 (別の方法では数えていない) |
| iOS の公開シンボル 249、ADR ID 入り 75 → 0 | 一致 (249 は合成されたシンボルを除いた数) |
| 変わったファイル 120 / 違反 0 | 一致 |

### テスト結果

変更がコメントだけなので流し直さず、ログと結果 XML を `test-execution.md` の全件実行表と行ごとに突き合わせた。

| ビルドルート | 件数 | failures | skipped |
|---|---|---|---|
| ios/ | 426 | 0 | 0 (ログにスキップの行が無く、スキップの印を付けたテストも無い) |
| android/ | 109 | 0 | 0 |
| android/ (instrumented、API 36) | 447 | 0 | **0 ではない** (指摘 1) |
| android/ (instrumented、API 29) | 未実行 | — | — |
| kmp/ (Android host / iOS Simulator) | 83 / 86 | 0 | 0 |
| maui/ | 206 | 0 | 0 |
| maui/android/native/ | 41 | 0 | 0 |
| maui/macios/native/ | 17 | 0 | 0 (ログにスキップの行が無く、スキップの印を付けたテストも無い) |

## 指摘事項

### [🟡 Minor] instrumented テストの「スキップ 0 件」が事実と合わず、API 29 の未実行も書かれていない

**該当箇所**: `evidence/test-result.md:3`、`evidence/test-result.md:9`

**問題点**:

- API 36 の端末では、`android/ksdialogs-core/src/androidTest/kotlin/jp/kamusoft/ksdialogs/DialogSystemBarsTests.kt:148` の `PB_SB_04_旧経路でも非表示状態が維持される` が `assumeTrue(SDK_INT < R)` で必ずスキップされる。447 件には少なくともこの 1 件が含まれる
- 集計に使った `am instrument` の出力は `OK (N tests)` だけで、スキップの数が出ない。0 件と書ける根拠がログに無い
- `kasane/handbook/cross/test-execution.md`「API レベルで走る / 走らない Scenario」は、対象の API レベルを 1 台ずつ回したときに全件を実行したと言える、と定めている。API 29 では流していないのに、全件を流して失敗・スキップが 0 件だったと読める

change の中身には影響しない。ただ、archive に残る記録が「旧経路のテストも通った」と読めるので、優先度の高い Minor とした。L-002 も、行の欠けた報告を全件成功として承認しないと定めている。

**推奨修正**: 次の 2 点を直す。テストの流し直しは要らない。

- 3 行目の「失敗・スキップは 0 件」を「失敗は 0 件」にし、instrumented の行の skipped を「集計していない (API 36 では旧経路の PB_SB_04 が必ずスキップされる)」のように書く
- API 29 の端末では流していないことと、その理由 (変更が doc コメントだけで、コンパイル結果の挙動が変わらない) を書く

## アクションプラン

1. `evidence/test-result.md` の記載を直す (指摘 1)
