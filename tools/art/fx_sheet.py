"""Белые частицы эффектов, цвет даёт игра. 4 x 2 клетки по 128. Нужны numpy и pillow."""
import os
import numpy as np
from PIL import Image

N = 128
y, x = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1
r, a = np.hypot(x, y), np.arctan2(y, x)
rng = np.random.default_rng(3)


def cloud(scale):
    total = np.zeros((N, N))
    for k in range(4):
        n = scale * 2 ** k
        grid = Image.fromarray((rng.random((n + 1, n + 1)) * 255).astype("uint8")).resize((N, N), Image.BICUBIC)
        total += np.asarray(grid) / 255 / 2 ** k
    return total / 1.875


def smooth(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


one = np.ones((N, N))
fall = np.clip(1 - r, 0, 1)
c1, c2 = cloud(4), cloud(6)
glow = (one, fall ** 2.2)
flame_r = np.hypot(x / (0.62 - 0.35 * np.clip(-y, 0, 1)), (y - 0.1) / 0.85)
flame = (one, smooth(1.05, 0.35, flame_r + (c1 - 0.5) * 0.7))
smoke = (0.55 + 0.45 * c2, smooth(1.0, 0.2, r + (c1 - 0.5) * 0.9) * 0.8)
star = (one, np.clip(np.exp(-np.abs(x) * 26) * (1 - np.abs(y)) + np.exp(-np.abs(y) * 26) * (1 - np.abs(x)) + np.exp(-r * r * 40), 0, 1) * smooth(1, 0.7, r))
d = np.abs(x) / 0.34 + np.abs(y) / 0.95
shard = (np.where(x < 0, 1.0, 0.68) * np.where(np.abs(x) < 0.03, 1.2, 1).clip(0, 1), smooth(1.0, 0.95, d))
ring = smooth(0.8, 0.72, r)
bubble = (one, ring * (0.22 + 0.78 * smooth(0.5, 0.75, r)) + smooth(0.2, 0.1, np.hypot(x + 0.28, y + 0.3)) * 0.7)
rock_r = r * (1 + 0.12 * np.sin(a * 5 + 1) + 0.08 * np.sin(a * 3))
rock = (np.clip(0.75 - 0.3 * (x + y) + (c2 - 0.5) * 0.5, 0.2, 1), smooth(0.8, 0.74, rock_r))
spin = (np.mod(a + r * 3.2, np.pi) / np.pi)
swirl = (one, smooth(0.35, 0.95, spin) * smooth(0.98, 0.7, r) * smooth(0.12, 0.4, r))

sheet = np.zeros((N * 2, N * 4, 4), "uint8")
for i, (light, alpha) in enumerate((glow, flame, smoke, star, shard, bubble, rock, swirl)):
    cell = np.dstack([light, light, light, np.clip(alpha, 0, 1)]).clip(0, 1) * 255
    sheet[i // 4 * N:i // 4 * N + N, i % 4 * N:i % 4 * N + N] = cell.astype("uint8")
Image.fromarray(sheet).save(os.path.dirname(os.path.abspath(__file__)) + "/../../art/fx.webp", lossless=True, exact=True)
