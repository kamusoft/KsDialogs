# 一致検証: android-dialog-window-ime-api29 (001)

**日付**: 2026-12-19
**判定**: VALID
**対象**: `6f46ffc..e31fead`

略記: 配り直し = `android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogKeyboardInsetsRedelivery.kt`、器 = `android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogContainer.kt`、仕組みのテスト = `android/ksdialogs-core/src/androidTest/kotlin/jp/kamusoft/ksdialogs/DialogKeyboardInsetsRedeliveryTests.kt`、中身のテスト = `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/ComposeDialogWindowInsetsTests.kt`

## 対応表

| Requirement / Scenario | 実装 | テスト | 状態 |
|---|---|---|---|
| **キーボードの高さを中身へ届ける** | 配り直し:49、器:137 | 下の 2 行 | ✅ 一致 |
| キーボードを出すと中身に高さが届き、引っ込めると 0 に戻る | 配り直し:49 | 中身のテスト:86。期待値: 見えている範囲から求めたキーボードの高さ (出す前と引っ込めた後は 0) | ✅ 一致 |
| キーボードを出しているダイアログの上に重ねたダイアログにも高さが届く | 配り直し:49 (最初の 1 回) | 中身のテスト:97。期待値: 同上 (0 より大きい) | ✅ 一致 |
| キーボードの高さを中身へ届ける — Side Effects (なし) | insets の配り直しの要求だけ。残る状態変更・外への送信は無い | — | ✅ 一致 |
| **配り直しは器の寿命と見えている範囲の変化に限る** | 配り直し:32・36・49・61 | 下の 3 行 | ✅ 一致 |
| 見えている範囲が変わったときだけ配り直す | 配り直し:49 | 仕組みのテスト:34。期待値: 最初 1 回、同じ範囲では 1 のまま、変わると 2、戻ると 3 | ✅ 一致 |
| 画面から外れたら監視を残さない | 配り直し:36 | 仕組みのテスト:54。期待値: 配り直しの回数も範囲の読み出しの回数も増えない | ✅ 一致 |
| 配り直しは Android 10 以下でだけ取り付く | 配り直し:61、器:137 | 仕組みのテスト:68。期待値: API 29 以下で 1 回、API 30 以上で配り直しも読み出しも 0 回 | ✅ 一致 |
| 配り直しは器の寿命と見えている範囲の変化に限る — Side Effects (なし) | 監視はウィンドウから外れた時点で外れ、残らない | — | ✅ 一致 |
| **キーボードの出入りで器の位置を変えない** | 置き場の計算は変更なし (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutHost.kt`)。`softInputMode` の指定も無い | 下の 1 行 | ✅ 一致 |
| キーボードの前後で器の位置が変わらず、入力欄は見えている | 同上 | 中身のテスト:112 (可視領域・ウィンドウ全体)。期待値: 出す前の外形と、出ている間・引っ込めた後が同じ。入力欄の上端が見えている範囲の中 | ✅ 一致 |
| キーボードの出入りで器の位置を変えない — Side Effects (なし) | 状態変更なし | — | ✅ 一致 |

Scenario にしないと spec が書いているもの (回転・表示中の高さの変化・`ViewCompat` の経路) は、欠落に数えない。回転は `evidence/redelivery-measurement.md` に実測がある。基準領域「表示中のページ」は Requirement の文にあるが Scenario とテストの対象には無い。余白が変わらなければページへ問い合わせ直さない作りであることを、コードの読みで確かめた。

「キーボードを出した後の位置は配り直しの有無で変わらない」は、提案時の実測 (`evidence/redelivery-measurement.md`) に加え、コミットされた実装で API 29 を 1 回ずつ測り直して一致した (内容は `review-001.md`)。

## 追加検査

- [x] tasks.md: 全タスク完了。虚偽のチェックなし (2.2・2.4・2.5 の記録は `evidence/`、3.1 は `distill-drafts.md`)
- [x] 逆流検査: 対象の範囲で `proposal.md`・`specs/` の変更なし
- [x] 未記録乖離: なし (deviation.md は無く、乖離も見つからない)
- [x] Side Effects: 3 つの Requirement とも「なし」に収まる
- [x] 付随修正: 記録なし。diff に Scenario と対応しない製品コードの変更も無い
- [x] UI 変更: 対象外 (見た目の変更・モックを伴わない)
- [x] テスト: 足したテストのクラス 2 つを自分で流し、API 29・API 36 とも 3 件 + 4 件、失敗 0。全件は流さず、`evidence/test-results.md` の記録 (instrumented 447 件を API 29 と 36、JVM 109 件、失敗 0) を確かめた

❌: 0 件
