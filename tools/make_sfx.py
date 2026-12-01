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


# ---------------- 2차 효과음 (처음 10분 손맛) ----------------
rnd2 = random.Random(7)


def noise(dur, vol=0.4, release=2.0, lp=0.5):
    n = int(RATE * dur)
    out, y = [], 0.0
    for i in range(n):
        y = y + lp * (rnd2.uniform(-1, 1) - y)
        out.append(y * env(i, n, attack=0.004, release=release) * vol)
    return out


def at(parts):
    """[(시작 초, 소리)] 를 한 줄로 섞어요"""
    n = max(int(RATE * t) + len(s) for t, s in parts)
    out = [0.0] * n
    for t, s in parts:
        o = int(RATE * t)
        for i, v in enumerate(s):
            out[o + i] += v
    return out


# 먹기: 냠냠 (짧은 잡음 두 번 + 낮은 톡)
save("eat", at([(0.0, noise(0.08, 0.5, lp=0.25)), (0.0, tone(lambda t: 300 - 600 * t, 0.07, vol=0.35)),
                (0.14, noise(0.08, 0.5, lp=0.25)), (0.14, tone(lambda t: 340 - 600 * t, 0.07, vol=0.35))]))
# 사기: 짤랑 + 딸깍 (높은 음 두 개)
save("buy", at([(0.0, noise(0.04, 0.3, lp=0.9)), (0.03, tone(1320, 0.12, vol=0.3)), (0.09, tone(1760, 0.2, vol=0.3))]))
# 놓기: 퐁 (낮게 떨어지는 소리 + 흙 소리)
save("place", at([(0.0, tone(lambda t: 220 - 300 * t, 0.12, release=3, vol=0.6)), (0.0, noise(0.1, 0.25, lp=0.15))]))
# 창 열기: 뽀옹 (올라가는 짧은 소리)
save("pop", tone(lambda t: 420 + 1400 * t, 0.09, release=2.5, vol=0.35))
# 이야기 넘기기: 사락 (종이)
save("page", noise(0.22, 0.35, release=1.2, lp=0.6))
# 연구 완료, 새 기술: 반짝 (밝은 아르페지오)
save("chime", seq([1047, 1319, 1568, 2093], 0.07, 0.35, vol=0.28))


# ---------------- 3차 효과음 (더 귀엽게 + 새 소리) ----------------
rnd3 = random.Random(21)


def pluck(f, dur, vol=0.4, decay=8.0, bright=0.3):
    """마림바처럼 톡 치는 소리 (밑음 + 빨리 사라지는 높은 배음)"""
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        a = min(1.0, t / 0.003) * math.exp(-decay * t)
        s = math.sin(2 * math.pi * f * t) + bright * math.sin(2 * math.pi * f * 4 * t) * math.exp(-30 * t)
        out.append(s * a * vol)
    return out


def bell(f, dur, vol=0.3, decay=3.0):
    """종소리 (어긋난 배음이 섞인 맑은 소리)"""
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        a = min(1.0, t / 0.002)
        s = (math.sin(2 * math.pi * f * t) * math.exp(-decay * t)
             + 0.4 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-decay * 2 * t)
             + 0.2 * math.sin(2 * math.pi * f * 5.4 * t) * math.exp(-decay * 4 * t))
        out.append(s * a * vol)
    return out


def sweep(f0, f1, dur, vol=0.4, release=2.0):
    """f0 에서 f1 로 미끄러지는 소리 (위상을 이어서 깨끗하게)"""
    n = int(RATE * dur)
    out, ph = [], 0.0
    for i in range(n):
        k = i / n
        ph += 2 * math.pi * (f0 + (f1 - f0) * k) / RATE
        out.append(math.sin(ph) * env(i, n, attack=0.004, release=release) * vol)
    return out


def noise3(dur, vol=0.3, release=2.0, lp=0.5):
    n = int(RATE * dur)
    out, y = [], 0.0
    for i in range(n):
        y = y + lp * (rnd3.uniform(-1, 1) - y)
        out.append(y * env(i, n, attack=0.004, release=release) * vol)
    return out


# 씨앗 심기: 흙에 쏙 + 통통한 "뽁"
save("plant", at([(0.0, noise3(0.07, 0.25, lp=0.2)), (0.02, sweep(700, 380, 0.1, vol=0.5, release=3)),
                  (0.06, pluck(1047, 0.18, vol=0.18))]))
# 수확: 쑥 뽑히는 "뿅" + 반짝 두 음
save("harvest", at([(0.0, sweep(380, 900, 0.09, vol=0.45, release=1.5)), (0.08, pluck(1568, 0.3, vol=0.25)),
                    (0.15, pluck(2093, 0.35, vol=0.22))]))
# 버튼: 나무 톡
save("click", at([(0.0, pluck(1400, 0.05, vol=0.3, decay=60, bright=0.6)), (0.0, pluck(700, 0.04, vol=0.15, decay=70))]))
# 비료: 사락사락 + 영양분 반짝
save("fert", at([(0.0, noise3(0.12, 0.3, lp=0.6)), (0.1, noise3(0.12, 0.25, lp=0.6)),
                 (0.18, pluck(784, 0.25, vol=0.2)), (0.25, pluck(1175, 0.3, vol=0.18))]))
# 말하기: "뽀로롱" (게임에서 말하는 동물마다 음높이를 바꿔요)
save("talk", at([(0.0, sweep(520, 640, 0.06, vol=0.3, release=1.2)), (0.065, sweep(600, 700, 0.05, vol=0.26, release=1.2)),
                 (0.12, sweep(660, 560, 0.09, vol=0.26, release=1.6))]))
# 건물 짓기: 뚝딱뚝딱 (망치 세 번)
knocks = []
for k in range(3):
    knocks.append((0.17 * k, at([(0.0, pluck(180, 0.12, vol=0.5, decay=35)), (0.0, noise3(0.03, 0.35, lp=0.9)),
                                (0.0, pluck(1250 + 80 * k, 0.06, vol=0.2, decay=50))])))
knocks.append((0.52, seq([784, 1047], 0.08, 0.3, vol=0.2)))
save("build", at(knocks))
# 요리 완성: 띵~ (화덕 종)
save("cook_done", at([(0.0, bell(1760, 1.2, vol=0.28)), (0.14, bell(2349, 1.0, vol=0.22))]))
# 새소리: 짹짹 (짧게 미끄러지는 높은 소리 두세 번)
chirps = []
for k in range(3):
    f = 3200 + rnd3.uniform(-300, 300)
    chirps.append((0.11 * k, sweep(f, f - 900, 0.07, vol=0.18, release=1.5)))
save("bird", at(chirps))

# 빗소리: 끊김 없이 반복되는 4초 (잡음 + 톡톡 빗방울). 끝을 처음과 겹쳐서 이음새가 안 들려요
dur, fade = 4.0, 0.5
n, nf = int(RATE * dur), int(RATE * fade)
base, y = [], 0.0
for i in range(n + nf):
    y = y + 0.35 * (rnd3.uniform(-1, 1) - y)
    base.append(y * 0.35)
for _ in range(90):
    o = rnd3.randrange(0, n + nf - 800)
    f = rnd3.uniform(1800, 4200)
    for i in range(700):
        base[o + i] += math.sin(2 * math.pi * f * i / RATE) * math.exp(-i / 90) * 0.12
rain = base[:n]
for i in range(nf):
    k = i / nf
    rain[i] = base[i] * k + base[n + i] * (1 - k)
save("rain", rain)
print("3차 효과음 완료")
