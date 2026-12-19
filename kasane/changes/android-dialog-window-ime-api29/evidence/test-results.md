# テストの結果 (2026-12-19)

## 全件 (コミット `3f92a55`)

| ルート | 端末 | モジュール | 総数 | 判定した | skip | 失敗 |
|---|---|---|---|---|---|---|
| android/ (instrumented) | API 29 のエミュレータ 1 台 | `:ksdialogs-core` | 391 | 377 | 14 | 0 |
| android/ (instrumented) | API 29 のエミュレータ 1 台 | `:ksdialogs` | 56 | 56 | 0 | 0 |
| android/ (instrumented) | API 36 のエミュレータ 2 台に分割 | `:ksdialogs-core` | 391 | 390 | 1 | 0 |
| android/ (instrumented) | API 36 のエミュレータ 2 台に分割 | `:ksdialogs` | 56 | 56 | 0 | 0 |
| android/ (JVM) | — | `:ksdialogs-core` | 109 | 109 | 0 | 0 |

- instrumented は `am instrument -r` の結果の種別ごとに数えた。skip はどれも前からあるテストで、理由は API レベルの条件。API 29 の 14 件は、API 30 以上が要る 11 件 (`WindowInsetsController` の経路のシステムバー 10 件と、Toast 表示中の IME の出し入れ 1 件)、API 31 以上が要る `PB_SB_10` の 1 件、API 35 以上が要る `PB_SB_09` のテーマの 2 件。API 36 の 1 件は旧経路だけで判定する `PB_SB_04`
- この変更で足したテスト (3 件 + 3 件) は、どちらの API でも skip されずに通った
- JVM は `./gradlew test --rerun-tasks`。Compose 非依存の検査を含む。その後に変えたのは instrumented テストのコードだけ
- 全件の後に、キーボードを待つ補助 (`KeyboardObservation`) を直した。製品コードは同じ。どの待ちも、見えている範囲から求めた高さと中身の Compose が読む高さがそろい、Compose が追っている出入りの動きが終わってから先へ進む (観測した値の例は `keyboard-transition-observation.log`)。直した版は足したテストのクラス 2 つを API 29 と 36 で 3 回ずつ流し、毎回 3 件 + 4 件が通った
- 流していないルート: ios/・kmp/・maui/ と橋渡し 2 つ。`kmp/` と `maui/android/native/` は変えた Android の本体を取り込むが、実際の提示を伴うテストを持たない。統合確認が全ルートを流す

## 直す前に落ち、直した後に通ること (API 29)

| ビルド | `DialogKeyboardInsetsRedeliveryTests` | `ComposeDialogWindowInsetsTests` |
|---|---|---|
| 器の取り付けの呼び出しを外した (直す前の動き) | 3 件とも通る (仕組みだけを見るため) | 4 件中 3 件が落ちる。キーボードを出した後、実際の高さ 817 に対して中身から読める高さが 0 のまま |
| 直した後 | 3 件とも通る | 4 件とも通る |
| 最初の 1 回の配り直しを外した | 2 件が落ちる | 重ね出しの 1 件が 3 回中 3 回落ちる |

一時的な変更は戻してあり、差分に残っていない。落ちなかった 1 件は、前からあるシステムバーの幅のテスト。
