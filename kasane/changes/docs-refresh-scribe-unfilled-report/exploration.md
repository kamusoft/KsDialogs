# Exploration: docs-refresh-scribe-unfilled-report

## 課題 / 動機

docs-refresh のサブエージェントの器を `ksn-implementer` から `ksn-scribe` に差し替えた change `switch-docs-refresh-worker-to-scribe` の独立レビュー (`kasane/changes/switch-docs-refresh-worker-to-scribe/review-001.md`、Suggestion) で見つかった空白。オーナー判断で簡易起票。

- 器 `ksn-scribe` の定義 (3 項) は「テンプレート・書式・既存資料から埋められない箇所は自分で決めずに未記入のまま残し、その箇所と理由を報告に列挙する」と定める。`ksn-implementer` にはこの規定が無かった
- docs-refresh 側には未記入を受け取る経路が無い:
  - `.agents/skills/docs-refresh/references/prompt-skill.md:72` / `references/prompt-readme.md:69` の報告項目は「変更要約と drift 所見」だけ
  - `.agents/skills/docs-refresh/SKILL.md` Step 5 はバッチが返れば進捗リストを完了にマークする
  - 同 Step 8 (完了サマリ) にも未記入を挙げる欄が無い
- そのため scribe が一部を未記入で返しても、メインが拾えず完了扱いにする余地がある。Step 4 の承認は書き込み前の方針の承認なので、ここでは捕まらない
- 姉妹リポジトリ KsSettingsView の docs-refresh にも同じ空白がある (対の起票: `../KsSettingsView/kasane/changes/docs-refresh-scribe-unfilled-report/`)

調査 (ksn-autopilot 2026-12-19、起点 64c4a3c): 起票の記述は今の手順書にそのまま当てはまる。手順を追って、次も分かった。

- 報告項目は `.agents/skills/docs-refresh/references/prompt-skill.md:72` と `references/prompt-readme.md:69` のほか、両テンプレートの制約の行 (`prompt-skill.md:12`・`prompt-readme.md:14`) にも「完了報告と drift 所見」と書かれている
- `.agents/skills/docs-refresh/SKILL.md:282` は、バッチが返れば報告の中身を見ずに完了にする
- 同 Step 6 の 8 検査は、構成・コードブロックの一致・リンクなどを見るもので、未記入は検出しない。en/ja の同じ箇所が未記入なら節構成もそろうので、検査はすべて通る
- 同 Step 7 は、未処理の concept を「未承認 / 部分承認で対象外 / 検査失敗」と列挙していて、未記入が入っていない。このため未記入の残った concept も現在のハッシュで記録され、次回の差分検出 (3b) に載らない
- 旧ハッシュを保っても再検出できない場合がある。`--all`・3d・3e で対象に載ったファイルは源泉 concept のハッシュが変わっていないことがあり、README は源泉 concept を持たない。これらは完了サマリの一覧だけが記録になる
- Step 6 の冒頭「すべての更新完了後」と Step 7 の「全更新と整合性チェックを通過したら」は、未記入を残すと決めた単位があると先へ進めないと読める

## 検討した選択肢 (却下案と理由を含む)

- 未記入の残る実行では manifest を書かない: 却下。追従の終わったファイルの concept まで毎回再検出される
- 未記入の残る concept のハッシュを `concepts` から消すか、架空の値にして必ず再検出させる: 却下。前倒しの判断は旧値の保持で、manifest の不変条件 (Step 2) も崩す。旧値で再検出できない分は完了サマリに明記して補う
- 未記入を Step 6 の検査スクリプトで検出する: 却下。未記入の箇所には目印を残さないので機械では見分けられず、目印を残すと利用者向けの文書に混ざる
- 未記入が無くなるまで再委譲を繰り返す: 却下。材料が足りないことが原因なので、同じ材料で繰り返しても埋まらない
- テンプレートの内容規約に ⑨ として足す: 却下。①〜⑧ は書く内容の規約で、未記入の扱いは作業の進め方と報告に関わる。「指示」に書く

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): 2 つのテンプレートの報告項目に「未記入の箇所と理由」を足す。無ければ「なし」と書かせる。用語は器 `ksn-scribe` の定義に合わせて「未記入」「未記入の箇所とその理由」とする
- 自律決定 (ksn-autopilot、根拠: 優先順の 4): テンプレートに、未記入の箇所の残し方を書く。仮の文言 (TODO など) を本文に書かず、既存の記述があればそのまま残し、en/ja は同じ箇所を未記入にする。利用者向けの文書に書きかけの印が混ざるのと、en/ja の構成がずれるのを防ぐため
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): Step 5 で、未記入のある委譲単位は完了にせず、材料を足して 1 回だけ再委譲する。残ればユーザーに確認する
- 自律決定 (ksn-autopilot、根拠: 優先順の 4): 未記入の項目が無い報告は「なし」と読まず、未記入があるときと同じに扱う。ユーザーへの確認は Step 6 の前にまとめて行い、選択肢は「内容を答える」「記載しないと決める」「未記入のまま残す」の 3 つにする
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): Step 7 で、未記入の残る Skill ファイルの `targets` に並ぶ concept のハッシュは旧値のまま保つ。未記入が残っても manifest の書き込み自体は行う
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): Step 8 の完了サマリに未記入の一覧を載せる。次回の差分検出に載らないものには、その旨を添える
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): KsSettingsView の対の起票は待たず、こちらだけで直す (相手には書き込まない)
- 範囲外: `skills/` と README 2 枚の変更、docs-refresh の起動、検査スクリプトの変更、リンク検査のガードの追加 (`harden-docs-refresh-targets-read` は閉じると決まっている)

## ADR 候補 (作成済み: なし / 未起票: なし)

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: S (手順書 1 つとテンプレート 2 つの追記で閉じ、公開 API・データ形式・ADR に触れず、戻しやすい)
