# Exploration: fix-android-hidden-bars-dialog-offset

## 課題 / 動機

Android 10 以下で、提示先の画面がシステムバーを隠した状態でダイアログを出すと、既定の配置 (可視領域・中央) のダイアログが画面の中央からずれる。API 29 のエミュレータ (高さ 2280 px) で上下のバーを両方隠すと、中身が y 1016〜1216 に出て、中央より約 24 px 上だった。API 36 では中央に出る。

- 原因: 器は Android 11 未満で `SYSTEM_UI_FLAG_LAYOUT_STABLE` を必ず足す (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogWindowSystemBars.kt` の `CONTENT_UNDER_SYSTEM_BARS`)。そのため、バーが隠れていても、出ているときの幅 (実測で上 83・下 132 px) が insets として届き、置き場の計算 (`DialogLayoutHost.kt` の `windowVisibleAreaInsets`) がその分を可視領域から除く。上下の幅の差の半分だけ、中央からずれる
- 同じ理由で、端に付けたダイアログも、隠れているバーの幅だけ端から離れる (コードの読み。未実測)
- 中身に届く insets も、バーが出ているときの幅のままになる。こちらは `kasane/concepts/android/api/layout-surface.md` の「中身から見えるシステムバーの insets」に、OS のバージョンによる違いとして書いてある

発見の文脈: ksn-autopilot の起票消化 backlog-20261219 の `align-android-content-insets-meaning` の実測。動きを変えない change だったので直さなかった。バーの隠し方ごとの insets の値は `kasane/changes/archive/2026-12-19-align-android-content-insets-meaning/evidence/insets-probe.md` の「提示先がバーを隠した状態で出したとき」。中身の位置 (y 1016〜1216) は evidence に無く、起票消化の自律判断ログの `[発見]` の行に要点だけがある。

## 検討した選択肢 (却下案と理由を含む)

## 決定事項

## ADR 候補 (作成済み: なし / 未起票: なし)

## 未決の論点

- 未探索 (簡易起票)
- 直すか、OS の古いバージョンの差として文書に書くだけにするか (ずれは小さく、操作への影響は確かめていない)
- 直すなら、提示先のバーの可視状態を見て余白を 0 にするか、`SYSTEM_UI_FLAG_LAYOUT_STABLE` を外すか。外すと、表示中にバーが出入りしたときに insets が変わり、器が動く可能性がある
- 器は提示先のシステムバーの指定を変えない、という決定 (core/ADR-0040) と矛盾しないか
- 中身に届く insets の値も一緒に変えるか (変えるなら、文書の表も直す)
- API 24〜28 の動き (未確認)
- `fix-android-scroll-content-keyboard-shift` と同じ `windowVisibleAreaInsets` を触る見込みなので、まとめて扱うか

## UI 素材 (ui/references/ の一覧と注釈)

## 変更級の推奨: S (暫定。API 29 以下の余白の読み方に閉じる見込み)
