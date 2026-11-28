"""레벨 11~20 임시 그림: 연구소, 얼굴 그림 3장(부엉이, 비버, 다람쥐), 작물 10종, 요리 12종, 스프링클러 2종.
실행: python3 tools/make_art_lv20.py  (make_art.py 의 도우미만 가져와 써요. Codex 그림이 오면 같은 이름으로 바꿔요)
"""
import ast
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
_src = (ROOT / "tools" / "make_art.py").read_text(encoding="utf-8")
_tree = ast.parse(_src)
_fns = ("rgba", "lerp", "mound", "leaf", "stage0", "stage1", "stage2", "dish", "iso_box")
_keep = [n for n in _tree.body if isinstance(n, (ast.Import, ast.ImportFrom, ast.ClassDef))
         or (isinstance(n, ast.FunctionDef) and n.name in _fns)
         or (isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets))]
ns = {"__file__": str(ROOT / "tools" / "make_art.py")}
exec(compile(ast.Module(body=_keep, type_ignores=[]), "make_art_helpers", "exec"), ns)
Canvas1, rgba, OUTLINE, S, OUT, FROM_CODEX = ns["Canvas"], ns["rgba"], ns["OUTLINE"], ns["S"], ns["OUT"], ns["FROM_CODEX"]
leaf, mound, stage0, stage1, stage2, iso_box = ns["leaf"], ns["mound"], ns["stage0"], ns["stage1"], ns["stage2"], ns["iso_box"]
WHITE = (255, 255, 255, 255)
LEAF, LEAF_D = rgba("#8fdc5a"), rgba("#4fa83a")
ns["LEAF"], ns["LEAF_D"] = LEAF, LEAF_D


def Canvas2(w, h):
    cv = Canvas1(w, h)
    cv.x2 = True
    return cv


def save(c, name):
    if name not in FROM_CODEX:
        c.final().save(OUT / f"{name}.png")


# ---------------- 작물: 열매 모양만 다르게 ----------------
def fruits(c, pts, r, a, b):
    for x, y in pts:
        c.ellipse((x - r, y - r, x + r, y + r), rgba(a), rgba(b))


def tomato(c):
    c.shadow(48, 86, 28, 6); mound(c)
    c.line([(48, 76), (48, 26)], LEAF_D, 3)
    for ang, y in ((150, 60), (30, 50), (160, 38), (20, 30)):
        leaf(c, 48, y, ang, 24, 7)
    fruits(c, ((34, 52), (60, 46), (46, 66)), 10, "#ff6a50", "#d83020")


def carrot(c):
    c.shadow(48, 86, 24, 6); mound(c)
    for ang in (130, 105, 80, 55):
        leaf(c, 48, 62, ang, 30, 5)
    c.poly([(36, 60), (60, 60), (48, 92)], rgba("#ffa040"), rgba("#e07010"), width=2)


def sweet_potato(c):
    c.shadow(48, 86, 30, 6); mound(c)
    for ang in (160, 120, 60, 20):
        leaf(c, 48, 64, ang, 26, 9)
    for x, y in ((22, 68), (52, 70)):
        c.ellipse((x, y, x + 26, y + 15), rgba("#c070a8"), rgba("#8a3a78"))


def pepper(c):
    c.shadow(48, 86, 26, 6); mound(c)
    c.line([(48, 76), (48, 30)], LEAF_D, 3)
    for ang, y in ((150, 56), (30, 46), (160, 36), (20, 30)):
        leaf(c, 48, y, ang, 22, 7)
    for x, y in ((34, 44), (58, 50), (44, 58)):
        c.poly([(x - 5, y), (x + 5, y), (x + 1, y + 22)], rgba("#ff4030"), rgba("#c01810"), width=2)


def rice(c):
    c.shadow(48, 86, 26, 6); mound(c)
    for k, ang in enumerate((120, 100, 80, 60)):
        a = math.radians(ang)
        tip = (48 + math.cos(a) * 52, 78 - math.sin(a) * 52)
        c.line([(48, 78), tip], LEAF_D, 3)
        for t in range(4):
            c.dot(tip[0] - math.cos(a) * t * 5 + 3, tip[1] + math.sin(a) * t * 5 + 2, 3, rgba("#f0d060"))


