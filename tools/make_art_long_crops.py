"""자기 전에 심는 작물 임시 그림: 와사비, 아스파라거스 (인삼은 코덱스 그림 그대로).
실행: python3 tools/make_art_long_crops.py  (make_art_lv20.py 와 같은 도우미를 써요. ChatGPT 그림이 오면 같은 이름으로 바꿔요)
"""
import ast
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
_src = (ROOT / "tools" / "make_art.py").read_text(encoding="utf-8")
_tree = ast.parse(_src)
_fns = ("rgba", "lerp", "mound", "leaf", "stage0", "stage1", "stage2", "dish", "iso_box")
_keep = [n for n in _tree.body if isinstance(n, (ast.Import, ast.ImportFrom, ast.ClassDef))
         or (isinstance(n, ast.FunctionDef) and n.name in _fns)
         or (isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets))]
ns = {"__file__": str(ROOT / "tools" / "make_art.py")}
exec(compile(ast.Module(body=_keep, type_ignores=[]), "make_art_helpers", "exec"), ns)
Canvas1, rgba, OUT = ns["Canvas"], ns["rgba"], ns["OUT"]
leaf, mound, stage0, stage1, stage2 = ns["leaf"], ns["mound"], ns["stage0"], ns["stage1"], ns["stage2"]
LEAF, LEAF_D = rgba("#8fdc5a"), rgba("#4fa83a")
ns["LEAF"], ns["LEAF_D"] = LEAF, LEAF_D


def Canvas2(w, h):
    cv = Canvas1(w, h)
    cv.x2 = True
    return cv


def wasabi(c):
    c.shadow(48, 86, 30, 6); mound(c)
    # 굵은 초록 뿌리줄기 + 동그란 큰 잎
    c.rrect((40, 54, 56, 88), 7, rgba("#9ed870"), rgba("#5a9a3a"), width=2)
    for x, y in ((28, 34), (68, 34), (48, 22)):
        c.line([(48, 56), (x, y + 8)], LEAF_D, 3)
        c.ellipse((x - 14, y - 12, x + 14, y + 12), LEAF, LEAF_D)


def asparagus(c):
    c.shadow(48, 86, 26, 6); mound(c)
    for x, top in ((34, 26), (48, 16), (62, 28), (41, 38), (56, 40)):
        c.line([(x, 82), (x, top + 8)], rgba("#4fa83a"), 7)
        c.ellipse((x - 5, top, x + 5, top + 14), rgba("#7cc650"), rgba("#3f7a2a"))


for name, ripe in (("wasabi", wasabi), ("asparagus", asparagus)):
    sheet = Image.new("RGBA", (96 * 4, 96), (0, 0, 0, 0))
    for i, fn in enumerate((stage0, stage1, stage2, ripe)):
        c = Canvas1(96, 96)
        fn(c)
        sheet.paste(c.final(), (i * 96, 0))
    sheet.save(OUT / f"crop_{name}.png")
    c = Canvas2(96, 96)
    ripe(c)
    c.final().save(OUT / f"item_{name}.png")
print("ok")
