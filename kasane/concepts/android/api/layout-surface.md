---
type: concept
title: Android のレイアウト公開面
description: Android Native (Kotlin) でダイアログの大きさと位置を指定するときの公開名と署名 — 属性の型とプロパティ・従来 View 系の拡張プロパティと Compose の宣言・show 引数での置き場所指定・表示中のページの教え方 (Compose の modifier・View を返す関数の登録・候補になるウィンドウ)・中身から見えるシステムバーの insets (ウィンドウ全体に対する幅が届くことと iOS との違い・使い分け)・中身から見えるキーボードの高さ (届く OS と読み方・OS がウィンドウをずらす動き)・論理単位と色の表現
tags: [android, layout, api, surface]
timestamp: 2026-09-30
---

# Android のレイアウト公開面

この文書を読むと、Android Native (Kotlin) でダイアログの大きさ・位置・背後の覆い・外側タップの扱いを指定するときに書く型名とプロパティ名、従来 View 系 / Compose での添付の書き方、基準領域「表示中のページ」のページをライブラリへ教える方法、中身から見えるシステムバーの insets の意味と使い分け、中身がキーボードの高さを読む方法とキーボードが出ているときの器の動き、コード例が分かる。

**この文書は Android の公開面 (名前・署名・コード例・framework 固有の注意) だけを扱い、挙動の契約は core が正である。** 対応する契約は [レイアウトのルール](../../core/api/layout-semantics.md) で、属性の意味・既定値・優先順位・rect の決まり方はそちらを読む。

## 属性の型

| 用途 | 書く名前 |
|---|---|
| 静的メタ属性 (基準領域・余白・比率・覆い・外側タップ) | `DialogOptions` |
| 置き場所 (整列と移動量) | `DialogPlacement` |
| 基準領域の選択肢 | `DialogLayoutArea` (`WINDOW` / `VISIBLE_AREA` / `CURRENT_PAGE`) |
| 配置の選択肢 | `DialogAlignment` (`START` / `CENTER` / `END` / `FILL`) |
| 4 辺の余白 | `DialogEdgeInsets` (4 辺を個別に取るコンストラクタと全辺同値の `DialogEdgeInsets(all)`、`DialogEdgeInsets.ZERO`) |

`DialogOptions` / `DialogPlacement` / `DialogEdgeInsets` は `data class`、`DialogLayoutArea` / `DialogAlignment` は `enum class` である。`DialogOptions` と `DialogPlacement` はコンストラクタ引数にすべて既定値があり、`DialogEdgeInsets` は 4 辺を明示するか `DialogEdgeInsets(all)` / `DialogEdgeInsets.ZERO` を使う。数値は `Double` (論理単位 dp)。

### `DialogOptions` のプロパティ

| プロパティ | 型 |
|---|---|
| `layoutArea` | `DialogLayoutArea` |
| `dialogMargin` | `DialogEdgeInsets` |
| `proportionalWidth` / `proportionalHeight` | `Double` |
| `overlayColor` | `Int` (`@ColorInt` の ARGB 32bit) |
| `isCanceledOnTouchOutside` | `Boolean` |

### `DialogPlacement` のプロパティ

`horizontalAlignment` / `verticalAlignment` (`DialogAlignment`) と `offsetX` / `offsetY` (`Double`)。

## 従来 View 系での添付

中身になる `View` の拡張プロパティに設定する。設定しなかったほう (null) は供給なしとして扱う (優先順位は core が定める)。

読まれるのは、**factory が返した `View` 自身に設定した値だけ**である。器はその子の View を探さないので、`ViewGroup` の内側の View に設定した値は使われない。

| プロパティ | 型 |
|---|---|
| `ksDialogOptions` | `DialogOptions?` |
| `ksDialogPlacement` | `DialogPlacement?` |

拡張プロパティの名前が `ks` で始まるのは、OS の型 (`View`) に後から足す名前を他のライブラリや OS 自身のメンバーとぶつけないためである。OS の型への後付けではない Compose の添付 (`KsDialogAttributes`) と表示中のページの印 (`Modifier.markAsDialogCurrentPage()`) には、この小文字の接頭辞を付けない ([core/ADR-0045](../../../decisions/core/0045-ks-prefix-limited-to-view-attachments.md))。

