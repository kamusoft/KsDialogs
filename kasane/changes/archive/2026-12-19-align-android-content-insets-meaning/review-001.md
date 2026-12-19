# レビュー結果: align-android-content-insets-meaning (1 回目)

**日付**: 2026-12-19
**判定**: CHANGES_REQUESTED

## サマリー

中心の主張 (中身にはウィンドウ全体に対するバーの幅が、置き場所によらず届く) は、コードと実測の両方に合っている。足したテストは「重なり」を渡す作りと見分けがつき、core・kmp の段落と iOS 側の記述にも矛盾は無い。
直してほしいのは 2 件。「バーを隠すと幅が 0 になる」は API 36 でしか測っておらず、API 29 以下では逆の値になる作りに読める。使い分けの表には、片方の軸だけを `FILL` にする置き方の行が無く、表のとおりに書くと中身がバーの下に入る。

## 照合した規約

- handbook `cross/comment-policy.md` (always)
- handbook `cross/test-execution.md` (テストの実行と報告、位置と大きさを指定する instrumented テスト)
- handbook `cross/ci-flaky-test-policy.md` (`android/**/src/androidTest/**` の状態遷移の観測)
- lessons `code-review.md` (L-001・L-002)
- 決定: cross/ADR-0014、ios/ADR-0002、core/ADR-0040

ロードしたスキル: ksn-review のみ (追加の解決結果は無し)
相手の拠り所: 節なし

## 確認した観点

### テストの実行 (API 36 のエミュレータ 1 台、HEAD から組んだ APK、各 1 回)

| クラス | 結果 |
|---|---|
| `DialogPresentedWindowTests` | OK (4 tests) |
| `ComposeDialogWindowInsetsTests` | OK (1 test) |

`scripts/` の lint 8 本も流し、違反なし。

### 全件実行表との突き合わせ (L-002)

handbook の 7 行のうち、`evidence/test-run-summary.md` で実行済みなのは android/ (instrumented) だけである (API 36 は全件 441 件、API 29 は 2 クラス)。ios/・android/ (JVM)・kmp/・maui/・maui/android/native/・maui/macios/native/ の 6 行と API 29 の全件は「実行していない」と理由つきで書かれている。全件成功とは主張していないので指摘にしない。統合確認で回す必要がある。

### 文書の主張とコード・実測の突き合わせ

| 主張 | 結果 |
|---|---|
| 器は insets を消費も加工もしない | 合う。`DialogLayoutHost`・`DialogContentHolder`・`DialogComposeContentView` に insets を扱う上書きが無い。3 つの器とも同じウィンドウの調整を通る |
| `View` と Compose で同じ値、置き場所によらない | 合う (実測の表、足したテスト) |
| `dialogMargin`・移動量で変わらない | 合う。`dialogMargin` は実測あり。移動量は未実測だが、位置の計算にしか使われない |
| Activity の edge-to-edge によらない | 合う (API 29 で 2 通り実測) |
| バーを隠すとその辺が 0 になる | **API 30 以上だけ裏付けがある** (指摘 1) |
| 余白の分だけ器が大きくなる | 合う (View・Compose とも実測) |
| iOS の UIView / SwiftUI の条件 | `kasane/concepts/ios/api/layout-surface.md` と ios/ADR-0002 に合う (書き方の補足は指摘 4) |
| コード例 | API 29 の実測と合う。`WindowInsets(0)` と modifier の順も正しい |

### そのほか

- 合意スコープ: 本体のコードは変えていない。キーボードの insets に触れていない。無断の逸脱なし
- core に platform 固有の識別子が無い (cross/ADR-0014)。OS 名の散文だけで、条件は各公開面へリンクしている
- 足したテスト: 同じ振る舞いを確かめる既存のテストは無い。待ちは `InstrumentedStateSettling` と `StateHistory`、View の状態の読みは UI スレッド、寸法は画面から計算していて、規約に合う。差し引く処理を入れると足した 2 件だけが落ちる記録があり、判別力もある (L-001)
- コメント: 禁止参照・履歴の記述なし。単独で読める
- 入力検証・認証・機密情報: 該当なし

## 指摘事項

### 1. [🟡 Minor・優先度高] 「バーを隠すと幅は 0」が API 29 以下で成り立たない見込み

**該当箇所**: `kasane/concepts/android/api/layout-surface.md:160`、根拠は `evidence/insets-probe.md:29`

