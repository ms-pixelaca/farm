"""이야기, 축제, 너구리 상인용 임시 그림. 실행: python3 tools/make_art_story.py
make_art.py 의 Canvas 도우미만 가져와 써요. Codex 진짜 그림이 오면 같은 이름 파일을 바꾸면 돼요.
"""
import ast
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
_src = (ROOT / "tools" / "make_art.py").read_text(encoding="utf-8")
_tree = ast.parse(_src)
_keep = [n for n in _tree.body if isinstance(n, (ast.Import, ast.ImportFrom, ast.ClassDef))
         or (isinstance(n, ast.FunctionDef) and n.name in ("rgba", "lerp"))
         or (isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id.isupper() for t in n.targets))]
_ns = {"__file__": str(ROOT / "tools" / "make_art.py")}
exec(compile(ast.Module(body=_keep, type_ignores=[]), "make_art_helpers", "exec"), _ns)
Canvas1, rgba, OUTLINE, S, OUT = _ns["Canvas"], _ns["rgba"], _ns["OUTLINE"], _ns["S"], _ns["OUT"]
WHITE = (255, 255, 255, 255)


def Canvas(w, h):
    cv = Canvas1(w, h)
    cv.x2 = True
    return cv


def eyes(c, x0, x1, y, r=6):
    for x in (x0, x1):
        c.dot(x, y, r, OUTLINE)
        c.dot(x + 2, y - 2, r * 0.35, WHITE)


# ----- 너구리 (서 있는 모습, 320 프레임 2장, 발 (160, 296)) -----
def raccoon(c, y, scale=1.0, ox=0, body=True):
    def P(x, yy):
        return (ox + (x - 160) * scale + 160, (yy - 296) * scale + 296 + y)

    def B(x0, y0, x1, y1):
        a, b = P(x0, y0), P(x1, y1)
        return (a[0], a[1], b[0], b[1])
    GREY_A, GREY_B = rgba("#a8a4a8"), rgba("#7a747c")
    if body:
        # 꼬리 (줄무늬)
        c.ellipse(B(196, 200, 262, 286), GREY_A, GREY_B, width=3)
        for k in range(3):
            c.ellipse(B(206 + k * 16, 214 + k * 18, 226 + k * 16, 240 + k * 18), rgba("#4a4248"), shine=False, outline=None)
        # 보따리
        c.ellipse(B(70, 150, 150, 230), rgba("#e85a6a"), rgba("#b83a4a"), width=3)
        c.dot(*P(96, 176), 6 * scale, WHITE)
        c.dot(*P(124, 200), 6 * scale, WHITE)
        # 다리, 몸
        c.ellipse(B(118, 262, 154, 300), GREY_B, rgba("#5a545c"))
        c.ellipse(B(166, 262, 202, 300), GREY_B, rgba("#5a545c"))
        c.ellipse(B(108, 170, 212, 290), GREY_A, GREY_B, width=3)
        c.ellipse(B(130, 196, 190, 280), rgba("#f0ece4"), rgba("#d8d0c4"), width=2, shine=False)
        # 조끼
        c.poly([P(112, 196), P(136, 186), P(140, 270), P(116, 262)], rgba("#5a8ad0"), rgba("#3a6ab0"), width=2.5, shine=False)
        c.poly([P(208, 196), P(184, 186), P(180, 270), P(204, 262)], rgba("#5a8ad0"), rgba("#3a6ab0"), width=2.5, shine=False)
    # 귀, 머리
    c.ellipse(B(102, 66, 146, 116), GREY_A, GREY_B, width=3)
    c.ellipse(B(174, 66, 218, 116), GREY_A, GREY_B, width=3)
    c.ellipse(B(112, 78, 136, 104), rgba("#4a4248"), shine=False, outline=None)
    c.ellipse(B(184, 78, 208, 104), rgba("#4a4248"), shine=False, outline=None)
    c.ellipse(B(96, 82, 224, 196), GREY_A, GREY_B, width=3)
    # 눈 가면
    c.ellipse(B(108, 120, 212, 160), rgba("#3a3238"), shine=False, outline=None)
    c.ellipse(B(132, 146, 188, 192), rgba("#f4f0e8"), rgba("#e0d8cc"), width=2, shine=False)
    eyes(c, *[P(140, 138)[0], P(180, 138)[0]], P(0, 138)[1], 7 * scale)
    c.dot(*P(160, 160), 7 * scale, OUTLINE)
    ImageDraw.Draw(c.img).arc([v * S for v in B(146, 160, 174, 180)], 20, 160, fill=OUTLINE, width=int(3 * S * scale))
    # 모자
    c.ellipse(B(116, 78, 204, 96), rgba("#d8a050"), rgba("#b07a30"), width=2.5, shine=False)
    c.rrect(B(132, 52, 188, 88), 10 * scale, rgba("#e8b860"), rgba("#c08a40"), width=2.5)
    c.rrect(B(132, 74, 188, 82), 2 * scale, rgba("#e85a6a"), shine=False, width=1.5)


