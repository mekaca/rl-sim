# NN-SIM · Khronos "Car Concept" modelini oyunun arabasına dönüştürür (Blender 5.x)
#
# Kaynak: KhronosGroup/glTF-Sample-Assets, Models/CarConcept/glTF-Binary/CarConcept.glb
#   Model ve dokular: Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, CC BY 4.0
#   (https://creativecommons.org/licenses/by/4.0/). Unity Fan'in kamu malı (CC0) "Free Concept
#   Car 004" modelinden türetilmiştir. Lisans Khronos logolarını ve markalarını kapsamaz: bu betik
#   onları çıkarır. İndirilen dosya: tools/blender/kaynak/CarConcept.glb (11 778 688 bayt).
#
# Yapılanlar (oyun için değiştirilmiş sürüm; LISANS.md'de belirtilir):
#   1. Logolar çıkarılır: logo dokusu (Image_3: plaka, direksiyon amblemi, jant göbeği, fren
#      kaliperi, ayna ve kaplamalardaki ışıyan logolar) ve lastik yanağındaki KHRONOS / 3D Commerce
#      yazılı renk ve kabartma dokuları (Image_10, Image_11) silinir; plaka düz beyaz, lastik yanağı
#      düz kauçuk olur; direksiyon amblemi silinir.
#   2. Görünmeyen ya da çok ağır parçalar atılır: silecekler (24 bin üçgen), motor bölmesi, aks,
#      motor, paspaslar, pedallar, fren kaliperleri (tekerle birlikte dönmemeleri gerekir).
#   3. Oyunun düzeni: ön +X, sol +Y (Godot'da −Z), lastik tabanı z = 0, gövdenin ortası orijinde;
#      aynasız gövde 4,4 × 1,9 m'lik çarpışma ölçüsüne getirilir (boy ve yükseklik birlikte, en ayrıca:
#      konsept araba 2,24 m genişliğinde, en %15 daralır).
#   4. Teker: ön sol tekerin lastiği, jantı ve diski; merkezi orijinde, aksı Y (Godot'da Z).
#      Jantın dış yarısı iç yüze aynalanır ve disk ortaya alınır: aynı teker dört köşede de dışa
#      doğru jantlı görünür.
#   5. Çıktılar (shell/assets/modeller/carconcept_*):
#        govde_lod0  izlenen araba: tüm dış ve iç parçalar, özgün dokular
#        govde_lod1  yarışan kalabalık: dış kabuk, ~%5'e sadeleştirilmiş, düz renkli malzemeler
#        teker_lod0, teker_lod1   izlenen araba ve kalabalık için dönen teker
#        tam_orta    park etmiş araçlar: ~%15 kabuk + orta teker, durağan
#        tam_lod1    elenen arabalar: lod1 kabuk + lod1 teker
#        bilgi.json  teker merkezleri (Godot koordinatı), yarıçap, dingil mesafesi, ölçüler
#   Malzeme adları oyunun beklediği gibidir: boya, boya2, cam, far, stop, sinyal, plaka, kaplama,
#   ayna, jant, jant_koyu, lastik, lastik_yanak, disk.
#
# Çalıştırma:
#   /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/carconcept.py -- tools/blender/kaynak/CarConcept.glb shell/assets/modeller

import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(OUT, exist_ok=True)
CAR_LEN, CAR_WID = 4.4, 1.9
LOGO_IMAGES = {"Image_3", "Image_10", "Image_11"}
WHEELS = ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
scene = bpy.context.scene
O = {o.name: o for o in scene.objects}


def bsdf_of(m):
    return next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.use_nodes else None


