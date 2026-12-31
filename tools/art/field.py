"""Картина поля боя по squad/data/field.json: ковёр казино, тропинка, ворота, сцена, столы и автоматы.

Запуск: python field.py [ширина картинки] [сэмплов], ширина 0 только обновит список огней
Пол на картинке точно совпадает с координатами поля. Поменялась тропинка: отрендерить заново.
"""
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kit import *
from monsters import _chip
from warriors import bone, card, gold, ink, leather, spade, steel

FIELD = json.load(open(HERE + "/../../squad/data/field.json"))
W, H = FIELD["size"]
ELEV = 50
SQUASH = math.sin(math.radians(ELEV))
RISE = math.cos(math.radians(ELEV))
ROAD = 0.33  # половина ширины тропинки, 1 единица = 100 точек поля


def at(x, y, z=0.0):
    return Vector((x / 100, -y / 100 / SQUASH, z))


def baked():
    """Та же кривая, что строит Arena.path()."""
    raw = [Vector(p) for p in FIELD["path"]]
    knots = []
    for i, p in enumerate(raw):
        if i in (0, len(raw) - 1):
            knots.append((p, Vector((0, 0)), Vector((0, 0))))
            continue
        back = (raw[i - 1] - p).normalized() * min(FIELD["corner"], (raw[i - 1] - p).length * 0.45)
        ahead = (raw[i + 1] - p).normalized() * min(FIELD["corner"], (raw[i + 1] - p).length * 0.45)
        knots.append((p + back, Vector((0, 0)), -back * 0.55))
        knots.append((p + ahead, -ahead * 0.55, Vector((0, 0))))
    points = []
    for (a, _, out), (b, back, _) in zip(knots, knots[1:]):
        n = max(int((b - a).length / 7), 2)
        for k in range(n):
            t = k / n
            points.append(a * (1 - t) ** 3 + (a + out) * 3 * t * (1 - t) ** 2 + (b + back) * 3 * t * t * (1 - t) + b * t ** 3)
    points.append(knots[-1][0])
    return points


PATH = baked()


def side(i):
    a, b = PATH[max(i - 1, 0)], PATH[min(i + 1, len(PATH) - 1)]
    way = (b - a).normalized()
    return Vector((-way.y, way.x))


