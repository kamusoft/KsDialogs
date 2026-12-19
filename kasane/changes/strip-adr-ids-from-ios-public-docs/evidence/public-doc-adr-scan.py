#!/usr/bin/env python3
"""公開メンバーの doc コメントに残る ADR ID を列挙する。

使い方: python3 public-doc-adr-scan.py [--all] [--count]   (リポジトリのルートで実行する)
  既定     公開メンバーの doc コメントで ADR ID を含む行を出す
  --all    公開でない宣言の doc コメントも、判定した可視性つきで出す
  --count  ルートごとの件数 (宣言の数 / 行の数) だけを出す

判定: ソースを先頭から字句に分け (文字列と通常のコメントは読み飛ばす)、doc コメントの直後の宣言の修飾子と、
それを囲む型・拡張の可視性の両方が公開のときだけ公開メンバーとする。
  Swift   public / open。public extension の中と public protocol の要件・enum の case は親を引き継ぐ
  Kotlin  既定が public。internal / private を除く。protected は継承できる型の中だけ公開。注釈は可視性に使わない
  C#      public / protected / protected internal。interface と enum のメンバーは親を引き継ぐ。
          partial の型は、どれか 1 つの宣言に付いた修飾子を型の可視性とする
関数・プロパティの本体の中の宣言はローカルなので対象外。
"""
import re
import subprocess
import sys

ROOTS = [
    ("iOS", "ios/Sources/KsDialogs", r"\.swift$"),
    ("Android core", "android/ksdialogs-core/src/main", r"\.kt$"),
    ("Android Compose", "android/ksdialogs/src/main", r"\.kt$"),
    ("KMP", "kmp/ksdialogs-kmp/src", r"^(?!.*Test/).*\.kt$"),
    ("MAUI", "maui/KsDialogs.Maui", r"\.cs$"),
    ("MAUI 橋渡し Android", "maui/android/native", r"^(?!.*/src/(test|androidTest)/).*\.kt$"),
    ("MAUI 橋渡し iOS", "maui/macios/native/KsDialogsMauiBridge", r"\.swift$"),
]
ADR = re.compile(r"ADR-\d{4}")
TYPE_KW = {
    "swift": r"\b(class|struct|enum|protocol|extension|actor)\b(?!\s+(func|var|let|subscript)\b)",
    "kt": r"\b(class|interface|object)\b",
    "cs": r"\b(class|struct|interface|enum|record|namespace)\b",
}


def tokenize(text, lang):
    """(種別, 開始行, 文字列) を返す。種別は doc / code。code は 1 文字ずつで、文字列は " に縮める。"""
    i, line, n = 0, 1, len(text)
    while i < n:
        two, three = text[i:i + 2], text[i:i + 3]
        if two == "//":
            j = text.find("\n", i)
            j = n if j < 0 else j
            if three == "///" and lang != "kt":
                yield "doc", line, text[i:j]
            i = j
            continue
        if two == "/*":
            depth, j = 1, i + 2
            while j < n and depth:
                if text[j:j + 2] == "*/":
                    depth, j = depth - 1, j + 2
                elif text[j:j + 2] == "/*" and lang != "cs":
                    depth, j = depth + 1, j + 2
                else:
                    j += 1
            body = text[i:j]
            if three == "/**" and len(body) > 4:
                for k, part in enumerate(body.split("\n")):
                    yield "doc", line + k, part
            line += body.count("\n")
            i = j
            continue
        if three == '"""':
            j = text.find('"""', i + 3)
            j = n if j < 0 else j + 3
            line += text.count("\n", i, j)
            yield "code", line, '"'
            i = j
            continue
        if text[i] == '"':
            verbatim = lang == "cs" and text[max(0, i - 2):i].count("@") > 0
            j, depth = i + 1, 0
            while j < n and (depth or text[j] != '"'):
                if lang == "swift" and text[j:j + 2] == "\\(" or lang == "kt" and text[j:j + 2] == "${":
                    depth, j = depth + 1, j + 2
                    continue
                if depth and text[j] in "({":
                    depth += 1
                elif depth and text[j] in ")}":
                    depth -= 1
                elif text[j] == "\\" and not verbatim:
                    j += 1
                j += 1
            line += text.count("\n", i, j)
            yield "code", line, '"'
            i = j + 1
            continue
        if text[i] == "'" and lang != "swift":
            m = re.match(r"'(\\.[^']*|[^'\\])'", text[i:])
            if m:
                i += m.end()
                continue
        if text[i] == "#" and (lang == "cs" or re.match(r"#(if|else|elseif|endif)\b", text[i:])) and not text[text.rfind("\n", 0, i) + 1:i].strip():
            j = text.find("\n", i)
            i = n if j < 0 else j
            continue
        yield "code", line, text[i]
        if text[i] == "\n":
            line += 1
        i += 1


