"""9차 Codex 그림(art_src/codex/batch9)을 게임용 크기로 잘라서 assets/art 에 넣어요.

실행: python3 tools/import_batch9.py
import_codex_art.py 의 도우미 함수만 가져와 써요 (그 파일 전체는 오래 걸려서 따로 돌려요).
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
load_clean, split_frames, place, solid_bbox = _ns["load_clean"], _ns["split_frames"], _ns["place"], _ns["solid_bbox"]
fit_square = _ns["fit_square"]
X2 = 2
SRC = ROOT / "art_src" / "codex" / "batch9"
OUT = ROOT / "assets" / "art"


def load(name, alpha_cut=24):
    """투명 배경의 옅은 얼룩(반투명 안개)을 지워요."""
    im = Image.open(SRC / name).convert("RGBA")
    a = im.getchannel("A").point(lambda v: 0 if v < alpha_cut else v)
    im.putalpha(a)
    return im


def drop_grey_shadow(im):
    """발밑의 반투명 회색 그림자를 지워요 (게임이 그림자를 따로 그려요)."""
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if 0 < a < 230 and max(r, g, b) - min(r, g, b) < 40:
                px[x, y] = (0, 0, 0, 0)
    return im


def frames_of(im, count):
    runs = split_frames(im, count)
    parts = []
    for x0, x1 in runs:
        part = im.crop((x0, 0, x1, im.size[1]))
        parts.append(part)
    return parts


# ---------------- 작물 5종: 5단계, 칸 256x384(2배), 밑동 (128, 344) ----------------
# 키 큰 작물(옥수수)이 잘리지 않게 프레임을 위로 높였어요. farm.gd 는 시트 높이를 보고 그려요.
CROP_FR = (128 * X2, 192 * X2)
CROP_ANCHOR = (64 * X2, (192 - 20) * X2)
for name in ["corn", "strawberry", "watermelon", "cabbage", "ginseng"]:
    im = load(f"crop_{name}.png", alpha_cut=48)
    parts = frames_of(im, 5)
    bb0 = solid_bbox(parts[0])
    scale = (96 * X2) / (bb0[2] - bb0[0])  # 1단계 흙더미 폭 = 화면 96px (감자, 호박과 같아요)
    sheet = Image.new("RGBA", (CROP_FR[0] * 5, CROP_FR[1]), (0, 0, 0, 0))
    for i, p in enumerate(parts):
        bb = solid_bbox(p)
        sheet.paste(place(p, *CROP_FR, CROP_ANCHOR, ((bb[0] + bb[2]) / 2, bb[3]), scale), (i * CROP_FR[0], 0))
    sheet.save(OUT / f"crop_{name}.png")
    print(f"crop_{name}", sheet.size)

    icon = load(f"item_{name}.png", alpha_cut=90 if name == "ginseng" else 24)
    icon = icon.crop(icon.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
    fit_square(icon, 128 * X2).save(OUT / f"item_{name}.png")


# ---------------- 동물: 해달과 같은 프레임 320x320(2배), 발 (160, 296) ----------------
def animal_sheet(src, out, count, height, width):
    im = drop_grey_shadow(load(src, alpha_cut=40))
    parts = frames_of(im, count)
    bb0 = solid_bbox(parts[0])
    scale = min(height * X2 / (bb0[3] - bb0[1]), width * X2 / (bb0[2] - bb0[0]))
    base = bb0[3]  # 모든 프레임이 같은 바닥선에 서 있어요
    sheet = Image.new("RGBA", (320 * count, 320), (0, 0, 0, 0))
    for i, p in enumerate(parts):
        bb = solid_bbox(p)
        sheet.paste(place(p, 320, 320, (160, 296), ((bb[0] + bb[2]) / 2, base), scale), (i * 320, 0))
    sheet.save(OUT / out)
    print(out, sheet.size)


animal_sheet("chicken_walk.png", "chicken_walk.png", 4, 52, 70)   # 닭 idle 과 같은 크기
animal_sheet("cow_walk.png", "cow_walk.png", 6, 84, 120)          # 젖소 idle 과 같은 크기
animal_sheet("ox_idle.png", "ox_idle.png", 2, 100, 140)           # 밭 가는 소: 젖소의 약 1.2배
animal_sheet("ox_walk.png", "ox_walk.png", 6, 100, 140)


# ---------------- 요리하는 해달: 4프레임 ----------------
# 도마가 발보다 앞에 나와 있어서, 가로 위치는 모자 가운데로, 바닥선은 첫 프레임 발로 맞춰요
im = drop_grey_shadow(load("otter_cook.png", alpha_cut=40))
parts = frames_of(im, 4)
bb0 = solid_bbox(parts[0])
scale = _ns["OTTER_HEIGHT"] / (bb0[3] - bb0[1])
base = bb0[3]
sheet = Image.new("RGBA", (320 * 4, 320), (0, 0, 0, 0))
for i, p in enumerate(parts):
    bb = solid_bbox(p)
    hat = solid_bbox(p.crop((0, bb[1], p.size[0], bb[1] + (bb[3] - bb[1]) // 5)))
    sheet.paste(place(p, 320, 320, _ns["OTTER_ANCHOR"], ((hat[0] + hat[2]) / 2, base), scale), (i * 320, 0))
sheet.save(OUT / "otter_cook_front.png")
print("otter_cook_front", sheet.size)


# ---------------- 연못 칸 ----------------
# 위 마름모를 256x128(2배)에 맞추고, 옆면은 다른 칸처럼 20px(2배 40) 두께로 줄여요
im = load("tile_water.png", alpha_cut=40)
x0, y0, x1, y1 = solid_bbox(im)
a = im.getchannel("A").load()
left_y = min(y for y in range(y0, y1) if a[x0 + 3, y] > 200)   # 마름모 왼쪽 꼭짓점 높이
right_y = min(y for y in range(y0, y1) if a[x1 - 4, y] > 200)
corner_y = (left_y + right_y) // 2
diamond_h = 2 * (corner_y - y0)
top = im.crop((x0, y0, x1, y0 + diamond_h)).resize((128 * X2, 64 * X2), Image.LANCZOS)
side_src = im.crop((x0, corner_y, x1, y1))
side_h_src = (y1 - corner_y) - diamond_h // 2   # 옆면 두께(원본)
side = side_src.resize((128 * X2, 32 * X2 + 20 * X2), Image.LANCZOS) if side_h_src > 0 else None
tile = Image.new("RGBA", (128 * X2, 64 * X2 + 20 * X2), (0, 0, 0, 0))
if side is not None:
    tile.paste(side, (0, 32 * X2), side)
tile.paste(top, (0, 0), top)
tile.save(OUT / "tile_water.png")
print("tile_water", tile.size, "src diamond", x1 - x0, diamond_h, "side", side_h_src)
print("batch9 done")
