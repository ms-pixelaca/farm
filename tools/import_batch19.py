"""19차 Codex 그림: 이웃 대화 초상화와 표정 (거북 할아버지처럼 동그라미 없는 상반신).
받은 그림을 art_src/codex/batch19/ 에 넣고 실행: python3 tools/import_batch19.py
파일 이름: <이름>.png (기본), <이름>_<표정>.png (표정: happy sad surprised angry)
이름: turtle chef owl raccoon beaver squirrel seagull (거북 기본 그림은 turtle_portrait.png 로 저장해요)
투명 바깥을 잘라 내고 가슴을 바닥에 맞춰 512x512 로 assets/art/portrait_<이름>[_<표정>].png 에 저장해요.
배경이 투명하지 않은 그림(모서리가 불투명)은 넣지 않고 알려 줘요.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch19"
OUT = ROOT / "assets" / "art"
NPCS = ["turtle", "chef", "owl", "raccoon", "beaver", "squirrel", "seagull"]
FACES = ["", "happy", "sad", "surprised", "angry"]  # GameData.NPC_FACES, "" = 기본
SIZE = 512
PAD = 8

JOBS = [n + ("_" + f if f else "") for n in NPCS for f in FACES]

for n in JOBS:
    p = SRC / ("%s.png" % n)
    if not p.exists():
        continue
    im = Image.open(p).convert("RGBA")
    w, h = im.size
    corners = [im.getpixel((2, 2))[3], im.getpixel((w - 3, 2))[3]]
    if min(corners) > 40:
        print("배경이 투명하지 않아요, 건너뜀:", p.name)
        continue
    box = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    im = im.crop(box)
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, side - im.height))  # 아래(가슴)를 바닥에 맞춰요
    sq = sq.resize((SIZE - PAD * 2, SIZE - PAD * 2), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.paste(sq, (PAD, PAD))
    # 거북 할아버지 기본 그림은 예전 이름(turtle_portrait.png)을 그대로 써요
    out.save(OUT / ("turtle_portrait.png" if n == "turtle" else "portrait_%s.png" % n))
    print("넣음:", n)
