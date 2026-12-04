"""28차 그림(art_src/codex/batch28): 낚시 화면 배경 2장(개울·연못 / 바다 선착장), 뒷모습 낚시 해달 3포즈.
실행: python3 tools/import_batch28.py
포즈 그림의 늘어진 낚싯줄은 지워요: 게임이 낚싯대 끝에서 찌까지 줄을 그려요.
나오는 그림: fish_bg_fresh.png, fish_bg_sea.png, otter_fish_back.png (3컷 가로, 한 컷 520x520)
낚싯대 끝 위치(한 컷 안, 520 기준)는 scripts/fishing.gd 의 ROD_TIPS 와 같아야 해요.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch28"
OUT = ROOT / "assets" / "art"

for name in ["fish_bg_fresh", "fish_bg_sea"]:
    Image.open(SRC / f"{name}.png").convert("RGB").save(OUT / f"{name}.png")

im = Image.open(SRC / "otter_fishing_poses.png").convert("RGBA")
# (자를 칸 x0, x1), 늘어진 줄을 지울 곳 (x 이상, y 이상), 낚싯대 끝 (자른 그림 안)
POSES = [
    ((15, 670), (634, 138), (646, 132)),
    ((725, 1399), (654, 210), (668, 203)),
    ((1432, 2159), (676, 45), (688, 36)),
]
CELL = 760    # 자른 그림을 같은 자리에 두는 칸 (원본 크기)
SIZE = 520    # 게임에 넣는 한 컷 크기
sheet = Image.new("RGBA", (SIZE * 3, SIZE), (0, 0, 0, 0))
k = SIZE / CELL
for i, ((x0, x1), (ex, ey), tip) in enumerate(POSES):
    c = im.crop((x0, 0, x1, 724))
    px = c.load()
    for y in range(ey, c.size[1]):
        for x in range(ex, c.size[0]):
            px[x, y] = (0, 0, 0, 0)
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    cell.paste(c, (0, CELL - 724), c)
    cell = cell.resize((SIZE, SIZE), Image.LANCZOS)
    sheet.paste(cell, (i * SIZE, 0), cell)
    print("tip", i, (round(tip[0] * k), round((tip[1] + CELL - 724) * k)))
sheet.save(OUT / "otter_fish_back.png")
print("sheet", sheet.size)
