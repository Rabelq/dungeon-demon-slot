"""Собирает временную музыку барабанщика из разметки drummer/data/track.json.

Запуск: python3 drummer/music/make_track.py (нужны numpy, scipy и ffmpeg).
Удары героя берутся из разметки, поэтому звук и анимация совпадают по построению.
"""
import json
import pathlib
import subprocess
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

HERE = pathlib.Path(__file__).parent
CHART = json.loads((HERE.parent / "data/track.json").read_text())
RATE = 44100
BEAT = RATE * 60 / CHART["bpm"]
CYCLE = CHART["cycle_beats"]
CYCLES = CHART["track_cycles"]
LENGTH = round(BEAT * CYCLE * CYCLES)
START = {phase["id"]: phase["from"] for phase in CHART["phases"]}
rng = np.random.default_rng(7)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def filtered(sound, kind, freq, order=2):
    return sosfilt(butter(order, freq, kind, fs=RATE, output="sos"), sound)


def noise(seconds):
    return rng.normal(size=int(RATE * seconds))


def sweep(start, end, seconds, speed):
    """Тон, который быстро падает от start к end."""
    t = time(seconds)
    return np.sin(2 * np.pi * np.cumsum(end + (start - end) * np.exp(-t * speed)) / RATE)


def note(semitones):
    """Полутоны от ре первой октавы."""
    return 293.66 * 2 ** (semitones / 12)


class Track:
    """Дорожка-кольцо: хвосты звуков с конца переходят в начало, поэтому петля без щелчка."""

    def __init__(self):
        self.data = np.zeros((LENGTH, 2))

    def add(self, beat, sound, volume=1.0, pan=0.0):
        at = (round(beat * BEAT) + np.arange(len(sound))) % LENGTH
        self.data[at, 0] += sound * volume * min(1, 1 - pan)
        self.data[at, 1] += sound * volume * min(1, 1 + pan)


# Инструменты

def kick():
    t = time(0.35)
    return np.tanh(2.5 * sweep(190, 48, 0.35, 38) * np.exp(-t * 9)) + 0.25 * filtered(noise(0.35), "highpass", 3000) * np.exp(-t * 220)


def clap():
    t = time(0.3)
    bursts = sum(np.exp(-np.maximum(t - d, 0) * 120) * (t >= d) for d in (0, 0.011, 0.022)) * 0.5 + np.exp(-t * 17)
    return filtered(noise(0.3), "bandpass", (900, 5200)) * bursts


def hat(decay):
    t = time(0.25)
    return filtered(noise(0.25), "highpass", 7500) * np.exp(-t * decay)


def taiko(tone, seconds=1.0, decay=5.0):
    """Большой барабан героя: низкая кожа, стук палки и гул корпуса."""
    t = time(seconds)
    body = sweep(tone * 2.3, tone, seconds, 30) * np.exp(-t * decay)
    ring = sweep(tone * 3.4, tone * 1.59, seconds, 30) * np.exp(-t * decay * 2) * 0.45
    stick = filtered(noise(seconds), "bandpass", (300, 3200)) * np.exp(-t * 45) * 1.6
    knock = sweep(420, tone * 3.1, seconds, 60) * np.exp(-t * 16) * 0.6  # Слышно и на динамиках ноутбука.
    return np.tanh(1.8 * (body * 0.8 + ring + stick + knock))


def cowbell(freq, seconds=0.35):
    t = time(seconds)
    tone = np.sign(np.sin(2 * np.pi * freq * t)) + np.sign(np.sin(2 * np.pi * freq * 1.503 * t))
    return filtered(tone, "bandpass", (freq * 0.9, min(freq * 5, 9000))) * (np.exp(-t * 11) + 0.6 * np.exp(-t * 60))


def bass(freq, seconds, drive):
    """Грязный 808."""
    t = time(seconds)
    phase = 2 * np.pi * np.cumsum(freq * (1 + 0.8 * np.exp(-t * 45))) / RATE
    shape = np.minimum(t / 0.004, 1) * np.minimum((seconds - t) / 0.03, 1) * np.exp(-t * 1.1)
    return np.tanh(drive * (np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.35 * np.sin(3 * phase + 1))) * shape


