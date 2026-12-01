"""(옛 임시 그림) 도감 버튼. 지금은 사용자 그림 art_src/codex/batch24/icon_book.png 를 씀. 다시 돌리면 덮어써요."""
from PIL import Image, ImageDraw

S = 4  # 크게 그리고 줄여서 매끈하게
W = 192 * S
img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
ink = (74, 46, 33, 255)

def rr(box, r, fill, outline=None, width=0):
    d.rounded_rectangle([v * S for v in box], radius=r * S, fill=fill, outline=outline, width=width * S)

# 그림자
rr((34, 40, 166, 172), 18, (0, 0, 0, 50))
# 뒤표지
rr((28, 30, 160, 164), 18, (150, 88, 48, 255), ink, 6)
# 종이
rr((40, 36, 154, 152), 10, (255, 246, 222, 255), ink, 4)
# 앞표지
rr((24, 26, 146, 158), 18, (232, 120, 72, 255), ink, 6)
# 책등 띠
rr((24, 26, 48, 158), 14, (196, 86, 52, 255), ink, 6)
# 이름표
rr((62, 50, 130, 132), 14, (255, 236, 180, 255), ink, 5)
# 잎사귀 두 장 + 줄기 (농장 도감)
cx, cy = 96, 92
d.ellipse([(cx - 26) * S, (cy - 22) * S, (cx + 2) * S, (cy + 2) * S], fill=(110, 190, 80, 255), outline=ink, width=4 * S)
d.ellipse([(cx - 2) * S, (cy - 26) * S, (cx + 26) * S, (cy - 2) * S], fill=(140, 210, 90, 255), outline=ink, width=4 * S)
d.line([cx * S, (cy - 4) * S, cx * S, (cy + 26) * S], fill=ink, width=5 * S)
# 별 반짝
def star(x, y, r):
    pts = []
    import math
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        rad = r if i % 2 == 0 else r * 0.45
        pts.append(((x + rad * math.cos(a)) * S, (y - rad * math.sin(a)) * S))
    d.polygon(pts, fill=(255, 214, 64, 255), outline=ink)
star(150, 34, 20)
img = img.resize((192, 192), Image.LANCZOS)
img.save("assets/art/icon_book.png")
print("ok")
