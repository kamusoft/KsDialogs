# セカンドオピニオン: android-dialog-window-ime-api29 (code-004)
**相方**: codex / **label**: so-code-android-dialog-window-ime-api29-004 / **日付**: 2026-12-19 / **対象**: 全体 `6f46ffc..bd32be6`、修正の範囲 `d49d31b..bd32be6`
---
# レビュー結果: android-dialog-window-ime-api29 (004 回目)

**日付**: 2026-12-19  
**判定**: CHANGES_REQUESTED  
**指摘件数**: Critical 0 / Major 0 / Minor 1 / Suggestion 0

## サマリー

前回の確定指摘 2 件は解消しています。IME の待ちは高さが一致した後も Compose が追跡するアニメーションの終了を待ち、MAUI の証跡では通常サイズの両ビルドでキーボードが表示された状態の座標を比較できます。製品コードに追加の修正指摘はありません。最新のテストコードを含む全件実行の証跡が不足しているため、完了判定は保留です。

## 照合した規約

- ソースコメント規約 `kasane/handbook/cross/comment-policy.md`。追加・変更したコメントの説明がその場で通じることを確認。
- 状態遷移の観測と CI 限定スキップ `kasane/handbook/cross/ci-flaky-test-policy.md`。独立した観測の合意、アニメーションの終了、安定時間、タイムアウト時の履歴を確認。
- テスト実行規約と検証 CI の範囲 `kasane/handbook/cross/test-execution.md`、`kasane/handbook/cross/verification-ci.md`、`kasane/lessons/code-review.md`。実行対象、件数、対象コミットを照合。
- 実行時挙動の検証規約 `kasane/handbook/cross/runtime-behavior-verification.md`。API 29 の修正前後の比較と、最初の配り直しを外した場合の失敗を確認。
- `android/ADR-0001`、`core/ADR-0006`、`core/ADR-0007`、`core/ADR-0016`、`core/ADR-0040`。Compose の依存境界、OS への多段表示の委譲、レイアウトとシステムバーの契約、テストの配置を照合。
- `kasane/backlog-runs/backlog-20261219/charter.md:100`。API 24〜29 の配り直し、既存の OS の pan、API 30 以上の扱い、公開 API、未計測範囲についてオーナー判断と照合。

**ロードしたレビュー用スキル**: なし  
**相手の拠り所**: `exploration.md` に該当節なし

## 確認した観点

- `d49d31b..HEAD` を中心に確認し、製品コードとテストの接続は `6f46ffc..HEAD` で確認しました。提案とデルタスペックはこの実装範囲で凍結されています。
- `KeyboardObservation` は、可視範囲から求めた高さと Compose が読む高さの一致に加え、アニメーションの始点と終点が一致する状態が 300 ミリ秒続くことを求めます。API 29 の表示では高さの一致から終了まで 58 ミリ秒あり、API 36 の非表示でも高さが 0 になった後に終了が観測されています。`evidence/keyboard-transition-observation.log:14`、`evidence/keyboard-transition-observation.log:62`
- MAUI の通常サイズでは両ビルドで `mInputShown=true`、IME 上端は 1463 px、Entry の上下端は 1027〜1140 px です。狭い画面でも両ビルドで Entry の上下端が 665〜789 px に一致し、IME 上端は 789 px です。`evidence/redelivery-maui-measurement.log:5`、`evidence/redelivery-maui-measurement.log:9`、`evidence/redelivery-maui-measurement.log:11`
- 配り直しは Dialog の器が API 29 以下でだけ取り付け、初回と可視範囲の変化時に要求し、detach 時に監視を外します。既存の Compose テストクラスで実 IME を使う経路を、View 側のテストで回数と解除を確認する構成です。

### テスト実行の証跡

静的レビューのため、ホストの記録を参照しました。ビルド、テスト、端末操作の再実施はありません。

| ルート | ホストの記録 |
|---|---|
| iOS | 統合確認で実施予定 |
| Android JVM | `3f92a55` で 109 件、失敗 0。以後の Android コード差分は instrumented テストのみ |
| Android instrumented | `3f92a55` で API 29 は 447 件、skip 14、失敗 0。API 36 は 447 件、skip 1、失敗 0。修正後は両 API で対象 2 クラスを各 3 回、毎回 7 件合格 |
| KMP | 統合確認で実施予定 |
| MAUI | 統合確認で実施予定 |
| MAUI Android 互換面 | 統合確認で実施予定 |
| MAUI iOS 互換面 | 統合確認で実施予定 |

## 指摘事項

### [🟡 Minor] 最新コミットの Android instrumented 全件実行が確認できない

**該当箇所**: `evidence/test-results.md:16`、`tasks.md:11`

**問題点**: 全件結果の対象は `3f92a55` です。レビュー対象の `bd32be6` では IME を待つ条件が変わっており、記録にあるのは 2 クラスの反復実行です。単独の反復で対象テストの通過は確認できますが、全件実行時に先行テストの IME やフォーカス状態を引き継ぐ条件は未確認です。テスト実行規約は完了判定に絞り込みなしの全件実行を求めているため、完了を止める Minor と判定します。`kasane/handbook/cross/test-execution.md:15`、`kasane/lessons/code-review.md:11`

**推奨修正**: ホスト側で `bd32be6` の Android instrumented 全件を API 29 と API 36 で実行し、対象コミット、モジュール別の総数・skip・失敗件数を `evidence/test-results.md` に追記してください。

## アクションプラン

1. API 29 と API 36 の全件実行結果を追記し、修正後のテストを含む対象コミットと件数を照合する。

## 突き合わせ結果

ホスト側は `review-004.md` (APPROVED、Suggestion 2)。Critical / Major は双方 0。

| 指摘 | 採否 | 対応 |
|---|---|---|
| Minor: 最新のコミットで instrumented の全件が流れていない | 採用 | 最終版のコードで API 29 と 36 の全件を流し直し、`evidence/test-results.md` に書いた |

採用 1・降格 0・未解決 0。ホスト側の Suggestion 2 件 (アニメーションを切った条件での確認・待ちの時間の説明) も反映した。この後のコードの変更はコメント 1 行だけ。