def blueberry(c):
    c.shadow(48, 86, 30, 6)
    for box in ((16, 40, 56, 84), (40, 36, 80, 84)):
        c.ellipse(box, LEAF, LEAF_D)
    fruits(c, ((30, 54), (44, 62), (58, 50), (66, 64), (38, 72)), 6, "#6a7ae0", "#3a3a9a")


def melon(c):
    c.shadow(48, 88, 34, 7)
    leaf(c, 24, 64, 160, 22, 9); leaf(c, 72, 64, 20, 22, 9)
    c.ellipse((20, 48, 76, 90), rgba("#c8e890"), rgba("#88b850"))
    for k in range(4):
        c.line([(26 + k * 14, 56), (30 + k * 12, 84)], rgba("#f4f8e0"), 2)


def sunflower(c):
    c.shadow(48, 86, 22, 6); mound(c)
    c.line([(48, 78), (48, 30)], LEAF_D, 4)
    leaf(c, 48, 60, 150, 22, 8); leaf(c, 48, 52, 30, 22, 8)
    for k in range(10):
        a = k * math.pi / 5
        c.ellipse((48 + math.cos(a) * 14 - 7, 24 + math.sin(a) * 14 - 7, 48 + math.cos(a) * 14 + 7, 24 + math.sin(a) * 14 + 7),
                  rgba("#ffd030"), rgba("#f0a010"), width=1.5, shine=False)
    c.ellipse((38, 14, 58, 34), rgba("#8a5a2a"), rgba("#5a3a1a"))


def grape(c):
    c.shadow(48, 86, 24, 6)
    c.rrect((44, 24, 52, 82), 3, rgba("#a8744a"), rgba("#7c5030"), width=2)
    leaf(c, 48, 30, 150, 22, 9); leaf(c, 48, 30, 30, 22, 9)
    for row, n in enumerate((4, 3, 2, 1)):
        for k in range(n):
            x = 48 - (n - 1) * 6 + k * 12
            c.ellipse((x - 6, 40 + row * 10 - 6, x + 6, 40 + row * 10 + 6), rgba("#b070e0"), rgba("#6a2aa0"), width=1.5)


def peach(c):
    c.shadow(48, 86, 30, 6)
    c.rrect((44, 50, 52, 84), 3, rgba("#a8744a"), rgba("#7c5030"), width=2)
    c.ellipse((14, 14, 82, 62), LEAF, LEAF_D)
    fruits(c, ((30, 44), (60, 40), (46, 56)), 10, "#ffc0a0", "#f07a70")


CROPS = {"tomato": tomato, "carrot": carrot, "sweet_potato": sweet_potato, "pepper": pepper, "rice": rice,
         "blueberry": blueberry, "melon": melon, "sunflower": sunflower, "grape": grape, "peach": peach}
for name, ripe in CROPS.items():
    sheet = Image.new("RGBA", (96 * 4, 96), (0, 0, 0, 0))
    for i, fn in enumerate((stage0, stage1, stage2, ripe)):
        c = Canvas1(96, 96)
        fn(c)
        sheet.paste(c.final(), (i * 96, 0))
    if f"crop_{name}" not in FROM_CODEX:
        sheet.save(OUT / f"crop_{name}.png")
    c = Canvas2(96, 96)
    ripe(c)
    save(c, f"item_{name}")

