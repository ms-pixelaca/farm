"""26차 그림(art_src/codex/batch26): 바다 물고기 6종(망둥어, 바지락, 꽃게, 고등어, 전어, 참돔)과 바다 요리 2개. 숭어·도다리·문어는 아직 임시 그림.
실행: python3 tools/import_batch26.py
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
SRC = ROOT / "art_src" / "codex" / "batch26"
OUT = ROOT / "assets" / "art"

ITEMS = ["goby", "clam", "crab", "mackerel", "shad", "red_seabream", "grilled_mackerel", "crab_stew"]

for name in ITEMS:
    im = Image.open(SRC / f"item_{name}.png").convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 0 if v < 40 else v))
    part = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    fit_square(part, 256, fill=0.92).save(OUT / f"item_{name}.png")
    print("item_" + name)

