"""임시 카툰풍 그림 생성기 (쿼터뷰).

실행: python3 tools/make_art.py  (Pillow 필요: pip install pillow)
모든 그림은 이 스크립트가 도형(원, 다각형)으로 직접 그려요. 4배 크게 그린 뒤 줄여서 테두리를 매끈하게 만들어요.
진짜 그림이 생기면 assets/art 안의 png 파일만 같은 이름, 비슷한 크기로 바꾸면 돼요.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import math
import random

OUT = Path(__file__).resolve().parent.parent / "assets" / "art"
OUT.mkdir(parents=True, exist_ok=True)
S = 4  # 슈퍼샘플링 배율

OUTLINE = (74, 46, 34, 255)

# Codex 가 만든 진짜 그림으로 바뀐 것들 (tools/import_codex_art.py 가 만들어요). 여기서는 덮어쓰지 않아요.
FROM_CODEX = {"icon_quest", "icon_settings", "tile_grass", "tile_grass2", "house", "crop_turnip", "item_turnip", "otter_front", "otter_back",
              "weed", "stump", "rock", "tree", "bush",
              "tile_soil", "tile_soil_wet", "tile_path", "kitchen", "market", "turtle_idle",
              "crop_potato", "crop_pumpkin", "item_potato", "item_pumpkin", "item_field", "item_fertilizer",
              "item_roast_turnip", "item_turnip_soup", "item_steamed_potato", "item_potato_stew", "item_pumpkin_porridge",
              "icon_shop", "icon_seed", "icon_hoe", "icon_water", "icon_fertilizer", "icon_pickup", "icon_back", "icon_bag",
              "icon_energy", "icon_level", "icon_temperature", "icon_nutrient", "icon_coin", "bubble", "drop",
              "coop", "barn", "chicken_idle", "cow_idle", "item_egg", "item_milk", "item_fried_egg", "item_potato_gratin",
              "item_pumpkin_pudding", "icon_move",
              # 9차 (tools/import_batch9.py)
              "crop_corn", "crop_strawberry", "crop_watermelon", "crop_cabbage", "crop_ginseng",
              "item_corn", "item_strawberry", "item_watermelon", "item_cabbage", "item_ginseng",
              "chicken_walk", "cow_walk", "ox_idle", "ox_walk", "otter_cook_front", "tile_water",
              # 10차 (tools/import_batch10.py)
              "item_grilled_corn", "item_corn_soup", "item_strawberry_milk", "item_strawberry_cake",
              "item_watermelon_punch", "item_kimchi", "item_ginseng_porridge", "ox_plow",
              # 11차
              "deco_fence", "deco_flowers", "deco_lamp", "deco_bench", "deco_scarecrow", "deco_well",
              # 12차 (tools/import_batch12.py)
              "raccoon_idle", "portrait_raccoon", "portrait_seagull",
              "deco_cherry", "deco_parasol", "deco_lantern", "deco_snowman", "deco_windmill",
              # 13차
              "lab", "deco_sprinkler", "deco_sprinkler2", "portrait_owl", "portrait_beaver", "portrait_squirrel", "crop_rice", "crop_tomato", "crop_carrot", "crop_sweet_potato", "crop_blueberry", "crop_pepper", "crop_melon", "crop_sunflower", "crop_grape", "crop_peach", "item_rice", "item_tomato", "item_carrot", "item_sweet_potato", "item_blueberry", "item_pepper", "item_melon", "item_sunflower", "item_grape", "item_peach", "item_tomato_soup", "item_veggie_stir_fry", "item_roast_sweet_potato", "item_spicy_stir_fry", "item_fried_rice", "item_yogurt", "item_gochujang", "item_blueberry_jam", "item_melon_bingsu", "item_roasted_seeds", "item_grape_ade", "item_peach_pie", "item_baked_potato", "item_steamed_egg", "item_steamed_pumpkin",
              "dish_grill", "dish_boil", "dish_steam", "dish_bake", "dish_mix", "dish_fry", "dish_ferment"}


def rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Canvas:
    """S배 크기로 그리고 save 할 때 줄여요. 좌표는 최종 크기 기준."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))

    def _pts(self, pts):
        return [(x * S, y * S) for x, y in pts]

    def _box(self, box):
        return [v * S for v in box]

    def _mask(self, kind, geo):
        m = Image.new("L", self.img.size, 0)
        d = ImageDraw.Draw(m)
        if kind == "ellipse":
            d.ellipse(self._box(geo), fill=255)
        elif kind == "poly":
            d.polygon(self._pts(geo), fill=255)
        elif kind == "rrect":
            d.rounded_rectangle(self._box(geo[0]), radius=geo[1] * S, fill=255)
        return m

    def _fill(self, mask, top, bottom, box_y):
        """마스크 영역을 위에서 아래로 그라데이션 채우기."""
        y0, y1 = box_y
        grad = Image.new("L", (1, 256))
        for i in range(256):
            grad.putpixel((0, i), i)
        g = Image.new("L", self.img.size, 0)
        band = grad.resize((self.img.size[0], max(1, int((y1 - y0) * S))))
        g.paste(band, (0, int(y0 * S)))
        g.paste(255, (0, int(y1 * S), self.img.size[0], self.img.size[1]))
        a = Image.new("RGBA", self.img.size, top)
        b = Image.new("RGBA", self.img.size, bottom)
        col = Image.composite(b, a, g)
        self.img.paste(col, (0, 0), mask)

    def shape(self, kind, geo, top, bottom=None, outline=OUTLINE, width=2.5, shine=True):
        if bottom is None:
            bottom = top
        mask = self._mask(kind, geo)
        bbox = mask.getbbox()
        if bbox is None:
            return
        if outline:
            om = mask.filter(ImageFilter.MaxFilter(int(width * S) * 2 + 1))
            self.img.paste(Image.new("RGBA", self.img.size, outline), (0, 0), om)
        self._fill(mask, top, bottom, (bbox[1] / S, bbox[3] / S))
        if shine:
            x0, y0, x1, y1 = [v / S for v in bbox]
            w, h = x1 - x0, y1 - y0
            sm = self._mask("ellipse", (x0 + w * 0.15, y0 + h * 0.08, x0 + w * 0.5, y0 + h * 0.32))
            sm = Image.composite(sm, Image.new("L", self.img.size, 0), mask)
            sm = sm.point(lambda v: v * 90 // 255).filter(ImageFilter.GaussianBlur(2 * S))
            self.img.paste(Image.new("RGBA", self.img.size, (255, 255, 255, 255)), (0, 0), sm)

    def ellipse(self, box, top, bottom=None, **kw):
        self.shape("ellipse", box, top, bottom, **kw)

    def poly(self, pts, top, bottom=None, **kw):
        self.shape("poly", pts, top, bottom, **kw)

    def rrect(self, box, r, top, bottom=None, **kw):
        self.shape("rrect", (box, r), top, bottom, **kw)

    def line(self, pts, color, width):
        ImageDraw.Draw(self.img).line(self._pts(pts), fill=color, width=int(width * S), joint="curve")

    def dot(self, x, y, r, color):
        ImageDraw.Draw(self.img).ellipse(self._box((x - r, y - r, x + r, y + r)), fill=color)

    def shadow(self, cx, cy, rx, ry, alpha=70):
        m = self._mask("ellipse", (cx - rx, cy - ry, cx + rx, cy + ry))
        m = m.point(lambda v: v * alpha // 255).filter(ImageFilter.GaussianBlur(2 * S))
        self.img.paste(Image.new("RGBA", self.img.size, (30, 40, 20, 255)), (0, 0), m)

    def final(self):
        k = 2 if getattr(self, "x2", False) else 1  # x2: 게임용 2배 크기로 저장
        return self.img.resize((self.w * k, self.h * k), Image.LANCZOS)

    def save(self, name):
        if name in FROM_CODEX:
            return self
        self.final().save(OUT / f"{name}.png")
        return self


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


# ================= 바닥 타일 (마름모 128x64 + 옆면 20) =================
TW, TH, DEPTH = 128, 64, 20


def tile(name, top_a, top_b, side_l, side_r, deco=None, seed=0):
    c = Canvas(TW, TH + DEPTH)
    c.poly([(0, 32), (64, 64), (64, 84), (0, 52)], side_l, outline=None, shine=False)
    c.poly([(64, 64), (128, 32), (128, 52), (64, 84)], side_r, outline=None, shine=False)
    c.poly([(64, 0), (128, 32), (64, 64), (0, 32)], top_a, top_b, outline=None, shine=False)
    if deco:
        deco(c, random.Random(seed))
    c.save(name)


def in_diamond(x, y, margin=6):
    return abs(x - 64) / (64 - margin) + abs(y - 32) / (32 - margin / 2) <= 1


def grass_deco(c, rnd):
    for _ in range(14):
        x, y = rnd.uniform(10, 118), rnd.uniform(6, 58)
        if in_diamond(x, y, 14):
            col = rgba("#a6de6e") if rnd.random() < 0.6 else rgba("#5fae3e")
            c.line([(x - 2, y + 2), (x, y - 3)], col, 1.6)
            c.line([(x + 2, y + 2), (x + 1, y - 2)], col, 1.6)
    for _ in range(2):
        x, y = rnd.uniform(20, 108), rnd.uniform(14, 50)
        if in_diamond(x, y, 20):
            c.dot(x, y, 1.6, rgba("#fff6c8"))


def soil_deco(dark):
    def f(c, rnd):
        for i in range(1, 5):  # 밭고랑
            t = i / 5
            a = (64 * t + 6, 32 + 32 * t - 3)
            b = (64 + 64 * t - 6, 32 * t + 3)
            c.line([a, b], dark, 3)
    return f


def water_deco(c, rnd):
    for _ in range(4):
        x, y = rnd.uniform(28, 100), rnd.uniform(14, 48)
        if in_diamond(x, y, 24):
            c.line([(x - 8, y), (x - 3, y - 2), (x + 2, y), (x + 7, y - 2)], rgba("#d8f3ff", 200), 1.6)


DIRT_L, DIRT_R = rgba("#b9824f"), rgba("#93613a")
tile("tile_grass", rgba("#9ad964"), rgba("#7cc650"), DIRT_L, DIRT_R, grass_deco, 1)
tile("tile_grass2", rgba("#96d65f"), rgba("#78c24c"), DIRT_L, DIRT_R, grass_deco, 7)
tile("tile_soil", rgba("#c08a58"), rgba("#a8744a"), DIRT_L, DIRT_R, soil_deco(rgba("#8f5f3a")))
tile("tile_soil_wet", rgba("#8c6040"), rgba("#744c30"), DIRT_L, DIRT_R, soil_deco(rgba("#5e3c24")))
tile("tile_path", rgba("#efdcae"), rgba("#dcc490"), DIRT_L, DIRT_R)
tile("tile_water", rgba("#7fd0f2"), rgba("#4fa9dc"), rgba("#6a8fa8"), rgba("#55788f"), water_deco, 3)


# ================= 해달 =================
BODY, BODY_D = rgba("#9a6440"), rgba("#7a4c30")
CREAM, CREAM_D = rgba("#fbe9cc"), rgba("#efd2a8")
HAT, HAT_D = rgba("#ffd968"), rgba("#f0b53c")


def otter(front):
    c = Canvas(96, 112)
    c.shadow(48, 104, 26, 7)
    c.ellipse((58, 80, 90, 98), BODY, BODY_D, shine=False)        # 꼬리
    c.ellipse((30, 92, 46, 104), BODY_D)                            # 발
    c.ellipse((52, 92, 68, 104), BODY_D)
    c.ellipse((24, 54, 74, 102), BODY, BODY_D)                      # 몸
    if front:
        c.ellipse((34, 64, 64, 98), CREAM, CREAM_D, outline=None, shine=False)
    c.ellipse((18, 64, 34, 86), BODY, BODY_D, shine=False)          # 팔
    c.ellipse((64, 64, 80, 86), BODY, BODY_D, shine=False)
    c.ellipse((16, 18, 80, 72), BODY, BODY_D)                       # 머리
    c.ellipse((18, 26, 30, 38), BODY_D, shine=False)                # 귀
    c.ellipse((66, 26, 78, 38), BODY_D, shine=False)
    if front:
        c.ellipse((26, 38, 70, 70), CREAM, CREAM_D, outline=None, shine=False)
        for ex in (37, 59):
            c.dot(ex, 46, 4.2, rgba("#2a1a12"))
            c.dot(ex - 1.3, 44.5, 1.5, (255, 255, 255, 255))
        c.dot(30, 54, 4, rgba("#ff9c9c", 160))
        c.dot(66, 54, 4, rgba("#ff9c9c", 160))
        c.ellipse((43, 50, 53, 57), rgba("#3a241a"), outline=None, shine=False)
        c.line([(44, 61), (48, 63), (52, 61)], rgba("#3a241a"), 1.6)
        for side in (-1, 1):
            for dy in (-1.5, 2.5):
                c.line([(48 + side * 9, 57 + dy), (48 + side * 20, 55 + dy * 1.6)], rgba("#ffffff", 200), 1)
    else:
        c.ellipse((32, 40, 64, 66), BODY_D, outline=None, shine=False)
    c.ellipse((8, 22, 88, 42), HAT, HAT_D)                          # 밀짚모자
    c.ellipse((26, 4, 70, 32), HAT, HAT_D)
    c.poly([(26, 24), (70, 24), (70, 30), (26, 30)], rgba("#e8703a"), outline=None, shine=False)
    return c


otter(True).save("otter_front")
otter(False).save("otter_back")


# ================= 작물 (96x96, 4단계) =================
LEAF, LEAF_D = rgba("#8fdc5a"), rgba("#4fa83a")


def mound(c):
    c.ellipse((26, 70, 70, 86), rgba("#b07a4c"), rgba("#8a5a36"), shine=False, width=2)


def leaf(c, cx, cy, ang, length, wid):
    a = math.radians(ang)
    tip = (cx + math.cos(a) * length, cy - math.sin(a) * length)
    n = (math.cos(a + math.pi / 2) * wid, -math.sin(a + math.pi / 2) * wid)
    mid = (cx + math.cos(a) * length * 0.5, cy - math.sin(a) * length * 0.5)
    c.poly([(cx, cy), (mid[0] + n[0], mid[1] + n[1]), tip, (mid[0] - n[0], mid[1] - n[1])], LEAF, LEAF_D, width=2)


def stage0(c):
    mound(c)
    for x in (40, 50, 57):
        c.dot(x, 76, 2.2, rgba("#5a3a22"))


def stage1(c):
    mound(c)
    leaf(c, 48, 76, 130, 18, 6)
    leaf(c, 48, 76, 50, 18, 6)


def stage2(c):
    mound(c)
    for ang in (160, 120, 90, 60, 20):
        leaf(c, 48, 76, ang, 28, 8)


def turnip3(c):
    c.shadow(48, 84, 24, 6)
    for ang in (140, 110, 80, 50):
        leaf(c, 48, 50, ang, 30, 8)
    c.ellipse((26, 46, 70, 86), rgba("#ffffff"), rgba("#f0e6f4"))
    c.ellipse((27, 46, 69, 66), rgba("#d888e6"), rgba("#b45ec8"), outline=None)
    c.line([(48, 86), (48, 92)], OUTLINE, 2)


def potato3(c):
    c.shadow(48, 86, 30, 6)
    mound(c)
    for ang in (160, 125, 90, 55, 20):
        leaf(c, 48, 66, ang, 30, 9)
    for (x, y) in ((22, 68), (56, 70), (40, 76)):
        c.ellipse((x, y, x + 22, y + 15), rgba("#e7c48a"), rgba("#c69a5c"))
        c.dot(x + 7, y + 6, 1.3, rgba("#9a7040"))
        c.dot(x + 14, y + 9, 1.3, rgba("#9a7040"))


def pumpkin3(c):
    c.shadow(48, 88, 34, 7)
    leaf(c, 30, 60, 150, 24, 9)
    leaf(c, 66, 60, 30, 24, 9)
    for box in ((14, 46, 50, 88), (46, 46, 82, 88), (28, 44, 68, 90)):
        c.ellipse(box, rgba("#ffb347"), rgba("#f07c1e"))
    c.poly([(45, 46), (51, 46), (54, 34), (47, 32)], rgba("#7a9a3a"), rgba("#557028"), width=2)
    c.line([(54, 36), (62, 30), (66, 34)], LEAF_D, 2)


def corn3(c):
    c.shadow(48, 86, 26, 6)
    mound(c)
    c.poly([(45, 78), (51, 78), (50, 10), (46, 10)], LEAF, LEAF_D, width=2)
    for ang, y in ((150, 60), (30, 52), (160, 40), (20, 32)):
        leaf(c, 48, y, ang, 30, 6)
    for x0 in (30, 52):
        c.ellipse((x0, 34, x0 + 14, 66), rgba("#ffe066"), rgba("#e8b020"))
        c.poly([(x0 + 1, 52), (x0 + 7, 70), (x0 + 13, 52)], rgba("#a8d860"), LEAF_D, width=2)


def strawberry3(c):
    c.shadow(48, 86, 30, 6)
    mound(c)
    for ang in (165, 130, 95, 60, 20):
        leaf(c, 48, 72, ang, 26, 9)
    for (x, y) in ((22, 66), (54, 68), (38, 72)):
        c.poly([(x, y), (x + 18, y), (x + 9, y + 18)], rgba("#ff5a6a"), rgba("#d02a44"), width=2)
        c.poly([(x + 3, y), (x + 9, y - 5), (x + 15, y)], LEAF, LEAF_D, width=1)
        for (dx, dy) in ((6, 5), (12, 5), (9, 10)):
            c.dot(x + dx, y + dy, 1.1, rgba("#ffe880"))


def watermelon3(c):
    c.shadow(48, 88, 36, 7)
    leaf(c, 24, 64, 160, 22, 9)
    leaf(c, 72, 64, 20, 22, 9)
    c.ellipse((16, 48, 80, 90), rgba("#5cbf4a"), rgba("#2f8a30"))
    for x in (30, 42, 54, 66):
        c.line([(x, 52), (x - 4, 70), (x, 86)], rgba("#1f6a24"), 3)
    c.line([(48, 48), (52, 40), (58, 38)], LEAF_D, 2)


def cabbage3(c):
    c.shadow(48, 88, 30, 6)
    for box in ((18, 44, 52, 88), (44, 44, 78, 88)):
        c.ellipse(box, rgba("#8fdc5a"), rgba("#4fa83a"))
    c.ellipse((28, 30, 68, 86), rgba("#f2f8d0"), rgba("#c8dc90"))
    c.ellipse((32, 26, 64, 60), rgba("#a8e070"), rgba("#6ab040"))
    c.line([(48, 36), (48, 82)], rgba("#c8dc90"), 2)


def ginseng3(c):
    c.shadow(48, 86, 24, 6)
    mound(c)
    c.line([(48, 74), (48, 30)], LEAF_D, 3)
    for ang in (150, 90, 30):
        leaf(c, 48, 36, ang, 22, 8)
    for (x, y) in ((44, 22), (52, 22), (48, 18)):
        c.dot(x, y, 4, rgba("#e8303a"))
    c.poly([(40, 72), (56, 72), (52, 90), (48, 96), (44, 90)], rgba("#f4dcb0"), rgba("#c8a070"), width=2)


for name, ripe in (("turnip", turnip3), ("potato", potato3), ("pumpkin", pumpkin3), ("corn", corn3),
                   ("strawberry", strawberry3), ("watermelon", watermelon3), ("cabbage", cabbage3), ("ginseng", ginseng3)):
    sheet = Image.new("RGBA", (96 * 4, 96), (0, 0, 0, 0))
    for i, fn in enumerate((stage0, stage1, stage2, ripe)):
        c = Canvas(96, 96)
        fn(c)
        sheet.paste(c.final(), (i * 96, 0))
    if f"crop_{name}" not in FROM_CODEX:
        sheet.save(OUT / f"crop_{name}.png")
    c = Canvas(96, 96)
    ripe(c)
    c.save(f"item_{name}")


# ================= 장애물 =================
c = Canvas(96, 96)
c.shadow(48, 80, 30, 7)
for ang, ln in ((165, 26), (140, 32), (115, 36), (90, 38), (65, 36), (40, 32), (15, 26)):
    leaf(c, 48, 80, ang, ln, 6)
for x, y in ((30, 52), (62, 48), (46, 42)):
    c.dot(x, y, 4, rgba("#fff3a0"))
    c.dot(x, y, 1.8, rgba("#f0a030"))
c.save("weed")

c = Canvas(96, 96)
c.shadow(48, 80, 34, 8)
c.poly([(18, 74), (30, 66), (34, 80)], rgba("#a06a40"), rgba("#7a4c2c"), width=2)
c.poly([(78, 74), (66, 66), (62, 80)], rgba("#a06a40"), rgba("#7a4c2c"), width=2)
c.rrect((26, 42, 70, 84), 10, rgba("#b07848"), rgba("#7c4e2e"))
c.ellipse((26, 32, 70, 52), rgba("#f2d39c"), rgba("#dcb478"))
c.ellipse((36, 37, 60, 47), rgba("#e6c08a"), outline=rgba("#c89a62"), width=1, shine=False)
c.ellipse((44, 40, 52, 44), rgba("#d8ac74"), outline=None, shine=False)
c.save("stump")

c = Canvas(96, 96)
c.shadow(48, 80, 36, 8)
c.ellipse((14, 44, 70, 86), rgba("#b8bcc6"), rgba("#7c8290"))
c.ellipse((44, 52, 84, 86), rgba("#a8acb8"), rgba("#6c7280"))
c.ellipse((24, 46, 46, 56), rgba("#8fcf5a"), rgba("#6aae40"), width=1.5, shine=False)
c.save("rock")

# ================= 나무, 덤불 (테두리 장식) =================
c = Canvas(112, 176)
c.shadow(56, 164, 34, 9)
c.rrect((48, 128, 64, 166), 4, rgba("#9a6440"), rgba("#6e4428"))
for y, w in ((96, 50), (66, 42), (38, 32), (14, 22)):
    c.poly([(56 - w, y + 44), (56, y - 6), (56 + w, y + 44)], rgba("#5fbf6a"), rgba("#2f8a4a"), width=2.5)
c.save("tree")

c = Canvas(96, 96)
c.shadow(48, 80, 28, 7)
for (x, y, r) in ((34, 60, 18), (60, 58, 20), (48, 46, 20)):
    c.ellipse((x - r, y - r, x + r, y + r), rgba("#7fd46a"), rgba("#43a24a"))
for x, y in ((38, 50), (58, 44), (62, 64)):
    c.dot(x, y, 3.5, rgba("#ff7a8a"))
c.save("bush")

# ================= 집 (3x3 칸, 384x360, 바닥 중심 = (192, 246)) =================
c = Canvas(384, 360)
Y0 = 150
C0 = (192, Y0 + 96)
N, E, Sp, Wp = (192, Y0), (384, Y0 + 96), (192, Y0 + 192), (0, Y0 + 96)
w, s, e = lerp(C0, Wp, 0.78), lerp(C0, Sp, 0.78), lerp(C0, E, 0.78)
HGT = 96


def up(p, h=HGT):
    return (p[0], p[1] - h)


c.shadow(192, Y0 + 110, 170, 70, 60)
c.poly([w, s, up(s), up(w)], rgba("#fff3dc"), rgba("#efd9b4"))
c.poly([s, e, up(e), up(s)], rgba("#f4dfbc"), rgba("#dcc094"), shine=False)
for t in (0.25, 0.6):  # 창문
    p, q = lerp(w, s, t), lerp(w, s, t + 0.2)
    c.poly([up(p, 36), up(q, 36), up(q, 70), up(p, 70)], rgba("#bfeaff"), rgba("#7cc8ee"))
    c.line([lerp(up(p, 36), up(q, 36), 0.5), lerp(up(p, 70), up(q, 70), 0.5)], OUTLINE, 2)
p, q = lerp(s, e, 0.38), lerp(s, e, 0.62)  # 문
c.poly([p, q, up(q, 62), up(p, 62)], rgba("#b5743e"), rgba("#8a5428"))
c.dot(*lerp(up(p, 30), up(q, 30), 0.8), 2.5, rgba("#ffd968"))
apex = (192, Y0 + 96 - HGT - 130)
rw, rs, re = up(lerp(C0, Wp, 0.92), HGT - 4), up(lerp(C0, Sp, 0.92), HGT - 4), up(lerp(C0, E, 0.92), HGT - 4)
c.rrect((236, 30, 260, 90), 4, rgba("#c09070"), rgba("#946446"))  # 굴뚝
c.poly([rw, rs, apex], rgba("#ff8a6a"), rgba("#e0563c"))
c.poly([rs, re, apex], rgba("#e86a4e"), rgba("#c2442e"), shine=False)
for t in (0.3, 0.55, 0.8):
    c.line([lerp(apex, rw, t), lerp(apex, rs, t)], rgba("#c84a34", 200), 2)
    c.line([lerp(apex, rs, t), lerp(apex, re, t)], rgba("#a83a26", 200), 2)
c.save("house")


# ================= UI 아이콘 (둥근 배지 96x96) =================
def badge(name, color_a, color_b, draw_fn):
    c = Canvas(96, 96)
    c.ellipse((6, 6, 90, 90), color_a, color_b, outline=(255, 255, 255, 255), width=4)
    draw_fn(c)
    c.save(name)


badge("icon_energy", rgba("#ffe27a"), rgba("#ffb43c"), lambda c: c.poly(
    [(54, 16), (28, 54), (46, 54), (40, 80), (68, 40), (50, 40)], rgba("#fff7c8"), rgba("#ffd34a")))


def star(c):
    pts = []
    for i in range(10):
        r = 32 if i % 2 == 0 else 14
        a = math.radians(-90 + i * 36)
        pts.append((48 + math.cos(a) * r, 50 + math.sin(a) * r))
    c.poly(pts, rgba("#fff3a0"), rgba("#ffc83c"))


badge("icon_level", rgba("#8fd2ff"), rgba("#4a9be0"), star)


def pot(c):
    c.ellipse((22, 40, 74, 78), rgba("#7a8a9a"), rgba("#4c5a68"))
    c.rrect((18, 36, 78, 46), 4, rgba("#98a8b8"), rgba("#6c7c8c"))
    for x in (36, 48, 60):
        c.line([(x, 30), (x - 3, 22), (x + 1, 14)], (255, 255, 255, 220), 2.5)


badge("icon_cook", rgba("#ffb08a"), rgba("#f0704a"), pot)


def ff(c):
    c.poly([(24, 28), (48, 48), (24, 68)], (255, 255, 255, 255), outline=rgba("#3a6a2a"))
    c.poly([(48, 28), (72, 48), (48, 68)], (255, 255, 255, 255), outline=rgba("#3a6a2a"))


badge("icon_speed", rgba("#a6e87a"), rgba("#5cb84a"), ff)


def reset(c):
    c.poly([(48, 18), (78, 44), (70, 44), (70, 74), (26, 74), (26, 44), (18, 44)], (255, 255, 255, 255),
           rgba("#e8eef4"), outline=rgba("#5a4a7a"))
    c.rrect((42, 54, 54, 74), 2, rgba("#b88ae0"), outline=None, shine=False)


badge("icon_reset", rgba("#c9a8f0"), rgba("#8a64c8"), reset)


def bag(c):
    c.rrect((24, 34, 72, 78), 12, rgba("#e0a060"), rgba("#b8743c"))
    c.rrect((24, 34, 72, 50), 10, rgba("#c98648"), rgba("#a8642c"), shine=False)
    c.line([(36, 34), (38, 22), (58, 22), (60, 34)], OUTLINE, 3)
    c.rrect((43, 46, 53, 56), 3, rgba("#ffd968"), shine=False)


badge("icon_bag", rgba("#c9e88a"), rgba("#7cb84a"), bag)

# ----- 밭 선택지, 상점, 작물 상태 아이콘 -----
def seed_bag(c):
    c.rrect((28, 34, 68, 78), 10, rgba("#f0d8a0"), rgba("#d0a868"))
    c.poly([(30, 36), (40, 24), (56, 24), (66, 36)], rgba("#e0c080"), rgba("#c09858"))
    for x, y in ((40, 52), (52, 58), (46, 66), (56, 48)):
        c.ellipse((x - 4, y - 5, x + 4, y + 5), rgba("#a06a3a"), outline=None, shine=False)


badge("icon_seed", rgba("#a6e87a"), rgba("#5cb84a"), seed_bag)


def hoe(c):
    c.line([(30, 76), (64, 26)], rgba("#8a5a34"), 7)
    c.poly([(58, 20), (78, 30), (72, 44), (60, 34)], rgba("#e8eef4"), rgba("#a8b4c0"))


badge("icon_hoe", rgba("#ffd08a"), rgba("#e09a48"), hoe)


def fert(c):
    c.rrect((26, 30, 70, 78), 8, rgba("#f4f0e0"), rgba("#d8d0b0"))
    c.rrect((26, 30, 70, 40), 6, rgba("#8acb5a"), shine=False)
    c.ellipse((38, 48, 58, 68), rgba("#7cc650"), rgba("#4a9a30"), shine=False)
    c.line([(48, 66), (48, 52)], (255, 255, 255, 230), 2.5)


badge("icon_fertilizer", rgba("#e6c8f0"), rgba("#b084c8"), fert)
badge("item_fertilizer", rgba("#e6c8f0"), rgba("#b084c8"), fert)


def pickup(c):
    c.poly([(48, 54), (78, 68), (48, 82), (18, 68)], rgba("#a87048"), rgba("#7a4c30"))
    c.poly([(36, 40), (48, 22), (60, 40), (53, 40), (53, 52), (43, 52), (43, 40)], (255, 255, 255, 255),
           outline=rgba("#4a6a8a"))


badge("icon_pickup", rgba("#c0d8f0"), rgba("#7aa0c8"), pickup)


def water_can(c):
    c.rrect((24, 40, 62, 74), 10, rgba("#8ad0ff"), rgba("#3a90d8"))
    c.poly([(60, 50), (80, 32), (84, 38), (62, 60)], rgba("#8ad0ff"), rgba("#3a90d8"))
    c.line([(30, 42), (36, 28), (52, 28), (56, 42)], OUTLINE, 3)


badge("icon_water", rgba("#d8f0ff"), rgba("#90c8f0"), water_can)


def coin(c):
    c.ellipse((20, 20, 76, 76), rgba("#ffe680"), rgba("#f0b020"))
    c.rrect((42, 32, 54, 64), 4, rgba("#fff6c0"), outline=rgba("#c08010"), width=2, shine=False)


c = Canvas(96, 96)
coin(c)
c.save("icon_coin")


def shop(c):
    c.rrect((24, 44, 72, 76), 4, rgba("#fff0d8"), rgba("#e8d0a8"))
    c.poly([(18, 46), (26, 26), (70, 26), (78, 46)], rgba("#ff7a6a"), rgba("#e04a3a"))
    c.rrect((40, 54, 56, 76), 3, rgba("#a8643c"), shine=False)


badge("icon_shop", rgba("#ffd0a0"), rgba("#f09a5a"), shop)

# 가방 속 밭 (작은 흙 마름모)
c = Canvas(96, 96)
c.poly([(48, 30), (86, 50), (48, 70), (10, 50)], rgba("#b07a4c"), rgba("#7a4c30"))
for k in range(3):
    y = 42 + k * 8
    c.line([(26 + k * 2, y + 4), (70 - k * 2, y - 2)], rgba("#6a4028", 200), 2)
c.poly([(10, 50), (48, 70), (48, 80), (10, 60)], rgba("#8a5a38"), outline=OUTLINE, shine=False)
c.poly([(48, 70), (86, 50), (86, 60), (48, 80)], rgba("#6a4028"), outline=OUTLINE, shine=False)
c.save("item_field")

# ----- 요리 아이콘 (그릇) -----
def dish(name, soup_a, soup_b, toppings):
    c = Canvas(96, 96)
    c.shadow(48, 80, 30, 6)
    c.ellipse((14, 34, 82, 58), soup_a, soup_b)
    c.poly([(14, 46), (82, 46), (70, 78), (26, 78)], rgba("#ffffff"), rgba("#d8e4ee"))
    c.ellipse((18, 36, 78, 54), soup_a, soup_b, shine=False)
    for x, y, col in toppings:
        c.dot(x, y, 4, col)
    c.save(name)


dish("item_roast_turnip", rgba("#f4e4f4"), rgba("#d8a8d8"), [(40, 42, rgba("#8a5a9a")), (56, 46, rgba("#a87048"))])
dish("item_turnip_soup", rgba("#fbf6e4"), rgba("#e8dcb0"), [(38, 44, rgba("#7cc650")), (56, 42, rgba("#c890d0"))])
dish("item_steamed_potato", rgba("#f8e4a0"), rgba("#d8b060"), [(42, 43, rgba("#fff8d8")), (56, 46, rgba("#fff8d8"))])
dish("item_potato_stew", rgba("#e0a060"), rgba("#b06a30"), [(36, 44, rgba("#f8e4a0")), (52, 42, rgba("#f0a040")), (60, 47, rgba("#7cc650"))])
dish("item_pumpkin_porridge", rgba("#ffc850"), rgba("#f09020"), [(44, 43, rgba("#fff0c0")), (54, 46, rgba("#7cc650"))])


# ----- 꾸미기 물건 (임시): 96x96 (2배 192 로 저장), 밑동이 (48, 72) -----
_Canvas1 = Canvas


def Canvas(w, h):  # 이 구역의 그림은 2배로 저장
    cv = _Canvas1(w, h)
    cv.x2 = True
    return cv


WOOD_A, WOOD_B = rgba("#e8b878"), rgba("#b07a44")
c = Canvas(96, 96)
c.shadow(48, 74, 38, 8)
c.poly([(10, 52), (86, 34), (86, 42), (10, 60)], WOOD_A, WOOD_B, width=2.5)
c.poly([(10, 64), (86, 46), (86, 54), (10, 72)], WOOD_A, WOOD_B, width=2.5)
for x, y in ((16, 70), (48, 62), (80, 55)):
    c.rrect((x - 5, y - 40, x + 5, y + 4), 3, WOOD_A, WOOD_B, width=2.5)
c.save("deco_fence")

c = Canvas(96, 96)
c.shadow(48, 72, 38, 10)
c.ellipse((10, 50, 86, 80), rgba("#a8744a"), rgba("#7c5030"), width=2.5)
for x, y, col in ((26, 54, "#ff7a9a"), (44, 48, "#ffd040"), (62, 54, "#ff9a50"), (36, 62, "#c890ff"), (56, 64, "#ff7a9a"), (72, 60, "#ffffff")):
    c.ellipse((x - 9, y - 9, x + 9, y + 9), rgba("#7cc650"), rgba("#4c9a38"), width=2)
    c.dot(x, y - 3, 5, rgba(col))
    c.dot(x, y - 3, 2, rgba("#ffe080"))
c.save("deco_flowers")

c = Canvas(96, 96)
c.shadow(48, 74, 18, 6)
c.rrect((42, 26, 54, 74), 4, rgba("#5a6a7a"), rgba("#3c4a58"), width=2.5)
c.rrect((36, 68, 60, 76), 3, rgba("#5a6a7a"), rgba("#3c4a58"), width=2.5)
c.ellipse((30, 4, 66, 36), rgba("#fff6c0"), rgba("#ffd060"), width=2.5)
c.poly([(28, 12), (68, 12), (60, 2), (36, 2)], rgba("#5a6a7a"), rgba("#3c4a58"), width=2.5, shine=False)
c.save("deco_lamp")

c = Canvas(96, 96)
c.shadow(48, 74, 38, 8)
c.poly([(12, 50), (84, 36), (84, 30), (12, 44)], WOOD_A, WOOD_B, width=2.5)
c.poly([(12, 60), (84, 46), (88, 52), (16, 66)], WOOD_A, WOOD_B, width=2.5)
for x, y in ((20, 72), (78, 60)):
    c.rrect((x - 4, y - 14, x + 4, y + 2), 2, WOOD_B, WOOD_B, width=2.5, shine=False)
c.save("deco_bench")

c = Canvas(96, 96)
c.shadow(48, 74, 22, 6)
c.rrect((45, 30, 51, 74), 2, WOOD_A, WOOD_B, width=2)
c.rrect((16, 36, 80, 44), 3, WOOD_A, WOOD_B, width=2)
c.poly([(30, 40), (66, 40), (62, 66), (34, 66)], rgba("#7aa8e0"), rgba("#4a78b8"), width=2.5)
c.ellipse((34, 12, 62, 40), rgba("#f8e0a0"), rgba("#e0b060"), width=2.5)
c.poly([(26, 18), (70, 18), (58, 2), (38, 2)], rgba("#f0c060"), rgba("#c89030"), width=2.5, shine=False)
c.dot(43, 26, 2.5, OUTLINE)
c.dot(53, 26, 2.5, OUTLINE)
c.line([(44, 32), (48, 34), (52, 32)], OUTLINE, 1.5)
c.save("deco_scarecrow")

c = Canvas(96, 96)
c.shadow(48, 74, 34, 8)
c.ellipse((16, 44, 80, 78), rgba("#b8b8b0"), rgba("#80807a"), width=2.5)
c.ellipse((22, 46, 74, 62), rgba("#4fa9dc"), rgba("#2a78b0"), width=2, shine=False)
for x in (22, 74):
    c.rrect((x - 3, 10, x + 3, 56), 2, WOOD_A, WOOD_B, width=2)
c.poly([(12, 18), (84, 18), (70, 2), (26, 2)], rgba("#ff8a70"), rgba("#d85a40"), width=2.5)
c.line([(48, 18), (48, 42)], rgba("#7a5a3a"), 1.5)
c.rrect((42, 40, 54, 50), 2, WOOD_A, WOOD_B, width=2, shine=False)
c.save("deco_well")
Canvas = _Canvas1


# ----- 야외 부엌(화덕)과 공판장: 2배 크기 256x320, 칸 중심 = (128, 272) -----
def iso_box(c, cx, cy, hw, hh, h, top, left, right):
    """cx,cy = 바닥 마름모 중심. h = 높이"""
    T, R, B, L = (cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy)
    up = lambda p: (p[0], p[1] - h)
    c.poly([L, B, up(B), up(L)], *left, shine=False, width=4)
    c.poly([B, R, up(R), up(B)], *right, shine=False, width=4)
    c.poly([up(T), up(R), up(B), up(L)], *top, width=4)


c = Canvas(256, 320)
c.shadow(128, 276, 110, 48, alpha=80)
stone = ((rgba("#e8dcc8"), rgba("#c8b498")), (rgba("#c8b498"), rgba("#a89070")), (rgba("#b09878"), rgba("#8a7458")))
iso_box(c, 128, 272, 96, 48, 84, *stone)
# 불 구멍 (왼쪽 앞면)
c.poly([(62, 266), (102, 286), (102, 252), (62, 232)], rgba("#3a2418"), outline=OUTLINE, shine=False, width=3)
c.poly([(70, 262), (96, 276), (96, 262), (82, 250), (70, 252)], rgba("#ffd050"), rgba("#ff7a30"), outline=None, shine=False)
# 장작
c.line([(150, 300), (196, 278)], rgba("#8a5a34"), 10)
c.line([(160, 308), (206, 286)], rgba("#7a4c2c"), 10)
# 솥
c.ellipse((78, 150, 178, 214), rgba("#5a6470"), rgba("#30363e"), width=4)
c.ellipse((84, 146, 172, 176), rgba("#7a8490"), rgba("#4a525c"), width=4, shine=False)
c.ellipse((94, 150, 162, 172), rgba("#f4f0d8"), rgba("#e0d4a8"), outline=None, shine=False)
c.rrect((70, 170, 84, 182), 4, rgba("#4a525c"), shine=False, width=3)
c.rrect((172, 170, 186, 182), 4, rgba("#4a525c"), shine=False, width=3)
c.save("kitchen")

c = Canvas(256, 320)
c.shadow(128, 276, 116, 50, alpha=80)
wood = ((rgba("#e8b878"), rgba("#c8945a")), (rgba("#c8945a"), rgba("#a87440")), (rgba("#a87440"), rgba("#865830")))
iso_box(c, 128, 272, 100, 50, 56, *wood)
# 기둥
for x, y in ((40, 228), (216, 228), (128, 272 - 50 - 56 + 20)):
    pass
c.line([(36, 222), (36, 90)], rgba("#7a4c30"), 7)
c.line([(220, 222), (220, 90)], rgba("#7a4c30"), 7)
# 진열된 작물 바구니
for (x, y, col) in ((88, 200, "#f0e0f0"), (128, 220, "#f0d890"), (168, 200, "#ffb030")):
    c.ellipse((x - 26, y - 12, x + 26, y + 16), rgba("#c08a50"), rgba("#8a5a30"), width=3)
    c.ellipse((x - 20, y - 22, x + 20, y + 4), rgba(col), rgba("#d0a060"), width=3)
# 줄무늬 차양
pts = [(20, 98), (128, 44), (236, 98), (236, 120), (128, 66), (20, 120)]
c.poly([(20, 92), (128, 38), (236, 92), (236, 122), (128, 68), (20, 122)], rgba("#ff7a6a"), rgba("#e04a3a"), width=4)
for k in range(1, 8, 2):
    x0 = 20 + k * 27
    x1 = x0 + 27
    def yy(x, base):
        return base + abs(x - 128) * 0.5 * (1 if True else 1) - 54 if False else base - (54 - abs(x - 128) * 0.5)
    c.poly([(x0, yy(x0, 92)), (x1, yy(x1, 92)), (x1, yy(x1, 122)), (x0, yy(x0, 122))],
           (255, 255, 255, 255), outline=None, shine=False)
# 간판
c.rrect((88, 2, 168, 36), 8, rgba("#fff4dc"), rgba("#e8d0a8"), width=3)
c.save("market")

# ----- 거북이 할아버지 (NPC, 임시): 2배 크기 프레임 320x320, 발 (160,296), 2프레임 숨쉬기 -----
def turtle(bob):
    c = Canvas(320, 320)
    c.shadow(160, 296, 72, 16, alpha=90)
    c.ellipse((112, 262, 152, 302), rgba("#9ad070"), rgba("#6aa850"))
    c.ellipse((168, 262, 208, 302), rgba("#9ad070"), rgba("#6aa850"))
    y = -bob
    # 등딱지 (뒤)
    c.ellipse((82, 120 + y, 238, 286 + y), rgba("#6fb050"), rgba("#3f7a38"), width=3)
    for (x0, y0, x1, y1) in ((100, 150, 140, 190), (180, 150, 220, 190), (96, 200, 130, 240), (190, 200, 224, 240)):
        c.ellipse((x0, y0 + y, x1, y1 + y), rgba("#8acb62"), rgba("#5a9a48"), width=2, shine=False)
    # 배 + 앞치마
    c.ellipse((112, 150 + y, 208, 284 + y), rgba("#f8ecb8"), rgba("#e8d08a"), width=3)
    c.rrect((124, 190 + y, 196, 270 + y), 14, rgba("#d89a60"), rgba("#b07440"), width=3)
    c.rrect((144, 222 + y, 176, 246 + y), 6, rgba("#c08450"), shine=False, width=2)
    # 팔
    c.ellipse((88, 176 + y, 122, 224 + y), rgba("#9ad070"), rgba("#6aa850"), width=3)
    c.ellipse((198, 176 + y, 232, 224 + y), rgba("#9ad070"), rgba("#6aa850"), width=3)
    # 지팡이
    c.line([(236, 290), (224, 168 + y)], rgba("#8a5a34"), 8)
    c.line([(224, 168 + y), (210, 156 + y)], rgba("#8a5a34"), 8)
    # 머리
    c.ellipse((110, 56 + y, 214, 158 + y), rgba("#a8dc80"), rgba("#78b858"), width=3)
    c.dot(140, 104 + y, 7, OUTLINE)
    c.dot(184, 104 + y, 7, OUTLINE)
    c.dot(142, 101 + y, 2.5, (255, 255, 255, 255))
    c.dot(186, 101 + y, 2.5, (255, 255, 255, 255))
    ImageDraw.Draw(c.img).ellipse([v * S for v in (124, 88 + y, 156, 120 + y)], outline=OUTLINE, width=3 * S)
    ImageDraw.Draw(c.img).ellipse([v * S for v in (168, 88 + y, 200, 120 + y)], outline=OUTLINE, width=3 * S)
    c.line([(156, 102 + y), (168, 102 + y)], OUTLINE, 3)
    c.dot(128, 128 + y, 7, rgba("#ff9a9a", 160))
    c.dot(196, 128 + y, 7, rgba("#ff9a9a", 160))
    ImageDraw.Draw(c.img).arc([v * S for v in (150, 118 + y, 174, 136 + y)], 20, 160, fill=OUTLINE, width=3 * S)
    # 흰 눈썹 (할아버지)
    c.line([(128, 82 + y), (150, 84 + y)], (255, 255, 255, 255), 5)
    c.line([(174, 84 + y), (196, 82 + y)], (255, 255, 255, 255), 5)
    return c.final()


sheet = Image.new("RGBA", (640, 320), (0, 0, 0, 0))
sheet.paste(turtle(0), (0, 0))
sheet.paste(turtle(4), (320, 0))
if "turtle_idle" not in FROM_CODEX:
    sheet.save(OUT / "turtle_idle.png")

# 말풍선 (다 자란 작물 위)
c = Canvas(80, 92)
c.poly([(32, 70), (48, 70), (40, 86)], (255, 255, 255, 255), outline=rgba("#6a5040"), width=2, shine=False)
c.ellipse((4, 4, 76, 76), (255, 255, 255, 255), rgba("#eef2f6"), outline=rgba("#6a5040"), width=2.5)
c.save("bubble")

# 물방울 (물이 필요한 작물 위)
c = Canvas(40, 48)
c.poly([(20, 4), (34, 26), (6, 26)], rgba("#9ae0ff"), rgba("#4ab0f0"), width=2.5, shine=False)
c.ellipse((6, 14, 34, 44), rgba("#9ae0ff"), rgba("#3aa0e8"), width=2.5)
c.save("drop")

# 앱 아이콘
icon = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
ImageDraw.Draw(icon).rounded_rectangle((0, 0, 255, 255), radius=56, fill=rgba("#8fd8ff"))
icon.alpha_composite(otter(True).final().resize((192, 224), Image.LANCZOS), (32, 20))
icon.save(OUT.parent.parent / "icon.png")
print("그림 생성 완료:", OUT)


# ----- 밭 가는 소 (임시): 2배 크기 프레임 320x320, 발 (160,296), 왼쪽을 봐요. 2프레임 숨쉬기 -----
def ox(bob):
    c = Canvas(320, 320)
    c.shadow(160, 296, 110, 20, alpha=90)
    body, body_d = rgba("#c8864a"), rgba("#9a5e30")
    y = -bob
    for x in (84, 116, 196, 228):  # 다리
        c.rrect((x - 12, 230 + y * 0.3, x + 12, 298), 8, body_d, rgba("#7a4826"), width=3)
        c.ellipse((x - 14, 284, x + 14, 302), rgba("#5a3a26"), outline=OUTLINE, shine=False)
    c.ellipse((60, 150 + y, 262, 262 + y), body, body_d, width=3)          # 몸통
    c.ellipse((150, 170 + y, 220, 220 + y), rgba("#f4e4c8"), outline=None, shine=False)  # 얼룩
    c.line([(258, 190 + y), (282, 236 + y)], body_d, 6)                    # 꼬리
    c.dot(284, 240 + y, 8, rgba("#5a3a26"))
    # 멍에 (밭 가는 소)
    c.rrect((90, 134 + y, 150, 154 + y), 8, rgba("#a87440"), rgba("#865830"), width=3)
    # 머리
    c.ellipse((30, 96 + y, 130, 196 + y), body, body_d, width=3)
    c.poly([(40, 112 + y), (16, 92 + y), (22, 84 + y), (52, 104 + y)], rgba("#fff4dc"), rgba("#e0d0b0"), width=2)
    c.poly([(116, 104 + y), (140, 80 + y), (148, 88 + y), (124, 114 + y)], rgba("#fff4dc"), rgba("#e0d0b0"), width=2)
    c.ellipse((22, 100 + y, 44, 120 + y), body_d, outline=OUTLINE, width=2, shine=False)  # 귀
    c.ellipse((30, 146 + y, 104, 194 + y), rgba("#f8c8b0"), rgba("#e0a088"), width=3)      # 코
    c.dot(52, 170 + y, 4, OUTLINE)
    c.dot(82, 170 + y, 4, OUTLINE)
    c.dot(56, 132 + y, 6, OUTLINE)
    c.dot(98, 132 + y, 6, OUTLINE)
    c.dot(57, 130 + y, 2, (255, 255, 255, 255))
    c.dot(99, 130 + y, 2, (255, 255, 255, 255))
    c.dot(44, 150 + y, 6, rgba("#ff9a9a", 150))
    c.dot(112, 150 + y, 6, rgba("#ff9a9a", 150))
    return c.final()


if "ox_idle" not in FROM_CODEX:
    sheet = Image.new("RGBA", (640, 320), (0, 0, 0, 0))
    sheet.paste(ox(0), (0, 0))
    sheet.paste(ox(4), (320, 0))
    sheet.save(OUT / "ox_idle.png")


# ----- 꾸미기 아이콘, 닭장, 축사, 닭, 젖소, 달걀, 우유, 새 요리 (임시) -----
def move_arrows(c):
    for (a, b) in (((48, 18), (48, 78)), ((18, 48), (78, 48))):
        c.line([a, b], (255, 255, 255, 255), 7)
    for tip, pts in (((48, 14), [(36, 28), (60, 28)]), ((48, 82), [(36, 68), (60, 68)]),
                     ((14, 48), [(28, 36), (28, 60)]), ((82, 48), [(68, 36), (68, 60)])):
        c.poly([tip] + pts, (255, 255, 255, 255), outline=OUTLINE, width=2, shine=False)


badge("icon_move", rgba("#ffd08a"), rgba("#f0a040"), move_arrows)


def quest_paper(c):
    """하루 할 일: 종이 위에 체크 표시 두 줄"""
    c.rrect((26, 18, 70, 80), 6, rgba("#fffaf0"), rgba("#f0e2c4"))
    for y in (36, 56):
        c.line([(33, y), (38, y + 5), (46, y - 5)], rgba("#4caf50"), 4)
        c.line([(51, y), (63, y)], rgba("#c8a878"), 3.5)
    c.ellipse((58, 62, 80, 84), rgba("#ff8a70"), rgba("#e05a40"))


badge("icon_quest", rgba("#ffe27a"), rgba("#f0b030"), quest_paper)


def gear(c):
    """설정: 톱니바퀴"""
    pts = []
    for i in range(16):
        r = 32 if i % 2 == 0 else 24
        a = math.radians(i * 22.5 + 11.25)
        pts.append((48 + math.cos(a) * r, 48 + math.sin(a) * r))
    c.poly(pts, rgba("#ffffff"), rgba("#e0e4ea"), outline=OUTLINE, width=2)
    c.ellipse((38, 38, 58, 58), rgba("#b8c4d0"), rgba("#8a98a8"), outline=OUTLINE, width=2, shine=False)


badge("icon_settings", rgba("#c8d8e8"), rgba("#7a94b0"), gear)

wood = ((rgba("#e8b878"), rgba("#c8945a")), (rgba("#c8945a"), rgba("#a87440")), (rgba("#a87440"), rgba("#865830")))
red = ((rgba("#ff8a70"), rgba("#e05a40")), (rgba("#d85a40"), rgba("#b04030")), (rgba("#c04a34"), rgba("#963828")))


def roof(c, cx, base_y, hw, hh, h, col_a, col_b):
    """박공 지붕: 앞쪽 두 면"""
    ridge_l, ridge_r = (cx - hw * 0.5, base_y - h - hh * 0.5 - 40), (cx + hw * 0.5, base_y - h + hh * 0.5 - 40)
    c.poly([(cx - hw - 8, base_y - h), (cx + 8, base_y + hh - h + 8), ridge_r, ridge_l], col_a, col_b, width=4)
    c.poly([(cx + 8, base_y + hh - h + 8), (cx + hw + 8, base_y - h), ridge_r], col_b, col_b, width=4, shine=False)


# 닭장: 작은 나무 상자 집 + 빨간 지붕 + 둥근 문
c = Canvas(256, 320)
c.shadow(128, 276, 110, 48, alpha=80)
iso_box(c, 128, 272, 90, 45, 70, *wood)
roof(c, 128, 272, 90, 45, 70, rgba("#ff8a70"), rgba("#d85a40"))
c.ellipse((70, 222, 102, 262), rgba("#5a3a26"), outline=OUTLINE, width=3, shine=False)
c.line([(60, 268), (120, 296)], rgba("#a87440"), 6)
c.save("coop")

# 축사: 더 큰 빨간 헛간 + 흰 X 문
c = Canvas(256, 320)
c.shadow(128, 280, 120, 52, alpha=80)
iso_box(c, 128, 276, 104, 52, 104, *red)
roof(c, 128, 276, 104, 52, 104, rgba("#8a5a3a"), rgba("#6a4028"))
c.poly([(58, 268), (102, 290), (102, 224), (58, 202)], rgba("#7a3a28"), outline=(255, 255, 255, 255), width=4, shine=False)
c.line([(58, 202), (102, 290)], (255, 255, 255, 255), 4)
c.line([(58, 268), (102, 224)], (255, 255, 255, 255), 4)
c.save("barn")


def chicken(bob):
    c = Canvas(320, 320)
    c.shadow(160, 296, 70, 16, alpha=90)
    y = -bob
    c.line([(140, 260), (136, 296)], rgba("#f0a030"), 8)
    c.line([(176, 260), (180, 296)], rgba("#f0a030"), 8)
    c.ellipse((90, 150 + y, 240, 270 + y), (255, 255, 255, 255), rgba("#e8e0d0"), width=4)   # 몸
    c.poly([(220, 170 + y), (262, 140 + y), (250, 200 + y)], (255, 255, 255, 255), rgba("#e8e0d0"), width=4)  # 꼬리
    c.ellipse((80, 90 + y, 170, 180 + y), (255, 255, 255, 255), rgba("#eee8dc"), width=4)   # 머리
    c.ellipse((106, 68 + y, 132, 98 + y), rgba("#ff5a4a"), rgba("#d83a2a"), width=3)         # 볏
    c.ellipse((124, 64 + y, 150, 96 + y), rgba("#ff5a4a"), rgba("#d83a2a"), width=3)
    c.poly([(80, 130 + y), (54, 140 + y), (80, 150 + y)], rgba("#ffb030"), rgba("#f08a20"), width=3)  # 부리
    c.dot(108, 124 + y, 7, OUTLINE)
    c.dot(110, 121 + y, 2.4, (255, 255, 255, 255))
    c.dot(132, 146 + y, 8, rgba("#ff9a9a", 150))
    c.ellipse((150, 190 + y, 210, 236 + y), rgba("#f4ece0"), outline=OUTLINE, width=3, shine=False)  # 날개
    return c.final()


def cow(bob):
    c = Canvas(320, 320)
    c.shadow(160, 296, 110, 20, alpha=90)
    y = -bob
    for x in (84, 116, 196, 228):
        c.rrect((x - 12, 230, x + 12, 298), 8, (255, 255, 255, 255), rgba("#e0d8cc"), width=3)
        c.ellipse((x - 14, 284, x + 14, 302), rgba("#5a3a26"), outline=OUTLINE, shine=False)
    c.ellipse((60, 150 + y, 262, 262 + y), (255, 255, 255, 255), rgba("#e8e0d4"), width=3)
    for box in ((150, 160, 200, 200), (200, 200, 240, 236), (96, 210, 130, 240)):
        c.ellipse((box[0], box[1] + y, box[2], box[3] + y), rgba("#3a2a24"), outline=None, shine=False)
    c.ellipse((170, 246 + y, 210, 270 + y), rgba("#ffb0c0"), rgba("#e890a0"), width=2)  # 젖
    c.ellipse((30, 96 + y, 130, 196 + y), (255, 255, 255, 255), rgba("#e8e0d4"), width=3)
    c.ellipse((70, 100 + y, 110, 130 + y), rgba("#3a2a24"), outline=None, shine=False)
    c.poly([(44, 106 + y), (30, 90 + y), (40, 86 + y), (54, 102 + y)], rgba("#fff4dc"), rgba("#e0d0b0"), width=2)
    c.poly([(112, 102 + y), (124, 86 + y), (132, 92 + y), (120, 108 + y)], rgba("#fff4dc"), rgba("#e0d0b0"), width=2)
    c.ellipse((30, 146 + y, 104, 194 + y), rgba("#f8c8d0"), rgba("#e0a0b0"), width=3)
    c.dot(52, 170 + y, 4, OUTLINE)
    c.dot(82, 170 + y, 4, OUTLINE)
    c.dot(56, 132 + y, 6, OUTLINE)
    c.dot(98, 132 + y, 6, OUTLINE)
    c.dot(57, 130 + y, 2, (255, 255, 255, 255))
    c.dot(99, 130 + y, 2, (255, 255, 255, 255))
    return c.final()


for name, fn in (("chicken_idle", chicken), ("cow_idle", cow)):
    if name not in FROM_CODEX:
        sheet = Image.new("RGBA", (640, 320), (0, 0, 0, 0))
        sheet.paste(fn(0), (0, 0))
        sheet.paste(fn(4), (320, 0))
        sheet.save(OUT / f"{name}.png")

c = Canvas(96, 96)
c.shadow(48, 84, 24, 6)
c.ellipse((26, 18, 70, 82), rgba("#fff4e4"), rgba("#f0dcc0"), width=3)
c.save("item_egg")

c = Canvas(96, 96)
c.shadow(48, 86, 24, 6)
c.poly([(30, 34), (66, 34), (70, 84), (26, 84)], (255, 255, 255, 255), rgba("#dde8f0"), width=3)
c.poly([(34, 14), (62, 14), (66, 34), (30, 34)], rgba("#7ab8f0"), rgba("#4a90d0"), width=3)
c.rrect((32, 46, 64, 70), 6, rgba("#9ad070"), shine=False, width=2)
c.save("item_milk")

dish("item_fried_egg", (255, 255, 255, 255), rgba("#f0ece0"), [(48, 44, rgba("#ffc030")), (48, 44, rgba("#ffb020"))])
dish("item_potato_gratin", rgba("#f8d890"), rgba("#d8a050"), [(40, 42, rgba("#c87830")), (56, 45, rgba("#fff0c0"))])
dish("item_pumpkin_pudding", rgba("#ffc060"), rgba("#f09020"), [(48, 42, rgba("#fff4dc")), (56, 46, rgba("#a05a20"))])
# Lv6~10 작물 요리 (임시)
dish("item_grilled_corn", rgba("#ffe070"), rgba("#e0a020"), [(38, 44, rgba("#8a5a20")), (50, 42, rgba("#fff0a0")), (60, 46, rgba("#8a5a20"))])
dish("item_corn_soup", rgba("#fff0a0"), rgba("#f0c850"), [(42, 43, rgba("#ffc020")), (54, 46, rgba("#ffc020")), (48, 41, rgba("#7cc650"))])
dish("item_strawberry_milk", rgba("#ffd0dc"), rgba("#f09ab0"), [(42, 43, rgba("#e83040")), (55, 45, rgba("#ffffff"))])
dish("item_strawberry_cake", rgba("#fffaf4"), rgba("#f0e0d0"), [(38, 43, rgba("#e83040")), (50, 41, rgba("#e83040")), (60, 45, rgba("#e83040"))])
dish("item_watermelon_punch", rgba("#ffb0b0"), rgba("#f07070"), [(40, 43, rgba("#ff4050")), (54, 45, rgba("#ff4050")), (48, 41, rgba("#7cc650"))])
dish("item_kimchi", rgba("#ff8a50"), rgba("#d84a20"), [(40, 43, rgba("#fff0d0")), (54, 45, rgba("#a8d860")), (48, 40, rgba("#fff0d0"))])
dish("item_ginseng_porridge", rgba("#fbf4e0"), rgba("#e4d4a8"), [(42, 43, rgba("#e8c890")), (55, 45, rgba("#e03030")), (48, 41, rgba("#7cc650"))])