```kotlin
// content は registry へ登録する中身の View (登録の書き方は Dialog 公開面)
val content = ConfirmContentView(context)
content.ksDialogOptions = DialogOptions(
    layoutArea = DialogLayoutArea.WINDOW,
    dialogMargin = DialogEdgeInsets(all = 16.0),
    proportionalWidth = 0.9,
    isCanceledOnTouchOutside = false,
)
content.ksDialogPlacement = DialogPlacement(verticalAlignment = DialogAlignment.END, offsetY = -24.0)
```

拡張プロパティの実体は View のタグなので、View を作った直後に設定しておけばよい。

## Compose での添付

中身の composable の冒頭で `KsDialogAttributes(options = ..., placement = ...)` を宣言する (引数はすべて省略可で、省略した引数は供給なしとして扱う)。

```kotlin
Dialog.instance.registry.registerCompose(ConfirmViewModel::class) { viewModel, notifier ->
    // notifier は結果 (completed / cancelled) を返す口 (Dialog 公開面)
    KsDialogAttributes(
        options = DialogOptions(proportionalWidth = 0.8),
        placement = DialogPlacement(verticalAlignment = DialogAlignment.END),
    )
    ConfirmContent(viewModel.message, notifier)
}
```

`KsDialogAttributes` は**初回の組み立てで通る位置に書く**。`LazyColumn` のような遅延評価されるスコープの中に書いた宣言は初回の組み立てで実行されず、その表示には効かない。ダイアログの中身以外で呼び出しても何も起こらない。

**1 つの中身では、同じ引数 (`options` / `placement` と、出入りの演出の `transition`) を渡す宣言を 1 か所だけに書く**。中身の composable とその内側の composable の両方で `options` を渡すように、同じ引数を 2 か所以上で渡したときにどちらが使われるかは規定していない (SwiftUI の「外側が勝つ」にあたる規則は無い)。

`KsDialogAttributes` は Compose 系の配布物 `jp.kamusoft:ksdialogs` (Gradle module `:ksdialogs`) に入っており、これを依存に追加した消費者だけが使える。

## show 引数での置き場所指定

`show(viewModel, placement = ...)` に `DialogPlacement` を渡すと、添付された置き場所をオブジェクトまるごと置換する。静的メタ属性を渡す引数は無い。

```kotlin
val result = Dialog.instance.show(
    ConfirmViewModel("削除しますか?"),
    placement = DialogPlacement(horizontalAlignment = DialogAlignment.FILL),
)
```

## 表示中のページの教え方

Android は表示中のページを探す既定の仕組みを持たない (「ページ」が OS の概念に無いため)。`DialogLayoutArea.CURRENT_PAGE` を選ぶときは、アプリが次のどちらかでページを教える。両方あれば上が優先され、上が候補を持たないときに下へ進む (条件は core の「基準領域」節)。どちらからも得られなければ `VISIBLE_AREA` と同じ結果になり、理由が警告ログ (タグ `KsDialogs`、`The current page could not be resolved, so the visible area is used instead.` で始まる文) に出る。

| 順 | 取得元 | 書く名前 | 配布物 |
|---|---|---|---|
| 1 | Compose の modifier | `Modifier.markAsDialogCurrentPage()` (`jp.kamusoft.ksdialogs.compose`) | `jp.kamusoft:ksdialogs` |
| 2 | 従来 View 向けの関数の登録 | `DialogCurrentPage.provider` (`(() -> View?)?`) | `jp.kamusoft:ksdialogs-core` |

基準になるのは、教えた composable / View の矩形と可視領域の共通部分である。iOS の safe area にあたるものは使わないので、バーを含む画面全体ではなく**バーの内側の枠** (中身の領域) を教える。

### Compose: `Modifier.markAsDialogCurrentPage()`

`Scaffold` を使う画面では、content 枠 (topBar / bottomBar の内側) に 1 回付ける。付けた composable は画面に載っている間だけ候補になり、画面遷移などで組み立てから外れると候補から外れる。

```kotlin
Scaffold(
    topBar = { TopAppBar(title = { Text("Orders") }) },
    bottomBar = { AppBottomNavigation() },
) { innerPadding ->
    OrdersScreen(
        modifier = Modifier
            .padding(innerPadding)
            .fillMaxSize()
            .markAsDialogCurrentPage(),   // バーの内側が基準になる
    )
}
```

