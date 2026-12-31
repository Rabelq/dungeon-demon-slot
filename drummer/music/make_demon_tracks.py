"""Музыка демонических вещей: inferno.ogg, abyss.ogg, storm.ogg и разметка drummer/data/track_<id>.json.

Запуск: python drummer/music/make_demon_tracks.py [inferno abyss storm]
Нужны numpy и aud (идёт вместе с bpy). Основная музыка track.ogg здесь не трогается.
Удары героя берутся из той же разметки, поэтому звук и анимация совпадают по построению.
"""
import json
import pathlib
import sys

import bpy  # Без него aud не находится.
import aud
import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
RATE = 44100
rng = np.random.default_rng(13)
PHASES = ["Затишье", "Бит нарастает", "Тун-тун-тун...", "ТУДУН!"]


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def band(sound, low, high):
    """Полоса частот с мягкими краями, через спектр."""
    n = len(sound) + 2048
    spectrum = np.fft.rfft(sound, n)
    f = np.fft.rfftfreq(n, 1 / RATE)
    gain = 1 / (1 + (f / high) ** 6)
    if low > 0:
        gain = gain / (1 + (low / np.maximum(f, 1e-3)) ** 6)
    return np.fft.irfft(spectrum * gain, n)[:len(sound)]


def noise(seconds):
    return rng.normal(size=int(RATE * seconds))


def sweep(start, end, seconds, speed):
    t = time(seconds)
    return np.sin(2 * np.pi * np.cumsum(end + (start - end) * np.exp(-t * speed)) / RATE)


def hz(semitones):
    """Полутоны от ми большой октавы (82.4 Гц)."""
    return 82.41 * 2 ** (semitones / 12)


def edges(t, seconds, rise, fall):
    return np.minimum(t / rise, 1) * np.clip((seconds - t) / fall, 0, 1)


def saw(freq, seconds, spread=0.006):
    t = time(seconds)
    return sum(2 * ((freq * d * t + rng.random()) % 1) - 1 for d in (1 - spread, 1, 1 + spread)) / 3


def kick(low=48, seconds=0.32):
    t = time(seconds)
    return np.tanh(2.6 * sweep(200, low, seconds, 40) * np.exp(-t * 9)) + 0.3 * band(noise(seconds), 3000, 12000) * np.exp(-t * 200)


def snare(tone=190, decay=16, seconds=0.35):
    t = time(seconds)
    return 0.7 * sweep(tone * 1.7, tone, seconds, 40) * np.exp(-t * 20) + band(noise(seconds), 900, 9000) * np.exp(-t * decay) * 0.8


def hat(decay):
    t = time(0.25)
    return band(noise(0.25), 7500, 16000) * np.exp(-t * decay)


def crash(seconds=2.0):
    t = time(seconds)
    return band(noise(seconds), 3500, 15000) * np.exp(-t * 2.4)


def taiko(tone, seconds=1.0, decay=5.0):
    """Барабан героя, тот же характер, что в основной музыке."""
    t = time(seconds)
    body = sweep(tone * 2.3, tone, seconds, 30) * np.exp(-t * decay)
    ring = sweep(tone * 3.4, tone * 1.59, seconds, 30) * np.exp(-t * decay * 2) * 0.45
    stick = band(noise(seconds), 300, 3200) * np.exp(-t * 45) * 1.6
    knock = sweep(420, tone * 3.1, seconds, 60) * np.exp(-t * 16) * 0.6
    return np.tanh(1.8 * (body * 0.8 + ring + stick + knock))


def guitar(root, seconds, muted):
    """Перегруженная квинта. muted: приглушена ладонью."""
    t = time(seconds)
    raw = saw(hz(root), seconds) + saw(hz(root + 7), seconds) + 0.6 * saw(hz(root + 12), seconds)
    if muted:
        raw = raw * np.exp(-t * 22)
    loud = np.tanh(7 * band(raw, 90, 2600))
    return band(loud, 110, 4200) * edges(t, seconds, 0.002, 0.02)


def bell(freq, seconds=3.0):
    t = time(seconds)
    return sum(a * np.sin(2 * np.pi * freq * k * t) * np.exp(-t * d) for k, a, d in ((0.5, 0.6, 0.9), (1, 1, 1.3), (1.19, 0.5, 1.6), (1.5, 0.4, 2), (2.0, 0.5, 2.5), (2.74, 0.3, 4), (4.07, 0.15, 7)))