**問題点**: 条件なしで「その辺の幅は 0 になる」と書いているが、実測は API 36 の 1 通りだけである。このライブラリの minSdk は 24 で、Android 11 未満は別の経路を通る。

- 器は `systemUiVisibility` を写すときに `SYSTEM_UI_FLAG_LAYOUT_STABLE`・`LAYOUT_FULLSCREEN`・`LAYOUT_HIDE_NAVIGATION` を必ず足す (`DialogWindowSystemBars.kt` の `CONTENT_UNDER_SYSTEM_BARS`)
- `View.SYSTEM_UI_FLAG_LAYOUT_STABLE` の公式の説明では、この組み合わせのとき、バーを隠しても中身に届く insets は変わらない。つまり 0 ではなく、バーが出ているときの幅が届く見込みである
- 既存の `PB_SB_04` (API 29) が 0 を確かめているのは提示先のウィンドウで、器の側はフラグしか見ていない。反証にならない

これはコードと公式の説明からの読みで、今回使える端末が API 36 だけのため実測していない。

あわせて、バーの状態の引き継ぎは表示した時点の 1 回だけである (`PB_SB_06`)。「隠しているとき」では、表示中に隠した場合も 0 になると読める。

**推奨修正**: API 29 で、提示先が旧来のフラグでバーを隠した画面の `View` と Compose の値を 1 回ずつ測り、結果のとおりに書く。バーを隠した状態では 2 つの値が食い違う可能性もあるので、両方を測る (食い違えば 1 つ目の箇条書きにも条件が要る)。測れないなら「Android 11 以上では」と範囲を限る。どちらの場合も「ダイアログを出した時点で」を足す。機構が違えば結果も変わる確認で、読みが正しければ 0 以外、誤りなら 0 になる。

### 2. [🟡 Minor・優先度高] 使い分けの表に、片方の軸だけ `FILL` の置き方が無い

**該当箇所**: `kasane/concepts/android/api/layout-surface.md:182`、`:183`

**問題点**: `WINDOW` の行は「中央」「片側の端」「両軸 `FILL`」の 3 つしかない。横から出すパネル (水平 `END`・垂直 `FILL`) は「片側の端」に当たり、「付けた端のバーの分だけ使う」に従うと、縦向きでは上下の余白が付かない。実際には器が画面の上端から下端まで届くので (`evidence/insets-probe.md:20`)、中身がステータスバーとナビゲーションバーの下に入る。水平が中央で垂直が `FILL` の置き方は、どの行にも当たらない。

「片側の端」の例の `navigationBars` は 4 辺の値を持つ。横向きでナビゲーションバーが横に出る端末では、水平が中央の下端の中身にも横の余白が付く。

**推奨修正**: 表を「器が画面のどの辺に届くか」で書き直す。`START` / `END` はその辺、`FILL` (比率なし) はその軸の両辺、中央は無し、とし、軸ごとに選んで合わせる。辺を絞る書き方として `WindowInsets.systemBars.only(WindowInsetsSides.Bottom)` のような例を 1 つ添える。

### 3. [🔵 Suggestion] `View` の中身で辺を選ぶ書き方が無い

**該当箇所**: `kasane/concepts/android/api/layout-surface.md:176`〜`:185`

**問題点**: 「使う辺を選ぶ」の具体的な書き方が Compose の名前だけで、`View` については「`fitsSystemWindows` を付けない」しか無い。`fitsSystemWindows` は 4 辺とも余白にするので、下端に付けた `View` の中身に使うと上にも空きが出る (実測の「+132 +63」と同じ形)。

**推奨修正**: `View` で一部の辺だけ使うときは、insets のリスナーで該当する辺だけを padding にする、と 1 文足す。

### 4. [🔵 Suggestion] iOS の行の「端に付けた軸」に `FILL` が入ることが読み取れない

**該当箇所**: `kasane/concepts/android/api/layout-surface.md:170`

**問題点**: iOS の文書は比率を伴わない `.fill` も「端」に含める。この文書の使い分けの表は `START` / `END` を「端」、`FILL` を別の行にしているので、Android の読者は「`.fill` では 0」と読み違える。

**推奨修正**: 「端に付けた軸 (比率を伴わない `.fill` を含む)」とする。

## アクションプラン

1. 指摘 1: API 29 で実測して書き直すか、範囲を Android 11 以上に限る
2. 指摘 2: 使い分けの表を、器が届く辺で選ぶ形に直す
3. 指摘 3・4: 同じ節を直すついでに文を足す (任意)