候補が複数あるときの決め方 (入れ子は内側・それ以外は最後に画面に載ったもの) は core の「modifier の台帳」の規則に従う。`Crossfade` / `AnimatedContent` / Navigation Compose のフェード遷移では、切り替えの間は去る画面の印も台帳に残るため、その間に出したダイアログは去る画面を基準にし得る (iOS のような表示されていない印を外す判定は持たない。条件分岐でタブを切り替える画面では起きない。core の「まだ決めていないこと」)。

### 従来 View: `DialogCurrentPage.provider`

表示中のページの View を返す関数を一度登録する。`null` を代入すると登録を解除する。表示開始時点で登録されていた関数が、UI スレッドで、その表示の開始時と、表示中にウィンドウの寸法やシステムバーの幅が変わったときに呼ばれる (表示中に登録を差し替えても、そのダイアログには古い関数が使われ続ける)。

```kotlin
DialogCurrentPage.provider = {
    activity.findViewById<View>(R.id.page_container)   // バーの内側のページ領域
}
```

関数が `null` を返す・例外を投げる・返した View が次の小節のウィンドウに載っていない・返した View の矩形が空・ダイアログを出す Activity のメインウィンドウと重ならない、のいずれかなら、ページは得られなかった扱いになる。

### 候補になるウィンドウと座標の突き合わせ

候補にするのは、ダイアログを出す Activity が持つウィンドウ (メインウィンドウと、同じ Activity で出したモーダル・ダイアログのウィンドウ) に載った View / composable である。同じ Activity かは、各ウィンドウの根の View が持つ `WindowManager.LayoutParams.token` が Activity のものと同じかで判定する。KsDialogs 自身の器 (Dialog / Loading / Toast) のウィンドウは、同じ Activity に属していても除く (器のウィンドウを見分ける目印として、器が decor view に付けるタグ `ksdialogs_container_window` で判定する)。別の Activity のウィンドウと、親ウィンドウの token を持つ PopupWindow などのパネルは候補にならない。

器は Activity とは別のウィンドウ (`android.app.Dialog`) に載るため、ページと器は**画面座標を共通の原点**にして突き合わせる。View は `getLocationOnScreen` で、Compose の枠は `boundsInWindow()` に枠が載っているウィンドウの根の画面上の位置を足して画面座標にし、器の側は、器のウィンドウの中でダイアログを配置する View (内部の `DialogLayoutHost`) 自身の画面上の位置を引いて、その View の座標へ写す。ウィンドウごとに原点が違っても (モーダルのウィンドウ・マルチウィンドウ)、同じ場所を指す。

### 台帳の内部口 (`@KsDialogsInternalApi`)

Compose の modifier は `:ksdialogs` にあり、台帳の本体は `:ksdialogs-core` にある。Kotlin の `internal` はモジュールをまたげないため、台帳の出入り口 `DialogCurrentPageLedger` と印の型 `DialogCurrentPageMarker` は public だが、`@KsDialogsInternalApi` (`@RequiresOptIn(level = ERROR)`) が付いている。**アプリ向けの登録口ではなく**、オプトインしないまま使うとコンパイルエラーになる。予告なく変わるので、アプリは上の 2 つの登録口だけを使う。

## 中身から見えるシステムバーの insets

器 (Dialog・Loading・Toast の中身を載せて表示する、ライブラリのコンテナ) は画面全体を占める別のウィンドウで、届いた insets を消費も加工もせずに中身へ渡す。そのため中身が読むシステムバーの insets は、中身とバーの重なりではなく、**器のウィンドウ全体に対するバーの幅**である。どちらのバーとも重ならない中央の中身にも、上下のバーの幅がまるごと届く。例えば 1080 × 2400 px でバーの幅が上 132・下 63 の画面では、どこに置いた中身にも上 132・下 63 が届く。

- `View` の中身に届く `WindowInsets` と、Compose の中身が `WindowInsets.systemBars` で読む値は同じになる
- 基準領域・配置・`dialogMargin`・移動量では変わらない。余白や移動量で端から離しても、離した分は引かれない
- Activity を edge-to-edge にしているかどうかでは変わらない (器は自分のウィンドウを画面全体に広げる)

提示先の画面がバーを隠した状態でダイアログを出したときの値は、OS のバージョンで違う。

| OS | 隠れているバーの辺に届く幅 |
|---|---|
| Android 11 以上 | 0 |
| Android 10 以下 | バーが出ているときと同じ幅 (器のウィンドウが、バーの出入りで値の変わらないレイアウトを使うため) |

