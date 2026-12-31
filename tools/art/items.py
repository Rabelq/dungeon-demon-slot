"""Картинки вещей барабанщика: art/items.webp, 6 в ряд, порядок как в ItemArt.ORDER.

Запуск: python items.py [id ...]. С именами перерисует только их.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *
from PIL import Image
from sprites import outline
from warriors import bone, gold, ink, leather, steel

ART = os.path.abspath(HERE + "/../../art")
TEMP = "/tmp/art/item.png"
CELL, COLUMNS = 192, 6


def wood(color="8a5628"):
    return mat(color, 0.6, bump=0.35, vary=0.3, scale=5)


def pair(build):
    """Две палочки накрест. build(a, b) строит одну от ручки a до конца b."""
    build(Vector((-0.62, 0.12, -0.72)), Vector((0.6, 0.12, 0.72)))
    build(Vector((0.62, -0.14, -0.72)), Vector((-0.6, -0.14, 0.72)))


def grip(a, b, material, r=0.1):
    way = (b - a).normalized()
    cone(a, a + way * 0.5, r, r, material)
    ball(a, r * 1.15, material)


def oak_sticks():
    def one(a, b):
        cone(a, b, 0.09, 0.06, wood())
        ball(b, (0.12, 0.12, 0.12), wood("a8703a"))
        grip(a, b, leather(), 0.105)
    pair(one)


def bone_sticks():
    def one(a, b):
        cone(a, b, 0.075, 0.065, bone())
        side = (b - a).normalized().cross(Vector((0, 1, 0)))
        for end in (a, b):
            for s in (-1, 1):
                ball(end + side * 0.09 * s, 0.125, bone())
    pair(one)


def iron_mallets():
    def one(a, b):
        cone(a, b, 0.07, 0.07, wood("5a3a22"))
        way = (b - a).normalized()
        cone(b - way * 0.22, b + way * 0.2, 0.24, 0.24, mat("5a6070", 0.4, 0.7, bump=0.2), 8, False)
        for t in (-0.2, 0.16):
            cone(b + way * t, b + way * (t + 0.05), 0.265, 0.265, gold(), 8, False)
        grip(a, b, leather(), 0.09)
    pair(one)


def drum(at, r, h, shell, rim, skin, tilt=0):
    x, y, z = at
    turn = (0, tilt, 0)
    lathe([(r * 0.8, 0), (r * 1.0, h * 0.35), (r * 1.04, h * 0.6), (r, h)], shell, at, turn=turn)
    lathe([(r * 1.0, h - 0.06), (r * 1.09, h - 0.04), (r * 1.09, h + 0.05), (r * 0.98, h + 0.06)], rim, at, turn=turn)
    lathe([(r * 0.98, h), (r * 0.9, h + 0.035), (0.01, h + 0.035)], skin, at, turn=turn)


def barrel_drums():
    for x, r in ((-0.42, 0.44), (0.45, 0.4)):
        drum((x, 0, -0.5), r, 0.85, wood(), mat("6a6a74", 0.4, 0.7), mat("ead2a4", 0.6))
        for z in (-0.3, 0.05):
            lathe([(r * 1.03, 0), (r * 1.07, 0.02), (r * 1.07, 0.08), (r * 1.03, 0.1)], mat("6a6a74", 0.4, 0.7), (x, 0, z))


def copper_drums():
    copper = mat("d87a3e", 0.25, 0.75, vary=0.2, bump=0.08)
    for x, r in ((-0.42, 0.46), (0.46, 0.4)):
        lathe([(0.12, 0), (r * 0.7, 0.12), (r * 1.0, 0.45), (r, 0.7)], copper, (x, 0, -0.4))
        lathe([(r, 0.64), (r * 1.1, 0.66), (r * 1.1, 0.75), (r * 0.96, 0.77)], gold(), (x, 0, -0.4))
        lathe([(r * 0.98, 0.7), (r * 0.9, 0.74), (0.01, 0.74)], mat("f4e6cc", 0.5), (x, 0, -0.4))
        for k in range(3):
            a = math.tau * k / 3 + 0.5
            cone((x + math.cos(a) * 0.1, math.sin(a) * 0.1, -0.35), (x + math.cos(a) * 0.34, math.sin(a) * 0.34, -0.72), 0.04, 0.03, gold())


def skin_drums():
    hide = mat("7a9a4a", 0.7, bump=0.4, vary=0.3)
    for x, r in ((-0.42, 0.46), (0.45, 0.42)):
        drum((x, 0, -0.5), r, 0.8, hide, leather(), mat("b8c878", 0.6, vary=0.3))
        for k in range(12):
            a = math.tau * k / 12
            p = lambda q, z: (x + math.cos(q) * r * 1.06, math.sin(q) * r * 1.06, z)
            cone(p(a, 0.26), p(a + 0.25, -0.4), 0.02, 0.02, bone(), 6)
        cone((x, -r, 0.02), (x, -r - 0.2, 0.12), 0.07, 0.01, bone())


def horn(side, m, z=0.45, wide=0.95):
    tube([(side * 0.3, 0, z), (side * 0.6, 0, z + 0.22), (side * wide, 0.02, z + 0.1), (side * (wide - 0.05), 0.0, z - 0.28)], [0.14, 0.13, 0.09, 0.02], m)


def holes(z, m, wide=0.2, size=(0.13, 0.06, 0.09), y=-0.42, tilt=18):
    for s in (-1, 1):
        ball((s * wide, y, z), size, m, (0, s * tilt, 0))


def goat_mask():
    face = mat("d8c4a4", 0.6, bump=0.2)
    melt([ball((0, 0, 0.15), (0.46, 0.34, 0.42)), ball((0, -0.12, -0.35), (0.25, 0.26, 0.42)), ball((0, -0.24, -0.62), (0.2, 0.18, 0.17))], face, 0.04, 5)
    for s in (-1, 1):
        horn(s, mat("4a3428", 0.5, bump=0.4))
        cone((s * 0.4, 0, 0.12), (s * 0.85, 0, -0.06), 0.13, 0.03, face)
        ball((s * 0.08, -0.41, -0.6), 0.035, ink())
    holes(0.14, ink(), 0.22, y=-0.27)
    holes(0.14, mat("ffb020", 0.4, glow=3), 0.22, (0.06, 0.05, 0.03), -0.33)
    cone((0, -0.24, -0.72), (0, -0.2, -1.0), 0.1, 0.01, mat("b09a78", 0.8))


def joker_mask():
    melt([ball((0, 0, 0), (0.46, 0.32, 0.56)), ball((0, -0.12, -0.3), (0.28, 0.24, 0.26))], mat("f4ece0", 0.3), 0.04, 5)
    for s, c in ((-1, "c81e34"), (0, "e0a020"), (1, "5a2a9a")):
        tip = (s * 0.86, 0, 0.5 if s else 1.0)
        tube([(s * 0.18, 0, 0.36), (s * 0.45, 0, 0.78), tip], [0.3, 0.22, 0.03], mat(c, 0.6, bump=0.15))
        ball(tip, 0.1, gold())
    holes(0.08, ink())
    ball((0, -0.38, -0.08), 0.08, mat("d8203a", 0.3))
    tube([(-0.3, -0.31, -0.16), (-0.14, -0.4, -0.34), (0.14, -0.4, -0.34), (0.3, -0.31, -0.16)], [0.02, 0.05, 0.05, 0.02], mat("c81e34", 0.4))


def beak_mask():
    hide = mat("4a3a38", 0.6, bump=0.3)
    ball((0, 0, 0.12), (0.46, 0.38, 0.48), hide)
    cone((0, -0.25, 0.02), (0.1, -0.95, -0.62), 0.27, 0.03, hide)
    cone((0, -0.34, -0.04), (0.02, -0.46, -0.15), 0.27, 0.23, gold())
    for s in (-1, 1):
        lathe([(0.12, 0), (0.17, 0.02), (0.17, 0.08), (0.12, 0.09)], gold(), (s * 0.21, -0.3, 0.24), turn=(80, 0, s * 18))
        ball((s * 0.21, -0.33, 0.24), (0.12, 0.05, 0.12), mat("58e08a", 0.1, glow=1.2))
    lathe([(0.72, 0.42), (0.74, 0.46), (0.44, 0.52), (0.4, 0.84), (0.01, 0.86)], ink())
    lathe([(0.45, 0.5), (0.47, 0.52), (0.46, 0.62), (0.43, 0.62)], mat("a01c30", 0.5))


def torso(material, sleeves=True, inner=None):
    lathe([(0.52, -0.75), (0.5, -0.4), (0.42, 0.0), (0.5, 0.4), (0.3, 0.62), (0.2, 0.66)], material, wave=lambda a, t: 1 + 0.03 * math.cos(a * 8) * (1 - t))
    if inner:
        plate([(-0.17, 0.6), (0.17, 0.6), (0.1, -0.1), (0, -0.3), (-0.1, -0.1)], 0.02, inner, (0, -0.47, 0))
    for s in (-1, 1):
        if sleeves:
            tube([(s * 0.36, 0, 0.44), (s * 0.7, 0, 0.12), (s * 0.78, -0.05, -0.4)], [0.19, 0.16, 0.13], material)
        else:
            lathe([(0.13, 0), (0.2, 0.02), (0.2, 0.06), (0.13, 0.08)], material, (s * 0.44, 0, 0.36), turn=(0, s * 65, 0))


def buttons(m, n=3, top=-0.05):
    for k in range(n):
        ball((0, -0.5, top - k * 0.2), 0.05, m)


def leather_coat():
    torso(mat("7a4626", 0.6, bump=0.4), False, mat("c8a878", 0.8))
    lathe([(0.5, -0.34), (0.53, -0.32), (0.52, -0.2), (0.48, -0.19)], leather())
    box((0, -0.52, -0.27), (0.1, 0.03, 0.09), steel())


def dealer_vest():
    torso(mat("8c1428", 0.4, vary=0.15), False, mat("f4ece0", 0.5))
    buttons(gold(), 3, -0.32)
    for s in (-1, 1):
        cone((s * 0.02, -0.5, 0.5), (s * 0.22, -0.5, 0.5), 0.03, 0.12, ink())
    ball((0, -0.52, 0.5), 0.06, ink())


def gold_cape():
    lathe([(0.82, -0.85), (0.66, -0.3), (0.5, 0.3), (0.26, 0.6)], mat("4a1a6a", 0.6, vary=0.2), wave=lambda a, t: 1 + 0.1 * math.cos(a * 10) * (1 - t))
    lathe([(0.83, -0.86), (0.87, -0.84), (0.84, -0.7), (0.79, -0.7)], gold(), wave=lambda a, t: 1 + 0.1 * math.cos(a * 10))
    lathe([(0.34, 0.46), (0.48, 0.5), (0.42, 0.68), (0.26, 0.72)], gold())
    ball((0, -0.45, 0.46), 0.13, mat("ff2a4a", 0.1, glow=0.8))


def root_sticks():
    bark = mat("6a4424", 0.8, bump=0.6, vary=0.4)
    leaf = mat("6ae05a", 0.4, glow=0.6)
    def one(a, b):
        mid = (a + b) / 2
        tube([a, a.lerp(b, 0.3) + Vector((0.09, 0, 0)), mid - Vector((0.07, 0, 0)), b], [0.07, 0.1, 0.085, 0.12], bark)
        way = (b - a).normalized()
        for k in range(5):
            q = math.tau * k / 5
            tip = b + way * 0.2 + Vector((math.cos(q) * 0.2, math.sin(q) * 0.12, 0.02))
            tube([b, b + way * 0.12, tip], [0.06, 0.045, 0.012], bark)
        for t in (0.35, 0.6, 0.8):
            ball(a.lerp(b, t) + Vector((0.13, -0.08, 0.03)), (0.11, 0.03, 0.06), leaf, (0, 40, 0))
        ball(b, (0.09, 0.09, 0.09), mat("b0ff7a", 0.3, glow=2.5))
    pair(one)


def croupier_tails():
    torso(mat("241826", 0.4), True, mat("f8f0e4", 0.5))
    for s in (-1, 1):
        plate([(0, 0), (s * 0.34, 0), (s * 0.24, -0.62), (s * 0.08, -0.5)], 0.03, mat("241826", 0.4), (s * 0.12, 0.05, -0.5))
        plate([(0.02 * s, -0.1), (s * 0.3, 0.55), (s * 0.12, 0.62)], 0.02, mat("a01c30", 0.3), (0, -0.46, 0.0))
        ball((s * 0.78, -0.05, -0.43), 0.15, mat("f8f0e4", 0.5))
    buttons(gold(), 3, -0.22)
    ball((0, -0.52, 0.42), (0.13, 0.05, 0.06), mat("d8203a", 0.3))
    lathe([(0.17, 0), (0.19, 0.02), (0.19, 0.05), (0.01, 0.06)], mat("d8203a", 0.3), (0.28, -0.5, 0.2), turn=(90, 0, 0))


def lucky_skull():
    melt([ball((0, 0, 0.15), (0.5, 0.42, 0.46)), ball((0, -0.12, -0.3), (0.3, 0.26, 0.24))], bone(), 0.04, 4)
    holes(0.08, ink(), 0.2, (0.15, 0.08, 0.14), -0.37)
    ball((0.2, -0.42, 0.08), (0.07, 0.05, 0.07), mat("ffd23a", 0.3, glow=4))
    cone((0, -0.42, -0.16), (0, -0.44, -0.04), 0.07, 0.01, ink(), 3)
    for k in range(5):
        box((-0.18 + k * 0.09, -0.35, -0.42), (0.034, 0.04, 0.07), gold() if k == 3 else mat("fff6e0", 0.3), bevel=0.015)
    green = mat("3ac85a", 0.3, glow=0.3)
    for k in range(4):
        q = math.tau * k / 4 + math.pi / 4
        ball((math.cos(q) * 0.13, -0.4, 0.48 + math.sin(q) * 0.13), (0.12, 0.05, 0.12), green)


def baphomet_sticks():
    dark = mat("3a1018", 0.4, bump=0.4)
    fire = mat("ff5a14", 0.4, glow=2.2)
    def one(a, b):
        cone(a, b, 0.09, 0.07, dark)
        way = (b - a).normalized()
        for t in (0.25, 0.45, 0.65):
            lathe([(0.08, 0), (0.12, 0.02), (0.12, 0.05), (0.08, 0.07)], fire, a.lerp(b, t), turn=(0, math.degrees(math.atan2(way.x, way.z)), 0))
        ball(b, (0.2, 0.17, 0.18), bone())
        for s in (-1, 1):
            tube([b + Vector((s * 0.14, 0, 0.1)), b + Vector((s * 0.28, 0, 0.2)), b + Vector((s * 0.26, 0, 0.36))], [0.06, 0.05, 0.01], dark)
            ball(b + Vector((s * 0.08, -0.15, 0.02)), 0.05, fire)
        ball(a, 0.13, fire)
    pair(one)


def drowned_drums():
    shell = mat("1e5a6a", 0.3, bump=0.4, vary=0.35)
    glow = mat("6af0ff", 0.2, glow=1.8)
    for x, r in ((-0.42, 0.46), (0.45, 0.42)):
        drum((x, 0, -0.5), r, 0.8, shell, mat("7a9aa0", 0.35, 0.6, bump=0.3), glow)
        for k in range(4):
            q = -math.pi / 2 + (k - 1.5) * 0.6
            foot = Vector((x + math.cos(q) * r * 1.1, math.sin(q) * r * 1.1, 0))
            tube([foot + Vector((0, 0, 0.3)), foot + Vector((0.06, -0.05, -0.1)), foot + Vector((-0.08, -0.12, -0.5)), foot + Vector((0.1, -0.1, -0.72))], [0.07, 0.06, 0.045, 0.015], mat("3a9a8a", 0.25, bump=0.2))
        for k in range(3):
            ball((x - 0.2 + k * 0.2, -r * 1.0, 0.0 - k % 2 * 0.16), 0.05, glow)


def storm_mask():
    metal = mat("4a4a78", 0.3, 0.6, bump=0.15)
    bolt = mat("e0c8ff", 0.2, glow=2.4)
    melt([ball((0, 0, 0.05), (0.48, 0.34, 0.56)), ball((0, -0.14, -0.36), (0.26, 0.22, 0.24))], metal, 0.04, 4)
    shape = [(0.0, 0.0), (0.4, 0.28), (0.3, 0.4), (0.62, 0.95), (0.08, 0.42), (0.18, 0.3), (0.0, 0.24)]
    for s in (-1, 1):
        plate([(s * x, z) for x, z in shape][::s], 0.03, bolt, (s * 0.2, -0.02, 0.2))
        plate([(0, 0.05), (s * 0.24, 0.14), (s * 0.2, 0.0), (s * 0.06, -0.05)], 0.02, bolt, (s * 0.09, -0.38, 0.08))
    plate([(0.05, 0.3), (-0.09, 0.02), (0.0, 0.02), (-0.05, -0.24), (0.1, 0.08), (0.02, 0.08)], 0.02, gold(), (0, -0.4, 0.36), size=0.7)
    for k in range(4):
        box((-0.15 + k * 0.1, -0.35, -0.38), (0.022, 0.03, 0.09), ink(), bevel=0)


ORDER = [oak_sticks, bone_sticks, iron_mallets, barrel_drums, copper_drums, skin_drums,
         goat_mask, joker_mask, beak_mask, leather_coat, dealer_vest, gold_cape,
         root_sticks, croupier_tails, lucky_skull, baphomet_sticks, drowned_drums, storm_mask]

# Что не влезает в обычный кадр: середина и ширина.
WIDER = {"joker_mask": ((0, 0, 0.22), 2.15), "beak_mask": ((0, 0, 0.0), 2.15), "storm_mask": ((0, 0, 0.3), 2.2), "baphomet_sticks": ((0, 0, 0.12), 2.45), "croupier_tails": ((0, 0, -0.2), 2.1), "lucky_skull": ((0, 0, 0.05), 1.6)}


def main():
    wanted = sys.argv[1:]
    path = ART + "/items.webp"
    size = (CELL * COLUMNS, CELL * (len(ORDER) // COLUMNS))
    sheet = Image.open(path).convert("RGBA") if wanted else Image.new("RGBA", size)
    for i, build in enumerate(ORDER):
        if wanted and build.__name__ not in wanted:
            continue
        reset(); studio()
        lamp((-1, -3, 1.5), 60, "ffffff", 0.6)
        camera(*WIDER.get(build.__name__, ((0, 0, 0), 2.15)), 28 if "drums" in build.__name__ else 8, CELL)
        build()
        shoot(TEMP, 40)
        sheet.paste(outline(Image.open(TEMP).convert("RGBA"), 2), (i % COLUMNS * CELL, i // COLUMNS * CELL))
        print("готово:", build.__name__, flush=True)
    sheet.save(path, quality=93, method=6)


if __name__ == "__main__":
    main()
