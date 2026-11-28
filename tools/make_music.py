"""임시 배경 음악 생성기 (계절마다 한 곡, 끊김 없이 반복). 실행: python3 tools/make_music.py
numpy 로 소리를 직접 합성하고 ffmpeg 로 ogg 로 줄여요. 나중에 진짜 음악으로 같은 이름의 파일을 바꾸면 돼요.
"""
from pathlib import Path
import subprocess
import tempfile
import wave

import numpy as np

OUT = Path(__file__).resolve().parent.parent / "assets" / "music"
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050

# 계절마다: 템포, 으뜸음(MIDI), 장/단조 화음 진행, 멜로디 악기 음색, 씨앗
SEASONS = {
    "spring": {"bpm": 96, "root": 60, "prog": [0, 5, 3, 4, 0, 5, 3, 4], "bright": 1.0, "seed": 3, "shaker": True},
    "summer": {"bpm": 108, "root": 62, "prog": [0, 3, 4, 0, 5, 3, 4, 4], "bright": 1.3, "seed": 11, "shaker": True},
    "autumn": {"bpm": 84, "root": 57, "prog": [0, 5, 3, 4, 5, 3, 0, 4], "bright": 0.8, "seed": 7, "shaker": False},
    "winter": {"bpm": 72, "root": 64, "prog": [0, 3, 5, 4, 0, 3, 4, 4], "bright": 0.6, "seed": 5, "shaker": False},
}
MAJOR = [0, 2, 4, 5, 7, 9, 11]
PENTA = [0, 2, 4, 7, 9]


def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def chord(root, degree):
    """장음계 degree(0=I) 위의 세 화음 (MIDI)"""
    return [root + MAJOR[(degree + k) % 7] + 12 * ((degree + k) // 7) for k in (0, 2, 4)]


def add(buf, start, sig):
    """반복되는 곡이라 끝을 넘친 소리는 앞으로 감아요"""
    n = len(buf)
    end = start + len(sig)
    if end <= n:
        buf[start:end] += sig
    else:
        cut = n - start
        buf[start:] += sig[:cut]
        buf[:end - n] += sig[cut:]


def pluck(freq, dur, bright):
    t = np.arange(int(RATE * dur)) / RATE
    e = np.exp(-t * 5.0) * np.minimum(1, t / 0.005)
    s = np.sin(2 * np.pi * freq * t) + 0.35 * bright * np.sin(4 * np.pi * freq * t) + 0.12 * bright * np.sin(6 * np.pi * freq * t)
    return s * e


def pad(freqs, dur):
    t = np.arange(int(RATE * dur)) / RATE
    e = np.minimum(1, t / 0.4) * np.minimum(1, (dur - t) / 0.5).clip(0)
    s = sum(np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 1.003 * t) for f in freqs)
    return s * e / len(freqs)


def bass(freq, dur):
    t = np.arange(int(RATE * dur)) / RATE
    tri = 2 * np.abs(2 * ((freq * t) % 1) - 1) - 1
    return tri * np.exp(-t * 2.5) * np.minimum(1, t / 0.01)


def shaker(dur, rng):
    n = int(RATE * dur)
    t = np.arange(n) / RATE
    noise = rng.uniform(-1, 1, n)
    noise = noise - np.concatenate([[0], noise[:-1]])  # 높은 소리만
    return noise * np.exp(-t * 40)


def make(name, cfg):
    rng = np.random.default_rng(cfg["seed"])
    beat = 60.0 / cfg["bpm"]
    bar = beat * 4
    bars = len(cfg["prog"]) * 2  # 진행을 두 번 (두 번째는 멜로디가 조금 달라요)
    total = int(RATE * bar * bars)
    mel = np.zeros(total)
    acc = np.zeros(total)
    root = cfg["root"]
    note = 2
    for b in range(bars):
        deg = cfg["prog"][b % len(cfg["prog"])]
        ch = chord(root, deg)
        t0 = int(RATE * bar * b)
        add(acc, t0, 0.22 * pad([midi_hz(m) for m in ch], bar))
        for k in range(4):  # 베이스: 1, 3박은 근음, 2, 4박은 5음
            m = ch[0] - 12 if k % 2 == 0 else ch[2] - 12
            add(acc, t0 + int(RATE * beat * k), 0.30 * bass(midi_hz(m), beat * 0.9))
        if cfg["shaker"]:
            for k in range(8):
                add(acc, t0 + int(RATE * beat * k / 2), (0.05 if k % 2 else 0.03) * shaker(0.08, rng))
        # 멜로디: 5음 음계를 걸어 다니며, 마디 첫 음은 화음 음에 맞춰요
        rhythms = [[2, 1, 1, 2, 2], [1, 1, 2, 1, 1, 2], [2, 2, 2, 2], [3, 1, 2, 2], [1, 1, 1, 1, 2, 2]]  # 8분음표 8개
        rhythm = rhythms[int(rng.integers(len(rhythms)))]
        pos = 0
        for i, length in enumerate(rhythm):
            if i == 0:
                target = (ch[0] - root) % 12
                note = min(range(len(PENTA)), key=lambda j: abs(PENTA[j] - target))
            else:
                note += int(rng.choice([-2, -1, 1, 1, 2]))
            note = max(0, min(9, note))
            m = root + 12 + PENTA[note % 5] + 12 * (note // 5)
            if rng.random() < 0.12 and i > 0:  # 가끔 쉬어요
                pos += length
                continue
            add(mel, t0 + int(RATE * beat * pos / 2), 0.28 * pluck(midi_hz(m), beat * length / 2 + 0.4, cfg["bright"]))
            pos += length
    # 살짝 울림 (간단한 에코)
    d = int(RATE * beat * 0.75)
    mel = mel + 0.25 * np.roll(mel, d) + 0.1 * np.roll(mel, 2 * d)
    mix = mel + acc
    mix = mix / (np.max(np.abs(mix)) + 1e-9) * 0.7
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / f"{name}.wav"
        with wave.open(str(wav), "w") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((mix * 32000).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3",
                        str(OUT / f"{name}.ogg")], check=True)
    print(name, round(total / RATE, 1), "s")


for name, cfg in SEASONS.items():
    make(f"bgm_{name}", cfg)
