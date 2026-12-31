"""Пять воинов. frame: 0 покой, 1 замах, 2 удар, 3 после удара."""
import math

from kit import *

GOLD = dict(rough=0.3, metal=0.75, vary=0.1)


def skin():
    return mat("a23a4c", 0.5, bump=0.12, vary=0.18, sss=0.15)


def gold():
    return mat("ffc04a", **GOLD)


def steel():
    return mat("c4ccdc", 0.35, 0.55, vary=0.15, bump=0.05)


def leather():
    return mat("5a3322", 0.7, bump=0.25)


def bone():
    return mat("f2dfba", 0.45, vary=0.15)


def eye():
    return mat("ffd23a", 0.4, glow=5)


def ink():
    return mat("1a0d16", 0.6)


def head(at, s=1.0, horns=True, ears=True, look=(0, 0)):
    """Крупная голова демона: скулы, брови, горящие глаза, ухмылка."""
    x, y, z = at
    parts = [ball((x, y, z), (0.40 * s, 0.37 * s, 0.38 * s)),
             ball((x, y - 0.10 * s, z - 0.18 * s), (0.27 * s, 0.26 * s, 0.22 * s)),
             ball((x, y - 0.36 * s, z - 0.08 * s), (0.07 * s, 0.09 * s, 0.07 * s))]
    for side in (-1, 1):
        parts.append(ball((x + side * 0.17 * s, y - 0.27 * s, z + 0.12 * s), (0.17 * s, 0.10 * s, 0.07 * s), turn=(0, side * -20, 0)))
        if ears:
            parts.append(cone((x + side * 0.33 * s, y, z), (x + side * 0.78 * s, y + 0.08 * s, z + 0.16 * s), 0.13 * s, 0.02))
    melt(parts, skin(), 0.03 * s, 4)
    for side in (-1, 1):
        ball((x + side * 0.155 * s, y - 0.315 * s, z + 0.03 * s), (0.105 * s, 0.07 * s, 0.075 * s), eye(), (0, side * 18, 0))
        if horns:
            tube([(x + side * 0.24 * s, y, z + 0.24 * s), (x + side * 0.46 * s, y, z + 0.42 * s), (x + side * 0.55 * s, y - 0.02, z + 0.68 * s), (x + side * 0.42 * s, y - 0.06, z + 0.92 * s)],
                 [0.12 * s, 0.10 * s, 0.065 * s, 0.01], bone())
        cone((x + side * 0.10 * s, y - 0.33 * s, z - 0.25 * s), (x + side * 0.12 * s, y - 0.38 * s, z - 0.12 * s), 0.035 * s, 0.004, bone(), 8)


def arm(shoulder, hand, r=0.12, material=None, sleeve=None):
    s, h = Vector(shoulder), Vector(hand)
    out = Vector((math.copysign(0.16, shoulder[0]), 0.1, -0.12))
    elbow = (s + h) / 2 + out
    tube([s, elbow, h], [r * 1.15, r, r * 0.8], material or skin())
    if sleeve:
        tube([s, s.lerp(elbow, 0.75), elbow.lerp(h, 0.4)], [r * 1.5, r * 1.6, r * 1.9], sleeve)
    ball(h, r * 1.25, skin() if not material else material)


def legs(gap=0.2, r=0.15, stance=0.08, boots=None):
    for side in (-1, 1):
        tube([(side * gap, 0, 0.62), (side * (gap + stance), -0.02, 0.35), (side * (gap + stance), 0, 0.12)], [r * 1.2, r, r * 0.9], boots or leather())
        ball((side * (gap + stance), -0.09, 0.09), (r * 1.15, r * 1.7, 0.11), boots or leather())


