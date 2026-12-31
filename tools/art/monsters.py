"""Враги. frame 0..7: цикл шага. У Крупье ещё 8 и 9: ставка и удар."""
from kit import *
from warriors import spade, card, gold, steel, bone, ink, leather, eye


def _phase(f):
    return math.tau * (f % 8) / 8


def _foot(side, f, stride, lift):
    a = _phase(f) + (0 if side < 0 else math.pi)
    return -math.cos(a) * stride, max(math.sin(a), 0) * lift


def red():
    return mat("ff4a30", 0.4, glow=6)


def beetle(f):
    shell = mat("8ccc2e", 0.22, vary=0.25, bump=0.05, scale=3)
    dark = mat("2c3a18", 0.4)
    # Лапы идут по три.
    for side in (-1, 1):
        for i in range(3):
            a = _phase(f) + (0 if (i + (side > 0)) % 2 else math.pi)
            y = (i - 1) * 0.42 - math.cos(a) * 0.17
            z = max(math.sin(a), 0) * 0.2
            tube([(side * 0.45, (i - 1) * 0.3, 0.42), (side * 0.95, (i - 1) * 0.42 + (y - (i - 1) * 0.42) * 0.5, 0.72 + z), (side * 1.12, y, 0.35 + z), (side * 1.22, y - 0.08, 0.03 + z)], [0.11, 0.1, 0.075, 0.02], dark)
    ball((0, 0.1, 0.45), (0.68, 0.85, 0.34), dark)
    # Надкрылья с точками игральной кости.
    for side in (-1, 1):
        ball((side * 0.05, 0.22, 0.56), (0.74, 0.86, 0.62), shell, (0, side * 7, side * -4))
    tube([(0, -0.62, 0.72), (0, -0.3, 1.1), (0, 0.3, 1.21), (0, 0.85, 0.95), (0, 1.05, 0.55)], 0.035, dark)
    for x, y in ((-0.34, -0.12), (0.34, -0.12), (-0.38, 0.52), (0.38, 0.52), (-0.42, 0.2), (0.42, 0.2)):
        nx, ny = x / 0.76, (y - 0.22) / 0.86
        z = 0.56 + 0.64 * math.sqrt(max(1 - nx * nx - ny * ny, 0))
        ball((x, y, z), (0.12, 0.12, 0.05), mat("fbf4e4", 0.4), (math.degrees(-ny * 0.7), math.degrees(nx * 0.8), 0))
    # Голова, жвалы, рог.
    melt([ball((0, -0.72, 0.5), (0.42, 0.34, 0.32)), ball((0, -0.95, 0.42), (0.26, 0.2, 0.2))], mat("4a6a1e", 0.35), 0.035)
    tube([(0, -0.8, 0.75), (0, -1.05, 1.05), (0, -1.0, 1.35), (0, -0.8, 1.55)], [0.13, 0.1, 0.07, 0.01], bone())
    snap = 0.06 * math.sin(_phase(f) * 2)
    for side in (-1, 1):
        ball((side * 0.24, -0.98, 0.6), (0.12, 0.1, 0.12), red())
        tube([(side * 0.2, -1.05, 0.32), (side * (0.45 + snap), -1.35, 0.3), (side * (0.3 + snap), -1.65, 0.3), (side * (0.08 + snap), -1.68, 0.3)], [0.1, 0.1, 0.06, 0.01], bone())


