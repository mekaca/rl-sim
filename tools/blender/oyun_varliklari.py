# NN-SIM · Oyunun 3D modelleri (Blender 5.x, internetten hiçbir şey indirmeden)
#
# Üretilenler (glTF ikili, metre, +Y yukarı, araba boyu +X yönünde, taban y = 0):
#   sedan_lod0.glb  izlenen araba ve park etmiş araçlar (ayrıntılı)
#   sedan_lod1.glb  popülasyon (100–200 araba, hafif)
#   cocuk.glb       yaya (çocuk; yetişkin için oyunda büyütülür)
#   agac.glb        ağaç
#   lamba.glb       sokak lambası (ışık kafası +X yönünde, direk dibi orijinde)
#   sedan_lod0_govde.glb, sedan_lod1_govde.glb  tekersiz gövde (tekerler oyunda döner)
#   teker_lod0.glb, teker_lod1.glb  tek teker: merkez orijinde, aks Z yönünde, iki yüzünde jant
#                   (oyunda teker merkezleri: x ±1,38, y 0,335, z ±0,80)
#   cocuk_govde.glb gövde, baş, saç, çanta (bacak ve kollar ayrı, oyunda sallanır)
#   cocuk_bacak.glb bir bacak ve ayakkabı; orijin kalça ekleminde (y 0,62), bacak aşağı doğru
#   cocuk_kol.glb   bir kol ve el; orijin omuz ekleminde (y 1,06), kol aşağı doğru
#
# Her model tek bir nesnede birleştirilir; yüzeyler malzeme adlarıyla ayrılır, oyun boyayı ve
# tişört rengini bu adlarla değiştirir: araba "boya", "cam", "lastik", "jant", "kaplama", "far",
# "stop", "plaka"; çocuk "ten", "sac", "tisort", "pantolon", "canta"; ağaç "kabuk", "yaprak";
# lamba "direk", "lamba".
#
# Çalıştırma:
#   /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/oyun_varliklari.py -- shell/assets/modeller

import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp/nnsim_modeller"
os.makedirs(OUT, exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, rough=0.5, metal=0.0, coat=0.0, emit=None, emit_strength=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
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


def obj(name, mesh, mats=(), loc=(0, 0, 0), rot=(0, 0, 0)):
    o = bpy.data.objects.new(name, mesh)
    for mt in mats:
        o.data.materials.append(mt)
    o.location = loc
    o.rotation_euler = rot
    bpy.context.collection.objects.link(o)
    return o


def box(name, size, loc, m, rot=(0, 0, 0), bevel=0.0, segments=3):
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    bmesh.ops.create_cube(bm_, size=1.0)
    bmesh.ops.scale(bm_, vec=Vector(size), verts=bm_.verts)
    bm_.to_mesh(me)
    bm_.free()
    o = obj(name, me, [m], loc, rot)
    if bevel > 0:
        md = o.modifiers.new("bevel", "BEVEL")
        md.width = bevel
        md.segments = segments
    return o


def cyl(name, r, depth, loc, m, rot=(0, 0, 0), verts=32, r2=None, smooth=False):
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    bmesh.ops.create_cone(bm_, cap_ends=True, segments=verts, radius1=r, radius2=r if r2 is None else r2, depth=depth)
    bm_.to_mesh(me)
    bm_.free()
    o = obj(name, me, [m], loc, rot)
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = abs(p.normal.z) < 0.9
    return o


def sphere(name, r, loc, m, scale=(1, 1, 1), sub=2):
    me = bpy.data.meshes.new(name)
    bm_ = bmesh.new()
    bmesh.ops.create_icosphere(bm_, subdivisions=sub, radius=r)
    bm_.to_mesh(me)
    bm_.free()
    o = obj(name, me, [m], loc)
    o.scale = scale
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def extrude_profile(name, pts, half_w, mats, face_mat=None):
    """Yan profili (x, z) y yönünde ±half_w(z) kalınlığa çeker"""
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


def bake(name, parts):
    """Parçaları (değiştiricileri uygulanmış hâlleriyle) tek nesnede birleştirir; malzemeler korunur"""
    dg = bpy.context.evaluated_depsgraph_get()
    out = bmesh.new()
    mats = []
    for o in parts:
        if o.hide_render:
            continue
        ev = o.evaluated_get(dg)
        # Değiştiricileri uygulanmış bağımsız bir kopya (değerlendirilmiş ağı yerinde değiştirmek
        # Blender'ı dışa aktarmada çökertiyordu)
        me = bpy.data.meshes.new_from_object(ev)
        me.transform(o.matrix_world)
        remap = []
        for m in me.materials:
            if m not in mats:
                mats.append(m)
            remap.append(mats.index(m))
        tmp = bmesh.new()
        tmp.from_mesh(me)
        for f in tmp.faces:
            f.material_index = remap[f.material_index] if remap else 0
        # Normal yumuşatması nesnedeki gibi kalsın
        tmp_me = bpy.data.meshes.new("gecici")
        tmp.to_mesh(tmp_me)
        out.from_mesh(tmp_me)
        bpy.data.meshes.remove(tmp_me)
        tmp.free()
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name)
    out.to_mesh(me)
    out.free()
    for m in mats:
        me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    # Parçalar silinmez, gizlenir: silmek, onlara bağlı değiştiricileri (boolean) bozup dışa
    # aktarmada Blender'ı çökertiyordu. Dışa aktarma yalnızca seçili nesneyi yazar.
    for p in parts:
        p.hide_render = True
        p.hide_viewport = True
    return o