def archer(f):
    pull = [0.25, 0.62, 0.0, 0.05][f]
    legs(0.17, 0.12)
    lathe([(0.36, 0.42), (0.33, 0.7), (0.25, 0.95), (0.29, 1.2), (0.16, 1.38)], leather(), wave=lambda a, t: 1 + 0.04 * math.cos(a * 8) * (1 - t))
    torus = lathe([(0.29, 0.84), (0.32, 0.88), (0.32, 0.96), (0.28, 1.0)], gold())
    # Плащ с капюшоном цвета вещества.
    cloak = lathe([(0.62, 0.18), (0.55, 0.5), (0.44, 0.95), (0.36, 1.25), (0.2, 1.42)], tint(), at=(0, 0.14, 0), wave=lambda a, t: (1 + 0.09 * math.cos(a * 9) * (1 - t)) * (0.55 if math.sin(a) < -0.45 else 1))
    head((0, -0.04, 1.62), 1.0, horns=False)
    hood = melt([ball((0, 0.10, 1.68), (0.47, 0.42, 0.47)), cone((0, 0.2, 1.85), (0, 0.72, 1.95), 0.32, 0.03),
                 lathe([(0.45, 1.2), (0.36, 1.42), (0.2, 1.5)], None)], tint(), 0.035, 5)
    for side in (-1, 1):
        tube([(side * 0.3, 0, 1.92), (side * 0.48, 0, 2.1), (side * 0.46, -0.04, 2.36)], [0.1, 0.07, 0.01], bone())
    # Лук в вытянутой руке.
    c = Vector((0.12, -0.86, 1.12))
    arm((0.3, 0, 1.22), c, 0.09)
    ends = [c + Vector((0.12, 0.34, 0.85)), c + Vector((-0.12, 0.34, -0.8))]
    tube([ends[0] + Vector((0, -0.14, 0.05)), ends[0], c + Vector((0.05, -0.04, 0.36)), c, c + Vector((-0.05, -0.04, -0.36)), ends[1], ends[1] + Vector((0, -0.14, -0.05))],
         [0.02, 0.045, 0.075, 0.085, 0.075, 0.045, 0.02], mat("d98a3a", 0.4, bump=0.1))
    for t in (0.36, -0.36):
        ball(c + Vector((0.05 if t > 0 else -0.05, -0.02, t)), 0.095, gold())
    nock = c + Vector((-0.05, 0.34 + pull, 0))
    for end in ends:
        cone(end, nock, 0.014, 0.014, mat("fff3cf", glow=1.5), 6)
    arm((-0.3, 0, 1.22), nock + Vector((-0.04, 0.02, 0)), 0.09)
    if f < 2:
        tip = nock + Vector((0.05, -1.1, 0))
        cone(nock, tip, 0.022, 0.022, bone(), 8)
        cone(tip, tip + Vector((0.01, -0.26, 0)), 0.1, 0.004, tint(0.4, 1.2), 8, False)
    # Колчан.
    cone((-0.2, 0.42, 0.8), (-0.42, 0.46, 1.45), 0.13, 0.15, leather())
    for i in range(3):
        cone((-0.4 + i * 0.05, 0.46 + (i % 2) * 0.06, 1.4), (-0.52 + i * 0.09, 0.48, 1.78), 0.05, 0.03, tint(), 6)


def sabre(hand, way, size=1.0):
    """Кривая сабля из руки в сторону way."""
    outline = [(0.0, 0.0), (0.09, 0.0), (0.12, 0.45), (0.22, 0.85), (0.42, 1.2), (0.16, 1.02), (-0.02, 0.7), (-0.06, 0.35)]
    blade = plate(outline, 0.012, steel(), bevel=0.02)
    way = Vector(way).normalized()
    side = way.cross(Vector((0, 1, 0)))
    if side.length < 0.1:
        side = Vector((1, 0, 0))
    side.normalize()
    m = Matrix.Identity(4)
    m.col[0][:3] = side
    m.col[1][:3] = way.cross(side)
    m.col[2][:3] = way
    m.translation = hand
    blade.matrix_world = m @ Matrix.Diagonal((size * 1.25, size * 1.25, size * 1.25, 1)) @ blade.matrix_world
    cone(hand - way * 0.16, hand + way * 0.02, 0.05, 0.05, leather(), 10)
    ball(hand + way * 0.03, (0.13, 0.13, 0.05), gold())
    ball(hand - way * 0.18, 0.06, gold())


