# Exploration: add-ios-layout-case-approved-diff

## 課題 / 動機

レイアウトの共通ケース表 (`core/layout-spec/cases.json`) の OS 差は、該当ケースに置く `approvedDiff` (差し替える期待値 + `reason` + `approvedBy`) でしか表せない (core/ADR-0009、`kasane/concepts/core/architecture/layout-case-table.md`「OS 差の統制」)。この統制を読むのは Android のローダーだけで、iOS のローダーは `approvedDiff` を持たない。

- Android: `android/layout-case-fixtures/kotlin/jp/kamusoft/ksdialogs/support/DialogLayoutCaseLoader.kt:80` 付近で `approvedDiff` を解釈し、`reason` / `approvedBy` を欠くエントリを無効にしている
- iOS: `ios/Tests/KsDialogsTests/Support/DialogLayoutCase.swift` の `DialogLayoutCase` は `approvedDiff` を持たない。型は `Decodable` なので、表にこのフィールドがあっても黙って読み飛ばし、共通の期待値で検証する
- 現在の表には `approvedDiff` が 0 件なので、観測できる影響はまだない。最初の iOS 向け差分が承認された時点で、iOS だけが承認済みの差を無視して赤くなる (または承認外の分岐を検出できない)

発見の文脈: 2026-09-26 の ksn-drift ディープ検証 (layout-case-table.md の照合)。

調査 (ksn-autopilot 2026-12-19、起点 64c4a3c):

- iOS の `DialogLayoutCase` は合成の `Decodable` で、`approvedDiff` に対応するプロパティが無い (`ios/Tests/KsDialogsTests/Support/DialogLayoutCase.swift:5`)。`JSONDecoder` は知らないキーを読み飛ばすので、承認済みの差も記録の欠けた差も区別なく無視される
- Android は `approvedDiff.android` だけを読み、`reason` / `approvedBy` が無いか空文字なら `AssertionError` で表の読み込みごと失敗する。`expected` に書いたフィールドだけを上書きする (`android/layout-case-fixtures/kotlin/jp/kamusoft/ksdialogs/support/DialogLayoutCaseLoader.kt:97`)
- Android の判定には漏れが 1 つある。`reason` / `approvedBy` が JSON の `null` だと、`JSONObject.optString` が文字列 `"null"` を返すため、記録があるものとして通る (同ファイル 99〜101 行)
- この解釈を固定するテストは両 OS とも無い。Android の `DialogLayoutCaseTableLoadingTests` と iOS の「ケース表が読み込めている」は、本物の表が空でないことだけを見る。表に `approvedDiff` が 0 件なので、解釈が壊れてもどのテストも落ちない
- Dialog・Loading・Toast の表テスト (Android は Compose の中身も) は、両 OS ともすべて `DialogLayoutCaseLoader.table` の `expected` を読む。ローダーを直せば全部に効く

## 検討した選択肢 (却下案と理由を含む)

- 記録の欠けた記録を無効として無視し、共通の期待値で検証する案 — 却下。表に書いた差が効かない理由が分からないまま、別の形のテスト失敗になる。Android の今の動きとも違う
- 自己テストの見本を本物の表に 1 件置く案 — 却下。表は凍結した受け入れ基準で (core/ADR-0009)、見本のケースが全量検証にも入ってしまう
- 一時ファイルの表を読ませる案 — 却下。文字列を渡せば同じ解釈の経路を通せるので、ファイルを用意する分だけ余計になる
- 相手の OS のエントリの記録も検査する案 — 却下。どのエントリも、その OS のローダーが検査する。Android の今の動きも自分の OS のエントリだけを見る

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 1 — 委任状の「対象」の前倒しの判断): iOS のローダーも `approvedDiff.ios` を読み、`expected` に書いたフィールドだけを共通の期待値に上書きする
- 自律決定 (ksn-autopilot、根拠: 1 — 同上): `reason` / `approvedBy` が無い・空文字・`null` のエントリは、ケース ID を含む失敗として表の読み込みを失敗させる
- 自律決定 (ksn-autopilot、根拠: 1 — 同上「記録の欠けは両 OS とも失敗」と、2 — core/ADR-0009): Android で `null` の記録が通る漏れも同じ change で塞ぐ。本物の表には `approvedDiff` が無いので、今のテストの結果は変わらない
- 自律決定 (ksn-autopilot、根拠: 1 — 同上「解釈を固定する自己テスト」と、4): 両 OS のローダーに、JSON を渡して表を解釈する入口を設ける (本物の表の読み込みも同じ入口を通す)。自己テストはテスト内の JSON 文字列で「一部だけの上書き」「記録の欠け」「相手の OS 向けだけのエントリは共通の期待値のまま」を固定し、両 OS とも既存の表の読み込みのテストの隣に置く
- 自律決定 (ksn-autopilot、根拠: 1 — 同上): `core/layout-spec/cases.json` は変えない

## ADR 候補 (作成済み: なし / 未起票: なし)

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

なし

## 変更級の推奨: S

テストの補助コードとそのテストだけの変更で、ライブラリの公開 API・挙動と本物のケース表は変わらない。UI も無い。
