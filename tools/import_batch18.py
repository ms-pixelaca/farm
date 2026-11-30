"""18차 Codex 그림: 해달 대화 표정 초상화 6장 (거북 할아버지 초상화처럼 상반신).
받은 그림을 art_src/codex/batch18/ 에 넣고 실행: python3 tools/import_batch18.py
파일 이름: neutral.png happy.png cry.png angry.png surprised.png awkward.png
투명 바깥을 잘라 내고 가운데 맞춰 512x512 로 assets/art/portrait_otter_<표정>.png 에 저장해요.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch18"
OUT = ROOT / "assets" / "art"
FACES = ["neutral", "happy", "cry", "angry", "surprised", "awkward"]
SIZE = 512
PAD = 8

for f in FACES:
    p = SRC / ("%s.png" % f)
    if not p.exists():
        print("없음 (임시 그림 유지):", p.name)
        continue
    im = Image.open(p).convert("RGBA")
    box = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    im = im.crop(box)
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, side - im.height))  # 아래(가슴)를 바닥에 맞춰요
    sq = sq.resize((SIZE - PAD * 2, SIZE - PAD * 2), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.paste(sq, (PAD, PAD))
    out.save(OUT / ("portrait_otter_%s.png" % f))
    print("넣음:", f)