def spider(f):
    fur = mat("8a55e0", 0.65, bump=0.5, scale=14, vary=0.3)
    leg = mat("5a2fa8", 0.5, bump=0.2)
    for side in (-1, 1):
        for i in range(4):
            a = _phase(f) + (0 if (i + (side > 0)) % 2 else math.pi)
            base = math.radians(-52 + i * 36)
            swing = -math.cos(a) * 0.17
            z = max(math.sin(a), 0) * 0.28
            x, y = math.cos(base) * side, math.sin(base)
            tube([(x * 0.3, y * 0.3 - 0.2, 0.62), (x * 0.8, y * 0.85 - 0.2 + swing * 0.5, 1.2 + z), (x * 1.2, y * 1.25 - 0.2 + swing, 0.7 + z), (x * 1.42, y * 1.5 - 0.2 + swing, 0.02 + z)], [0.1, 0.1, 0.075, 0.015], leg)
            ball((x * 0.83, y * 0.88 - 0.2 + swing * 0.5, 1.02 + z), 0.1, mat("ffb04a", 0.5))
    ball((0, 0.62, 0.88), (0.7, 0.8, 0.64), fur, (14, 0, 0), 32)
    spade(0.62, mat("ff3a5a", 0.35, glow=1.6), (0, 0.42, 1.47), (-68, 0, 180), 0.03)
    melt([ball((0, -0.3, 0.66), (0.48, 0.46, 0.38)), ball((0, -0.6, 0.6), (0.34, 0.24, 0.28))], fur, 0.035)
    for x, z, r in ((0.13, 0.8, 0.12), (0.32, 0.76, 0.085), (0.1, 0.6, 0.06), (0.26, 0.58, 0.05)):
        for side in (-1, 1):
            ball((side * x, -0.72 + x * 0.35, z), r, red())
    for side in (-1, 1):
        tube([(side * 0.14, -0.72, 0.46), (side * 0.2, -0.95, 0.36), (side * 0.12, -0.98, 0.08)], [0.1, 0.085, 0.008], bone())


def _walker(f, gap, leg_r, stride, lift, material, boot, hip=0.7):
    for side in (-1, 1):
        y, z = _foot(side, f, stride, lift)
        tube([(side * gap, 0, hip), (side * (gap + 0.04), y * 0.4 - 0.08, hip * 0.55 + z * 0.7), (side * gap, y, 0.14 + z)], [leg_r * 1.25, leg_r, leg_r * 0.85], material)
        ball((side * gap, y - 0.1, 0.11 + z), (leg_r * 1.2, leg_r * 1.75, 0.13), boot)


def _chip(at, r, turn, thick=0.09):
    """Щит из покерной фишки."""
    m = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn[2]), 4, "Z") @ Matrix.Rotation(math.radians(turn[0]), 4, "X")
    made = [lathe([(r * 0.95, -thick), (r, -thick * 0.6), (r, thick * 0.6), (r * 0.95, thick)], mat("d8202c", 0.4))]
    for i in range(8):
        a = math.tau * i / 8
        made.append(box((math.cos(a) * r * 0.86, math.sin(a) * r * 0.86, 0), (r * 0.16, r * 0.13, thick * 1.08), mat("fbf4e4", 0.4), (0, 0, math.degrees(a)), 0.01))
    made.append(lathe([(r * 0.6, 0), (r * 0.6, thick * 1.25), (r * 0.5, thick * 1.35), (0.02, thick * 1.2)], gold()))
    bpy.context.view_layer.update()
    for o in made:
        o.matrix_world = m @ o.matrix_world


