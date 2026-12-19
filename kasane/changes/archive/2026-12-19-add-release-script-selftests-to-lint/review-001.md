# レビュー結果: add-release-script-selftests-to-lint (001 回目)

**日付**: 2026-12-19
**判定**: APPROVED

## サマリー
lint job に足した 2 つの step と `.github/actionlint.yaml` は、exploration.md の決定事項と cross/ADR-0031 のとおりに動く。リポジトリの外の写しで step の中身をそのまま実行し、構文・式・shellcheck の warning 以上では失敗し、info では失敗しないことを確かめた。指摘は、shellcheck を入れていない手元では判定が変わることを文面が書いていない 1 件 (Minor) だけで、CI の動きには影響しない。

## 照合した規約
- `kasane/handbook/cross/comment-policy.md` (always): `.github/actionlint.yaml` と `ci.yml` に足したコメント。外部参照は `cross/ADR-0031` だけで、履歴の記述や作業文書への参照は無い
- `kasane/handbook/cross/verification-ci.md` (`.github/workflows/` の変更・完了判定): lint job の検査の数と一覧、反映する文面
- `kasane/handbook/cross/ci-script-deletion.md` (`.github/workflows/**` の変更): 足した step に削除の操作は無い
- `kasane/handbook/cross/test-execution.md` (変更の完了判定): 製品のコードとテストに触れていないため、ビルドルートの実行は要求しない。どのルートも「全件成功」とは主張されていない
- 決定: cross/ADR-0029 (accepted)、cross/ADR-0031 (proposed。委任状でオーナーが方向を承認済み)

ロードしたスキル: ksn-review のみ (追加の指定なし)
相手の拠り所: 節なし

## 確認した観点

### 仕様充足
- 合意スコープとの一致: 2 つの step、版と SHA-256 の固定、対象は全 workflow、ラベルの登録、info / style を失敗にしない設定、`shellcheck --version` の先行実行がそろっている
- 触らない約束の範囲: `release.yml`・`scripts/release/`・handbook・decisions に差分は無い。項目 3 の取り下げは委任状の前倒しの判断と一致し、理由も書かれている
- deviation.md が無いことと矛盾する、記録の無い逸脱は無い

### 検査が働くこと
`.github/` をリポジトリの外へ写して `git init` し、`ci.yml` の「Workflow lint (actionlint)」の `run:` を取り出して `bash -e` で実行した (actionlint 1.7.12・shellcheck 0.11.0)。

| 写しに入れた変更 | 終了コード | 出た指摘 |
|---|---|---|
| なし | 0 | なし |
| `release.yml` の Push monorepo tag に使わない変数を足す | 1 | `SC2034:warning` |
| 同じ `run:` に `fi` の無い `if` を足す | 1 | `SC1046:error` など 4 件 |
| 同じ `run:` に引用符の無い変数の展開を足す | 0 | なし |
| `steps.state.outputs` を `steps.stat.outputs` にする | 1 | `property "stat" is not defined` |
| `needs.validate.outputs` を `needs.validat.outputs` にする | 1 | `property "validat" is not defined` |
| `verify-ios.yml` の `runs-on` を `xcode-28` にする | 1 | `label "xcode-28" is unknown` |
| `.github/actionlint.yaml` を外す | 1 | 18 件 (ラベル 9・SC2012 info 8・SC2001 style 1) |
| `PATH` から shellcheck を外す | 127 | step は `shellcheck --version` で止まる |
| 未マージの `autopilot/backlog-20261219--fix-wait-published-unreachable-arm` の `release.yml` に差し替える | 0 | なし |

- 全 11 ファイルに 1 つずつ構文の誤りを入れると、どのファイルでも指摘が出た。対象の漏れは無い
- evidence/actionlint-verification.md のうち、上の表で同じ変更を試した項目の結果は、記録と一致した

### 取得の安全性
- `KS_ACTIONLINT_SHA256` は、公式のチェックサム一覧の `linux_amd64` の行と、GitHub Releases の API が返す digest の両方に一致した
- 取得・照合・展開・`GITHUB_PATH` の形は既存の gitleaks の step と同じで、照合に失敗すると展開へ進まない

### shellcheck 0.9.0 との差 (文書と目視だけ)
- ランナーイメージの一覧で、`ubuntu-24.04` に shellcheck 0.9.0 があり actionlint が無いことを確かめた
- 変更履歴の 0.10.0〜0.11.0 で、0.9.0 だけが warning 以上を出しうると読めたのは SC2218 (定義より前の関数の呼び出し。0.11.0 で判定が改善) だった。workflow の `run:` にある関数は 3 つ (`emit_true`・`note_present`・`read_id`) で、どれも定義の後で呼ばれている
- 0.9.0 は、引用符の無いヒアドキュメントの中で配列の要素を算術展開すると異常終了する ([koalaman/shellcheck#2846](https://github.com/koalaman/shellcheck/issues/2846))。引用符の無いヒアドキュメントは `ci.yml` の 1 か所だけで、この書き方は無い
- したがって既知の差で落ちる見込みは低いが、0.9.0 で実行した確認ではない

### 蒸留へ送る文面
- 数を直す 3 か所 (`description`・job の表・一覧の前の段落) は、今の `verification-ci.md` の文言と一致し、ほかに「12 検査」と書いた規約は無い
- ADR-0031 の accepted 化、ADR-0029 の `amended-by`、index の更新がそろっている

### 既存の lint
`local-path-lint`・`identity-lint`・`comment-policy-lint`・`scenario-id-coverage`・`ci-skip-lint` (自己テストを含む)・`readme-example-lint`・`install-example-lint`・`check-time-budget`・`check-publish-step-order` は、すべて終了コード 0 だった。

## 指摘事項
### [🟡 Minor] shellcheck が無い手元では「同じ判定」にならないことが書かれていない
**該当箇所**: `exploration.md` の「handbook に反映する文面」の表に足す行、`.github/actionlint.yaml:3`
**問題点**: どちらも、手元でリポジトリルートから `actionlint` を実行すれば CI と同じ判定になると書いている。しかし actionlint は shellcheck が見つからないと `run:` の検査を省いて成功する。`SC2034:warning` を入れた写しを shellcheck の無い `PATH` で検査すると、出力なしの終了コード 0 だった。CI の step は `shellcheck --version` でこの状態を失敗にしているが、手元で引数なしの `actionlint` だけを実行する人には歯止めが無い。反映する文面が触れているのは版の差だけで、shellcheck が無い場合に触れていない。
**推奨修正**: 反映する文面の「手元では〜同じ判定になる」に、shellcheck を入れておくことが前提で、無いと `run:` の検査を省いて成功する旨を足す。`.github/actionlint.yaml` の冒頭にも「shellcheck が入っていれば」の条件を足すとよい。

## アクションプラン
1. (任意、蒸留の前) 上の Minor を、反映する文面と `.github/actionlint.yaml` のコメントに反映する
2. `develop` への最初の push で、lint job の「Workflow lint (actionlint)」が shellcheck 0.9.0 でも成功することを確かめる
