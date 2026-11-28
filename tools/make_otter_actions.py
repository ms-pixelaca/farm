"""해달 씨 뿌리기 / 물 주기 임시 동작 시트. 실행: python3 tools/make_otter_actions.py
Codex 의 진짜 시트(otter_plant_front, otter_water_front)가 오면 이 파일은 안 써도 돼요.
서 있는 해달 그림(otter_idle_front 첫 프레임)에 물뿌리개, 씨앗을 덧그려서 만들어요.
"""
from pathlib import Path
from PIL import Image, ImageDraw
import math

ART = Path(__file__).resolve().parent.parent / "assets" / "art"
F = 320            # 프레임 (2배)
FOOT = (160, 296)  # 발 위치 (2배)
S = 4              # 덧그림 슈퍼샘플링
OUT_C = (74, 46, 34, 255)

base = Image.open(ART / "otter_idle_front.png").convert("RGBA").crop((0, 0, F, F))


def overlay():
    return Image.new("RGBA", (F * S, F * S), (0, 0, 0, 0))


def finish(ov):
    return ov.resize((F, F), Image.LANCZOS)


def rot(p, c, ang):
    s, co = math.sin(ang), math.cos(ang)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * co - y * s, c[1] + x * s + y * co)


def can(d, cx, cy, ang, pour):
    """물뿌리개: 손잡이 중심 (cx, cy), ang 만큼 앞으로 기울여요."""
    c = (cx, cy)
    body = [(-34, -6), (30, -6), (30, 44), (-34, 44)]
    spout = [(28, 6), (66, -16), (72, -6), (30, 22)]
    head = [(62, -24), (80, -14), (74, 0), (58, -10)]
    for shape, col in ((spout, (76, 172, 236, 255)), (body, (110, 196, 250, 255)), (head, (60, 150, 220, 255))):
        pts = [rot((cx + x, cy + y), c, ang) for x, y in shape]
        pts = [(x * S, y * S) for x, y in pts]
        d.polygon(pts, fill=col, outline=OUT_C, width=3 * S)
    h = [rot((cx + x, cy + y), c, ang) for x, y in ((-24, -6), (-18, -30), (14, -30), (20, -6))]
    d.line([(x * S, y * S) for x, y in h], fill=OUT_C, width=5 * S, joint="curve")
    if pour:
        tip = rot((cx + 76, cy - 8), c, ang)
        for k in range(pour * 3):
            t = k / 8.0
            x = tip[0] + 6 + t * 22 + (k % 3 - 1) * 5
            y = tip[1] + 10 + t * 70
            d.ellipse([(x - 6) * S, (y - 8) * S, (x + 6) * S, (y + 8) * S], fill=(120, 200, 255, 240), outline=(60, 140, 210, 255), width=S)


# 물 주기: 볼을 빵빵하게 부풀렸다가 입으로 물을 뿜어요 (물줄기는 게임이 그려요)
MOUTH = (194, 170)
FUR = (150, 98, 66, 255)


def lean(img, deg):
    """발을 중심으로 몸을 기울여요 (+ 는 뒤로 젖히기)."""
    return img.rotate(deg, resample=Image.BICUBIC, center=FOOT)


water = Image.new("RGBA", (F * 6, F), (0, 0, 0, 0))
for i, (deg, pose) in enumerate([(0, ""), (5, "puff"), (-4, "spray"), (-5, "spray"), (-4, "spray"), (0, "")]):
    ov = overlay()
    d = ImageDraw.Draw(ov)
    mx, my = MOUTH
    if pose == "puff":
        # 빵빵한 볼 + 꼭 다문 입
        for cx, cy in ((156, 172), (226, 160)):
            d.ellipse([(cx - 20) * S, (cy - 16) * S, (cx + 20) * S, (cy + 16) * S], fill=(236, 200, 160, 255))
            d.ellipse([(cx - 10) * S, (cy - 5) * S, (cx + 10) * S, (cy + 7) * S], fill=(255, 150, 150, 200))
        d.ellipse([(mx - 14) * S, (my - 10) * S, (mx + 14) * S, (my + 10) * S], fill=(240, 210, 175, 255))
        d.line([((mx - 8) * S, my * S), ((mx + 8) * S, my * S)], fill=OUT_C, width=3 * S)
    elif pose == "spray":
        # 동그랗게 벌린 입
        d.ellipse([(mx - 14) * S, (my - 10) * S, (mx + 14) * S, (my + 12) * S], fill=(240, 210, 175, 255))
        d.ellipse([(mx - 9) * S, (my - 8) * S, (mx + 9) * S, (my + 9) * S], fill=(120, 50, 50, 255), outline=OUT_C, width=2 * S)
    fr = base.copy()
    fr.alpha_composite(finish(ov))
    water.paste(lean(fr, deg), (i * F, 0))
water.save(ART / "otter_water_front.png")

plant = Image.new("RGBA", (F * 4, F), (0, 0, 0, 0))
for i, (squash, seeds) in enumerate([(1.0, 0), (0.9, 1), (0.86, 2), (0.93, 3)]):
    h = round(F * squash)
    w = round(F * (1 + (1 - squash) * 0.5))
    body = base.resize((w, h), Image.LANCZOS)
    fr = Image.new("RGBA", (F, F), (0, 0, 0, 0))
    fr.alpha_composite(body, (FOOT[0] - w // 2, FOOT[1] - round(FOOT[1] * squash)))
    ov = overlay()
    d = ImageDraw.Draw(ov)
    for k in range(seeds * 3):
        x = 214 + (k * 13) % 34
        y = 210 + k * 9 + i * 6
        d.ellipse([(x - 5) * S, (y - 7) * S, (x + 5) * S, (y + 7) * S], fill=(176, 120, 70, 255), outline=OUT_C, width=2 * S)
    fr.alpha_composite(finish(ov))
    plant.paste(fr, (i * F, 0))
plant.save(ART / "otter_plant_front.png")
print("done")
