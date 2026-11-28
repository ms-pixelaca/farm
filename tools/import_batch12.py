"""12차 Codex 그림(art_src/codex/batch12): 너구리 상인, 얼굴 그림 2장, 축제 장식 4개와 풍차.
실행: python3 tools/import_batch12.py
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
split_frames, place, solid_bbox = _ns["split_frames"], _ns["place"], _ns["solid_bbox"]
SRC = ROOT / "art_src" / "codex" / "batch12"
OUT = ROOT / "assets" / "art"


def load(name, cut=40):
    im = Image.open(SRC / name).convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 0 if v < cut else v))
    return im


def parts_of(im, count):
    out = []
    for x0, x1 in split_frames(im, count):
        p = im.crop((x0, 0, x1, im.size[1]))
        out.append(p.crop(p.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()))
    return out


# 얼굴 그림: 동그라미만 잘라서 512x512
for name in ["portrait_raccoon", "portrait_seagull"]:
    im = load(f"{name}.png")
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.size[0]) // 2, (side - im.size[1]) // 2))
    sq.resize((512, 512), Image.LANCZOS).save(OUT / f"{name}.png")
    print(name)

# 너구리: 해달과 같은 프레임 320x320(2배), 발 (160, 296), 키는 해달과 비슷하게
parts = parts_of(load("raccoon_idle.png"), 2)
h = _ns["OTTER_HEIGHT"] * 1.05
sheet = Image.new("RGBA", (640, 320), (0, 0, 0, 0))
for i, p in enumerate(parts):
    s = h / p.size[1]
    # 몸통 가운데(꼬리를 빼고)를 발 위치에 맞춰요: 그림 폭의 40% 지점
    sheet.paste(place(p, 320, 320, (160, 296), (p.size[0] * 0.40, p.size[1]), s), (i * 320, 0))
sheet.save(OUT / "raccoon_idle.png")
print("raccoon_idle", sheet.size)

# 장식: 풀밭 받침이 있는 그림이라, 받침 마름모 가운데를 칸 중심(프레임 바닥 48 위)에 맞춰요
for name, p in zip(["cherry", "parasol", "lantern", "snowman", "windmill"], parts_of(load("decos.png"), 5)):
    w, hh = p.size
    s = min(184 / w, 300 / hh)  # 받침 아래 끝이 프레임 안에 들어오게 (칸보다 조금 작게)
    # 받침 아래 꼭짓점이 칸 중심보다 받침 폭의 1/4 아래 (2:1 마름모)
    place(p, 256, 320, (128, int(272 + w * s / 4)), (w / 2, hh), s).save(OUT / f"deco_{name}.png")
    print("deco", name)
