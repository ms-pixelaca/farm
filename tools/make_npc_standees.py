"""비버 목수, 다람쥐 꼬마 임시 그림: 동그란 얼굴 그림을 나무 팻말에 붙인 모양 (Codex 그림이 오면 덮어써요).
실행: python3 tools/make_npc_standees.py  ->  assets/art/beaver_idle.png, squirrel_idle.png (320x320 두 장)"""
from PIL import Image, ImageDraw

for who in ["beaver", "squirrel"]:
    face = Image.open(f"assets/art/portrait_{who}.png").convert("RGBA").resize((190, 190), Image.LANCZOS)
    mask = Image.new("L", (190, 190), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, 189, 189), fill=255)
    sheet = Image.new("RGBA", (640, 320), (0, 0, 0, 0))
    for f in range(2):
        fr = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        d.ellipse((110, 284, 210, 304), fill=(0, 0, 0, 60))           # 그림자
        d.rounded_rectangle((150, 180, 170, 298), 6, fill=(150, 98, 60, 255), outline=(90, 56, 34, 255), width=4)  # 기둥
        dy = 2 * f
        d.ellipse((59, 7 + dy, 261, 209 + dy), fill=(255, 255, 255, 255), outline=(122, 76, 48, 255), width=6)
        fr.paste(face, (65, 13 + dy), mask)
        sheet.paste(fr, (f * 320, 0))
    sheet.save(f"assets/art/{who}_idle.png")
    print("saved", who)