def choir(chord, seconds, slow=0.25):
    t = time(seconds)
    raw = sum(saw(hz(n), seconds, 0.008) for n in chord)
    voice = band(raw, 350, 750) + 0.6 * band(raw, 950, 1350)
    return voice * edges(t, seconds, slow, 0.3)


def sub(freq, seconds, drive=1.5):
    t = time(seconds)
    return np.tanh(drive * (np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(4 * np.pi * freq * t))) * edges(t, seconds, 0.008, 0.05)


def reese(freq, seconds, wobble):
    """Гудящий бас: расстроенные пилы, фильтр ходит волной."""
    t = time(seconds)
    raw = saw(freq, seconds, 0.012) + 0.5 * saw(freq * 2, seconds, 0.01)
    open_ = 0.5 + 0.5 * np.sin(2 * np.pi * wobble * t - np.pi / 2)
    return np.tanh(2 * (band(raw, 40, 350) + band(raw, 350, 2200) * open_)) * edges(t, seconds, 0.005, 0.03)


def lead(freq, seconds):
    t = time(seconds)
    return band(np.sign(np.sin(2 * np.pi * freq * t)) + saw(freq * 2, seconds) * 0.5, 300, 6000) * np.exp(-t * 7)


def riser(seconds):
    t = time(seconds)
    air = noise(seconds)
    return (band(air, 500, 2500) * (1 - t / seconds) + band(air, 4000, 14000) * t / seconds + 0.4 * np.sin(2 * np.pi * np.cumsum(140 * 2 ** (2.5 * t / seconds)) / RATE)) * (t / seconds) ** 2


def thunder(seconds=3.0):
    t = time(seconds)
    crack = band(noise(seconds), 800, 9000) * np.exp(-t * 14)
    roll = band(noise(seconds), 30, 220) * np.exp(-t * 1.5) * (1 + 0.6 * np.sin(2 * np.pi * 3.1 * t))
    return crack + 2.5 * roll


class Song:
    def __init__(self, bpm, cycle, cycles, starts, hits):
        self.bpm, self.cycle, self.cycles, self.starts = bpm, cycle, cycles, starts
        self.beat = RATE * 60 / bpm
        self.length = round(self.beat * cycle * cycles)
        self.layers = {name: np.zeros((self.length, 2)) for name in ("drums", "hero", "tune", "low")}
        self.hits = hits + self._words()
        for lap in range(cycles):
            for hit in self.hits:
                tone = {"left": 62, "right": 78, "both": 55}[hit["drum"]]
                word = "word" in hit
                self.add("hero", lap * cycle + hit["beat"], taiko(tone, 1.3 if word else 0.8, 3.5 if word else 6), hit["power"] * (1.25 if word else 0.75), {"left": -0.25, "right": 0.25, "both": 0}[hit["drum"]])
                if hit.get("word") == "ДУН!":
                    self.add("hero", lap * cycle + hit["beat"], sweep(110, 32, 1.4, 5) * np.exp(-time(1.4) * 2.2), 0.8)

    def _words(self):
        """Последний разгон перед бафом. Его темп одинаков во всей музыке: слова должны успеть прочитаться."""
        signal, buff = self.starts[2], self.starts[3]
        step = (buff - signal) / 4
        words = [(0, 0.8, "left", "ТУН"), (1, 0.85, "right", "ТУН"), (2, 0.9, "left", "ТУН"), (3.5, 0.8, "right", "ТУ"), (4, 1.0, "both", "ДУН!")]
        return [{"beat": signal + at * step, "power": power, "drum": drum, "word": word} for at, power, drum, word in words]

    def sec(self, beats):
        return beats * self.beat / RATE

    def add(self, layer, beat, sound, volume=1.0, pan=0.0):
        """Хвосты с конца переходят в начало: петля без щелчка."""
        at = (round(beat * self.beat) + np.arange(len(sound))) % self.length
        data = self.layers[layer]
        np.add.at(data[:, 0], at, sound * volume * min(1, 1 - pan))
        np.add.at(data[:, 1], at, sound * volume * min(1, 1 + pan))

    def finish(self, name, hush_from, room=0.3):
        hush = np.ones(self.length)
        for lap in range(self.cycles):
            for beat in range(hush_from, self.cycle):
                if not self.starts[2] <= beat < self.starts[3]:
                    at = (round((lap * self.cycle + beat) * self.beat) + np.arange(int(self.beat * 0.45))) % self.length
                    hush[at] = np.minimum(hush[at], np.linspace(0.4, 1, len(at)))
        hush = hush[:, None]
        lay = self.layers
        mix = lay["drums"] * 0.8 + lay["hero"] + (lay["low"] + lay["tune"]) * hush
        wet = lay["hero"] * 0.8 + lay["tune"] * hush + lay["drums"] * 0.15
        t = time(1.6)
        for side in range(2):
            impulse = band(noise(1.6) * np.exp(-t * 4.5), 0, 4500)
            impulse /= np.sqrt((impulse ** 2).sum())
            # Эхо по кольцу.
            mix[:, side] += room * np.fft.irfft(np.fft.rfft(wet[:, side]) * np.fft.rfft(impulse, self.length), self.length)
        mix = np.stack([mix[:, s] - 0.5 * band(mix[:, s], 0, 90) for s in range(2)], 1)
        mix = np.tanh(mix * 1.15)
        mix *= 0.89 / np.abs(mix).max()
        path = HERE / (name + ".ogg")
        aud.Sound.buffer(mix.astype(np.float32), RATE).write(str(path), RATE, aud.CHANNELS_STEREO, aud.FORMAT_S16, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 192000)
        ids = ["calm", "build", "signal", "buff"]
        chart = {"_о_файле": "Собрано drummer/music/make_demon_tracks.py, руками не править.", "bpm": self.bpm, "offset": 0.0, "cycle_beats": self.cycle,
                 "phases": [{"id": i, "from": f, "name": n} for i, f, n in zip(ids, self.starts, PHASES)],
                 "hits": sorted(self.hits, key=lambda hit: hit["beat"])}
        (HERE.parent / "data" / ("track_%s.json" % name)).write_text(json.dumps(chart, ensure_ascii=False, indent=1), encoding="utf-8")
        print("%s: %.2f с" % (path.name, self.length / RATE), flush=True)


