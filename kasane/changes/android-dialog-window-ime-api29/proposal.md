# Proposal: android-dialog-window-ime-api29

## Why

Android 10 (API 29) では、ダイアログの中身の Compose が `WindowInsets.ime` を読んでも、キーボードを出しても 0 のままになる。器の置き場は最初のレイアウトで固定され、キーボードを避ける置き場も契約に無いので、キーボードを避けたい利用者は中身の側で高さを読むしかないが、その手が効かない。Android 11 以上では同じ中身に高さが届く。

原因は、Android 10 以下の器のウィンドウでは、キーボードが出てもウィンドウごと上へずらされるだけ (`adjustPan`) で insets の値が変わらず、OS が insets を配り直さないこと。androidx は配られた時点の「見えている範囲」から高さを求めるので、配られなければ高さを知る機会が無い。経緯と実測は [exploration.md](exploration.md)・[redelivery-measurement.md](evidence/redelivery-measurement.md)。

## What Changes

- **android-native (Dialog の器)**: API 24〜29 のときだけ、器のウィンドウが画面に載っている間、見えている範囲 (`getWindowVisibleDisplayFrame`) の変化を見て、変わったら insets を配り直す (`requestApplyInsets`)。`softInputMode`・置き場の計算・OS がウィンドウごとずらす動きは変えない。API 30 以上では何も取り付けない
- **テスト**: 中身にキーボードの高さが届くこと・器と入力欄の位置が変わらないことを、実際のキーボードを出す instrumented テストで固定する (API 29 と 36 の両方で走る形)。リスナーの解除と、同じ範囲で配り直しをくり返さないことを、仕組みだけのテストで固定する
- 蒸留時に反映: concepts・`core/api/layout-semantics.md` — ライブラリはキーボードに合わせてダイアログを動かさない契約は変えず、Android では OS がウィンドウごとずらすことがある事実を足す (文面は [distill-drafts.md](distill-drafts.md))
- 蒸留時に反映: concepts・`android/api/layout-surface.md` — 中身に届くキーボードの高さの節を足す (OS の範囲・届かない読み方・未確認の範囲・スクロールする中身の Android 10 以下の動き。文面は同上)
- 蒸留時に反映: decisions・android — Android 10 以下では、器のウィンドウのキーボードの扱いを変えずに、insets の配り直しで中身へ高さを届ける (却下案: `SOFT_INPUT_ADJUST_RESIZE` にする・直さない。要点は同上)

## Non-Goals

- **キーボードを避ける置き場を器の契約に足すこと** — 別の能力の議論が要る (委任状で範囲の外)
- **スクロールする View を含む中身で、Android 10 以下の器がキーボード分だけ動く動き** — OS が自分で `adjustResize` を選ぶときの、直す前からの動き。オーナーの判断は「位置は直す前と変わらない」で、直すには置き場の計算を変える判断が要る
- **Loading・Toast の器** — Loading はキーボードを引っ込めて出るうえ利用者の操作を受けず、Toast はフォーカスを取らない
- **OS の `WindowInsets` を androidx を通さずに直接読む中身** — Android 10 以下の OS の insets にキーボードの種別が無く、配り直しても高さは入らない (オーナーが受け入れ済み)
- **API 24〜28 での確認** — エミュレータのイメージが手元に無い。同じコードが動くが確かめていないと文書に書く (オーナーが受け入れ済み)
- **利用者側 (Remorica・KsAppKMP) の手当ての削除・`skills/` の追随** — ほかのリポジトリ / docs-refresh の領分

## Impact

- 破壊的変更: 公開 API の形は変わらない。API 29 以下で、`Modifier.imePadding()` のようにキーボードの高さを読む中身は、今まで効いていなかった余白が効くようになり、見た目が変わる (Android 11 以上と同じになる)。キーボードを読まない中身では、API 29 の実測で器と入力欄の位置が変わらなかった
- リスク: レイアウトのたびに見えている範囲を 1 回読む (API 29 以下だけ)。配り直しは範囲が変わったときだけで、配り直しで範囲は変わらないので回り続けない (実測)
- MAUI・KMP は同じ Android の器を通るので同じ変更が効く。MAUI の `Entry` の位置が変わらないことは API 29 で確かめた

## 級: M

利用者から見える動き (中身に届く insets) が API 29 以下で変わるため。公開 API の形は変わらず、触るのは Android の器 1 か所。

domain: android
