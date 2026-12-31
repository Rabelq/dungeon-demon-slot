"""Общие инструменты для моделей: материалы, фигуры, свет, рендер.

Модель стоит в точке (0, 0, 0) и смотрит на камеру (в сторону -Y). Рост обычного воина около 2.
"""
import math
import os

import bpy
from mathutils import Matrix, Vector

INK = "160b12"
_mats = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    if os.environ.get("GPU"):  # Видеокарта NVIDIA, в разы быстрее: GPU=1 python field.py
        cards = bpy.context.preferences.addons["cycles"].preferences
        cards.compute_device_type = "OPTIX"
        cards.refresh_devices()
        for device in cards.devices:
            device.use = device.type == "OPTIX"
        scene.cycles.device = "GPU"
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.render.film_transparent = True
    scene.render.use_persistent_data = False
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.world = bpy.data.worlds.new("w")
    world(0.35, "6a5a80")


def world(power, color):
    tree = bpy.context.scene.world
    tree.use_nodes = True
    node = next(n for n in tree.node_tree.nodes if n.type == "BACKGROUND")
    node.inputs[0].default_value = rgb(color)
    node.inputs[1].default_value = power


def rgb(code):
    def channel(i):
        c = int(code[i:i + 2], 16) / 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (channel(0), channel(2), channel(4), 1)


def mat(color, rough=0.55, metal=0.0, glow=0.0, bump=0.0, tint=False, scale=6.0, vary=0.25, sss=0.0):
    """tint: этот материал игра красит в цвет вещества, поэтому здесь он почти белый."""
    key = (color, rough, metal, glow, bump, tint, scale, vary, sss)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("m%d" % len(_mats))
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    p = nodes.new("ShaderNodeBsdfPrincipled")
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if sss:
        p.inputs["Subsurface Weight"].default_value = sss
        p.inputs["Subsurface Radius"].default_value = (0.2, 0.08, 0.05)
    base = rgb(color)
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 5
    coord = nodes.new("ShaderNodeTexCoord")
    links.new(coord.outputs["Object"], noise.inputs["Vector"])
    # Пятна потемнее и тень в складках: без них 3D выглядит пластиком.
    ramp = nodes.new("ShaderNodeMix")
    ramp.data_type = "RGBA"
    ramp.inputs[6].default_value = tuple(c * (1 - vary * 1.6) for c in base[:3]) + (1,)
    ramp.inputs[7].default_value = tuple(min(c * (1 + vary), 1) for c in base[:3]) + (1,)
    links.new(noise.outputs[0], ramp.inputs[0])
    ao = nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.35
    ao.samples = 4
    links.new(ramp.outputs[2], ao.inputs["Color"])
    links.new(ao.outputs["Color"], p.inputs["Base Color"])
    if bump:
        b = nodes.new("ShaderNodeBump")
        b.inputs["Strength"].default_value = bump
        b.inputs["Distance"].default_value = 0.08
        links.new(noise.outputs[0], b.inputs["Height"])
        links.new(b.outputs[0], p.inputs["Normal"])
    if glow:
        p.inputs["Emission Color"].default_value = base
        p.inputs["Emission Strength"].default_value = glow
    links.new(p.outputs[0], out.inputs[0])
    flat = nodes.new("ShaderNodeEmission")
    flat.inputs[0].default_value = (1, 1, 1, 1) if tint else (0, 0, 0, 1)
    m["tint"] = tint
    _mats[key] = m
    return m


def tint(rough=0.7, glow=0.0, bump=0.15, metal=0.0):
    return mat("e2e2e6", rough, metal, glow, bump, True, 5.0, 0.12)


def _link(mesh, material, smooth=True):
    if smooth:
        for poly in mesh.polygons:
            poly.use_smooth = True
    obj = bpy.data.objects.new("o", mesh)
    if material:
        mesh.materials.append(material)
    bpy.context.collection.objects.link(obj)
    return obj


def _mesh(make):
    import bmesh
    bm = bmesh.new()
    make(bm, bmesh)
    mesh = bpy.data.meshes.new("x")
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def place(obj, at=(0, 0, 0), size=(1, 1, 1), turn=(0, 0, 0)):
    """turn в градусах."""
    if not hasattr(size, "__len__"):
        size = (size,) * 3
    rot = Matrix.Rotation(math.radians(turn[2]), 4, "Z") @ Matrix.Rotation(math.radians(turn[1]), 4, "Y") @ Matrix.Rotation(math.radians(turn[0]), 4, "X")
    obj.matrix_world = Matrix.Translation(at) @ rot @ Matrix.Diagonal((*size, 1))
    return obj


