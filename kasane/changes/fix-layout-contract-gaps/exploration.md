# Exploration: fix-layout-contract-gaps

## 課題 / 動機

ダイアログの大きさと置き場所を決める core 契約 (`kasane/concepts/core/api/layout-semantics.md`) に、**未規定または記述同士が整合しない箇所が 3 件**ある。いずれも baseline (split-concepts-platform-surface 着手時点) から存在し、同 change の core 書き直し (識別子を platform 側へ移す作業) の中で見つかったもの。契約の穴なので 4 形態 (iOS Native / Android Native / MAUI / KMP) の実装すべてに効く。同 change では「契約の穴は直さない (deviation に記録して蒸留送り)」の裁定で触っていない。

発見の文脈: split-concepts-platform-surface の tasks 2.4 (layout の core 書き直し) と docs-refresh による Skill 再生成 (KMP Skill が SwiftUI 以外の添付競合規則を書けなかった)。

1. **非有限値の一般規則と表の個別規則が ±Infinity で衝突し、適用順が未定** — 一般規則 (`:60` 付近) は「NaN / ±Infinity はその値の既定値として扱う」。表の個別規則は「比率は 0 以下なら未指定、1 超は 1 に丸める」「負の Margin 辺は 0」。+Infinity の比率は一般規則なら既定値・個別規則なら 1 に丸め、-Infinity の Margin 辺は「既定の 24」か「下限の 0」かで結果が割れる。文書は「個別規則は一般規則に加わる具体化」と書くが、どちらを先に適用するかが無い
2. **「いつの値が使われるか」の 3 文が整合しない** (`:81`〜`:86`、`:203`) — 「初回レイアウトパス完了時点の値で決まる」「show を呼んだあとでも、この時点までに書き換えた値は採用され得る」「表示されたときには実効値は確定している」の 3 文があり、show 後・初回レイアウトパス前に添付を書き換えた場合の効果が確定しない (採用される、とも、表示時点で確定済み、とも読める)
3. **中身の View 階層の複数箇所に添付が競合したときの勝敗が SwiftUI 以外で未規定** — SwiftUI は「外側 (親側) が勝つ」と規定済み (`ios/api/layout-surface.md`)。UIKit / Android View / Compose (`KsDialogAttributes`) / MAUI の添付プロパティでは、階層の複数ノードに添付したときどれが読まれるかが書かれていない

調査 (ksn-autopilot 2026-12-19、起点 f8c7e48):

- 1: 両 Native とも非有限の判定を先に当てていて、比率の +Infinity は未指定になる (`ios/Sources/KsDialogs/Layout/DialogLayout.swift:50`、`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayout.kt:53`)。MAUI は値を丸めずに Native へ渡し、KMP の共有コードは比率を運ばない。両 Native の公開面の doc コメントも「0 以下と非有限値はすべて未指定」と書いていて、食い違うのは concepts だけ。既存のテストで比率の +Infinity を確かめていたのは、Android の JVM テスト (`DialogAttributeDefaultsTests`) の幅だけで、iOS には無い (両 OS の `DialogAttributeSupplyTests` の無効値のテストは NaN)
- 2: 全形態で、初回レイアウトパス完了までの書き換えは採用され、その後は無視される。iOS はパスの後に添付を読み直し、変わっていれば組み直してから固定する (`ios/Sources/KsDialogs/Presentation/DialogContainerViewController.swift:271`)。Android は最初の描画の直前に同じことをする (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutHost.kt:92`)。MAUI は添付を読むたびに合成し直し、パスの完了で固定する (`maui/KsDialogs.Maui/Internals/DialogGateway.cs:115-120`)。3 実装とも、前と後の両方を固定するテストがある。中身はどの OS でも固定の後に見え始める
- 3: UIKit・Android View・MAUI は、factory が返した中身の View 自身の添付だけを読み、階層を探さない (`DialogLayout.swift:41`、`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogLayoutSnapshot.kt:41`、`DialogGateway.cs:117`)。出入りの演出の添付も同じ View から読む。SwiftUI は外側が勝つ (規定済み・テストあり)。Compose は後から届いた値が残る作り (`android/ksdialogs/src/main/kotlin/jp/kamusoft/ksdialogs/compose/DialogAttributeCollector.kt:32`) だが、どの宣言が後に届くかは固定していない
- 追加: `kasane/concepts/maui/api/layout-surface.md` は `Dialog.OverlayColor` の null を、添付プロパティの表で「契約の既定値」、framework 固有の注意で「透明」と書いていて食い違う。コードは透明 (`maui/KsDialogs.Maui/Contract/DialogOptions.cs:55`)

## 検討した選択肢 (却下案と理由を含む)

- 1: 個別規則 (1 超は 1 に丸める) を先に当てて +Infinity を 1 にする案は採らない。両 Native の今の動きと、公開面の doc コメントを変えることになる
- 2: 「show を呼んだ後の書き換えは無視する」と読む案は採らない。core/ADR-0015 の採用時点 (初回レイアウトパス完了) と全形態のテストに反する
- 3: 従来 View 系と MAUI でも階層を探して外側か内側を勝たせる案、複数の添付を禁止してエラーにする案は採らない。どちらも本体の動きが変わる
- 3 (Compose): 今の「後から届いた値が残る」動きを契約にする案は採らない。組み立ての順序に左右される内部の作りを約束することになる
- 3 件を分ける案は採らない。どれも今の動きに合わせて文書を確定するだけで、1 変更に収まる

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 文書を今の実装に合わせて確定し、本体のコードは変えない。この項目は文書の修正そのものが変更の中身なので、concepts の編集を実装として行う (蒸留送りにしない)
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 1 は、非有限の判定を個別規則より先に当て、比率の +Infinity は未指定になると書く (`core/api/layout-semantics.md`)
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 2 は、show を呼んだ後でも初回レイアウトパス完了までの書き換えは採用される、と書く。「表示されたときには確定している」は「中身が見え始めたときには確定している」に改め、show を呼んだ時点の話と読めないようにする (`core/api/layout-semantics.md`)
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 3 は、UIKit・Android View・MAUI は factory が返した中身の View 自身への添付だけを読むと書く。Compose の二重宣言は未規定のまま、1 か所だけで宣言するよう案内する (`core/api/layout-semantics.md`・`core/api/registration-show-semantics.md` と、ios / android / maui の `api/layout-surface.md`)
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 比率の +Infinity が未指定になることを確かめるテストを、iOS と Android の `DialogAttributeSupplyTests` に 1 件ずつ足す
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): `maui/api/layout-surface.md` の `Dialog.OverlayColor` の null を「透明」にそろえる
- 蒸留時に反映: concepts — `log.md` への記録と、触った 5 文書の `timestamp` の扱い

## ADR 候補 (作成済み: なし / 未起票: なし)

なし。1 と 3 は今の動きを書き留めるだけの細則で、core/ADR-0014・core/ADR-0015 の範囲に収まり、覆すコストも低い。

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

なし

## 変更級の推奨: S

実装は全形態で一致していて、変えるのは concepts の 5 文書と、両 OS のテスト 1 件ずつだけ。公開 API も挙動も変えないため。独立レビューは行う。
