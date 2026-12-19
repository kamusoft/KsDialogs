# Exploration: fix-wait-published-unreachable-arm

## 課題 / 動機

KsSettingsView からの知らせ (`../KsSettingsView/kasane/outbox/KsDialogs/2026-09-14-wait-published-empty-state-arm-unreachable.md`、kind: bug) による簡易起票 (2026-09-14)。

`scripts/release/central-portal.sh` の公開待ち (`cmd_wait_published`) にある空文字アーム (`"")` は、本番の呼び出し文脈では実行されていない。

- 状態照会 (`deployment_state`) は HTTP 200 以外で `fail` を呼び、`fail` は `exit 1` する
- 冒頭の `set -euo pipefail` の下では `state="$(deployment_state "${id}")"` の代入がコマンド置換の終了コードを引き継ぎ、その場でスクリプトが終了する。空文字はアームに届かない
- `--selftest` は検査を `if ( ... )` の条件部で呼ぶため bash が errexit を抑止し、アームに届いて緑になる。つまり検査が緑である理由 (アームが働いた) は本番には存在しない

相手側の実測 (こちらのスクリプトの写しで `http_request` を台本モックに差し替え、`main` の `case` から素のコマンドとして起動): 503 → PUBLISHED の台本で exit 1・照会 1 件・アーム到達 0 回。`-e` だけ外した写しではアーム到達 1 回。

**現時点で KsDialogs の挙動は壊れていない。** アームの意図が「答えの返らない照会は待たずに止める」(即失敗) であり、到達しなくても `deployment_state` の即失敗で同じ観測結果 (exit 1・照会 1 件・`::error::` 1 本) になる。壊れているのは次の 2 点:

- アームが本番では実行されない死んだコード
- コメントが言う「内側の層」が本番には存在せず、同じ結果を出しているのは errexit という設計外の経路

公開待ちの意図を「即失敗」から変えた瞬間に実害になる構造 (KsSettingsView は意図を「Portal の単発の 5xx / 429 は吸収して待ち続ける」へ変えたことで、スイープの実測とレビューで機能の不成立として露見した。本番リリースでの事故ではない)。

相手側の対応は `../KsSettingsView/kasane/decisions/cross/0031-query-failure-as-state-value-not-fail.md` (accepted、2026-09-14): 照会そのものが行えなかったことを `fail` ではなく状態値 `UNRESOLVED` で返し、致命かどうかの判断を呼び出し側 (`status` / `release` / `drop` は失敗、検証待ちは 1 回で失敗、公開待ちだけ連続回数で判断) へ移した。代入の成否に依存しなくなるので errexit の効き方が結果を変えない。

相手側が却下した案 (再検討の材料):
- `|| state=""` を足すだけ: その 1 行を消しても自己テストが緑のままになり、検出力 0 の箇所を新設する
- `( set -e; ... )` で検査文脈を張り直す: bash 3.2 では errexit が再武装されず、CI の bash 5 と挙動が割れる
- 待機関数を allowlist 型にする: Portal が状態名を足した時点でリリースが即失敗する
- 公開待ちも 1 回で失敗させる: 取り消せない `release` の後で単発の 5xx に落ちる。同じ経路の `wait-for-registries.sh` が逆の方針 (判定不能でも待つ) で非対称に理由が無い (相手側オーナー裁定 2026-09-13)

調査 (ksn-autopilot 2026-12-19、起点 ecfebe1):

- 原因は起票のとおり。`deployment_state` (`scripts/release/central-portal.sh:208`) は HTTP 200 / 404 以外と状態を読めない応答で `fail` (`exit 1`) し、公開待ちは `state="$(deployment_state "${id}")"` (`:293`) で受ける。本番は `main` から素のコマンドとして呼ばれ `set -e` が効くので、代入の時点で終了し、空文字のアーム (`:304`) には届かない
- 公開待ちは取り消せない `release` の後に回る (`.github/workflows/release.yml:1333` の step)。ここで Portal が 1 回 5xx / 429 を返すだけで publish job が失敗する。対して公開後の反映待ち `scripts/release/wait-for-registries.sh` は「判定不能でも待機は続ける」方針 (同ファイル冒頭の説明) で、同じリリース経路の中で扱いが割れている
- 照会の結果を受ける箇所は 5 つ: `cmd_status` (`:231`)・`cmd_wait_validated` (`:244`)・`cmd_release` (`:264`)・`cmd_wait_published` (`:293`)・`cmd_drop` (`:330`)。状態値で返すと、`cmd_wait_validated` と `cmd_drop` の既定の分岐 (`*`) は、手当てしなければ「決着した」「削除しない」として正常終了する
- `central-portal.sh` を呼ぶ外側は `release.yml` と `scripts/release/central-resume.sh` の `portal_status` の 2 つ。どちらも別プロセスとして起動して終了コードを見るので、`status` / `wait-validated` / `drop` が失敗で終わる限り影響を受けない
- 通信失敗 (curl の失敗) は `http_request` (`:163`) が `fail` で `::error::` の注釈を出す。公開待ちが吸収する照会でもここを通るため、このままだと成功した実行に赤い注釈が残る。`http_request` を使う 3 つの呼び出し元 (`deployment_state`・`cmd_release` と `cmd_drop` の要求・`cmd_published`) は、どれも空の応答を自分の注釈つきの失敗にしている
- KsDialogs の公開待ちは複数の deployment を 1 巡で照会する (KsSettingsView は 1 件だけ)。連続回数を何について数えるかは相手の契約に無い

## 検討した選択肢 (却下案と理由を含む)

- **公開待ちも 1 回で失敗させたまま、到達しないアームだけを消す** — 却下。取り消せない `release` の後で単発の 5xx に落ちる弱さが残り、`wait-for-registries.sh` と扱いが逆のままになる (委任状の前倒しの判断)
- **代入に `|| state=""` を足して空文字のアームを生かす** — 却下。その 1 行を消しても自己テストは緑のままで、本番でだけ壊れる形が残る
- **自己テストの検査を `( set -e; ... )` で囲んで本番の文脈に合わせる** — 却下。macOS の bash 3.2 では条件部の中で errexit が再び効かず、CI の bash 5 と結果が割れる
- **既知の状態だけ待ち続け、未知の状態名は失敗にする** — 却下。Portal が状態名を足した時点でリリースが止まる
- **連続回数を deployment をまたいだ 1 本の通し番号で数える** — 却下。2 枠を照会する 1 巡の間だけ Portal が不調だと、1 巡で 2 回ぶん数えられ、次の巡回の 1 件目で失敗する。枠の数で許す長さが変わる
- **照会回数 (巡回) の単位で数える** — 却下。片方の枠だけが答えないときと、枠が交互に 1 回ずつ答えないときを区別できない
- **`http_request` の注釈を残す** — 却下。吸収して成功した実行に `::error::` が残り、見守りで失敗と読み違える

## 決定事項

スコープは `scripts/release/central-portal.sh` と、その待ちの形に合わせた時間予算の検査 (`scripts/release/check-time-budget.py` と `release.yml` の内訳コメント)。

1. 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の前倒しの判断): `deployment_state` は、照会そのものが行えなかったこと (通信失敗・200 / 404 以外の応答・状態を読めない応答) を `fail` ではなく状態値 `UNRESOLVED` で返す。理由は注釈にせず標準エラーへ 1 行出し、`::error::` は致命と判断した呼び出し側が出す (ADR 候補)
2. 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の前倒しの判断): 致命かどうかは呼び出し側が決める。`status`・`wait-validated`・`release`・`drop` は今と同じく 1 回で失敗し、`release` の POST と `drop` の DELETE は送らない。`wait-published` だけが連続 2 回まで吸収し、3 回目で失敗する。到達しない空文字のアームは消す (ADR 候補)
3. 自律決定 (ksn-autopilot、根拠: 優先順の 4): 連続回数は deployment ID ごとに数える。取り出せた照会を挟めば 0 に戻る。吸収したときは何回目かを 1 行出し、諦めるときの理由には回数・経過秒数・ID を添える (ADR 候補)
4. 自律決定 (ksn-autopilot、根拠: 優先順の 1): `http_request` の通信失敗も注釈にせず、標準エラーの素の行と失敗の戻り値にする。決定 1 の「注釈は致命と判断した側が出す」を通信失敗でも守るため。`release`・`drop`・`published` は空の応答を自分の注釈つきの失敗にしているので、終了コードは変わらない
5. 自律決定 (ksn-autopilot、根拠: 優先順の 2・cross/ADR-0026): 公開待ちの時間予算の「最後の照会」を 1 件ぶんから 2 枠ぶんにする。これまでは最初の時間切れで失敗していたが、吸収すると最後の 1 巡で 2 枠とも応答上限 (300 秒) まで待ちうる。合計は 112 分から 117 分になり、150 分の打ち切りは変えない
6. 自律決定 (ksn-autopilot、根拠: 優先順の 4): 自己テストを CI へ載せる順序は問題にならない。`central-portal.sh --selftest` は既に lint job で走っている (cross/ADR-0026)
7. 自律決定 (ksn-autopilot、根拠: 優先順の 1): 本番の呼び出し文脈は自己テストでは代表されないので、`main` から素のコマンドとして起動する台本 (503 が 2 回のあと PUBLISHED・503 が 3 回・429・通信失敗・ほかのサブコマンド) をリポジトリの外で回し、結果を `evidence/` に残す

