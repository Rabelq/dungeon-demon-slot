"""Собирает временные звуки отряда. Запуск: python3 squad/sounds/make_sounds.py (нужен numpy)."""
import pathlib
import wave

import numpy as np

RATE = 44100
HERE = pathlib.Path(__file__).parent
rng = np.random.default_rng(5)


def noise(seconds, decay, low):
    raw = np.convolve(rng.normal(size=int(RATE * seconds)), np.ones(low) / low**0.5, "same")
    return raw * np.exp(-np.arange(len(raw)) / RATE * decay)


def thump(start, end, seconds, decay):
    t = np.arange(int(RATE * seconds)) / RATE
    freq = end + (start - end) * np.exp(-t * 40)
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-t * decay)


def save(name, peak, *layers):
    """Слои вида (начало в секундах, громкость, звук)."""
    out = np.zeros(max(int(at * RATE) + len(sound) for at, _, sound in layers))
    for at, volume, sound in layers:
        out[int(at * RATE) :][: len(sound)] += volume * sound
    out = out / np.abs(out).max() * peak
    out[-400:] *= np.linspace(1, 0, 400)
    with wave.open(str(HERE / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((out * 32767).astype("<i2").tobytes())


save("dice", 0.35, *[(at, rng.uniform(0.5, 1), noise(0.04, 110, 5) + thump(900, 600, 0.04, 90)) for at in np.linspace(0, 0.38, 8)])
save("dice_hit", 0.5, (0, 1.4, thump(200, 55, 0.45, 9)), (0, 0.5, noise(0.35, 14, 10)), (0.03, 0.4, thump(700, 420, 0.06, 60)))
save("land", 0.5, (0, 1.5, thump(150, 45, 0.5, 8)), (0, 0.6, noise(0.4, 12, 16)))
