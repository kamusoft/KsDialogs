# 本番の呼び出し文脈での確認

2026-12-19、macOS の /bin/bash 3.2.57 で実行。Central Portal には接続していない。

## 台本ごとの結果

`release.yml` の step と同じく、`set -euo pipefail` の bash から `central-portal.sh <サブコマンド> <ID>` を素のコマンドとして起動した。`--selftest` は検査を条件式の中で呼ぶので errexit が効かず、この文脈を表さない。

次の 2 通りで回し、修正後の 28 台本の結果 (終了コード・要求の件数・注釈の件数・最後の行) は 2 通りで完全に一致した。

- 写し: リポジトリの外の写しで `http_request` を台本のモックに差し替える
- 実物: スクリプトは変えず、`PATH` の先頭に台本どおり応答する偽の `curl` を置く (下の表はこちら)

列は「終了コード / 送った要求の件数 / `::error::` の行数」。修正前は ecfebe1 のスクリプト。

| 台本 (サブコマンド。無印は wait-published) | 修正前 (終了 / 照会と要求 / 注釈) | 修正後 (終了 / 照会と要求 / 注釈) |
|---|---|---|
| 503, 503, PUBLISHED | 1 / 1 / 1 | 0 / 3 / 0 |
| 503 x3, PUBLISHED | 1 / 1 / 1 | 1 / 3 / 1 |
| 429, PUBLISHED | 1 / 1 / 1 | 0 / 2 / 0 |
| 429 x3 | 1 / 1 / 1 | 1 / 3 / 1 |
| 通信失敗, 通信失敗, PUBLISHED | 1 / 1 / 2 | 0 / 3 / 0 |
| 通信失敗 x3 | 1 / 1 / 2 | 1 / 3 / 1 |
| 503, 503, PUBLISHING, 503, 503, PUBLISHED | 1 / 1 / 1 | 0 / 6 / 0 |
| 2 枠: 503 x4, PUBLISHED x2 | 1 / 1 / 1 | 0 / 6 / 0 |
| 2 枠: aaa だけ 503 x3 | 1 / 1 / 1 | 1 / 5 / 1 |
| FAILED | 1 / 1 / 1 | 1 / 1 / 1 |
| 404 | 1 / 1 / 1 | 1 / 1 / 1 |
| status: 503 | 1 / 1 / 1 | 1 / 1 / 1 |
| wait-validated: 503 | 1 / 1 / 1 | 1 / 1 / 1 |
| release: 503 | 1 / 1 / 1 | 1 / 1 / 1 |
| drop: 503 | 1 / 1 / 1 | 1 / 1 / 1 |
| status: 429 | 1 / 1 / 1 | 1 / 1 / 1 |
| wait-validated: 429 | 1 / 1 / 1 | 1 / 1 / 1 |
| release: 429 | 1 / 1 / 1 | 1 / 1 / 1 |
| drop: 429 | 1 / 1 / 1 | 1 / 1 / 1 |
| status: 通信失敗 | 1 / 1 / 1 | 1 / 1 / 1 |
| wait-validated: 通信失敗 | 1 / 1 / 2 | 1 / 1 / 1 |
| release: 通信失敗 | 1 / 1 / 2 | 1 / 1 / 1 |
| drop: 通信失敗 | 1 / 1 / 2 | 1 / 1 / 1 |
| release: VALIDATED, 204 | 0 / 2 / 0 | 0 / 2 / 0 |
| release: VALIDATED, 通信失敗 | 1 / 2 / 2 | 1 / 2 / 1 |
| drop: VALIDATED, 通信失敗 | 1 / 2 / 2 | 1 / 2 / 1 |
| published: 通信失敗 | 2 / 1 / 2 | 2 / 1 / 1 |
| status: 404 | 0 / 1 / 0 | 0 / 1 / 0 |

- 公開待ちは 2 回までの失敗を吸収して成功し、その実行に注釈は残らない。3 回続くと 3 件目で失敗する
- `status`・`wait-validated`・`release`・`drop` は修正前と同じく 1 回で失敗し、`release` の POST と `drop` の DELETE は送っていない (要求は照会の 1 件だけ)
- 通信失敗で `::error::` が 2 行出ていたものは 1 行になった。終了コードは変わらない

## 自己テストと時間予算

| 検査 | 結果 |
|---|---|
| `scripts/release/central-portal.sh --selftest` | 100 件成功 / 失敗 0 件 (修正前は 68 件)、約 4 秒 |
| `scripts/release/` の shell 8 本の `--selftest` | 8 本とも終了コード 0 |
| `python3 scripts/release/check-time-budget.py --selftest` | 16 件 / 失敗なし |
| `python3 scripts/release/check-time-budget.py` | publish 117 分 / 上限 150 分 (余裕 33 分) |
| lint 8 本と `check-publish-step-order.py` | 違反なし |

## 自己テストの検出力

写しを 1 か所ずつ壊して `--selftest` を回した結果。

| 壊し方 | 終了コード | NG の件数 |
|---|---|---|
| 照会の 5xx を fail に戻す | exit 1 | 2 |
| 理由行に注釈を付ける (読めない応答) | exit 1 | 2 |
| http_request を fail に戻す | exit 1 | 1 |
| 要求の失敗を受け止めない | exit 1 | 1 |
| status の判定を外す | exit 1 | 3 |
| wait-validated のアームを外す | exit 1 | 1 |
| drop のアームを外す | exit 1 | 1 |
| release の判定を外す (VALIDATED 以外の判定で止まる等価変異) | exit 0 | 0 |
| 許す回数を 1 回にする | exit 1 | 12 |
| 許す回数を 3 回にする | exit 1 | 4 |
| 数え直さない | exit 1 | 2 |
| 回数を次の巡回へ引き継がない | exit 1 | 5 |
| 回数を枠で共有する | exit 1 | 3 |
| 公開待ちのアームを外す (未知の状態として待ち続ける) | exit 1 | 5 |
| 吸収した行を出さない | exit 1 | 1 |

`release` の判定だけは外しても「`VALIDATED` 以外なら送らない」の判定で止まるため、結果は変わらない。残しているのは失敗の理由を正しく書くため。

ubuntu の bash 5 では回していない。`central-portal.sh --selftest` は検証 CI の lint job (ubuntu) が回す。
