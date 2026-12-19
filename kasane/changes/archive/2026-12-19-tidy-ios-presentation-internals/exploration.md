# Exploration: tidy-ios-presentation-internals

## 課題 / 動機

iOS の器 (`ios/Sources/KsDialogs/Presentation/DialogContainerViewController.swift` とそのテスト) に、出入りの演出と撤去後配送の実装 (core/ADR-0017) を仕上げる過程で残った**契約には影響しない内部整理の候補**が 4 件ある。いずれもレビューで「今のサイクルで入れる必要はない」と判定されたもので、放置しても挙動は変わらないが、片方だけ直す保守ハザードや検出力の限界として認識しておくべきもの。

発見の文脈: add-presentation-behavior の実装レビュー (`kasane/changes/archive/2026-08-22-add-presentation-behavior/review-003.md` S-2 / `review-005.md` Suggestion / `second-opinion-code-004.md` Minor 2 件の降格) と `handoff-distill.md`。

1. **提示前の閉鎖を「演出なしで撤去」する機構が 2 本立て** — `beginLifecycle()` の `scheduleImmediateRemoval()` (入口判定) と、進行 Task 先頭のガード (`!Task.isCancelled && .attached && !isResultSettled`) が同じ契約セル (created / attached 行の報告列) を担っている。後者は前者を包含しており、`beginLifecycle()` の分岐を外して Task 先頭のガードへ一本化できる見込み。PB-TR-19 (factory 内即報告) の経路が変わるため iOS 全テストの再実行が要る
2. **覆いのフェードの開始が `async let` の子タスク依存** — `none` / 同期完了フックでは最初の描画フレームで覆いの開始が 1 ターン遅れ得る (alpha 0 → 約 4% で視覚的には判別不能)。構造的に揃えるなら `UIViewPropertyAnimator` を親 Task 内で同期開始して完了だけを待つ形
3. **「中身の表示と presentation フック開始の間に描画の機会がない」回帰テストが MainActor の FIFO 順に依存** — 5 連続実行で安定し、直前の `alpha == 0` 期待が前提を見張っているが、厳密には実行順の保証が無い。`CADisplayLink` 等で最初の描画フレームを観察する実描画テストへの置き換え候補 (現状は smoke test として保持)
4. **「撤去要求〜完了通知の窓で器が解放される」順序を直接固定するテストが未配置** — `deliveryOutlivesContainerRelease` が器を直接組み立てて同じ機構 (`DialogOutcomeDelivery` への引き継ぎ) を固定しているため任意。`DialogTestPresentationSurface` の要求/完了分離と弱参照観察を組み合わせれば書ける

調査 (ksn-autopilot 2026-12-19、起点 6eb90b5):

- 1: 重複は今も残っている。`beginLifecycle()` は確定済みなら `scheduleImmediateRemoval()` を呼び (`ios/Sources/KsDialogs/Presentation/DialogContainerViewController.swift:341-359`)、確定していなければ `beginPresentation()` の仕事の先頭のガードが同じ判定をする (同 `:377-383`)。どちらも `Task { @MainActor }` で 1 度譲ってから `finishRemoval()` を呼ぶ。`finishRemoval()` は `isRemovalRequested` で 1 回に絞られているので、ガードだけに寄せても撤去の時期と回数は変わらない
- 1 の差は、撤去の仕事が `lifecycleTask` に入ることだけ。`finishRemoval()` の中で自分自身を取り消すことになるが、仕事の先頭のガードから撤去する今の経路と同じで、その後に中断点は無い
- 2: 覆いのフェードは今も `async let` で始まる (`ios/Sources/KsDialogs/Presentation/DialogTransitionRunner.swift:94`)。覆いは alpha 0 から始まるので、開始が 1 ターン遅れても見た目では区別できない
- 3: `contentBecomesVisibleInTheSameTurnAsThePresentationHook` (`ios/Tests/KsDialogsTests/DialogTransitionTests.swift:86`) は今も MainActor の実行順に依存する
- 4: 撤去の完了通知の閉包は器を弱参照で捕まえている (`DialogContainerViewController.swift:441`)。強参照に変えると、完了通知が届かない提示面では器が解放されず `show` が返らなくなるが、これを検出するテストが無い。`deliveryOutlivesContainerRelease` (`DialogTransitionTests.swift:554`) が落とすのは撤去を要求する前の器で、この閉包を通らない
- 4 の組み立て方: 器の View を window に重ねるだけなら (`DialogLayoutMeasurement.attach`)、window は器を保持しない。View を window に残したまま器を手放せば `viewDidDisappear` も呼ばれない

## 検討した選択肢 (却下案と理由を含む)

- 1 の残し方: `beginLifecycle()` の判定を残して仕事の先頭のガードを消す案は採らない。仕事が動き出すまでの間に届いた確定を拾えなくなる (「提示が動き出す前の…」のテスト 2 本と「観察が付かないまま確定した場合も…」が固定している動き)
- 4 の組み立て方: 器を `window.rootViewController` に載せる案は採らない。window が器を保持し、外すと `viewDidDisappear` の判定が先に撤去を完了させ得る。`show` 越しに組み立てる案も採らない (提示処理が結果を待つ間ずっと器を保持する)
- 2 (覆いの同期開始) と 3 (実描画テストへの置き換え) を同じ変更に含める案は採らない。理由は決定事項のとおり

## 決定事項

- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 1 と 4 だけを行う。2 と 3 は行わない
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 1 は、`beginLifecycle()` の確定済みの分岐と `scheduleImmediateRemoval()` を消し、`beginPresentation()` の仕事の先頭のガードに一本化する。「器を載せている最中に外し返さないよう、1 度譲ってから撤去する」という理由のコメントはガードへ移す。挙動は変えない
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 4 は、器を直接組み立てて `onDismissRequest` を差し替え、完了通知を保留したまま器を手放すテストを `DialogTransitionTests` に 1 本足す。解放の経路から配送されたことは、配送の時点で器が既に解放されていることで確かめる (撤去の完了からの配送なら器はまだ生きている)
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 2 を行わない理由は、遅れるのが alpha 0 から始まるフェードの最初の 1 ターンで見た目に差が無く、得られるものに対して演出の実行経路を作り替える範囲が大きいため
- 自律決定 (ksn-autopilot、根拠: 優先順の 1・委任状の「前倒しの判断」): 3 を行わない理由は、今のテストが安定して通っており直前の `alpha == 0` の確認が前提を見張っていること、描画フレームを待つテストは実行環境の負荷に左右される別の不安定さを持ち込むため

## ADR 候補 (作成済み: なし / 未起票: なし)

なし。公開契約・覆すコストの高い判断は含まない (core/ADR-0017 の範囲内の内部整理)。

## 未決の論点

なし

## UI 素材 (ui/references/ の一覧と注釈)

なし

## 変更級の推奨: S

公開 API も挙動の契約も変えず、iOS の 1 ビルドルートの本体 1 ファイルとテスト 1 ファイルに閉じるため。独立レビューは行う。
