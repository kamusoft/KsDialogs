# android ADR 一覧

Android 系統 (Kotlin ネイティブ実装) の決定記録。

| ID | タイトル | status | date |
|---|---|---|---|
| [0001](0001-compose-api-separate-module.md) | Compose 系 API は別モジュール ksdialogs-compose に分離し、本体は Compose 非依存を保つ (一部改訂: cross/0019 — Maven 座標名は本体 ksdialogs-core / Compose 側 ksdialogs) | accepted | 2026-08-17 |
| [0002](0002-redeliver-insets-for-keyboard-height.md) | Android 10 以下では器のウィンドウのキーボードの扱いを変えず、insets の配り直しで中身へキーボードの高さを届ける | accepted | 2026-12-19 |
