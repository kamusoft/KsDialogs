# セカンドオピニオン: android-dialog-window-ime-api29 (spec-001)
**相方**: codex / **label**: so-spec-android-dialog-window-ime-api29-001 / **日付**: 2026-12-19 / **対象**: 提案一式 (proposal・specs・tasks・distill-drafts)
---
**判定は修正要求です。** オーナーが決めた案 A のまま、実装前に座標の受け入れ基準、IME の保証範囲、API 別の検証条件を明確にしてください。

1. **Major — 修正前後の座標比較が受け入れ条件に入っていない。** `kasane/changes/android-dialog-window-ime-api29/specs/android-native/spec.md:57`  
   Scenario が比較するのは同じビルド内での IME 出入り前後です。入力欄の上端が可視範囲に残れば、OS の pan 量や入力欄の下端が変わっても通ります。オーナー判断どおり、API 29 の同じ条件で配り直しの有無を切り替え、IME 表示後の器のウィンドウ内 rect、器の画面上の位置、入力欄の画面上の上下端を比較する手順を `tasks.md` 2.2 に加えてください。`EditText` と MAUI `Entry` は既存の実測条件を使えます。`kasane/backlog-runs/backlog-20261219/charter.md:100` · `kasane/changes/android-dialog-window-ime-api29/evidence/redelivery-measurement.md:5`

2. **Major — 器の rect 不変という契約が、提案自身の `imePadding()` の利用例と衝突する。** `kasane/changes/android-dialog-window-ime-api29/specs/android-native/spec.md:49`  
   rect には大きさも含まれます。既存の `DialogLayoutHost` は内容サイズに委ねる軸で中身を測り、その実測サイズを配置に使います。スクロールする View がなくても、今回届く IME inset を使って `imePadding()` が要求サイズを変えれば、器の位置や大きさも変わり得ます。矩形の不変条件には、IME に応じて中身が要求サイズを変えず、配置の入力も一定という前提を置いてください。`distill-drafts.md` の rect に関する説明にも同じ条件を反映してください。`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutHost.kt:174` · `kasane/changes/android-dialog-window-ime-api29/proposal.md:28`

3. **Major — 初期フォーカスの Scenario は、API 36 で検証条件が成立しない実測がある。** `kasane/changes/android-dialog-window-ime-api29/specs/android-native/spec.md:24`  
   API 36 のログでは、開いた直後に 883 px を読み、その後は 0 です。「ダイアログのウィンドウでキーボードが出ている間」という条件だけでは、表示が継続しない場合の合否が決まりません。API 29 では、表示済み IME を引き継いだ場合の初回配り直しを検証してください。API 36 では、引き継ぎ時に閉じる既存経路と、新しいウィンドウがフォーカスを得て IME を表示した後の高さの検証を分けてください。`kasane/changes/android-dialog-window-ime-api29/evidence/redelivery-measurement.log:250`

4. **Major — 高さの保証範囲に対して、期待値と検証ケースが足りない。** `kasane/changes/android-dialog-window-ime-api29/specs/android-native/spec.md:11`  
   Requirement は AndroidX の View 経路、表示中の高さ変更、回転、重ね出しまで含みます。`tasks.md` 2.1 は Compose での出入りと初期表示のみです。回転後に 1751 px が残る既知の退行は、正値を確認するだけでは見逃します。対象をウィンドウ下辺の IME inset と明記し、対象ウィンドウの独立した観測値、安定判定、タイムアウトを定めてください。回転後の新しい値と非表示後の 0、重ね出しで対象となるウィンドウ、View の受信経路を Scenario とタスクに対応させ、表示中の高さ変更についても保証する条件を明記してください。`kasane/changes/android-dialog-window-ime-api29/evidence/redelivery-measurement.md:24`

5. **Major — API 30 以上の未登録と、detach 後の実際の解除を判定できない。** `kasane/changes/android-dialog-window-ime-api29/specs/android-native/spec.md:33`  
   全 Scenario を API 29 と 36 の両方で判定するとしながら、仕組みの Scenario は取り付け済みの View を前提にします。また、detach 後に要求回数が増えないだけでは、リスナーを残したまま早期 return する実装も通ります。API 29 では初回の 1 回、同一範囲での再要求なし、detach 時の登録解除を観測してください。API 36 では通常の Dialog 提示経路で監視の登録も再配送要求もないことを確認する Scenario を置いてください。`kasane/changes/android-dialog-window-ime-api29/specs/android-native/spec.md:5` · `kasane/changes/android-dialog-window-ime-api29/tasks.md:9`

6. **Minor — 蒸留草稿の共通契約に、Android の既存 resize 挙動が反映されていない。** `kasane/changes/android-dialog-window-ime-api29/distill-drafts.md:13`  
   共通契約は例外として OS の pan だけを示します。同じ草稿の Android 節には、API 29 以下で OS が resize を選ぶと、可視領域基準の器がウィンドウ内でも再配置されるとあります。共通節は「IME 回避を目的とした配置規則は追加しない」とし、OS が変えた配置入力による既存の再計算は Android 節へ参照を張ってください。`kasane/changes/android-dialog-window-ime-api29/distill-drafts.md:38`

契約欄では、表示中だけの監視と中身への insets 配送は `Side Effects: なし` と整合します。`Requires` の追加が必要な呼び出し入力の拒否条件は見当たりません。蒸留文書のタスクも change 内の草稿に留まっています。レビューは提案文書、既存の実測、コミット済みコードとテストを用いた静的確認のみです。

## 突き合わせ結果

ホスト側は自己レビュー (ksn-propose Step 8 のチェックリスト。1 周目で問題なし)。

| 指摘 | 採否 | 対応 |
|---|---|---|
| 1. 直す前後の座標の比較が受け入れ条件に無い | 採用 | オーナーの判定の条件そのもの。器の位置の Requirement に「配り直しの有無で画面上の位置が変わらない」を足し、`tasks.md` 2.2 に前後のビルドを同じ手順で比べる確認を足した (提案の時点の実測が `evidence/redelivery-measurement.md` にある) |
| 2. `imePadding()` などで中身の要求する大きさが変わると器の rect も変わる | 採用 | 器の位置の Requirement に「中身が要求する大きさを変えない」を前提として書き、`distill-drafts.md` にも足した |
| 3. 初期フォーカスの Scenario が API 36 で成立しない | 採用 | 実測し直すと、API 29 で高さが届かなくなるのは「キーボードを出しているダイアログの上に重ねる」場合だった。Scenario をその形に変え、API 36 はウィンドウがフォーカスを得た後に出し直した値で判定すると書いた |
| 4. 高さの保証の範囲に対して検証が足りない | 一部採用 | 期待値の求め方・落ち着きの判定を spec に書き、回転・高さの変化・`View` の経路を自動テストにしないこととその代わりを明記した。回転は実測で確かめてあり、端末を回すテストは足さない (同じ画面を使うほかのテストへの影響が大きい) |
| 5. API 30 以上の未登録と、外れた後の解除を判定できない | 採用 | 取り付ける OS の条件の Scenario を足し、外れた後は範囲の読み出し自体が起きないことで解除を判定する形にした |
| 6. 共通契約の草稿に、スクロールする中身の動きが無い | 採用 | core の草稿に、OS が insets を変えたときの例外が Android の文書にあることを足した |

確定 0・採用 5・一部採用 1・降格 0・未解決 0。
