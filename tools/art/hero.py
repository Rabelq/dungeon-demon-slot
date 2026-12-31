"""Барабанщик. frame = левая * 3 + правая, где 0 палочка вверху, 1 на полпути, 2 удар."""
from kit import *
from warriors import bone, gold, steel, leather, ink, eye, spade


def drum(at, r, h, tilt, hit):
    m = Matrix.Translation(at) @ Matrix.Rotation(math.radians(tilt[2]), 4, "Z") @ Matrix.Rotation(math.radians(tilt[0]), 4, "X")
    wood = mat("a8202e", 0.25, vary=0.2, bump=0.05)
    made = [lathe([(r * 0.8, -h), (r * 0.98, -h * 0.6), (r * 1.06, 0), (r, h * 0.7), (r * 0.93, h * 0.9)], wood),
            lathe([(r * 0.93, h * 0.72), (r * 1.06, h * 0.74), (r * 1.06, h * 0.98), (r * 0.95, h * 1.02)], gold()),
            lathe([(r * 0.8, -h * 1.02), (r * 0.95, -h), (r * 1.0, -h * 0.75), (r * 0.9, -h * 0.72)], gold()),
            lathe([(r * 0.97, h * 0.86), (r * 0.94, h * 1.0), (0.01, h * (1.0 - 0.12 * hit))], mat("fff0d0", 0.5, glow=0.25 + hit * 1.2, vary=0.08))]
    for i in range(10):
        a = math.tau * i / 10
        made.append(ball((math.cos(a) * r * 1.06, math.sin(a) * r * 1.06, h * 0.55), 0.045, gold()))
    bpy.context.view_layer.update()
    for o in made:
        o.matrix_world = m @ o.matrix_world


