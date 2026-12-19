#!/usr/bin/env python3
"""コメントを除いたコードが、指定したコミットから 1 文字も変わっていないことを確かめる。

使い方: python3 comment-only-diff-check.py <比べる元のコミット>   (リポジトリのルートで実行する)
kasane/ の外で変わったファイルごとに、public-doc-adr-scan.py の字句分けでコメントを除き、空白だけの行を捨てて比べる。
文字列の中身は別に取り出して比べる。公開でない宣言の doc コメントと通常のコメントが変わっていないことも、
変わった行がすべて公開メンバーの doc コメントの行であることで確かめる。
"""
import importlib.util
import os
import re
import subprocess
import sys

spec = importlib.util.spec_from_file_location("scan", os.path.join(os.path.dirname(__file__), "public-doc-adr-scan.py"))
scan = importlib.util.module_from_spec(spec)
spec.loader.exec_module(scan)


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def code(text):
    """コメントの行 (///・//・/** */ の行) を除いた残りの行。行の途中の // は残るので、変わっていれば検出される。"""
    out, block = [], False
    for line in text.split("\n"):
        s = line.strip()
        if block:
            block = "*/" not in s
            assert block or s.endswith("*/"), line
            continue
        if s.startswith("/*"):
            block = "*/" not in s
            continue
        if s and not s.startswith("///"):
            out.append(line)
    return out


base = sys.argv[1]
files = [f for f in git("diff", "--name-only", base).split("\n") if f and not f.startswith("kasane/")]
bad = 0
for f in files:
    old, new, lang = git("show", f"{base}:{f}"), open(f, encoding="utf-8").read(), f.rsplit(".", 1)[1]
    if code(old) != code(new):
        bad += 1
        print("コードか通常のコメントが変わっている:", f)
    partials = {}
    if lang == "cs":
        for t in (open(x, encoding="utf-8-sig").read() for x in git("ls-files", "maui/KsDialogs.Maui").split("\n") if x.endswith(".cs")):
            for m in re.finditer(r"^\s*([\w ]*)\bpartial\s+(?:class|struct|interface|record)\s+(\w+)", t, re.M):
                partials[m.group(2)] = partials.get(m.group(2), False) or "public" in m.group(1)
    private = [[s for _, s in d] for t in (old, new) for d in [[x for _, pub, _, doc in scan.scan(t, lang, partials) if not pub for x in doc]]]
    if private[0] != private[1]:
        bad += 1
        print("公開でない宣言の doc コメントが変わっている:", f)
print(f"変わったファイル {len(files)} / 違反 {bad}")
sys.exit(1 if bad else 0)
