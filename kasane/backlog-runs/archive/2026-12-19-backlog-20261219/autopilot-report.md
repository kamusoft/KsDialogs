# 自律実行の報告: backlog-20261219 (2026-12-19)

起点: `develop` の `6d66949` / 統合ブランチ: `autopilot/backlog-20261219` / 止めた理由: 対象の全項目が完了
項目: 完了 10 / 保留 0 / ksn-conductor の起動 21 回 / 予算の上限 30 回
閉じた起票: 2 件 (`maui-android-a11y-crash-min-version`・`harden-docs-refresh-targets-read`。理由は `e89b454` の本文)

`android-dialog-window-ime-api29` は一度保留にし、実行の途中でオーナーが直し方 (案 A) を選んだので、同じ実行の中で再開して完了した。

## 完了条件
| # | 条件 | 判定 | 根拠 |
|---|---|---|---|
| 1 | 対象の各項目が `完了` か `保留` | 満たす | `autopilot-state.md` の 10 行がすべて `完了` |
| 2 | 統合確認が統合ブランチの先頭で通り、10 分に収まる | 満たす | `59a4682` で 504 秒、失敗 0 (lint 8 本、iOS 426・Android 109・instrumented 447・KMP 169・MAUI 206・橋渡し 17 + 41 件)。この後のコミットはこの報告書と自律判断ログだけ |
| 3 | API 29 の instrumented テストが統合ブランチの先頭で通る | 満たす | `connectedDebugAndroidTest` で 447 件、失敗 0、スキップ 14 (どれも前からある、API 30・31・35 以上が条件のテスト)。流したコミットは `d77fe7f` で、その後の変更は `kasane/` だけ |

## 項目ごとの結果
| 項目 (change-id) | 級 | 結果 | 原因と直し方 | レビュー / verify | マージの SHA |
|---|---|---|---|---|---|
| android-dialog-window-ime-api29 | M | 完了 | Android 10 以下では、キーボードが出ても OS が insets を配り直さず、ダイアログの中身が読むキーボードの高さが 0 のままだった。見えている範囲が変わったら Dialog の器が配り直すようにし、高さが届くようにした | review-004 APPROVED / verify-001 VALID / 相方のレビュー 4 回 | `0ee95ab` |
| tidy-ios-presentation-internals | S | 完了 | 提示前に閉じられたときの撤去の判定が 2 か所にあったのを 1 か所にまとめ、器が先に解放されても結果が届くことをテストで固定した | review-001 APPROVED / 対象外 | `8a283e8` |
| add-ios-layout-case-approved-diff | S | 完了 | iOS のレイアウトのテストが、共通ケース表の `approvedDiff` (承認済みの OS 差) を読み飛ばしていた。読むようにし、記録の欠けは両 OS で失敗させる | review-001 APPROVED / 対象外 | `8cb895d` |
| docs-refresh-scribe-unfilled-report | S | 完了 | docs-refresh に、サブエージェントが未記入で返した箇所を受け取る手順が無かった。報告・1 回の再委譲・確認・完了サマリの一覧で拾うようにした | review-003 APPROVED / 対象外 | `af6edc8` |
| fix-wait-published-unreachable-arm | S | 完了 | Maven Central の公開待ちが、照会の 1 回の失敗でリリースを失敗させていた。公開待ちだけ連続 2 回まで吸収し、3 回目で失敗する | review-002 APPROVED / 対象外 | `9f97e18` |
| add-release-script-selftests-to-lint | S | 完了 | `release.yml` の書き間違いが本番のリリースまで見つからなかった。lint job に全 workflow の構文検査 (actionlint) を足した | review-002 APPROVED / 対象外 | `1810f6f` |
| fix-layout-contract-gaps | S | 完了 | レイアウトの契約のあいまいな 3 か所を今の動きに合わせて文書で確定し、比率の無限大が未指定になることを両 OS のテストで固定した | review-002 APPROVED / 対象外 | `a0acf04` |
| map-multi-display-scenario-ids | S | 完了 | 重ね出しの契約で、2 つのケースに 3 つの Scenario ID がまとめて書かれていた。ID ごとの対応表にした | review-001 APPROVED / 対象外 | `5b9378f` |
| align-android-content-insets-meaning | S | 完了 | Android の中身に届くシステムバーの幅の意味が iOS と違うことが、どこにも書かれていなかった。違いと使い分けを書き、届く値をテストで固定した | review-002 APPROVED / 対象外 | `c9ce0b1` |
| strip-adr-ids-from-ios-public-docs | S | 完了 | 利用者から見える doc コメントに ADR ID が残っていた。4 形態の 233 宣言・278 行から消した | review-002 APPROVED / 対象外 | `4aa6cbb` |

## 所要時間と見張り
| 項目 | 所要 | 最長のワーカー | 見張りの知らせ | 何があったか |
|---|---|---|---|---|
| android-dialog-window-ime-api29 | 93 分 (保留まで 10 分 + 再開後 83 分) | 独立レビューと verify 3 分 | なし | — |
| ほかの 9 項目 | それぞれ 2〜24 分 (`add-release-script-selftests-to-lint` は記録なし) | 独立レビュー 5 分 | なし | — |

見張りが効いていなかった区間: なし。ただし配布版の `watch.py` は事前点検で異常終了したので、直した写しを使った (下の「Kasane の配布元」)