# ------------------------------------------------------------------ 1. logolar
for m in bpy.data.materials:
    if not m.use_nodes:
        continue
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type != "TEX_IMAGE" or n.image is None or n.image.name not in LOGO_IMAGES:
            continue
        for out in n.outputs:
            for link in list(out.links):
                to = link.to_node
                if to.type == "NORMAL_MAP":
                    nt.nodes.remove(to)
                elif to.type == "BSDF_PRINCIPLED" and link.to_socket.name == "Emission Color":
                    to.inputs["Emission Strength"].default_value = 0.0
                    to.inputs["Emission Color"].default_value = (0.0, 0.0, 0.0, 1.0)
        print("LOGO KALDIRILDI: %s (%s)" % (m.name, n.image.name))
        nt.nodes.remove(n)
for im in list(bpy.data.images):
    if im.name in LOGO_IMAGES:
        bpy.data.images.remove(im)
for im in bpy.data.images:
    users = [m.name for m in bpy.data.materials if m.use_nodes and any(
        n.type == "TEX_IMAGE" and n.image == im for n in m.node_tree.nodes)]
    print("DOKU %-9s %4dx%-4d %s" % (im.name, im.size[0], im.size[1], ", ".join(users)))


def set_bsdf(m, color=None, rough=None, metal=None):
    b = bsdf_of(m)
    if color is not None:
        b.inputs["Base Color"].default_value = (*color, 1.0)
    if rough is not None:
        b.inputs["Roughness"].default_value = rough
    if metal is not None:
        b.inputs["Metallic"].default_value = metal


set_bsdf(bpy.data.materials["License"], (0.9, 0.9, 0.88), 0.45, 0.0)
set_bsdf(bpy.data.materials["Tireside"], (0.03, 0.03, 0.03), 0.8, 0.0)
bpy.data.objects.remove(O.pop("InteriorSteeringEmblem"), do_unlink=True)

RENAME = {"Paint 1 Carmine": "boya", "Paint 2 Carmine": "boya2", "Glass": "cam", "License": "plaka",
          "Headlight": "far", "Brakelight": "stop", "Signallight": "sinyal", "Material_2": "kaplama",
          "Mirror": "ayna", "Rim1": "jant_koyu", "Rim2": "jant", "Tireside": "lastik_yanak",
          "Tiretread": "lastik", "Disc": "disk", "Mechanical": "alt"}
for old, new in RENAME.items():
    bpy.data.materials[old].name = new
    bpy.data.materials[new]["oyun_adi"] = new
# Farlar gündüz farı gibi hafif yanar (özgünde ışıma gücü 10: oyunun parlamasıyla göz alıyordu);
# kalabalığın düz malzemesiyle aynı güç
bsdf_of(bpy.data.materials["far"]).inputs["Emission Strength"].default_value = 4.0

# ------------------------------------------------------------------ 2. atılan parçalar
DROP = ["BodyWindshieldWipers", "BodyHoodInterior01", "Axles", "Engine", "InteriorFloormats",
        "InteriorPedalAccel", "InteriorPedalAccelArm", "InteriorPedalBrake", "InteriorPedalBrakeArm"]
DROP += [n for n in O if n.endswith("BrakePad")]
for name in DROP:
    bpy.data.objects.remove(O.pop(name), do_unlink=True)


def descendants(o):
    out = []
    for c in o.children:
        out += [c] + descendants(c)
    return out


wheel_parts = {w: [c for c in descendants(O[w]) if c.type == "MESH"] for w in WHEELS}
wheel_names = {c.name for ps in wheel_parts.values() for c in ps}
body = [o for o in O.values() if o.type == "MESH" and o.name not in wheel_names]
interior = [o for o in body if o.name.startswith("Interior")]
exterior = [o for o in body if o not in interior]
for o in O.values():
    if o.type == "MESH" and o.matrix_world.determinant() < 0:
        print("AYNALI NESNE:", o.name)


def is_tire(o):
    return any(m is not None and m.name in ("lastik", "lastik_yanak") for m in o.data.materials)


# ------------------------------------------------------------------ 3. yön, taban, ölçek
def verts_world(objs):
    for o in objs:
        mw = o.matrix_world
        for v in o.data.vertices:
            yield mw @ v.co