# ---------------- 요리 (그릇 + 색) ----------------
ns["Canvas"] = Canvas2
dish = ns["dish"]
R = rgba
for name, a, b, tops in (
        ("tomato_soup", "#ff6a50", "#d83020", ["#ffffff", "#7cc650"]),
        ("veggie_stir_fry", "#b8e070", "#78b040", ["#ffa040", "#f2f8d0"]),
        ("roast_sweet_potato", "#c070a8", "#8a3a78", ["#ffd070", "#ffd070"]),
        ("spicy_stir_fry", "#ff6030", "#c02010", ["#f0d890", "#7cc650"]),
        ("fried_rice", "#f8d878", "#e0b040", ["#ffa040", "#7cc650", "#ffffff"]),
        ("yogurt", "#ffffff", "#ece8e0", ["#ff9ab8"]),
        ("gochujang", "#d03020", "#901808", ["#ffffff"]),
        ("blueberry_jam", "#6a5ad0", "#3a2a8a", ["#ffffff"]),
        ("melon_bingsu", "#d8f8c0", "#a8e090", ["#ffffff", "#ff9ab8"]),
        ("roasted_seeds", "#9a7448", "#6a4a2a", ["#f0e0c0", "#f0e0c0"]),
        ("grape_ade", "#c890f0", "#8a4ac0", ["#ffffff", "#7cc650"]),
        ("peach_pie", "#f8c890", "#d89050", ["#ffb0a0", "#ffb0a0", "#ffffff"])):
    tp = [(40 + k * 8, 43 + (k % 2) * 2, R(col)) for k, col in enumerate(tops)]
    dish(f"item_{name}", R(a), R(b), tp)

# ---------------- 스프링클러 (96x96 -> 192, 밑동 (48, 72)) ----------------
for name, big in (("deco_sprinkler", False), ("deco_sprinkler2", True)):
    c = Canvas2(96, 96)
    c.shadow(48, 74, 22 if not big else 28, 6)
    c.rrect((36, 62, 60, 76), 4, R("#8a9aa8"), R("#5a6a78"), width=2.5)
    c.rrect((44, 30 if big else 40, 52, 66), 3, R("#b8c4cc"), R("#7a8894"), width=2.5)
    c.ellipse((34, 22 if big else 32, 62, 40 if big else 48), R("#5fb4f5") if not big else R("#ffd040"), R("#3a90d0") if not big else R("#e0a010"), width=2.5)
    for k in range(6 if big else 4):
        a = math.pi * (0.15 + 0.7 * k / (5 if big else 3))
        x0, y0 = 48, (28 if big else 38)
        for t in range(3):
            c.dot(x0 - math.cos(a) * (16 + t * 9), y0 - math.sin(a) * (8 + t * 6) + t * 4, 2.5, R("#7ad0ff"))
    save(c, name)

# ---------------- 연구소 (256x320, 칸 중심 (128, 272)) ----------------
c = Canvas1(256, 320)
c.shadow(128, 276, 110, 48, alpha=80)
wall = ((R("#f4ecd8"), R("#e0d0b0")), (R("#d8c8a8"), R("#b8a480")), (R("#c0ac88"), R("#9a8664")))
iso_box(c, 128, 272, 92, 46, 96, *wall)
# 둥근 지붕 (천문대)
c.ellipse((52, 86, 204, 196), R("#7a8ad8"), R("#4a58a8"), width=4)
c.rrect((118, 84, 138, 150), 6, R("#e8e8f0"), R("#b8b8c8"), width=3)  # 지붕 창
c.line([(140, 96), (196, 52)], R("#8a6a3a"), 10)  # 망원경
c.ellipse((186, 40, 208, 62), R("#f0d070"), R("#c09030"), width=3)
# 문과 창문
c.poly([(110, 280), (130, 290), (130, 240), (110, 230)], R("#8a5a34"), R("#6a4024"), width=3, shine=False)
c.poly([(156, 252), (182, 239), (182, 214), (156, 227)], R("#bfe4ff"), R("#7ab8e8"), width=3, shine=False)
# 플라스크 간판
c.ellipse((60, 224, 86, 250), R("#9af0a0"), R("#40b060"), width=3)
c.rrect((68, 208, 78, 228), 2, R("#e8f4ff"), width=2.5, shine=False)
save(c, "lab")


# ---------------- 얼굴 그림 (256 -> 512) ----------------
def eyes(c, x0, x1, y, r=7):
    for x in (x0, x1):
        c.dot(x, y, r, OUTLINE)
        c.dot(x + 2, y - 2, r * 0.35, WHITE)