def blade(f):
    legs(0.2, 0.15, 0.12)
    melt([ball((0, 0, 0.98), (0.36, 0.26, 0.4)), ball((0, -0.02, 1.2), (0.44, 0.28, 0.24)), ball((-0.18, -0.16, 1.2), (0.2, 0.14, 0.15)), ball((0.18, -0.16, 1.2), (0.2, 0.14, 0.15))], skin(), 0.035, 4)
    lathe([(0.5, 0.36), (0.42, 0.6), (0.35, 0.84), (0.36, 0.94)], tint(), wave=lambda a, t: 1 + 0.12 * math.cos(a * 7) * (1 - t))
    lathe([(0.36, 0.84), (0.4, 0.87), (0.4, 0.97), (0.36, 1.0)], gold())
    plate([(-0.09, 0), (0.09, 0), (0, -0.14)], 0.02, tint(0.3, 1.0), (0, -0.42, 0.95))
    # Перевязь и наплечники.
    tube([(-0.36, -0.05, 1.3), (-0.05, -0.34, 1.15), (0.33, -0.2, 0.95)], 0.05, leather())
    for side in (-1, 1):
        ball((side * 0.46, 0, 1.36), (0.25, 0.25, 0.19), steel(), (0, side * 25, 0))
        cone((side * 0.5, 0, 1.45), (side * 0.72, 0, 1.78), 0.09, 0.005, gold(), 10)
    head((0, -0.06, 1.68))
    # Повязка с хвостами.
    lathe([(0.39, 1.82), (0.42, 1.84), (0.39, 1.95), (0.34, 1.98)], tint(), at=(0, -0.05, 0))
    for i in (0, 1):
        tube([(0.1 - i * 0.2, 0.32, 1.88), (0.2 - i * 0.3, 0.6, 1.75 - i * 0.1), (0.05 - i * 0.2, 0.95, 1.8 - i * 0.2)], [0.09, 0.08, 0.02], tint())
    hands = [((0.72, -0.25, 1.05), (0.55, -0.2, 1)), ((0.7, 0.15, 1.75), (0.35, 0.8, 0.8)), ((0.1, -0.75, 1.0), (-0.9, -0.6, 0.0)), ((-0.2, -0.65, 0.95), (-1, 0.1, -0.2))][f]
    hands2 = [((-0.72, -0.25, 1.05), (-0.55, -0.2, 1)), ((-0.75, 0.1, 1.5), (-0.8, 0.6, 0.7)), ((-0.15, -0.72, 1.25), (0.9, -0.6, 0.2)), ((0.25, -0.66, 1.25), (1, 0.1, 0.3))][f]
    for s, (hand, way) in ((0.42, hands), (-0.42, hands2)):
        arm((s, 0, 1.32), hand, 0.12)
        sabre(Vector(hand), way)


def spade(size, material, at, turn=(0, 0, 0), depth=0.02):
    points = []
    for i in range(41):
        a = math.tau * i / 40
        x = 0.62 * math.sin(a) ** 3
        z = -(0.8125 * math.cos(a) - 0.3125 * math.cos(2 * a) - 0.125 * math.cos(3 * a) - 0.0625 * math.cos(4 * a)) * 0.62 + 0.1
        points.append((x, z))
    plate(points[:-1], depth, material, at, turn, size)
    plate([(-0.2, -0.75), (0.2, -0.75), (0.05, -0.1), (-0.05, -0.1)], depth, material, at, turn, size)


