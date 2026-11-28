"""13차 Codex 그림(art_src/codex/batch13): 연구소, 스프링클러 2개, 새 이웃 얼굴 3장(+우체부 갈매기),
작물 10종, 요리 15종.
실행: python3 tools/import_batch13.py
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
SRC = ROOT / "art_src" / "codex" / "batch13"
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


# ---------------- 연구소, 스프링클러 ----------------
lab, spr, spr2 = parts_of(load("lab_sprinklers.png"), 3)
# 연구소: 야외 부엌처럼 1칸 건물 (프레임 320x420, 바닥 꼭짓점이 프레임 맨 아래, 폭 280)
s = 280 / lab.size[0]
place(lab, 320, 420, (160, 420), (lab.size[0] / 2, lab.size[1]), s).save(OUT / "lab.png")
print("lab")
# 스프링클러: 12차 장식과 같은 방법 (256x320, 칸 중심이 바닥 48 위)
for name, p, width in (("deco_sprinkler", spr, 150), ("deco_sprinkler2", spr2, 170)):
    w, hh = p.size
    s = min(width / w, 300 / hh)
    place(p, 256, 320, (128, int(272 + w * s / 4)), (w / 2, hh), s).save(OUT / f"{name}.png")
    print(name)


# ---------------- 얼굴 그림: 흰 배경을 동그라미로 잘라 512x512 ----------------
def portrait(name):
    im = Image.open(SRC / f"{name}.png").convert("RGBA")
    if im.getchannel("A").getextrema()[0] < 250:
        im = tight(im)
    else:
        # 흰 배경: 흰색이 아닌 부분의 범위가 동그라미
        rgb = im.convert("RGB")
        mask = rgb.point(lambda v: 255 if v < 235 else 0).convert("L").point(lambda v: 255 if v > 0 else 0)
        bb = mask.getbbox()
        im = im.crop(bb)
        side = min(im.size)
        circle = Image.new("L", (side * 4, side * 4), 0)
        ImageDraw.Draw(circle).ellipse((4, 4, side * 4 - 4, side * 4 - 4), fill=255)
        circle = circle.resize((side, side), Image.LANCZOS)
        im = im.crop(((im.size[0] - side) // 2, (im.size[1] - side) // 2,
                      (im.size[0] - side) // 2 + side, (im.size[1] - side) // 2 + side))
        im.putalpha(circle)
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.size[0]) // 2, (side - im.size[1]) // 2))
    sq.resize((512, 512), Image.LANCZOS).save(OUT / f"{name}.png")
    print(name)


for n in ["portrait_owl", "portrait_beaver", "portrait_squirrel", "portrait_seagull"]:
    portrait(n)

# ---------------- 작물 10종: 9차와 같은 칸 256x384, 밑동 (128, 344) ----------------
CROP_FR = (256, 384)
CROP_ANCHOR = (128, 344)


def crop_sheet(name, parts):
    bb0 = solid_bbox(parts[0])
    scale = 192 / (bb0[2] - bb0[0])  # 1단계 흙더미 폭 = 화면 96px
    sheet = Image.new("RGBA", (CROP_FR[0] * 5, CROP_FR[1]), (0, 0, 0, 0))
    for i, p in enumerate(parts[:5]):
        bb = solid_bbox(p)
        sheet.paste(place(p, *CROP_FR, CROP_ANCHOR, ((bb[0] + bb[2]) / 2, bb[3]), scale), (i * CROP_FR[0], 0))
    sheet.save(OUT / f"crop_{name}.png")
    fit_square(parts[5], 256).save(OUT / f"item_{name}.png")
    print(f"crop_{name}")


for name in ["rice", "tomato", "carrot", "sweet_potato", "blueberry", "pepper"]:
    crop_sheet(name, parts_of(load(f"crop_{name}.png", 48), 6))
for name, row in zip(["melon", "sunflower", "grape", "peach"], rows_of(load("crops_4rows.png", 48), 4)):
    crop_sheet(name, parts_of(row, 6))

# ---------------- 요리 15종 (3줄 x 5) ----------------
DISHES = ["tomato_soup", "veggie_stir_fry", "roast_sweet_potato", "spicy_stir_fry", "fried_rice",
          "yogurt", "gochujang", "blueberry_jam", "melon_bingsu", "roasted_seeds",
          "grape_ade", "peach_pie", "baked_potato", "steamed_egg", "steamed_pumpkin"]
rows = rows_of(load("dishes.png", 60), 3)
parts = [p for row in rows for p in parts_of(row, 5)]
for name, p in zip(DISHES, parts):
    fit_square(p, 256).save(OUT / f"item_{name}.png")
print("dishes", len(parts))

# ---------------- 마음대로 요리용 빈 그릇 7개 (재료 아이콘을 위에 얹어요) ----------------
for name, p in zip(["grill", "boil", "steam", "bake", "mix", "fry", "ferment"], parts_of(load("vessels.png"), 7)):
    # 키 큰 그릇(찜기, 항아리)도 아이콘이 입구에 걸치게 높이를 60% 로 묶어요
    s = min(256 * 0.92 / p.size[0], 256 * 0.6 / p.size[1])
    small = p.resize((round(p.size[0] * s), round(p.size[1] * s)), Image.LANCZOS)
    canvas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    canvas.paste(small, ((256 - small.size[0]) // 2, 244 - small.size[1]), small)
    canvas.save(OUT / f"dish_{name}.png")
print("vessels")
