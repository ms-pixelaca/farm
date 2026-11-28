"""Codex 가 만든 원본 그림(art_src/codex)을 게임용 크기로 잘라서 assets/art 에 넣어요.

실행: python3 tools/import_codex_art.py
- 투명 배경의 옅은 얼룩과 가장자리 색 번짐을 지워요.
- 시트(한 장에 여러 동작)는 빈 세로줄을 기준으로 프레임을 나눠요.
- 모든 결과물은 "2배 크기"로 저장해요. 게임은 절반 크기로 그려요.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex"
OUT = ROOT / "assets" / "art"
X2 = 2  # 저장 배율


def load_clean(name):
    im = Image.open(SRC / name).convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 24:
                px[x, y] = (0, 0, 0, 0)
            elif a < 200 and max(r, g, b) > 150 and (r - b > 60 or g - b > 60):
                # 밝은 노랑/빨강 번짐 (반투명 가장자리) 제거
                px[x, y] = (0, 0, 0, 0)
    return im


def solid_bbox(im, thr=200):
    return im.getchannel("A").point(lambda v: 255 if v > thr else 0).getbbox()


def split_frames(im, count):
    """빈 세로줄로 프레임을 나눠요. 결과는 원본 이미지 위 x 범위 목록."""
    a = im.getchannel("A").point(lambda v: 255 if v > 60 else 0)
    w, h = im.size
    filled = [a.crop((x, 0, x + 1, h)).getbbox() is not None for x in range(w)]
    runs, start = [], None
    for x, f in enumerate(filled + [False]):
        if f and start is None:
            start = x
        elif not f and start is not None:
            runs.append([start, x])
            start = None
    # 너무 작은 조각(반짝이 등)은 가까운 프레임에 붙여요
    while len(runs) > count:
        gaps = [(runs[i + 1][0] - runs[i][1], i) for i in range(len(runs) - 1)]
        _, i = min(gaps)
        runs[i][1] = runs[i + 1][1]
        del runs[i + 1]
    if len(runs) != count:
        # 실패하면 같은 폭으로 나눠요
        step = w / count
        runs = [[int(i * step), int((i + 1) * step)] for i in range(count)]
    return runs


def feet_center_x(im, box):
    """몸 아래쪽(발) 부분의 가운데 x."""
    x0, y0, x1, y1 = box
    band = im.crop((x0, y1 - (y1 - y0) // 7, x1, y1))
    bb = solid_bbox(band)
    if bb is None:
        return (x0 + x1) / 2
    return x0 + (bb[0] + bb[2]) / 2


def place(frame_img, frame_w, frame_h, anchor, src_anchor, scale):
    """src_anchor 가 anchor 위치에 오도록 scale 해서 프레임에 붙여요 (모두 2배 크기 기준)."""
    sw, sh = frame_img.size
    small = frame_img.resize((max(1, round(sw * scale)), max(1, round(sh * scale))), Image.LANCZOS)
    canvas = Image.new("RGBA", (frame_w, frame_h), (0, 0, 0, 0))
    ox = round(anchor[0] - src_anchor[0] * scale)
    oy = round(anchor[1] - src_anchor[1] * scale)
    canvas.paste(small, (ox, oy), small)
    return canvas


# ---------------- 해달 ----------------
OTTER_FRAME = (160 * X2, 160 * X2)
OTTER_ANCHOR = (80 * X2, 148 * X2)
OTTER_HEIGHT = 118 * X2  # 모자 끝부터 발까지


def otter_sheet(src, out, count):
    im = load_clean(src)
    frames = []
    runs = split_frames(im, count)
    # 시트마다 첫 프레임(편한 자세)의 키를 기준으로 크기를 맞춰요
    bb0 = solid_bbox(im.crop((runs[0][0], 0, runs[0][1], im.size[1])))
    scale = OTTER_HEIGHT / (bb0[3] - bb0[1])
    for x0, x1 in runs:
        part = im.crop((x0, 0, x1, im.size[1]))
        bb = solid_bbox(part)
        cx = feet_center_x(part, bb)
        frames.append(place(part, *OTTER_FRAME, OTTER_ANCHOR, (cx, bb[3]), scale))
    sheet = Image.new("RGBA", (OTTER_FRAME[0] * count, OTTER_FRAME[1]), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * OTTER_FRAME[0], 0))
    sheet.save(OUT / out)
    print(out, sheet.size, "frames", count)


otter_sheet("otter_idle_front.png", "otter_idle_front.png", 4)
otter_sheet("otter_idle_back.png", "otter_idle_back.png", 4)
otter_sheet("otter_walk_front.png", "otter_walk_front.png", 6)
otter_sheet("otter_walk_side.png", "otter_walk_side.png", 6)
otter_sheet("otter_walk_back.png", "otter_walk_back.png", 6)
otter_sheet("otter_hoe_front.png", "otter_hoe_front.png", 5)
otter_sheet("otter_water_front.png", "otter_water_front.png", 6)
otter_sheet("otter_plant_front.png", "otter_plant_front.png", 4)


# ---------------- 거북 할아버지 ----------------
# 해달과 같은 프레임(320x320, 2배)과 발 위치. 지팡이 끝은 발 위치 계산에서 빼요.
TURTLE_HEIGHT = 122 * X2


def turtle_feet_x(im, box):
    x0, y0, x1, y1 = box
    band = im.crop((x0, y1 - (y1 - y0) // 8, x1, y1)).getchannel("A").point(lambda v: 255 if v > 200 else 0)
    w, h = band.size
    cols = [band.crop((x, 0, x + 1, h)).getbbox() is not None for x in range(w)]
    runs, start = [], None
    for x, f in enumerate(cols + [False]):
        if f and start is None:
            start = x
        elif not f and start is not None:
            runs.append((start, x))
            start = None
    wide = [r for r in runs if r[1] - r[0] >= (x1 - x0) * 0.08] or runs
    return x0 + (wide[0][0] + wide[-1][1]) / 2


def turtle_sheet(src, out, count, scale=None):
    im = load_clean(src)
    runs = split_frames(im, count)
    if scale is None:
        bb0 = solid_bbox(im.crop((runs[0][0], 0, runs[0][1], im.size[1])))
        scale = TURTLE_HEIGHT / (bb0[3] - bb0[1])
    sheet = Image.new("RGBA", (OTTER_FRAME[0] * count, OTTER_FRAME[1]), (0, 0, 0, 0))
    for i, (x0, x1) in enumerate(runs):
        part = im.crop((x0, 0, x1, im.size[1]))
        bb = solid_bbox(part)
        f = place(part, *OTTER_FRAME, OTTER_ANCHOR, (turtle_feet_x(part, bb), bb[3]), scale)
        sheet.paste(f, (i * OTTER_FRAME[0], 0))
    sheet.save(OUT / out)
    print(out, sheet.size, "frames", count)


turtle_sheet("turtle_idle.png", "turtle_idle.png", 2)
turtle_sheet("turtle_walk.png", "turtle_walk.png", 6)
turtle_sheet("turtle_talk.png", "turtle_talk.png", 4)
im = load_clean("turtle_portrait.png")
pb = solid_bbox(im, 30)
side = max(pb[2] - pb[0], pb[3] - pb[1])
sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
sq.paste(im.crop(pb), ((side - (pb[2] - pb[0])) // 2, side - (pb[3] - pb[1])))
sq.resize((512, 512), Image.LANCZOS).save(OUT / "turtle_portrait.png")
print("turtle_portrait (512, 512)")

# ---------------- 잔디 칸 ----------------
# 위쪽 마름모가 정확히 256x128(2배) 이 되도록 맞추고, 옆면 두께는 원본 비율 그대로
im = load_clean("grass_spring_1.png")
bb = solid_bbox(im)
x0, y0, x1, y1 = bb
w = x1 - x0
# 왼쪽 끝 세로줄에서 마름모 왼쪽 꼭짓점 높이를 찾아요
a = im.getchannel("A").load()
col = [y for y in range(y0, y1) if a[x0 + 3, y] > 200]
left_corner_y = min(col) if col else y0 + w / 4  # 왼쪽 끝 줄의 가장 위 = 마름모 왼쪽 꼭짓점
diamond_h = 2 * (left_corner_y - y0)
sx = 128 * X2 / w
sy = 64 * X2 / diamond_h
tile = im.crop(bb).resize((128 * X2, round((y1 - y0) * sy)), Image.LANCZOS)
tile.save(OUT / "tile_grass.png")
tile.save(OUT / "tile_grass2.png")
print("tile_grass", tile.size)

# ---------------- 집 ----------------
# 집 벽 아래 모서리선이 2:1 쿼터뷰보다 완만하게 그려져 있어서, 가로를 살짝 줄여 2:1 에 맞춰요.
# (Codex 에서 2:1 로 다시 그려 주면 이 보정은 거의 0 이 돼요)
im = load_clean("house_lv1.png")
a = im.getchannel("A").load()
bb = solid_bbox(im)
x0, y0, x1, y1 = bb


def base_y(x):
    ys = [y for y in range(y0, y1) if a[x, y] > 200]
    return max(ys) if ys else None


xs = [x for x in range(x0 + 4, x1 - 4, 4) if base_y(x) is not None]
front_x = max(xs, key=lambda x: base_y(x))
front_y = base_y(front_x)
left_x, right_x = xs[0], xs[-1]
# 왼쪽 벽 바닥선 기울기 (문 계단 같은 튀어나온 부분을 피하려고 왼쪽 벽으로 재요)
mid_l = (left_x + front_x) // 2
slope = (front_y - base_y(mid_l)) / (front_x - mid_l)
# 너무 홀쭉해지지 않게 보정은 최대 20% 까지만
squash = max(0.8, min(1.0, slope / 0.5))
house_src = im.resize((round(im.size[0] * squash), im.size[1]), Image.LANCZOS)
FOOT = 0.9  # 3x3 칸 바닥의 90% 를 차지
scale = (384 * FOOT * X2) / ((right_x - left_x) * squash)
house = place(house_src, 384 * X2, 384 * X2, (192 * X2, (272 + 96 * FOOT) * X2), (front_x * squash, front_y), scale)
house.save(OUT / "house.png")
print("house", house.size, "slope", round(slope, 3), "squash", round(squash, 3))

# ---------------- 순무 (5단계) ----------------
im = load_clean("turnip.png")
runs = split_frames(im, 5)
# 첫 단계 흙더미 폭으로 크기를 정해요
part0 = im.crop((runs[0][0], 0, runs[0][1], im.size[1]))
bb0 = solid_bbox(part0)
scale = (84 * X2) / (bb0[2] - bb0[0])
FR = 128 * X2
sheet = Image.new("RGBA", (FR * 5, FR), (0, 0, 0, 0))
for i, (x0, x1) in enumerate(runs):
    part = im.crop((x0, 0, x1, im.size[1]))
    bb = solid_bbox(part)
    f = place(part, FR, FR, (64 * X2, 108 * X2), ((bb[0] + bb[2]) / 2, bb[3]), scale)
    sheet.paste(f, (i * FR, 0))
    if i == 3:
        item = place(part, FR, FR, (64 * X2, 116 * X2), ((bb[0] + bb[2]) / 2, bb[3]), scale * 1.15)
        item.save(OUT / "item_turnip.png")
sheet.save(OUT / "crop_turnip.png")
print("crop_turnip", sheet.size)


# ---------------- 장애물, 자연물 ----------------
# (원본 파일, 결과 이름, 프레임 크기 1배, 바닥 기준점 1배, 화면에서의 폭 1배)
PROPS = [
    ("weed_small.png", "weed_small", (128, 128), (64, 116), 70),
    ("weed_flower.png", "weed_flower", (128, 128), (64, 116), 84),
    ("stump_small.png", "stump", (128, 128), (64, 116), 88),
    ("rock_small.png", "rock", (128, 128), (64, 116), 84),
    ("rock_big.png", "rock_big", (128, 128), (64, 116), 108),
    ("bush_spring.png", "bush", (128, 128), (64, 116), 104),
    ("pine_spring.png", "pine", (160, 256), (80, 248), 108),
    ("round_tree_spring.png", "round_tree", (192, 256), (96, 248), 150),
]
for src, out, frame, anchor, width in PROPS:
    im = load_clean(src)
    bb = solid_bbox(im)
    scale = width * X2 / (bb[2] - bb[0])
    res = place(im, frame[0] * X2, frame[1] * X2, (anchor[0] * X2, anchor[1] * X2), ((bb[0] + bb[2]) / 2, bb[3]), scale)
    res.save(OUT / f"{out}.png")
    print(out, res.size)


# ---------------- 밭, 길 타일 (3차) ----------------
def strip_green_shadow(im):
    """타일 아래 깔린 초록 그림자를 지워요 (흙은 빨강이 초록보다 커요)."""
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and (g >= r or a < 160):
                px[x, y] = (0, 0, 0, 0)
    return im


def import_tile(src, out):
    im = strip_green_shadow(load_clean(src))
    bb = solid_bbox(im)
    x0, y0, x1, y1 = bb
    w = x1 - x0
    a = im.getchannel("A").load()
    col = [y for y in range(y0, y1) if a[x0 + 3, y] > 200]
    left_corner_y = min(col)
    diamond_h = 2 * (left_corner_y - y0)
    sy = 64 * X2 / diamond_h
    tile = im.crop(bb).resize((128 * X2, round((y1 - y0) * sy)), Image.LANCZOS)
    tile.save(OUT / out)
    print(out, tile.size, "diamond ratio", round(w / diamond_h, 2))


import_tile("soil_tilled.png", "tile_soil.png")
import_tile("soil_tilled_wet.png", "tile_soil_wet.png")
import_tile("soil_hard.png", "tile_soil_hard.png")
import_tile("path_dirt.png", "tile_path.png")


# ---------------- 야외 부엌, 공판장 (1칸 건물) ----------------
# 프레임 1배 160x210. 칸 중심은 (80, 210-34). 건물 바닥 모서리가 프레임 맨 아래(칸 중심보다 34 아래).
BUILD_FRAME = (160, 210)
BUILD_WIDTH = 140


def import_building(src, out, marks):
    im = load_clean(src)
    bb = solid_bbox(im)
    scale = BUILD_WIDTH * X2 / (bb[2] - bb[0])
    cx = (bb[0] + bb[2]) / 2
    res = place(im, BUILD_FRAME[0] * X2, BUILD_FRAME[1] * X2, (BUILD_FRAME[0] // 2 * X2, BUILD_FRAME[1] * X2), (cx, bb[3]), scale)
    res.save(OUT / f"{out}.png")
    # 게임에서 쓸 위치 (칸 중심 기준, 1배)
    for name, (sx, sy) in marks.items():
        print(out, name, "offset", round((sx - cx) * scale / X2), round((sy - bb[3]) * scale / X2 + 34))


import_building("kitchen.png", "kitchen", {"pot_top": (515, 440)})
import_building("market.png", "market", {"sign": (575, 290)})


# ---------------- 6차: 한 장에 모아 온 감자, 호박, 요리, 아이콘 ----------------
# 원본: art_src/codex/sheet6_crops_dishes_icons.png (투명 배경, 5줄)
# 줄마다 물건 사이 빈 세로줄로 나눠요. 붙어 있는 것은 같은 폭으로 나눠요.
def cut_row(im, y0, y1, count, thr=245, merged=None):
    a = im.getchannel("A").point(lambda v: 255 if v > thr else 0)
    w = im.size[0]
    band = a.crop((0, y0, w, y1))
    filled = [band.crop((x, 0, x + 1, y1 - y0)).getbbox() is not None for x in range(w)]
    runs, start, last = [], None, None
    for x, f in enumerate(filled):
        if f:
            if start is None:
                start = x
            last = x
        elif start is not None and x - last > 3:
            runs.append([start, last + 1])
            start = None
    if start is not None:
        runs.append([start, last + 1])
    if merged:  # (조각 번호, 나눌 개수): 붙어 있는 조각을 같은 폭으로 나눠요
        i, k = merged
        x0, x1 = runs[i]
        step = (x1 - x0) / k
        runs[i:i + 1] = [[round(x0 + j * step), round(x0 + (j + 1) * step)] for j in range(k)]
    assert len(runs) == count, (y0, len(runs), runs)
    out = []
    for x0, x1 in runs:
        part = im.crop((x0 - 2, y0, x1 + 2, y1))
        out.append(part.crop(part.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()))
    return out


def fit_square(part, size, fill=0.88, bottom=None):
    """part 를 size x size 안에 비율 유지해서 넣어요. bottom 이 있으면 밑변을 그 높이에 맞춰요."""
    w, h = part.size
    s = size * fill / max(w, h)
    small = part.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    x = (size - small.size[0]) // 2
    y = (size - small.size[1]) // 2 if bottom is None else bottom - small.size[1]
    canvas.paste(small, (x, y), small)
    return canvas


sheet6 = load_clean("sheet6_crops_dishes_icons.png")
rows6 = [(0, 226), (226, 430), (430, 630), (630, 836), (836, 1024)]
crop_rows = {"potato": cut_row(sheet6, *rows6[0], 6), "pumpkin": cut_row(sheet6, *rows6[1], 6)}
for name, parts in crop_rows.items():
    # 1단계 흙 폭을 순무 흙더미와 비슷하게 (화면 96px) 맞춰요
    scale = (96 * X2) / parts[0].size[0]
    FR = 128 * X2
    sheet = Image.new("RGBA", (FR * 5, FR), (0, 0, 0, 0))
    for i in range(5):
        p = parts[i]
        sheet.paste(place(p, FR, FR, (64 * X2, 108 * X2), (p.size[0] / 2, p.size[1]), scale), (i * FR, 0))
    sheet.save(OUT / f"crop_{name}.png")
    fit_square(parts[5], 128 * X2).save(OUT / f"item_{name}.png")
    print(f"crop_{name}", sheet.size)

for name, part in zip(["roast_turnip", "turnip_soup", "steamed_potato", "potato_stew", "pumpkin_porridge", "field", "fertilizer"],
                      cut_row(sheet6, *rows6[2], 7)):
    fit_square(part, 128 * X2).save(OUT / f"item_{name}.png")
for name, part in zip(["shop", "seed", "hoe", "water", "fertilizer", "pickup", "back", "bag"], cut_row(sheet6, *rows6[3], 8)):
    fit_square(part, 96 * X2, fill=0.98).save(OUT / f"icon_{name}.png")
last = cut_row(sheet6, *rows6[4], 11, merged=(0, 4))
for name, part in zip(["energy", "level", "temperature", "nutrient"], last[:4]):
    fit_square(part, 96 * X2, fill=0.98).save(OUT / f"icon_{name}.png")
for name, part in zip(["sunny", "cloudy", "rain", "snow"], last[4:8]):
    fit_square(part, 64 * X2, fill=0.95).save(OUT / f"weather_{name}.png")
fit_square(last[8], 96 * X2, fill=0.95).save(OUT / "icon_coin.png")
b = last[9]
b.resize((80 * X2, 92 * X2), Image.LANCZOS).save(OUT / "bubble.png")
d = last[10]
d.resize((40 * X2, 48 * X2), Image.LANCZOS).save(OUT / "drop.png")
print("sheet6 done")


# ---------------- 8차: 닭장, 축사, 닭, 젖소, 달걀, 우유, 새 요리 (크림색 배경 한 장) ----------------
def remove_flat_bg(path):
    """가장자리에서 이어진 밝고 무채색인 배경(그림자 포함)을 투명하게 해요."""
    from collections import deque
    rgb = Image.open(path).convert("RGB")
    w, h = rgb.size
    px = rgb.load()
    def bgish(x, y):
        r, g, b = px[x, y]
        return (r + g + b) / 3 > 150 and max(r, g, b) - min(r, g, b) < 50
    seen = bytearray(w * h)
    q = deque([(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)])
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i] or not bgish(x, y):
            continue
        seen[i] = 1
        if x > 0: q.append((x - 1, y))
        if x < w - 1: q.append((x + 1, y))
        if y > 0: q.append((x, y - 1))
        if y < h - 1: q.append((x, y + 1))
    out = rgb.convert("RGBA")
    op = out.load()
    for y in range(h):
        for x in range(w):
            if seen[y * w + x]:
                op[x, y] = (0, 0, 0, 0)
    return out


def fit_bottom(part, fw, fh, target_w, target_h, anchor):
    """part 를 target 크기 안에 맞추고, 밑변 가운데를 anchor 에 둬요."""
    s = min(target_w / part.size[0], target_h / part.size[1])
    return place(part, fw, fh, anchor, (part.size[0] / 2, part.size[1]), s)


sheet8 = remove_flat_bg(SRC / "sheet8_animals_buildings.png")
r1 = cut_row(sheet8, 60, 400, 2, thr=200)
r2 = cut_row(sheet8, 400, 620, 6, thr=200)
r3 = cut_row(sheet8, 620, 900, 8, thr=200)
r4 = cut_row(sheet8, 920, 1130, 6, thr=200)
# 건물: 화면 크기(1배) 닭장 128x160, 축사 176x200. 그림 밑변이 칸 중심 30px 아래에 와요 (_draw_building: 프레임 바닥 = 칸 중심 + 34)
fit_bottom(r1[0], 128 * X2, 160 * X2, 120 * X2, 150 * X2, (64 * X2, (160 - 4) * X2)).save(OUT / "coop.png")
fit_bottom(r1[1], 176 * X2, 200 * X2, 170 * X2, 190 * X2, (88 * X2, (200 - 4) * X2)).save(OUT / "barn.png")
# 동물: 해달과 같은 프레임(160, 2배 320), 발 (80,148). 닭 키 52px, 젖소 키 84px (화면)
for name, parts, hgt, wid in (("chicken_idle", r2[0:2], 52, 70), ("cow_idle", r3[0:2], 84, 120)):
    sheet = Image.new("RGBA", (320 * len(parts), 320), (0, 0, 0, 0))
    for i, p in enumerate(parts):
        sheet.paste(fit_bottom(p, 320, 320, wid * X2, hgt * X2, (160, 296)), (i * 320, 0))
    sheet.save(OUT / f"{name}.png")
for name, part in zip(["item_egg", "item_milk", "item_fried_egg", "item_potato_gratin", "item_pumpkin_pudding"], r4[:5]):
    fit_square(part, 128 * X2).save(OUT / f"{name}.png")
fit_square(r4[5], 96 * X2, fill=0.98).save(OUT / "icon_move.png")
print("sheet8 done")