def export(o, filename):
    for x in bpy.context.scene.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    path = os.path.join(OUT, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_texcoords=True, export_normals=True)
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("DIŞA AKTARILDI %-16s %6d üçgen  %s" % (filename, tris, path))


# ------------------------------------------------------------------ araba
def make_sedan(detail, wheels=True):
    """detail 0: ayrıntılı, 1: hafif; wheels=False: tekersiz gövde"""
    seg = 6 if detail == 0 else 2
    wv = 32 if detail == 0 else 12
    paint = mat("boya", (0.95, 0.45, 0.10), rough=0.3, metal=0.5, coat=1.0)
    glass = mat("cam", (0.02, 0.03, 0.04), rough=0.04)
    rubber = mat("lastik", (0.025, 0.025, 0.025), rough=0.9)
    rim = mat("jant", (0.72, 0.73, 0.75), rough=0.25, metal=1.0)
    trim = mat("kaplama", (0.035, 0.035, 0.04), rough=0.55)
    head = mat("far", (0.9, 0.9, 0.85), rough=0.1, emit=(1.0, 0.95, 0.85), emit_strength=2.0)
    tail = mat("stop", (0.45, 0.02, 0.02), rough=0.2, emit=(1.0, 0.06, 0.04), emit_strength=1.0)
    plate = mat("plaka", (0.92, 0.92, 0.9), rough=0.4)
    parts = []
    body_pts = [(-2.12, 0.30), (2.12, 0.30), (2.20, 0.50), (2.13, 0.72), (1.30, 0.90),
                (-1.62, 0.96), (-2.14, 0.93), (-2.22, 0.62)]
    body = extrude_profile("govde", body_pts, lambda z: 0.84 + 0.06 * min(1.0, (z - 0.30) / 0.35), [paint])
    cuts = []
    for sx in (-1.38, 1.38):
        cut = cyl("kesik", 0.40, 2.4, (sx, 0, 0.34), paint, rot=(math.pi / 2, 0, 0), verts=wv + 8)
        md = body.modifiers.new("davlumbaz", "BOOLEAN")
        md.operation = "DIFFERENCE"
        md.object = cut
        md.solver = "EXACT"
        cut.hide_render = True
        cuts.append(cut)
    bv = body.modifiers.new("bevel", "BEVEL")
    bv.width = 0.09
    bv.segments = seg
    bv.limit_method = "ANGLE"
    bv.harden_normals = True
    for p_ in body.data.polygons:
        p_.use_smooth = True
    parts.append(body)
    cab_pts = [(1.30, 0.90), (0.42, 1.40), (-0.82, 1.43), (-1.62, 0.96)]
    cab = extrude_profile("kabin", cab_pts, lambda z: 0.80 - 0.26 * max(0.0, (z - 0.90) / 0.53), [glass, paint],
                          face_mat=lambda nrm: 1 if nrm.z > 0.93 else 0)
    cbv = cab.modifiers.new("bevel", "BEVEL")
    cbv.width = 0.05
    cbv.segments = max(2, seg // 2)
    cbv.limit_method = "ANGLE"
    parts.append(cab)
    if detail == 0:
        for sy in (-0.902, 0.902):
            parts.append(box("kapi", (3.2, 0.01, 0.015), (0.0, sy, 0.68), trim))
    for sx in (-1.38, 1.38):
        for sy in (-0.80, 0.80):
            if not wheels:
                continue
            parts.append(cyl("lastik", 0.335, 0.23, (sx, sy, 0.335), rubber, rot=(math.pi / 2, 0, 0), verts=wv, smooth=True))
            off = 0.118 if sy > 0 else -0.118
            parts.append(cyl("jant", 0.22, 0.02, (sx, sy + off, 0.335), rim, rot=(math.pi / 2, 0, 0), verts=wv))
            if detail == 0:
                for k in range(5):
                    a = k * 2 * math.pi / 5
                    parts.append(box("kol", (0.05, 0.02, 0.40), (sx, sy + off * 1.02, 0.335), rim, rot=(0, a, 0)))
    for sy in (-0.62, 0.62):
        parts.append(box("far", (0.06, 0.34, 0.11), (2.15, sy, 0.66), head, rot=(0, -0.25, 0), bevel=0.02 if detail == 0 else 0))
        parts.append(box("stop", (0.05, 0.36, 0.12), (-2.19, sy, 0.80), tail, bevel=0.015 if detail == 0 else 0))
        parts.append(box("ayna", (0.16, 0.12, 0.09), (1.05, sy * 1.53, 0.98), paint, bevel=0.025 if detail == 0 else 0))
    parts.append(box("izgara", (0.04, 0.80, 0.16), (2.19, 0, 0.50), trim))
    parts.append(box("plaka_on", (0.02, 0.52, 0.12), (2.215, 0, 0.36), plate))
    parts.append(box("plaka_arka", (0.02, 0.52, 0.12), (-2.235, 0, 0.55), plate))
    parts.append(box("tampon", (4.30, 1.70, 0.10), (0, 0, 0.30), trim, bevel=0.03 if detail == 0 else 0))
    return bake("sedan", parts)


def make_wheel(detail):
    """Tek teker: lastik ve iki yüzünde jant (her iki yandaki tekerde de jant dışta görünsün)"""
    wv = 32 if detail == 0 else 12
    rubber = mat("lastik", (0.025, 0.025, 0.025), rough=0.9)
    rim = mat("jant", (0.80, 0.81, 0.83), rough=0.2, metal=1.0)
    dark = mat("jant_ici", (0.06, 0.06, 0.065), rough=0.6, metal=0.3)
    parts = [cyl("lastik", 0.335, 0.23, (0, 0, 0), rubber, rot=(math.pi / 2, 0, 0), verts=wv, smooth=True)]
    # Jantın içi koyu, kolları ve göbeği parlak: teker dönerken kollar seçilsin
    for off in (-0.118, 0.118):
        sgn = 1.0 if off > 0 else -1.0
        parts.append(cyl("jant_ici", 0.22, 0.02, (0, off, 0), dark, rot=(math.pi / 2, 0, 0), verts=wv))
        parts.append(cyl("jant_kenar", 0.225, 0.03, (0, off + sgn * 0.004, 0), rim, rot=(math.pi / 2, 0, 0), verts=wv, r2=0.205))
        parts.append(cyl("gobek", 0.055, 0.03, (0, off + sgn * 0.016, 0), rim, rot=(math.pi / 2, 0, 0), verts=12))
        n_spokes = 5 if detail == 0 else 4
        for k in range(n_spokes):
            a = k * 2 * math.pi / n_spokes
            parts.append(box("kol", (0.06, 0.02, 0.21), (0.105 * math.sin(a), off + sgn * 0.012, 0.105 * math.cos(a)), rim, rot=(0, a, 0)))
    return bake("teker", parts)


def make_child_body():
    skin = mat("ten", (0.78, 0.58, 0.45), rough=0.6)
    top = mat("tisort", (0.9, 0.9, 0.9), rough=0.85)
    hair = mat("sac", (0.08, 0.05, 0.03), rough=0.7)
    bag = mat("canta", (0.75, 0.2, 0.2), rough=0.6)
    parts = [
        sphere("govde", 0.17, (0, 0, 0.84), top, scale=(0.8, 1.2, 1.55)),
        cyl("kalca", 0.10, 0.14, (0, 0, 0.62), mat("pantolon", (0.12, 0.14, 0.25), rough=0.85), verts=12),
        cyl("boyun", 0.045, 0.1, (0, 0, 1.06), skin, verts=10),
        sphere("bas", 0.12, (0, 0, 1.18), skin),
        sphere("sac", 0.125, (-0.01, 0, 1.22), hair, scale=(1, 1, 0.8)),
        sphere("canta", 0.12, (-0.14, 0, 0.9), bag, scale=(0.6, 1.0, 1.3), sub=1),
    ]
    return bake("cocuk_govde", parts)


def make_child_leg():
    pants = mat("pantolon", (0.12, 0.14, 0.25), rough=0.85)
    return bake("cocuk_bacak", [
        cyl("bacak", 0.065, 0.62, (0, 0, -0.31), pants, verts=12, smooth=True),
        sphere("ayakkabi", 0.07, (0.03, 0, -0.58), pants, scale=(1.5, 1.0, 0.6), sub=1),
    ])


def make_child_arm():
    skin = mat("ten", (0.78, 0.58, 0.45), rough=0.6)
    top = mat("tisort", (0.9, 0.9, 0.9), rough=0.85)
    return bake("cocuk_kol", [
        cyl("kol", 0.045, 0.48, (0, 0, -0.24), top, verts=10, smooth=True),
        sphere("el", 0.045, (0, 0, -0.50), skin, sub=1),
    ])


# ------------------------------------------------------------------ çocuk (yaklaşık 1,3 m)
def make_child():
    skin = mat("ten", (0.78, 0.58, 0.45), rough=0.6)
    pants = mat("pantolon", (0.12, 0.14, 0.25), rough=0.85)
    top = mat("tisort", (0.9, 0.9, 0.9), rough=0.85)
    hair = mat("sac", (0.08, 0.05, 0.03), rough=0.7)
    bag = mat("canta", (0.75, 0.2, 0.2), rough=0.6)
    parts = []
    for sy in (-0.09, 0.09):
        parts.append(cyl("bacak", 0.065, 0.62, (0, sy, 0.31), pants, verts=12, smooth=True))
        parts.append(sphere("ayakkabi", 0.07, (0.03, sy, 0.04), pants, scale=(1.5, 1.0, 0.6), sub=1))
        parts.append(cyl("kol", 0.045, 0.48, (0, sy * 2.6, 0.82), top, verts=10, smooth=True))
        parts.append(sphere("el", 0.045, (0, sy * 2.6, 0.56), skin, sub=1))
    parts.append(sphere("govde", 0.17, (0, 0, 0.84), top, scale=(0.8, 1.2, 1.55)))
    parts.append(cyl("boyun", 0.045, 0.1, (0, 0, 1.06), skin, verts=10))
    parts.append(sphere("bas", 0.12, (0, 0, 1.18), skin))
    parts.append(sphere("sac", 0.125, (-0.01, 0, 1.22), hair, scale=(1, 1, 0.8)))
    parts.append(sphere("canta", 0.12, (-0.14, 0, 0.9), bag, scale=(0.6, 1.0, 1.3), sub=1))
    return bake("cocuk", parts)


# ------------------------------------------------------------------ ağaç
def make_tree():
    bark = mat("kabuk", (0.20, 0.13, 0.08), rough=0.9)
    leaves = mat("yaprak", (0.16, 0.32, 0.10), rough=0.8)
    random.seed(11)
    parts = [cyl("govde", 0.16, 3.4, (0, 0, 1.7), bark, verts=10, r2=0.10, smooth=True)]
    tex = bpy.data.textures.new("tac_gurultu", "CLOUDS")
    tex.noise_scale = 0.6
    for j in range(5):
        r = random.uniform(1.0, 1.45)
        s = sphere("tac", r, (random.uniform(-0.6, 0.6), random.uniform(-0.6, 0.6), 3.6 + random.uniform(0, 1.3)), leaves, sub=3)
        d = s.modifiers.new("dalgalanma", "DISPLACE")
        d.texture = tex
        d.strength = 0.35
        parts.append(s)
    for k in range(3):
        a = k * 2.1
        parts.append(cyl("dal", 0.05, 1.2, (0.35 * math.cos(a), 0.35 * math.sin(a), 3.2), bark, rot=(0.6 * math.sin(a), 0.6 * math.cos(a), 0), verts=6))
    return bake("agac", parts)


# ------------------------------------------------------------------ sokak lambası
def make_lamp():
    pole = mat("direk", (0.13, 0.14, 0.15), rough=0.4, metal=0.8)
    glow = mat("lamba", (1, 1, 1), emit=(1.0, 0.86, 0.62), emit_strength=3.0)
    parts = [
        cyl("direk", 0.075, 7.6, (0, 0, 3.8), pole, verts=12, r2=0.06, smooth=True),
        cyl("taban", 0.14, 0.4, (0, 0, 0.2), pole, verts=12),
        box("kol", (1.6, 0.08, 0.08), (0.75, 0, 7.55), pole),
        box("kafa", (0.62, 0.32, 0.12), (1.5, 0, 7.5), pole, bevel=0.03),
        box("isik", (0.5, 0.24, 0.02), (1.5, 0, 7.43), glow),
    ]
    return bake("lamba", parts)


for builder, fname in ((lambda: make_sedan(0), "sedan_lod0.glb"), (lambda: make_sedan(1), "sedan_lod1.glb"),
                       (lambda: make_sedan(0, wheels=False), "sedan_lod0_govde.glb"),
                       (lambda: make_sedan(1, wheels=False), "sedan_lod1_govde.glb"),
                       (lambda: make_wheel(0), "teker_lod0.glb"), (lambda: make_wheel(1), "teker_lod1.glb"),
                       (make_child, "cocuk.glb"), (make_child_body, "cocuk_govde.glb"),
                       (make_child_leg, "cocuk_bacak.glb"), (make_child_arm, "cocuk_kol.glb"),
                       (make_tree, "agac.glb"), (make_lamp, "lamba.glb")):
    reset()
    export(builder(), fname)
print("MODELLER HAZIR:", OUT)