def bounds(objs):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for p in verts_world(objs):
        lo = Vector(map(min, lo, p))
        hi = Vector(map(max, hi, p))
    return lo, hi


# Kaynakta ön −Y, sol +X: Z çevresinde +90° dönünce ön +X, sol +Y
pivot = bpy.data.objects.new("pivot", None)
scene.collection.objects.link(pivot)
for o in list(scene.objects):
    if o.parent is None and o != pivot:
        o.parent = pivot
pivot.matrix_world = Matrix.Rotation(math.pi / 2, 4, "Z")
bpy.context.view_layer.update()
shell = [o for o in exterior if "Mirror" not in o.name]
blo, bhi = bounds(shell)
tires = [next(c for c in wheel_parts[w] if is_tire(c)) for w in WHEELS]
tlo, _ = bounds(tires)
L, W = bhi.x - blo.x, bhi.y - blo.y
# Konsept araba çok geniş (4,36 × 2,24 m): boy ve yükseklik çarpışma boyuna göre ölçeklenir, genişlik
# ayrıca daraltılır (orantılı küçültmede araba 3,7 m'ye iner, çarpışma kutusunda küçük kalırdı).
# Tekerler XZ düzleminde olduğundan yuvarlak kalır, yalnızca lastik incelir.
sx = CAR_LEN / L
sy = min(sx, CAR_WID / W)
center = Vector(((blo.x + bhi.x) / 2, (blo.y + bhi.y) / 2, tlo.z))
print("KABUK %.3f × %.3f × %.3f m → ölçek boy %.4f, en %.4f" % (L, W, bhi.z - tlo.z, sx, sy))
pivot.matrix_world = Matrix.Diagonal((sx, sy, sx, 1.0)) @ Matrix.Translation(-center) @ pivot.matrix_world
bpy.context.view_layer.update()


# ------------------------------------------------------------------ yardımcılar
def ctx(o, objs=None):
    objs = objs or [o]
    return bpy.context.temp_override(object=o, active_object=o, selected_objects=objs,
                                     selected_editable_objects=objs)


def copy(objs, offset=Matrix.Identity(4), mats=None):
    """Nesnelerin dünya koordinatına taşınmış kopyaları (malzemeler isteğe göre değiştirilir)"""
    out = []
    for o in objs:
        me = o.data.copy()
        me.transform(offset @ o.matrix_world)
        if (offset @ o.matrix_world).determinant() < 0:
            me.flip_normals()
        if mats is not None:
            for i, m in enumerate(me.materials):
                if m is not None:
                    me.materials[i] = mats.get(m.get("oyun_adi", m.name), mats.get("*", m))
        c = bpy.data.objects.new(o.name + "_k", me)
        scene.collection.objects.link(c)
        out.append(c)
    return out


def join(objs, name):
    if len(objs) > 1:
        with ctx(objs[0], objs):
            bpy.ops.object.join()
    o = objs[0]
    o.name = name
    o.data.name = name
    return o


def plain_normals(o, angle=35.0):
    """Özel normaller silinir, yüzeyler açıya göre yumuşatılır (sadeleştirme ve aynalamadan sonra)"""
    with ctx(o):
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))


def decimate(o, ratio, angle=35.0):
    if ratio < 1.0:
        md = o.modifiers.new("sadelestir", "DECIMATE")
        md.ratio = ratio
        with ctx(o):
            bpy.ops.object.modifier_apply(modifier=md.name)
    plain_normals(o, angle)
    return o


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


EXPORT_OPTS = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())


def game_names(o):
    """Dışa aktarılan nesnenin malzemeleri oyunun beklediği adları alır (özgün ve düz malzemeler
    aynı adı paylaşır; Blender'da ad tekil olduğundan ad, aktarılan nesneye geçici olarak verilir)"""
    for m in o.data.materials:
        if m is None or "oyun_adi" not in m:
            continue
        want = m["oyun_adi"]
        other = bpy.data.materials.get(want)
        if other is not None and other != m:
            other.name = want + ("_duz" if other.get("duz") else "_ozgun")
        m.name = want