端末とビルドのプロセス: 実行の途中まで、エミュレータ 6 台・Simulator 3 台・Gradle / Kotlin のデーモン 3 つを起動したままにして、マシンを重くした。オーナーの指摘を受けて、使う間だけ起動する形に変え、統合確認のエミュレータも 3 台から 2 台に減らした。委任状の「3 台に分けて全件」とは分け方が違うが、件数は同じ

## オーナーに判断してほしいこと
承認待ちと保留は無い。

## 確かめてほしい自動の決定 (覆すコストの高い順)
| 決定 | 項目 | 根拠 | 覆すコスト | 記録 |
|---|---|---|---|---|
| Android 10 以下のキーボードの直し方を android/ADR-0002 にして accepted にした (直し方はオーナーが選んだ。ADR の文面は未確認) | android-dialog-window-ime-api29 | 委任状の「保留の判断」 | 中 | `kasane/decisions/android/0002-redeliver-insets-for-keyboard-height.md` |

覆すコストが低いものはほかに 33 件 (`autopilot-log.md` の `[決定]` の行)

- 自動承認した ADR (どれも本文の最後に「オーナー未確認」と書いてある):
  - cross/ADR-0031: lint job に actionlint を足し、13 検査にする (cross/ADR-0029 の一部改訂。改訂の方向はオーナー承認済み)
  - cross/ADR-0032: リリースの照会の失敗を状態値 `UNRESOLVED` で返し、公開待ちだけが連続 2 回まで吸収する
  - android/ADR-0002: 上の表のとおり
- 自動照合した画面: なし
- core の契約の文の変更: `layout-semantics.md` の「キーボードが出てもダイアログは動かない」を、「ライブラリは動かさないが、Android では OS の動きで位置が変わることがある」に直した

## 確かめていないこと
- CI のランナーの shellcheck 0.9.0 での actionlint の結果 (手元は 0.11.0 で 0 件)。`develop` への最初の push で、lint job の「Workflow lint (actionlint)」を見る
- キーボードの高さの修正: API 24〜28・実機・Gboard 以外のキーボード・分割画面・表示中にキーボードの高さだけが変わる場合
- docs-refresh の新しい手順を実際に通すこと

## 次にやること
- 統合ブランチをレビューし、`develop` へマージする (`develop` は開始時から動いておらず、衝突は無い)
- `skills/` への反映: concepts の Android・core・iOS・KMP・MAUI のレイアウトの文書が変わったので、docs-refresh を依頼する (この実行では禁止事項のため触っていない)
- 担当が見つけた問題 (起票していない。起票するなら ksn-explore の簡易起票で):
  - Android 10 以下で、`ScrollView` などを含む中身だと、可視領域を基準にしたダイアログがキーボードの分だけ上へ動く (API 29 の実測で上端 703 → 361 px)。「キーボードで動かさない」という契約に反する。前からの動きで、API 36 では起きない
  - Android 10 以下で、提示先がシステムバーを隠していると、既定の中央のダイアログが約 24 px 上にずれる (API 29 の実測)
  - `layout-semantics.md` の用語表は、内容サイズを「以後の内容変化には追随しない」とするが、iOS の文書と Android のコードは追従する。どちらに揃えるかは契約の判断
- 文書の分割の提案: `layout-semantics.md` の散文が 16,599 字で、目安の 10,000 字を超えている。「属性の渡し方」と「サイズと位置の決まり方」に分ける案 (ksn-concept)
- 昇格待ちの教訓: なし (新しく 4 件を inbox に入れた)
- 関連リポジトリへの起票の候補 (どれも書き込んでいない):
  - KsSettingsView: `scripts/release/central-portal.sh` は、吸収して成功した実行にも `::error::` の注釈を残す / actionlint の検査が無い / docs-refresh の同じ空白は、既に対の起票がある
  - Remorica: Android 10 でキーボードの高さを見込みで決めている手当ては、この修正の入った版に上げれば外せる見込み (起票元の `learning-range-number-input-android`。Remorica では確かめていない)
- Kasane の配布元への修正の候補:
  - `watch.py`: 親セッションに溜まっていた古い通知が担当の記録の先頭に載ると、起動の時刻を取り違えて `KSN_WATCH 異常` で終わる。最初の依頼より前の attachment を起動の時刻にしなければ直る
  - `comment-policy-lint.py --advisory`: internal の型の中のメンバーも数え、C# の interface のメンバーは数えない。`strip-adr-ids-from-ios-public-docs` の `evidence/public-doc-adr-scan.py` が判定の参考になる
- instrumented テストの流し方 (`kasane/handbook/cross/test-execution.md` への反映の提案): 1 台で約 14 分かかる全件が、2 台に分けて約 8 分になった。GPU がほかのプロセスで埋まっているときは、エミュレータの描画を CPU (`-gpu swiftshader_indirect`) にすると遅くならない
- 今回の対象にしなかった起票 3 件: `fix-android-container-legacy-light-flag-mismatch` (推奨の直し方が KsApp 側の修正)・`add-viewmodel-less-dialog-show` (公開 API を足す L 級)・`add-core-house-terms-glossary` (上限の外)
- 項目を個別に取り消すなら、統合ブランチで実装のマージ (`git revert -m 1 <マージの SHA>`) と、その項目の蒸留コミット (本文に `蒸留報告: <change-id>` を含むもの) の両方を revert する
- 片付け: `develop` へマージしたあと、ksn-autopilot に「起票消化の記録をアーカイブして」と依頼する
