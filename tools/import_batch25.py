"""25차 그림(art_src/codex/batch25): 연못 낚시 물고기 12종, 꽝(조개 투자 증서), 물고기 요리 4개, 낚시하는 해달 4컷.
실행: python3 tools/import_batch25.py
"""
import ast
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
_src = (ROOT / "tools" / "import_codex_art.py").read_text(encoding="utf-8")
_tree = ast.parse(_src)
_keep = [n for n in _tree.body if isinstance(n, (ast.Import, ast.ImportFrom, ast.FunctionDef))
         or (isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets))]
_ns = {"__file__": str(ROOT / "tools" / "import_codex_art.py")}
exec(compile(ast.Module(body=_keep, type_ignores=[]), "import_codex_art_helpers", "exec"), _ns)
fit_square, otter_sheet = _ns["fit_square"], _ns["otter_sheet"]
SRC = ROOT / "art_src" / "codex" / "batch25"
OUT = ROOT / "assets" / "art"

ITEMS = ["crucian", "minnow", "snail", "loach", "crayfish", "smelt", "carp", "catfish", "trout", "mandarin", "eel", "golden_carp",
         "shell_bond", "grilled_fish", "catfish_stew", "grilled_eel", "smelt_fry"]

for name in ITEMS:
    im = Image.open(SRC / f"item_{name}.png").convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 0 if v < 24 else v))
    part = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    fit_square(part, 256, fill=0.92).save(OUT / f"item_{name}.png")
    print("item_" + name)

# 낚시하는 해달 (기다림, 졸기, 입질, 당기기). 다른 해달 동작과 같은 크기와 발 위치
otter_sheet("batch25/otter_fish_front.png", "otter_fish_front.png", 4)

# 다른 해달 그림처럼 발밑 그림자를 깔아요
from PIL import ImageDraw
sh = Image.open(OUT / "otter_fish_front.png")
out = Image.new("RGBA", sh.size, (0, 0, 0, 0))
d = ImageDraw.Draw(out)
for i in range(4):
    d.ellipse([i * 320 + 86, 279, i * 320 + 236, 299], fill=(46, 37, 20, 235))
out.alpha_composite(sh)
out.save(OUT / "otter_fish_front.png")
