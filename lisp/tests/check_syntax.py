"""فحص ساكن فقط: توازن الأقواس وعلامات النص. لا يغني عن الاختبار داخل AutoCAD."""
from pathlib import Path
s = (Path(__file__).resolve().parents[1] / "mvassist.lsp").read_text(encoding="utf-8-sig")
depth = i = 0; in_str = False
while i < len(s):
    c = s[i]
    if in_str:
        if c == "\\": i += 1
        elif c == '"': in_str = False
    elif c == '"': in_str = True
    elif c == ";":
        i = s.find("\n", i)
        if i < 0: break
    elif c == "(": depth += 1
    elif c == ")":
        depth -= 1
        assert depth >= 0, f"extra ) at line {s[:i].count(chr(10)) + 1}"
    i += 1
assert depth == 0 and not in_str, f"unbalanced: depth={depth}"
for n in ("GetVisibilityProperty", "SmartViewSwitch", "AutoViewByLayer", "BatchInsertBlocks", "c:MVASSIST"):
    assert f"(defun {n} " in s, n
print("OK: syntax balance and 5 functions present")