def clean(head):
    """属性・注釈・引数の括弧の中身を除いた宣言の頭を返す。"""
    prev = None
    while prev != head:
        prev = head
        head = re.sub(r"\([^()]*\)|\[[^\[\]]*\]", " ", head)
    head = re.sub(r"@[\w.:]+", " ", head)
    return " ".join(head.split())


def visible(head, lang, scope, partials):
    """宣言の頭と囲む範囲から公開かどうかを返す。"""
    if not scope["public"] or scope["kind"] == "body":
        return False
    raw = " " + head + " "
    h = clean(re.split(r"(?<![=<>!])=(?!=)", head)[0]) if lang != "cs" else clean(head)
    mods = re.split(TYPE_KW[lang] + r"|\b(func|var|let|val|fun|init|constructor|subscript|case|typealias)\b", h)[0]
    words = set(re.findall(r"\w+", mods if mods.strip() or lang != "cs" else h))
    if lang == "swift":
        if words & {"private", "fileprivate", "internal", "package"}:
            return bool(re.search(r"\b(public|open)\b", re.sub(r"\b\w+\s*\(set\)", "", raw)))
        if words & {"public", "open"}:
            return True
        return scope["inherit"]
    if lang == "kt":
        if words & {"private", "internal"}:
            return False
        if "protected" in words:
            return scope["open"]
        return True
    words = set(re.findall(r"\w+", re.split(r"[{=;(]", h)[0]))
    if "private" in words:
        return False
    if "public" in words:
        return True
    if "protected" in words:
        return scope["open"]
    m = re.search(TYPE_KW["cs"] + r"\s+(?:class\s+|struct\s+)?(\w+)", h)
    if m and partials.get(m.group(2)):
        return True
    return scope["inherit"]


def scan(text, lang, partials):
    """(宣言の行, 公開か, 宣言の頭, [(行, 文)]) を doc コメントごとに返す。"""
    top = {"public": True, "kind": "type", "inherit": False, "open": False}
    stack, doc, head, parens, out = [top], [], "", 0, []
    pending = None

    def flush():
        nonlocal pending
        if pending and head.strip():
            own = visible(head, lang, stack[-1], partials)
            out.append((pending[0][0], own, " ".join(head.split())[:110], pending))
            pending = None

    tokens = list(tokenize(text, lang)) + [("code", 0, "\n")]
    for idx, (kind, line, s) in enumerate(tokens):
        if kind == "doc":
            # 主コンストラクタの引数に付いた doc は、そこまでの頭を捨てずに引数ごとに判定する
            if parens and lang == "kt":
                doc.append((line, s))
                continue
            if head.strip():
                flush()
                head = ""
            if pending and pending[-1][0] + 1 < line and not head.strip():
                pending = None
            pending = (pending or []) + [(line, s)]
            continue
        if doc and not s.isspace():
            rest, d, k = "", 0, idx
            while k < len(tokens):
                t = tokens[k][2] if tokens[k][0] == "code" else " "
                if d == 0 and t in ",)":
                    break
                d += (t in "(<[") - (t in ")>]")
                rest += t
                k += 1
            scope = dict(stack[-1], public=stack[-1]["public"] and visible(head, lang, stack[-1], partials))
            out.append((doc[0][0], bool(re.search(r"\b(val|var)\b", rest)) and visible(rest, lang, scope, partials),
                        " ".join(rest.split())[:110], doc))
            doc = []
        if s in "([":
            parens += 1
        elif s in ")]":
            parens -= 1
        if s == "{" and not parens:
            is_type = re.search(TYPE_KW[lang], clean(head)) and not re.search(r"\b(func|fun|get|set|init)\b", clean(head))
            if lang == "cs" and re.search(r"\bnamespace\b", head):
                new = dict(top)
            elif is_type:
                h = clean(head)
                pub = visible(head, lang, stack[-1], partials)
                inherit = bool(re.search(r"\b(protocol|interface|enum)\b", h)) or (
                    lang == "swift" and bool(re.search(r"\bpublic\s+extension\b", h)))
                if lang == "swift" and re.search(r"\bextension\b", h):
                    pub = stack[-1]["public"]
                new = {"public": pub, "kind": "type", "inherit": inherit,
                       "enum": lang != "swift" and bool(re.search(r"\benum\b", h)),
                       "open": (lang == "kt" and bool(re.search(r"\b(open|abstract|sealed)\b", h)))
                       or (lang == "cs" and not re.search(r"\b(sealed|static|struct)\b", h))}
            else:
                new = {"public": False, "kind": "body", "inherit": False, "open": False}
            flush()
            stack.append(new)
            head = ""
            continue
        if s == "}" and not parens:
            flush()
            if len(stack) > 1:
                stack.pop()
            head = ""
            continue
        if not parens and (s == ";" or s == "," and stack[-1].get("enum")
                           or s == "\n" and lang != "cs" and complete(head, lang, tokens, idx)):
            if s == ";" and lang == "cs" and re.search(r"\bnamespace\b", head):
                pending = None
            flush()
            head = ""
            continue
        head += s
    flush()
    return out


