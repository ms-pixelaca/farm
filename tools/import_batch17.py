"""17차 Codex 그림: 닭/젖소 품종, 쟁기 소 2종, 비버 목수, 다람쥐 꼬마, 펠 셰프 새 초상화.
받은 그림을 art_src/codex/batch17/ 에 넣고 실행: python3 tools/import_batch17.py

시트 이름 (투명 배경, 한 줄에 프레임 여러 개):
  chicken_<품종>.png  1줄: 가만히 2, 2줄: 걷기 4      -> chicken_<품종>_idle.png, _walk.png
  cow_<품종>.png      1줄: 가만히 2, 2줄: 걷기 4      -> cow_<품종>_idle.png, _walk.png
  ox_<품종>.png       가만히 2, 걷기 4, 쟁기질 4       -> ox_<품종>_idle.png, _walk.png, _plow.png
  beaver_idle.png / beaver_talk.png / squirrel_idle.png / squirrel_talk.png  (프레임 2개씩)
  chef_portrait.png   펠 셰프 상반신 (틀 없이)        -> portrait_chef.png (512x512)

게임 프레임은 320x320 (화면의 2배), 발은 (160, 296). 쟁기질은 480 폭, 소 발도 (160, 296).
키는 지금 기본 그림과 같게 맞춰요 (닭 104, 젖소 168, 소 200, 비버 250, 다람쥐 200).
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch17"
OUT = ROOT / "assets" / "art"
FOOT = (160, 296)


def mask(im, thr=40):
    return im.getchannel("A").point(lambda v: 255 if v > thr else 0)


def spans(profile, min_gap, min_size):
    """0 이 아닌 구간들. min_gap 보다 짧은 틈은 이어 붙이고, 너무 작은 조각은 옆 조각에 붙여요."""
    out = []
    start = None
    gap = 0
    for i, v in enumerate(profile + [0] * (min_gap + 1)):
        if v:
            if start is None:
                start = i
            gap = 0
            end = i
        elif start is not None:
            gap += 1
            if gap > min_gap:
                out.append([start, end + 1])
                start = None
    merged = []
    for s in out:
        if merged and s[1] - s[0] < min_size:
            merged[-1][1] = s[1]  # 흙먼지 같은 작은 조각은 왼쪽 프레임에 붙여요
        else:
            merged.append(s)
    return merged


def cut_cols(band, n):
    """한 줄을 n 프레임으로 나눠요. 프레임끼리 붙어 있어도 예상 경계 근처에서 가장 비어 있는 세로줄로 잘라요."""
    m = mask(band)
    w, h = band.size
    px = m.load()
    col = [sum(1 for y in range(0, h, 2) if px[x, y]) for x in range(w)]
    x0, _, x1, _ = m.getbbox()
    cuts = [x0]
    step = (x1 - x0) / n
    for k in range(1, n):
        c = int(x0 + k * step)
        lo, hi = c - int(step * 0.3), c + int(step * 0.3)
        best = min(range(lo, hi), key=lambda x: (col[x], abs(x - c)))
        cuts.append(best)
    cuts.append(x1)
    return [band.crop((cuts[i], 0, cuts[i + 1], h)) for i in range(n)]


def keep_main(part):
    """잘린 경계에 걸친 옆 프레임 조각(꼬리 끝 등)을 지워요. 가운데 큰 덩어리와 그 근처 작은 장식(반짝이, 흙)은 남겨요."""
    w, h = part.size
    m = mask(part, 10).load()
    seen = [[0] * w for _ in range(h)]
    comps = []
    for y in range(h):
        for x in range(w):
            if m[x, y] and not seen[y][x]:
                stack = [(x, y)]
                seen[y][x] = 1
                pts = []
                while stack:
                    cx, cy = stack.pop()
                    pts.append((cx, cy))
                    for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                        if 0 <= nx < w and 0 <= ny < h and m[nx, ny] and not seen[ny][nx]:
                            seen[ny][nx] = 1
                            stack.append((nx, ny))
                comps.append(pts)
    big = max(len(c) for c in comps)
    out = part.copy()
    op = out.load()
    for c in comps:
        xs = [p[0] for p in c]
        edge = min(xs) == 0 or max(xs) == w - 1
        if len(c) < big and (edge or len(c) < 30):
            for x, y in c:
                op[x, y] = (0, 0, 0, 0)
    return out.crop(mask(out).getbbox())


def frames(im, counts):
    """시트를 줄과 프레임으로 나눠요: [[frame, ...], ...] (각 frame 은 꽉 맞춘 RGBA)"""
    m = mask(im)
    w, h = im.size
    px = m.load()
    rows_p = [sum(1 for x in range(0, w, 2) if px[x, y]) for y in range(h)]
    rows = spans([1 if v > 1 else 0 for v in rows_p], 6, 40)
    assert len(rows) == len(counts), "줄 수가 달라요 %d (기대 %d)" % (len(rows), len(counts))
    return [[keep_main(f) for f in cut_cols(im.crop((0, y0, w, y1)), n)] for (y0, y1), n in zip(rows, counts)]


def sheet(parts, scale, fw, anchor_x=None):
    """parts 를 같은 배율로 줄이고 발(밑변 가운데, 또는 왼쪽 몸통 기준)을 FOOT 에 둬요."""
    out = Image.new("RGBA", (fw * len(parts), 320), (0, 0, 0, 0))
    for i, p in enumerate(parts):
        q = p.resize((max(1, round(p.width * scale)), max(1, round(p.height * scale))), Image.LANCZOS)
        if anchor_x is None:
            x = FOOT[0] - q.width // 2
        else:
            x = FOOT[0] - anchor_x  # 몸통 왼쪽 끝을 가만히 있을 때와 같은 자리에
        out.alpha_composite(q, (i * fw + x, FOOT[1] - q.height))
    return out


def animal(kind, breed, height, max_w):
    p = SRC / ("%s_%s.png" % (kind, breed))
    if not p.exists():
        print("없음 (색 입힌 기본 그림 유지):", p.name)
        return
    want = [2, 4, 4] if kind == "ox" else [2, 4]
    rows = frames(Image.open(p).convert("RGBA"), want)
    got = [len(r) for r in rows]
    idle = rows[0]
    s = min(height / max(f.height for f in idle), max_w / max(f.width for f in idle))
    name = "%s_%s" % (kind, breed)
    sheet(idle, s, 320).save(OUT / (name + "_idle.png"))
    sheet(rows[1], s, 320).save(OUT / (name + "_walk.png"))
    if kind == "ox":
        half = round(sum(f.width for f in idle) / len(idle) * s / 2)
        sheet(rows[2], s, 480, anchor_x=half).save(OUT / (name + "_plow.png"))
    print("넣음:", name, got)


def npc(name, height, max_w):
    p = SRC / ("%s.png" % name)
    if not p.exists():
        print("없음:", p.name)
        return None
    parts = frames(Image.open(p).convert("RGBA"), [2])[0]
    s = min(height / max(f.height for f in parts), max_w / max(f.width for f in parts))
    sheet(parts, s, 320).save(OUT / (name + ".png"))
    print("넣음:", name)


def portrait(src, out, size=512, pad=8):
    p = SRC / src
    if not p.exists():
        return
    im = Image.open(p).convert("RGBA")
    im = im.crop(mask(im).getbbox())
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, side - im.height))  # 가슴(아래)을 바닥에 맞춰요
    sq = sq.resize((size - pad * 2, size - pad * 2), Image.LANCZOS)
    o = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    o.paste(sq, (pad, pad))
    o.save(OUT / out)
    print("넣음:", out)


for b in ["brown", "silky", "golden", "starry", "rainbow"]:
    animal("chicken", b, 104, 150)
for b in ["jersey", "highland", "choco", "heart", "cloud"]:
    animal("cow", b, 168, 240)
for b in ["strong", "golden"]:
    animal("ox", b, 200, 250)
npc("beaver_idle", 250, 300)
npc("beaver_talk", 250, 300)
npc("squirrel_idle", 200, 300)
npc("squirrel_talk", 200, 300)
portrait("chef_portrait.png", "portrait_chef.png")