def orc(f):
    skin = mat("5fa83c", 0.55, bump=0.2, vary=0.25, sss=0.1)
    bob = 0.05 * abs(math.sin(_phase(f)))
    sway = 0.12 * math.cos(_phase(f))
    _walker(f, 0.27, 0.18, 0.34, 0.22, skin, leather())
    melt([ball((0, 0, 0.98 + bob), (0.5, 0.36, 0.45)), ball((0, -0.02, 1.3 + bob), (0.62, 0.38, 0.32)), ball((0, -0.1, 1.45 + bob), (0.3, 0.3, 0.2))], skin, 0.04)
    lathe([(0.56, 0.5), (0.52, 0.75), (0.5, 0.9)], leather(), at=(0, 0, bob), wave=lambda a, t: 1 + 0.1 * math.cos(a * 7) * (1 - t))
    lathe([(0.5, 0.82), (0.55, 0.85), (0.55, 0.95), (0.5, 0.98)], mat("3a2218", 0.6), at=(0, 0, bob))
    ball((0, -0.52, 0.9 + bob), (0.13, 0.06, 0.13), gold())
    tube([(-0.5, 0.05, 1.5 + bob), (-0.1, -0.42, 1.25 + bob), (0.42, -0.25, 0.98 + bob)], 0.06, leather())
    for s in (-1, 1):
        ball((s * 0.62, 0, 1.5 + bob), (0.3, 0.3, 0.22), mat("4a4a58", 0.4, 0.6), (0, s * 25, 0))
        cone((s * 0.66, 0, 1.6 + bob), (s * 0.85, 0, 1.98 + bob), 0.09, 0.005, bone(), 10)
    # Голова: тяжёлая челюсть и клыки.
    y, z = -0.22, 1.78 + bob
    parts = [ball((0, y, z), (0.36, 0.36, 0.34)), ball((0, y - 0.14, z - 0.18), (0.36, 0.3, 0.2)), ball((0, y - 0.3, z + 0.1), (0.32, 0.1, 0.08)), ball((0, y - 0.4, z - 0.03), (0.1, 0.08, 0.08))]
    for s in (-1, 1):
        parts.append(cone((s * 0.3, y, z + 0.02), (s * 0.75, y + 0.1, z + 0.2), 0.13, 0.02))
    melt(parts, skin, 0.03, 4)
    for s in (-1, 1):
        ball((s * 0.15, y - 0.35, z + 0.02), (0.085, 0.06, 0.055), eye(), (0, s * 20, 0))
        cone((s * 0.2, y - 0.4, z - 0.24), (s * 0.24, y - 0.46, z + 0.0), 0.06, 0.005, bone(), 10)
    tube([(0, y + 0.02, z + 0.3), (0, y + 0.1, z + 0.62), (0, y + 0.45, z + 0.6), (0, y + 0.6, z + 0.25)], [0.12, 0.13, 0.1, 0.01], mat("b8262e", 0.7, bump=0.5))
    # Топор и щит-фишка.
    h = Vector((-0.86, -0.35 + sway, 1.05 + bob))
    tube([(-0.62, 0, 1.48 + bob), (-0.92, 0.08, 1.25 + bob), h], [0.2, 0.17, 0.14], skin)
    cone(h - Vector((0, -0.1, 0.45)), h + Vector((-0.12, -0.25, 1.05)), 0.05, 0.05, leather(), 10)
    t = h + Vector((-0.11, -0.22, 0.85))
    for s in (-1, 1):
        plate([(0.02, 0.12), (0.34, 0.36), (0.44, 0.05), (0.36, -0.3), (0.02, -0.12)], 0.02, steel(), t, (12, 0, 90 if s > 0 else -90), 1.05)
    h2 = Vector((0.78, -0.45 - sway, 1.05 + bob))
    tube([(0.62, 0, 1.48 + bob), (0.95, 0.05, 1.2 + bob), h2], [0.2, 0.17, 0.14], skin)
    _chip(h2 + Vector((0.04, -0.14, -0.02)), 0.46, (90, 0, 18))