def complete(head, lang, tokens, idx):
    """改行で宣言が終わったか (次の行に本体・戻り値・継承の続きが無いか) を返す。"""
    h = clean(head)
    words = set(h.split())
    kw = {"func", "var", "let", "val", "fun", "class", "struct", "enum", "protocol", "extension", "interface",
          "object", "init", "case", "typealias", "subscript", "constructor", "actor", "associatedtype"}
    if not h or not (words & kw or re.search(r"\b(init|constructor|subscript)\b", h) or lang == "kt" and re.match(r"^[A-Z_]\w*$", h)):
        return False
    if re.search(r"[=:,.(&|+\-<]$|->$|\bwhere$", h):
        return False
    k = idx
    while k < len(tokens) and (tokens[k][0] == "code" and tokens[k][2].isspace()):
        k += 1
    nxt = "".join(t[2] for t in tokens[k:k + 8] if t[0] == "code")
    return not re.match(r"\{|->|:|where\b|\.|\?|=|async|throws", nxt)


def main():
    show_all, count = "--all" in sys.argv, "--count" in sys.argv
    total = [0, 0]
    for name, root, pattern in ROOTS:
        files = [f for f in subprocess.run(["git", "ls-files", root], capture_output=True, text=True, check=True)
                 .stdout.split("\n") if f and re.search(pattern, f)]
        lang = files[0].rsplit(".", 1)[1]
        texts = {f: open(f, encoding="utf-8-sig").read() for f in files}
        partials = {}
        if lang == "cs":
            for t in texts.values():
                for m in re.finditer(r"^\s*([\w ]*)\bpartial\s+(?:class|struct|interface|record)\s+(\w+)", t, re.M):
                    partials[m.group(2)] = partials.get(m.group(2), False) or "public" in m.group(1)
        decls = lines = docs = 0
        for f in files:
            for start, pub, head, doc in scan(texts[f], lang, partials):
                hit = [(n, s) for n, s in doc if ADR.search(s)]
                docs += pub
                if not hit or not (pub or show_all):
                    continue
                if pub:
                    decls, lines = decls + 1, lines + len(hit)
                if not count:
                    for n, s in hit:
                        print(f"{f}:{n}: {'公開' if pub else '非公開'} [{head}] {s.strip()}")
        total = [total[0] + decls, total[1] + lines]
        print(f"## {name} ({root}): ADR ID を含む公開 doc コメント {decls} 宣言 / {lines} 行 (公開 doc コメントの総数 {docs})")
    print(f"## 合計: {total[0]} 宣言 / {total[1]} 行")
    return 1 if total[1] else 0


if __name__ == "__main__":
    sys.exit(main())