def tank(f):
    drop = [0.0, 0.55, -0.12, -0.05][f]
    lean = [0, 0.08, -0.12, -0.05][f]
    for side in (-1, 1):
        cone((side * 0.3, 0, 0.12), (side * 0.27, 0, 0.62), 0.22, 0.2, steel())
        ball((side * 0.32, -0.1, 0.12), (0.24, 0.34, 0.15), steel())
        ball((side * 0.29, -0.16, 0.46), (0.15, 0.1, 0.15), gold())
    lathe([(0.55, 0.5), (0.62, 0.8), (0.68, 1.1), (0.6, 1.4), (0.3, 1.55)], steel(), at=(0, lean, 0))
    lathe([(0.6, 0.62), (0.68, 0.66), (0.68, 0.78), (0.62, 0.82)], gold(), at=(0, lean, 0))
    lathe([(0.7, 0.3), (0.62, 0.62)], tint(), wave=lambda a, t: 1 + 0.08 * math.cos(a * 8) * (1 - t))
    # Плащ за спиной.
    lathe([(0.8, 0.12), (0.72, 0.6), (0.6, 1.3), (0.4, 1.5)], tint(), at=(0, lean + 0.16, 0), wave=lambda a, t: (1 + 0.07 * math.cos(a * 10) * (1 - t)) * (0.5 if math.sin(a) < -0.1 else 1))
    for side in (-1, 1):
        ball((side * 0.68, lean, 1.42), (0.36, 0.36, 0.3), steel(), (0, side * 30, 0))
        lathe([(0.35, -0.06), (0.4, -0.03), (0.4, 0.04), (0.35, 0.07)], gold(), at=(side * 0.7, lean, 1.33), turn=(0, side * 30, 0))
        for k in range(2):
            cone((side * (0.62 + k * 0.2), lean, 1.64 - k * 0.12), (side * (0.72 + k * 0.32), lean, 1.98 - k * 0.2), 0.08, 0.005, bone(), 10)
    # Шлем с прорезью.
    y = lean - 0.08
    lathe([(0.36, 1.45), (0.4, 1.6), (0.41, 1.85), (0.3, 2.08), (0.08, 2.17)], steel(), at=(0, y, 0))
    box((0, y - 0.36, 1.8), (0.28, 0.09, 0.055), ink(), bevel=0.02)
    for side in (-1, 1):
        ball((side * 0.13, y - 0.43, 1.8), (0.08, 0.04, 0.045), eye())
        tube([(side * 0.34, y, 1.9), (side * 0.72, y, 1.95), (side * 0.85, y - 0.05, 2.25), (side * 0.72, y - 0.1, 2.5)], [0.14, 0.12, 0.08, 0.01], bone())
    box((0, y - 0.4, 1.62), (0.05, 0.06, 0.18), gold(), bevel=0.02)
    lathe([(0.39, 1.9), (0.43, 1.92), (0.42, 1.98), (0.37, 2.0)], gold(), at=(0, y, 0))
    tube([(0, y - 0.2, 2.12), (0, y + 0.1, 2.42), (0, y + 0.5, 2.3), (0, y + 0.7, 1.9)], [0.07, 0.15, 0.13, 0.03], tint())
    # Щит.
    c = Vector((0.12, -0.78, 0.92 + drop))
    arm((0.62, lean, 1.3), c + Vector((0.2, 0.15, 0.1)), 0.15, steel())
    arm((-0.62, lean, 1.3), c + Vector((-0.25, 0.15, 0.1)), 0.15, steel())
    outline = [(-0.62, 0.68), (0, 0.8), (0.62, 0.68), (0.66, 0.0), (0.42, -0.5), (0, -0.86), (-0.42, -0.5), (-0.66, 0.0)]
    tilt = (8 if f != 1 else -25, 0, 0)
    plate(outline, 0.05, gold(), c, tilt, 1.0, 0.05)
    plate(outline, 0.05, tint(0.4), c + Vector((0, -0.05, 0)), tilt, 0.86, 0.03)
    spade(0.52, gold(), c + Vector((0, -0.14, 0.05)), tilt, 0.03)