sheet = Image.new("RGBA", (640, 320), (0, 0, 0, 0))
for i, bob in enumerate((0, 4)):
    c = Canvas1(320, 320)
    c.shadow(160, 296, 64, 14, alpha=90)
    raccoon(c, -bob)
    sheet.paste(c.final(), (i * 320, 0))
if "raccoon_idle" not in _ns["FROM_CODEX"]:
    sheet.save(OUT / "raccoon_idle.png")

# 얼굴 그림 (256 크기로 그려서 512 로 저장)
c = Canvas(256, 256)
c.ellipse((8, 8, 248, 248), rgba("#fff0d8"), rgba("#f8dcb0"), width=3, shine=False)
raccoon(c, 60, scale=1.35, ox=-32, body=False)
c.save("portrait_raccoon")

c = Canvas(256, 256)
c.ellipse((8, 8, 248, 248), rgba("#d8f0ff"), rgba("#a8d8f8"), width=3, shine=False)
c.ellipse((52, 120, 204, 236), WHITE, rgba("#e4eef4"), width=3)          # 몸
c.poly([(56, 150), (10, 120), (40, 190)], rgba("#c8d4dc"), rgba("#98a8b4"), width=3)  # 날개
c.ellipse((70, 40, 186, 156), WHITE, rgba("#eef4f8"), width=3)           # 머리
c.poly([(172, 96), (232, 108), (172, 120)], rgba("#ffc030"), rgba("#f09010"), width=3)  # 부리
c.dot(186, 114, 4, rgba("#e85a3a"))
eyes(c, 116, 150, 92, 7)
c.poly([(96, 52), (110, 26), (122, 50)], WHITE, rgba("#eef4f8"), width=2.5, shine=False)  # 머리털
c.rrect((86, 168, 150, 212), 6, rgba("#fff8e8"), rgba("#f0e4c8"), width=2.5, shine=False)  # 편지
c.poly([(86, 168), (118, 192), (150, 168)], rgba("#f0e4c8"), shine=False, width=2)
c.dot(118, 190, 6, rgba("#e85a6a"))
c.save("portrait_seagull")


# ----- 축제, 너구리 장식 (96x96 -> 192 저장, 밑동 (48, 72)) -----
c = Canvas(96, 96)
c.shadow(48, 74, 26, 7)
c.rrect((42, 40, 54, 76), 4, rgba("#a8744a"), rgba("#7c5030"), width=2.5)
for x, y, r in ((30, 34, 20), (66, 34, 20), (48, 22, 22), (40, 44, 16), (58, 46, 16)):
    c.ellipse((x - r, y - r, x + r, y + r), rgba("#ffd0e0"), rgba("#ff9ab8"), width=2.5)
for x, y in ((28, 28), (50, 16), (68, 30), (44, 42), (60, 44)):
    c.dot(x, y, 3, WHITE)
c.save("deco_cherry")

c = Canvas(96, 96)
c.shadow(48, 74, 30, 8)
c.line([(48, 74), (48, 26)], rgba("#8a5a34"), 4)
c.poly([(8, 34), (48, 6), (88, 34)], rgba("#ff8a7a"), rgba("#e85a4a"), width=2.5)
c.poly([(28, 34), (48, 6), (40, 34)], rgba("#fff4e0"), shine=False, outline=None)
c.poly([(56, 34), (48, 6), (68, 34)], rgba("#fff4e0"), shine=False, outline=None)
c.rrect((20, 64, 76, 74), 4, rgba("#5fb4f5"), rgba("#3a90d0"), width=2)
c.save("deco_parasol")

c = Canvas(96, 96)
c.shadow(48, 74, 22, 6)
c.line([(30, 74), (30, 20), (62, 20)], rgba("#6a4a2a"), 4)
c.ellipse((40, 26, 84, 64), rgba("#ffb040"), rgba("#e07010"), width=2.5)
c.rrect((58, 20, 66, 30), 2, rgba("#5a9a48"), shine=False, width=2)
c.poly([(52, 40), (58, 36), (58, 44)], rgba("#fff4a0"), shine=False, outline=None)
c.poly([(72, 40), (66, 36), (66, 44)], rgba("#fff4a0"), shine=False, outline=None)
c.poly([(52, 52), (72, 52), (62, 58)], rgba("#fff4a0"), shine=False, outline=None)
c.save("deco_lantern")

c = Canvas(96, 96)
c.shadow(48, 76, 28, 7)
c.ellipse((20, 38, 76, 78), WHITE, rgba("#dceaf4"), width=2.5)
c.ellipse((28, 12, 68, 48), WHITE, rgba("#dceaf4"), width=2.5)
c.rrect((32, 40, 64, 48), 4, rgba("#e85a4a"), shine=False, width=2)
c.dot(41, 28, 3, OUTLINE)
c.dot(55, 28, 3, OUTLINE)
c.poly([(48, 32), (60, 35), (48, 37)], rgba("#ff9a30"), shine=False, width=1.5)
c.dot(48, 56, 3, OUTLINE)
c.dot(48, 66, 3, OUTLINE)
c.save("deco_snowman")