def hero(frame):
    left, right = frame // 3, frame % 3
    skin = mat("c22a3c", 0.45, bump=0.15, vary=0.22, sss=0.15)
    down = (left + right) / 4
    B = -0.06 * down
    # Ноги широко, штаны и шипастый пояс.
    for s in (-1, 1):
        tube([(s * 0.28, 0.1, 0.95), (s * 0.5, 0.0, 0.5), (s * 0.55, 0.1, 0.15)], [0.26, 0.22, 0.17], ink())
        ball((s * 0.56, -0.02, 0.12), (0.2, 0.32, 0.15), leather())
    melt([ball((0, 0.08, 1.2 + B), (0.44, 0.3, 0.42)), ball((0, 0.05, 1.6 + B), (0.66, 0.36, 0.34)), ball((-0.24, -0.16, 1.58 + B), (0.28, 0.18, 0.2)), ball((0.24, -0.16, 1.58 + B), (0.28, 0.18, 0.2)), ball((0, 0, 1.88 + B), (0.24, 0.22, 0.2))], skin, 0.04)
    lathe([(0.44, 0.88), (0.5, 0.9), (0.5, 1.04), (0.45, 1.06)], ink(), at=(0, 0.06, B))
    for i in range(9):
        a = math.radians(-170 + i * 20)
        ball((math.cos(a) * 0.5, 0.06 + math.sin(a) * 0.5, 0.97 + B), 0.05, gold())
    # Цепь и наплечники.
    for i in range(11):
        t = i / 10 * 2 - 1
        ball((t * 0.4, -0.3 + abs(t) * 0.15, 1.5 + t * t * 0.33 + B), 0.06, gold())
    spade(0.2, gold(), (0, -0.38, 1.4 + B), (0, 0, 0), 0.03)
    for s in (-1, 1):
        ball((s * 0.68, 0.05, 1.82 + B), (0.34, 0.34, 0.25), ink(), (0, s * 25, 0))
        for k in range(3):
            a = math.radians(20 + k * 38)
            p = Vector((s * (0.68 + math.cos(a) * 0.3), 0.02, 1.84 + math.sin(a) * 0.24 + B))
            cone(p, p + Vector((s * math.cos(a) * 0.3, 0, math.sin(a) * 0.32)), 0.075, 0.004, steel(), 10)
    # Голова с ирокезом и короной.
    y, z = -0.12, 2.2 + B * 2
    parts = [ball((0, y, z), (0.4, 0.38, 0.38)), ball((0, y - 0.12, z - 0.2), (0.3, 0.27, 0.22)), ball((0, y - 0.38, z - 0.04), (0.08, 0.09, 0.08))]
    for s in (-1, 1):
        parts += [ball((s * 0.17, y - 0.28, z + 0.12), (0.18, 0.1, 0.07), turn=(0, s * -24, 0)), cone((s * 0.34, y, z), (s * 0.82, y + 0.08, z + 0.2), 0.14, 0.02)]
    melt(parts, skin, 0.03, 4)
    box((0, y - 0.36, z - 0.24), (0.15, 0.05, 0.05), ink(), bevel=0.03)
    box((0, y - 0.385, z - 0.225), (0.13, 0.04, 0.02), bone(), bevel=0.01)
    for s in (-1, 1):
        ball((s * 0.16, y - 0.33, z + 0.03), (0.11, 0.07, 0.07), eye(), (0, s * 22, 0))
        tube([(s * 0.28, y, z + 0.24), (s * 0.7, y, z + 0.32), (s * 0.95, y - 0.05, z + 0.72), (s * 0.72, y - 0.12, z + 1.12)], [0.16, 0.14, 0.09, 0.01], bone())
        for t, r in ((0.3, 0.16), (0.55, 0.15)):
            lathe([(r - 0.02, -0.03), (r + 0.02, -0.02), (r + 0.02, 0.02), (r - 0.02, 0.03)], gold(), at=(s * (0.3 + t * 0.62), y, z + 0.29 + t * 0.12), turn=(0, 80 * s, 0), sides=20)
    crown = [(0.33, 0), (0.37, 0.02), (0.38, 0.12), (0.34, 0.14)]
    lathe(crown, gold(), at=(0, y, z + 0.26))
    for i in range(7):
        a = math.tau * i / 7 - math.pi / 2
        p = Vector((math.cos(a) * 0.36, y + math.sin(a) * 0.36, z + 0.36))
        cone(p, p + Vector((math.cos(a) * 0.06, math.sin(a) * 0.06, 0.26)), 0.07, 0.012, gold(), 8)
        ball(p + Vector((math.cos(a) * 0.07, math.sin(a) * 0.07, 0.27)), 0.045, mat("ff3a5a", 0.2, glow=2))
    for i in range(6):
        t = i / 5
        cone((0, y - 0.15 + t * 0.55, z + 0.36 - t * t * 0.3), (0, y - 0.05 + t * 0.95, z + 0.92 - t * 0.6), 0.14, 0.01, mat("ff8a1e", 0.5, glow=1.2), 10)
    # Барабаны: два больших и малый впереди.
    drum((-0.95, -0.75, 0.75), 0.62, 0.46, (24, 0, 14), left / 2 if left == 2 else 0)
    drum((0.95, -0.75, 0.75), 0.62, 0.46, (24, 0, -14), right / 2 if right == 2 else 0)
    drum((0, -1.12, 0.5), 0.46, 0.36, (30, 0, 0), 0)
    for s in (-1, 1):
        cone((s * 1.6, 0.05, 0), (s * 1.6, 0.05, 1.75), 0.03, 0.03, steel(), 8)
        lathe([(0.03, 0.05), (0.45, -0.02), (0.44, -0.035), (0.03, 0.02)], gold(), at=(s * 1.6, 0.05, 1.76), turn=(18, s * -14, 0))
    for s, pose in ((-1, left), (1, right)):
        hand = Vector([(s * 1.05, -0.1, 2.35), (s * 1.12, -0.35, 1.85), (s * 0.92, -0.55, 1.5)][pose])
        tip = Vector([(s * 0.75, 0.15, 3.05), (s * 0.95, -0.9, 2.3), (s * 0.95, -1.05, 1.2)][pose])
        tube([(s * 0.66, 0.04, 1.74 + B), (s * 1.08, 0.12, (1.55 + hand.z) / 2 - 0.05), hand], [0.21, 0.2, 0.15], skin)
        way = (tip - hand).normalized()
        elbow = Vector((s * 1.02, 0.02, (1.6 + hand.z) / 2))
        lathe([(0.16, -0.12), (0.19, -0.1), (0.18, 0.1), (0.15, 0.12)], ink(), at=hand.lerp(elbow, 0.35))
        ball(hand, 0.17, skin)
        cone(hand - way * 0.2, tip, 0.05, 0.055, mat("e8b06a", 0.5), 10)
        ball(tip, 0.13, mat("ffb04a", 0.4, glow=2.5))


ALL = {"hero": hero}
