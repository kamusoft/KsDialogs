# 自律判断ログ: backlog-20261219

開始: 2026-12-19、起点 `develop` `6d66949`

- 2026-12-19 — [決定] 起票 maui-android-a11y-crash-min-version と harden-docs-refresh-targets-read を削除した (`e89b454`) — 根拠: 委任状「閉じる起票」 / 覆すコスト: 低 (Git の履歴から戻せる) / 記録: コミットの本文
- 2026-12-19 — [点検] 統合確認 OK `e89b454` (7 分 39 秒、確認役のテスト全件と同時に実行。単独の実測は 4 分 42 秒。上限 10 分)。iOS 421・Android 109・Android instrumented 435・KMP 169・MAUI 206・MAUI の橋渡し 17 + 41 件、失敗 0 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 — [点検] レーン 2 本 (それぞれ iOS Simulator 1 台と Android エミュレータ API 36 を 1 台)、API 29 のエミュレータ 1 台、統合確認用に iOS Simulator 1 台と Android エミュレータ API 36 を 3 台。権限は、担当と同じ worktree 分離のバックグラウンドで全操作が通った — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 — [点検] 見張り: 配布版の watch.py は、親セッションに溜まっていた古い通知が担当の記録の先頭に載ると、起動の時刻を取り違えて `KSN_WATCH 異常` で終わる。リポジトリの外の写しで直し (最初の依頼より前の attachment を起動の時刻にしない)、知らせ・継続のメッセージ・停止が効くことを確かめた。この実行では写しを使う — 根拠: — / 覆すコスト: 低 / 記録: —
- 2026-12-19 android-dialog-window-ime-api29 [起動] 項目の担当を起動した (レーン 1) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 tidy-ios-presentation-internals [起動] 項目の担当を起動した (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 tidy-ios-presentation-internals [決定] 起票の 1 (撤去の一本化) と 4 (解放のテスト) だけを行い、2 (覆いの同期開始) と 3 (実描画テスト) は理由を書いて行わない — 根拠: 優先順の 1・委任状の「前倒しの判断」 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: `kasane/changes/tidy-ios-presentation-internals/exploration.md`
- 2026-12-19 tidy-ios-presentation-internals [決定] 4 のテストは器を直接組み立て、View を window に残したまま器だけを手放す形にした。配送の時点で器が解放済みであることを見て、撤去の完了からの配送と区別する — 根拠: 優先順の 1・委任状の「前倒しの判断」 / 覆すコスト: 低 (テスト 1 本) / 記録: `kasane/changes/tidy-ios-presentation-internals/exploration.md`
- 2026-12-19 tidy-ios-presentation-internals [点検] 完了報告を確かめた (review-001 APPROVED、verify は S 級で対象外、iOS 422 件成功)。所要 9 分 (最長のワーカー: 独立レビュー 2 分) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 android-dialog-window-ime-api29 [保留] API 29 で `adjustResize` にすると通常の入力欄 (`EditText`・MAUI の `Entry`) がキーボードに隠れるため、実装せずに保留にした。推奨は、OS がずらす今の動きを残して器が余白を中身に配り直す案 A — 根拠: 優先順の 1・委任状の「前倒しの判断」 / 覆すコスト: 低 (製品コードは変えていない) / 記録: 項目のブランチの `kasane/changes/android-dialog-window-ime-api29/exploration.md` と `evidence/ime-measurement.md`
- 2026-12-19 android-dialog-window-ime-api29 [発見] `kasane/concepts/core/api/layout-semantics.md` は「キーボードが出てもダイアログは動かない」とするが、Android では API 29 と 36 のどちらでも、入力欄が隠れるときに OS がウィンドウごとずらす — 根拠: 実測 / 覆すコスト: — / 記録: 項目のブランチの exploration.md
- 2026-12-19 android-dialog-window-ime-api29 [観測] 前倒しの判断が OS の動き (pan が無くなったときの入力欄の見え方) を前提にしていて、下調べで実測していなかった (spec-review の L-004 と同じ型) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 android-dialog-window-ime-api29 [点検] 完了報告 (保留) を確かめた。差分は exploration.md と evidence だけ。所要 10 分 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 add-ios-layout-case-approved-diff [起動] 項目の担当を起動した (レーン 1) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 docs-refresh-scribe-unfilled-report [起動] 項目の担当を起動した (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 tidy-ios-presentation-internals [点検] 統合確認 OK `8a283e8` (6 分 9 秒) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 tidy-ios-presentation-internals [起動] 蒸留担当を起動した — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 tidy-ios-presentation-internals [見送り] 撤去の一本化と、覆いの同期開始・実描画テストを行わない判断は ADR にしない (core/ADR-0017 の範囲内の内部整理で、覆すコストが低い) — 根拠: ADR の選別基準 / 覆すコスト: 低 / 記録: `kasane/changes/archive/2026-12-19-tidy-ios-presentation-internals/exploration.md`
- 2026-12-19 tidy-ios-presentation-internals [点検] 蒸留の完了を確かめた (archive へ移動済み、蒸留コミット `cc94929`) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 docs-refresh-scribe-unfilled-report [決定] 未記入の箇所には TODO などの仮の文言を書かず、既存の記述があれば残し、en/ja は同じ箇所を未記入にする — 根拠: 優先順の 4 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: `kasane/changes/docs-refresh-scribe-unfilled-report/exploration.md`
- 2026-12-19 docs-refresh-scribe-unfilled-report [決定] 未記入の項目自体が無い報告は「なし」と読まずに再委譲し、2 回続いたらその単位の全ファイルを未記入のまま残す扱いにする — 根拠: 優先順の 4 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: `kasane/changes/docs-refresh-scribe-unfilled-report/exploration.md`・review-001.md
- 2026-12-19 docs-refresh-scribe-unfilled-report [決定] ユーザーへの確認は整合性チェックの前にまとめて行い、答えは「内容を答える」「記載しない」「未記入のまま残す」の 3 つにする — 根拠: 優先順の 4 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: `kasane/changes/docs-refresh-scribe-unfilled-report/exploration.md`
- 2026-12-19 docs-refresh-scribe-unfilled-report [決定] 旧ハッシュを保っても次回の差分検出に載らないもの (README と、源泉 concept に変更の無かった Skill ファイル) は、完了サマリにその旨を書く。ハッシュを架空の値にして再検出させる案は採らない — 根拠: 優先順の 1 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: `kasane/changes/docs-refresh-scribe-unfilled-report/exploration.md`
- 2026-12-19 docs-refresh-scribe-unfilled-report [決定] 未記入の残るファイルに関わる削除済み concept は manifest の `targets` から消さない — 根拠: 優先順の 4 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: review-001.md の指摘 1
- 2026-12-19 docs-refresh-scribe-unfilled-report [点検] 完了報告を確かめた (review-003 APPROVED、verify は S 級で対象外、Markdown だけの変更)。docs-refresh を実際に通した確認はしていない。所要 8 分 — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 fix-wait-published-unreachable-arm [起動] 項目の担当を起動した (レーン 2) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 docs-refresh-scribe-unfilled-report [点検] 統合確認 OK `af6edc8` (334 秒) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 docs-refresh-scribe-unfilled-report [起動] 蒸留担当を起動した — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 docs-refresh-scribe-unfilled-report [見送り] 未記入の扱いは ADR にも handbook・concepts にもしない (手順の正は docs-refresh の SKILL.md で、写すと二重管理になる) — 根拠: ADR の選別基準 / 覆すコスト: 低 / 記録: `kasane/changes/archive/2026-12-19-docs-refresh-scribe-unfilled-report/exploration.md`
- 2026-12-19 docs-refresh-scribe-unfilled-report [関連] KsSettingsView の docs-refresh に同じ空白が残っている。対の起票 `../KsSettingsView/kasane/changes/docs-refresh-scribe-unfilled-report/` があるので新しい起票は要らず、着手のときにこちらの手順書が参考になる — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 docs-refresh-scribe-unfilled-report [点検] 蒸留の完了を確かめた (archive へ移動済み、蒸留コミット `d555949`) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 add-ios-layout-case-approved-diff [決定] Android で `reason` / `approvedBy` が JSON の `null` だと記録ありとして通る漏れも、同じ change で塞いだ — 根拠: 優先順の 1 (前倒しの判断)・2 (core/ADR-0009) / 覆すコスト: 低 (テストの補助コードの数行) / 記録: `kasane/changes/add-ios-layout-case-approved-diff/exploration.md`
- 2026-12-19 add-ios-layout-case-approved-diff [決定] 両 OS のローダーに JSON を渡す入口 (`parse`) を設け、本物の表と自己テストを同じ経路で解釈させた — 根拠: 優先順の 1・4 / 覆すコスト: 低 (1 change の中で閉じる) / 記録: `kasane/changes/add-ios-layout-case-approved-diff/exploration.md`
- 2026-12-19 add-ios-layout-case-approved-diff [点検] 完了報告を確かめた (review-001 APPROVED、verify は S 級で対象外、iOS 424 件・Android instrumented 438 件成功)。所要 18 分 (最長のワーカー: 独立レビュー 1 分。大半は instrumented テストの実行) — 根拠: — / 覆すコスト: — / 記録: —
- 2026-12-19 fix-layout-contract-gaps [起動] 項目の担当を起動した (レーン 1。レーン 2 の項目は端末を使わないため、エミュレータはレーン 2 の分も渡した) — 根拠: — / 覆すコスト: — / 記録: —
