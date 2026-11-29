"""14차 Codex 그림: 프롤로그 회상 사진 9장 (art_src/codex/batch14/intro_N.png -> assets/art/intro/intro_N.png, 1024x576)
실행: python3 tools/import_batch14.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src" / "codex" / "batch14"
OUT = ROOT / "assets" / "art" / "intro"
for n in range(1, 10):
    im = Image.open(SRC / f"intro_{n}.png").convert("RGB")
    # 16:9 로 가운데 맞춰 자르고 1024x576 (사진은 화면에 최대 880 폭이라 충분, APK 크기 줄이기)
    w, h = im.size
    tw = min(w, int(h * 16 / 9))
    th = int(tw * 9 / 16)
    im = im.crop(((w - tw) // 2, (h - th) // 2, (w - tw) // 2 + tw, (h - th) // 2 + th)).resize((1024, 576), Image.LANCZOS)
    im.save(OUT / f"intro_{n}.png")
    print("intro", n)
