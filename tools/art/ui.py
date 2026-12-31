"""Мелочи: знаки стихий, места для башен, подставки по тирам, корпус автомата, монета, снаряды.

Запуск: python ui.py [icons] [pads] [slot] [coin] [shots]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *
from PIL import Image
from sprites import outline
from warriors import bone, gold, ink, leather, spade, steel, card

ART = os.path.abspath(HERE + "/../../art")
TEMP = "/tmp/art/ui.png"


def snap(samples=48):
    shoot(TEMP, samples)
    return Image.open(TEMP).convert("RGBA")


def save(image, name):
    image.save(ART + "/%s.webp" % name, quality=93, method=6)


def medal(color, corners):
    def disc(r0, r1, y0, y1, m):
        lathe([(r1, y0), (r1, y1), (r0, y1 + 0.03)] if r0 else [(r1, y0), (r1, y1), (0.01, y1)], m, turn=(90, 0, 0) if corners > 20 else (90, 30, 0), sides=corners)
    disc(0, 0.88, -0.1, 0.0, mat(color, 0.45, vary=0.35, bump=0.15, scale=4))
    rim = gold() if corners > 20 else mat("b8b0d8", 0.3, 0.7)
    lathe([(0.84, 0.0), (0.88, 0.09), (0.97, 0.09), (1.0, 0.0), (0.98, -0.1)], rim, turn=(90, 0, 0) if corners > 20 else (90, 30, 0), sides=corners)


def fire():
    out = [(0.0, 0.85), (0.16, 0.45), (0.32, 0.3), (0.38, 0.52), (0.56, 0.1), (0.5, -0.32), (0.24, -0.62), (-0.24, -0.62), (-0.5, -0.32), (-0.54, 0.08), (-0.36, 0.38), (-0.26, 0.1), (-0.12, 0.42)]
    plate(out, 0.04, mat("ff4a14", 0.4, glow=1.0), (0, -0.14, 0.02), bevel=0.06)
    plate(out, 0.03, mat("ff9a1e", 0.4, glow=1.4), (0.02, -0.26, -0.12), size=0.68, bevel=0.06)
    plate(out, 0.02, mat("ffe88a", 0.4, glow=1.6), (0.02, -0.36, -0.26), size=0.38, bevel=0.06)


def water():
    m = mat("2a9cff", 0.06, vary=0.12, glow=0.22)
    melt([ball((0, -0.16, -0.18), (0.48, 0.26, 0.46)), cone((0, -0.16, 0.05), (0, -0.16, 0.82), 0.4, 0.01)], m, 0.03, 4)
    ball((-0.2, -0.4, -0.12), (0.08, 0.04, 0.16), mat("e8f8ff", 0.2, glow=1.5), (0, 20, 0))
    ball((0.16, -0.42, -0.38), 0.05, mat("e8f8ff", 0.2, glow=1.5))


def air():
    m = mat("e8f4ff", 0.35, glow=0.35, vary=0.08)
    for z, x0, x1, r, up in ((0.3, -0.62, 0.22, 0.2, 1), (0.02, -0.72, 0.42, 0.18, 1), (-0.26, -0.5, 0.18, 0.18, -1)):
        pts = [(x0, -0.16, z), ((x0 + x1) / 2, -0.18, z), (x1, -0.18, z)]
        for k in range(1, 8):
            a = -math.pi / 2 + k * 0.62
            pts.append((x1 + math.cos(a) * r * (1 - k * 0.06), -0.18, z + up * (r + math.sin(a) * r * (1 - k * 0.06))))
        tube(pts, [0.02, 0.07, 0.085] + [0.08 - k * 0.007 for k in range(7)], m)


def earth():
    m = mat("a8703a", 0.8, bump=0.6, vary=0.35, scale=3)
    for x, z, s in ((-0.32, -0.22, 0.34), (0.32, -0.24, 0.32), (0.0, 0.1, 0.44), (0.04, -0.42, 0.26)):
        o = ball((x, -0.12, z), (s, s * 0.7, s), m, (20 * x * 5, 30, 40 * x), 7)
        for poly in o.data.polygons:
            poly.use_smooth = False
    tube([(-0.02, -0.46, 0.34), (0.08, -0.5, 0.1), (-0.06, -0.5, -0.05), (0.04, -0.48, -0.3)], 0.035, mat("ffb040", 0.4, glow=2.0))


def lightning():
    out = [(0.26, 0.82), (-0.48, -0.08), (-0.06, -0.08), (-0.24, -0.82), (0.5, 0.18), (0.08, 0.18)]
    plate(out, 0.05, mat("ffd21e", 0.25, glow=0.9), (0, -0.16, 0), bevel=0.05)
    plate(out, 0.03, mat("fff6b0", 0.3, glow=1.3), (0, -0.26, 0), size=0.62, bevel=0.03)


def poison():
    m = mat("8fe83a", 0.4, vary=0.25, glow=0.2)
    melt([ball((0, -0.12, 0.12), (0.48, 0.3, 0.42)), ball((0, -0.2, -0.3), (0.28, 0.2, 0.22))], m, 0.03, 4)
    for s in (-1, 1):
        ball((s * 0.19, -0.38, 0.06), (0.14, 0.08, 0.13), ink())
        cone((s * 0.62, -0.05, -0.62), (-s * 0.62, -0.05, -0.3), 0.06, 0.06, m)
    cone((0, -0.42, -0.06), (0, -0.44, -0.18), 0.06, 0.05, ink(), 3)
    for k in range(4):
        box((-0.135 + k * 0.09, -0.41, -0.42), (0.014, 0.02, 0.08), ink(), bevel=0)


def ice():
    m = mat("9fe6ff", 0.08, vary=0.12, glow=0.3)
    for k in range(6):
        a = math.tau * k / 6 + math.pi / 6
        d = Vector((math.cos(a), 0, math.sin(a)))
        cone((0, -0.18, 0), d * 0.8 + Vector((0, -0.14, 0)), 0.1, 0.02, m, 6, False)
        for s in (-1, 1):
            b = a + s * 0.8
            cone(d * 0.42 + Vector((0, -0.17, 0)), d * 0.42 + Vector((math.cos(b) * 0.27, -0.16, math.sin(b) * 0.27)), 0.06, 0.01, m, 6, False)
    ball((0, -0.24, 0), 0.17, mat("f4fdff", 0.05, glow=0.8), detail=6)


def dark():
    pts = [(0.62 * math.cos(math.radians(a)), 0.62 * math.sin(math.radians(a))) for a in range(50, 311, 10)]
    inner = [(0.2 + 0.5 * math.cos(math.radians(a)), 0.5 * math.sin(math.radians(a)) + 0.0) for a in range(285, 74, -10)]
    plate(pts + inner, 0.06, mat("a45aff", 0.25, glow=0.45), (-0.05, -0.14, 0), (0, -18, 0), bevel=0.05)
    star = [(math.cos(math.pi / 2 + k * math.pi / 5) * (0.24 if k % 2 == 0 else 0.1), math.sin(math.pi / 2 + k * math.pi / 5) * (0.24 if k % 2 == 0 else 0.1)) for k in range(10)]
    plate(star, 0.02, mat("ffe6ff", 0.3, glow=1.6), (0.3, -0.2, 0.08), bevel=0.02)


ICONS = [("fire", fire, "5a1208", 48), ("water", water, "0c2a5a", 48), ("air", air, "3a5068", 48), ("earth", earth, "3a2412", 48),
         ("lightning", lightning, "4a3a0c", 6), ("poison", poison, "1c3a10", 6), ("ice", ice, "143a56", 6), ("dark", dark, "22103e", 6)]


def icons():
    sheet = Image.new("RGBA", (192 * 4, 192 * 2))
    for i, (_, build, color, corners) in enumerate(ICONS):
        reset(); studio()
        lamp((-1, -3, 1.5), 60, "ffffff", 0.6)
        camera((0, 0, 0), 2.2, 0, 192)
        medal(color, corners)
        build()
        sheet.paste(outline(snap(), 2), (i % 4 * 192, i // 4 * 192))
    save(sheet, "icons")


def pads():
    """0 пустое место, 1..4 подставки по тирам."""
    sheet = Image.new("RGBA", (256 * 5, 256))
    looks = [None, ("4a2a4c", "8a5a3c"), ("3a4a6a", "d8a070"), ("6a2a80", "d4dcf0"), ("a01c30", "ffc84a")]
    for i, look in enumerate(looks):
        reset(); studio()
        camera((0, 0, 0), 2.6, 48, 256)
        if look is None:
            stone = mat("5a4048", 0.7, bump=0.4, scale=5)
            lathe([(1.0, 0), (0.98, 0.1), (0.82, 0.13), (0.78, 0.04), (0.01, 0.03)], stone, sides=10)
            lathe([(0.8, 0.05), (0.76, 0.09), (0.7, 0.07)], mat("c08a3a", 0.35, 0.7), sides=48)
            spade(0.5, mat("a8742c", 0.4, 0.7), (0, 0.05, 0.05), (-90, 0, 0), 0.01)
        else:
            body, trim = look
            metal = mat(trim, 0.3, 0.7, vary=0.12)
            face = mat(body, 0.35, vary=0.15)
            lathe([(0.98, 0), (1.0, 0.03), (1.0, 0.2), (0.96, 0.24), (0.01, 0.24)], face, sides=64)
            lathe([(0.9, 0.23), (0.93, 0.265), (0.99, 0.25), (1.02, 0.2), (1.0, 0.16)], metal, sides=64)
            lathe([(1.0, 0), (1.03, 0.02), (1.03, 0.06), (1.0, 0.08)], metal, sides=64)
            for k in range(10):
                a = math.tau * k / 10
                box((math.cos(a) * 0.985, math.sin(a) * 0.985, 0.11), (0.03, 0.11, 0.06), mat("fbf0e0", 0.4) if i < 4 else mat("ffc84a", 0.3, 0.7), (0, 0, math.degrees(a)), 0.01)
            for k in range((i - 1) * 4):
                a = math.tau * k / ((i - 1) * 4) + math.pi / 4
                ball((math.cos(a) * 1.0, math.sin(a) * 1.0, 0.24), 0.07, mat(["", "", "ff9a3a", "6ad0ff", "ff3a5a"][i], 0.1, glow=1.4), detail=8)
        sheet.paste(outline(snap(), 2), (i * 256, 0))
    save(sheet, "pads")


def slot():
    """Корпус автомата 328 x 228 с пустыми окнами. Лампочки стоят там же, где их зажигает machine.gd."""
    reset(); studio()
    lamp((-1.2, -4, 2.4), 90, "fff0d8", 0.8)
    scene = bpy.context.scene
    camera((0, 0, 0), 3.28, 0, 1312, 912)
    red = mat("a8162c", 0.22, vary=0.12)
    for x, z, w, h in ((0, 1.03, 1.64, 0.11), (0, -1.03, 1.64, 0.11), (-1.53, 0, 0.11, 1.14), (1.53, 0, 0.11, 1.14)):
        box((x, 0.03 if z else 0, z), (w, 0.1, h), red, bevel=0.05)
    # Золотая рамка вокруг окна и перемычки между барабанами.
    for z in (-0.94, 0.94):
        cone((-1.44, -0.1, z), (1.44, -0.1, z), 0.035, 0.035, gold())
    for x in (-1.44, 1.44):
        cone((x, -0.1, -0.94), (x, -0.1, 0.94), 0.035, 0.035, gold())
        for z in (-0.94, 0.94):
            ball((x, -0.12, z), 0.065, gold())
    for k in (-1, 1):
        cone((k * 0.48, -0.04, -0.93), (k * 0.48, -0.04, 0.93), 0.022, 0.022, gold())
    for z in (-1.125, 1.125):
        cone((-1.62, -0.08, z), (1.62, -0.08, z), 0.016, 0.016, gold())
    for x in (-1.625, 1.625):
        cone((x, -0.08, -1.13), (x, -0.08, 1.13), 0.016, 0.016, gold())
    w, h, across = 3.10, 2.10, 11
    step = w / (across - 1)
    down = round(h / step)
    spots = [(-w / 2 + i * step, z) for i in range(across) for z in (-h / 2, h / 2)] + [(x, -h / 2 + i * h / down) for i in range(1, down) for x in (-w / 2, w / 2)]
    for x, z in spots:
        lathe([(0.03, 0), (0.055, 0.0), (0.055, 0.03), (0.035, 0.035)], gold(), at=(x, -0.09, z), turn=(90, 0, 0), sides=20)
        ball((x, -0.12, z), 0.036, mat("b07a4a", 0.15, glow=0.1), detail=14)
    save(snap(64), "slot_frame")


def coin():
    """Монета в шести поворотах: 128 на кадр."""
    sheet = Image.new("RGBA", (128 * 6, 128))
    for i in range(6):
        reset(); studio()
        lamp((-1, -3, 1.5), 60, "ffffff", 0.6)
        camera((0, 0, 0), 2.3, 0, 128)
        m = mat("ffc23a", 0.25, 0.6, vary=0.08)
        lathe([(0.01, -0.04), (0.8, -0.04), (0.84, -0.09), (0.98, -0.09), (1.0, -0.05), (1.0, 0.05), (0.98, 0.09), (0.84, 0.09), (0.8, 0.04), (0.01, 0.04)], m, turn=(90, 0, 0), sides=48)
        for s in (0, 180):
            before = set(bpy.data.objects)
            spade(0.62, mat("a8681a", 0.35, 0.5), (0, -0.06, 0.04), depth=0.02)
            bpy.context.view_layer.update()
            for o in set(bpy.data.objects) - before:
                o.matrix_world = Matrix.Rotation(math.radians(s), 4, "Z") @ o.matrix_world
        bpy.context.view_layer.update()
        spin_all(i * 30)
        sheet.paste(outline(snap(32), 2), (i * 128, 0))
    save(sheet, "coin")


def shots():
    """Стрела и карта, смотрят вправо."""
    sheet = Image.new("RGBA", (256, 128))
    reset(); studio()
    lamp((-1, -3, 1.5), 60, "ffffff", 0.6)
    camera((0, 0, 0), 2.3, 0, 128)
    cone((-0.85, 0, 0), (0.6, 0, 0), 0.045, 0.045, bone())
    plate([(0.5, 0.2), (1.05, 0), (0.5, -0.2), (0.62, 0)], 0.03, steel(), bevel=0.03)
    for z in (-1, 1):
        plate([(-0.95, z * 0.24), (-0.5, z * 0.2), (-0.35, 0), (-0.8, 0)], 0.015, mat("f0e8ff", 0.6), bevel=0.02)
    sheet.paste(outline(snap(32), 3), (0, 0))
    clear_models()
    card((0, 0, 0), (0, 0, 0), True)
    for o in bpy.data.objects:
        if o.type in ("MESH", "CURVE"):
            o.matrix_world = Matrix.Diagonal((4.0, 4.0, 4.0, 1)) @ o.matrix_world
    sheet.paste(outline(snap(32), 3), (128, 0))
    save(sheet, "shots")


os.makedirs("/tmp/art", exist_ok=True)
for name in sys.argv[1:] or ["icons", "pads", "slot", "coin", "shots"]:
    globals()[name]()
