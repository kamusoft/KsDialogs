# actionlint の追加を確かめた記録

2026-12-19 に手元 (macOS、actionlint 1.7.12・shellcheck 0.11.0) で確かめた。GitHub Actions は起動していない。

## SHA-256 の出所

`.github/workflows/ci.yml` の `KS_ACTIONLINT_SHA256` は、actionlint の GitHub Releases が配る公式のチェックサム一覧の `linux_amd64` の行の値である。

| 見たもの | `actionlint_1.7.12_linux_amd64.tar.gz` の SHA-256 |
|---|---|
| [公式のチェックサム一覧](https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_checksums.txt) | `8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8` |
| GitHub Releases の API が返す配布物の digest | 同じ値 |
| 配布物をダウンロードして計算した値 | 同じ値 |

## 検査が働くこと

`.github/` をリポジトリの外へ写し、1 つの写しに 1 つずつ変更を入れて、`ci.yml` の「Workflow lint (actionlint)」の `run:` の中身をそのまま `bash -e` で実行した。

| 写しに入れた変更 | 終了コード | 出た指摘 |
|---|---|---|
| なし | 0 | なし |
| `release.yml` の Push monorepo tag の `if:` を `iff:` にする (構文の誤り) | 1 | `unexpected key "iff" for step to run shell command` |
| `release.yml` の `steps.state.outputs.publish-needed` を 1 か所 `steps.stat.outputs.publish-needed` にする (存在しない式の参照) | 1 | `property "stat" is not defined in object type` |
| Push monorepo tag の `run:` に使わない変数の代入を足す (shellcheck の warning) | 1 | `SC2034:warning` |
| 同じ `run:` に `fi` の無い `if` を足す (shellcheck の error) | 1 | `SC1046:error` など 4 件 |
| 同じ `run:` に引用符の無い変数の展開を足す (shellcheck の info) | 0 | なし (設定ファイルを外すと `SC2086:info` が出る) |
| `verify-ios.yml` の `xcode-27` を `xcode-28` にする (登録の無いラベル) | 1 | `label "xcode-28" is unknown` |
| `.github/actionlint.yaml` を外す | 1 | ラベルの誤検出 9 件と、shellcheck の info / style 9 件 |

- 対象の範囲: 全 workflow のそれぞれに構文の誤りを 1 つ入れると、11 ファイルで 11 件の指摘が出た
- shellcheck が無いとき: shellcheck の無い PATH では、`SC2034:warning` を入れた写しでも `actionlint` 単体は終了コード 0 で終わる。step は `shellcheck --version` で終了コード 127 になり失敗する
- `autopilot/backlog-20261219--fix-wait-published-unreachable-arm` の `release.yml` に差し替えた写しでも、指摘は 0 件だった
- 所要: 全 workflow の検査で約 0.5 秒

## 取得の step

「Install actionlint」の `run:` の中身を、`curl` を「ダウンロード済みの配布物を置くだけのスクリプト」に、`sha256sum` を `shasum -a 256` に差し替えて実行した (macOS の `sha256sum` は `--strict` を受け付けない)。

- 組み立てた URL は、チェックサムを確かめた配布物の URL と一致した
- 正しい SHA-256 では終了コード 0 で、`actionlint` (x86-64 の ELF) が展開され、`GITHUB_PATH` にその場所が書かれた
- SHA-256 を 1 文字変えると、照合で終了コード 1 になり、展開に進まない

## 確かめていないこと

- `ubuntu-24.04` ランナーの shellcheck 0.9.0 での実行結果。確かめたのは 0.11.0 だけである。shellcheck の [変更履歴](https://github.com/koalaman/shellcheck/blob/master/CHANGELOG.md) の 0.10.0 と 0.11.0 の節を読んだ範囲では、0.9.0 だけが warning を出すと分かる項目は見つからなかったが、0.9.0 で 0 件になることの証明にはならない。0.9.0 だけが出す warning があれば、`develop` への最初の push で lint job が失敗する
- linux_amd64 の `actionlint` の実行。手元で動かしたのは同じ版の macOS 向けのもの
