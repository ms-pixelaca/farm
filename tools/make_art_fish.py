"""낚시 임시 그림. 실행: python3 tools/make_art_fish.py (지금은 진짜 그림이 다 있어서 아무것도 안 그림). 민물고기까지: ... all
물고기 12종 + 꽝(조개 투자 증서) + 물고기 요리 4개를 256x256 카툰풍으로 그려요.
진짜 그림이 오면 같은 이름(assets/art/item_<id>.png)으로 바꾸면 돼요. 프롬프트: codex-batch25-fishing.md
"""
from pathlib import Path
import math
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "art"
S = 4  # 4배로 그리고 줄여서 부드럽게
W = 256 * S
INK = (74, 46, 32, 255)
LW = 7 * S


def canvas():
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


# 진짜 그림이 들어온 것 (25차 민물, 26차 바다). 인자 all 을 줘야만 덮어써요
REAL = {"goby", "clam", "mullet", "crab", "flounder", "octopus", "mackerel", "shad", "red_seabream", "grilled_mackerel", "crab_stew"}


def save(im, name):
    if name in REAL and __import__("sys").argv[1:] != ["all"]:
        return
    im.resize((256, 256), Image.LANCZOS).save(OUT / f"item_{name}.png")
    print("item_" + name)


def p(x, y):
    return (x * S, y * S)


def ell(d, cx, cy, rx, ry, fill, outline=INK, w=LW):
    d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=fill, outline=outline, width=w)


def poly(d, pts, fill, outline=INK, w=LW):
    d.polygon([p(x, y) for x, y in pts], fill=fill)
    d.line([p(x, y) for x, y in pts + [pts[0]]], fill=outline, width=w, joint="curve")


def fish(name, body, belly, fin, length=1.0, height=1.0, spots=None, whiskers=False, stripes=None, shine=False):
    im, d = canvas()
    cx, cy = 128, 132
    rx, ry = 88 * length, 50 * height
    # 꼬리
    tx = cx + rx - 8
    poly(d, [(tx, cy), (tx + 44, cy - 42 * height), (tx + 30, cy), (tx + 44, cy + 42 * height)], fin)
    # 등지느러미
    poly(d, [(cx - 30, cy - ry + 8), (cx + 4, cy - ry - 30 * height), (cx + 34, cy - ry + 10)], fin)
    # 몸
    ell(d, cx, cy, rx, ry, body)
    # 배 (아래 밝은 쪽)
    d.chord([(cx - rx + 14) * S, (cy - 4) * S, (cx + rx - 14) * S, (cy + ry - 6) * S], 0, 180, fill=belly)
    if stripes:
        for k in range(4):
            x = cx - 30 + k * 26
            d.line([p(x, cy - ry + 12), p(x - 6, cy + ry - 16)], fill=stripes, width=9 * S)
    if spots:
        for (sx, sy, r) in [(-20, -18, 9), (10, -8, 7), (34, -22, 8), (-4, 14, 6), (40, 8, 7), (-40, 2, 6)]:
            ell(d, cx + sx, cy + sy, r, r, spots, outline=None, w=0)
    # 옆지느러미
    poly(d, [(cx - 20, cy + 6), (cx + 10, cy + 2), (cx - 6, cy + 30)], fin, w=5 * S)
    # 아가미 선
    d.arc([(cx - rx + 30) * S, (cy - ry + 14) * S, (cx - rx + 70) * S, (cy + ry - 14) * S], 300, 60, fill=INK, width=5 * S)
    # 눈
    ex, ey = cx - rx + 30, cy - 10
    ell(d, ex, ey, 13, 13, (255, 255, 255, 255), w=4 * S)
    ell(d, ex - 2, ey, 7, 7, INK, outline=None, w=0)
    ell(d, ex - 4, ey - 3, 2.5, 2.5, (255, 255, 255, 255), outline=None, w=0)
    # 입
    d.arc([(cx - rx + 2) * S, (cy + 4) * S, (cx - rx + 20) * S, (cy + 18) * S], 200, 340, fill=INK, width=4 * S)
    if whiskers:
        for k, (dx, dy) in enumerate([(-40, -6), (-44, 14), (-36, 30)]):
            d.line([p(cx - rx + 10, cy + 8), p(cx - rx + 10 + dx, cy + 8 + dy)], fill=INK, width=4 * S)
    # 몸통 하이라이트
    d.arc([(cx - rx + 22) * S, (cy - ry + 8) * S, (cx + rx - 30) * S, (cy + ry) * S], 200, 250, fill=(255, 255, 255, 170), width=6 * S)
    if shine:
        for (sx, sy, r) in [(60, -70, 14), (-70, -62, 9), (96, 56, 10)]:
            star(d, cx + sx, cy + sy, r)
    save(im, name)


