# レビュー結果: fix-layout-contract-gaps (001 回目)

**日付**: 2026-12-19
**判定**: APPROVED

## サマリー

決定事項の 6 項目 (非有限値の適用順・採用時点の書き方・読まれる添付の場所・Compose の二重宣言の案内・両 OS のテスト・MAUI の `OverlayColor` の null) は、すべて文書とテストに入っている。足された記述を実装と 1 文ずつ突き合わせ、事実の誤りは見つからなかった。本体のコードに変更は無い。Critical / Major は無し。Minor 1 件と Suggestion 3 件は、どれも蒸留の前か蒸留のときに文言を足せば済む。

## 照合した規約

- handbook: `cross/comment-policy.md` (always)、`cross/test-execution.md` (テストの実行と結果の報告)
- concepts の決まり: `kasane/concepts/rules.md` (契約と公開面の振り分け)、ksn-core の `concepts.md`・`doc-structure.md`
- 決定: core/ADR-0014・core/ADR-0015・cross/ADR-0014
- lessons: `kasane/lessons/code-review.md` の L-001・L-002

ロードしたスキル: 追加なし (config の code-review は空)
相手の拠り所: 節なし

## 確認した観点

### 文書と実装の突き合わせ

| 書かれた挙動 | 確かめた実装 | 結果 |
|---|---|---|
| 非有限の判定を個別規則より先に当てる。比率の +Infinity は未指定、非有限の余白の辺は 0 | `ios/Sources/KsDialogs/Layout/DialogLayout.swift:49-76`、`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayout.kt:55-79`。MAUI は値を丸めずに渡す (`maui/KsDialogs.Maui/Platforms/iOS/PlatformDialogContent.cs:60-70`) | 一致 |
| show の後でも、初回レイアウトパス完了までの書き換えは採用され、その後は無視される | iOS `DialogContainerViewController.swift` の `settleLayoutSnapshot`、Android `DialogLayoutHost.kt` の `snapshotSettlingObserver`、MAUI `DialogAttributeSnapshotRelay.cs` (両 OS とも画面に載った後のパスの完了で固定) | 一致 |
| 中身が見え始めるのは固定より後 | iOS は `viewDidLoad` で透明にし、固定後の `beginPresentation` で戻す。Android は `concealContent` で透明にし、固定後の `runPresentationPhase` で戻す | 一致 |
| UIKit・Android View・MAUI は factory が返した View 自身の添付だけを読む。演出の添付も同じ | `DialogLayout.swift:41-46`、`DialogLayoutSnapshot.kt:41-48`、`DialogGateway.cs:117-120`。演出は両 Native の `settleSnapshot` へ同じ View の値を渡す。Toast・Loading の器も同じ View から読む | 一致 |
| SwiftUI は入れ子の外側が勝つ | `DialogAttributeAttachment.swift` の `transformPreference`。テスト「同一属性の重畳は外側の添付が勝つ」が固定している | 一致 |
| Compose は初回の組み立てで実行された宣言を読み、二重宣言の勝敗は規定しない | `KsDialogAttributes.kt` の `SideEffect` と `DialogAttributeCollector.kt`。引数ごとに別の場所で宣言しても互いを消さないので、「同じ引数」に限った書き方も正しい | 一致 |
| MAUI の `OverlayColor` は未添付なら既定値、`null` の添付は透明 | `DialogAttachedProperties.cs:58-62`・`:163-164`、`DialogOptions.cs:55` | 一致 |

### そのほか

- 仕様充足: 決定事項の 6 項目がそろっている。`log.md` と `timestamp` は触っておらず、申し送りどおり蒸留に残っている。スコープ外の変更は無い
- core の識別子: core の 2 文書に足された文に、platform 固有の識別子のバッククォートは無い (cross/ADR-0014 に適合)
- 変更範囲の外との整合: transition-semantics の採用時点の記述、iOS の dialog-surface の「外側が勝つ」、KMP の dialog-surface と食い違いは無い。残った食い違いは下の指摘に書いた
- テスト: 足した 2 件は既存の同じ対象のクラスにあり、期待値は規則から導ける。+Infinity を 1 に丸める実装なら (0, 0, 400, 800) になるので、適用順の違いで結果が分かれる。Android の JVM テスト `DialogAttributeDefaultsTests` が幅の +Infinity を既に確かめているが、両 OS に 1 件ずつ足すことは委任状と決定事項で合意済みなので、重なりとしては指摘しない
- 実行の記録 (L-002): evidence は ios と android (instrumented) の件数を持ち、流していない 5 ルートを理由と受け持ち (統合確認・完了条件 3) つきで挙げている
- 手元での実行: iOS の `DialogAttributeSupplyTests` と `DialogSwiftUIAttributeDslTests` は 15 件成功。Android の `DialogAttributeSupplyTests` (instrumented) は 9 件成功、`DialogAttributeDefaultsTests` (JVM) もビルドとテストが成功。全件は流し直していない
- lint: `scripts/` の 8 本を実行し、違反なし

