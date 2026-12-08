"""잔잔한 빗소리 (토독토독) 만들기. 실행: python3 tools/make_rain_soft.py
보통 비는 이 소리(rain_soft.wav), 장마 비는 거센 소리(rain.wav, make_sfx.py)를 써요. (2026-12-08 사용자 요청)
다른 효과음은 건드리지 않도록 따로 떼어 놨어요.
"""
from pathlib import Path
import math
import random
import struct
import wave

OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"
RATE = 22050
rnd = random.Random(1208)

dur, fade = 8.0, 0.6
n, nf = int(RATE * dur), int(RATE * fade)
total = n + nf
base = [0.0] * total

# 1) 아주 작은 '쏴아' 바탕 (낮게 깔린 부드러운 잡음)
y1 = y2 = 0.0
for i in range(total):
    y1 += 0.08 * (rnd.uniform(-1, 1) - y1)
    y2 += 0.08 * (y1 - y2)
    base[i] = y2 * 0.18


def drop(o, f0, vol, decay):
    """빗방울 하나: 살짝 위로 미끄러지는 '똑' + 아주 짧은 톡 소리"""
    m = int(RATE * decay * 6)
    ph = 0.0
    for i in range(m):
        if o + i >= total:
            break
        t = i / RATE
        f = f0 * (1.0 + 0.9 * (1 - math.exp(-t / 0.012)))
        ph += 2 * math.pi * f / RATE
        a = math.exp(-t / decay)
        click = rnd.uniform(-1, 1) * math.exp(-t / 0.0015) * 0.5
        base[o + i] += (math.sin(ph) + click) * a * vol


# 2) 토독토독 빗방울: 고르지 않게, 가끔 두세 개가 몰려서
t = 0.0
while t < dur + fade - 0.2:
    o = int(t * RATE)
    near = rnd.random() < 0.25  # 가까운 방울은 조금 크고 또렷하게
    drop(o, rnd.uniform(900, 1700) if near else rnd.uniform(1400, 2600),
         rnd.uniform(0.10, 0.16) if near else rnd.uniform(0.03, 0.07),
         rnd.uniform(0.010, 0.018))
    if rnd.random() < 0.3:  # 톡-톡 하고 이어지는 방울
        drop(o + int(rnd.uniform(0.05, 0.11) * RATE), rnd.uniform(1100, 2200), rnd.uniform(0.04, 0.09), 0.012)
    t += rnd.expovariate(7.0)  # 1초에 평균 7방울

# 끝을 처음과 겹쳐서 반복 이음새가 안 들리게
rain = base[:n]
for i in range(nf):
    k = i / nf
    rain[i] = base[i] * k + base[n + i] * (1 - k)
peak = max(abs(s) for s in rain)
rain = [s / peak * 0.8 for s in rain]

with wave.open(str(OUT / "rain_soft.wav"), "w") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in rain))
print("rain_soft.wav 완료")
