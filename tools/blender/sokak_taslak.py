# NN-SIM · Gerçekçi görünüm taslağı (Blender 5.x, internetten hiçbir şey indirmeden)
#
# Okul caddesi: asfalt, şerit çizgileri, yaya geçidi, bordürlü kaldırım, binalar, ağaçlar, sokak
# lambaları, kaldırımda bekleyen çocuklar ve sedan araba. Bütün malzemeler prosedürel (gürültü,
# tuğla ve Voronoi dokuları). İki görüntü üretir: takip kamerası (oyundaki gibi) ve arabanın
# yakın çekimi. Arabayı ayrıca glTF olarak dışa aktarır.
#
# Çalıştırma:
#   /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/sokak_taslak.py -- <çıktı klasörü>

import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp/nnsim_taslak"
os.makedirs(OUT, exist_ok=True)

# ------------------------------------------------------------------ sahne
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 1600
scene.render.resolution_y = 900
scene.render.film_transparent = False
for vt in ("AgX", "Filmic", "Standard"):
    try:
        scene.view_settings.view_transform = vt
        break
    except TypeError:
        continue
for look in ("AgX - Punchy", "AgX - Medium High Contrast"):
    try:
        scene.view_settings.look = look
        break
    except TypeError:
        continue
scene.view_settings.exposure = -0.25
ee = scene.eevee
for attr, val in (("taa_render_samples", 64), ("use_shadows", True), ("use_raytracing", True),
                  ("shadow_ray_count", 2), ("shadow_step_count", 8)):
    if hasattr(ee, attr):
        setattr(ee, attr, val)


