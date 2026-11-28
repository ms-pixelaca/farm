"""10차 Codex 그림(art_src/codex/batch10): 새 작물 요리 7가지, 밭 가는 소 쟁기질 4프레임.

실행: python3 tools/import_batch10.py  (import_batch9.py 의 도우미를 같이 써요)
"""
import ast
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
_src = (ROOT / "tools" / "import_batch9.py").read_text(encoding="utf-8")
_tree = ast.parse(_src)
# 9차 스크립트에서 함수와 맨 위 준비 코드(도우미 불러오기)까지만 가져와요
_keep = []
for n in _tree.body:
    if isinstance(n, ast.Expr) and isinstance(getattr(n, "value", None), ast.Constant):
        continue
    if isinstance(n, ast.FunctionDef) or isinstance(n, (ast.Import, ast.ImportFrom)):
        _keep.append(n)
    elif isinstance(n, (ast.Assign, ast.Expr)) and n.lineno < 25:
        _keep.append(n)
_ns = {"__file__": str(ROOT / "tools" / "import_batch9.py")}
exec(compile(ast.Module(body=_keep, type_ignores=[]), "batch9_helpers", "exec"), _ns)
load_raw = _ns["load"]
drop_grey_shadow, frames_of, place, solid_bbox, fit_square = (
    _ns["drop_grey_shadow"], _ns["frames_of"], _ns["place"], _ns["solid_bbox"], _ns["fit_square"])
SRC = ROOT / "art_src" / "codex" / "batch10"
OUT = ROOT / "assets" / "art"


def load(name, alpha_cut=24):
    im = Image.open(SRC / name).convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 0 if v < alpha_cut else v))
    return im


# ---------------- 요리 7가지 (한 줄) ----------------
dishes = load("dishes.png", alpha_cut=60)
for name, part in zip(["grilled_corn", "corn_soup", "strawberry_milk", "strawberry_cake", "watermelon_punch", "kimchi", "ginseng_porridge"],
                      frames_of(dishes, 7)):
    part = part.crop(part.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox())
    fit_square(part, 256).save(OUT / f"item_{name}.png")
print("dishes done")

# ---------------- 쟁기질하는 소: 4프레임, 프레임 480x320(2배), 발 (160, 296) ----------------
# 쟁기가 오른쪽 뒤로 길게 나와서 프레임을 넓혔어요. 소 몸은 걷는 그림(320 프레임)과 같은 자리에 와요.
# 크기와 위치는 뿔(맨 위 줄) 가운데를 기준으로 걷는 그림과 맞춰요.
walk = Image.open(OUT / "ox_walk.png").convert("RGBA").crop((0, 0, 320, 320))
wb = solid_bbox(walk)
w_horn = solid_bbox(walk.crop((0, wb[1], 320, wb[1] + (wb[3] - wb[1]) // 6)))
walk_horn_x = (w_horn[0] + w_horn[2]) / 2
walk_height = wb[3] - wb[1]

im = drop_grey_shadow(load("ox_plow.png", alpha_cut=40))
parts = frames_of(im, 4)
bb0 = solid_bbox(parts[0])
scale = walk_height / (bb0[3] - bb0[1])
base = bb0[3]
sheet = Image.new("RGBA", (480 * 4, 320), (0, 0, 0, 0))
for i, p in enumerate(parts):
    bb = solid_bbox(p)
    horn = solid_bbox(p.crop((0, bb[1], p.size[0], bb[1] + (bb[3] - bb[1]) // 6)))
    hx = (horn[0] + horn[2]) / 2
    sheet.paste(place(p, 480, 320, (walk_horn_x, 296), (hx, base), scale), (i * 480, 0))
sheet.save(OUT / "ox_plow.png")
print("ox_plow", sheet.size)


# ---------------- 11차: 꾸미기 물건 6가지 (한 줄) ----------------
# 프레임 256x320(2배). 그림 밑변(발밑 그림자 끝)이 프레임 맨 아래에 와요 (_draw_prop: 칸 중심이 프레임 바닥 48(2배) 위).
# 여섯 개를 같은 배율로 줄여서 크기 차이를 그대로 살려요: 울타리 폭이 화면 104px 이 되게.
decos = Image.open(ROOT / "art_src" / "codex" / "batch11" / "decos.png").convert("RGBA")
decos.putalpha(decos.getchannel("A").point(lambda v: 0 if v < 40 else v))
dparts = [p.crop(p.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()) for p in frames_of(decos, 6)]
dscale = (104 * 2) / dparts[0].size[0]
for name, part in zip(["fence", "flowers", "lamp", "bench", "scarecrow", "well"], dparts):
    s = min(dscale, 250 / part.size[0], 316 / part.size[1])
    place(part, 256, 320, (128, 316), (part.size[0] / 2, part.size[1]), s).save(OUT / f"deco_{name}.png")
print("decos done")
