"""임시 픽셀 그림 생성기.

실행: python3 tools/make_art.py  (Pillow 필요: pip install pillow)
모든 그림은 16x16 픽셀(집은 48x48)이며 이 스크립트가 직접 그립니다.
나중에 진짜 그림이 생기면 assets/art 안의 png 파일만 바꾸면 됩니다.
"""
from pathlib import Path
from PIL import Image
import random

OUT = Path(__file__).resolve().parent.parent / "assets" / "art"
OUT.mkdir(parents=True, exist_ok=True)


def from_rows(rows, palette):
    h = len(rows)
    w = min(max(len(r) for r in rows), 16)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if x < w and ch in palette:
                img.putpixel((x, y), palette[ch])
    return img


def save(img, name):
    img.save(OUT / f"{name}.png")


def noise_tile(base, dots, seed):
    rnd = random.Random(seed)
    img = Image.new("RGBA", (16, 16), base)
    for color, count in dots:
        for _ in range(count):
            img.putpixel((rnd.randrange(16), rnd.randrange(16)), color)
    return img


# ---------- 바닥 ----------
save(noise_tile((106, 176, 76, 255), [((88, 150, 62, 255), 18), ((132, 198, 96, 255), 10)], 1), "grass")
soil = noise_tile((150, 104, 66, 255), [((126, 86, 54, 255), 20), ((170, 122, 80, 255), 8)], 2)
for x in range(16):  # 밭고랑 느낌
    for y in (4, 10):
        soil.putpixel((x, y), (120, 82, 50, 255))
save(soil, "soil")
wet = noise_tile((96, 66, 44, 255), [((80, 54, 36, 255), 20), ((112, 78, 52, 255), 8)], 3)
for x in range(16):
    for y in (4, 10):
        wet.putpixel((x, y), (72, 48, 32, 255))
save(wet, "soil_wet")
save(noise_tile((214, 190, 140, 255), [((196, 172, 124, 255), 14)], 4), "path")
water = noise_tile((70, 140, 200, 255), [((96, 168, 222, 255), 10), ((58, 120, 180, 255), 10)], 5)
save(water, "water")

# ---------- 해달 (주인공) ----------
P = {
    "o": (40, 26, 20, 255),     # 외곽선
    "b": (128, 84, 56, 255),    # 몸
    "d": (100, 64, 42, 255),    # 그림자
    "f": (226, 204, 170, 255),  # 얼굴
    "e": (20, 14, 12, 255),     # 눈, 코
    "p": (232, 150, 150, 255),  # 볼
    "h": (220, 120, 60, 255),   # 밀짚모자 끈
    "y": (236, 200, 96, 255),   # 밀짚모자
}
otter_down = [
    "....oyyyyyo.....",
    "...oyyyyyyyo....",
    "..ohhhhhhhhho...",
    "..obffffffbo....",
    "..offeffeffo....",
    "..offpeepffo....",
    "...offffffo.....",
    "..obbffffbbo....",
    ".obbbffffbbbo...",
    ".obdbbbbbbdbo...",
    "..obbbbbbbbo....",
    "..obbbbbbbbo..oo",
    "..obdbbbbdbo.obo",
    "...obbbbbbooobo.",
    "...obo..obobbo..",
    "...oo....oooo...",
]
otter_up = [
    "....oyyyyyo.....",
    "...oyyyyyyyo....",
    "..ohhhhhhhhho...",
    "..obbbbbbbbo....",
    "..obbbbbbbbo....",
    "..obbbbbbbbo....",
    "...obbbbbbo.....",
    "..obbbbbbbbo....",
    ".obbbbbbbbbbo...",
    ".obdbbbbbbdbo...",
    "..obbbbbbbbo....",
    "..obbbbbbbbo....",
    "..obdbbbbdbo....",
    "...obbbbbbo.oo..",
    "...obo..obobbo..",
    "...oo....oooo...",
]
otter_side = [
    ".....oyyyyyo....",
    "....oyyyyyyyo...",
    "...ohhhhhhhhho..",
    "....obbbbffo....",
    "....obbbfeffo...",
    "....obbbffpeo...",
    ".....obbfffo....",
    "....obbbffbo....",
    "...obbbbffbo....",
    "...obdbbbbbo....",
    "oo.obbbbbbbo....",
    "obooobbbbbbo....",
    ".obbbbbbbdbo....",
    "..ooobbbbbo.....",
    "....obo.obo.....",
    "....oo..oo......",
]
for name, rows in (("otter_down", otter_down), ("otter_up", otter_up), ("otter_side", otter_side)):
    save(from_rows(rows, P), name)

