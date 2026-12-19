# セカンドオピニオン: android-dialog-window-ime-api29 (code-001)
**相方**: codex / **label**: so-code-android-dialog-window-ime-api29-001 / **日付**: 2026-12-19 / **対象**: `6f46ffc..e31fead`
---
# レビュー結果: android-dialog-window-ime-api29 (002 回目)

**日付**: 2026-12-19  
**判定**: CHANGES_REQUESTED  
**保存先**: `kasane/changes/android-dialog-window-ime-api29/review-002.md`  
**指摘件数**: Critical 0 / Major 2 / Minor 2 / Suggestion 0

## サマリー

実装はオーナーが承認した案 A に沿っており、API 24〜29 の Dialog にだけ insets の配り直しを追加している。API 29 の `EditText` の A/B ログでは、IME の高さが届くようになり、器と入力欄の位置が一致することを確認した。承認には、IME テストが最終状態を判定するように直すことと、MAUI の器の位置を A/B の数値で示すことが必要。

## 照合した規約

- `kasane/handbook/cross/comment-policy.md` — 常時適用。新規コメントの自己完結性。
- `kasane/handbook/cross/test-execution.md` と `kasane/handbook/cross/verification-ci.md` — instrumented テストの配置、実行件数の証跡、IME テストの既知の失敗経路。
- `kasane/handbook/cross/ci-flaky-test-policy.md` と `kasane/handbook/cross/runtime-behavior-verification.md` — IME の終端状態の観測と修正前後の実測。
- `kasane/lessons/code-review.md` — A/B の判別力と実行件数の照合。
- `android/ADR-0001`、`core/ADR-0001`・`0006`・`0007`・`0016`、`cross/ADR-0019` — 本体の Compose 非依存、ラッパーの委譲、OS による提示、配置規則、挙動テストの責務。関連する Android と core のレイアウト概念も照合した。

ロードしたスキルは `ksn-review`。追加のレビュースキルは解決結果どおりなし。相手の拠り所の節はなし。

## 確認した観点

- `6f46ffc..e31fead` を静的に確認した。初回レイアウトでの要求、可視範囲が同じ場合の抑制、detach 時の監視解除、API 30 以上での取り付け抑止を、実装とテストで照合した。
- `softInputMode`、配置計算、公開 API、Loading・Toast の器に差分はない。提案・デルタスペックの凍結と、長命文書を蒸留に送る範囲も守られている。
- ホスト報告では API 29・36 の instrumented が各 447 件（skip を含む）、Android JVM が 109 件で、失敗はいずれも 0。最終テスト修正後は各 API で対象 2 クラスの 7 件が通過した。レビューは静的確認のみ。非 Android ルートと MAUI 互換面のスイートはホストの証跡では統合確認待ち。
- API 24〜28 の未実測と、同経路で OS の `WindowInsets` を直接読む場合の制約は、オーナーが受け入れた前提として扱った。

## 指摘事項

### [🟠 Major] IME の高さが変わり続けていても「落ち着いた」と判定できる

**該当箇所** `android/ksdialogs/src/androidTest/kotlin/jp/kamusoft/ksdialogs/compose/support/KeyboardObservation.kt:57`

**問題点** 300 ms の間維持しているのは、現在の高さが正で、同じ観測時点の Compose の値と一致するという真偽値。例えば OS 側と Compose 側が `400 → 600 → 817 px` と同時に変わると、タイマーはリセットされない。高さが動いている途中で表示テストが通り、続く hide や配置の測定に進める。重ね出しの下段では高さが正であることだけで同じ待ちを抜ける。これはデルタスペックの終端値の判定と、観測の合意・非進行・安定を求める `ci-flaky-test-policy.md` の両方に関わる。

**推奨修正** API 29 では可視範囲から求めた高さが変わるたびに安定時間を数え直し、Compose の値との一致をその間も確認する。API 30 以上では `ImeSettleWaiting` の可視性とアニメーション停止の観測を Dialog の decor にも適用し、可視範囲と Compose の値の照合に加える。配置テストの座標も、落ち着いた時点でまとめて採る。

