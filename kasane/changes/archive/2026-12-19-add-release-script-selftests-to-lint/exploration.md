# Exploration: add-release-script-selftests-to-lint

## 課題 / 動機

release workflow (`.github/workflows/release.yml`) と `scripts/release/` の判定は、リリースのときにしか本番で通らない。退行を見張るのは各スクリプトの `--selftest` だけだが、それは検証 CI の lint job に載っておらず、手元で回さない限り印が残らない (handbook cross/local-development-setup.md「リリース用スクリプトの自己テストを回す」)。同じ理由で、workflow の構文退行を `actionlint` で CI 上で検出する手段も無い。

発見の文脈: add-release-workflow の tasks 2.5 (lint job に載せない判断) と review-001 Suggestion、fix-release-published-wait の review-001 / 002 Suggestion (自己テストが CI で回らない・`actionlint` が CI から呼ばれていない)、verify-001 所見 (monorepo tag の別 commit 検出だけが自己テストを持たない)。いずれも phase-9 の蒸留 (2026-09-10) で後続の change へ申し送られた。

1. ~~**`scripts/release/*.sh --selftest` と `set-readme-version.py --selftest` を lint job に載せる**~~
   **→ change backport-registry-wait-hardening へ移管 (2026-09-13)**。KsSettingsView の知らせを受けた翻案に同梱する。
   なお `set-readme-version.py` は change install-examples-and-release-notes で撤去するため接続対象から外れた。
   以下は移管時点の記述 — 数秒で終わりネットワークへ出ない (HTTP 送信関数はモックへ差し替わる)。`set-readme-version.py` の自己テストは実物の README と Skill を複写して置換を試すため、docs-refresh や skills の改稿でインストール例の行の形が変わった change の CI で気づける
2. **`actionlint` を lint job に載せる** — 現状 `release.yml` は shellcheck の info / style 3 件のみで error 0 件。既存 workflow 7 本にも同種の info があるため、error だけを失敗にする形にするか、指摘を先に消すかを決める
3. **monorepo tag の別 commit 検出のスクリプト化** — `release.yml` の validate と publish の tag 照合だけが自己テストを持たない。1 に同梱するなら `scripts/release/` に切り出して `--selftest` を持たせる
4. ~~**自己テストの逆対照が hang で表れる件**~~ **→ 同じく backport-registry-wait-hardening へ移管 (2026-09-13)**。 (fix-release-published-wait review-002 Suggestion) — `central-portal.sh` の複数 ID 待ちの台本を 1 件伸ばすと、誤実装が「終わらない」ではなく NG で出る。CI に載せる前に入れておくと赤で出る

調査 (ksn-autopilot 2026-12-19、起点 7e6226d):

- 項目 2: 今も `actionlint` は CI のどこからも呼ばれていない (`.github/workflows/` と `scripts/` に呼び出しが無い)。`release.yml` は手動の起動でしか動かず、publish の step は dry-run でも実行されないので、publish の中の書き間違いは本番のリリースで初めて分かる
- 手元の actionlint 1.7.12 と shellcheck 0.11.0 で全 workflow (11 ファイル) を検査した結果は 18 件。9 件は `xcode-27` ランナーのラベルを actionlint が知らないことによる誤検出、残る 9 件は shellcheck の style 1 件 (SC2001、`.github/workflows/ci.yml:70`) と info 8 件 (SC2012)。actionlint 自身の本物の指摘と、shellcheck の warning 以上は 0 件
- actionlint は shellcheck が見つからないと、`run:` の検査を省いて終了コード 0 で終わる (手元で shellcheck の無い PATH を作って確かめた)
- `ubuntu-24.04` ランナーには shellcheck 0.9.0 が入っていて、actionlint は入っていない ([ランナーイメージのソフトウェア一覧](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2404-Readme.md)、Image Version 20261129.29.1)。手元の 0.11.0 とは版が違う
- 項目 3: 起票の時点と同じく、monorepo の tag の照合は `.github/workflows/release.yml` の 3 か所 (`:143` の Verify monorepo tag・`:708` の Re-check external state・`:1353` の Push monorepo tag) に `git rev-parse` / `git rev-list` の比較として書かれている。照合の結果から publish を続けてよいかを決める判定は `scripts/release/check-resume-eligibility.sh` にあり、その自己テストは lint job で回っている

## 検討した選択肢 (却下案と理由を含む)

項目 2 の失敗の条件を置く場所:

- **`.github/actionlint.yaml` の `paths.*.ignore` に書く (採用)** — CI と手元で、引数なしの `actionlint` が同じ判定になる
- `SHELLCHECK_OPTS=--severity=warning` を CI の step に書く — 却下。手元の実行では同じ環境変数を付けないと info / style で失敗し、CI と結果が食い違う
- 既存の info / style 9 件を先に直し、すべての指摘を失敗にする — 却下。cross/ADR-0031 が「info と style は失敗にしない」と決めている

shellcheck の版の差の扱い:

- **ランナーに入っている shellcheck を使い、step で版を表示する (採用)** — `ubuntu-24.04` の shellcheck は OS の配布パッケージで、版が変わるのはランナーイメージの指定を変えるときにほぼ限られる。shellcheck が無くなったときは、版の表示が失敗して step が落ちる
- shellcheck も版と SHA-256 を固定して取得する — 却下。版の差はなくせるが、外部のバイナリの取得がもう 1 つ増える。cross/ADR-0031 の「外部のバイナリの取得が 1 つ増える」を超える

