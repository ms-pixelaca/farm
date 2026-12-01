"""23차 그림(art_src/codex/batch23): 와사비, 아스파라거스 (밭 4단계 + 가방 그림).
실행: python3 tools/import_batch23.py
"""
import ast
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
_src = (ROOT / "tools" / "import_codex_art.py").read_text(encoding="utf-8")
_tree = ast.parse(_src)
_keep = [n for n in _tree.body if isinstance(n, (ast.Import, ast.ImportFrom, ast.FunctionDef))
         or (isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets))]
_ns = {"__file__": str(ROOT / "tools" / "import_codex_art.py")}
exec(compile(ast.Module(body=_keep, type_ignores=[]), "import_codex_art_helpers", "exec"), _ns)
split_frames, place, solid_bbox, fit_square = _ns["split_frames"], _ns["place"], _ns["solid_bbox"], _ns["fit_square"]
SRC = ROOT / "art_src" / "codex" / "batch23"
OUT = ROOT / "assets" / "art"


def load(name, cut=40):
    im = Image.open(SRC / name).convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 0 if v < cut else v))
    return im


def tight(p, thr=40):
    return p.crop(p.getchannel("A").point(lambda v: 255 if v > thr else 0).getbbox())


def parts_of(im, count):
    return [tight(im.crop((x0, 0, x1, im.size[1]))) for x0, x1 in split_frames(im, count)]


def rows_of(im, count):
    """빈 가로줄로 줄을 나눠요."""
    a = im.getchannel("A").point(lambda v: 255 if v > 60 else 0)
    w, h = im.size
    filled = [a.crop((0, y, w, y + 1)).getbbox() is not None for y in range(h)]
    runs, start = [], None
    for y, f in enumerate(filled + [False]):
        if f and start is None:
            start = y
        elif not f and start is not None:
            runs.append([start, y])
            start = None
    while len(runs) > count:
        gaps = [(runs[i + 1][0] - runs[i][1], i) for i in range(len(runs) - 1)]
        _, i = min(gaps)
        runs[i][1] = runs[i + 1][1]
        del runs[i + 1]
    assert len(runs) == count, runs
    return [im.crop((0, y0, w, y1)) for y0, y1 in runs]



# ---------------- 작물 2종: 13차와 같은 칸 256x384 x5, 밑동 (128, 344) ----------------
CROP_FR = (256, 384)
CROP_ANCHOR = (128, 344)


def crop_sheet(name, parts):
    bb0 = solid_bbox(parts[0])
    scale = 192 / (bb0[2] - bb0[0])  # 1단계 흙더미 폭 = 화면 96px
    sheet = Image.new("RGBA", (CROP_FR[0] * 5, CROP_FR[1]), (0, 0, 0, 0))
    for i, p in enumerate(parts[:4] + parts[3:4]):  # 5번째 칸(안 쓰임)은 다 자란 모습
        bb = solid_bbox(p)
        sheet.paste(place(p, *CROP_FR, CROP_ANCHOR, ((bb[0] + bb[2]) / 2, bb[3]), scale), (i * CROP_FR[0], 0))
    sheet.save(OUT / f"crop_{name}.png")
    print(f"crop_{name}")


for name in ["wasabi", "asparagus"]:
    crop_sheet(name, parts_of(load(f"crop_{name}.png"), 4))
    fit_square(tight(load(f"item_{name}.png")), 256).save(OUT / f"item_{name}.png")
    print(f"item_{name}")
