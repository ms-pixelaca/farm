"""프롤로그 《해달의 첫 밭》 회상 사진 임시 그림 9장. Codex 그림이 오면 같은 이름(assets/art/intro/intro_N.png)으로 바꿔요.
실행: python3 tools/make_intro_art.py   (1600x900, 가로 16:9)
"""
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "art"
OUT = ART / "intro"
OUT.mkdir(parents=True, exist_ok=True)
if (ROOT / "art_src" / "codex" / "batch14").exists():
    raise SystemExit("Codex 그림이 있어요 (tools/import_batch14.py). 임시 그림은 만들지 않아요")
W, H = 1600, 900
rnd = random.Random(3)


def grad(top, bottom):
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H):
        k = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * k) for i in range(3)) + (255,))
    return im


def frame(name, i, fw=320):
    im = Image.open(ART / f"{name}.png").convert("RGBA")
    return im.crop((i * fw, 0, (i + 1) * fw, im.size[1]))


def paste(bg, im, cx, bottom, h):
    s = h / im.size[1]
    im = im.resize((int(im.size[0] * s), int(im.size[1] * s)), Image.LANCZOS)
    bg.alpha_composite(im, (int(cx - im.size[0] / 2), int(bottom - im.size[1])))


def bubbles(d, n, area, col=(220, 240, 255, 150)):
    x0, y0, x1, y1 = area
    for _ in range(n):
        x, y, r = rnd.randint(x0, x1), rnd.randint(y0, y1), rnd.randint(6, 26)
        d.ellipse((x - r, y - r, x + r, y + r), outline=col, width=4)


INK = (74, 46, 32, 255)


def chart(d, box, up):
    x0, y0, x1, y1 = box
    d.rounded_rectangle(box, 24, fill=(250, 244, 228, 255), outline=INK, width=8)
    pts = []
    for k in range(9):
        x = x0 + 40 + k * (x1 - x0 - 80) / 8
        t = k / 8
        v = (0.15 + 0.7 * t + 0.08 * math.sin(k * 2.1)) if up else (0.8 - 0.75 * t ** 1.6 + 0.05 * math.sin(k * 2.3))
        pts.append((x, y1 - 40 - v * (y1 - y0 - 80)))
    d.line(pts, fill=(70, 180, 90, 255) if up else (220, 70, 60, 255), width=14, joint="curve")


