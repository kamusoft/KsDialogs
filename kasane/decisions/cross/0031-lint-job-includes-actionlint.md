---
id: 0031
title: 検証 CI の lint job に GitHub Actions workflow の構文検査 (actionlint) を加え、13 検査とする (0029 を一部改訂)
status: accepted
date: 2026-12-19
amends: [cross/0029]
---

## Context

workflow の構文や式の誤りを検出する検査が CI に無い。検証 CI の workflow は `develop` への push か `main` 宛ての pull request で動くので誤りに気づけるが、`release.yml` は手動の起動でしか動かず、publish の job は dry-run でも実行されない。publish の部分の書き間違いは、本番のリリースで初めて分かる。

cross/ADR-0029 は lint job を 12 検査に固定しており、検査を無断で足すことはできない。

前提: lint job は `ubuntu-24.04` で `timeout-minutes: 10`。実行環境のイメージに actionlint は含まれないため、gitleaks と同じく取得の step が要る。actionlint は shellcheck があれば `run:` の中身も検査する。`xcode-27` ランナーのラベルは actionlint の既定の一覧に無く、設定ファイルで登録しないと誤検出になる。

## Decision

cross/ADR-0029 の決定のうち「12 検査」を、これに **GitHub Actions workflow の構文検査 (actionlint) を加えた 13 検査**へ置き換える。他の決定 (各検査の対象・数え方・実行の形) は維持する。

対象は `.github/workflows/` の全 workflow とする。actionlint は版と SHA-256 を固定して取得する。失敗の条件は actionlint 自身の指摘と、shellcheck の warning 以上の指摘とし、info と style は失敗にしない。

## Alternatives Considered

- **CI に載せず、手元の開発手順に actionlint の実行を書く** — 却下。実行した印が残らず、実行を忘れても CI が止まらないので、書き間違いが本番のリリースまで残る状態が変わらない

## Consequences

- 正: `release.yml` を含む workflow の構文と式の誤りが、リリースを待たずに `develop` への push で検出される
- 負: lint job の検査が 1 つ増え、外部のバイナリの取得が 1 つ増える。版を上げるときは SHA-256 も合わせて更新する
- 負: GitHub が新しいランナーのラベルを足すたびに、actionlint の更新か設定ファイルへの登録が要る

## Revisit When

- actionlint の指摘が、動作に問題のない書き方で繰り返し lint job を止めるようになったとき
- lint job の所要が `timeout-minutes: 10` に対して余裕を失ったとき

---
出典: kasane/changes/archive/2026-12-19-add-release-script-selftests-to-lint/exploration.md (課題の項目 2・検討した選択肢・決定事項) / kasane/backlog-runs/archive/2026-12-19-backlog-20261219/charter.md (「対象」の表の前倒しの判断)
現行照合: 2026-12-19 確認。`.github/workflows/ci.yml` の lint job が、版 1.7.12 と SHA-256 を固定した actionlint を取得し (Install actionlint)、引数なしで全 workflow を検査する (Workflow lint (actionlint))。`.github/actionlint.yaml` は `xcode-27` のラベルを登録し、shellcheck の info と style だけを失敗の条件から外している。手元 (actionlint 1.7.12・shellcheck 0.11.0) では指摘 0 件。CI のランナーでの実行は確かめていない。判定: 維持
関連: cross/ADR-0029 (lint job の検査の集合。本決定で 12 → 13 検査に置き換える)
自動承認: ksn-autopilot backlog-20261219 (2026-12-19、オーナー未確認。改訂の方向はオーナー承認済み (委任状 backlog-20261219))
