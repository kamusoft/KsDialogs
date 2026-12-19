# 全ルートのテスト結果

f84e5d7 (公開 doc コメントを直したコミット) の作業ツリーで、`kasane/handbook/cross/test-execution.md` の全件実行表の 7 ルートと lint 8 本を流した (2026-12-19)。失敗・スキップは 0 件。

| ビルドルート | 件数 | failures | skipped |
|---|---|---|---|
| ios/ | 426 | 0 | 0 |
| android/ | 109 | 0 | 0 |
| android/ (instrumented、API 36 のエミュレータ 2 台に分けて実行) | 447 | 0 | 0 |
| kmp/ (Android host / iOS Simulator) | 83 / 86 | 0 | 0 |
| maui/ | 206 | 0 | 0 |
| maui/android/native/ | 41 | 0 | 0 |
| maui/macios/native/ | 17 | 0 | 0 |

全体の所要時間は 606 秒 (worktree の初回ビルドを含む)。そのうち instrumented テストが 538 秒。
