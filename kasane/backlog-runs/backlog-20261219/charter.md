# 委任状: backlog-20261219

承認: 2026-12-19 オーナー (同日、実行の途中で「保留の判断」の 1 行を足すことをオーナーが承認。ほかの項目は変えていない)

## 種類
起票消化

## 対象 (起票消化のみ)
| 項目 (change-id) | 推定級 | 触る範囲の見当 | 前倒しの判断 | 承認済みモック |
|---|---|---|---|---|
| android-dialog-window-ime-api29 | M | `android/ksdialogs-core/` の DialogContainer・DialogWindowSystemBars・DialogLayoutHost (Loading の器は要否を調べて決める)、`android/` の androidTest | API 24〜29 のときだけ器のウィンドウを `SOFT_INPUT_ADJUST_RESIZE` にし、置き場の計算からキーボード分を除く。API 30 以上は変えない。OS がウィンドウをずらす動き (pan) が無くなることは受け入れる。ただし API 29 の実測で、通常の入力欄 (View の `EditText`・MAUI の `Entry`) がキーボードに隠れると分かったら保留にする。キーボードを避ける置き場を契約に足す案は範囲の外。見た目のモックは作らず、「中身に ime の高さが届く」「器の位置と大きさが動かない」を数値で判定する (この範囲は見た目の変更として止めない) | — |
| tidy-ios-presentation-internals | S | `ios/Sources/KsDialogs/Presentation/DialogContainerViewController.swift`、`ios/Tests/KsDialogsTests/DialogTransitionTests.swift` | 起票の 1 (提示前の撤去の一本化) と 4 (撤去要求〜完了通知の間の解放のテスト) だけを行う。2 (覆いの同期開始) と 3 (実描画テストへの置き換え) は、理由を exploration.md に書いて行わない | — |
| add-ios-layout-case-approved-diff | S | `ios/Tests/KsDialogsTests/Support/DialogLayoutCase.swift` と自己テスト、`android/layout-case-fixtures/`、`android/ksdialogs-core/src/androidTest/` | iOS のローダーも `approvedDiff` を読む。`reason` / `approvedBy` が欠けた記録は Android と同じくテストを失敗させる。解釈を固定する自己テストを iOS と Android の両方に足す。本物のケース表は変えない | — |
| docs-refresh-scribe-unfilled-report | S | `.agents/skills/docs-refresh/SKILL.md`、同 `references/prompt-skill.md`・`references/prompt-readme.md` | 報告項目に「未記入の箇所と理由」を足す。未記入のある単位は完了にせず 1 回だけ再委譲し、残ればユーザーに確認する。未記入の残るファイルに関わる concept のハッシュは旧値のまま保つ。完了サマリに未記入の一覧を載せる。KsSettingsView の対の起票は待たない | — |
| fix-wait-published-unreachable-arm | S | `scripts/release/central-portal.sh`、`kasane/handbook/cross/release-procedure.md`、`kasane/concepts/cross/architecture/release-workflow.md` | `../KsSettingsView` の cross/ADR-0031 と同じ契約に揃える (読むだけ)。照会の失敗を状態値 `UNRESOLVED` で返し、公開待ちだけ連続 2 回まで吸収して 3 回目で失敗、ほかの経路は今と同じく 1 回で失敗。到達しない空文字のアームは消す。ADR を新しく 1 本起こす | — |
| add-release-script-selftests-to-lint | S | `.github/workflows/ci.yml`、`.github/actionlint.yaml` (新規)、`kasane/handbook/cross/verification-ci.md` | actionlint を lint job に足す (版と SHA-256 を固定、失敗は shellcheck の warning 以上)。cross/ADR-0029 の一部改訂は、オーナーが認めた決定として cross/ADR-0031 (proposed) に起票済みで、任せない判断に当てない。蒸留で 0031 を accepted にし、0029 の `amended-by` と index も書く。項目 3 (tag 照合のスクリプト化) は理由を exploration.md に書いて取り下げる | — |
| fix-layout-contract-gaps | S | `kasane/concepts/core/api/layout-semantics.md`・`registration-show-semantics.md`、`kasane/concepts/{ios,android,maui}/api/layout-surface.md`、両 OS の `DialogAttributeSupplyTests` | 文書を今の実装に合わせて確定し、本体は変えない。比率の +Infinity は未指定、初回レイアウトパス完了までの書き換えは採用される、UIKit・Android View・MAUI は factory が返した中身の View への添付だけを読む、と書く。Compose の二重宣言は未規定のまま 1 か所での宣言を案内する。比率の +Infinity のテストを両 OS に 1 件ずつ足す。`maui/api/layout-surface.md` の `OverlayColor` の null の記述の食い違いも直す | — |
| map-multi-display-scenario-ids | S | `kasane/concepts/core/api/multi-display-semantics.md` | `PB-MD-01`〜`03` を「ID / 操作 / 観察結果」の 3 行の表にし、まとめ書きの括弧を外す。テストは変えない。この文書の修正を変更として行う (知識の整理として保留にしない) | — |
| align-android-content-insets-meaning | S | `kasane/concepts/android/api/layout-surface.md`、必要なら core・kmp のレイアウトの記述、`android/ksdialogs/src/androidTest/` | 動きは変えず、Android では器の位置によらずウィンドウ全体のシステムバーの insets が届くことと、iOS との違い・使い分けを書く。届く値を固定するテストを 1〜2 本足す。iOS に揃える実装はしない | — |
| strip-adr-ids-from-ios-public-docs | S | `ios/Sources/KsDialogs/`、`android/ksdialogs-core/`・`android/ksdialogs/`、`kmp/ksdialogs-kmp/src/`、`maui/KsDialogs.Maui/`、`maui/android/native/`・`maui/macios/native/` | 範囲を 4 形態 (MAUI の橋渡しと KMP 委譲用の Interop クラスを含む) に広げる。公開メンバーの doc コメントから ADR ID を消し、残す価値のある根拠は `//` の実装側コメントへ移す。internal / private の doc とコメント以外のコードは変えない。**ほかの 9 項目がすべて `完了` か `保留` になってから着手する** | — |