def ball(at, size, material=None, turn=(0, 0, 0), detail=24):
    return place(_link(_mesh(lambda bm, b: b.ops.create_uvsphere(bm, u_segments=detail, v_segments=detail * 2 // 3, radius=1)), material), at, size, turn)


def cone(a, b, r1, r2, material=None, sides=20, smooth=True):
    """Усечённый конус от точки a до точки b."""
    a, b = Vector(a), Vector(b)
    way = b - a
    obj = _link(_mesh(lambda bm, m: m.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r1, radius2=max(r2, 1e-4), depth=way.length)), material, smooth)
    obj.matrix_world = Matrix.Translation((a + b) / 2) @ way.to_track_quat("Z", "Y").to_matrix().to_4x4()
    if smooth:
        edge = obj.modifiers.new("e", "EDGE_SPLIT")
        edge.split_angle = math.radians(40)
    return obj


def tube(points, radii, material=None, sides=14):
    """Гладкая трубка через точки: рога, руки, хвосты."""
    curve = bpy.data.curves.new("c", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = 1
    curve.bevel_resolution = 4
    curve.use_fill_caps = True
    curve.resolution_u = 8
    line = curve.splines.new("NURBS")
    line.points.add(len(points) - 1)
    for i, point in enumerate(points):
        line.points[i].co = (*point, 1)
        line.points[i].radius = radii[i] if hasattr(radii, "__len__") else radii
    line.use_endpoint_u = True
    line.order_u = min(4, len(points))
    obj = bpy.data.objects.new("t", curve)
    if material:
        curve.materials.append(material)
    bpy.context.collection.objects.link(obj)
    return obj


def box(at, size, material=None, turn=(0, 0, 0), bevel=0.04):
    obj = place(_link(_mesh(lambda bm, b: b.ops.create_cube(bm, size=2)), material, False), at, (1, 1, 1), turn)
    for v in obj.data.vertices:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if bevel:
        m = obj.modifiers.new("b", "BEVEL")
        m.width = min(bevel, min(size) * 0.9)
        m.segments = 3
    return obj


def plate(outline, depth, material, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, bevel=0.03):
    """Плоская фигура по контуру (x, z) с толщиной: щиты, клинки, масти."""
    curve = bpy.data.curves.new("p", "CURVE")
    curve.dimensions = "2D"
    curve.fill_mode = "BOTH"
    curve.extrude = depth
    curve.bevel_depth = bevel
    curve.bevel_resolution = 2
    line = curve.splines.new("POLY")
    line.points.add(len(outline) - 1)
    for i, (x, z) in enumerate(outline):
        line.points[i].co = (x, z, 0, 1)
    line.use_cyclic_u = True
    curve.materials.append(material)
    obj = bpy.data.objects.new("p", curve)
    bpy.context.collection.objects.link(obj)
    place(obj, at, size, turn)
    obj.matrix_world = obj.matrix_world @ Matrix.Rotation(math.pi / 2, 4, "X")
    return obj


def lathe(profile, material, at=(0, 0, 0), sides=40, turn=(0, 0, 0), size=1.0, wave=None):
    """Тело вращения по списку (радиус, высота). wave(угол, доля высоты) раздувает складки."""
    verts, faces = [], []
    for j, (r, z) in enumerate(profile):
        for i in range(sides):
            a = math.tau * i / sides
            k = wave(a, j / (len(profile) - 1)) if wave else 1
            verts.append((math.cos(a) * r * k, math.sin(a) * r * k, z))
    for j in range(len(profile) - 1):
        for i in range(sides):
            n = (i + 1) % sides
            faces.append((j * sides + i, j * sides + n, (j + 1) * sides + n, (j + 1) * sides + i))
    first, last = profile[0], profile[-1]
    if abs(first[0] - last[0]) < 0.2 * first[0] and abs(first[1] - last[1]) < 0.45 * first[0]:
        # Кольцо: замкнуть изнутри, а не закрывать крышкой.
        for i in range(sides):
            n, top = (i + 1) % sides, (len(profile) - 1) * sides
            faces.append((top + i, top + n, n, i))
    else:
        faces.append(tuple(range(sides))[::-1])
        faces.append(tuple((len(profile) - 1) * sides + i for i in range(sides)))
    mesh = bpy.data.meshes.new("l")
    mesh.from_pydata(verts, [], faces)
    obj = place(_link(mesh, material), at, size, turn)
    edge = obj.modifiers.new("e", "EDGE_SPLIT")
    edge.split_angle = math.radians(38)
    return obj


def melt(objects, material, voxel=0.045, smooth=6):
    """Сплавить части в одно мягкое тело: мышцы, головы, туши."""
    dep = bpy.context.evaluated_depsgraph_get()
    dep.update()
    verts, faces = [], []
    for obj in objects:
        ev = obj.evaluated_get(dep)
        mesh = ev.to_mesh()
        base = len(verts)
        verts += [obj.matrix_world @ v.co for v in mesh.vertices]
        faces += [[base + i for i in p.vertices] for p in mesh.polygons]
        ev.to_mesh_clear()
    for obj in objects:
        bpy.data.objects.remove(obj)
    mesh = bpy.data.meshes.new("melt")
    mesh.from_pydata(verts, [], faces)
    obj = _link(mesh, material)
    m = obj.modifiers.new("r", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    m.use_smooth_shade = True
    s = obj.modifiers.new("s", "SMOOTH")
    s.iterations = smooth
    s.factor = 0.6
    return obj


def sun(way, power, color, angle=8):
    light = bpy.data.lights.new("s", "SUN")
    light.energy = power
    light.color = rgb(color)[:3]
    light.angle = math.radians(angle)
    obj = bpy.data.objects.new("s", light)
    obj.rotation_euler = Vector(way).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(obj)
    return obj


def lamp(at, power, color, size=0.3):
    light = bpy.data.lights.new("l", "POINT")
    light.energy = power
    light.color = rgb(color)[:3]
    light.shadow_soft_size = size
    obj = bpy.data.objects.new("l", light)
    obj.location = at
    bpy.context.collection.objects.link(obj)
    return obj


def studio():
    """Свет для фигурок: тёплый ключ слева сверху, холодная заливка, яркий контур сзади."""
    sun((0.6, 0.75, -1.0), 3.6, "fff0dc")
    sun((-1.0, 0.5, -0.35), 1.1, "a888ff", 30)
    sun((-0.5, -1.0, -0.45), 3.4, "ff9a6a", 10)
    sun((0.9, -0.9, -0.3), 2.2, "9ab8ff", 10)


def camera(center, width, elev, pixels, height=None):
    """Камера без перспективы. elev: угол над горизонтом, width: сколько единиц в кадре."""
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = width
    cam.clip_end = 1000
    obj = bpy.data.objects.new("c", cam)
    e = math.radians(elev)
    way = Vector((0, math.cos(e), -math.sin(e)))
    obj.location = Vector(center) - way * 100
    obj.rotation_euler = way.to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(obj)
    scene = bpy.context.scene
    scene.camera = obj
    scene.render.resolution_x = pixels
    scene.render.resolution_y = height or pixels
    return obj


def clear_models():
    for obj in list(bpy.data.objects):
        if obj.type in ("MESH", "CURVE", "EMPTY"):
            bpy.data.objects.remove(obj)
    for block in (bpy.data.meshes, bpy.data.curves):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def spin_all(degrees):
    """Повернуть всю модель вокруг вертикали."""
    m = Matrix.Rotation(math.radians(degrees), 4, "Z")
    for obj in bpy.data.objects:
        if obj.type in ("MESH", "CURVE"):
            obj.matrix_world = m @ obj.matrix_world


def shoot(path, samples=40):
    scene = bpy.context.scene
    scene.cycles.samples = samples
    scene.cycles.use_denoising = samples > 16
    scene.render.filepath = path
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.render.render(write_still=True)


def shoot_mask(path):
    """Белым то, что игра красит в цвет вещества."""
    swapped = []
    for m in _mats.values():
        tree = m.node_tree
        out = next(n for n in tree.nodes if n.type == "OUTPUT_MATERIAL")
        flat = next(n for n in tree.nodes if n.type == "EMISSION")
        old = out.inputs[0].links[0].from_socket
        tree.links.new(flat.outputs[0], out.inputs[0])
        swapped.append((tree, old, out))
    shoot(path, 12)
    for tree, old, out in swapped:
        tree.links.new(old, out.inputs[0])
