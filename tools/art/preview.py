"""Быстрый просмотр моделей одной картинкой: preview.py модуль кадр угол имена..."""
import importlib
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from PIL import Image
module, frames, angles, names = sys.argv[1], sys.argv[2].split(","), sys.argv[3].split(","), sys.argv[4:]
m = importlib.import_module(module)
reset(); studio()
camera((0, 0, 1.05), float(os.environ.get("W", 3.6)), 32, 300)
tiles = []
for name in names or m.ALL:
    for f in frames:
        for a in angles:
            t = time.time()
            clear_models(); m.ALL[name](int(f)); spin_all(float(a))
            shoot("/tmp/art/p/%s.png" % len(tiles), 24)
            if os.environ.get("MASK"):
                shoot_mask("/tmp/art/p/%s.png" % len(tiles))
            tiles.append(Image.open("/tmp/art/p/%s.png" % len(tiles)).convert("RGBA"))
            print(name, f, a, round(time.time() - t, 2), file=sys.stderr)
cols = int(os.environ.get("COLS", 5))
out = Image.new("RGBA", (300 * min(cols, len(tiles)), 300 * -(-len(tiles) // cols)), (80, 40, 55, 255))
for i, tile in enumerate(tiles):
    out.alpha_composite(tile, (300 * (i % cols), 300 * (i // cols)))
out.save("/tmp/art/preview.png")