### 閉じる起票 (事前点検の後、統合ブランチの上でメインが行う)
| change-id | 理由 |
|---|---|
| maui-android-a11y-crash-min-version | KsDialogs では起きない。MAUI 10.0.20 は問題の `AccessibilityNodeInfoCompat.set_Checked(bool)` を呼ばず、`Xamarin.AndroidX.Core` の解決結果も 1.16.0.3 で、条件の 1.17 以降に当たらない |
| harden-docs-refresh-targets-read | 誤ったパスを渡しても今も失敗で止まり、ガードを足して変わるのはエラーの文面だけ。実害だった偽陽性は対策済み (2026-12-19 オーナー確認) |

change のディレクトリを `trash` で削除し、理由を本文に書いた 1 コミットにする。

## 完了条件
| # | 条件 | 確かめ方 |
|---|---|---|
| 1 | 対象の各項目の状態表の行が `完了` か `保留` | `autopilot-state.md` |
| 2 | 統合確認のビルドとテストが統合ブランチの先頭で通り、所要時間の上限に収まる | 下の「検証手段と端末」の統合確認のコマンド |
| 3 | API 29 の instrumented テストが統合ブランチの先頭で通る | `cd android && ANDROID_SERIAL=<API 29 のエミュレータ> ./gradlew connectedDebugAndroidTest` の failures が 0 で、件数が 0 でない |

## 判断の優先順
1. この委任状に書いた方針と、exploration.md の決定事項のうち「自律決定」の印の無いもの
2. accepted の ADR・handbook の規約・concepts の記述
4. 元に戻しやすく、触るファイルが少ない案
5. 1〜4 で案が並んだら ksn-advise の助言を材料に決める

方針:
- 公開 API の形と挙動は、上の表に書いたもの以外は変えない
- テストの結果は実行件数まで確かめ、件数を change の `evidence/` に残す (`kasane/handbook/cross/test-execution.md`)
- 診断・エラー文は英語で書く (`kasane/handbook/cross/diagnostic-message-language.md`)
- 文書とコメントは、日本のエンジニアが普段使う技術用語で書く

## 任せない判断
- ゴール / 非ゴール・前提の変更
- 取り消せない操作 (データの削除・本番環境への適用・外部への公開や送信・課金)
- 秘密情報 (認証情報・鍵・トークン) の作成と入力
- 公開 API・データ形式の破壊的変更
- accepted の ADR の改訂 (supersede・amends)。例外は、オーナーが認めた cross/ADR-0031 による cross/ADR-0029 の一部改訂だけ
- 関連リポジトリ (`relations` の相手) への書き込み
- 1 変更に収まらない・進行中のロードマップのゴールと重なる (ロードマップの議論が要る)
- 正解を結果を見ながら決める調整型 (ksn-live の領分)

## 自動承認
蒸留での ADR の accepted 化と、UI の最終承認 (自動照合) の記録を、ksn-autopilot の担当が行うことを許可する。権限の判定に拒否されたものは承認待ちとして残し、報告の後にオーナーが承認する。