def saw(freq, seconds):
    t = time(seconds)
    return sum(2 * ((freq * d * t + rng.random()) % 1) - 1 for d in (0.994, 1, 1.006)) / 3


def choir(chord, seconds):
    """Тёмный «хор»: расстроенные пилы через две форманты."""
    t = time(seconds)
    raw = sum(saw(note(n), seconds) for n in chord)
    voice = filtered(raw, "bandpass", (350, 750)) + 0.6 * filtered(raw, "bandpass", (950, 1300))
    return voice * np.minimum(t / 0.25, 1) * np.minimum((seconds - t) / 0.3, 1)


def riser(seconds):
    t = time(seconds)
    grow = (t / seconds) ** 2
    air = noise(seconds)
    bright = filtered(air, "highpass", 4000)
    tone = np.sin(2 * np.pi * np.cumsum(140 * 2 ** (2.5 * t / seconds)) / RATE)
    return (filtered(air, "bandpass", (500, 2500)) * (1 - t / seconds) + bright * t / seconds + 0.4 * tone) * grow


def crash(seconds=2.2):
    t = time(seconds)
    return filtered(noise(seconds), "highpass", 3500) * np.exp(-t * 2.2)


drums, hero, tune, low = Track(), Track(), Track(), Track()
KICK, CLAP = kick(), clap()
HERO_TONES = {"left": 62, "right": 78, "both": 55}

# Мелодия колокольчика (восьмые, полутоны от ре): фригийский лад, тревожно и нагло.
HOOKS = [
    [12, None, 12, 13, None, 12, 8, None, 7, None, 7, 8, None, 5, 3, 1],
    [12, None, 12, 13, None, 12, 15, None, 13, None, 12, 8, None, 7, 5, 1],
]
ROOTS = [0, 0, 1, -2]  # Бас бафа, по одной ноте на два удара.
CHORDS = [[-12, -5, 0, 3], [-11, -4, 1, 5]]

