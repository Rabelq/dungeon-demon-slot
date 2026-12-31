"""Тёмный бархат с ромбами за панелями карты."""
import os
import numpy as np
from PIL import Image
H, W = 900, 1600
y, x = np.mgrid[0:H, 0:W].astype(float)
u, v = x / 100 + y / 150, x / 100 - y / 150
fu, fv = np.abs(u % 1 - .5), np.abs(v % 1 - .5)
far = np.maximum(fu, fv)
light = 1 + 0.35 * (((np.floor(u) + np.floor(v)) % 2) - 0.5)
light += 0.9 * np.clip(1 - np.abs(far - 0.488) / 0.01, 0, 1) + 0.35 * np.clip(1 - np.abs(far - 0.4) / 0.006, 0, 1)
d = np.hypot(u % 1 - .5, v % 1 - .5)
light += 0.8 * (d < 0.09 + 0.05 * np.cos(4 * np.arctan2(u % 1 - .5, v % 1 - .5)))
vig = 1.15 - 0.75 * np.clip(np.hypot((x - W / 2) / W, (y - H / 2) / H) * 1.5, 0, 1)
noise = np.random.default_rng(1).normal(1, 0.05, (H, W))
img = np.dstack([c * light * vig * noise for c in (44, 12, 26)]).clip(0, 255).astype("uint8")
Image.fromarray(img).save(os.path.dirname(os.path.abspath(__file__)) + "/../../art/backdrop.webp", quality=85)
