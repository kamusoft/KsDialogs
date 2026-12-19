# 中身に届くシステムバーの insets の実測 (2026-12-19)

エミュレータ 2 台で、一時的に足した計測用の instrumented テストから測った (計測用のコードはコミットしていない)。値は px で `[左, 上, 右, 下]`。器の矩形は画面座標の y の範囲。

| | API 36 | API 29 |
|---|---|---|
| 画面 | 1080 × 2400 (density 2.625) | 1080 × 2280 (density 2.75) |
| 提示先の Activity に届く値 | [0, 132, 0, 63] | [0, 83, 0, 132] |

## 置き場所ごとに届く値

View の中身は `setOnApplyWindowInsetsListener` に届いた値、Compose の中身は `WindowInsets.systemBars` で読んだ値。

| 中身 | 置き場所 | API 36: 矩形 / 届いた値 | API 29: 矩形 / 届いた値 |
|---|---|---|---|
| View | `VISIBLE_AREA`・中央 | 1035〜1435 / [0, 132, 0, 63] | 937〜1295 / [0, 83, 0, 132] |
| View | `WINDOW`・中央 | 1000〜1400 / [0, 132, 0, 63] | 961〜1319 / [0, 83, 0, 132] |
| View | `WINDOW`・上端 | 0〜400 / [0, 132, 0, 63] | 0〜358 / [0, 83, 0, 132] |
| View | `WINDOW`・下端 | 2000〜2400 / [0, 132, 0, 63] | 1922〜2280 / [0, 83, 0, 132] |
| View | `WINDOW`・垂直 `FILL` | 0〜2400 / [0, 132, 0, 63] | 0〜2280 / [0, 83, 0, 132] |
| Compose | `VISIBLE_AREA`・中央 | 1077〜1392 / [0, 132, 0, 63] | 951〜1281 / [0, 83, 0, 132] |
| Compose | `WINDOW`・中央 | 1043〜1358 / [0, 132, 0, 63] | 975〜1305 / [0, 83, 0, 132] |
| Compose | `WINDOW`・上端 | 0〜315 / [0, 132, 0, 63] | 0〜330 / [0, 83, 0, 132] |
| Compose | `WINDOW`・下端 | 2085〜2400 / [0, 132, 0, 63] | 1950〜2280 / [0, 83, 0, 132] |
| Loading の器 (View) | `WINDOW`・中央 / 下端 | どちらも [0, 132, 0, 63] | どちらも [0, 83, 0, 132] |
| Toast の器 (View) | `WINDOW`・中央 / 下端 | どちらも [0, 132, 0, 63] | どちらも [0, 83, 0, 132] |

- 提示先の edge-to-edge: 上の Dialog の行は、提示先を edge-to-edge にしない / するの 2 通りで測り、同じ結果だった。画面の中身の上端は、API 29 ではしないとき 83・するとき 0 で、2 通りの違いが効いている。API 36 ではどちらも 0 で、しない側を作れていない (targetSdk 36 では常に edge-to-edge になる)

## 提示先がバーを隠した状態で出したとき

値は「上 / 下」。中身は `VISIBLE_AREA`・中央。

| バーの隠し方 | API 36: 提示先 / View の中身 / Compose の中身 | API 29: 提示先 / View の中身 / Compose の中身 |
|---|---|---|
| 隠さない | 132/63 / 132/63 / 132/63 | 83/132 / 83/132 / 83/132 |
| `SYSTEM_UI_FLAG_FULLSCREEN` (ステータスバー) | 0/63 / 0/63 / 0/63 | 0/132 / 83/132 / 83/132 |
| 上に加えて `SYSTEM_UI_FLAG_HIDE_NAVIGATION` (両方) | 0/0 / 0/0 / 0/0 | 0/0 / 83/132 / 83/132 |
| `FLAG_FULLSCREEN` (ステータスバー) | 0/63 / 0/63 / 0/63 | 0/132 / 83/132 / 83/132 |
| `WindowInsetsController.hide(systemBars())` (両方) | 0/0 / 0/0 / 0/0 | API が無い |

API 29 で 0 にならないのは、器が Android 11 未満で `SYSTEM_UI_FLAG_LAYOUT_STABLE` を必ず足すため (`android/ksdialogs-core/src/main/kotlin/jp/kamusoft/ksdialogs/DialogWindowSystemBars.kt` の `CONTENT_UNDER_SYSTEM_BARS`)。

## insets の分の余白を付けたとき

| 中身 | 余白なしの高さ | 余白ありの高さ |
|---|---|---|
| View (`fitsSystemWindows` の `FrameLayout` で包む、`VISIBLE_AREA`・中央) | API 36: 400 / API 29: 358 | API 36: 595 (+132 +63) / API 29: 573 (+83 +132) |
| Compose (`windowInsetsPadding(WindowInsets.systemBars)`、`VISIBLE_AREA`・中央と `WINDOW`・下端) | API 36: 315 / API 29: 330 | API 36: 510 (+132 +63) / API 29: 545 (+83 +132) |

## 置き場所に合わせて辺を絞ったとき

`WINDOW` で、Compose の中身に `windowInsetsPadding(WindowInsets.systemBars.only(...))` を付けた。矩形は `[左, 上, 右, 下]` の画面座標で、本文は余白の内側に置いた要素。

| 置き方と辺 | API 36: 器 / 本文 | API 29: 器 / 本文 |
|---|---|---|
| 水平 `FILL`・垂直 `END`、左右と下 (文書のコード例) | [0, 2022, 1080, 2400] / [0, 2022, 315, 2337] | [0, 1818, 1080, 2280] / [0, 1818, 330, 2148] |
| 水平 `END`・垂直 `FILL`、右と上下 (文書のパネルの例) | [765, 0, 1080, 2400] / [765, 132, 1080, 2337] | [750, 0, 1080, 2280] / [750, 83, 1080, 2148] |

どちらも本文がバーの内側に収まり、地色を塗る器は画面の端まで届く。

API 29 で 1 行目の置き方に `dialogMargin` を全辺 20 dp (55 px) で付けると (辺は `navigationBars`)、器は y 1763〜2225 に動き、届く下の幅は 132 のまま、本文は y 1763〜2093 だった。
