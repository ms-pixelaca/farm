"""해달 대화 표정 임시 그림 (18차 그림이 오기 전까지). 실행: python3 tools/make_otter_faces.py
서 있는 해달(otter_idle_front 첫 프레임)의 눈, 입을 지우고 표정을 덧그려요.
만드는 그림: assets/art/portrait_otter_<표정>.png (거북 초상화처럼 상반신, 512x512) (neutral, happy, cry, angry, surprised, awkward)
ChatGPT 진짜 그림이 오면 같은 이름으로 바꿔 넣으면 돼요 (tools/import_batch18.py).
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import math

ART = Path(__file__).resolve().parent.parent / "assets" / "art"
F = 320
S = 4  # 덧그림 슈퍼샘플링
INK = (74, 46, 34, 255)
EYE_L = (159, 146)
EYE_R = (212, 140)
MOUTH = (192, 170)

base = Image.open(ART / "otter_idle_front.png").convert("RGBA").crop((0, 0, F, F))


def erase(im, boxes):
    """동그라미 안을 둘레 색으로 메워요 (간단한 번짐 메우기)."""
    a = np.asarray(im).astype(np.float32)
    mask = np.zeros(a.shape[:2], bool)
    yy, xx = np.mgrid[0:F, 0:F]
    for cx, cy, rx, ry in boxes:
        mask |= ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
    a[mask, :3] = 0
    known = (~mask).astype(np.float32)
    for _ in range(400):
        s = np.zeros_like(a[..., :3])
        w = np.zeros(a.shape[:2], np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            s += np.roll(a[..., :3] * known[..., None], (dy, dx), (0, 1))
            w += np.roll(known, (dy, dx), (0, 1))
        upd = mask & (w > 0)
        a[upd, :3] = s[upd] / w[upd][:, None]
        known = np.where(upd, 1.0, known)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def layer():
    ov = Image.new("RGBA", (F * S, F * S), (0, 0, 0, 0))
    return ov, ImageDraw.Draw(ov)


def put(im, ov):
    return Image.alpha_composite(im, ov.resize((F, F), Image.LANCZOS))


def P(pts):
    return [(x * S, y * S) for x, y in pts]


def arc_pts(cx, cy, rx, ry, a0, a1, n=16):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def line(d, pts, w=4, col=INK):
    d.line(P(pts), fill=col, width=w * S, joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse(P([(x - w / 2, y - w / 2), (x + w / 2, y + w / 2)]), fill=col)


def ell(d, cx, cy, rx, ry, fill, outline=None, w=0):
    d.ellipse(P([(cx - rx, cy - ry), (cx + rx, cy + ry)]), fill=fill, outline=outline, width=w * S)


def eyes_gone(im):
    return erase(im, [(EYE_L[0], EYE_L[1], 14, 15), (EYE_R[0], EYE_R[1], 13, 14)])


def mouth_gone(im):
    return erase(im, [(MOUTH[0], MOUTH[1] + 1, 19, 13)])


def blush(d, strong=False):
    a = 170 if strong else 110
    for cx, cy in ((152, 166), (228, 156)):
        ell(d, cx, cy, 13, 8, (244, 120, 120, a))


def drop(d, cx, cy, r, col=(120, 200, 255, 245)):
    """물방울 (눈물, 땀)"""
    d.polygon(P([(cx, cy - r * 2.2), (cx - r, cy), (cx + r, cy)]), fill=col)
    ell(d, cx, cy, r, r, col, (60, 140, 210, 255), 1)
    ell(d, cx - r * 0.35, cy - r * 0.3, r * 0.28, r * 0.28, (255, 255, 255, 220))


def sparkle(d, cx, cy, r, col=(255, 214, 70, 255)):
    pts = []
    for k in range(8):
        rr = r if k % 2 == 0 else r * 0.35
        ang = math.radians(k * 45 - 90)
        pts.append((cx + rr * math.cos(ang), cy + rr * math.sin(ang)))
    d.polygon(P(pts), fill=col, outline=(200, 140, 30, 255))


def happy():
    im = eyes_gone(base)
    ov, d = layer()
    for (cx, cy) in (EYE_L, EYE_R):
        line(d, arc_pts(cx, cy + 5, 10, 9, 200, 340), 5)  # ^ ^ 웃는 눈
    blush(d, True)
    sparkle(d, 98, 120, 13)
    sparkle(d, 258, 100, 10)
    sparkle(d, 242, 210, 8)
    return put(im, ov)


def cry():
    im = mouth_gone(eyes_gone(base))
    ov, d = layer()
    for (cx, cy), s in ((EYE_L, 1), (EYE_R, -1)):
        line(d, arc_pts(cx, cy - 2, 10, 8, 20, 160), 5)  # 꼭 감은 눈 (아래로 볼록)
        line(d, [(cx - 12 * s, cy - 16 - 4), (cx + 6 * s, cy - 16 + 3)], 3)  # 처진 눈썹
    # 눈물 줄기
    for (cx, cy) in (EYE_L, EYE_R):
        d.rounded_rectangle(P([(cx - 4, cy + 6), (cx + 4, cy + 44)]), radius=4 * S, fill=(120, 200, 255, 220))
        drop(d, cx, cy + 50, 6)
    # 울먹이는 입
    pts = []
    for i in range(13):
        x = MOUTH[0] - 15 + i * 2.5
        pts.append((x, MOUTH[1] + 2 + (3 if i % 4 < 2 else -1)))
    line(d, pts, 4)
    return put(im, ov)


def angry():
    im = mouth_gone(base)
    ov, d = layer()
    for (cx, cy), s in ((EYE_L, 1), (EYE_R, -1)):
        line(d, [(cx - 15 * s, cy - 22), (cx + 9 * s, cy - 11)], 6)  # 치켜 뜬 눈썹
    # 삐죽 입
    line(d, arc_pts(MOUTH[0], MOUTH[1] + 10, 13, 8, 200, 340), 5)
    blush(d, True)
    # 화남 표시
    cx, cy, r = 250, 92, 18
    col = (230, 60, 60, 255)
    for ang in (45, 135, 225, 315):
        a = math.radians(ang)
        ox, oy = cx + r * 0.55 * math.cos(a), cy + r * 0.55 * math.sin(a)
        line(d, arc_pts(ox, oy, r * 0.45, r * 0.45, ang + 135, ang + 225, 8), 5, col)
    return put(im, ov)


def surprised():
    im = mouth_gone(eyes_gone(base))
    ov, d = layer()
    for (cx, cy) in (EYE_L, EYE_R):
        ell(d, cx, cy, 13, 15, (255, 255, 255, 255), INK, 4)
        ell(d, cx, cy + 1, 6, 7, INK)
        ell(d, cx - 2, cy - 2, 2, 2, (255, 255, 255, 255))
        line(d, arc_pts(cx, cy - 18, 11, 6, 200, 340, 8), 3)  # 올라간 눈썹
    ell(d, MOUTH[0], MOUTH[1] + 2, 7, 9, (200, 80, 80, 255), INK, 3)  # 오 입
    # 느낌표 두 개
    for x, y, ang in ((86, 110, -15), (104, 96, 0)):
        d.rounded_rectangle(P([(x - 4, y - 22), (x + 4, y)]), radius=4 * S, fill=(255, 200, 40, 255), outline=(200, 120, 20, 255), width=S)
        ell(d, x, y + 9, 4, 4, (255, 200, 40, 255), (200, 120, 20, 255), 1)
    return put(im, ov)


def awkward():
    im = mouth_gone(eyes_gone(base))
    ov, d = layer()
    for (cx, cy) in (EYE_L, EYE_R):
        line(d, [(cx - 9, cy + 1), (cx + 9, cy + 1)], 5)  # 가늘게 뜬 눈 (- -)
    # 삐뚤 웃음
    line(d, [(MOUTH[0] - 13, MOUTH[1] + 1), (MOUTH[0] - 4, MOUTH[1] + 5), (MOUTH[0] + 5, MOUTH[1] + 2), (MOUTH[0] + 13, MOUTH[1] - 3)], 4)
    # 볼 빗금 홍조
    for cx, cy in ((152, 166), (228, 156)):
        ell(d, cx, cy, 13, 8, (244, 120, 120, 120))
        for k in (-6, 0, 6):
            line(d, [(cx + k - 2, cy + 4), (cx + k + 3, cy - 4)], 2, (210, 80, 80, 255))
    drop(d, 250, 118, 9)  # 땀방울
    return put(im, ov)


FACES = {"neutral": lambda: base, "happy": happy, "cry": cry, "angry": angry, "surprised": surprised, "awkward": awkward}

def bust(im):
    """거북 할아버지 초상화처럼 상반신만: 가슴께에서 둥글게 자르고 테두리를 그어요. 512x512"""
    box = (62, 32, 290, 260)  # 228 칸 정사각형
    c = im.crop(box)
    W = c.width
    cut_y = 204  # 이 아래는 잘라요 (가운데는 살짝 둥글게)
    m = Image.new("L", (W * S, W * S), 0)
    md = ImageDraw.Draw(m)
    md.rectangle((0, 0, W * S, cut_y * S), fill=255)
    md.ellipse((14 * S, (cut_y - 30) * S, (W - 14) * S, (cut_y + 14) * S), fill=255)
    m = m.resize((W, W), Image.LANCZOS)
    a = c.getchannel("A")
    c.putalpha(Image.fromarray((np.asarray(a).astype(np.float32) * np.asarray(m) / 255).astype(np.uint8)))
    # 잘린 곳 테두리: 그림이 있는 곳만 갈색 선
    ov = Image.new("RGBA", (W * S, W * S), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    pts = []
    for i in range(41):
        x = i * W / 40.0
        y = cut_y
        dx = (x - W / 2) / (W / 2 - 14)
        if abs(dx) < 1:
            y = max(cut_y, (cut_y - 8) + 22 * math.sqrt(1 - dx * dx))
        pts.append((x, y - 1.5))
    od.line(P(pts), fill=INK, width=4 * S, joint="curve")
    ov = ov.resize((W, W), Image.LANCZOS)
    keep = Image.fromarray(((np.asarray(c.getchannel("A")) > 60) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
    ov.putalpha(Image.fromarray((np.asarray(ov.getchannel("A")).astype(np.float32) * np.asarray(keep) / 255).astype(np.uint8)))
    c = Image.alpha_composite(c, ov)
    return c.resize((512, 512), Image.LANCZOS)


if __name__ == "__main__":
    for name, fn in FACES.items():
        bust(fn()).save(ART / ("portrait_otter_%s.png" % name))
        print("만듦:", name)