def ogre(f):
    skin = mat("d98a48", 0.55, bump=0.25, vary=0.22, scale=4, sss=0.1)
    belly = mat("f0bd86", 0.55, bump=0.2, scale=4)
    bob = 0.06 * abs(math.sin(_phase(f)))
    sway = 0.12 * math.cos(_phase(f))
    _walker(f, 0.42, 0.25, 0.34, 0.2, skin, skin, 0.75)
    melt([ball((0, 0, 1.1 + bob), (0.82, 0.68, 0.62)), ball((0, 0.05, 1.6 + bob), (0.8, 0.5, 0.42)), ball((-0.62, 0, 1.75 + bob), (0.32, 0.32, 0.3)), ball((0.62, 0, 1.75 + bob), (0.32, 0.32, 0.3))], skin, 0.05)
    ball((0, -0.22, 1.05 + bob), (0.62, 0.53, 0.5), belly)
    ball((0, -0.75, 1.0 + bob), (0.05, 0.03, 0.06), mat("7a4020"))
    lathe([(0.78, 0.45), (0.8, 0.7), (0.76, 0.88)], mat("6a2438", 0.8, bump=0.4), at=(0, 0, bob), wave=lambda a, t: 1 + 0.1 * math.cos(a * 9) * (1 - t))
    for i in range(7):
        a = math.radians(-160 + i * 23)
        _chip((math.cos(a) * 0.82, math.sin(a) * 0.72, 0.8 + bob), 0.12, (90, 0, math.degrees(a) + 90), 0.03)
    y, z = -0.35, 2.02 + bob
    parts = [ball((0, y, z), (0.33, 0.32, 0.32)), ball((0, y - 0.12, z - 0.17), (0.36, 0.28, 0.19)), ball((0, y - 0.27, z + 0.1), (0.28, 0.09, 0.07)), ball((0, y - 0.38, z - 0.03), (0.12, 0.1, 0.09))]
    for s in (-1, 1):
        parts.append(ball((s * 0.36, y + 0.03, z), (0.12, 0.06, 0.13)))
    melt(parts, skin, 0.03, 4)
    for s in (-1, 1):
        ball((s * 0.13, y - 0.31, z + 0.02), (0.065, 0.05, 0.05), red())
        cone((s * 0.2, y - 0.36, z - 0.24), (s * 0.23, y - 0.42, z + 0.0), 0.06, 0.005, bone(), 10)
    tube([(0, y - 0.05, z + 0.25), (0, y - 0.12, z + 0.5), (0, y - 0.02, z + 0.75)], [0.12, 0.09, 0.005], bone())
    # Дубина: рычаг от игрового автомата.
    h = Vector((-1.12, -0.35 + sway, 1.05 + bob))
    tube([(-0.68, 0, 1.72 + bob), (-1.18, 0.1, 1.45 + bob), h], [0.3, 0.26, 0.2], skin)
    ball(h, 0.21, skin)
    top = h + Vector((-0.18, -0.35, 1.25))
    cone(h - Vector((-0.05, -0.1, 0.35)), top, 0.075, 0.095, steel(), 14)
    ball(top, 0.33, mat("e01e2c", 0.12, vary=0.05))
    lathe([(0.1, -0.1), (0.2, -0.08), (0.2, 0.04), (0.1, 0.06)], gold(), at=h + Vector((-0.13, -0.26, 0.9)), turn=(15, -8, 0))
    h2 = Vector((1.1, -0.25 - sway, 0.95 + bob))
    tube([(0.68, 0, 1.72 + bob), (1.18, 0.1, 1.4 + bob), h2], [0.3, 0.26, 0.2], skin)
    ball(h2, (0.22, 0.24, 0.22), skin)