c = Canvas(96, 96)
c.shadow(48, 76, 26, 7)
c.poly([(34, 76), (40, 30), (56, 30), (62, 76)], rgba("#f4e4c8"), rgba("#d8c098"), width=2.5)
c.poly([(36, 32), (48, 14), (60, 32)], rgba("#e85a4a"), rgba("#b83a2a"), width=2.5)
c.rrect((43, 58, 53, 76), 3, rgba("#a8744a"), shine=False, width=2)
for (x1, y1) in ((26, 8), (70, 8), (26, 52), (70, 52)):
    c.poly([(48, 30), (x1 - 4, y1), (x1 + 4, y1 + 4)], rgba("#fff8e8"), rgba("#e8dcc4"), width=2, shine=False)
c.dot(48, 30, 4, rgba("#6a4a2a"))
c.save("deco_windmill")
print("story art done")


# ----- 요리 기술 그릇 (96x96 -> 192 저장). 그 위에 재료 아이콘을 얹어서 "수박 찜" 같은 요리를 보여 줘요 -----
c = Canvas(96, 96)  # 굽기: 석쇠 접시
c.shadow(48, 80, 38, 8)
c.ellipse((8, 52, 88, 84), rgba("#f4f0e8"), rgba("#d8d0c4"), width=2.5)
for x in (24, 36, 48, 60, 72):
    c.line([(x - 6, 74), (x + 6, 58)], rgba("#6a4a2a"), 2.5)
c.save("dish_grill")

c = Canvas(96, 96)  # 끓이기: 냄비
c.shadow(48, 84, 40, 8)
c.rrect((14, 50, 82, 84), 10, rgba("#e85a4a"), rgba("#b83a2a"), width=2.5)
c.ellipse((10, 42, 86, 60), rgba("#f8e0a0"), rgba("#e8c070"), width=2.5, shine=False)
c.rrect((2, 54, 16, 62), 3, rgba("#5a4a3a"), shine=False, width=2)
c.rrect((80, 54, 94, 62), 3, rgba("#5a4a3a"), shine=False, width=2)
c.save("dish_boil")

c = Canvas(96, 96)  # 찌기: 대나무 찜통
c.shadow(48, 84, 40, 8)
c.rrect((12, 50, 84, 84), 8, rgba("#e8c890"), rgba("#c09858"), width=2.5)
for y in (60, 72):
    c.line([(14, y), (82, y)], rgba("#a07840"), 2)
c.ellipse((12, 42, 84, 58), rgba("#f4e4c0"), rgba("#e0c890"), width=2.5, shine=False)
for x, y in ((30, 30), (48, 22), (66, 30)):
    c.line([(x, y + 10), (x - 3, y), (x + 3, y - 8)], (255, 255, 255, 200), 3)
c.save("dish_steam")

c = Canvas(96, 96)  # 오븐 굽기: 오븐 접시
c.shadow(48, 84, 40, 8)
c.rrect((8, 54, 88, 82), 8, rgba("#ffffff"), rgba("#dde4ea"), width=2.5)
c.rrect((14, 50, 82, 64), 5, rgba("#f0b860"), rgba("#d08830"), width=2, shine=False)
c.rrect((0, 60, 12, 70), 4, rgba("#e85a4a"), shine=False, width=2)
c.rrect((84, 60, 96, 70), 4, rgba("#e85a4a"), shine=False, width=2)
c.save("dish_bake")

c = Canvas(96, 96)  # 섞기: 큰 그릇과 거품기
c.shadow(48, 84, 36, 8)
c.line([(70, 70), (84, 18)], rgba("#a0a8b0"), 4)
c.ellipse((10, 46, 86, 86), rgba("#9ad0f0"), rgba("#5aa0d0"), width=2.5)
c.ellipse((14, 44, 82, 60), rgba("#fff4e0"), rgba("#f0dcc0"), width=2, shine=False)
c.save("dish_mix")
c = Canvas(96, 96)  # 볶기: 프라이팬
c.shadow(48, 82, 38, 8)
c.line([(76, 66), (94, 54)], rgba("#6a4a2a"), 6)
c.ellipse((8, 50, 82, 82), rgba("#5a6470"), rgba("#30363e"), width=2.5)
c.ellipse((14, 52, 76, 72), rgba("#7a8490"), rgba("#4a525c"), width=2, shine=False)
c.save("dish_fry")

c = Canvas(96, 96)  # 발효: 항아리
c.shadow(48, 86, 30, 7)
c.ellipse((18, 40, 78, 88), rgba("#a8643a"), rgba("#7a4024"), width=2.5)
c.ellipse((26, 34, 70, 50), rgba("#8a5030"), rgba("#6a3820"), width=2.5, shine=False)
c.ellipse((30, 36, 66, 46), rgba("#f8e8c8"), shine=False, outline=None)
c.save("dish_ferment")
print("dishes done")
