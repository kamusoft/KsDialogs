# レビュー結果: android-dialog-window-ime-api29 (1 回目)

**日付**: 2026-12-19
**判定**: APPROVED
**対象**: `6f46ffc..e31fead`

## サマリー
Android 10 以下でだけ、器のウィンドウの見えている範囲が変わったときに insets を配り直す変更で、オーナーの判断 (案 A) とデルタスペックのとおりに実装されている。`softInputMode`・置き場の計算・公開 API・Android 11 以上の動きは変わっていない。Critical / Major は無く、指摘はテストコードの整理 2 件だけ。

## 照合した規約
- `kasane/handbook/cross/comment-policy.md` (always)
- `kasane/handbook/cross/test-execution.md` (テストの実行・寸法を決めて View を置く instrumented テスト)
- `kasane/handbook/cross/ci-flaky-test-policy.md` (`android/**/src/androidTest/**` で状態遷移を観測するテスト)
- `kasane/handbook/cross/runtime-behavior-verification.md` (IME が絡む不具合の修正の完了判定)

ロードしたスキル: なし (config の用途キーは空、android の domain-skills の定義なし)
相手の拠り所: 節なし
`kasane/lessons/code-review.md` は無い。

## 確認した観点

**仕様充足**
- 全 Requirement / Scenario の対応は `verify-001.md`。`tasks.md` に虚偽のチェックは無く、`proposal.md`・`specs/` は実装のコミットで変わっていない
- オーナーの判断 (`kasane/backlog-runs/backlog-20261219/charter.md` の「保留の判断」) と一致する。`softInputMode` は触らず、`Build.VERSION_CODES.R` 未満でだけ取り付き、公開 API の増減は無い (追加した型は `internal`)

**実装**
- 解除: OS が `onViewDetachedFromWindow` を呼ぶ時点で View はまだウィンドウの `ViewTreeObserver` を返すので、登録した先と同じ先から外れる。自分の attach の受け皿も外しており、残るものは無い。器は 1 回の show で使い切りなので、外した後に付け直す場面も無い
- 回り続けないこと: 配り直しは範囲が前回と違うときだけで、配り直しは範囲を変えない。比べる値は写しを控えており、使い回しの `Rect` を書き換えても壊れない
- 置き場: 基準領域が表示中のページのときも、ウィンドウの寸法と可視領域の余白が同じなら問い合わせ直さない作り (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutHost.kt` の `PageQueryInput`) なので、配り直しで置き場は動かない (コードの読み)
- 性能: Android 10 以下で、レイアウトの通知ごとに範囲を 1 回読むだけ。`Rect` を使い回している

**テスト**
- 中身が読む値と期待値を別の口 (insets / 見えている範囲) から取り、300 ミリ秒の安定を待ち、時間切れには観測履歴を添える。`ci-flaky-test-policy.md` の形に合う
- 中身の寸法は画面の短辺から決めており、狭い画面でも前提が崩れない
- `ImeSettleWaiting` は API 30 以降専用で別モジュールにあり、API 29 でも走る `KeyboardObservation` を足した理由がコメントにある。既存のテストとの重複や、変わった振る舞いの旧い表明は無い
- skip・無効化の印は無い

**自分で確かめたこと**
- 足したテストのクラス 2 つを流した: API 29 で 3 件 + 4 件、API 36 で 3 件 + 4 件、どれも失敗 0。全件は `evidence/test-results.md` (447 件 × 2 つの API と JVM 109 件、失敗 0) を読んだだけで、流し直していない
- `evidence/redelivery-measurement.md` の前後の比較は提案のコミットで入ったもので、コミットされた実装での値とは書かれていない。そこで、コミットされた実装と、取り付けの 1 行だけを外したビルドを API 29 で 1 回ずつ測った。可視領域・ウィンドウ全体のどちらでも、中身のウィンドウの中の位置・画面上の位置・入力欄の上下端・見えている範囲は、キーボードの前・後・引っ込めた後の全行で一致し、違ったのは中身が読む高さ (0 → 817) だけだった。一時的な変更は戻し、差分が無いことを確かめた。MAUI の `Entry` は測り直していない

**規約・文書**
- コメントは単独で読め、作業文書への参照や履歴の記述は無い。`scripts/` の comment-policy・ci-skip・local-path・identity の lint で違反は出ていない
- 適用される accepted ADR との衝突は無い
- `distill-drafts.md`: 置き換える元の文は今の concepts にある。受け入れ済みの制約 (OS の `WindowInsets` を直接読む中身・API 24〜28 は未確認) とスクロールする中身の動きが書かれ、実測と食い違わない

## 指摘事項

### 🟡 Minor 使っていない import が残っている
**該当箇所**: `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/ComposeDialogWindowInsetsTests.kt:6`
**問題点**: この変更で足した `android.view.ViewGroup` の import が、このファイルのどこからも使われていない (使うのは `KeyboardObservation.kt` のほう)。
**推奨修正**: 1 行を消す。

### 🔵 Suggestion 同じモジュールに `onMain` が 2 つある
**該当箇所**: `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/support/KeyboardObservation.kt:118`、`android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/ComposeCurrentPageTests.kt:326`
**問題点**: 共用の `onMain` を足したが、同じ働きの private な `onMain` が `ComposeCurrentPageTests` に残っている。汎用の関数がキーボードの観測のファイルにあるので、次に使う人が見つけにくい。
**推奨修正**: 次にこの周辺を触るときに、`support/` の共用の 1 つに寄せる。この change で直さなくてよい。

## アクションプラン
1. 使っていない import を消す (動きは変わらない)
2. `onMain` の統合は任意