# ---------- 장애물 ----------
O = {
    "o": (30, 40, 24, 255), "g": (40, 100, 36, 255), "l": (70, 140, 50, 255),
    "w": (110, 72, 44, 255), "W": (150, 104, 64, 255), "r": (220, 190, 140, 255),
    "s": (120, 120, 128, 255), "S": (160, 160, 168, 255), "k": (80, 80, 90, 255),
    "y": (250, 236, 120, 255),
}
save(from_rows([
    "................", "................", "................", "................",
    "......y.........", ".....yoy..l.....", "...l..y..lg.y...", "..lg..gl.lg.yoy.",
    "..ogl.glgllgoyo.", "...oglgglglgo...", "...ogglgglggo...", "....ooooooooo...",
    "................", "................", "................", "................",
], O), "weed")
save(from_rows([
    "................", "................", "................", "................",
    "................", "....oooooooo....", "...oWrrrrrrWo...", "...owWrrrrWwo...",
    "...owwWWWWwwo...", "...owwwwwwwwo...", "...owwwwwwwwo...", "..oowwwwwwwwoo..",
    ".owwoowwwwoowwo.", ".oo..oooooo..oo.", "................", "................",
], O), "stump")
save(from_rows([
    "................", "................", "................", "................",
    "......oooo......", "....ooSSSsoo....", "...oSSSSsssso...", "..oSSSSssssssso..",
    "..oSSsssssssko..", ".oSssssssssskko.", ".osssssssssskko.", ".osssssssskkkko.",
    "..oksssskkkkko..", "...oooooooooo...", "................", "................",
], O), "rock")

# ---------- 작물 (4단계: 씨앗, 새싹, 자라는 중, 다 자람) ----------
C = {
    "g": (70, 150, 60, 255), "l": (120, 200, 90, 255), "o": (30, 50, 24, 255),
    "s": (90, 60, 36, 255),
    "t": (240, 236, 230, 255), "T": (180, 110, 190, 255),  # 순무
    "p": (190, 150, 100, 255), "P": (150, 110, 70, 255),   # 감자
    "u": (240, 150, 50, 255), "U": (200, 110, 30, 255),    # 호박
}
blank = ["................"] * 16


def stage(rows):
    return from_rows(rows, C)


seed = blank[:10] + ["......s..s......", ".......s..s.....", "................"] + blank[:3]
sprout = blank[:8] + ["......l.l.......", ".......g........", ".......g........", "................"] + blank[:4]
crops = {
    "turnip": [
        seed, sprout,
        blank[:5] + ["....l.....l.....", ".....lg..gl.....", "......lggl......", ".......gg.......",
                     "......lggl......", ".......gg.......", "................"] + blank[:4],
        blank[:2] + ["...l...l...l....", "....lg.lg.gl....", ".....lgggggl....", "......lgggl.....",
                     ".......ggg......", "......otTTo.....", ".....otttTTo....", ".....otttttTo...",
                     ".....otttttto...", "......otttto....", ".......otto.....", "........o......."] + blank[:2],
    ],
    "potato": [
        seed, sprout,
        blank[:4] + ["......l.l.......", "....lglglgl.....", "...lgggggggl....", "....lgggggl.....",
                     ".....lgggl......", "......ggg.......", ".......g........", "................"] + blank[:4],
        blank[:1] + ["....l..l..l.....", "...lgllglllgl...", "..lgggggggggl...", "...lgggggggl....",
                     "....lgggggl.....", "......ggg.......", "....oo.g.oo.....", "...oppo.opPo....",
                     "...oppPoopPPo...", "....ooo.oooo....", "......ooo.......", ".....oppPo......",
                     "......ooo......."] + blank[:2],
    ],
    "pumpkin": [
        seed, sprout,
        blank[:5] + ["...ll.....ll....", "....lg...gl.....", ".....lgggl......", "...lggg.gggl....",
                     "....l.ggg.l.....", ".......g........", "................"] + blank[:4],
        blank[:2] + ["..ll....ll......", "...lg..gl.......", "....lgggl.......", ".......sg.......",
                     ".....ooso.oo....", "....ouuoouuuo...", "...ouuUuuUuuuo..", "...ouuUuuUuuuo..",
                     "...ouuUuuUuuUo..", "...ouUUuuUuUUo..", "....oUUUUUUUo...", ".....ooooooo...."] + blank[:2],
    ],
}
for crop, stages in crops.items():
    sheet = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    for i, rows in enumerate(stages):
        sheet.paste(stage(rows), (i * 16, 0))
    save(sheet, f"crop_{crop}")
    save(stage(stages[3]), f"item_{crop}")