for cycle in range(CYCLES):
    zero = cycle * CYCLE
    build, signal, buff = (zero + START[name] for name in ("build", "signal", "buff"))
    end = zero + CYCLE
    strong = cycle % 2  # Каждый второй круг чуть плотнее, чтобы не надоедало.

    # Удары героя, те же, что в анимации.
    for hit in CHART["hits"]:
        spoken = "word" in hit
        sound = taiko(HERO_TONES[hit["drum"]], 1.6 if spoken else 0.7, 3.2 if spoken else 7)
        hero.add(zero + hit["beat"], sound, hit["power"] ** 1.3 * (1.25 if spoken else 0.75), {"left": -0.25, "right": 0.25, "both": 0}[hit["drum"]])

    # Затишье: хор и редкие тарелочки.
    for i, chord in enumerate(CHORDS):
        tune.add(zero + i * 4, choir(chord, 4 * BEAT / RATE + 0.2), 0.3)
    for i in range(16):
        drums.add(zero + i / 2, hat(70), 0.05 if i % 2 else 0.025, 0.4 if i % 4 == 1 else -0.3)

    # Нарастание: бочка, бас и колокольчик открываются по одному, в конце дробь.
    for beat in range(build, signal):
        grow = (beat - build) / (signal - build)
        drums.add(beat, KICK, 0.45 + 0.35 * grow)
        for quarter in range(4):
            drums.add(beat + quarter / 4, hat(60 if quarter != 2 else 22), (0.06 + 0.08 * grow) * (1 if quarter == 2 else 0.6), 0.3 if quarter % 2 else -0.2)
        low.add(beat + 0.5, bass(note(-36 + (1 if beat % 4 == 3 else 0)), 0.4 * BEAT / RATE, 1.5 + 2 * grow), 0.2 + 0.25 * grow)
        if beat >= build + 4 and beat % 2:
            drums.add(beat, CLAP, 0.45 + 0.4 * grow)
    for i, tone in enumerate(HOOKS[0] + HOOKS[strong][:8]):
        if tone is not None:
            tune.add(build + i / 2, cowbell(note(tone)), 0.12 + 0.24 * i / 24)
    for i in range(16):
        drums.add(signal - 4 + i / 4, CLAP, 0.08 + 0.24 * (i / 16) ** 2)
    tune.add(build + 4, riser((signal - build - 4) * BEAT / RATE), 0.2)
    tune.add(build, choir(CHORDS[1], (signal - build) * BEAT / RATE), 0.09)

    # Тун-тун-тун-ту: всё замолкает, остаются барабаны героя и воздух перед ударом.
    tune.add(signal, riser(4 * BEAT / RATE - 0.03), 0.22)

    # Баф: полный ход.
    drums.add(buff, crash(), 0.4)
    low.add(buff, sweep(120, 30, 1.6, 4) * np.exp(-time(1.6) * 2), 0.5)
    for i in range(end - buff):
        beat = buff + i
        drums.add(beat, KICK, 0.95)
        if i % 4 == 3:
            drums.add(beat + 0.75, KICK, 0.7)
        if i % 2:
            drums.add(beat, CLAP, 1.3)
        for quarter in range(4):
            drums.add(beat + quarter / 4, hat(60 if quarter != 2 else 16), 0.4 if quarter == 2 else 0.22, 0.3 if quarter % 2 else -0.2)
        if i % 4 == 2 or strong and i % 4 == 0:
            for roll in range(6):
                drums.add(beat + 0.5 + roll / 12, hat(80), 0.1 + 0.02 * roll, 0.5 - roll / 6)
        root = ROOTS[i // 2 % 4]
        for at, length in ((0, 0.45), (0.5, 0.25), (0.75, 0.25)):
            low.add(beat + at, bass(note(-36 + root), length * BEAT / RATE, 4), 0.55)
    for i, tone in enumerate(HOOKS[strong]):
        if tone is not None:
            tune.add(buff + i / 2, cowbell(note(tone)), 0.75, -0.15)
            tune.add(buff + i / 2, cowbell(note(tone + 12)), 0.25, 0.35)
    for i in range(2):
        stab = choir(CHORDS[i], (end - buff) / 2 * BEAT / RATE)
        tune.add(buff + i * (end - buff) / 2, stab, 0.42)

# Бочка и герой приглушают бас и мелодию, чтобы удар пробивал.
hush = np.ones(LENGTH)
for cycle in range(CYCLES):
    for beat in range(START["build"], CYCLE):
        if not START["signal"] <= beat < START["buff"]:
            at = (round((cycle * CYCLE + beat) * BEAT) + np.arange(int(BEAT * 0.5))) % LENGTH
            hush[at] = np.minimum(hush[at], np.linspace(0.3, 1, len(at)))
hush = hush[:, None]


def room(data):
    """Короткое эхо зала, тоже по кольцу."""
    t = time(1.4)
    out = np.zeros_like(data)
    for side in range(2):
        impulse = filtered(noise(1.4) * np.exp(-t * 5), "lowpass", 4500)
        impulse /= np.sqrt((impulse**2).sum())
        wet = fftconvolve(data[:, side], impulse)
        out[:, side] = wet[:LENGTH]
        out[: len(wet) - LENGTH, side] += wet[LENGTH:]
    return out


mix = drums.data * 0.8 + hero.data + low.data * hush + tune.data * hush
mix += room(hero.data * 0.28 + tune.data * 0.3 * hush + drums.data * 0.05)
deep = np.stack([filtered(mix[:, side], "lowpass", 110, 1) for side in range(2)], 1)
mix = np.tanh((mix - 0.6 * deep) * 1.25)  # Меньше гула внизу: иначе ноутбук сыграет только шорох.
mix *= 0.89 / np.abs(mix).max()

raw = HERE / "track.wav"
with wave.open(str(raw), "wb") as file:
    file.setnchannels(2)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes((mix * 32767).astype("<i2").tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-c:a", "libvorbis", "-q:a", "6", HERE / "track.ogg"], check=True)
raw.unlink()
print("track.ogg, %.2f с, петля %d ударов" % (LENGTH / RATE, CYCLE * CYCLES))