def mat(name, color, rough=0.5, metal=0.0, coat=0.0, emit=None, emit_strength=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    if emit is not None:
        b.inputs["Emission Color"].default_value = (*emit, 1.0)
        b.inputs["Emission Strength"].default_value = emit_strength
    return m


def noise_mat(name, c1, c2, scale, rough, bump=0.3, detail=8.0, voronoi=False):
    """İki renk arasında gürültüyle değişen, kabartmalı (bump) malzeme: asfalt, beton, çim"""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = scale
    n.inputs["Detail"].default_value = detail
    nt.links.new(tc.outputs["Object"], n.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*c1, 1)
    ramp.color_ramp.elements[1].color = (*c2, 1)
    nt.links.new(n.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    bm = nt.nodes.new("ShaderNodeBump")
    bm.inputs["Strength"].default_value = bump
    src = n.outputs["Fac"]
    if voronoi:
        v = nt.nodes.new("ShaderNodeTexVoronoi")
        v.inputs["Scale"].default_value = scale * 6
        nt.links.new(tc.outputs["Object"], v.inputs["Vector"])
        src = v.outputs["Distance"]
    nt.links.new(src, bm.inputs["Height"])
    nt.links.new(bm.outputs["Normal"], b.inputs["Normal"])
    return m


def facade_mat(name, wall, glass, rows, cols, lit=0.0):
    """Bina cephesi: tuğla dokusuyla pencere ızgarası (tuğla = pencere, harç = duvar)"""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    br = nt.nodes.new("ShaderNodeTexBrick")
    br.offset = 0.0
    br.inputs["Scale"].default_value = 1.0
    br.inputs["Mortar Size"].default_value = 0.28
    br.inputs["Brick Width"].default_value = 1.0
    br.inputs["Row Height"].default_value = 1.0
    br.inputs["Color1"].default_value = (*glass, 1)
    br.inputs["Color2"].default_value = (*glass, 1)
    br.inputs["Mortar"].default_value = (*wall, 1)
    nt.links.new(tc.outputs["UV"], br.inputs["Vector"])
    nt.links.new(br.outputs["Color"], b.inputs["Base Color"])
    # Camlar parlak, duvar mat
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    nt.links.new(br.outputs["Fac"], inv.inputs[1])
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["To Min"].default_value = 0.85
    mr.inputs["To Max"].default_value = 0.08
    nt.links.new(inv.outputs[0], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], b.inputs["Roughness"])
    if lit > 0:
        nt.links.new(inv.outputs[0], b.inputs["Emission Strength"])
        b.inputs["Emission Color"].default_value = (1.0, 0.8, 0.5, 1)
    return m


def building(name, size, loc, m):
    """Kutu bina; her yüzün UV'si metre/3 ölçekli: tuğla dokusu 3 m'de bir pencere ve kat çizer"""
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    bmesh.ops.create_cube(bm_, size=1.0)
    bmesh.ops.scale(bm_, vec=Vector(size), verts=bm_.verts)
    uv = bm_.loops.layers.uv.new("UVMap")
    hz = size[2] / 2
    for f in bm_.faces:
        n = f.normal
        for lp in f.loops:
            co = lp.vert.co
            if abs(n.z) > 0.5:
                lp[uv].uv = (co.x / 3.0, co.y / 3.0)
            elif abs(n.x) > 0.5:
                lp[uv].uv = (co.y / 3.0, (co.z + hz) / 3.0)
            else:
                lp[uv].uv = (co.x / 3.0, (co.z + hz) / 3.0)
    bm_.to_mesh(me)
    bm_.free()
    return obj(name, me, [m], loc)


def obj(name, mesh, mats=(), loc=(0, 0, 0), rot=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, mesh)
    for mt in mats:
        o.data.materials.append(mt)
    o.location = loc
    o.rotation_euler = rot
    if parent is not None:
        o.parent = parent
    bpy.context.collection.objects.link(o)
    return o


def box(name, size, loc, m, rot=(0, 0, 0), bevel=0.0, parent=None):
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    bmesh.ops.create_cube(bm_, size=1.0)
    bmesh.ops.scale(bm_, vec=Vector(size), verts=bm_.verts)
    bm_.to_mesh(me)
    bm_.free()
    o = obj(name, me, [m], loc, rot, parent)
    if bevel > 0:
        md = o.modifiers.new("bevel", "BEVEL")
        md.width = bevel
        md.segments = 3
    return o


def cyl(name, r, depth, loc, m, rot=(0, 0, 0), verts=32, parent=None, r2=None):
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    bmesh.ops.create_cone(bm_, cap_ends=True, segments=verts, radius1=r, radius2=r if r2 is None else r2, depth=depth)
    bm_.to_mesh(me)
    bm_.free()
    return obj(name, me, [m], loc, rot, parent)


def sphere(name, r, loc, m, scale=(1, 1, 1), parent=None, sub=3):
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    bmesh.ops.create_icosphere(bm_, subdivisions=sub, radius=r)
    bm_.to_mesh(me)
    bm_.free()
    o = obj(name, me, [m], loc, (0, 0, 0), parent)
    o.scale = scale
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def extrude_profile(name, pts, half_w, mats, face_mat=None):
    """Yan profili (x, z) y yönünde ±half_w(z) kalınlığa çeker (half_w sayı ya da z'ye bağlı işlev);
    face_mat(normal) yüzey malzemesi seçer"""
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    hw = half_w if callable(half_w) else (lambda z: half_w)
    left = [bm_.verts.new((x, -hw(z), z)) for x, z in pts]
    right = [bm_.verts.new((x, hw(z), z)) for x, z in pts]
    n = len(pts)
    bm_.faces.new(left[::-1])
    bm_.faces.new(right)
    for i in range(n):
        j = (i + 1) % n
        bm_.faces.new((left[i], left[j], right[j], right[i]))
    bmesh.ops.recalc_face_normals(bm_, faces=bm_.faces)
    if face_mat is not None:
        for f in bm_.faces:
            f.material_index = face_mat(f.normal)
    bm_.to_mesh(me)
    bm_.free()
    return obj(name, me, mats)


# ------------------------------------------------------------------ araba
def make_car(name, paint_color, loc, yaw=0.0):
    paint = mat(name + "_boya", paint_color, rough=0.28, metal=0.55, coat=1.0)
    glass = mat(name + "_cam", (0.02, 0.03, 0.04), rough=0.03, metal=0.0, coat=0.0)
    rubber = mat(name + "_lastik", (0.02, 0.02, 0.02), rough=0.9)
    rim = mat(name + "_jant", (0.75, 0.76, 0.78), rough=0.22, metal=1.0)
    trim = mat(name + "_kaplama", (0.03, 0.03, 0.035), rough=0.55)
    head = mat(name + "_far", (0.9, 0.9, 0.85), rough=0.1, emit=(1.0, 0.95, 0.8), emit_strength=6.0)
    tail = mat(name + "_stop", (0.5, 0.02, 0.02), rough=0.2, emit=(1.0, 0.05, 0.03), emit_strength=3.0)
    plate = mat(name + "_plaka", (0.92, 0.92, 0.9), rough=0.4)

    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)

    # Alt gövde (yan profil, uzunluk +X); tekerlek davlumbazları boolean ile oyulur
    body_pts = [(-2.12, 0.30), (2.12, 0.30), (2.20, 0.50), (2.13, 0.72), (1.30, 0.90),
                (-1.62, 0.96), (-2.14, 0.93), (-2.22, 0.62)]
    body = extrude_profile(name + "_govde", body_pts, lambda z: 0.84 + 0.06 * min(1.0, (z - 0.30) / 0.35), [paint])
    body.parent = root
    for sx in (-1.38, 1.38):
        cut = cyl(name + "_kesik", 0.40, 2.4, (sx, 0, 0.34), paint, rot=(math.pi / 2, 0, 0), verts=40)
        md = body.modifiers.new("davlumbaz", "BOOLEAN")
        md.operation = "DIFFERENCE"
        md.object = cut
        md.solver = "EXACT"
        cut.hide_render = True
        cut.hide_viewport = True
    bv = body.modifiers.new("bevel", "BEVEL")
    bv.width = 0.09
    bv.segments = 6
    bv.limit_method = "ANGLE"
    bv.harden_normals = True
    for p_ in body.data.polygons:
        p_.use_smooth = True

    # Kabin: yanlar ve camlar koyu cam, tavan boya
    cab_pts = [(1.30, 0.90), (0.42, 1.40), (-0.82, 1.43), (-1.62, 0.96)]
    cab = extrude_profile(name + "_kabin", cab_pts, lambda z: 0.80 - 0.26 * max(0.0, (z - 0.90) / 0.53), [glass, paint],
                          face_mat=lambda nrm: 1 if nrm.z > 0.93 else 0)
    cab.parent = root
    cbv = cab.modifiers.new("bevel", "BEVEL")
    cbv.width = 0.05
    cbv.segments = 3
    cbv.limit_method = "ANGLE"
    # Bel çizgisi (kapı hattı)
    for sy in (-0.902, 0.902):
        box(name + "_kapi_cizgisi", (3.2, 0.01, 0.015), (0.0, sy, 0.68), trim, parent=root)

    # Tekerlekler: lastik, jant, göbek
    for sx in (-1.38, 1.38):
        for sy in (-0.80, 0.80):
            cyl(name + "_lastik", 0.335, 0.23, (sx, sy, 0.335), rubber, rot=(math.pi / 2, 0, 0), verts=40, parent=root)
            off = 0.118 if sy > 0 else -0.118
            cyl(name + "_jant", 0.22, 0.02, (sx, sy + off, 0.335), rim, rot=(math.pi / 2, 0, 0), verts=40, parent=root)
            for k in range(5):
                a = k * 2 * math.pi / 5
                box(name + "_kol", (0.05, 0.02, 0.40), (sx, sy + off * 1.02, 0.335), rim, rot=(0, a, 0), parent=root)

    # Farlar, stop lambaları, ızgara, plakalar, aynalar
    for sy in (-0.62, 0.62):
        box(name + "_far", (0.06, 0.34, 0.11), (2.15, sy, 0.66), head, rot=(0, -0.25, 0), bevel=0.02, parent=root)
        box(name + "_stop", (0.05, 0.36, 0.12), (-2.19, sy, 0.80), tail, bevel=0.015, parent=root)
        box(name + "_ayna", (0.16, 0.12, 0.09), (1.05, sy * 1.53, 0.98), paint, bevel=0.025, parent=root)
    box(name + "_izgara", (0.04, 0.80, 0.16), (2.19, 0, 0.50), trim, bevel=0.01, parent=root)
    box(name + "_plaka_on", (0.02, 0.52, 0.12), (2.215, 0, 0.36), plate, parent=root)
    box(name + "_plaka_arka", (0.02, 0.52, 0.12), (-2.235, 0, 0.55), plate, parent=root)
    box(name + "_tampon_alt", (4.30, 1.70, 0.10), (0, 0, 0.30), trim, bevel=0.03, parent=root)

    root.location = loc
    root.rotation_euler = (0, 0, yaw)
    return root