def star(d, x, y, r):
    pts = []
    for k in range(8):
        a = k * math.pi / 4
        rr = r if k % 2 == 0 else r * 0.35
        pts.append(p(x + math.cos(a) * rr, y + math.sin(a) * rr))
    d.polygon(pts, fill=(255, 250, 200, 255))


def eel():
    im, d = canvas()
    pts = []
    for i in range(60):
        x = 30 + i * 3.3
        y = 130 + math.sin(i / 9.0) * 34
        pts.append((x, y))
    d.line([p(*q) for q in pts], fill=INK, width=44 * S, joint="curve")
    d.line([p(*q) for q in pts], fill=(92, 84, 60, 255), width=32 * S, joint="curve")
    d.line([p(x, y + 8) for x, y in pts[4:]], fill=(200, 184, 120, 255), width=10 * S, joint="curve")
    hx, hy = pts[0]
    ell(d, hx + 4, hy, 24, 20, (92, 84, 60, 255))
    ell(d, hx, hy - 6, 7, 7, (255, 255, 255, 255), w=3 * S)
    ell(d, hx - 1, hy - 6, 3.5, 3.5, INK, outline=None, w=0)
    save(im, "eel")


def snail():
    im, d = canvas()
    # 몸
    d.rounded_rectangle([p(46, 160), p(214, 196)], radius=18 * S, fill=(200, 180, 140, 255), outline=INK, width=LW)
    ell(d, 66, 150, 6, 6, INK, outline=None, w=0)
    d.line([p(60, 162), p(48, 128)], fill=INK, width=5 * S)
    d.line([p(72, 162), p(74, 126)], fill=INK, width=5 * S)
    # 껍데기 (뾰족한 고둥)
    poly(d, [(100, 176), (210, 176), (176, 70)], (70, 74, 56, 255))
    for k in range(4):
        y = 160 - k * 24
        d.line([p(108 + k * 18, y), p(206 - k * 8, y + 6)], fill=(150, 150, 110, 255), width=6 * S)
    save(im, "snail")


def crayfish():
    im, d = canvas()
    red, dark = (226, 86, 60, 255), (170, 50, 36, 255)
    # 꼬리 마디
    for k in range(4):
        ell(d, 160 + k * 18, 150 + k * 4, 22 - k * 2, 18 - k, red)
    poly(d, [(220, 160), (250, 140), (250, 186)], dark)
    # 몸
    ell(d, 118, 140, 46, 32, red)
    # 집게
    for sgn in (-1, 1):
        y = 140 + sgn * 34
        d.line([p(90, 140 + sgn * 14), p(58, y)], fill=INK, width=12 * S)
        d.line([p(90, 140 + sgn * 14), p(58, y)], fill=red, width=7 * S)
        ell(d, 44, y, 26, 16, red)
        d.line([p(22, y), p(44, y)], fill=INK, width=5 * S)
    # 더듬이와 눈
    d.line([p(80, 122), p(16, 80)], fill=INK, width=4 * S)
    d.line([p(84, 120), p(30, 66)], fill=INK, width=4 * S)
    ell(d, 92, 124, 7, 7, (255, 255, 255, 255), w=3 * S)
    ell(d, 91, 124, 3.5, 3.5, INK, outline=None, w=0)
    for k in range(3):
        d.line([p(110 + k * 16, 168), p(104 + k * 16, 196)], fill=INK, width=5 * S)
    save(im, "crayfish")