def roll(pairs):
    """Удары героя: (доля, сила), руки чередуются. Сильнее 0.65 бьют обе."""
    return [{"beat": at, "power": power, "drum": "both" if power >= 0.65 else ("left", "right")[i % 2]} for i, (at, power) in enumerate(pairs)]


def inferno():
    """Тяжёлый металл: перегруженные квинты, двойная бочка."""
    calm = [(b, 0.25) for b in (0, 3, 4, 7)]
    build = [(8 + b * 0.75, 0.3 + b * 0.02) for b in range(16)]
    buff = [(24 + b, p) for b, p in ((1, 0.5), (1.5, 0.5), (2, 0.7), (3, 0.5), (3.5, 0.55), (4, 0.75), (5, 0.5), (5.5, 0.5), (6, 0.7), (7, 0.55), (7.25, 0.55), (7.5, 0.6), (7.75, 0.6))]
    s = Song(150, 32, 4, [0, 8, 20, 24], roll(calm + build + buff))
    riffs = [[0, 0, 0, 1, 0, 0, 3, 1], [0, 0, 0, 1, 0, 0, 6, 5]]
    for lap in range(4):
        at = lap * 32
        riff = riffs[lap % 2]
        s.add("low", at, sub(hz(-12), s.sec(8)), 0.25)
        s.add("tune", at, choir((12, 13, 19), s.sec(8), 1.0), 0.16)
        for i in range(4):
            s.add("tune", at + i * 2, guitar(-12 + (1 if i == 3 else 0), s.sec(1.9), False), 0.1 + 0.03 * i, (-0.4, 0.4)[i % 2])
        for i in range(24):  # Галоп: восьмая и две шестнадцатых.
            beat = 8 + i * 0.5
            root = -12 + riff[i // 3 % 8]
            grow = i / 24
            for d in ((0,) if i % 2 == 0 else (0, 0.25)):
                s.add("tune", at + beat + d, guitar(root, s.sec(0.24), True), 0.24 + 0.16 * grow, -0.45)
                s.add("tune", at + beat + d, guitar(root, s.sec(0.24), True), 0.24 + 0.16 * grow, 0.45)
                s.add("drums", at + beat + d, kick(), 0.3 + 0.4 * grow)
            if i % 4 == 2:
                s.add("drums", at + beat, snare(), 0.4 + 0.4 * grow)
            s.add("drums", at + beat, hat(30), 0.12)
        s.add("tune", at + 20, riser(s.sec(4) - 0.03), 0.22)
        s.add("drums", at + 24, crash(), 0.5)
        s.add("drums", at + 28, crash(), 0.35)
        for i in range(32):
            beat = 24 + i / 4
            s.add("drums", at + beat, kick(52, 0.2), 0.8 if i % 2 == 0 else 0.55)
            if i % 2 == 0:
                s.add("drums", at + beat, hat(22), 0.28, 0.3)
            if i % 8 == 4:
                s.add("drums", at + beat, snare(), 1.1)
        for i, note in enumerate(riff):
            for pan in (-0.6, 0.6):
                s.add("tune", at + 24 + i, guitar(-12 + note, s.sec(0.7), False), 0.42, pan)
                s.add("tune", at + 24 + i + 0.75, guitar(-12 + note, s.sec(0.22), True), 0.36, pan)
            s.add("low", at + 24 + i, sub(hz(-12 + note), s.sec(0.9), 3), 0.4)
        for i, note in enumerate([24, 25, 24, 20, 19, 20, 24, 27, 25, 24, 20, 19, 17, 19, 20, 13]):
            s.add("tune", at + 24 + i / 2, lead(hz(note), s.sec(0.5)), 0.2, 0.15)
    s.finish("inferno", 8, 0.22)


def abyss():
    """Медленный дум со дна: колокола, суб-бас, хор."""
    calm = [(0, 0.3), (2, 0.25), (3.5, 0.2)]
    build = [(4 + b, 0.35 + b * 0.04) for b in (0, 0.75, 1.5, 2, 3, 3.5, 4, 4.5, 5, 5.25, 5.5, 5.75)]
    buff = [(12 + b, p) for b, p in ((0.75, 0.5), (1.5, 0.55), (2, 0.8), (2.75, 0.5), (3, 0.55), (3.5, 0.7))]
    s = Song(88, 16, 6, [0, 4, 10, 12], roll([(b, min(p, 0.6)) for b, p in calm + build] + buff))
    chords = [(12, 15, 19), (8, 12, 15), (10, 13, 17)]
    tune = [[24, 22, 19, 20], [24, 27, 26, 20], [22, 20, 19, 13]]
    for lap in range(6):
        at = lap * 16
        chord, line = chords[lap % 3], tune[lap % 3]
        root = chord[0] - 24
        s.add("low", at, sub(hz(root), s.sec(10), 1.2), 0.38)
        s.add("tune", at, choir(chord, s.sec(10), 2.5), 0.2)
        for i, beat in enumerate((0, 1.5, 3)):
            s.add("tune", at + beat, bell(hz(line[i])), 0.16, (-0.4, 0.4, 0)[i])
        for i in range(6):
            grow = i / 6
            s.add("drums", at + 4 + i, kick(40, 0.5), 0.5 + 0.3 * grow)
            s.add("drums", at + 4 + i + 0.5, hat(14), 0.08 + 0.08 * grow, 0.3)
            if i % 2:
                s.add("drums", at + 4 + i, snare(140, 7, 0.8), 0.3 + 0.4 * grow)
            s.add("tune", at + 4 + i, bell(hz(line[i % 4]), 2.0), 0.1 + 0.05 * grow, (-0.3, 0.3)[i % 2])
        s.add("tune", at + 10, riser(s.sec(2) - 0.03), 0.22)
        s.add("drums", at + 12, crash(3.0), 0.4)
        s.add("tune", at + 12, bell(hz(12 + chord[0] - 12), 4.0), 0.5)
        s.add("tune", at + 12, choir(chord + (chord[0] + 12,), s.sec(4), 0.05), 0.6)
        for i, note in enumerate((0, 0, 1, 3)):
            s.add("low", at + 12 + i, sub(hz(root + note), s.sec(0.95), 3), 0.7)
            for pan in (-0.6, 0.6):
                s.add("tune", at + 12 + i, guitar(root + 12 + note - 12, s.sec(0.95), False), 0.26, pan)
            s.add("tune", at + 12 + i, bell(hz(line[i] + 12), 1.6), 0.24, (-0.3, 0.3)[i % 2])
            s.add("drums", at + 12 + i, kick(38, 0.6), 1.0)
            s.add("drums", at + 12 + i + 0.5, hat(12), 0.2, 0.3)
        for beat in (13, 15):
            s.add("drums", at + beat, snare(140, 6, 0.9), 1.1)
    s.finish("abyss", 4, 0.5)


def storm():
    """Драм-н-бэйс в грозу: ломаный бит, гудящий бас, быстрые арпеджио."""
    calm = [(b, 0.25) for b in (0, 2.5, 4, 6.5)]
    build = [(8 + b, 0.3 + b * 0.02) for b in (0, 1, 1.5, 2.5, 3, 4, 5, 5.5, 6.5, 7, 8, 8.5, 9, 9.5, 10, 10.5, 11, 11.5)]
    buff = [(24 + b, p) for b, p in ((1, 0.55), (1.5, 0.5), (2.5, 0.7), (3, 0.55), (4, 0.75), (5, 0.55), (5.5, 0.5), (6.5, 0.7), (7, 0.6), (7.5, 0.6))]
    s = Song(172, 32, 4, [0, 8, 20, 24], roll(calm + build + buff))
    arps = [(24, 27, 31, 34), (20, 24, 27, 31), (22, 26, 29, 34), (19, 22, 27, 31)]
    for lap in range(4):
        at = lap * 32
        s.add("drums", at, thunder(), 0.35, (-0.4, 0.4)[lap % 2])
        s.add("tune", at, choir((12, 15, 19), s.sec(8), 0.8), 0.15)
        s.add("low", at, sub(hz(-12), s.sec(8)), 0.25)
        for i in range(16):
            s.add("tune", at + i / 2, lead(hz(arps[i // 4][i % 4]), s.sec(0.5)), 0.08 + 0.004 * i, (-0.5, 0.5)[i % 2])
        for i in range(48):
            beat, grow, chord = 8 + i / 4, i / 48, arps[i // 12]
            s.add("tune", at + beat, lead(hz(chord[(i * 3) % 4]), s.sec(0.3)), 0.12 + 0.12 * grow, (-0.4, 0.4)[i % 2])
            s.add("drums", at + beat, hat(45), 0.07 + 0.1 * grow, 0.2)
            if i % 16 in (0, 10):
                s.add("drums", at + beat, kick(), 0.5 + 0.3 * grow)
            if i % 8 == 4 or i >= 40 and i % 2 == 0 or i >= 44:
                s.add("drums", at + beat, snare(210, 22), 0.3 + 0.35 * grow)
        for i in range(3):
            s.add("low", at + 8 + i * 4, reese(hz((-12, -16, -14)[i]), s.sec(3.9), 1.4), 0.2 + 0.08 * i)
        s.add("tune", at + 20, riser(s.sec(4) - 0.03), 0.24)
        s.add("drums", at + 24, crash(), 0.45)
        s.add("drums", at + 24, thunder(), 0.7)
        for i in range(32):
            beat = 24 + i / 4
            s.add("drums", at + beat, hat(40 if i % 4 != 2 else 14), 0.24 if i % 2 == 0 else 0.13, 0.25)
            if i % 16 in (0, 3, 10, 11):
                s.add("drums", at + beat, kick(), 1.0)
            if i % 8 == 4:
                s.add("drums", at + beat, snare(210, 18), 1.2)
            elif i % 16 in (7, 9, 15):
                s.add("drums", at + beat, snare(230, 34), 0.35)
            chord = arps[(i // 8) % 4]
            s.add("tune", at + beat, lead(hz(chord[(i * 3) % 4] + (12 if i % 8 == 6 else 0)), s.sec(0.35)), 0.3, (-0.35, 0.35)[i % 2])
        for i, note in enumerate((-12, -16, -14, -17)):
            s.add("low", at + 24 + i * 2, reese(hz(note), s.sec(1.95), (2.87, 5.73)[i % 2]), 0.5)
            s.add("low", at + 24 + i * 2, sub(hz(note), s.sec(1.95), 2), 0.35)
    s.finish("storm", 8, 0.25)


for made in (inferno, abyss, storm):
    if len(sys.argv) < 2 or made.__name__ in sys.argv[1:]:
        made()