# ------------------------------------------------------------------ cadde
asphalt = noise_mat("asfalt", (0.05, 0.05, 0.05), (0.13, 0.125, 0.12), 9.0, 0.9, bump=0.25, voronoi=True)
paint_white = mat("cizgi", (0.85, 0.85, 0.82), rough=0.55)
concrete = noise_mat("beton", (0.42, 0.42, 0.40), (0.58, 0.57, 0.55), 6.0, 0.8, bump=0.15)
curb_m = noise_mat("bordur", (0.55, 0.55, 0.53), (0.70, 0.70, 0.68), 4.0, 0.7, bump=0.1)
grass = noise_mat("cim", (0.10, 0.20, 0.05), (0.22, 0.33, 0.10), 3.0, 0.9, bump=0.4)
bark = mat("kabuk", (0.16, 0.10, 0.06), rough=0.9)
leaves = noise_mat("yaprak", (0.06, 0.16, 0.04), (0.16, 0.30, 0.08), 2.5, 0.75, bump=0.6)
lamp_m = mat("direk", (0.12, 0.13, 0.14), rough=0.4, metal=0.8)
lamp_glow = mat("lamba", (1, 1, 1), emit=(1.0, 0.9, 0.7), emit_strength=2.0)
sign_blue = mat("tabela", (0.05, 0.25, 0.75), rough=0.3)