def mage(f):
    lift = [0.0, 0.3, 0.12, 0.0][f]
    reach = [0.0, 0.15, -0.35, -0.15][f]
    lathe([(0.62, 0.0), (0.56, 0.2), (0.42, 0.7), (0.34, 1.05), (0.34, 1.25), (0.18, 1.4)], tint(), wave=lambda a, t: 1 + 0.08 * math.cos(a * 9) * (1 - t))
    lathe([(0.63, 0.02), (0.66, 0.05), (0.63, 0.15), (0.58, 0.17)], gold(), wave=lambda a, t: 1 + 0.08 * math.cos(a * 9))
    lathe([(0.37, 0.88), (0.41, 0.91), (0.4, 1.0), (0.36, 1.03)], gold())
    box((0, -0.44, 0.52), (0.1, 0.05, 0.4), gold(), (-14, 0, 0), 0.02)
    lathe([(0.46, 1.15), (0.44, 1.3), (0.2, 1.46)], mat("3a2146", 0.8, bump=0.3))
    head((0, -0.05, 1.6), 0.98, horns=False)
    # Борода.
    white = mat("eee6f4", 0.8, bump=0.4, scale=12)
    melt([cone((0, -0.24, 1.42), (0, -0.46, 0.92), 0.24, 0.03), ball((-0.13, -0.3, 1.42), (0.15, 0.1, 0.1)), ball((0.13, -0.3, 1.42), (0.15, 0.1, 0.1))], white, 0.03, 3)
    # Шляпа.
    lathe([(0.3, 1.80), (0.74, 1.76), (0.76, 1.80), (0.4, 1.9), (0.3, 1.92)], tint(), at=(0, 0, 0.02), turn=(-6, 0, 0), wave=lambda a, t: 1 + 0.05 * math.sin(a * 3))
    tube([(0, 0.0, 1.85), (0, 0.04, 2.2), (0.1, 0.16, 2.5), (0.34, 0.24, 2.62), (0.52, 0.22, 2.46)], [0.39, 0.3, 0.17, 0.08, 0.02], tint())
    lathe([(0.39, 1.9), (0.42, 1.92), (0.38, 2.04), (0.35, 2.05)], gold(), at=(0, 0, 0.0))
    ball((0, -0.42, 1.98), 0.08, mat("ff4a5a", 0.2, glow=2))
    ball((0.53, 0.22, 2.42), 0.08, gold())
    for side in (-1, 1):
        tube([(side * 0.34, 0, 1.92), (side * 0.6, 0, 2.05), (side * 0.6, -0.04, 2.34)], [0.09, 0.07, 0.01], bone())
    # Посох со светящимся кристаллом.
    h = Vector((-0.66, -0.32 + reach, 1.05 + lift))
    arm((-0.32, 0, 1.24), h, 0.09, sleeve=tint())
    top = h + Vector((-0.02, reach * 0.7, 0.95))
    tube([h - Vector((0, reach * 0.6, 0.95)), h, top], [0.05, 0.055, 0.06], mat("8a5a32", 0.7, bump=0.4))
    for k in range(3):
        a = math.tau * k / 3 + 0.5
        d = Vector((math.cos(a), math.sin(a), 0))
        tube([top - Vector((0, 0, 0.05)), top + d * 0.24 + Vector((0, 0, 0.12)), top + d * 0.1 + Vector((0, 0, 0.42))], [0.05, 0.045, 0.01], gold())
    size = [1, 1.25, 1.6, 1.1][f]
    ball(top + Vector((0, 0, 0.24)), (0.15 * size, 0.15 * size, 0.22 * size), tint(0.2, [1.5, 2.5, 4, 2][f]), detail=8)
    h2 = Vector((0.62, -0.42 + reach, 1.05 + lift * 1.3))
    arm((0.32, 0, 1.24), h2, 0.09, sleeve=tint())
    if f in (1, 2):
        ball(h2 + Vector((0, -0.1, 0.24)), 0.13, tint(0.2, 4))


def card(at, turn, red):
    box(at, (0.15, 0.012, 0.22), mat("fbf4e4", 0.4, vary=0.03), turn, 0.01)
    m = Matrix.Rotation(math.radians(turn[2]), 4, "Z") @ Matrix.Rotation(math.radians(turn[1]), 4, "Y") @ Matrix.Rotation(math.radians(turn[0]), 4, "X")
    face = Vector(at) + (m @ Vector((0, -0.02, 0)))
    plate([(0, 0.11), (0.075, 0), (0, -0.11), (-0.075, 0)], 0.004, mat("d8202c" if red else "1a0d16", 0.5), face, turn, 1, 0)