# 1) 잘나가던 투자자: 바닷속 사무실, 오르는 조개 주식, 진주 더미
im = grad((40, 120, 190), (10, 50, 110))
d = ImageDraw.Draw(im)
bubbles(d, 26, (0, 0, W, H))
chart(d, (880, 140, 1480, 560), True)
d.rounded_rectangle((200, 640, 1100, 760), 20, fill=(150, 96, 60, 255), outline=INK, width=8)
for k in range(14):
    x, y = 860 + (k % 5) * 40 + (k // 5) * 20, 630 - (k // 5) * 34
    d.ellipse((x - 20, y - 20, x + 20, y + 20), fill=(250, 248, 240, 255), outline=INK, width=4)
paste(im, frame("otter_idle_front", 0), 520, 700, 520)
im.convert("RGB").save(OUT / "_up.png")

# 1) 평범한 직장인: 바다 회사에서 컴퓨터를 하는 해달
im = grad((70, 150, 200), (30, 90, 140))
d = ImageDraw.Draw(im)
bubbles(d, 14, (0, 0, W, 400))
d.rounded_rectangle((260, 640, 1340, 760), 20, fill=(150, 96, 60, 255), outline=INK, width=8)
d.rounded_rectangle((820, 330, 1240, 600), 18, fill=(60, 70, 90, 255), outline=INK, width=8)
d.rectangle((850, 360, 1210, 570), fill=(140, 210, 240, 255))
for k in range(6):
    d.line([(880, 390 + k * 30), (1180 - (k % 3) * 60, 390 + k * 30)], fill=(60, 120, 160, 255), width=8)
d.rectangle((1010, 600, 1050, 645), fill=(60, 70, 90, 255))
d.rounded_rectangle((900, 645, 1160, 670), 8, fill=(80, 90, 110, 255), outline=INK, width=5)
paste(im, frame("otter_idle_front", 0), 560, 700, 480)
im.convert("RGB").save(OUT / "_office.png")

# 2) 큰 파도: 차트가 곤두박질, 진주가 거품처럼
im = grad((30, 40, 80), (10, 20, 50))
d = ImageDraw.Draw(im)
for k in range(5):
    y = 120 + k * 60
    d.arc((-200 + k * 90, y, 900 + k * 90, y + 500), 200, 340, fill=(180, 220, 255, 160), width=18)
chart(d, (860, 160, 1480, 580), False)
bubbles(d, 60, (600, 100, W, H), (240, 250, 255, 200))
paste(im, frame("otter_idle_front", 1).rotate(12, resample=Image.BICUBIC, expand=True), 520, 780, 520)
im.convert("RGB").save(OUT / "_crash.png")

# 3) 빈손: 텅 빈 사무실, 상자 하나
im = grad((50, 70, 100), (25, 35, 55))
d = ImageDraw.Draw(im)
d.rectangle((0, 700, W, H), fill=(40, 55, 75, 255))
d.rounded_rectangle((960, 520, 1260, 740), 12, fill=(200, 160, 110, 255), outline=INK, width=8)
d.line([(960, 600), (1260, 600)], fill=INK, width=6)
paste(im, frame("otter_idle_front", 0), 700, 760, 440)
im = Image.blend(im, Image.new("RGBA", (W, H), (20, 30, 50, 255)), 0.25)
im.convert("RGB").save(OUT / "_box.png")

# 4) 육지로: 노을진 바닷가
im = grad((255, 170, 110), (255, 220, 160))
d = ImageDraw.Draw(im)
d.ellipse((1100, 260, 1360, 520), fill=(255, 230, 140, 255))
d.rectangle((0, 470, W, 640), fill=(70, 140, 190, 255))
for k in range(8):
    d.arc((k * 220 - 100, 455, k * 220 + 140, 500), 200, 340, fill=(240, 250, 255, 255), width=6)
d.polygon([(0, 640), (W, 600), (W, H), (0, H)], fill=(240, 214, 160, 255))
paste(im, frame("otter_idle_front", 0), 520, 820, 360)
im.convert("RGB").save(OUT / "_beach.png")

# 5) 낡은 농장: 거북 할아버지가 잡초 가득한 땅을 보여 줘요
im = grad((150, 210, 250), (200, 235, 255))
d = ImageDraw.Draw(im)
d.polygon([(0, 520), (W, 470), (W, H), (0, H)], fill=(130, 190, 90, 255))
paste(im, Image.open(ART / "house.png").convert("RGBA"), 1150, 700, 520)
for k in range(9):
    paste(im, Image.open(ART / ("rock.png" if k % 3 == 0 else "stump.png")).convert("RGBA"),
          120 + k * 110 + rnd.randint(-20, 20), 760 + rnd.randint(-40, 60), 110)
paste(im, frame("turtle_idle", 0), 420, 760, 400)
paste(im, frame("otter_idle_front", 0), 760, 820, 360)
im.convert("RGB").save(OUT / "_turtle.png")  # 거북 할아버지

# 6) 인생 2막: 괭이를 든 해달, 밝은 아침
im = grad((140, 205, 255), (215, 240, 255))
d = ImageDraw.Draw(im)
d.ellipse((1180, 80, 1400, 300), fill=(255, 236, 150, 255))
d.polygon([(0, 560), (W, 520), (W, H), (0, H)], fill=(120, 190, 80, 255))
for r in range(4):
    for c in range(6):
        x, y = 260 + c * 180 + r * 40, 640 + r * 60
        d.ellipse((x - 70, y - 22, x + 70, y + 22), fill=(130, 85, 50, 255))
paste(im, frame("otter_hoe_front", 2), 800, 860, 520)
im.convert("RGB").save(OUT / "_hoe.png")
print("intro placeholders done")

# 프롤로그 9장면에 임시 그림 나눠 주기 (Codex 그림이 오면 intro_N.png 를 바꿔요)
import shutil
for n, src in enumerate(["_office", "_box", "_office", "_up", "_up", "_crash", "_box", "_beach", "_turtle"], 1):
    shutil.copy(OUT / f"{src}.png", OUT / f"intro_{n}.png")
for f in OUT.glob("_*.png"):
    f.unlink()
print("prologue placeholders: 9")