def shell_bond():
    im, d = canvas()
    d.rounded_rectangle([p(46, 40), p(210, 220)], radius=10 * S, fill=(244, 236, 210, 255), outline=INK, width=LW)
    d.rounded_rectangle([p(58, 52), p(198, 208)], radius=6 * S, outline=(200, 160, 80, 255), width=4 * S)
    for k in range(5):
        d.line([p(74, 120 + k * 16), p(182 - (k % 2) * 30, 120 + k * 16)], fill=(160, 140, 120, 255), width=5 * S)
    # 조개 도장
    ell(d, 128, 86, 28, 22, (255, 190, 90, 255))
    for a in (-40, -15, 15, 40):
        r = math.radians(a - 90)
        d.line([p(128, 104), p(128 + math.cos(r) * 26, 104 + math.sin(r) * 34)], fill=INK, width=4 * S)
    # 젖은 얼룩과 찢어진 귀퉁이
    ell(d, 170, 190, 26, 14, (180, 200, 200, 120), outline=None, w=0)
    poly(d, [(190, 40), (210, 40), (210, 66)], (120, 180, 210, 255), w=4 * S)
    save(im, "shell_bond")


def plate(fill_fn, name, plate_col=(250, 250, 245, 255)):
    im, d = canvas()
    ell(d, 128, 160, 112, 58, plate_col)
    ell(d, 128, 156, 88, 42, (236, 236, 228, 255), outline=(200, 196, 186, 255), w=3 * S)
    fill_fn(d)
    save(im, name)


def grilled_fish(d):
    cx, cy = 124, 140
    poly(d, [(cx + 66, cy), (cx + 98, cy - 26), (cx + 92, cy + 26)], (170, 110, 50, 255))
    ell(d, cx, cy, 74, 32, (210, 140, 70, 255))
    for k in range(4):
        x = cx - 30 + k * 22
        d.line([p(x, cy - 24), p(x - 10, cy + 22)], fill=(120, 60, 24, 255), width=7 * S)
    ell(d, cx - 50, cy - 6, 7, 7, (255, 255, 255, 255), w=3 * S)
    ell(d, cx - 50, cy - 6, 3, 3, INK, outline=None, w=0)
    # 레몬
    ell(d, 70, 182, 18, 12, (255, 230, 90, 255), w=4 * S)


def stew(d):
    pass


def make_stew():
    im, d = canvas()
    d.rounded_rectangle([p(36, 112), p(220, 214)], radius=40 * S, fill=(90, 90, 100, 255), outline=INK, width=LW)
    ell(d, 128, 112, 96, 34, (226, 90, 50, 255))
    for (x, y, r, c) in [(96, 108, 14, (255, 230, 170, 255)), (150, 104, 12, (240, 240, 230, 255)), (124, 120, 16, (180, 140, 100, 255)), (170, 120, 8, (120, 190, 80, 255))]:
        ell(d, x, y, r, r * 0.7, c, w=3 * S)
    for x in (30, 226):
        ell(d, x, 140, 14, 10, (90, 90, 100, 255))
    for k in range(3):  # 김
        x = 92 + k * 36
        d.arc([p(x - 10, 30), p(x + 10, 70)], 90, 270, fill=(255, 255, 255, 200), width=6 * S)
    save(im, "catfish_stew")