L = 160.0          # cadde uzunluğu
ROAD = 5.0         # yol yarı genişliği (oyundaki gibi 10 m)
WALK = 3.0         # kaldırım genişliği
CW = 32.0          # yaya geçidinin konumu

box("asfalt", (L, ROAD * 2, 0.02), (L / 2 - 20, 0, -0.01), asphalt)
box("cim", (L, 80, 0.02), (L / 2 - 20, 0, -0.06), grass)
# Şerit çizgileri: kenar çizgileri ve kesikli orta çizgi
for sy in (-ROAD + 0.35, ROAD - 0.35):
    box("kenar_cizgi", (L, 0.15, 0.005), (L / 2 - 20, sy, 0.003), paint_white)
x = -20.0
while x < L - 20:
    if abs(x - CW) > 6:
        box("orta_cizgi", (3.0, 0.15, 0.005), (x + 1.5, 0, 0.003), paint_white)
    x += 9.0
# Yaya geçidi (zebra)
for k in range(9):
    y = -ROAD + 0.9 + k * 1.05
    box("zebra", (3.2, 0.55, 0.006), (CW, y, 0.004), paint_white)
# Kaldırımlar, bordürler
for side in (-1, 1):
    box("kaldirim", (L, WALK, 0.15), (L / 2 - 20, side * (ROAD + WALK / 2 + 0.15), 0.075), concrete)
    box("bordur", (L, 0.3, 0.18), (L / 2 - 20, side * (ROAD + 0.15), 0.09), curb_m, bevel=0.03)
# Binalar
import random
random.seed(7)
walls = [(0.55, 0.50, 0.45), (0.62, 0.58, 0.52), (0.45, 0.30, 0.25), (0.70, 0.68, 0.64), (0.35, 0.38, 0.42)]
for side in (-1, 1):
    x = -18.0
    while x < L - 25:
        w = random.uniform(10, 18)
        h = random.choice([9.0, 12.0, 15.0, 18.0, 24.0])
        d = random.uniform(10, 14)
        floors = int(h / 3)
        f = facade_mat("cephe", random.choice(walls), (0.08, 0.10, 0.13), floors, max(3, int(w / 3)))
        yb = side * (ROAD + WALK + 0.3 + d / 2 + random.uniform(0.5, 2.5))
        b = building("bina", (w, d, h), (x + w / 2, yb, h / 2), f)
        # Kutunun UV'si her yüzü 0–1 kaplar: pencere ızgarası her cephede kat sayısı kadar
        box("cati", (w + 0.3, d + 0.3, 0.3), (x + w / 2, yb, h + 0.15), concrete)
        x += w + random.uniform(0.5, 3.0)
# Ağaçlar ve sokak lambaları
for side in (-1, 1):
    for k in range(10):
        tx = -12 + k * 16 + (4 if side > 0 else 0)
        if abs(tx - CW) < 5:
            continue
        ty = side * (ROAD + WALK - 0.6)
        cyl("govde", 0.14, 3.2, (tx, ty, 1.75), bark, r2=0.10)
        for j in range(4):
            sphere("tac", random.uniform(1.0, 1.5), (tx + random.uniform(-0.6, 0.6), ty + random.uniform(-0.6, 0.6), 3.6 + random.uniform(0, 1.2)), leaves, sub=2)
    for k in range(6):
        lx = -4 + k * 28
        ly = side * (ROAD + 0.7)
        cyl("lamba_direk", 0.07, 7.5, (lx, ly, 3.9), lamp_m, verts=16)
        box("lamba_kol", (0.08, 1.6, 0.08), (lx, ly - side * 0.75, 7.6), lamp_m)
        box("lamba_ust", (0.6, 0.35, 0.15), (lx, ly - side * 1.5, 7.55), lamp_glow, bevel=0.03)
# Yaya geçidi tabelaları
for side in (-1, 1):
    cyl("tabela_direk", 0.04, 2.6, (CW - 2.2, side * (ROAD + 0.8), 1.45), lamp_m, verts=12)
    box("tabela", (0.05, 0.6, 0.6), (CW - 2.2, side * (ROAD + 0.8), 2.75), sign_blue, bevel=0.02)