def ribbon(inner, outer, z, material, lift=0.0):
    """Полоса вдоль тропинки между двумя отступами от середины, в точках поля."""
    verts, faces = [], []
    for i, p in enumerate(PATH):
        s = side(i)
        for off, h in ((inner, z), (outer, z + lift)):
            q = p + s * off
            verts.append(at(q.x, q.y, h))
    for i in range(len(PATH) - 1):
        k = i * 2
        faces.append((k, k + 1, k + 3, k + 2))
    mesh = bpy.data.meshes.new("r")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material)
    obj = bpy.data.objects.new("r", mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def rail(off, z, r, material):
    curve = bpy.data.curves.new("rail", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = r
    curve.bevel_resolution = 3
    line = curve.splines.new("POLY")
    line.points.add(len(PATH) - 1)
    for i, p in enumerate(PATH):
        q = p + side(i) * off
        line.points[i].co = (*at(q.x, q.y, z), 1)
    curve.materials.append(material)
    obj = bpy.data.objects.new("rail", curve)
    bpy.context.collection.objects.link(obj)


def nodes_of(name, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    p = next(x for x in n if x.type == "BSDF_PRINCIPLED")
    p.inputs["Roughness"].default_value = rough
    return m, n, l, p


def math_node(n, l, kind, a, b=None):
    x = n.new("ShaderNodeMath")
    x.operation = kind
    for i, v in enumerate((a, b)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            x.inputs[i].default_value = v
        else:
            l.new(v, x.inputs[i])
    return x.outputs[0]


def mix(n, l, factor, a, b):
    x = n.new("ShaderNodeMix")
    x.data_type = "RGBA"
    l.new(factor, x.inputs[0])
    for i, v in ((6, a), (7, b)):
        if isinstance(v, str):
            x.inputs[i].default_value = rgb(v)
        else:
            l.new(v, x.inputs[i])
    return x.outputs[2]


def carpet():
    """Ковёр: ромбы двух оттенков, золотая нить по швам, медальоны в середине."""
    m, n, l, p = nodes_of("carpet", 0.85)
    geo = n.new("ShaderNodeNewGeometry")
    sep = n.new("ShaderNodeSeparateXYZ")
    l.new(geo.outputs["Position"], sep.inputs[0])
    M = lambda kind, a, b=None: math_node(n, l, kind, a, b)
    x = M("DIVIDE", sep.outputs[0], 0.9)
    y = M("DIVIDE", sep.outputs[1], 1.5)
    u, v = M("ADD", x, y), M("SUBTRACT", x, y)
    fu, fv = M("SUBTRACT", M("FRACT", u), 0.5), M("SUBTRACT", M("FRACT", v), 0.5)
    odd = M("FLOORED_MODULO", M("ADD", M("FLOOR", u), M("FLOOR", v)), 2)
    far = M("MAXIMUM", M("ABSOLUTE", fu), M("ABSOLUTE", fv))
    seam = M("GREATER_THAN", far, 0.482)
    inner = M("MULTIPLY", M("GREATER_THAN", far, 0.36), M("LESS_THAN", far, 0.385))
    dist = M("SQRT", M("ADD", M("MULTIPLY", fu, fu), M("MULTIPLY", fv, fv)))
    angle = M("ARCTAN2", fu, fv)
    petal = M("LESS_THAN", dist, M("ADD", 0.13, M("MULTIPLY", 0.07, M("COSINE", M("MULTIPLY", angle, 4)))))
    hole = M("LESS_THAN", dist, 0.05)
    color = mix(n, l, odd, "4e0f24", "360a1c")
    color = mix(n, l, inner, color, "6e1c30")
    color = mix(n, l, petal, color, "7a2a2c")
    color = mix(n, l, hole, color, "c08a3a")
    color = mix(n, l, seam, color, "a8742c")
    noise = n.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.7
    noise.inputs["Detail"].default_value = 6
    l.new(geo.outputs["Position"], noise.inputs["Vector"])
    dirt = n.new("ShaderNodeMix")
    dirt.data_type = "RGBA"
    dirt.blend_type = "MULTIPLY"
    dirt.inputs[0].default_value = 0.75
    l.new(color, dirt.inputs[6])
    ramp = n.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.35
    ramp.color_ramp.elements[0].color = (0.35, 0.3, 0.4, 1)
    ramp.color_ramp.elements[1].position = 0.62
    ramp.color_ramp.elements[1].color = (1.2, 1.1, 1.05, 1)
    l.new(noise.outputs[0], ramp.inputs[0])
    l.new(ramp.outputs[0], dirt.inputs[7])
    l.new(dirt.outputs[2], p.inputs["Base Color"])
    fine = n.new("ShaderNodeTexNoise")
    fine.inputs["Scale"].default_value = 60
    bump = n.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.35
    bump.inputs["Distance"].default_value = 0.02
    l.new(fine.outputs[0], bump.inputs["Height"])
    l.new(bump.outputs[0], p.inputs["Normal"])
    return m


def cobble():
    """Брусчатка тропинки: тёплый камень, тёмные швы."""
    m, n, l, p = nodes_of("cobble", 0.7)
    geo = n.new("ShaderNodeNewGeometry")
    cells = n.new("ShaderNodeTexVoronoi")
    cells.inputs["Scale"].default_value = 5.2
    cells.inputs["Randomness"].default_value = 0.75
    edge = n.new("ShaderNodeTexVoronoi")
    edge.feature = "DISTANCE_TO_EDGE"
    edge.inputs["Scale"].default_value = 5.2
    edge.inputs["Randomness"].default_value = 0.75
    noise = n.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 9
    noise.inputs["Detail"].default_value = 6
    for t in (cells, edge, noise):
        l.new(geo.outputs["Position"], t.inputs["Vector"])
    gray = n.new("ShaderNodeSeparateColor")
    l.new(cells.outputs["Color"], gray.inputs[0])
    stone = mix(n, l, gray.outputs[0], "b58a6c", "e6c098")
    stone = mix(n, l, math_node(n, l, "MULTIPLY", noise.outputs[0], 0.55), stone, "7a5344")
    ramp = n.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.02
    ramp.color_ramp.elements[1].position = 0.11
    l.new(edge.outputs["Distance"], ramp.inputs[0])
    l.new(mix(n, l, ramp.outputs[0], "2c161a", stone), p.inputs["Base Color"])
    bump = n.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.8
    bump.inputs["Distance"].default_value = 0.06
    l.new(ramp.outputs[0], bump.inputs["Height"])
    l.new(bump.outputs[0], p.inputs["Normal"])
    return m


def group(at_point, turn, build, size=1.0):
    """Построить предмет в нуле, затем поставить на место."""
    before = set(bpy.data.objects)
    build()
    bpy.context.view_layer.update()
    m = Matrix.Translation(at_point) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Diagonal((size, size, size, 1))
    for o in set(bpy.data.objects) - before:
        if o.type == "LIGHT":
            o.location = m @ o.location
        else:
            o.matrix_world = m @ o.matrix_world


def wood():
    return mat("6a3520", 0.35, bump=0.15, scale=3)


def felt():
    return mat("0f7a48", 0.9, bump=0.1, scale=30, vary=0.12)


def chips(x, y, n, color, z=0.0, r=0.13):
    for k in range(n):
        lathe([(r * 0.96, 0), (r, 0.008), (r, 0.04), (r * 0.96, 0.048)] + [(0.01, 0.048)], mat(color, 0.4), at=(x + random.uniform(-0.012, 0.012), y, z + k * 0.05), sides=20)
        if k % 2 == 0:
            for j in range(6):
                a = math.tau * j / 6 + k
                box((x + math.cos(a) * r * 0.93, y + math.sin(a) * r * 0.93, z + k * 0.05 + 0.024), (0.02, 0.026, 0.025), mat("fbf4e4", 0.4), (0, 0, math.degrees(a)), 0.003)


def poker():
    lathe([(0.3, 0), (0.24, 0.08), (0.12, 0.14), (0.12, 0.42)], wood())
    oval = lathe([(0.9, 0.42), (1.02, 0.45), (1.05, 0.53), (0.98, 0.6), (0.88, 0.58)], wood())
    lathe([(0.9, 0.5), (0.9, 0.565), (0.01, 0.566)], felt())
    lathe([(0.7, 0.567), (0.715, 0.572), (0.73, 0.567)], gold())
    for k in range(5):
        o = card_flat(-0.36 + k * 0.18, 0.02, 0.575, k % 2 == 0, random.uniform(-8, 8))
    chips(-0.45, -0.42, 4, "d8202c", 0.57, 0.09)
    chips(-0.24, -0.5, 6, "2b4fd0", 0.57, 0.09)
    chips(0.42, -0.42, 5, "f2b84b", 0.57, 0.09)
    chips(0.1, 0.45, 3, "1a0d16", 0.57, 0.09)
    for a in (200, 270, 340, 90, 25, 155):
        r = math.radians(a)
        stool(math.cos(r) * 1.32, math.sin(r) * 1.32)


def card_flat(x, y, z, red, turn, size=1.0):
    box((x, y, z), (0.075 * size, 0.11 * size, 0.005), mat("fbf4e4", 0.5, vary=0.03), (0, 0, turn), 0.004)
    plate([(0, 0.055), (0.04, 0), (0, -0.055), (-0.04, 0)], 0.002, mat("d8202c" if red else "1a0d16", 0.5), (x, y, z + 0.006), (-90, 0, turn), size, 0)


def stool(x, y):
    lathe([(0.13, 0), (0.12, 0.03), (0.03, 0.05), (0.03, 0.26)], gold(), at=(x, y, 0), sides=20)
    lathe([(0.16, 0.26), (0.18, 0.3), (0.16, 0.35), (0.01, 0.37)], mat("a81c30", 0.4), at=(x, y, 0), sides=24)


def roulette():
    lathe([(0.45, 0), (0.4, 0.1), (0.3, 0.15), (0.3, 0.38)], wood())
    lathe([(0.95, 0.38), (1.06, 0.42), (1.08, 0.55), (1.0, 0.62), (0.92, 0.6), (0.8, 0.5)], wood())
    for k in range(24):
        a, b = math.tau * k / 24, math.tau * (k + 1) / 24
        color = "0f8a4a" if k == 0 else ("c81e2c" if k % 2 else "140a10")
        verts = [(math.cos(t) * r, math.sin(t) * r, z) for t, r, z in ((a, 0.5, 0.46), (a, 0.82, 0.53), (b, 0.82, 0.53), (b, 0.5, 0.46))]
        mesh = bpy.data.meshes.new("s")
        mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
        mesh.materials.append(mat(color, 0.3, vary=0.05))
        o = bpy.data.objects.new("s", mesh)
        bpy.context.collection.objects.link(o)
    lathe([(0.81, 0.53), (0.84, 0.56), (0.87, 0.54)], gold())
    lathe([(0.51, 0.45), (0.42, 0.5), (0.2, 0.56), (0.08, 0.62), (0.06, 0.78), (0.01, 0.8)], gold())
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        cone((0, 0, 0.7), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.7), 0.025, 0.025, gold(), 8)
        ball((math.cos(a) * 0.32, math.sin(a) * 0.32, 0.7), 0.05, gold())
    ball((0.55, -0.35, 0.56), 0.045, mat("ffffff", 0.2, glow=0.5))


def slot_machine():
    body = mat("a81c30", 0.25, vary=0.1)
    box((0, 0, 0.55), (0.34, 0.26, 0.55), body, bevel=0.08)
    box((0, -0.05, 1.18), (0.36, 0.24, 0.16), mat("ffa020", 0.3, glow=0.75), bevel=0.1)
    box((0, -0.27, 0.78), (0.27, 0.03, 0.17), gold(), bevel=0.02)
    for k in (-1, 0, 1):
        box((k * 0.165, -0.3, 0.78), (0.072, 0.02, 0.13), mat("fff3dc", 0.4, glow=0.9), bevel=0.01)
        plate([(-0.045, 0.06), (0.045, 0.06), (0.0, -0.07), (-0.03, -0.07), (0.01, 0.035), (-0.045, 0.035)], 0.004, mat("d8202c", 0.3, glow=0.8), (k * 0.165, -0.325, 0.78), (0, 0, 0), 1, 0)
    box((0, -0.3, 0.48), (0.3, 0.09, 0.035), gold(), (25, 0, 0), 0.02)
    box((0, -0.27, 0.22), (0.2, 0.04, 0.08), ink(), bevel=0.02)
    cone((0.36, 0, 0.7), (0.46, -0.02, 0.7), 0.05, 0.05, gold())
    cone((0.45, -0.02, 0.7), (0.47, -0.08, 1.1), 0.025, 0.025, steel())
    ball((0.47, -0.09, 1.13), 0.07, mat("ff3040", 0.15, glow=0.6))
    for s in (-1, 1):
        tube([(s * 0.24, 0, 1.3), (s * 0.4, 0, 1.4), (s * 0.4, -0.02, 1.6)], [0.07, 0.05, 0.005], bone())


def slots_row():
    for k in range(3):
        group((-0.86 + k * 0.86, 0, 0), 0, slot_machine)
        stool(-0.86 + k * 0.86, -0.75)
    lamp((0, -0.8, 1.2), 9, "ffb050", 0.3)


def candles():
    for x, y, h in ((0, 0, 0.55), (0.2, -0.1, 0.36), (-0.2, -0.08, 0.42), (0.06, -0.24, 0.24)):
        lathe([(0.1, 0), (0.085, 0.05), (0.08, h), (0.06, h + 0.01)], mat("f4e2c4", 0.5, glow=0.25), at=(x, y, 0), sides=16)
        ball((x, y, 0.02), (0.15, 0.15, 0.03), mat("f4e2c4", 0.5))
        lathe([(0.012, 0), (0.045, 0.05), (0.03, 0.12), (0.002, 0.2)], mat("ffb040", 0.5, glow=9), at=(x, y, h + 0.02), sides=10)
    lamp((0, -0.05, 0.85), 9, "ff9a40", 0.12)


def coins_pile():
    for k in range(70):
        a, r = random.uniform(0, math.tau), random.random() ** 0.7 * 0.55
        h = max(0.4 * (1 - r / 0.55), 0) * random.random()
        lathe([(0.075, 0), (0.08, 0.01), (0.075, 0.02), (0.01, 0.02)], gold(), at=(math.cos(a) * r, math.sin(a) * r, h), sides=14, turn=(random.uniform(-30, 30), random.uniform(-30, 30), 0))
    ball((0, 0, -0.02), (0.46, 0.46, 0.3), gold())
    for k in range(4):
        a = k * 1.7
        ball((math.cos(a) * 0.3, math.sin(a) * 0.3 - 0.05, 0.2), (0.07, 0.07, 0.09), mat(["ff3a5a", "4ad0ff", "7aff8a", "c86aff"][k], 0.1, glow=0.9), detail=6)


def chips_big():
    chips(0, 0, 9, "d8202c", 0, 0.24)
    chips(0.42, -0.2, 5, "2b4fd0", 0, 0.24)
    chips(-0.3, -0.42, 3, "f0e6d8", 0, 0.24)


def die(x, y, turn, r=0.26):
    before = set(bpy.data.objects)
    box((0, 0, r), (r, r, r), mat("fbf0e0", 0.3, vary=0.06), bevel=0.09)
    dot = mat("b81c28", 0.3)
    d = r * 0.5
    for p in ((-d, -d), (d, d), (0, 0), (-d, d), (d, -d)):
        ball((p[0], p[1], r * 2), (0.05, 0.05, 0.018), dot)
    for p in ((-d, -d), (d, d), (0, 0)):
        ball((p[0], -r, r + p[1]), (0.05, 0.018, 0.05), dot)
    for p in ((-d, 0), (d, 0)):
        ball((r, p[0], r + p[0]), (0.018, 0.05, 0.05), dot)
    bpy.context.view_layer.update()
    m = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    for o in set(bpy.data.objects) - before:
        o.matrix_world = m @ o.matrix_world


def dice():
    die(-0.25, 0.1, 25)
    die(0.35, -0.2, -20)


def skull(size=1.0):
    white = bone()
    melt([ball((0, 0, 0.5), (0.42, 0.45, 0.4)), ball((0, -0.25, 0.24), (0.27, 0.22, 0.2))], white, 0.03, 4)
    for s in (-1, 1):
        ball((s * 0.17, -0.39, 0.46), (0.12, 0.09, 0.11), ink())
        ball((s * 0.17, -0.43, 0.46), (0.05, 0.05, 0.05), mat("ff5a20", 0.4, glow=12))
        tube([(s * 0.3, 0, 0.72), (s * 0.7, 0.02, 0.85), (s * 0.85, -0.05, 1.2), (s * 0.68, -0.15, 1.5)], [0.14, 0.12, 0.07, 0.01], mat("3a2230", 0.4))
    ball((0, -0.46, 0.33), (0.05, 0.05, 0.07), ink())
    for k in range(5):
        box((-0.16 + k * 0.08, -0.45 + abs(k - 2) * 0.02, 0.1), (0.032, 0.03, 0.06), white, bevel=0.012)


def lava():
    rock = mat("3a1c22", 0.8, bump=0.5, scale=4)
    m, n, l, p = nodes_of("lava", 0.4)
    geo = n.new("ShaderNodeNewGeometry")
    v = n.new("ShaderNodeTexNoise")
    v.inputs["Scale"].default_value = 3.2
    v.inputs["Detail"].default_value = 5
    v.inputs["Distortion"].default_value = 1.6
    l.new(geo.outputs["Position"], v.inputs["Vector"])
    ramp = n.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position, e[0].color = 0.36, rgb("3a0a08")
    e[1].position, e[1].color = 0.66, rgb("ffd050")
    mid = e.new(0.5)
    mid.color = rgb("ff4a10")
    l.new(v.outputs[0], ramp.inputs[0])
    l.new(ramp.outputs[0], p.inputs["Base Color"])
    l.new(ramp.outputs[0], p.inputs["Emission Color"])
    p.inputs["Emission Strength"].default_value = 1.3
    wave = lambda a, t: 1 + 0.1 * math.sin(a * 3 + 1) + 0.06 * math.sin(a * 5)
    lathe([(0.78, 0.0), (0.76, 0.035), (0.01, 0.036)], m, wave=wave)
    for k in range(17):
        a = math.tau * k / 17
        r = 0.82 * wave(a, 0)
        ball((math.cos(a) * r, math.sin(a) * r, 0.03), (random.uniform(0.12, 0.2), random.uniform(0.1, 0.17), random.uniform(0.08, 0.18)), rock, (0, 0, math.degrees(a)), 8)
    lamp((0, 0, 0.5), 14, "ff5a1a", 0.5)


def neon(outline, color):
    """Неоновая вывеска на стойке."""
    box((0, 0.05, 0.03), (0.3, 0.14, 0.03), ink(), bevel=0.02)
    for s in (-1, 1):
        cone((s * 0.18, 0.05, 0), (s * 0.18, 0.05, 0.6), 0.025, 0.025, steel(), 8)
    points = [Vector((x * 0.5, 0, z * 0.5 + 0.95)) for x, z in outline]
    curve = bpy.data.curves.new("n", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = 0.035
    line = curve.splines.new("POLY")
    line.points.add(len(points) - 1)
    for i, q in enumerate(points):
        line.points[i].co = (*q, 1)
    line.use_cyclic_u = True
    curve.materials.append(mat(color, 0.3, glow=2.4))
    o = bpy.data.objects.new("n", curve)
    bpy.context.collection.objects.link(o)
    lamp((0, -0.35, 0.8), 14, color, 0.4)


def heart():
    return [(1.0 * math.sin(a) ** 3, 0.8125 * math.cos(a) - 0.3125 * math.cos(2 * a) - 0.125 * math.cos(3 * a) - 0.0625 * math.cos(4 * a)) for a in (math.tau * i / 40 for i in range(40))]


def seven():
    return [(-0.6, 0.8), (0.65, 0.8), (0.65, 0.45), (0.0, -0.85), (-0.4, -0.85), (0.2, 0.42), (-0.6, 0.42)]


def gate():
    """Пасть ворот на левом краю: рога, черепа, огонь."""
    rock = mat("3a1a22", 0.85, bump=0.6, scale=2.5)
    y0 = FIELD["path"][0][1]
    x = 34
    hot = mat("ff4a18", 0.5, glow=5)
    top, low = at(x, y0 - 62), at(x, y0 + 66)
    for k in range(9):
        ball(top + Vector((random.uniform(-0.6, 0.35), random.uniform(0, 0.75), random.uniform(0, 0.5))), (random.uniform(0.25, 0.42),) * 3, rock, detail=8)
    for k in range(6):
        ball(low + Vector((random.uniform(-0.6, 0.25), random.uniform(-0.35, 0.1), random.uniform(-0.05, 0.12))), (random.uniform(0.18, 0.3),) * 3, rock, detail=8)
    tube([top + Vector((0.1, 0.2, 0.5)), top + Vector((0.35, 0.15, 1.15)), top + Vector((0.3, -0.4, 1.7)), top + Vector((0.1, -1.0, 1.75))], [0.26, 0.22, 0.14, 0.01], bone())
    group(top + Vector((0.3, -0.05, 0.3)), 35, skull, 0.75)
    group(low + Vector((0.12, -0.1, 0.05)), 55, skull, 0.62)
    lamp(at(18, y0, 0.7), 60, "ff3a10", 0.4)
    lamp(at(80, y0 - 20, 1.0), 20, "ff6a20", 0.3)
    for k in range(5):
        ball(at(-6, y0 - 40 + k * 20, 0.05), (0.18, 0.22, 0.05), hot, detail=8)


def stage():
    """Круглая сцена барабанщика: ступени, лампочки, колонки, прожекторы."""
    hx, hy = FIELD["hero"]
    c = at(hx, hy + 12)

    def build():
        lathe([(1.3, 0), (1.34, 0.03), (1.34, 0.14), (1.28, 0.17), (1.0, 0.17)] + [(0.01, 0.17)], mat("5a1428", 0.35, vary=0.15), sides=64)
        lathe([(1.3, 0.1), (1.38, 0.12), (1.38, 0.17), (1.3, 0.2)], gold(), sides=64)
        lathe([(1.08, 0.17), (1.08, 0.3), (1.03, 0.33)] + [(0.01, 0.33)], mat("2a0f1e", 0.18, vary=0.1), sides=64)
        lathe([(1.05, 0.28), (1.11, 0.3), (1.11, 0.34), (1.05, 0.36)], gold(), sides=64)
        for k in range(28):
            a = math.tau * k / 28
            ball((math.cos(a) * 1.22, math.sin(a) * 1.22, 0.2), 0.045, mat("ffd070", 0.3, glow=7), detail=10)
        for k in range(5):
            a = math.tau * k / 5 + math.pi / 2
            b = a + math.tau * 2 / 5
            cone((math.cos(a) * 0.95, math.sin(a) * 0.95, 0.336), (math.cos(b) * 0.95, math.sin(b) * 0.95, 0.336), 0.018, 0.018, mat("ff2a4a", 0.3, glow=1.8), 6)
    group(c, 0, build)
    for s in (-1, 1):
        def speaker():
            for k in range(2):
                box((0, 0, 0.36 + k * 0.7), (0.33, 0.26, 0.34), mat("20121e", 0.5), bevel=0.03)
                box((0, 0, 0.36 + k * 0.7), (0.34, 0.24, 0.345), gold(), bevel=0.01) if False else None
                for z, r in ((-0.08, 0.2), (0.21, 0.09)):
                    lathe([(r * 0.9, 0), (r * 1.12, 0.01), (r * 1.12, 0.04), (r * 0.95, 0.045)], gold(), at=(0, -0.25, 0.36 + k * 0.7 + z), turn=(90, 0, 0), sides=28)
                    lathe([(r, 0.0), (r * 0.4, -0.08), (r * 0.3, 0.0), (0.01, 0.03)], mat("3a2a3a", 0.5), at=(0, -0.27, 0.36 + k * 0.7 + z), turn=(90, 0, 0), sides=28)
        group(at(hx + s * 122, hy - 52), s * -14, speaker)
        lamp(at(hx + s * 70, hy - 20, 1.6), 22, "ff3a8a" if s < 0 else "8a5aff", 0.3)
    lamp(at(hx, hy + 40, 2.6), 40, "ffc070", 0.5)


def far_from_path(x, y):
    return min((p - Vector((x, y))).length for p in PATH)


def free(x, y, r, high):
    """Предмет не должен закрывать места для башен: они тянутся на 78 + 38 точек от тропинки."""
    hero = Vector(FIELD["hero"])
    top = -r * 0.5 - high * 100 * RISE
    for dx, dy in [(0, 0), (0, r * SQUASH), (0, -r * SQUASH)] + [(s * r, h) for s in (-1, 0, 1) for h in (0, top / 2, top)]:
        px, py = x + dx, y + dy
        if not (-40 < px < W + 40 and -60 < py < H + 40):
            continue
        if far_from_path(px, py) < 116 or (hero - Vector((px, py))).length < 185:
            return False
    return True


def furnish():
    """Крупное ставится первым. (что, радиус в точках, высота, сколько)"""
    spade_line = [(0.62 * math.sin(a) ** 3 * 1.5, -(0.8125 * math.cos(a) - 0.3125 * math.cos(2 * a) - 0.125 * math.cos(3 * a) - 0.0625 * math.cos(4 * a)) * 0.9) for a in (math.tau * i / 40 for i in range(40))]
    kinds = [(roulette, 108, 0.6, 1, 0.95), (poker, 135, 0.6, 2, 0.85), (slots_row, 125, 1.3, 2, 0.9), (lava, 88, 0.1, 2, 0.95),
             (lambda: neon(seven(), "ff3a7a"), 72, 1.4, 1, 1), (lambda: neon(heart(), "ff5a3a"), 72, 1.4, 1, 1), (lambda: neon(spade_line, "7a6aff"), 72, 1.4, 1, 1),
             (coins_pile, 58, 0.3, 3, 1), (dice, 60, 0.4, 3, 1), (skull, 50, 0.9, 3, 0.7), (chips_big, 55, 0.4, 5, 1), (candles, 32, 0.6, 14, 1)]
    taken = []
    for build, r, high, count, size in kinds:
        for _ in range(count):
            best, spot = -1, None
            for _ in range(900):
                x, y = random.uniform(10, W - 10), random.uniform(20, H - 10)
                gap = min([(Vector((x, (y))) - Vector((q[0], q[1]))).length - q[2] - r for q in taken] or [400])
                if gap > 4 and free(x, y, r * 0.8, high):
                    score = min(gap, 160) + random.uniform(0, 60)
                    if score > best:
                        best, spot = score, (x, y)
            if spot:
                taken.append((*spot, r))
                flat = high > 0.8 or build in (dice, chips_big)
                group(at(*spot), random.uniform(-12, 12) if flat else random.uniform(0, 360) if build in (roulette, lava, coins_pile) else random.uniform(-10, 10), build, size)
            else:
                print("не влезло", build)


def save_lights():
    """Где на поле огни: игра заставляет их мерцать."""
    spots = []
    for o in bpy.data.objects:
        if o.type == "LIGHT" and o.data.type == "POINT":
            p, c = o.location, o.data.color
            spots.append([round(p.x * 100), round(-p.y * 100 * SQUASH - p.z * 100 * RISE), [round(v, 2) for v in c], round(o.data.energy)])
    json.dump(spots, open(HERE + "/../../art/field_lights.json", "w"))


def main():
    pixels = int(sys.argv[1]) if len(sys.argv) > 1 else 3200
    samples = int(sys.argv[2]) if len(sys.argv) > 2 else 40
    random.seed(11)
    reset()
    bpy.context.scene.render.film_transparent = False
    world(0.42, "8a6aa0")
    sun((0.5, 0.6, -1.0), 1.25, "ffe2c0", 12)
    camera(at(W / 2, H / 2), W / 100, ELEV, pixels or 64, round(pixels * H / W) or 64)
    floor = box((W / 200, -H / 200 / SQUASH, -0.5), (W / 200 + 3, H / 200 / SQUASH + 3, 0.5), carpet(), bevel=0)
    # Тропинка: брусчатка, бортик и золотой поручень с лампочками.
    ribbon(-31, 31, 0.012, cobble())
    for s in (-1, 1):
        ribbon(s * 30, s * 41, 0.05, mat("2a1018", 0.5, bump=0.2))
        rail(s * 41, 0.055, 0.03, gold())
        rail(s * 31, 0.055, 0.022, gold())
        step = 0
        for i in range(3, len(PATH) - 3, 6):
            q = PATH[i] + side(i) * s * 36
            ball(at(q.x, q.y, 0.075), 0.03, mat("ffc860", 0.3, glow=7), detail=8)
    gate()
    stage()
    furnish()
    save_lights()
    if pixels == 0:
        return
    out = os.path.join(HERE, "..", "..", "art", "field.png") if pixels >= 3000 else "/tmp/art/field_draft.png"
    shoot(os.path.abspath(out), samples)
    if pixels >= 3000:
        from PIL import Image
        Image.open(out).convert("RGB").save(out.replace(".png", ".webp"), quality=90, method=6)
        os.remove(out)


main()
