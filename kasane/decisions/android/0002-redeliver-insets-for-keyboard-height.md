---
id: 0002
title: Android 10 以下では器のウィンドウのキーボードの扱いを変えず、insets の配り直しで中身へキーボードの高さを届ける
status: accepted
date: 2026-12-19
---

## Context

ライブラリはキーボードに合わせてダイアログを動かさない。置き場所も表示の初めに固定される。キーボードを避けたい利用者は、中身の側でキーボードの高さを読んで避けるしかない。

Android 10 (API 29) では、その高さが中身に届かなかった。器のウィンドウはキーボードの扱い (`softInputMode`) を指定しておらず、OS は、スクロールする `View` を含まない中身では、ウィンドウごと上へずらす扱い (`adjustPan`) を選ぶ。Android 10 以下のこの扱いでは、キーボードが出ても insets の値が変わらないので、OS は insets を配り直さない。androidx は insets が配られた時点の「見えている範囲」からキーボードの高さを求めるため、配られなければ高さを知る機会が無い。Android 11 以上では、OS がキーボードの出入りを insets として配るので、ウィンドウをずらす扱いのままでも中身に高さが届く (Android 16 で実測)。

ウィンドウをずらす扱いには役割がある。キーボードを自分で避けない中身でも、フォーカスした入力欄が見える位置まで OS が動かす。

前提: Android 10 以下の androidx の insets は、見えている範囲からキーボードの高さを求める。最低対応 OS に Android 10 以下が含まれる。

## Decision

Android 10 以下の Dialog の器は、ウィンドウのキーボードの扱いを変えず、ウィンドウの見えている範囲が変わったときに insets を配り直して、中身へキーボードの高さを届ける。

境界: 置き場の計算・公開 API・Android 11 以上の動きは変えない。Loading と Toast の器は対象にしない。Loading が出ると OS がキーボードを引っ込め、Toast はフォーカスを取らないためである。androidx を通さずに OS の `WindowInsets` を直接読む中身も対象にしない。

理由: 配り直しなら、OS が入力欄を見せる動きと、中身に高さが届くことが両立し、Android 11 以上の動きに揃う。キーボードを避けない中身の見た目は変わらない。

## Alternatives Considered

- **器のウィンドウを `SOFT_INPUT_ADJUST_RESIZE` にし、置き場の計算からキーボードの分を除く** — 却下。高さは届き、器の位置も動かないが、OS がウィンドウをずらさなくなる。キーボードを自分で避けない中身では、今は見えている低い位置の入力欄 (`EditText`、低い画面での MAUI の `Entry`) がキーボードに隠れる
- **直さない** — 却下。キーボードの高さを推測し、ダイアログを開くときに移動量で避けておく回避策を、利用者が書き続けることになる

## Consequences

- 正: 中身は androidx の insets を読む同じ書き方で、Android 10 以下でも Android 11 以上と同じようにキーボードを避けられる
- 正: OS がウィンドウをずらす扱いを選ぶ中身では、キーボードを避けない中身の入力欄も、今と同じく OS が見える位置へずらす
- 負: Android 10 以下で、`imePadding()` のようにキーボードの高さを読んでいる既存の中身は、効いていなかった余白が効くようになり、見た目が変わる
- 負: OS の `WindowInsets` を直接読む中身には、Android 10 以下では高さが届かない
- 負: androidx が見えている範囲から高さを求める動きに依存する。androidx がこの求め方を変えると届かなくなる
- 負: OS がウィンドウごとずらす動きは残るので、画面上の見かけの位置はキーボードの出入りで変わりうる
- 負: スクロールする `View` を含む中身で OS が `adjustResize` を選ぶ動きにも手を入れないので、その場合に器が動くことと入力欄が隠れうることは残る

## Revisit When

前提 (Context) が崩れたとき

---
出典: kasane/changes/archive/2026-12-19-android-dialog-window-ime-api29/exploration.md (検討した選択肢・決定事項) / 同 proposal.md (Why・Non-Goals・Impact) / 同 evidence/ime-measurement.md (3 つの形の比較) / 同 evidence/redelivery-measurement.md (配り直しの前後の比較) / kasane/backlog-runs/archive/2026-12-19-backlog-20261219/charter.md (「保留の判断」)
現行照合: 2026-12-19 確認。`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogKeyboardInsetsRedelivery.kt` が、API 30 未満でだけ、見えている範囲の変化を見て `requestApplyInsets()` を呼ぶ。取り付けるのは `DialogContainer.kt` だけで、Loading と Toast の器には無い。`softInputMode` の指定は製品コードに無い。実測は API 29 と 36 のエミュレータだけで、API 24〜28・実機・Gboard 以外のキーボード・分割画面は確かめていない。判定: 維持
関連: core/ADR-0040 (器は提示先のシステムバーの指定を変えない。本決定は insets を配り直すだけで、システムバーの指定にもウィンドウの設定にも触れない)
自動承認: ksn-autopilot backlog-20261219 (2026-12-19、オーナー未確認。直し方の方向はオーナー承認済み (委任状 backlog-20261219「保留の判断」))