c = Canvas2(256, 256)  # 부엉이 박사
c.ellipse((8, 8, 248, 248), R("#e8e0ff"), R("#c8c0f0"), width=3, shine=False)
c.ellipse((54, 120, 202, 250), R("#b08a60"), R("#8a6440"), width=3)
c.ellipse((84, 150, 172, 240), R("#f0e0c0"), R("#d8c098"), width=2, shine=False)
c.ellipse((56, 40, 200, 170), R("#b08a60"), R("#8a6440"), width=3)
c.poly([(64, 64), (76, 22), (100, 52)], R("#8a6440"), width=3, shine=False)
c.poly([(192, 64), (180, 22), (156, 52)], R("#8a6440"), width=3, shine=False)
for x in (100, 156):
    c.ellipse((x - 30, 76, x + 30, 136), R("#fff8e8"), R("#f0e4c8"), width=3, shine=False)
eyes(c, 100, 156, 106, 12)
ImageDraw.Draw(c.img).ellipse([v * S for v in (66, 72, 134, 140)], outline=OUTLINE, width=4 * S)
ImageDraw.Draw(c.img).ellipse([v * S for v in (122, 72, 190, 140)], outline=OUTLINE, width=4 * S)
c.poly([(118, 134), (138, 134), (128, 156)], R("#ffb030"), R("#e08010"), width=2.5)
c.rrect((96, 30, 160, 46), 4, R("#3a3a5a"), shine=False, width=2.5)  # 학사모
c.poly([(80, 36), (128, 18), (176, 36), (128, 52)], R("#4a4a6a"), R("#2a2a4a"), width=2.5, shine=False)
save(c, "portrait_owl")

c = Canvas2(256, 256)  # 비버 목수
c.ellipse((8, 8, 248, 248), R("#ffe8c8"), R("#f8d4a0"), width=3, shine=False)
c.ellipse((50, 130, 206, 250), R("#a86a3a"), R("#7a4a24"), width=3)
c.ellipse((62, 40, 194, 176), R("#b87a44"), R("#8a5830"), width=3)
c.ellipse((62, 40, 96, 74), R("#8a5830"), width=3)
c.ellipse((160, 40, 194, 74), R("#8a5830"), width=3)
c.ellipse((92, 110, 164, 164), R("#e8c898"), R("#c8a070"), width=2.5, shine=False)
eyes(c, 104, 152, 98)
c.dot(128, 120, 8, OUTLINE)
c.rrect((116, 138, 140, 160), 3, WHITE, R("#e0e0e0"), width=2.5, shine=False)
c.line([(128, 140), (128, 158)], OUTLINE, 2)
c.rrect((70, 32, 186, 56), 10, R("#ffc020"), R("#e09000"), width=3)  # 안전모
c.poly([(176, 200), (232, 160), (240, 172), (184, 212)], R("#c8a070"), R("#8a6440"), width=2.5)  # 망치 자루
c.rrect((222, 140, 250, 176), 4, R("#8a9aa8"), R("#5a6a78"), width=2.5)
save(c, "portrait_beaver")

c = Canvas2(256, 256)  # 다람쥐 꼬마
c.ellipse((8, 8, 248, 248), R("#e8f8d8"), R("#c8eab0"), width=3, shine=False)
c.ellipse((150, 40, 240, 220), R("#e09050"), R("#b86a30"), width=3)  # 꼬리
c.ellipse((60, 140, 190, 250), R("#e09050"), R("#b86a30"), width=3)
c.ellipse((90, 160, 160, 240), R("#fff0d8"), R("#f0d8b0"), width=2, shine=False)
c.ellipse((60, 50, 190, 170), R("#e8a060"), R("#c07838"), width=3)
c.poly([(70, 70), (78, 24), (104, 58)], R("#c07838"), width=3, shine=False)
c.poly([(180, 70), (172, 24), (146, 58)], R("#c07838"), width=3, shine=False)
c.ellipse((96, 116, 154, 160), R("#fff0d8"), R("#f0d8b0"), width=2, shine=False)
eyes(c, 102, 148, 104, 9)
c.dot(125, 124, 6, OUTLINE)
c.dot(84, 128, 9, R("#ff9a9a", 170))
c.dot(166, 128, 9, R("#ff9a9a", 170))
c.ellipse((100, 178, 136, 214), R("#a86a3a"), R("#7a4a24"), width=2.5)  # 도토리
c.ellipse((98, 172, 138, 190), R("#8a5830"), width=2.5, shine=False)
save(c, "portrait_squirrel")
print("lv20 art done")
