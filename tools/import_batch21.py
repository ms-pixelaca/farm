"""21차 Codex 그림: 거북 할아버지 트랙터(3프레임)와 응원하는 해달(4프레임).
받은 그림을 art_src/codex/batch21/ 에 넣고 실행: python3 tools/import_batch21.py
  tractor.png     -> assets/art/tractor.png (프레임 480x480, 왼쪽을 봄, 바퀴 아래 가운데 (240, 470))
  otter_cheer.png -> assets/art/otter_cheer_front.png (프레임 320x320, 발 (160, 296), 다른 해달 그림과 같은 크기)
"""
from collections import deque
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch21"
OUT = ROOT / "assets" / "art"


def remove_light_bg(im):
    ## 가장자리에서 이어진 밝은 회백색 바탕만 투명하게 (셔츠 같은 안쪽 흰색은 그대로)
    w, h = im.size
    px = im.load()
    def bg(x, y):
        r, g, b, a = px[x, y]
        return a < 30 or (min(r, g, b) >= 222 and max(r, g, b) - min(r, g, b) <= 20)
    seen = bytearray(w * h)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            q.append((x, y))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i] or not bg(x, y):
            continue
        seen[i] = 1
        if x > 0: q.append((x - 1, y))
        if x < w - 1: q.append((x + 1, y))
        if y > 0: q.append((x, y - 1))
        if y < h - 1: q.append((x, y + 1))
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 0) if seen[y * w + x] else (r, g, b, 255)
    return im


def split_frames(im, n):
    ## 세로로 빈 줄(투명)을 기준으로 n 개 그림으로 나눠요
    a = im.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    w, h = im.size
    cols = [a.crop((x, 0, x + 1, h)).getbbox() is not None for x in range(w)]
    runs, start = [], None
    for x, on in enumerate(cols + [False]):
        if on and start is None:
            start = x
        elif not on and start is not None:
            runs.append([start, x])
            start = None
    runs = [r for r in runs if r[1] - r[0] > 8]
    while len(runs) > n:  # 연기·반짝이 조각은 가까운 그림에 붙여요
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        i = gaps.index(min(gaps))
        runs[i:i + 2] = [[runs[i][0], runs[i + 1][1]]]
    return runs


def bbox(im, rows=None):
    a = im.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    if rows:
        a = a.crop((0, rows[0], im.width, rows[1]))
        b = a.getbbox()
        return (b[0], b[1] + rows[0], b[2], b[3] + rows[0]) if b else None
    return a.getbbox()


def tractor():
    p = SRC / "tractor.png"
    if not p.exists():
        return
    im = Image.open(p).convert("RGBA")
    runs = split_frames(im, 3)
    full = bbox(im)
    top, bottom = full[1], full[3]
    s = 380.0 / (bottom - top)
    FW, FH, FOOT = 480, 480, 470
    sheet = Image.new("RGBA", (FW * len(runs), FH), (0, 0, 0, 0))
    for i, (x0, x1) in enumerate(runs):
        fr = im.crop((x0, 0, x1, im.height))
        low = bbox(fr, (int(top + (bottom - top) * 0.6), bottom + 1))  # 바퀴·몸통 아래쪽으로 자리를 맞춰요
        cx = (low[0] + low[2]) / 2.0
        fr = fr.crop((0, top, fr.width, bottom + 1))  # 모든 프레임 같은 높이로 잘라서 흔들림을 그대로 살려요
        fr = fr.resize((max(1, int(fr.width * s)), max(1, int(fr.height * s))), Image.LANCZOS)
        sheet.alpha_composite(fr, (int(i * FW + FW / 2 - cx * s), int(FOOT - fr.height)))
    sheet.save(OUT / "tractor.png")
    print("넣음: tractor", len(runs), "프레임")


def cheer():
    p = SRC / "otter_cheer.png"
    if not p.exists():
        return
    im = Image.open(p).convert("RGBA")
    if im.getpixel((0, 0))[3] > 0:  # 바탕이 투명하지 않을 때만 밝은 바탕을 지워요
        im = remove_light_bg(im)
    runs = split_frames(im, 4)
    full = bbox(im)
    ground = full[3]
    first = bbox(im.crop((runs[0][0], 0, runs[0][1], im.height)))
    s = 245.0 / (first[3] - first[1])  # 첫 그림(서 있기) 키를 게임 해달 키(약 245)에 맞춰요
    sheet = Image.new("RGBA", (320 * len(runs), 320), (0, 0, 0, 0))
    for i, (x0, x1) in enumerate(runs):
        fr = im.crop((x0, 0, x1, im.height))
        fb = bbox(fr)
        fr = fr.crop((0, fb[1], fr.width, ground + 1))
        fr = fr.resize((max(1, int(fr.width * s)), max(1, int(fr.height * s))), Image.LANCZOS)
        sheet.alpha_composite(fr, (int(i * 320 + 160 - fr.width / 2), max(0, 296 - fr.height)))
    sheet.save(OUT / "otter_cheer_front.png")
    print("넣음: otter_cheer_front", len(runs), "프레임")


tractor()
cheer()