## 検証手段と端末
| 用途 | 端末の種類 | 台数 | 使う項目 |
|---|---|---|---|
| iOS のテスト | iOS Simulator (iPhone 17・iOS 27)。レーンごとに 1 台と統合確認用に 1 台 | 3 | iOS を触る項目・統合確認 |
| Android の instrumented テスト | Android エミュレータ (API 36)。レーンごとに 1 台と統合確認用に 3 台 | 5 | Android を触る項目・統合確認 |
| 旧経路の実測と instrumented テスト | Android エミュレータ (API 29) | 1 | android-dialog-window-ime-api29・完了条件 3 |
どれも KsDialogs 専用に作ったものを使う。実機と、ほかのプロジェクトの Simulator・エミュレータは使わない。
統合確認: ビルド `cd kmp && ./gradlew compileCommonMainKotlinMetadata compileIosMainKotlinMetadata` / テスト 下の表 / 所要時間の上限: 10 分 (2026-12-19 の実測は 4 分 42 秒。コードが変わった後の再ビルドに約 1 分半を見込み、その 1.5 倍)

| ルート | コマンド |
|---|---|
| lint | `python3 scripts/<名前>.py` を local-path-lint・identity-lint・comment-policy-lint・doc-structure-lint・scenario-id-coverage・ci-skip-lint・readme-example-lint・install-example-lint の 8 本 |
| ios/ | `cd ios && xcodebuild test -scheme KsDialogs -destination 'platform=iOS Simulator,id=<統合確認用>' -collect-test-diagnostics never` |
| android/ | `cd android && ./gradlew test --rerun-tasks` |
| android/ (instrumented) | `cd android && ./gradlew :ksdialogs-core:assembleDebugAndroidTest :ksdialogs:assembleDebugAndroidTest` で作った 2 つの APK を統合確認用の 3 台に入れ、`adb -s <端末> shell am instrument -w -e numShards 3 -e shardIndex <0〜2> <APK の runner>` で分けて全件流す。6 回の実行がすべて `OK` で、件数の合計が開始時の 435 件以上 |
| kmp/ | `cd kmp && ./gradlew allTests --rerun-tasks` |
| maui/ | `cd maui && dotnet test` |
| maui/android/native/ | `cd maui/android/native && ./gradlew :ksdialogs-maui-bridge:test --rerun-tasks` |
| maui/macios/native/ | `cd maui/macios/native && xcodebuild test -project KsDialogsMauiBridge.xcodeproj -scheme KsDialogsMauiBridge -destination 'platform=iOS Simulator,id=<統合確認用>' -collect-test-diagnostics never` |

`android/` を巻き込む Gradle のビルドは同時に走らせず、iOS 系・lint・instrumented テストの実行はそれと並行に流す。instrumented テストを `connectedDebugAndroidTest` で 1 台に流すと約 14 分かかり、その大半が表示の待ち時間のため 3 台に分ける。`dotnet test` は `maui/macios/native/` のテストが終わってから始める (同じプロジェクトをビルドするため)。
worktree の準備: メインのチェックアウトの `android/local.properties`・`kmp/local.properties`・`maui/android/native/local.properties` を、新しい worktree の同じ位置へコピーする

## 予算
- ksn-conductor の起動回数の上限 (1 回の実行あたり): 30 (項目の担当・蒸留担当・再起動を含む)
- 並列数: 2
- 止める条件: 既定の 2 項目 (同じ担当の停止報告が同じ論点で 2 回続いたらその項目を保留 / 統合確認で同じテストが 2 回続けて落ちたら全体を止める) のみ

## 禁止事項
- `skills/` と `README.md`・`README_ja.md` を変更しない (docs-refresh の担当)
- `kasane/config.yaml` の `lint.ci-skip.allow` に項目を足さない (オーナーだけが足す)
- 起点の `develop` と `main` へのマージ・push、タグの作成、リリースの起動、GitHub Actions の手動の起動をしない
- ほかのリポジトリ (KsSettingsView・KsApp・KsAppKMP・Remorica など) に書き込まない (読むのは可)
- 実機と、ほかのプロジェクトの端末・プロセスに触らない

## 保留の判断
| 日付 | 項目 | 保留になった点 | オーナーの判断 |
|---|---|---|---|
| 2026-12-19 | android-dialog-window-ime-api29 | API 29 で `SOFT_INPUT_ADJUST_RESIZE` にすると、通常の入力欄 (View の `EditText`・MAUI の `Entry`) がキーボードに隠れる | 案 A で直す。`softInputMode` は変えず (API 29 の今の動き `adjust=pan` のまま)、API 24〜29 のときだけ、キーボードで見えている範囲が変わったら器が insets を中身に配り直す。入力欄が隠れるときに OS がウィンドウごとずらす今の動きは残す。API 30 以上は変えない。公開 API の形は変えない。androidx の insets を通さずに OS の `WindowInsets` を直接読む中身に届かないことと、API 24〜28 を確かめていないことは受け入れ、文書に書く。「対象」の表の前倒しの判断のうち `SOFT_INPUT_ADJUST_RESIZE` にする・置き場の計算からキーボード分を除く・pan が無くなることを受け入れる、の 3 点は取り消す。判定は「中身に ime の高さが届く」「キーボードを出した後の器と入力欄の位置が、直す前と変わらない」の数値で行う |