def croupier(f):
    raised = f == 8
    strike = f == 9
    walk = 0 if f >= 8 else f
    skin = mat("e0303a", 0.45, bump=0.12, vary=0.2, sss=0.15)
    black = mat("241a34", 0.4, vary=0.15)
    white = mat("fbf4e4", 0.6)
    bob = 0.05 * abs(math.sin(_phase(walk)))
    sway = 0.1 * math.cos(_phase(walk))
    _walker(walk, 0.24, 0.16, 0.32, 0.18, black, mat("120a12", 0.15), 0.85)
    B = (0, 0, bob)
    lathe([(0.4, 0.75), (0.42, 1.0), (0.5, 1.4), (0.46, 1.65), (0.22, 1.8)], white, at=B)
    lathe([(0.43, 0.72), (0.45, 1.0), (0.54, 1.4), (0.42, 1.68)], black, at=(0, 0.03, bob), wave=lambda a, t: 0.7 if abs(a - math.tau * 0.75) < 0.12 + 0.55 * t else 1)
    for s in (-1, 1):
        plate([(0, 0), (s * 0.2, -0.02), (s * 0.24, 0.55), (s * 0.12, 0.72)], 0.02, mat("c81e34", 0.35), (s * 0.03, -0.5, 1.0 + bob), (-3, 0, s * 12))
        plate([(0, 0), (s * 0.22, 0.13), (s * 0.22, -0.13)], 0.04, mat("e01e2c", 0.3), (0, -0.47, 1.66 + bob))
    for k in range(3):
        ball((0, -0.53, 0.88 + k * 0.13 + bob), 0.035, gold())
    tube([(-0.05, -0.52, 1.0 + bob), (-0.22, -0.52, 0.82 + bob), (-0.36, -0.36, 0.98 + bob)], 0.022, gold())
    # Плащ с алой изнанкой.
    lathe([(0.86, 0.1), (0.76, 0.7), (0.62, 1.4), (0.48, 1.85)], mat("8a1024", 0.6, bump=0.15), at=(0, 0.14, bob), wave=lambda a, t: (1 + 0.07 * math.cos(a * 11 + _phase(walk)) * (1 - t)) * (0.5 if math.sin(a) < 0.0 else 1))
    for s in (-1, 1):
        plate([(0, 0), (s * 0.35, 0.1), (s * 0.5, 0.62), (s * 0.1, 0.3)], 0.03, mat("8a1024", 0.6), (s * 0.18, 0.16, 1.7 + bob), (12, 0, 0))
        ball((s * 0.52, 0, 1.6 + bob), (0.26, 0.26, 0.2), gold(), (0, s * 25, 0))
    y, z = -0.08, 2.14 + bob
    parts = [ball((0, y, z), (0.36, 0.34, 0.37)), ball((0, y - 0.1, z - 0.24), (0.21, 0.2, 0.2)), cone((0, y - 0.3, z), (0, y - 0.54, z - 0.12), 0.08, 0.03)]
    for s in (-1, 1):
        parts += [ball((s * 0.16, y - 0.25, z + 0.13), (0.16, 0.09, 0.06), turn=(0, s * -24, 0)), cone((s * 0.3, y, z), (s * 0.75, y + 0.08, z + 0.22), 0.13, 0.02)]
    melt(parts, skin, 0.03, 4)
    for s in (-1, 1):
        ball((s * 0.15, y - 0.3, z + 0.04), (0.095, 0.06, 0.055), eye(), (0, s * 24, 0))
        tube([(s * 0.22, y, z + 0.28), (s * 0.55, y, z + 0.42), (s * 0.72, y - 0.05, z + 0.8), (s * 0.5, y - 0.12, z + 1.12)], [0.14, 0.12, 0.08, 0.01], mat("3a2230", 0.35))
        tube([(s * 0.04, y - 0.4, z - 0.17), (s * 0.2, y - 0.4, z - 0.17), (s * 0.34, y - 0.28, z - 0.08)], [0.035, 0.03, 0.005], black)
    cone((0, y - 0.28, z - 0.36), (0, y - 0.4, z - 0.68), 0.1, 0.005, black)
    # Козырёк крупье.
    lathe([(0.36, 0), (0.39, 0.02), (0.38, 0.13), (0.34, 0.15)], gold(), at=(0, y, z + 0.17), turn=(-5, 0, 0))
    ball((0, y - 0.32, z + 0.2), (0.42, 0.38, 0.045), mat("1fbf6a", 0.15, glow=0.5), (14, 0, 0))
    # Веер карт.
    h = Vector((-0.8, -0.45 + sway, 1.35 + bob))
    if raised:
        h = Vector((-0.75, -0.3, 2.3))
    if strike:
        h = Vector((-0.3, -1.0, 1.4))
    tube([(-0.5, 0, 1.55 + bob), (-0.85, 0.12, (1.3 + bob + h.z) / 2), h], [0.17, 0.15, 0.13], white)
    ball(h, 0.14, skin)
    for k in range(5):
        a = (k - 2) * (30 if raised else 20)
        r = math.radians(a)
        old = Matrix.Identity(4)
        card(h + Vector((math.sin(r) * 0.36, -0.14 - k * 0.014, math.cos(r) * 0.36)), (0, a, 0), k % 2 == 0)
    # Лопатка для фишек.
    h2 = Vector((0.82, -0.4 - sway, 1.2 + bob))
    if raised:
        h2 = Vector((0.95, -0.2, 1.9))
    if strike:
        h2 = Vector((0.75, -0.8, 1.1))
    tube([(0.5, 0, 1.55 + bob), (0.88, 0.12, (1.3 + bob + h2.z) / 2), h2], [0.17, 0.15, 0.13], white)
    ball(h2, 0.14, skin)
    top = h2 + (Vector((0.15, -0.9, 0.5)) if strike else Vector((0.12, -0.15, 1.15)))
    way = (top - h2).normalized()
    cone(h2 - way * 0.75, top, 0.045, 0.045, mat("8a5a32", 0.4), 10)
    box(top, (0.36, 0.05, 0.13), gold(), (0, 6, 0))


ALL = {"beetle": beetle, "spider": spider, "orc": orc, "ogre": ogre, "croupier": croupier}
