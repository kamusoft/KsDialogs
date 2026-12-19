---
id: 0032
title: リリーススクリプトの照会の失敗は状態値で表し、致命かどうかは呼び出し側が決める
status: accepted
date: 2026-12-19
---

## Context

`scripts/release/central-portal.sh` は Central Portal に deployment の状態を照会し、その結果で待機・release・drop を決める。照会の関数 `deployment_state` は、deployment が無いこと (404) だけを状態値で返し、照会そのものが行えなかったとき (通信失敗・200 と 404 以外の応答・状態を読めない応答) はスクリプトを失敗で終わらせていた。

照会の結果は必ずコマンド置換で受けるため、失敗として返すと、受け側の分岐に届くかどうかが bash の errexit の効き方で決まる。本番は素のコマンドとして呼ぶので、代入の時点でスクリプトごと終わる。自己テストは検査を条件式の中で呼ぶので errexit が効かず、分岐に届く。公開待ちにあった「状態が空のとき」の分岐は自己テストでだけ実行され、検査が通っていても本番の動きを表していなかった。

公開待ちは、取り消せない release の要求を送った後に回る。ここで Central Portal が 1 回 5xx や 429 を返すだけでリリースが失敗していた。一方、同じリリース経路の反映待ち (`scripts/release/wait-for-registries.sh`) は、照会できなくても待ち続ける。

前提: 照会の結果はコマンド置換で受ける。自己テストは errexit の効かない文脈で検査を呼ぶ。release の要求は取り消せない。

## Decision

照会そのものが行えなかったことを、スクリプトの失敗ではなく状態値 (`UNRESOLVED`) で返す。致命かどうかは、照会の結果を受けた呼び出し側が決める。失敗の理由は標準エラーに通常の行で出し、GitHub Actions のエラー注釈 (`::error::`) は致命と判断した呼び出し側だけが出す。

照会の失敗を吸収して待ち続けるのは公開待ちだけとし、続けて失敗した回数が上限に達したら失敗にする。状態の表示・検証待ち・release・drop は 1 回の失敗で止め、release と drop の要求は送らない。公開待ちだけを分けるのは、取り消せない release の後に回り、一時的な応答不良で止めても取り消せるものが無いためである。反映待ちの方針とも揃う。

状態値で返せば、呼び出し側は代入の成否ではなく値で分岐する。errexit の効き方に左右されず、自己テストと本番が同じ分岐を通る。

## Alternatives Considered

- **公開待ちも 1 回で失敗させたまま、本番で届かない分岐だけを消す** — 却下。取り消せない release の後に、1 回の 5xx でリリースが失敗する弱さが残り、反映待ちと扱いが逆のままになる
- **代入に `|| state=""` を足し、空の状態の分岐を本番でも働かせる** — 却下。その 1 行を消しても自己テストは通り、本番でだけ壊れる形が残る
- **自己テストの検査を `( set -e; ... )` で囲み、本番と同じ文脈にする** — 却下。macOS の bash 3.2 では条件式の中で errexit が再び効かず、CI の bash 5 と結果が割れる
- **待ち続ける状態を列挙し、それ以外の状態名はすべて失敗にする** — 却下。Central Portal が状態名を足した時点でリリースが止まる

## Consequences

- 正: 照会の失敗の扱いが errexit の効き方に依存せず、自己テストが本番の分岐を表す
- 正: 取り消せない release の後に、Central Portal の一時的な応答不良だけでリリースが失敗しなくなる
- 正: 吸収して成功した実行に、エラー注釈が残らない
- 負: 照会の結果を受けるすべての箇所が `UNRESOLVED` を扱う責任を持つ。見落として既定の分岐に流すと、失敗が正常終了になる
- 負: 失敗の理由は状態値に含まれないため、別に標準エラーへ出す必要がある
- 負: 認証の誤りのような、待っても直らない失敗も、公開待ちでは上限の回数まで待ってから分かる

## Revisit When

- 前提 (Context) が崩れたとき
- 公開待ち以外にも、照会の失敗を吸収したい箇所が現れたとき

---
出典: kasane/changes/archive/2026-12-19-fix-wait-published-unreachable-arm/exploration.md (決定事項 1・2・4、検討した選択肢、ADR 候補) / kasane/backlog-runs/archive/2026-12-19-backlog-20261219/charter.md (「対象」の表の前倒しの判断) / ../KsSettingsView/kasane/decisions/cross/0031-query-failure-as-state-value-not-fail.md (同じ契約の先行の決定)
現行照合: 2026-12-19 確認。`scripts/release/central-portal.sh` の `deployment_state` が照会の失敗を `UNRESOLVED` で返し、結果を受ける 5 箇所 (`cmd_status` / `cmd_wait_validated` / `cmd_release` / `cmd_wait_published` / `cmd_drop`) がすべてこの値を扱う。吸収するのは `cmd_wait_published` だけ。自己テストも全件成功。判定: 維持
関連: cross/ADR-0024 (release を送った後にまとめて公開を待つ順序) / cross/ADR-0026 (自己テストと待ちの時間予算の検査を lint job で走らせる)
自動承認: ksn-autopilot backlog-20261219 (2026-12-19、オーナー未確認)