項目 3 (monorepo の tag の照合のスクリプト化) — 取り下げる:

- 照合は git のコマンド 2 つの比較で、スクリプトにして増えるのは自己テストだけ。分岐の多い「続けてよいか」の判定は、すでに自己テストを持つスクリプトに切り出されている
- 3 か所は比較の式が同じでも、結果の扱いが違う (別の commit なら失敗する / 状態を記録して後の判定に渡す / tag の作成を飛ばす)。共通のスクリプトにしても、呼び出し側の分岐は workflow に残る
- 書き間違い (構文・存在しない式の参照・シェルの誤り) は、項目 2 の検査が拾うようになる。比較の向きを間違えるような論理の誤りは拾えないまま残る

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 優先順の 1・「対象」の表の前倒しの判断と cross/ADR-0031): lint job に「Install actionlint」と「Workflow lint (actionlint)」の 2 step を足す。前者は既存の gitleaks の取得と同じ形で、版 1.7.12 と linux_amd64 の SHA-256 を job の `env` で固定する。対象は `.github/workflows/` の全 workflow
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・cross/ADR-0031 と、優先順の 4): `.github/actionlint.yaml` を新しく作り、`xcode-27` のラベルの登録と、shellcheck の info / style を失敗にしない設定を置く
- 自律決定 (ksn-autopilot、根拠: 優先順の 4): shellcheck はランナーに入っているものを使い、`shellcheck --version` を先に実行して、無いときに step を失敗させる
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・「対象」の表の前倒しの判断): 項目 3 は取り下げる (理由は「検討した選択肢」)
- 既存の workflow の info / style の指摘 9 件は直さない。`.github/workflows/release.yml` と `scripts/release/` には触らない (別の項目の変更がマージを待っているため)
- 蒸留時に反映: decisions (cross) — cross/ADR-0031 を accepted にし、cross/ADR-0029 に `amended-by` を付け、index を更新する
- 蒸留時に反映: handbook `kasane/handbook/cross/verification-ci.md` — 検査の数を 12 から 13 に直す 3 か所と、表に足す 1 行。文面は下の「handbook に反映する文面」

### handbook に反映する文面

`kasane/handbook/cross/verification-ci.md`:

- frontmatter の `description`: 「cross/ADR-0026・0029 (lint の 12 検査)」→「cross/ADR-0026・0029・0031 (lint の 13 検査)」
- job の表の lint の行: 「12 検査 (下表)」→「13 検査 (下表)」
- 検査の一覧の前の段落: 「lint job の 12 検査は」→「lint job の 13 検査は」
- 検査の一覧の表の末尾に足す行:

```markdown
| workflow の構文検査 (actionlint) | `.github/workflows/` の全 workflow の構文・式と、`run:` の中身 (shellcheck)。失敗の条件は actionlint 自身の指摘と shellcheck の warning 以上で、info と style は失敗にしない。ランナーラベルの登録と失敗の条件は `.github/actionlint.yaml` が持ち、手元では shellcheck も入れたうえで、リポジトリルートで `actionlint` を引数なしで実行すると同じ条件で判定する (shellcheck が無いと `run:` の検査を省いて成功する)。CI の shellcheck はランナーに入っているものを使うため、手元と版が違うと warning の有無が変わりうる (cross/ADR-0031) |
```

## ADR 候補 (作成済み: cross/ADR-0031 (proposed) / 未起票: なし)

lint job の検査の集合は cross/ADR-0022 (accepted、8 検査) が持つ。1 と 2 を載せるなら検査の集合が変わるため、0022 を amends する ADR を起票する (0020 → 0021 → 0022 と同じ型)。

**前提の更新 (2026-09-26、ksn-drift)**: その後、検査の集合は cross/ADR-0026 (11 検査、項目 1 の自己テストを含む) と cross/ADR-0029 (12 検査) で改訂された。残る項目 2 (`actionlint`) と 3 (tag 照合のスクリプト化) を載せるなら、amends の相手は現行の系譜の末尾である cross/ADR-0029 になる。

## 未決の論点

なし。起票の時点の疑問点は次のとおり決まった:

- `actionlint` の info / style の指摘を先に消すか → 消さずに、失敗の条件から外す (cross/ADR-0031)
- 項目 3 を同梱するか → 取り下げる (「検討した選択肢」)
- 姉妹ライブラリ KsSettingsView への知らせ → 2026-09-13 に決着済み (2026-09-10 の知らせに含めて送り、向こうが先に実装して返してきたものを backport-registry-wait-hardening で取り込んだ)

## UI 素材 (ui/references/ の一覧と注釈)

なし

## 残った範囲と変更級

2026-09-13 に項目 1・4 を change backport-registry-wait-hardening へ移管したため、本起票に残るのは
**項目 2 (`actionlint` を lint job に載せる)** と **項目 3 (monorepo tag の別 commit 検出のスクリプト化)** の 2 つ。
phase-9 agenda の申し送り「actionlint の CI 未搭載」もここに紐づく。

上の 2 つのうち、この change で行うのは項目 2 だけで、項目 3 は取り下げた。

## 変更級の推奨: S

CI の lint job への step の追加と設定ファイル 1 つで、公開 API・製品のコードに触れず、戻すのも step を消すだけで済む。lint job の検査の集合を変える決定は cross/ADR-0031 が持つ。