### iOS との違い

iOS の中身に届くのは重なりなので、両 OS で同じ見た目の中身を書くときは、OS ごとに扱いを変える。

| 中身 | 届く値 |
|---|---|
| Android (`View`・Compose とも) | ウィンドウ全体に対するバーの幅。置き場所によらない |
| iOS の UIView | 器とシステムの領域の重なり。重ならない辺は 0 |
| iOS の SwiftUI | 基準領域が `.window` で端に付けた軸 (比率を伴わない `.fill` を含む) だけ、器とシステムの領域の重なり。ほかは 0 |

iOS の条件は [iOS のレイアウト公開面](../../ios/api/layout-surface.md) の「SwiftUI の中身から見える安全領域」が持つ。

### 使い分け

insets の分だけ付けた余白は、中身の要求する大きさに入る。大きさを中身に合わせる軸では、器がその分だけ大きくなる (iOS の SwiftUI の中身は、器の大きさを変えずに内側で避ける)。バーに重ならない辺にも付けると、そこが余分な空きになるので、使う辺を置き場所に合わせて選ぶ。

`VISIBLE_AREA` (既定) と `CURRENT_PAGE` では、どの辺も使わない。器がバーの内側に置かれるので、付けると二重に空く (移動量でバーに重ねたときを除く)。

`WINDOW` では、水平と垂直の軸ごとに次の表で辺を選び、両軸の分を合わせる。

| その軸の配置 | 使う辺 |
|---|---|
| `START` / `END` | 付けた側の辺 (水平は左 / 右、垂直は上 / 下) |
| `FILL` (比率を伴わない) | その軸の両側の辺 |
| `CENTER`、比率を伴う `FILL` | なし (バーに重なる大きさにするときを除く) |

例えば右端から出す縦長のパネル (水平 `END`・垂直 `FILL`) では、右・上・下の 3 辺になる。

辺を絞る書き方は次のとおり。

- Compose: `WindowInsets.systemBars.only(...)` に辺を渡す。配置の `START` / `END` は書字方向によらず左 / 右なので、水平の辺は `WindowInsetsSides.Left` / `Right` で書く
- `View`: `setOnApplyWindowInsetsListener` で受け取った値のうち、使う辺だけを padding にする。`fitsSystemWindows` は 4 辺とも余白にするので、辺を絞れない

insets を使わない置き方の中身に、insets を自分で避ける部品を入れるときは、その動きを止める。`View` では `fitsSystemWindows` を外す。Material 3 の `Scaffold` や `TopAppBar` は、insets を受け取る引数 (`contentWindowInsets` / `windowInsets`) に `WindowInsets(0)` を渡す。

```kotlin
// 画面の下端に付ける中身 (SheetViewModel / SheetContent は利用側の型)。
// 地色は画面の端まで広げ、本文だけをバーの内側に置く
Dialog.instance.registry.registerCompose(SheetViewModel::class) { viewModel, notifier ->
    KsDialogAttributes(
        options = DialogOptions(layoutArea = DialogLayoutArea.WINDOW),
        placement = DialogPlacement(
            horizontalAlignment = DialogAlignment.FILL,
            verticalAlignment = DialogAlignment.END,
        ),
    )
    Box(
        Modifier
            .fillMaxWidth()
            .background(Color.White)
            .windowInsetsPadding(
                // 水平は FILL なので両側、垂直は END なので下だけ
                WindowInsets.systemBars.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom),
            ),
    ) {
        SheetContent(viewModel, notifier)
    }
}
```

## 中身から見えるキーボードの高さ

Dialog の中身は、androidx の insets でキーボードの高さを読める。Compose では `WindowInsets.ime` や `Modifier.imePadding()` を使い、`View` では `ViewCompat.setOnApplyWindowInsetsListener` で受け取った値から `WindowInsetsCompat.Type.ime()` の分を読む。値は**器のウィンドウの下端からの幅**で、中身の置き場所によらない。中央に置いた中身では、中身とキーボードの重なりより大きい値になる。

| 読み方 | Android 11 以上 | Android 10 以下 |
|---|---|---|
| androidx の insets (Compose・`ViewCompat`) | 届く | 届く (Android 7.0〜9 は同じコードが動くが、端末で確かめていない) |
| OS の `WindowInsets` を androidx を通さずに読む | 届く | 届かない (OS の insets にキーボードの種別が無い) |