def trickster(f):
    legs(0.16, 0.11, 0.05, ink())
    white = mat("fbf4e4", 0.6)
    lathe([(0.26, 0.6), (0.31, 0.9), (0.33, 1.15), (0.2, 1.36)], white)
    # Фрак с хвостами.
    lathe([(0.3, 0.62), (0.36, 0.9), (0.4, 1.18), (0.24, 1.4)], tint(0.5), at=(0, 0.06, 0), wave=lambda a, t: 0.62 if abs(a - math.tau * 0.75) < 0.5 else 1)
    for side in (-1, 1):
        plate([(-0.16, 0), (0.16, 0), (0.12, -0.62), (0, -0.82), (-0.1, -0.5)], 0.03, tint(0.5), (side * 0.2, 0.34, 0.82), (-14, 0, side * 16))
        plate([(-0.02, 0.24), (0.15, 0.14), (0.0, -0.3), (-0.05, -0.1)], 0.02, tint(0.5), (side * 0.13, -0.31, 1.12), (0, 0, side * 24 + (180 if side < 0 else 0)))
        # Бабочка.
        plate([(0, 0), (side * 0.18, 0.1), (side * 0.18, -0.1)], 0.03, mat("d8202c", 0.4), (0, -0.33, 1.33))
    for k in range(3):
        ball((0, -0.34, 0.8 + k * 0.13), 0.028, gold())
    head((0, -0.04, 1.66), 1.0, horns=False)
    # Монокль.
    o = lathe([(0.12, -0.015), (0.15, -0.015), (0.15, 0.015), (0.12, 0.015)], gold(), at=(0.16, -0.42, 1.69), turn=(90, 0, 0), sides=24)
    # Цилиндр.
    felt = mat("2a1a30", 0.45, vary=0.1)
    t = (-8, 10, 0)
    lathe([(0.3, 0), (0.6, -0.03), (0.63, 0.0), (0.6, 0.05), (0.36, 0.06), (0.33, 0.28), (0.38, 0.52), (0.36, 0.56), (0.1, 0.56)], felt, at=(0.02, 0.04, 1.96), turn=t)
    lathe([(0.355, 0.07), (0.385, 0.08), (0.385, 0.22), (0.355, 0.23)], tint(0.4), at=(0.02, 0.04, 1.96), turn=t)
    for side in (-1, 1):
        tube([(side * 0.36, 0, 1.9), (side * 0.62, 0, 1.98), (side * 0.72, -0.04, 2.24)], [0.09, 0.07, 0.01], bone())
    # Веер карт, на ударе одна летит.
    h = Vector([(-0.62, -0.42, 1.02), (-0.78, 0.0, 1.45), (-0.15, -0.95, 1.2), (0.1, -0.8, 1.05)][f])
    arm((-0.32, 0, 1.24), h, 0.09, sleeve=tint(0.5))
    n = [5, 5, 3, 3][f]
    for k in range(n):
        a = (k - (n - 1) / 2) * 22
        r = math.radians(a)
        card(h + Vector((math.sin(r) * 0.3, -0.12 - k * 0.012, math.cos(r) * 0.3 + 0.02)), (0, a, 0), k % 2 == 0)
    h2 = Vector([(0.6, -0.35, 0.9), (0.62, -0.4, 1.15), (0.75, 0.1, 0.95), (0.7, 0, 0.9)][f])
    arm((0.32, 0, 1.24), h2, 0.09, sleeve=tint(0.5))
    for k in range(3):
        lathe([(0.13, 0), (0.15, 0.01), (0.15, 0.05), (0.13, 0.06)], mat("d8202c", 0.4) if k % 2 == 0 else gold(), at=h2 + Vector((0, -0.08, 0.1 + k * 0.065)), sides=20)


ALL = {"archer": archer, "blade": blade, "tank": tank, "mage": mage, "trickster": trickster}
