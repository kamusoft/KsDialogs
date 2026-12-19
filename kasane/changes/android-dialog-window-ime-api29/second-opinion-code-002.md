# セカンドオピニオン: android-dialog-window-ime-api29 (code-002)
**相方**: codex / **label**: so-code-android-dialog-window-ime-api29-002 / **日付**: 2026-12-19 / **対象**: 全体 `6f46ffc..3f92a55`、修正の範囲 `e31fead..3f92a55`
---
# レビュー結果: android-dialog-window-ime-api29 (002 回目)

**日付** 2026-12-19  
**判定** CHANGES_REQUESTED  
**指摘件数** Critical 0 / Major 1 / Minor 3 / Suggestion 0

## サマリー

製品コードはオーナー判断どおり、API 24〜29 の Dialog に insets の再配信を追加しています。前回の修正で高さが変わるたびに安定待ちをやり直すようになりましたが、API 30 以上で IME のアニメーションが終わる前に次の操作へ進めるため、テストの待ち合わせに修正が必要です。MAUI の前後比較とテスト件数の表は補完されており、証跡と草稿に記述上の指摘が残ります。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` — 実装とテストのコメント
- `kasane/handbook/cross/test-execution.md`、`verification-ci.md`、`kasane/lessons/code-review.md` — 実行ルート、件数、skip、IME テストの既知の失敗
- `kasane/handbook/cross/runtime-behavior-verification.md`、`ci-flaky-test-policy.md`、`aiforms-origin-reference.md` — 実環境での前後比較、状態遷移の観測、既存挙動の扱い
- `ksn-review` と `ksn-core` の変更範囲、デルタスペック、パス、テスト、証跡の規約。追加のレビュー用スキルは指定なし。相手の拠り所の節なし

## 確認した観点

- 修正範囲 `e31fead..HEAD` を中心に確認し、影響先を `6f46ffc..HEAD` で追跡した。proposal とデルタスペックは凍結されており、タスクの完了表記、蒸留への申し送り、オーナー判断との対応を確認した。
- API 29 以下での取り付け、初回と可視範囲が変わったときの再配信、取り外し時の監視解除、API 30 以上の分岐を確認した。`softInputMode`、配置計算、公開 API、本体の Compose 非依存に変更はない。
- 再配信を外すと API 29 で高さが 0 のままになり、初回の再配信だけを外すと重ね出しで失敗するという A/B 記録を確認した。器の位置と入力欄の比較は、再配信の有無だけを変えた測定を参照した。
- 静的レビューとして実施し、ビルド・テスト・端末操作は行っていない。ホストの記録では、API 29 は総数 447 件・skip 14 件、API 36 は総数 447 件・skip 1 件、JVM は 109 件で、いずれも失敗 0 件。追加の 6 件は両 API で判定済み。iOS、KMP、MAUI、Android／iOS の MAUI ブリッジは `evidence/test-results.md:16` で統合確認に委ねられている。

## 指摘事項

### 🟠 Major — 高さが安定しても IME のアニメーション終了を確認できない

**該当箇所** `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/support/KeyboardObservation.kt:67`

**問題点**  
高さが変わり続ける間に成功する経路は解消した。一方、現在の述語は、可視範囲から求めた高さと Compose が読む高さが一致したまま 300 ms 続けば成功する。API 30 以上ではアニメーションの開始前に終端の insets がレイアウトへ配られるため、これらの値が安定してもアニメーションの終了は確定しない。表示直後に `requestHide()` を発行するテストでは、進行中の表示と非表示要求が交差する余地が残る。これは `verification-ci.md` に記載された既知の失敗と同じ経路で、`ci-flaky-test-policy.md` が求める非進行の確認が欠けている。 [Android の `WindowInsetsAnimation.Callback` リファレンス](https://developer.android.com/reference/android/view/WindowInsetsAnimation.Callback#onPrepare(android.view.WindowInsetsAnimation))

**推奨修正**  
API 30 以上ではダイアログのウィンドウで IME アニメーションの開始・終了を観測し、進行中でないことも安定待ちの条件に入れる。既存の `ImeSettleWaiting` が使う観測方法を参照し、Compose への配送を継続する形で取り付け、終了時に解除する。API 29 では可視範囲の高さを使う現在の判定を使う。

### 🟡 Minor — MAUI の位置比較を元の測定行まで追えない

**該当箇所** `evidence/redelivery-measurement.md:41`

**問題点**  
両ビルドの器と `Entry` の上下端が表に入り、前回欠けていた比較項目は揃った。冒頭の `:3` は全測定行の参照先を `redelivery-measurement.log` としているが、同ログに MAUI の測定行はなく、`ime-measurement.log:77` 以降は pan と resize の比較である。再配信の有無それぞれで、器の上下端とウィンドウのずれを導いた基準 View を確認できる抜粋への参照がない。

**推奨修正**  
保存済みの `uiautomator` 出力から、両ビルドの器・`Entry`・基準 View の bounds を識別できる行を抜粋して表から参照する。あわせて、冒頭にあるログの参照範囲を記録内容に合わせる。

### 🟡 Minor — API 29 の skip 理由を一括して記載している

**該当箇所** `evidence/test-results.md:13`

**問題点**  
総数、判定数、skip 数、失敗数は揃っている。一方、API 29 の skip 14 件をすべて `WindowInsetsController` 経路としている。`android/ksdialogs-core/src/androidTest/kotlin/jp/kamusoft/ksdialogs/DialogSystemBarAppearanceTests.kt:103` と `:141` は API 35 未満、`:179` は API 31 未満を条件に skip するため、この説明では内訳を追えない。

**推奨修正**  
記録済みの runner 出力に合わせて API 29 の skip 理由を分け、総数 14 件との対応を示す。

### 🟡 Minor — `adjustResize` の選択時点をダイアログを開く時点に限定している

**該当箇所** `distill-drafts.md:38`

**問題点**  
表示中で `isScrollContainer` が有効な View という条件は追記された。Android 10 の `ViewRootImpl` は初回に加えて View の可視性が変化したときにも、`softInputMode` の調整方法を選び直す。そのため、後から表示されたスクロール領域でも `adjustResize` が選ばれうる。草稿の「ダイアログを開いた時点」だけでは、表示中に中身の可視性を切り替える場合の挙動を説明できない。 [Android 10 の `ViewRootImpl`](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android10-dev/core/java/android/view/ViewRootImpl.java#2138)

**推奨修正**  
OS が調整方法を選ぶ時点で可視のスクロールコンテナを参照する、と記述する。初回表示はその一例として扱う。

## アクションプラン

1. API 30 以上の IME テストにアニメーション終了の確認を加え、API 29 と API 36 でテストを再確認する。
2. MAUI の測定表に元データの参照を加え、API 29 の skip 内訳と蒸留草稿の `adjustResize` の説明を修正する。

## 突き合わせ結果

ホスト側は `review-002.md` (APPROVED、Minor 1・Suggestion 1)。

| 指摘 | 採否 | 対応 |
|---|---|---|
| Major: 高さが安定してもキーボードの動きの終わりを確認できない | 一部採用 (ホスト側の Suggestion と同じ穴) | 動きの終わりを見ていない待ちが実際に残っていたのは、見えている範囲だけを見る重ね出しの下のダイアログ 1 か所だった。その待ち方をなくし、どの待ちも「Compose が読む高さが実際の高さにそろい、動かないまま続く」ことを求める形に揃えた。Compose の値は Android 11 以上で動きに合わせて変わる (API 36 の実測で 0 → 38 → 205 → … → 882 → 883) ので、動きの終わりの観測を兼ねる。OS の動きの通知を別に取り付けることはしない (`ImeSettleWaiting` が抱える「終わりの通知が届かない回」の扱いを重ねて持つことになるため) |
| Minor: MAUI の表を元の測定行まで追えない | 採用 | 測り直した抜粋を `evidence/redelivery-maui-measurement.log` に足し、基準にした View を書いた |
| Minor: API 29 の skip の理由を一括にしている | 採用 | API レベルの条件ごとに分けて書いた (11 + 1 + 2 = 14) |
| Minor: OS が扱いを選ぶ時点を、開くときに限っている | 確定 (ホスト側と一致) | 開いた後の表示・非表示の切り替えも書いた |

確定 1・採用 2・一部採用 1・降格 0・未解決 0。