def grilled_eel(d):
    for k in range(3):
        y = 132 + k * 14
        d.rounded_rectangle([p(54 + k * 6, y - 14), p(204 - k * 6, y + 10)], radius=10 * S, fill=(150, 76, 30, 255), outline=INK, width=5 * S)
        for x in range(70 + k * 6, 196 - k * 6, 22):
            d.line([p(x, y - 10), p(x + 8, y + 6)], fill=(90, 40, 14, 255), width=5 * S)
    d.arc([p(60, 110), p(200, 150)], 200, 340, fill=(255, 220, 160, 200), width=4 * S)


def smelt_fry(d):
    for k, (x, y, a) in enumerate([(92, 140, -0.2), (130, 150, 0.1), (164, 136, 0.3), (110, 168, 0.0), (150, 174, -0.1)]):
        ell(d, x, y, 30, 11, (236, 200, 120, 255), w=4 * S)
        poly(d, [(x + 26, y), (x + 40, y - 10), (x + 40, y + 10)], (220, 180, 100, 255), w=4 * S)
        ell(d, x - 18, y - 2, 3, 3, INK, outline=None, w=0)
    ell(d, 70, 186, 8, 6, (110, 180, 70, 255), w=3 * S)


def clam():
    im, d = canvas()
    ell(d, 128, 140, 80, 60, (226, 210, 180, 255))
    for k in range(-3, 4):
        d.line([p(128, 196), p(128 + k * 24, 86)], fill=(160, 130, 100, 255), width=5 * S)
    d.arc([p(48, 80), p(208, 200)], 180, 360, fill=INK, width=LW)
    save(im, "clam")


def crab():
    im, d = canvas()
    red = (220, 110, 70, 255)
    for sgn in (-1, 1):
        for k in range(3):
            d.line([p(128 + sgn * 40, 150 + k * 10), p(128 + sgn * 90, 170 + k * 18)], fill=INK, width=7 * S)
        ell(d, 128 + sgn * 70, 86, 22, 16, red)
        d.line([p(128 + sgn * 46, 120), p(128 + sgn * 62, 98)], fill=INK, width=8 * S)
    ell(d, 128, 140, 64, 40, red)
    for sgn in (-1, 1):
        ell(d, 128 + sgn * 18, 108, 8, 8, (255, 255, 255, 255), w=3 * S)
        ell(d, 128 + sgn * 18, 108, 4, 4, INK, outline=None, w=0)
    save(im, "crab")


def octopus():
    im, d = canvas()
    col = (210, 90, 120, 255)
    for k in range(6):
        x = 64 + k * 26
        d.line([p(x, 150), p(x - 10 + (k % 2) * 20, 222)], fill=INK, width=20 * S)
        d.line([p(x, 150), p(x - 10 + (k % 2) * 20, 222)], fill=col, width=12 * S)
    ell(d, 128, 110, 66, 62, col)
    ell(d, 108, 116, 9, 9, (255, 255, 255, 255), w=3 * S)
    ell(d, 148, 116, 9, 9, (255, 255, 255, 255), w=3 * S)
    ell(d, 108, 116, 4, 4, INK, outline=None, w=0)
    ell(d, 148, 116, 4, 4, INK, outline=None, w=0)
    save(im, "octopus")


def flounder():
    im, d = canvas()
    poly(d, [(200, 128), (238, 96), (238, 160)], (160, 130, 90, 255))
    ell(d, 120, 128, 90, 62, (180, 150, 100, 255))
    for (x, y) in [(100, 110), (140, 150), (160, 104), (90, 150)]:
        ell(d, x, y, 7, 7, (120, 90, 60, 255), outline=None, w=0)
    for x in (58, 74):
        ell(d, x, 106, 9, 9, (255, 255, 255, 255), w=3 * S)
        ell(d, x, 106, 4, 4, INK, outline=None, w=0)
    save(im, "flounder")