- 蒸留時に反映: decisions (cross) — 下の「ADR 候補」を起票する。番号は蒸留で決め、`central-portal.sh` の `DEPLOYMENT_STATE_UNRESOLVED` の説明コメントに ADR ID を添える
- 蒸留時に反映: handbook `kasane/handbook/cross/release-procedure.md` の「失敗した位置」の表 — 「Maven の公開待ち (照会が続けて答えない)」の行を足す。単発の応答不良は吸収され、同じ deployment の照会が 3 回続けて答えなかったときだけ失敗する。ID は残り、次の attempt が release を送り直さずに公開待ちから続ける
- 蒸留時に反映: concepts `kasane/concepts/cross/architecture/release-workflow.md` — 「release と公開待ち」の行か「保証すること」に、公開待ちだけが Portal の単発の応答不良を吸収し、状態照会・検証待ち・release・drop は 1 回で失敗することと、その理由 (取り消せない release の後に回る位置) を書く。「待ちの時間予算」の publish の式の「最後の照会の応答上限」を「最後の 1 巡の照会 (2 枠) の応答上限」に直す

## ADR 候補 (作成済み: なし / 未起票: 1 件)

**リリーススクリプトの照会の失敗は状態値で表し、致命かどうかは呼び出し側が決める** (cross。KsSettingsView の cross/ADR-0031 と同じ契約)

