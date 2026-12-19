---
scope: impl
kind: pain
severity: normal
count: 1
first-seen: 2026-12-19
last-seen: 2026-12-19
evidence:
  - align-android-content-insets-meaning (提示先がバーを隠した状態で中身に届く insets を API 36 だけで測り、「その辺の幅は 0 になる」と条件なしで concepts に書いた。review-001 の指摘 1 で API 29 を測り直すと、バーが出ているときの幅のまま届いた)
---

## ルール文

OS のバージョンで処理が分かれるコード (`Build.VERSION.SDK_INT` や `#available` の分岐) の動きや値を長命層の文書に書くときは、分岐の側ごとに少なくとも 1 つのバージョンで測り (Android は API 29 と、新しい側のバージョン)、結果が違えばバージョンで分けて書く。測れない側があるなら、文書の記述を測った側の範囲に限る。守れたかは、change の evidence に分岐の側ごとの実測の行があるか、文書の記述にバージョンの範囲が書かれていることから判定する。

## 経緯

- 2026-12-19 align-android-content-insets-meaning: 器のウィンドウは Android 11 未満だけ `SYSTEM_UI_FLAG_LAYOUT_STABLE` を足すので、バーを隠したときの値が新旧で逆になる。分岐は同じファイルに見えていたが、置き場所ごとの値は両方の API で測り、バーを隠した場合だけ 1 つの API で済ませていた。近縁: [[compat-claim-scope-must-match-evidence]] (process L-002。互換の主張の範囲を、実証した範囲に限る)
