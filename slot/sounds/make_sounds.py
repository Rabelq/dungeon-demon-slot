"""Собирает временные звуки слота. Запуск: python3 slot/sounds/make_sounds.py (нужен numpy)."""
import pathlib
import wave

import numpy as np

RATE = 44100
HERE = pathlib.Path(__file__).parent
rng = np.random.default_rng(3)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def bell(freq, seconds, decay=6.0):
    """Звон монетки: несколько негармоничных обертонов."""
    t = time(seconds)
    parts = [(1, 1), (2.01, 0.5), (2.98, 0.28), (4.17, 0.16), (5.43, 0.08)]
    sound = sum(a * np.sin(2 * np.pi * freq * k * t) * np.exp(-t * decay * k**0.6) for k, a in parts)
    return sound * np.minimum(t / 0.002, 1)


def noise(seconds, decay, low=1):
    """Шум, low сглаживает его и делает глуше."""
    raw = np.convolve(rng.normal(size=int(RATE * seconds)), np.ones(low) / low**0.5, "same")
    return raw * np.exp(-time(seconds) * decay)


def thump(start, end, seconds, decay):
    t = time(seconds)
    freq = end + (start - end) * np.exp(-t * 40)
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-t * decay)


def mix(*layers):
    """Слои вида (начало в секундах, громкость, звук)."""
    out = np.zeros(max(int(at * RATE) + len(sound) for at, _, sound in layers))
    for at, volume, sound in layers:
        begin = int(at * RATE)
        out[begin : begin + len(sound)] += volume * sound
    return out


def melody(notes, step, seconds, decay=5.0, volume=1.0):
    return [(i * step, volume, bell(440 * 2 ** (n / 12), seconds, decay)) for i, n in enumerate(notes)]


def riser(seconds):
    t = time(seconds)
    freq = 180 * 2 ** (1.6 * t / seconds)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    pulse = 0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(9 + 11 * t / seconds) / RATE)
    return (np.sin(phase) + 0.4 * np.sin(1.5 * phase) + 0.25 * np.sin(2 * phase)) * pulse * (0.35 + 0.65 * t / seconds)


def save(name, sound, peak):
    sound = sound / np.abs(sound).max() * peak
    fade = min(len(sound), int(RATE * 0.01))
    sound[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(HERE / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())


save("start", mix((0, 0.5, noise(0.05, 90, 4)), (0, 1, thump(170, 70, 0.2, 18)), (0.09, 0.5, noise(0.06, 70, 3)), (0.09, 0.8, thump(260, 120, 0.15, 25))), 0.5)
save("tick", mix((0, 1, noise(0.02, 260, 3)), (0, 0.7, bell(1500, 0.03, 90))), 0.13)
save("stop", mix((0, 0.6, noise(0.06, 80, 6)), (0, 1.2, thump(210, 85, 0.2, 20)), (0, 0.25, bell(980, 0.18, 22))), 0.55)
save("suspense", riser(1.15), 0.3)
save("win", mix(*melody([3, 7, 10], 0.07, 0.6, 7)), 0.4)
save("line", mix(*melody([3, 7, 10, 15, 10, 15, 19, 22], 0.085, 0.9, 5), *[(0.7 + i * 0.045, 0.3, bell(rng.uniform(2200, 3800), 0.25, 16)) for i in range(16)]), 0.55)
save("ask", mix(*melody([10, 5], 0.13, 0.4, 9)), 0.35)
save("choose", mix((0, 0.5, thump(300, 150, 0.1, 30)), (0.01, 1, bell(880, 0.35, 10))), 0.38)
save("boost", mix(*melody([15, 20, 27], 0.05, 0.5, 8, 0.8), (0, 0.15, noise(0.3, 9, 2))), 0.36)
save("frame_rare", mix(*melody([-2, 5], 0.09, 0.7, 5)), 0.32)
save("frame_epic", mix((0, 1.3, thump(120, 48, 0.9, 4)), *melody([-9, -2, 3, 6, 10], 0.06, 1.1, 3.5, 0.8)), 0.5)
save("buy", mix((0, 0.4, noise(0.05, 80, 3)), *[(at, 0.9, bell(f, 0.5, 8)) for at, f in [(0.04, 1319), (0.12, 1976)]]), 0.42)
save("charged", mix(*melody([10, 15, 22], 0.05, 0.7, 6), (0, 0.2, noise(0.2, 14, 2))), 0.42)