- 決めること: 決定事項の 1〜3。照会の失敗を `fail` で表すと、呼び出しが必ずコマンド置換になるため、受け側の分岐に届くかどうかが errexit の効き方で決まる。本番 (素のコマンド) では代入で終わり、自己テスト (条件部) では分岐に届くので、緑の検査が本番を表さない。状態値なら両方の文脈で同じ経路が走る
- 公開待ちだけが吸収する理由: 取り消せない `release` を送った後に回るため。反映待ち (`wait-for-registries.sh`) が判定不能でも待つ方針とも揃う
- 引き受けること: 照会の結果を受けるすべての経路が `UNRESOLVED` を扱う責任を持つ。見落とすと、既定の分岐で失敗が正常終了に化ける
- 却下案: 上の「検討した選択肢」のうち、1 回で失敗のまま・`|| state=""`・`( set -e; ... )`・未知の状態名を失敗・通し番号で数える

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

なし。

## 変更級の推奨: S

判定 (ksn-autopilot 2026-12-19): S。リリーススクリプト 1 本の失敗時の扱いの修正で、ライブラリの公開 API・データ形式に触れず、可逆で局所的。残す判断は ADR 1 本で足りる。

起票時の暫定: S。触るのは `scripts/release/central-portal.sh` 1 本と自己テストのみ、公開 API 変更なし、可逆。ただし公開待ちの意図を変える (吸収型にする) 判断を含めるなら、リリース手順の契約 (handbook/cross/release-procedure.md の失敗時の表) に触れるため M に上がる可能性がある。