def export(o, filename):
    game_names(o)
    for x in scene.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    path = os.path.join(OUT, "carconcept_" + filename + ".glb")
    opts = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                export_texcoords=True, export_normals=True)
    for k in ("export_variants", "export_gltf_variants"):
        if k in EXPORT_OPTS:
            opts[k] = False
    bpy.ops.export_scene.gltf(**opts)
    print("DIŞA AKTARILDI %-26s %7d üçgen  %6.0f KB  %s" % (os.path.basename(path), tris(o), os.path.getsize(path) / 1024,
          ",".join(m.name for m in o.data.materials if m)))
    return path


def plain_mat(name, color, rough=0.5, metal=0.0, emit=None, strength=0.0):
    m = bpy.data.materials.new(name + "_duz")
    m.use_nodes = True
    b = bsdf_of(m)
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit is not None:
        b.inputs["Emission Color"].default_value = (*emit, 1.0)
        b.inputs["Emission Strength"].default_value = strength
    m["oyun_adi"] = name
    m["duz"] = True
    return m


# Kalabalık ve park etmiş araçlar için dokusuz, az sayıda malzeme
P = {
    "boya": plain_mat("boya", (0.67, 0.0, 0.0), 0.25, 1.0),
    "boya2": plain_mat("boya2", (0.04, 0.04, 0.04), 0.3, 1.0),
    "cam": plain_mat("cam", (0.02, 0.03, 0.04), 0.05),
    "kaplama": plain_mat("kaplama", (0.02, 0.02, 0.02), 0.75),
    "ayna": plain_mat("ayna", (0.9, 0.9, 0.9), 0.05, 1.0),
    "far": plain_mat("far", (0.0, 0.0, 0.0), 0.5, 0.0, (0.54, 0.74, 1.0), 4.0),
    "stop": plain_mat("stop", (0.0, 0.0, 0.0), 0.5, 0.0, (0.7, 0.0, 0.0), 2.0),
    "sinyal": plain_mat("sinyal", (0.0, 0.0, 0.0), 0.5, 0.0, (0.8, 0.35, 0.0), 2.0),
    "plaka": plain_mat("plaka", (0.9, 0.9, 0.88), 0.45),
    "jant": plain_mat("jant", (1.0, 1.0, 1.0), 0.1, 1.0),
    "jant_koyu": plain_mat("jant_koyu", (0.01, 0.01, 0.01), 0.4),
    "lastik": plain_mat("lastik", (0.02, 0.02, 0.02), 0.75),
    "disk": plain_mat("disk", (0.10, 0.10, 0.11), 0.5, 0.9),
}
P["lastik_yanak"] = P["lastik"]
P["alt"] = P["kaplama"]
P["*"] = P["kaplama"]


# ------------------------------------------------------------------ 4. teker
fl = wheel_parts["WheelFrontL"]
fl_tire = next(c for c in fl if is_tire(c))
fl_rim = next(c for c in fl if c.name.endswith("Rim"))
fl_disc = next(c for c in fl if c.name.endswith("BrakeDisc"))
wlo, whi = bounds([fl_tire])
wc = (wlo + whi) / 2
radius = (whi.z - wlo.z) / 2
outer = 1.0 if wc.y > 0 else -1.0
to_wheel = Matrix.Translation(-wc)