# ------------------------------------------------------------------ çocuklar
def child(name, loc, shirt, height=1.3, yaw=0.0):
    skin = mat(name + "_ten", (0.78, 0.58, 0.45), rough=0.6)
    pants = mat(name + "_pantolon", (0.12, 0.14, 0.25), rough=0.85)
    top = mat(name + "_tisort", shirt, rough=0.85)
    hair = mat(name + "_sac", (0.08, 0.05, 0.03), rough=0.7)
    r = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(r)
    s = height / 1.3
    for sy in (-0.09, 0.09):
        cyl(name + "_bacak", 0.065 * s, 0.62 * s, (0, sy * s, 0.31 * s), pants, verts=16, parent=r)
        cyl(name + "_kol", 0.045 * s, 0.48 * s, (0, sy * 2.6 * s, 0.82 * s), top, verts=12, parent=r)
    sph = sphere(name + "_govde", 0.17 * s, (0, 0, 0.84 * s), top, scale=(0.8, 1.2, 1.55), parent=r)
    sphere(name + "_bas", 0.12 * s, (0, 0, 1.18 * s), skin, parent=r)
    sphere(name + "_sac", 0.125 * s, (-0.01 * s, 0, 1.22 * s), hair, scale=(1, 1, 0.8), parent=r)
    sphere(name + "_canta", 0.12 * s, (-0.14 * s, 0, 0.9 * s), mat(name + "_c", (0.8, 0.2, 0.2), rough=0.6), scale=(0.6, 1.0, 1.3), parent=r)
    r.location = loc
    r.rotation_euler = (0, 0, yaw)
    return r


for k, (dx, col, hgt) in enumerate(((-0.9, (0.9, 0.75, 0.1), 1.25), (0.0, (0.2, 0.55, 0.9), 1.35), (0.9, (0.85, 0.3, 0.55), 1.2))):
    child("cocuk%d" % k, (CW + dx, ROAD + 0.75, 0.15), col, hgt, yaw=-math.pi / 2)

# ------------------------------------------------------------------ arabalar
car = make_car("araba", (0.95, 0.42, 0.08), (CW - 17.0, -2.4, 0.0))
make_car("park", (0.20, 0.27, 0.36), (CW + 22.0, ROAD - 1.25, 0.0), yaw=math.pi)

# ------------------------------------------------------------------ ışık ve gökyüzü
world = bpy.data.worlds.new("dunya")
scene.world = world
world.use_nodes = True
wn = world.node_tree
sky = wn.nodes.new("ShaderNodeTexSky")
for st in ("MULTIPLE_SCATTERING", "HOSEK_WILKIE", "PREETHAM"):
    try:
        sky.sky_type = st
        break
    except TypeError:
        continue
sun_el = math.radians(38.0)
sun_az = math.radians(215.0)
if hasattr(sky, "sun_elevation"):
    sky.sun_elevation = sun_el
    sky.sun_rotation = sun_az
bg = wn.nodes["Background"]
bg.inputs["Strength"].default_value = 0.22
wn.links.new(sky.outputs["Color"], bg.inputs["Color"])
sun_data = bpy.data.lights.new("gunes", "SUN")
sun_data.energy = 4.5
sun_data.angle = math.radians(1.5)
sun = bpy.data.objects.new("gunes", sun_data)
sun.rotation_euler = (math.pi / 2 - sun_el, 0, sun_az + math.pi / 2)
bpy.context.collection.objects.link(sun)


def camera(name, loc, look, lens=32):
    cd = bpy.data.cameras.new(name)
    cd.lens = lens
    c = bpy.data.objects.new(name, cd)
    c.location = loc
    d = Vector(look) - Vector(loc)
    c.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(c)
    return c


# 1) Takip kamerası (oyundaki gibi arabanın arkasından)
cl = car.location
scene.camera = camera("takip", (cl.x - 9.0, cl.y - 0.6, 3.6), (cl.x + 14.0, cl.y + 1.2, 1.0), lens=30)
scene.render.filepath = os.path.join(OUT, "taslak_takip.png")
bpy.ops.render.render(write_still=True)
# 2) Arabanın yakın çekimi (önden 3/4)
scene.camera = camera("yakin", (cl.x + 6.2, cl.y - 4.8, 1.7), (cl.x, cl.y, 0.75), lens=40)
scene.render.filepath = os.path.join(OUT, "taslak_araba.png")
bpy.ops.render.render(write_still=True)
# 3) Yukarıdan genel bakış
scene.camera = camera("genel", (CW - 34, -3, 30), (CW + 6, 0, 0), lens=26)
scene.render.filepath = os.path.join(OUT, "taslak_genel.png")
bpy.ops.render.render(write_still=True)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "sokak_taslak.blend"))
print("TASLAK HAZIR:", OUT)