def plate_mackerel(d):
    cx, cy = 124, 140
    poly(d, [(cx + 66, cy), (cx + 98, cy - 26), (cx + 92, cy + 26)], (80, 110, 140, 255))
    ell(d, cx, cy, 74, 28, (100, 130, 160, 255))
    d.chord([(cx - 60) * S, (cy - 2) * S, (cx + 60) * S, (cy + 26) * S], 0, 180, fill=(220, 200, 170, 255))
    for k in range(4):
        x = cx - 30 + k * 22
        d.line([p(x, cy - 22), p(x - 10, cy + 20)], fill=(70, 50, 30, 255), width=7 * S)


def crab_stew():
    im, d = canvas()
    d.rounded_rectangle([p(36, 112), p(220, 214)], radius=40 * S, fill=(90, 90, 100, 255), outline=INK, width=LW)
    ell(d, 128, 112, 96, 34, (230, 110, 60, 255))
    ell(d, 128, 106, 30, 18, (220, 90, 60, 255), w=4 * S)
    for (x, y) in [(90, 112), (166, 110)]:
        ell(d, x, y, 12, 8, (255, 230, 170, 255), w=3 * S)
    save(im, "crab_stew")


if __name__ == "__main__":
    fish("goby", (170, 150, 110, 255), (225, 210, 170, 255), (140, 120, 80, 255), length=0.85, height=0.7, spots=(110, 90, 60, 255))
    fish("mullet", (140, 160, 180, 255), (235, 240, 245, 255), (110, 130, 150, 255), length=1.0, height=0.8, stripes=(110, 130, 160, 140))
    fish("mackerel", (60, 120, 170, 255), (235, 240, 245, 255), (40, 90, 140, 255), length=1.0, height=0.7, stripes=(30, 60, 100, 220))
    fish("shad", (150, 180, 200, 255), (240, 245, 250, 255), (120, 150, 170, 255), length=0.9, height=0.75, spots=(60, 80, 100, 255))
    fish("red_seabream", (240, 110, 110, 255), (255, 210, 200, 255), (220, 80, 90, 255), length=1.0, height=1.0, shine=True)
    clam()
    crab()
    octopus()
    flounder()
    plate(plate_mackerel, "grilled_mackerel")
    crab_stew()
    if __import__("sys").argv[1:] != ["all"]:  # 민물고기는 진짜 그림(25차)이 들어왔어요. 다시 그리려면 all
        raise SystemExit

    fish("crucian", (150, 140, 90, 255), (220, 210, 160, 255), (120, 110, 70, 255))
    fish("minnow", (150, 190, 220, 255), (240, 245, 250, 255), (230, 120, 110, 255), length=0.8, height=0.75, stripes=(90, 140, 200, 200))
    fish("loach", (170, 140, 90, 255), (220, 200, 150, 255), (140, 110, 70, 255), length=1.0, height=0.55, spots=(110, 80, 50, 255), whiskers=True)
    fish("smelt", (200, 230, 240, 255), (245, 252, 255, 255), (170, 210, 225, 255), length=0.85, height=0.6, stripes=(150, 190, 210, 160))
    fish("carp", (220, 140, 60, 255), (250, 210, 150, 255), (200, 100, 50, 255), length=1.0, height=1.05)
    fish("catfish", (90, 100, 110, 255), (180, 180, 170, 255), (70, 80, 90, 255), length=1.0, height=0.8, whiskers=True)
    fish("trout", (120, 160, 120, 255), (240, 200, 200, 255), (100, 130, 100, 255), length=1.0, height=0.8, spots=(60, 80, 60, 255), stripes=(230, 130, 140, 150))
    fish("mandarin", (200, 170, 90, 255), (240, 220, 160, 255), (160, 120, 60, 255), length=1.0, height=0.9, spots=(70, 50, 30, 255))
    fish("golden_carp", (255, 196, 40, 255), (255, 236, 150, 255), (240, 150, 30, 255), length=1.0, height=1.05, shine=True)
    eel()
    snail()
    crayfish()
    shell_bond()
    plate(grilled_fish, "grilled_fish")
    make_stew()
    plate(grilled_eel, "grilled_eel")
    plate(smelt_fry, "smelt_fry")
