"""임시 효과음 생성기. 실행: python3 tools/make_sfx.py
간단한 소리를 수식으로 직접 만들어요 (외부 파일 없음). 나중에 진짜 효과음으로 같은 이름의 파일을 바꾸면 돼요.
"""
from pathlib import Path
import math
import random
import struct
import wave

OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050


def save(name, samples):
    with wave.open(str(OUT / f"{name}.wav"), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in samples))


def env(i, n, attack=0.01, release=1.0):
    t = i / RATE
    a = min(1.0, t / attack) if attack > 0 else 1.0
    return a * (1 - i / n) ** release


def tone(freqs, dur, release=2.0, wave_fn=math.sin, vol=0.5):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        f = freqs(t) if callable(freqs) else freqs
        out.append(wave_fn(2 * math.pi * f * t) * env(i, n, release=release) * vol)
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    return [sum(p[i] for p in parts if i < len(p)) for i in range(n)]


def seq(notes, step, dur, vol=0.4):
    out = [0.0] * int(RATE * (step * len(notes) + dur))
    for k, f in enumerate(notes):
        s = tone(f, dur, vol=vol)
        o = int(RATE * step * k)
        for i, v in enumerate(s):
            out[o + i] += v
    return out


rnd = random.Random(1)

# 씨앗 심기: 통통 튀는 "뽁"
save("plant", tone(lambda t: 520 - 900 * t, 0.12, release=3, vol=0.6))

# 물 주기: 쏴아 (거른 잡음)
n = int(RATE * 0.35)
prev = 0.0
splash = []
for i in range(n):
    prev = prev * 0.7 + rnd.uniform(-1, 1) * 0.3
    splash.append(prev * env(i, n, attack=0.02, release=1.5) * 1.4)
save("water", splash)

# 장애물 치우기: 퍽 (낮은 소리 + 잡음)
n = int(RATE * 0.2)
thud = [(math.sin(2 * math.pi * (140 - 300 * i / RATE) * i / RATE) * 0.7 + rnd.uniform(-1, 1) * 0.25)
        * env(i, n, attack=0.002, release=3) for i in range(n)]
save("clear", thud)

# 수확: 딸랑 (두 음)
save("harvest", seq([880, 1320], 0.07, 0.25, vol=0.35))

# 레벨업: 올라가는 아르페지오
save("levelup", seq([523, 659, 784, 1047], 0.09, 0.35, vol=0.3))

# 버튼: 톡
save("click", tone(1200, 0.05, release=4, vol=0.3))

# 요리: 보글보글
bub = [0.0] * int(RATE * 0.5)
for k in range(6):
    s = tone(lambda t, k=k: 300 + 400 * t * 10 + k * 40, 0.06, release=3, vol=0.3)
    o = int(RATE * 0.07 * k)
    for i, v in enumerate(s):
        bub[o + i] += v
save("cook", bub)

# 안 돼요: 낮은 두 음
save("nope", seq([330, 262], 0.08, 0.15, vol=0.3))

# 코인: 짤랑 (높은 두 음, 빠르게)
save("coin", seq([1568, 2093], 0.05, 0.2, vol=0.3))

# 할 일 완료 / 보상: 밝은 세 음
save("reward", seq([784, 988, 1175, 1568], 0.07, 0.3, vol=0.28))

# 닭: 꼬꼬 (빠르게 떨리는 높은 소리 두 번)
cluck = [0.0] * int(RATE * 0.38)
for k, base in enumerate((900, 1100)):
    sg = tone(lambda t, b=base: b + 180 * math.sin(2 * math.pi * 38 * t) - 600 * t, 0.11, release=1.5,
              wave_fn=lambda x: math.copysign(abs(math.sin(x)) ** 0.6, math.sin(x)), vol=0.35)
    o = int(RATE * 0.16 * k)
    for i, v in enumerate(sg):
        cluck[o + i] += v
save("chicken", cluck)

# 소: 음매 (낮고 길게, 살짝 올라갔다 내려와요)
moo = tone(lambda t: 150 + 40 * math.sin(math.pi * t / 0.7) + 3 * math.sin(2 * math.pi * 6 * t), 0.7, release=0.8,
           wave_fn=lambda x: math.sin(x) + 0.5 * math.sin(2 * x) + 0.25 * math.sin(3 * x), vol=0.3)
save("cow", moo)
print("효과음 생성 완료:", OUT)
