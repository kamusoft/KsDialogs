# Tasks: android-dialog-window-ime-api29

## 1. 器
- [ ] 1.1 見えている範囲の変化で insets を配り直す仕組みを `android/ksdialogs-core/` に足し、Dialog の器が API 29 以下でだけ取り付ける (→ Requirement: キーボードの高さを中身へ届ける / 配り直しは器の寿命と見えている範囲の変化に限る)

## 2. テスト
- [ ] 2.1 実際のキーボードを出して、Compose の中身が読む高さを確かめる instrumented テスト (→ Scenario: 出すと届き、引っ込めると 0 / 出たままの画面の上に開いた場合)
- [ ] 2.2 器の位置が変わらず入力欄が見えていることを確かめる instrumented テスト (→ Scenario: キーボードの前後で器の位置が変わらず、入力欄は見えている)
- [ ] 2.3 配り直しの回数と解除を、仕組みだけで確かめる instrumented テスト (→ Scenario: 見えている範囲が変わったときだけ / 画面から外れたら監視を残さない)
- [ ] 2.4 2.1 のテストが、取り付けを外したビルドで API 29 で落ち、戻すと通ることを確かめ、結果を evidence に書く
- [ ] 2.5 instrumented テストの全件を API 29 と API 36 で流し、`android/` の JVM テストの全件も流して、件数を evidence に書く

## 3. 文書の草稿
- [ ] 3.1 蒸留で反映する文面を change ディレクトリの `distill-drafts.md` に書く
