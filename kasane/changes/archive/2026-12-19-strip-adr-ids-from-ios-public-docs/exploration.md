# Exploration: strip-adr-ids-from-ios-public-docs

## 課題 / 動機

`kasane/handbook/cross/comment-policy.md`「公開 doc コメント」は、利用者から見える公開メンバーの doc コメントに ADR ID を含む内部用語を使わないと定めているが、`ios/Sources/KsDialogs/` の公開 doc コメントに ADR ID (`kmp/ADR-0004`・`core/ADR-0012` など) が残っている。

発見の文脈: ksn-autopilot のロードマップ ios-safe-area-and-kmp-int-result の phase-2 (change guard-kmp-swift-int-result-type) の実装で、`ios/Sources/KsDialogs/Kmp/KsDialogsKmp.swift` を触ったワーカーが `comment-policy-lint.py --advisory` の要確認 8 件 (どれも今回足した行ではない) を報告した。`///` の行に ADR ID を含むファイルは `ios/Sources/KsDialogs/` 配下に 80 前後ある (2026-10-20、`grep -rlE '/// .*ADR-[0-9]{4}' ios/Sources`)。ただし internal / private の宣言の doc コメントは規約の対象外なので、公開メンバーに当たるものはこれより少ない。

調査 (ksn-autopilot 2026-12-19、起点 73a1cb48):

- 公開メンバーの doc コメントに ADR ID が残っているのは 4 形態すべてで、合計 233 宣言 / 278 行。内訳は iOS 77 宣言 / 87 行、Android core 39 / 45、Android Compose 9 / 14、KMP 24 / 30、MAUI 61 / 75、MAUI の橋渡し Android 12 / 14・iOS 11 / 13。宣言の修飾子と、それを囲む型の可視性の両方を見て数えた。数え方は `evidence/scan-result.md`
- ほとんどは文末の `(core/ADR-0015)` のような括弧で、文の意味に関わらない。文に組み込まれているのは 5 か所 (`ios/Sources/KsDialogs/Presentation/KsToast.swift:34`、`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/KsToast.kt:45`、`kmp/ksdialogs-kmp/src/commonMain/kotlin/jp/kamusoft/ksdialogs/kmp/KsToast.kt:49`、`maui/KsDialogs.Maui/Hosting/KsDialogsServiceCollectionExtensions.cs:95`・`:133`) と、括弧の中の説明に付いた 1 か所 (`maui/KsDialogs.Maui/Contract/LoadingProgressReceiver.cs:10`)
- `scripts/comment-policy-lint.py --advisory` は internal の型の中のメンバーも数え、C# の interface のメンバーは数えないので、件数の判定には使えない

## 検討した選択肢 (却下案と理由を含む)

- 採らなかった案: 消した ADR ID をすべて `//` の実装側コメントへ移す。doc の文そのものに契約と理由が残っていて、移すと同じ内容の説明が二重になる
- 採らなかった案: internal / private の doc コメントからも消す。規約は ADR ID を許しており、委任状でも範囲の外

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 1・「対象」の表の前倒しの判断): 4 形態 (MAUI の橋渡しと KMP 委譲用の Interop クラスを含む) の公開メンバーの doc コメントから ADR ID を消す。internal / private の doc コメントと、コメント以外のコードは変えない。`@KsDialogsInternalApi` の付いた Kotlin の public も対象に含める
- 自律決定 (ksn-autopilot、根拠: 1・「対象」の表の前倒しの判断): 根拠の `//` への移し替えは行わない (0 件)。消した参照はどれも、契約か理由が doc の文に残っているか、実装側のコメントに同じ ADR の参照があり、`//` を足さないとコードを変える人が気づけない理由が無かった
- 自律決定 (ksn-autopilot、根拠: 2・`kasane/handbook/cross/comment-policy.md`「公開メンバーの doc コメント」): `maui/KsDialogs.Maui/Contract/DialogOptions.cs:17` の「そのため公開型として扱う (供給経路のない公開型ではない)」は、ADR ID と同じ行にあった開発側の設計の理由なので一緒に消す。公開プロパティ `IKsLoading.Options` の型なので、internal に変えるとコンパイルが通らず、`//` に残す必要は無い

## ADR 候補 (作成済み: なし / 未起票: なし)

## 未決の論点

- なし

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: S (確定。変わるのは doc コメントの文だけで、挙動・公開 API の形・見た目のどれも変わらない。ファイル数は多いが判断の要る箇所は少ない)