## 指摘事項

### [🟡 Minor] 「書き換えた添付は採用される」が、show 引数で置き場所を渡した場合を含んで読める

**該当箇所**: `kasane/concepts/core/api/layout-semantics.md:98`、同 `:269`
**問題点**: 変更前の「採用され得る」を「採用される」と言い切りに変えたため、条件が落ちた。show 引数で置き場所を渡した場合、添付の置き場所はいつ書き換えても使われない (`DialogLayout.swift:44`、`DialogLayoutSnapshot.kt:45`、`DialogGateway.cs:119`)。とくに 269 行目は「添付と show 引数のどちらを採るかは…値で決まり (…書き換えた添付は採用される)」と並ぶので、後から書き換えた添付が show 引数に勝つとも読める。直前の節に優先順位があるので実害は小さいが、この change は読みの割れを無くすためのものなので直す価値がある。
**推奨修正**: 98 行目に「優先順位は変わらず、show 引数で置き場所を渡していれば添付の置き場所は使われない」を足す。269 行目の括弧は「添付は、show を呼んでからこの時点までに書き換えた値も対象になる」のように、優先順位と切り離して書く。

### [🔵 Suggestion] SwiftUI で、入れ子でない場所 (並んだ View) に同じ属性を付けた場合が書かれていない

**該当箇所**: `kasane/concepts/core/api/layout-semantics.md:90`
**問題点**: 列の見出しは「同じ属性を複数の場所に付けたとき」だが、SwiftUI の行が答えているのは入れ子の場合だけである。Compose の行は「規定していない」と明記しているので、SwiftUI の並んだ View だけが未規定とも書かれずに残る。実装は後から合流した値を採る (`ios/Sources/KsDialogs/SwiftUI/DialogAttributeAttachment.swift` の `reduce`) が、テストでは固定していない。
**推奨修正**: 「並んだ View に付けた場合は規定していない」と一言足す。Compose と同じく、合流の順序を約束しない扱いになる。

### [🔵 Suggestion] Compose の二重宣言の案内が、`transition` と Android のほかの公開面に届いていない

**該当箇所**: `kasane/concepts/android/api/layout-surface.md:85`、`kasane/concepts/android/api/dialog-surface.md:75`、`kasane/concepts/android/api/transition-surface.md:70`
**問題点**: 案内は「同じ引数 (`options` / `placement`)」に限って書かれ、同じ宣言が受け取る `transition` に触れていない。実装では 3 引数とも同じ扱いである (`DialogAttributeCollector.kt` の `supply`)。3 引数をまとめて説明する dialog-surface と、演出を説明する transition-surface には案内が無い。core の registration-show-semantics は「同じ属性」と書いていて演出も含むので、契約の誤りではない。
**推奨修正**: layout-surface に「`transition` も同じ」と足す。ほかの 2 文書は決定事項の対象外なので、蒸留のときに 1 文ずつ足すかを決める。

### [🔵 Suggestion] (変更前からの食い違い) Loading と Toast の用語表が、ViewModel にも添付できると書いている

**該当箇所**: `kasane/concepts/core/api/loading-semantics.md:21`、`kasane/concepts/core/api/toast-semantics.md:22`
**問題点**: どちらも「添付」を「コンテンツ定義 (View / ViewModel) に属性オブジェクトを付けて…」と説明している。layout-semantics の「ViewModel には属性を一切持たせない」と、今回足した「factory が返した View 自身に付けたものだけ」に合わない。実装も ViewModel からは読まない。
**推奨修正**: この change の範囲の外なので、ここでの修正は求めない。蒸留か ksn-drift で「(View)」に直す。

## アクションプラン

1. Minor の文言 (layout-semantics の 2 か所) を直す。文書だけの修正なので、蒸留のときにまとめてもよい
2. Suggestion の 1 件目と、2 件目のうち layout-surface の分を、同じときに足すかを決める
3. Suggestion の 2 件目の残りと 3 件目を、蒸留か ksn-drift に申し送る
4. 蒸留への申し送り: layout-semantics の散文は 15551 字で、構造 lint が分割の検討を促している。cross/ADR-0014 の関連欄は、この change の蒸留後に分割を検討すると書いている
