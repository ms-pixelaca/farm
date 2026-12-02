"""27차 그림(art_src/codex/batch27): 배영하는 해달 4컷, 집 뒤 폭포.
실행: python3 tools/import_batch27.py
(otter_swim_clothes_unused.png 은 옷 입은 버전이라 쓰지 않아요: 게임 속 해달은 옷이 없어요)
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch27"
OUT = ROOT / "assets" / "art"


def clean(im):
    im = im.convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda v: 0 if v < 40 else v))
    return im


def solid(im):
    return im.getchannel("A").point(lambda v: 255 if v > 60 else 0)


# ----- 폭포: 640x640, 바닥 가운데가 물이 떨어지는 곳 -----
wf = clean(Image.open(SRC / "waterfall.png"))
bb = solid(wf).getbbox()
part = wf.crop(bb)
s = min(620 / part.size[0], 630 / part.size[1])
part = part.resize((round(part.size[0] * s), round(part.size[1] * s)), Image.LANCZOS)
canvas = Image.new("RGBA", (640, 640), (0, 0, 0, 0))
canvas.paste(part, ((640 - part.size[0]) // 2, 640 - part.size[1]), part)
canvas.save(OUT / "waterfall.png")
print("waterfall", canvas.size)

# ----- 배영 해달: 4컷, 한 컷 320x320 -----
im = clean(Image.open(SRC / "otter_swim.png"))
mask = solid(im)
w, h = im.size
cols = [any(mask.getpixel((x, y)) for y in range(0, h, 3)) for x in range(w)]
runs, start = [], None
for x, on in enumerate(cols + [False]):
    if on and start is None:
        start = x
    elif not on and start is not None:
        if x - start > 60:
            runs.append((start, x))
        start = None
assert len(runs) == 4, runs
parts = [im.crop((x0, 0, x1, h)) for x0, x1 in runs]
parts = [p.crop(solid(p).getbbox()) for p in parts]
mw = max(p.size[0] for p in parts)
mh = max(p.size[1] for p in parts)
s = min(290 / mw, 280 / mh)
sheet = Image.new("RGBA", (320 * 4, 320), (0, 0, 0, 0))
for i, p in enumerate(parts):
    p = p.resize((round(p.size[0] * s), round(p.size[1] * s)), Image.LANCZOS)
    sheet.paste(p, (i * 320 + (320 - p.size[0]) // 2, 305 - p.size[1]), p)
sheet.save(OUT / "otter_swim.png")
print("otter_swim", sheet.size)