def make_wheel(name, rim_ratio, tire_ratio, disc=True, mats=None):
    # Jant: dış yarısı kalır, iç yarıya aynalanır
    rim = copy([fl_rim], to_wheel, mats)[0]
    bm = bmesh.new()
    bm.from_mesh(rim.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6,
                           plane_co=(0, 0, 0), plane_no=(0, outer, 0), clear_inner=True)
    bm.to_mesh(rim.data)
    bm.free()
    decimate(rim, rim_ratio, 40.0)
    half = rim.data.copy()
    half.transform(Matrix.Scale(-1, 4, Vector((0, 1, 0))))
    half.flip_normals()
    twin = bpy.data.objects.new(name + "_ayna", half)
    scene.collection.objects.link(twin)
    parts = [rim, twin]
    tire = copy([fl_tire], to_wheel, mats)[0]
    if tire_ratio < 1.0:
        decimate(tire, tire_ratio, 50.0)
    parts.append(tire)
    if disc:
        d = copy([fl_disc], to_wheel, mats)[0]
        dlo, dhi = bounds([d])
        d.data.transform(Matrix.Translation((0, -(dlo.y + dhi.y) / 2, 0)))
        parts.append(d)
    return join(parts, name)


# Fren diskinin delikli dokusu (beyaz zemin, siyah delikler) oyunda jantın arkasında titreşen beyaz
# bir desen oluşturuyor: izlenen arabanın diski de düz metal
wheel0 = make_wheel("teker0", 0.5, 1.0, True, {"disk": P["disk"]})
wheel_mid = make_wheel("teker_orta", 0.12, 0.6, True, P)
wheel1 = make_wheel("teker1", 0.025, 0.3, False, P)
export(wheel0, "teker_lod0")
export(wheel1, "teker_lod1")

# Teker merkezleri (Blender: x ileri, y sol, z yukarı) → Godot (x ileri, y yukarı, z sağ)
centers = {}
for w in WHEELS:
    lo_, hi_ = bounds([next(c for c in wheel_parts[w] if is_tire(c))])
    centers[w] = (lo_ + hi_) / 2


def godot(v):
    return [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]


# ------------------------------------------------------------------ 5. gövde
body0 = join(copy(body), "govde0")
export(body0, "govde_lod0")
body_mid = decimate(join(copy(exterior, mats=P), "govde_orta"), 0.15)
body1 = decimate(join(copy(exterior, mats=P), "govde1"), 0.05)
export(body1, "govde_lod1")


def full(body_obj, wheel_obj, name):
    parts = copy([body_obj])
    for w in WHEELS:
        parts += copy([wheel_obj], Matrix.Translation(centers[w]))
    return join(parts, name)


export(full(body_mid, wheel_mid, "tam_orta"), "tam_orta")
export(full(body1, wheel1, "tam1"), "tam_lod1")

front = [centers[w] for w in WHEELS[:2]]
rear = [centers[w] for w in WHEELS[2:]]
lo_all, hi_all = bounds([body0])
info = {
    "kaynak": "Car Concept: Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, CC BY 4.0 "
              "(Unity Fan'in kamu malı 'Free Concept Car 004' modelinden); NN-SIM için değiştirildi, logolar çıkarıldı",
    "olcek": [round(sx, 4), round(sy, 4), round(sx, 4)],
    "teker_merkezleri": [godot(centers[w]) for w in WHEELS],
    "teker_yaricap": round(radius, 4),
    "dingil_mesafesi": round(sum(c.x for c in front) / 2 - sum(c.x for c in rear) / 2, 4),
    "boyut": [round(hi_all.x - lo_all.x, 3), round(hi_all.z - lo_all.z, 3), round(hi_all.y - lo_all.y, 3)],
    "kabuk": [round(L * sx, 3), round(W * sy, 3)],
    "ucgen": {"govde_lod0": tris(body0), "govde_lod1": tris(body1), "govde_orta": tris(body_mid),
              "teker_lod0": tris(wheel0), "teker_orta": tris(wheel_mid), "teker_lod1": tris(wheel1)},
}
with open(os.path.join(OUT, "carconcept_bilgi.json"), "w") as f:
    json.dump(info, f, ensure_ascii=False, indent=2)
print("BİLGİ", json.dumps(info, ensure_ascii=False))
