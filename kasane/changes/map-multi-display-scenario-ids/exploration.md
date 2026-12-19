# Exploration: map-multi-display-scenario-ids

## 課題 / 動機

重ね出し (複数ダイアログ) の core 契約 `kasane/concepts/core/api/multi-display-semantics.md:29` で、「上から順に閉じる」「重ね出し中に外側をタップ」の **2 ケースに対して Scenario ID `PB-MD-01`・`PB-MD-02`・`PB-MD-03` の 3 つが括弧書き**されていて、どの ID がどのケース (と、どの観察結果) に対応するのかが読めない。`PB-MD-04` (下を先に閉じたときの見え方) と `PB-MD-05` (器が外れたときの cancelled) は個別に節・文で対応が付いている。Scenario ID は両 Native 実装の同名テストと契約を結ぶ鍵 (core/ADR-0016) なので、対応が読めないと契約とテストの照合ができない。baseline (split-concepts-platform-surface 着手時点) から存在。

発見の文脈: split-concepts-platform-surface の tasks 2.1 (`multi-display-semantics.md` の core 書き直し) で Scenario ID 接頭辞のバッククォートを外したとき。同 change は契約の記述内容を変えない方針のため見送り。

調査 (ksn-autopilot 2026-12-19、起点 7ea94e7): 3 つの ID は 3 つの別々の操作に 1 対 1 で対応していて、文書から落ちたケースは無い。まとめ書きの「上から順に閉じる」に `PB-MD-01` と `PB-MD-02` の 2 つが入っていたため、対応が読めなくなっていた。該当の段落は今の `kasane/concepts/core/api/multi-display-semantics.md:30`。

| ID | テストの操作と確認内容 | iOS | Android |
|---|---|---|---|
| `PB-MD-01` | 上だけに完了を報告する。上だけが閉じて報告した値で完了し、下は表示されたまま結果未確定で残る | `ios/Tests/KsDialogsTests/DialogMultiDisplayTests.swift:35` | `android/ksdialogs-core/src/test/kotlin/jp/kamusoft/ksdialogs/DialogMultiDisplayTests.kt:39` |
| `PB-MD-02` | 上 → 下の順に、異なる値で完了を報告する。それぞれの show が自分に報告された値で完了し、表示中のダイアログは無くなる | 同 `:51` | 同 `:56` |
| `PB-MD-03` | 外側をタップする。上だけが cancelled になり、下は表示されたまま結果未確定で残る | 同 `:68` | 同 `:74` |

- 仕様の Scenario (`kasane/changes/archive/2026-08-22-add-presentation-behavior/specs/dialog-contract/spec.md:180`・`:185`・`:190`) も同じ 3 つの操作を定めている。`PB-MD-03` の前提には「外側タップキャンセル有効」がある
- 両 OS のテストは同じ操作と期待値で書かれていて、OS 差は無い

## 検討した選択肢 (却下案と理由を含む)

- `PB-MD-04` と同じく小節に割る: 却下。`PB-MD-04` の小節は「保証しないこと」の OS 差を説明するためのもので、3 つの ID は保証する挙動の具体例なので、「基本ルール」の中の表で足りる
- 段落の文中で、ケースごとに ID を添え直す: 却下。`PB-MD-01` と `PB-MD-02` はどちらも上から閉じる操作で、違いは「下が残ること」と「結果を取り違えないこと」のどちらを見るかにある。文中に添えるだけではこの違いが伝わらない
- ksn-drift のディープ検証の記録に吸収して閉じる: 却下。オーナーが変更として直すと決めている (委任状の「対象」の行)

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): `kasane/concepts/core/api/multi-display-semantics.md` の「基本ルール」に、`PB-MD-01`〜`PB-MD-03` を「ID / 操作 / 観察結果」の 3 行で書いた表を足し、段落の末尾のまとめ書きの括弧を外す。契約の内容とテストは変えない
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「対象」の行): この文書の書き換えは蒸留に送らず、この change の実装として行う
- 自律決定 (ksn-autopilot、根拠: 優先順の 4): 実測 (2026-08-15) の記述は、端末で確かめた事実なので段落に残す。表はテストが固定している操作と結果として、段落の後に分けて置く
- 蒸留時に反映: concepts の `kasane/concepts/log.md` — この change で対応表を足したこと (文書の `timestamp` の更新もあわせて判断する)

## ADR 候補 (作成済み: なし / 未起票: なし)

なし (契約の内容は変えず、ID とケースの対応を明示するだけ)。

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

なし

## 変更級の推奨: S (契約の文書 1 つの書き方の修正で閉じ、契約の内容・公開 API・テスト・ADR に触れず、戻しやすい)
