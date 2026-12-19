# レビュー結果: add-ios-layout-case-approved-diff (1 回目)

**日付**: 2026-12-19
**判定**: APPROVED

## サマリー

exploration.md の決定事項 5 件を、実装とテストがすべて満たしている。iOS のローダーは `approvedDiff.ios` を読んで書かれたフィールドだけを上書きし、記録の欠けは両 OS ともケース ID 付きで失敗する。指摘は無い。iOS の全件テストはこのレビューで実行して成功を確かめた。Android は制約によりコードの読み取りだけで判定しており、instrumented テストの成功は別途の実行結果で確かめる必要がある。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/test-execution.md` (テストの実行と完了の判定)
- `kasane/handbook/cross/ci-flaky-test-policy.md` (`ios/Tests/**`・`android/**/src/androidTest/**` を触る)
- `kasane/handbook/cross/diagnostic-message-language.md` (失敗の文言を足している。テストコードは対象外と確認)
- `kasane/decisions/core/0009-layout-spec-test-case-table.md` (accepted) / `kasane/concepts/core/architecture/layout-case-table.md`
- `kasane/lessons/code-review.md` (L-001・L-002)

ロードしたスキル: ksn-review、kotlin-impl-skill、swift-ui-impl-skill (Swift 言語の部分)
相手の拠り所: 節なし

## 実行した確認

`kasane/handbook/cross/test-execution.md` の全件実行表と行ごとに突き合わせた。

| ビルドルート | このレビューでの結果 |
|---|---|
| ios/ | 全件実行。Swift Testing 424 tests / 69 suites 成功、XCTest 0 件、`TEST SUCCEEDED`。足した 3 テスト (記録の欠けは 6 引数) が結果に現れている |
| android/ | 未実行 (Gradle が使用中のため) |
| android/ (instrumented) | 未実行 (別のコマンドが全件を実行中)。足した 3 テストはこのルートでだけ走る |
| kmp/ | 未実行 (diff が触っていない) |
| maui/ | 未実行 (diff が触っていない) |
| maui/android/native/ | 未実行 (diff が触っていない) |
| maui/macios/native/ | 未実行 (diff が触っていない) |

`scripts/comment-policy-lint.py` は禁止 0 件、`scripts/ci-skip-lint.py` は違反なし。

## 確認した観点

**仕様充足**
- iOS の上書き: `x` / `y` / `w` / `h` をそれぞれ省略可で読み、無いものは共通の期待値のまま残す (`ios/Tests/KsDialogsTests/Support/DialogLayoutCaseApprovedDiff.swift:27`)
- 記録の欠け: 無い・空文字・`null` の 3 通りを両 OS とも弾く。iOS は `missingApprovalRecord(caseID:)`、Android は ID を先頭に置いた `AssertionError`。本物の表では iOS は `fatalError` の文言にこのエラーが入るので、ケース ID が出る
- Android の `null` の漏れ: 既存の `optStringOrNull` (`isNull` を先に見る) への置き換えで塞がっている (`android/layout-case-fixtures/kotlin/jp/kamusoft/ksdialogs/support/DialogLayoutCaseLoader.kt:97`)
- 入口の共有: 両 OS とも本物の表の読み込みが同じ `parse` を通る
- `core/layout-spec/cases.json` は diff に無い。25 ケースに `approvedDiff` は 0 件で、既存の期待値は変わらない
- 足場の書き換え・スコープ外の変更は無い。deviation.md に記録すべき乖離も見当たらない

**テスト**
- 上書きのテストと記録の欠けのテストは、`approvedDiff` の解釈を外すと落ちる (期待値が 320 のままになる・失敗が起きない)。相手の OS 向けのテストは、OS の選び分けを外すと落ちる (期待値が 316 になる)。命題の真偽で結果が分かれる
- `null` の 2 例は、Android の修正前のコードなら記録ありとして通るので、修正を固定できている
- 失敗の種類だけでなく、ケース ID まで照合している
- 同じ振る舞いの既存のテストは無い。置き場は決定どおり既存の表の読み込みのテストの隣

**設計品質**
- iOS の手書きの `init(from:)` は、追加前の合成のデコードと必須・省略可の扱いが同じ (`pageArea` だけが省略可)。項目の読み落としは無い
- Android の `Rect` の `data class` 化は `toString` の上書きを残しているので、失敗時の文言は変わらない。`:ksdialogs-core` と `:ksdialogs` の両方が同じソースを取り込むが、呼び出し側に影響する変更は無い
- コメントは単独で意味が通り、外部参照は許容された ADR ID だけ
- 状態遷移の観測・skip の印・並行性・機密情報に関わる変更は無い

**所見 (指摘ではない)**
- 型が合わない記述の扱いは OS で違う。たとえば `approvedDiff.android` がオブジェクトでない場合や、上書きの値が数値に直せない文字列の場合、Android は黙って共通の期待値を使い、iOS はデコードの失敗になる。変更前からある Android の動きで、決定事項の範囲外。差が要る場面では共通の期待値との照合が落ちるので、見逃しにはつながりにくい

## 指摘事項

なし

## アクションプラン

1. 実装の修正は不要
2. 完了判定の前に、実行中の Android instrumented の全件で、failures が 0 であることと `DialogLayoutCaseTableLoadingTests` に足した 3 テストが結果に現れていることを確かめる