# ---------- 집, 울타리 ----------
H = {
    "o": (40, 30, 28, 255), "r": (196, 80, 64, 255), "R": (150, 56, 48, 255),
    "w": (236, 220, 190, 255), "W": (206, 188, 156, 255), "d": (120, 78, 48, 255),
    "g": (130, 190, 220, 255), "c": (90, 60, 40, 255),
}
house = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
for y in range(4, 22):  # 지붕
    half = 6 + (y - 4) * 1
    for x in range(24 - half, 24 + half):
        if 0 <= x < 48:
            edge = x in (24 - half, 24 + half - 1) or y == 21
            house.putpixel((x, y), H["o"] if edge else (H["R"] if (y + x) % 4 == 0 else H["r"]))
for y in range(22, 46):  # 벽
    for x in range(5, 43):
        edge = x in (5, 42) or y == 45
        house.putpixel((x, y), H["o"] if edge else (H["W"] if y % 6 == 0 else H["w"]))
for y in range(32, 45):  # 문
    for x in range(20, 28):
        house.putpixel((x, y), H["o"] if x in (20, 27) or y == 32 else H["d"])
for wx in (9, 32):  # 창문
    for y in range(27, 34):
        for x in range(wx, wx + 7):
            house.putpixel((x, y), H["o"] if x in (wx, wx + 6) or y in (27, 33) else H["g"])
for y in range(2, 12):  # 굴뚝
    for x in (34, 35, 36, 37):
        house.putpixel((x, y), H["o"] if x in (34, 37) or y == 2 else H["c"])
save(house, "house")

save(from_rows([
    "................", "................", "..oo........oo..", ".oWWo......oWWo.",
    ".oWwo......oWwo.", "ooWwooooooooWwoo", "WWWWWWWWWWWWWWWW", "wwwwwwwwwwwwwwww",
    "ooWwooooooooWwoo", ".oWwo......oWwo.", ".oWwo......oWwo.", "ooWwooooooooWwoo",
    "WWWWWWWWWWWWWWWW", "wwwwwwwwwwwwwwww", "ooWwooooooooWwoo", ".oooo......oooo.",
], {"o": (60, 40, 28, 255), "W": (200, 160, 110, 255), "w": (160, 120, 80, 255)}), "fence")

# ---------- UI 아이콘 ----------
save(from_rows([
    "................", "......oooo......", ".....oyyyyo.....", "....oyyyyyyo....",
    "...oyyyyyyyyo...", "..oyyyyyyyyyyo..", ".ooooyyyyyyoooo.", "....oyyyyyyo....",
    "...oyyyyyyyyo...", "...oooyyyyooo...", "......oyyo......", "......oyo.......",
    ".....oyo........", ".....oo.........", "................", "................",
], {"o": (60, 40, 20, 255), "y": (250, 210, 60, 255)}), "icon_energy")
print("그림 생성 완료:", OUT)