### [🟠 Major] MAUI の A/B 証跡に器の位置がない

**該当箇所** `evidence/redelivery-measurement.md:39`、`tasks.md:8`

**問題点** タスク 2.2 は `EditText` と MAUI の `Entry` の両方について、IME 表示後の器のウィンドウ内座標・画面座標と入力欄の上下端を比較する条件で完了になっている。`EditText` のログには `holderInHost` と `onScreenTop` がある。MAUI の記録には `Entry` の上下端と、見出しとボタンの位置が一致したという記述があるが、器のウィンドウ内座標と画面座標の数値がない。器の再配置と OS による pan を切り分けて、オーナーの数値判定を追試できない。

**推奨修正** MAUI Sample の同条件の A/B から、IME が表示された後の器の外形をウィンドウ内と画面上の両座標系で示し、`Entry` の上下端と並べて記録する。採取済みの値があれば、その抜粋で足りる。

### [🟡 Minor] instrumented の集計から実行数と skip 数を区別できない

**該当箇所** `evidence/test-results.md:7`、`evidence/test-results.md:11`

**問題点** `am instrument` の 447 件には `assumeTrue` による skip が含まれる。現状の証跡では、API・モジュールごとに何件が判定まで進んだかを `test-execution.md` とレビュー教訓 L-002 の粒度で確認できない。最終版については、全件実行後に修正したテストの再実行が対象 2 クラスに限られることも記録されている。

**推奨修正** 最終版の全件実行で、API 29・36 の各モジュールについて総数・失敗数・skip 数を残し、追加テストが両 API で判定されたことを確認できるようにする。

### [🟡 Minor] 蒸留草稿が `adjustResize` を選ぶ条件を広く書いている

**該当箇所** `distill-drafts.md:38`

**問題点** 草稿は、スクロールする View を含むと OS が `adjustResize` 相当を選ぶと断定している。API 29 の自動選択は、表示中で、OS にスクロールコンテナとして登録された View を見る。非表示のスクロール View や、その登録を明示的に外した View を含むだけでは条件を満たさない。草稿のままでは、利用者が自分のダイアログで pan が起きるかを誤って判断しうる。[Android 10 の `ViewRootImpl`](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/android10-dev/core/java/android/view/ViewRootImpl.java#2138)

**推奨修正** 蒸留草稿では、OS が `adjustResize` 相当を選んだ場合の挙動として表を説明し、選択条件に触れる箇所では、表示中のスクロールコンテナを OS が判定することを明記する。

## アクションプラン

1. IME と配置のテストが遷移の終端を観測するよう修正し、API 29・36 の最終版の実行結果を記録する。
2. MAUI の器と `Entry` の A/B 座標を証跡に補い、タスク 2.2 の数値判定を閉じる。
3. 蒸留草稿の `adjustResize` の説明を OS の選択条件に合わせる。

## 突き合わせ結果

ホスト側は `review-001.md` (APPROVED、Minor 1・Suggestion 1)。一致した指摘は無い。

| 指摘 | 採否 | 対応 |
|---|---|---|
| Major: キーボードの高さが変わり続けていても「落ち着いた」と判定できる | 採用 | 高さが変わった回から待ち直すようにした (`KeyboardObservation.assertSettled`)。中身が読む値との一致も同じ時間だけ続くことを求めるので、Android 11 以上で値が動いている間も抜けない。`ImeSettleWaiting` は別モジュールの Activity 専用の作りで、API 29 で使えないため流用しない |
| Major: MAUI の前後の証跡に器の位置が無い | 採用 | 測り直し、器のウィンドウの中と画面上の上下端を `evidence/redelivery-measurement.md` に足した。2 つのビルドで一致 |
| Minor: 件数に skip が混ざる | 採用 | 最終版の全件を流し直し、総数・skip・失敗をモジュールと API ごとに `evidence/test-results.md` に書いた |
| Minor: 蒸留の草稿が `adjustResize` を選ぶ条件を広く書いている | 採用 | OS が見る条件 (表示中のスクロールする器) で書き直した |

確定 0・採用 4・降格 0・未解決 0。
