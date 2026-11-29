"""15차 Codex 그림: 할 일, 설정 아이콘. 그림만 왔으니 다른 버튼과 같은 동그라미 배지에 얹어요.
실행: python3 tools/import_batch15.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch15"
OUT = ROOT / "assets" / "art"
S = 768  # 크게 그린 뒤 192 로 줄여요


def tight(p, thr=40):
    return p.crop(p.getchannel("A").point(lambda v: 255 if v > thr else 0).getbbox())


def badge(fill_top, fill_bottom):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = S / 2
    def circ(r, col):
        d.ellipse((c - r, c - r, c + r, c + r), fill=col)
    circ(S * 0.49, (149, 107, 88, 255))       # 갈색 테두리
    circ(S * 0.47, (248, 244, 234, 255))      # 크림색 고리
    circ(S * 0.415, (149, 107, 88, 120))      # 고리 안쪽 옅은 선
    # 안쪽: 위는 밝고 아래는 진한 색
    inner = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    grad = Image.new("RGBA", (1, S))
    for y in range(S):
        t = y / (S - 1)
        grad.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(fill_top, fill_bottom)) + (255,))
    grad = grad.resize((S, S))
    mask = Image.new("L", (S, S), 0)
    r = S * 0.405
    ImageDraw.Draw(mask).ellipse((c - r, c - r, c + r, c + r), fill=255)
    im.paste(grad, (0, 0), mask)
    # 윗부분 반짝임
    hl = Image.new("L", (S, S), 0)
    ImageDraw.Draw(hl).ellipse((c - r * 0.8, c - r * 0.95, c + r * 0.8, c - r * 0.1), fill=60)
    im.paste(Image.new("RGBA", (S, S), (255, 255, 255, 255)), (0, 0), Image.composite(hl, Image.new("L", (S, S), 0), mask))
    return im


sheet = Image.open(SRC / "icons.png").convert("RGBA")
w, h = sheet.size
parts = [tight(sheet.crop((0, 0, w // 2, h))), tight(sheet.crop((w // 2, 0, w, h)))]
for name, p, top, bottom in (("icon_quest", parts[0], (255, 222, 120), (240, 180, 70)),
                             ("icon_settings", parts[1], (150, 210, 240), (90, 160, 215))):
    b = badge(top, bottom)
    s = S * 0.72 / max(p.size)
    p = p.resize((round(p.size[0] * s), round(p.size[1] * s)), Image.LANCZOS)
    b.alpha_composite(p, ((S - p.size[0]) // 2, (S - p.size[1]) // 2))
    b.resize((192, 192), Image.LANCZOS).save(OUT / f"{name}.png")
    print(name)
