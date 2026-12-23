"""Sinh 16 file strings.xml từ tool/strings_src.txt (key|vi|en).

vi và en dịch thật; các locale còn lại là bản sao tiếng Anh cho tới khi được dịch.
"""
import os
from xml.sax.saxutils import escape

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
LOCALES = ["", "-vi", "-ko", "-ja", "-zh-rCN", "-zh-rTW", "-id", "-fr", "-de", "-es", "-pt", "-it", "-ru", "-tr", "-ar", "-fa"]

rows = []
with open(os.path.join(ROOT, "tool", "strings_src.txt"), encoding="utf8") as f:
    for line in f:
        if line.strip():
            rows.append(line.rstrip("\n").split("|"))
keys = [r[0] for r in rows]
assert len(keys) == len(set(keys)), "duplicate key: %s" % sorted({k for k in keys if keys.count(k) > 1})

for suffix in LOCALES:
    col = 1 if suffix == "-vi" else 2
    folder = os.path.join(ROOT, "lib", "xml_strings", "values" + suffix)
    os.makedirs(folder, exist_ok=True)
    body = "".join(f'    <string name="{r[0]}">{escape(r[col])}</string>\n' for r in rows)
    with open(os.path.join(folder, "strings.xml"), "w", encoding="utf8", newline="\n") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n' + body + "</resources>\n")
print(len(rows), "keys")