Android 10 以下では、OS がキーボードに合わせてウィンドウをずらすとき (次の小節)、insets の値は変わらず、OS は中身に insets を配り直さない。そのため Dialog の器が、ウィンドウの見えている範囲が変わったときに insets をもう一度配るよう OS に求めている ([android/ADR-0002](../../../decisions/android/0002-redeliver-insets-for-keyboard-height.md))。Loading と Toast の器は配り直さない。MAUI と KMP から出した Dialog も同じ器を通るが、その中身に届く値は測っていない。

約束するのは、キーボードの出入りが落ち着いた後の値である。出入りの途中や、キーボードの出ている画面の上にダイアログを開いた直後には、途中の高さが一瞬届くことがある。

`DialogPlacement` は表示の初めに固定されるので、キーボードを見て置き場を変えることはできない。キーボードを避けるなら、中身の側で余白を足すか高さを縮める。中身が要求する大きさを変えると、大きさを中身に合わせる軸では、器の大きさと位置も変わる。

### キーボードが出ているときの器の動き

器のウィンドウは `softInputMode` を指定しない。フォーカスした入力欄がキーボードに隠れるとき、入力欄が見える位置まで OS がウィンドウごと上へずらす。ウィンドウの中での器の位置は変わらない。中身がキーボードを避け、同時に OS もウィンドウをずらすときの見え方は測っていない。

`ScrollView` や `RecyclerView` のように、OS がスクロールするコンテナと見なす `View` (`isScrollContainer` が true) が中身に表示されていると、OS はウィンドウをずらす代わりに insets の値を変える扱い (`adjustResize` 相当) を選ぶ。選ぶのは、ダイアログを開いたときと、開いた後に `View` の表示・非表示が切り替わったときである。Compose のスクロール (`verticalScroll` や `LazyColumn`) がこれに当たるかは確かめていない。この扱いになったときの器は次のとおり。

| OS | `adjustResize` 相当になったときの器 |
|---|---|
| Android 11 以上 | 動かない。ウィンドウもずれないので、低い位置の入力欄は隠れうる |
| Android 10 以下 | 可視領域か表示中のページを基準にした器は、キーボードの高さを除いた領域で置き直される (中央に置いた器が上へ動く)。ウィンドウ全体を基準にした器は動かず、低い位置の入力欄は隠れうる |

どちらの OS でも、中身に届くキーボードの高さはウィンドウの下端からの幅のままである。Android 10 以下で器が上へ動いたときに、中身がその高さの分をそのまま空けると、空きすぎる。

## framework 固有の注意

- **覆いの色は ARGB 32bit の `Int`** で渡す (`@ColorInt`)。既定は `0x66000000` (黒 40%)
- **可視領域はシステムバーを除外した領域**である。`DialogLayoutArea.VISIBLE_AREA` を選んだときに控除される insets はシステムバーなどが占める幅にあたる
- **数値の単位は dp**。器は dp で受け取った値を実 View の px へ変換して配置するため、`Double` の値をピクセルとして渡さない
- レイアウト計算は Android 側が実 View の rect として行う。中身の `View` に `LayoutParams` を設定しても、器が決めた外形 rect は変わらない

## 関連

- [レイアウトのルール](../../core/api/layout-semantics.md) — 属性の意味・既定値・優先順位・rect の決まり方 (契約の記述はこちら)
- [iOS のレイアウト公開面](../../ios/api/layout-surface.md) — iOS の中身から見える安全領域 (上の「iOS との違い」の相手側)
- [android/ADR-0002](../../../decisions/android/0002-redeliver-insets-for-keyboard-height.md) — 決定 (Android 10 以下では、ウィンドウのキーボードの扱いを変えず、insets の配り直しで中身へキーボードの高さを届ける)
- [core/ADR-0038](../../../decisions/core/0038-current-page-layout-area-via-registered-provider.md) — 決定 (表示中のページは器が探さず、登録された取得元から得る。Android は既定の探し方を持たない)
- [core/ADR-0045](../../../decisions/core/0045-ks-prefix-limited-to-view-attachments.md) — 決定 (接頭辞 `ks` は OS の View 型に後付けする属性とその SwiftUI の対に限る)
- [Android の Dialog 公開面](dialog-surface.md) — 登録・表示・結果の受け取りの公開面
- [Android のトランジション公開面](transition-surface.md) — 出入りの演出の添付面とフックの型
