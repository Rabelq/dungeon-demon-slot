"""Рендер листов: строки это повороты (0 к камере, дальше вправо, 4 от камеры), столбцы это кадры.

Запуск: python sprites.py <имя> [имя...]   Нужны bpy 5.3 и pillow.
"""
import importlib
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art")
WAYS = [0, 45, 90, 135, 180]
# Модуль, кадров, размер клетки, единиц в клетке, высота середины, повороты, есть ли слой цвета.
SHEETS = {name: ("warriors", 4, 256, 4.0, 1.12, WAYS, True) for name in ("archer", "blade", "tank", "mage", "trickster")}
SHEETS |= {
    "beetle": ("monsters", 8, 192, 3.9, 0.6, WAYS, False),
    "spider": ("monsters", 8, 192, 3.9, 0.7, WAYS, False),
    "orc": ("monsters", 8, 224, 3.5, 1.1, WAYS, False),
    "ogre": ("monsters", 8, 256, 3.9, 1.25, WAYS, False),
    "croupier": ("monsters", 10, 320, 4.6, 1.5, WAYS, False),
    "hero": ("hero", 9, 512, 4.6, 1.25, [0], False),
}


def outline(image, width):
    """Тёмный контур, чтобы фигурка читалась на любом полу."""
    alpha = image.getchannel("A").point(lambda a: min(255, a * 2))
    fat = alpha.filter(ImageFilter.MaxFilter(width * 2 + 1)).filter(ImageFilter.GaussianBlur(0.8))
    back = Image.new("RGBA", image.size, (22, 11, 18, 0))
    back.putalpha(fat.point(lambda a: a * 235 // 255))
    back.alpha_composite(image)
    return back


def sheet(name):
    module, frames, cell, units, middle, ways, tinted = SHEETS[name]
    model = importlib.import_module(module).ALL[name]
    reset()
    studio()
    camera((0, 0, middle), units, 32, cell)
    bpy.context.scene.render.threads_mode = "FIXED"
    bpy.context.scene.render.threads = int(os.environ.get("THREADS", 0)) or os.cpu_count()
    columns = frames if name != "hero" else 3
    size = (cell * columns, cell * (len(ways) if name != "hero" else 3))
    base, color = Image.new("RGBA", size), Image.new("RGBA", size)
    with tempfile.TemporaryDirectory() as temp:
        for frame in range(frames):
            clear_models()
            model(frame)
            for row, angle in enumerate(ways):
                if row:
                    spin_all(angle - ways[row - 1])
                at = (frame % columns * cell, (row if name != "hero" else frame // 3) * cell)
                shoot(temp + "/a.png", 40)
                picture = Image.open(temp + "/a.png").convert("RGBA")
                base.paste(outline(picture, 3 if cell > 200 else 2), at)
                if tinted:
                    shoot_mask(temp + "/b.png")
                    mask = Image.open(temp + "/b.png").convert("RGBA")
                    layer = picture.copy()
                    layer.putalpha(Image.composite(mask.convert("L"), Image.new("L", mask.size), mask.getchannel("A")))
                    color.paste(layer, at)
    os.makedirs(ROOT + "/figures", exist_ok=True)
    base.save(ROOT + "/figures/%s.webp" % name, quality=92, method=6)
    if tinted:
        color.save(ROOT + "/figures/%s_tint.webp" % name, quality=92, method=6, exact=True)


if __name__ == "__main__":
    for name in sys.argv[1:]:
        sheet(name)
