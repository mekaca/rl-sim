# NN-SIM · Şehir varlıkları: sokak eşyaları, örtülü araba ve beş bina (Blender 5.x)
#
# Kaynak: Poly Haven (https://polyhaven.com) modelleri, hepsi CC0 (kamu malı; ticari kullanım dahil
#   serbest, atıf gerekmez). 19 Kasım 2026'da dl.polyhaven.org adresinden glTF olarak indirildi
#   (eşyalar 1K, cephe kitleri 2K dokulu); indirme komutları: tools/blender/kaynak/polyhaven_sehir.md.
#   Ham dosyalar tools/blender/kaynak/polyhaven/<varlık>/ içinde durur, depoya ve oyuna girmez.
#     metal_trash_can, modular_street_seating, fire_hydrant, utility_box_01, concrete_road_barrier_02,
#     covered_car, exterior_aircon_unit, rollershutter_door, modular_urban_apartments_facade,
#     modular_factory_facade
#   Çatı dokusu projedeki shell/assets/dokular/concrete_floor_02 (Poly Haven, CC0) dosyalarından gelir.
#
# Yapılanlar:
#   1. Sokak eşyaları (shell/assets/modeller/<ad>.glb; glTF düzeni: +Y yukarı, metre, taban y = 0,
#      sınır kutusunun ortası x = z = 0; önü olan eşyaların önü +Z'ye bakar):
#        cop_kutusu      ← metal_trash_can (galvaniz kova; kapak yerden alınıp üstüne oturtulur)
#        bank            ← modular_street_seating (arkalıklı tek oturak modülü)
#        yangin_musluk   ← fire_hydrant (eskimiş boyalı olan; zincir atılır)
#        elektrik_kutusu ← utility_box_01
#        beton_bariyer   ← concrete_road_barrier_02 (uzun ekseni X)
#        klima           ← exterior_aircon_unit (temiz olan; ızgara alfa kesmeli)
#        kepenk          ← rollershutter_door (yazısız olan)
#      Üçgen sınırları: çöp kutusu 2 500, bank 3 000, yangın musluğu 2 000, elektrik kutusu 1 500, bariyer
#      2 500, klima 1 500, kepenk 600. Ağlar sadeleştirilir (Decimate), dokular 512 (bariyer 1024) piksele
#      küçültülür; ARM dokusu hem pürüzlülük/metallik hem ortam gölgesi olarak kullanılır.
#   2. Örtülü araba: ortulu_araba_lod0 (≤ 8 000 üçgen) ve ortulu_araba_lod1 (≤ 1 500); uzun ekseni X,
#      ön tarafı +X, taban y = 0, ortası orijinde.
#   3. Binalar bina_1 … bina_5: iki modüler cephe kitinden (kent: sıvalı apartman, fabrika: tuğla)
#      kapalı bloklar kurulur. Ön cephe +Z'ye (Blender −Y) bakar, genişlik X boyunca, blok −Z yönünde
#      uzanır; orijin ön cephenin alt ortasıdır. Dört cephe, korkuluklu düz çatı, zemin katta kapı,
#      dükkân kepengi ya da garaj kapısı vardır. Kit parçaları 3 m'lik hücrelere oturur (kitteki her
#      nesnenin orijini hücrenin sağ ucundadır; satırlar z = 0/4/8/… kat sırasını verir).
#        lod0: gerçek kit geometrisi; düz duvar parçalarının ızgarası düzlemsel eritmeyle birkaç üçgene
#              iner, arka ve yan cephelerdeki pencereler sadeleştirilir (≤ 40 000 üçgen, ≤ 6 MB).
#        lod1: 10 üçgenlik kutu; lod0'ın dört cephesi ve çatısı Cycles ile tek bir doku atlasına
#              (en çok 2048 piksel) pişirilir (renk × gökyüzü örtme gölgesi), uzak bloklar için.
#      Malzeme adları: cephe (sıva/tuğla), silme (bant ve pervazlar), kornis (saçak), dograma (pencere
#      ve kapı doğraması), cam (koyu, parlak, opak), kepenk, garaj, kapi, cati. Cephe dokuları 1024
#      piksel; kentsel kitin kiremit rengi sıvası bina_2'de beje, bina_3'te kırık beyaza boyanır (silme
#      dokusundaki aynı renkli bantlarla birlikte).
#        bina_1 kent    12 × 9 m, 4 kat, köşe pilastrları, zeminde üç kepenkli dükkân
#        bina_2 kent    16 × 13 m, 5 kat, 2 m'lik sağır köşeler, dükkânlar ve camlı kapı
#        bina_3 kent    15 × 12 m, 3 kat, her bölmede pilastr, zemin kat çarşı
#        bina_4 fabrika 18 × 12 m, 4 kat (sanayi), garaj kapıları, üç kat boyu kemerli pencereler
#        bina_5 fabrika 10 × 10 m, 6 kat, depo/ofis kulesi, bantlı cephe
#   4. shell/assets/modeller/sehir_bilgi.json: her çıktının dosyaları, üçgen sayıları, sınır kutusu
#      (x, y, z; metre, glTF ekseni) ve kaynağı; binalar için genişlik, derinlik, yükseklik, kat sayısı.
#   5. Önizleme görüntüsü (≤ 1600×900): üstte lod0 binalar, ortada lod1 kutular, altta eşyalar.
#
# Çalıştırma (proje kökünden):
#   /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/sehir.py -- tools/blender/kaynak/polyhaven shell/assets/modeller \
#       reports/ekran/sehir_onizleme.png
#   Sona "esya", "araba", "bina", "bina_3" ya da "onizleme" yazılırsa yalnızca o bölümler üretilir
#   (sehir_bilgi.json'daki öteki kayıtlar korunur). Cycles pişirmesi varsa GPU'da (Metal) çalışır.

import json
import math
import os
import re
import shutil
import sys
import tempfile

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ARGV = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT, ONIZLEME = (os.path.abspath(p) for p in ARGV[:3])
SECILI_BINALAR = {a for a in ARGV[3:] if a.startswith("bina_")}
SECIM = {a for a in ARGV[3:] if not a.startswith("bina_")} | ({"bina"} if SECILI_BINALAR else set())
SECIM = SECIM or {"esya", "araba", "bina", "onizleme"}
os.makedirs(OUT, exist_ok=True)
GECICI = tempfile.mkdtemp(prefix="nnsim_sehir_")
DOKULAR = os.path.join(os.path.dirname(OUT), "dokular")
BILGI_YOLU = os.path.join(OUT, "sehir_bilgi.json")
BILGI = {}
if os.path.exists(BILGI_YOLU):
    with open(BILGI_YOLU) as f:
        BILGI = json.load(f)
EXPORT_OPTS = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())
_KUCUK = {}   # küçültülmüş doku önbelleği (sahne sıfırlanınca boşalır)
ESYA_ADLARI = ["cop_kutusu", "bank", "yangin_musluk", "elektrik_kutusu", "beton_bariyer", "klima", "kepenk"]


# ------------------------------------------------------------------ genel yardımcılar
def sifirla():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _KUCUK.clear()


def sahne():
    return bpy.context.scene


def ice_aktar(yol):
    """glTF dosyasını içe aktarır; yeni nesneleri ad → nesne sözlüğü olarak verir"""
    once = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=yol)
    return {o.name: o for o in bpy.data.objects if o not in once}


def gltf(varlik, cozunurluk):
    return os.path.join(SRC, varlik, "%s_%s.gltf" % (varlik, cozunurluk))


def ctx(o, objs=None):
    objs = objs or [o]
    return bpy.context.temp_override(object=o, active_object=o, selected_objects=objs,
                                     selected_editable_objects=objs)


def ucgen(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def sinirlar(objs):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        mw = o.matrix_world
        for v in o.data.vertices:
            p = mw @ v.co
            lo = Vector(map(min, lo, p))
            hi = Vector(map(max, hi, p))
    return lo, hi


def kopya(objs, M=Matrix.Identity(4), ad=None):
    """Nesnelerin dünya koordinatına (ve M ile ayrıca) taşınmış ağ kopyaları"""
    out = []
    for o in objs:
        me = o.data.copy()
        T = M @ o.matrix_world
        me.transform(T)
        if T.determinant() < 0:
            me.flip_normals()
        c = bpy.data.objects.new(ad or (o.name + "_k"), me)
        sahne().collection.objects.link(c)
        out.append(c)
    return out


def birlestir(objs, ad):
    if len(objs) > 1:
        with ctx(objs[0], objs):
            bpy.ops.object.join()
    o = objs[0]
    o.name = ad
    o.data.name = ad
    return o


def duz_normaller(o, aci=35.0):
    """Özel normaller silinir, yüzeyler açıya göre yumuşatılır (sadeleştirmeden sonra)"""
    with ctx(o):
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(aci))


def sadelestir(o, oran, aci=35.0):
    if oran < 1.0:
        md = o.modifiers.new("sadelestir", "DECIMATE")
        md.ratio = oran
        md.use_collapse_triangulate = True
        with ctx(o):
            bpy.ops.object.modifier_apply(modifier=md.name)
    duz_normaller(o, aci)
    return o


def hedefe_sadelestir(o, hedef, aci=35.0):
    """Üçgen sayısı hedefin altına inene kadar sadeleştirir"""
    for _ in range(6):
        t = ucgen(o)
        if t <= hedef:
            break
        sadelestir(o, max(0.02, hedef / t * 0.97), aci)
    if ucgen(o) <= hedef:
        duz_normaller(o, aci)
    return o


def erit(me, aci=0.5):
    """Düzlemsel eritme: aynı düzlemdeki ve aynı UV adasındaki yüzleri birleştirir. Kit duvarları 48×48
    ızgaradır ve UV'leri düzlem üzerinde doğrusaldır; sonuç aynı görünür, üçgen sayısı birkaç taneye iner."""
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(aci), use_dissolve_boundaries=False,
                             verts=bm.verts, edges=bm.edges, delimit={'NORMAL', 'MATERIAL', 'SEAM', 'UV'})
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()


def ortala_tabana(o):
    """Sınır kutusunun ortası x = y = 0 (Blender), en alt nokta z = 0"""
    lo, hi = sinirlar([o])
    o.data.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
    return o


def godot_boyut(objs):
    """Blender (x, y, z) sınırı → glTF/Godot (x, y yukarı, z) boyutu"""
    lo, hi = sinirlar(objs)
    s = hi - lo
    return [round(s.x, 3), round(s.z, 3), round(s.y, 3)]


# ------------------------------------------------------------------ malzemeler ve dokular
def yukari_resim(soket):
    """Bir soketin bağlantılarından geriye giderek ilk resim düğümünü bulur"""
    if soket is None or not soket.is_linked:
        return None
    n = soket.links[0].from_node
    if n.type == "TEX_IMAGE":
        return n.image
    for s in n.inputs:
        r = yukari_resim(s)
        if r is not None:
            return r
    return None


def bsdf(m):
    return next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)


def resimler(m):
    """İçe aktarılan malzemenin renk, normal ve ARM (ortam gölgesi, pürüzlülük, metallik) resimleri"""
    b = bsdf(m)
    return {"renk": yukari_resim(b.inputs["Base Color"]), "normal": yukari_resim(b.inputs["Normal"]),
            "arm": yukari_resim(b.inputs["Roughness"]) or yukari_resim(b.inputs["Metallic"]),
            "alfa": yukari_resim(b.inputs["Alpha"])}


def kucult(img, boyut, renk_uzayi=None, boya=None):
    """Resmin en çok boyut×boyut piksellik JPEG kopyası (geçici klasöre yazılır); boya verilirse
    parlaklık korunarak o renge boyanır (aynı sıva, farklı bina rengi)"""
    if img is None:
        return None
    anahtar = (bpy.path.abspath(img.filepath) or img.name, boyut, boya)
    if anahtar in _KUCUK and _KUCUK[anahtar].name in bpy.data.images:
        return _KUCUK[anahtar]
    w, h = img.size
    k = min(1.0, boyut / max(w, h))
    c = img.copy()
    if k < 1.0:
        c.scale(max(1, int(round(w * k))), max(1, int(round(h * k))))
    if boya is not None:
        # Sıvanın kiremit rengi pikselleri (R belirgin biçimde B'den büyük) hedef renge boyanır, parlaklık
        # oranı korunur; gri taş ve koyu bölgeler (silme dokusundaki eşik, harpuşta) olduğu gibi kalır
        renk, oran, ref = boya
        px = np.empty(c.size[0] * c.size[1] * 4, dtype=np.float32)
        c.pixels.foreach_get(px)
        px = px.reshape(-1, 4)
        rgb = px[:, :3]
        lum = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
        kirmizilik = (rgb[:, 0] - rgb[:, 2]) / np.maximum(rgb.sum(axis=1), 1e-4)
        agirlik = np.clip((kirmizilik - 0.08) / 0.12, 0.0, 1.0)[:, None] * oran
        hedef = np.outer(lum / ref, np.array(renk, dtype=np.float32))
        px[:, :3] = np.clip(rgb * (1.0 - agirlik) + hedef * agirlik, 0.0, 1.0)
        c.pixels.foreach_set(px.ravel())
    ad = "%s_%d%s" % (os.path.splitext(os.path.basename(img.filepath or img.name))[0], boyut,
                      "" if boya is None else "_" + "".join("%02x" % int(v * 255) for v in boya[0]))
    yol = os.path.join(GECICI, ad + ".jpg")
    c.filepath_raw = yol
    c.file_format = "JPEG"
    c.save(filepath=yol, quality=88)
    bpy.data.images.remove(c)
    yeni = bpy.data.images.load(yol)
    yeni.colorspace_settings.name = renk_uzayi or img.colorspace_settings.name
    _KUCUK[anahtar] = yeni
    return yeni


def _gltf_cikis_grubu():
    """glTF dışa aktarıcısının tanıdığı ortam gölgesi (occlusion) çıkışı"""
    g = bpy.data.node_groups.get("glTF Material Output")
    if g is None:
        g = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
        g.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
        g.interface.new_socket("Thickness", in_out="INPUT", socket_type="NodeSocketFloat")
    return g


def malzeme(ad, renk=None, normal=None, arm=None, taban=(0.8, 0.8, 0.8), puruz=0.6, metal=0.0,
            alfa_kes=False, cift_yuz=False):
    """Oyuna giden temiz PBR malzemesi: renk, normal (OpenGL), ARM (R örtme, G pürüzlülük, B metallik).
    ARM dokusu glTF'e hem metallik-pürüzlülük hem ortam gölgesi olarak tek resimle gider."""
    m = bpy.data.materials.new(ad)
    m.use_nodes = True
    nt = m.node_tree
    b = bsdf(m)
    b.inputs["Base Color"].default_value = (*taban, 1.0)
    b.inputs["Roughness"].default_value = puruz
    b.inputs["Metallic"].default_value = metal

    def resim_dugumu(img):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = img
        return n

    if renk is not None:
        n = resim_dugumu(renk)
        nt.links.new(n.outputs["Color"], b.inputs["Base Color"])
        if alfa_kes:
            r = nt.nodes.new("ShaderNodeMath")
            r.operation = "ROUND"
            nt.links.new(n.outputs["Alpha"], r.inputs[0])
            nt.links.new(r.outputs[0], b.inputs["Alpha"])
    if normal is not None:
        n = resim_dugumu(normal)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if arm is not None:
        n = resim_dugumu(arm)
        sp = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(n.outputs["Color"], sp.inputs["Color"])
        nt.links.new(sp.outputs["Green"], b.inputs["Roughness"])
        nt.links.new(sp.outputs["Blue"], b.inputs["Metallic"])
        g = nt.nodes.new("ShaderNodeGroup")
        g.node_tree = _gltf_cikis_grubu()
        nt.links.new(sp.outputs["Red"], g.inputs["Occlusion"])
    m.use_backface_culling = not cift_yuz
    m["oyun_adi"] = ad
    return m


def kaynak_malzeme(m_kaynak, ad, boyut=512, nor_boyut=None, arm_boyut=None, boya=None, **kw):
    """İçe aktarılan malzemenin dokularını küçültüp temiz malzeme kurar"""
    r = resimler(m_kaynak)
    return malzeme(ad, kucult(r["renk"], boyut, "sRGB", boya), kucult(r["normal"], nor_boyut or boyut, "Non-Color"),
                   kucult(r["arm"], arm_boyut or boyut, "Non-Color"), **kw)


def malzemeleri_degistir(o, harita):
    """Nesnenin malzeme yuvalarını kaynak ad → yeni malzeme haritasına göre değiştirir"""
    for i, m in enumerate(o.data.materials):
        if m is None:
            continue
        yeni = harita.get(m.name)
        if yeni is None:
            for k, v in harita.items():
                if m.name.startswith(k):
                    yeni = v
                    break
        if yeni is not None:
            o.data.materials[i] = yeni


def kullanilmayan_yuvalari_sil(o):
    """Aynı malzemeyi taşıyan yuvaları birleştirir, boş yuvaları ve ikinci UV katmanlarını siler"""
    me = o.data
    ilk = {}
    esle = []
    for i, m in enumerate(me.materials):
        esle.append(ilk.setdefault(m.name if m else None, i))
    idx = np.empty(len(me.polygons), dtype=np.int32)
    me.polygons.foreach_get("material_index", idx)
    idx = np.array(esle, dtype=np.int32)[idx]
    me.polygons.foreach_set("material_index", idx)
    me.update()
    for x in bpy.context.view_layer.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.material_slot_remove_unused()
    while len(me.uv_layers) > 1:
        aktif = next((u for u in me.uv_layers if u.active_render), me.uv_layers[0])
        me.uv_layers.remove(next(u for u in me.uv_layers if u != aktif))


# ------------------------------------------------------------------ dışa aktarma
def disa_aktar(o, dosya):
    for x in sahne().objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    for m in o.data.materials:
        if m is not None and "oyun_adi" in m:
            # Blender'da ad tekildir: aynı adı taşıyan başka bir malzeme (önceki binanınki) geçici ad alır
            baska = bpy.data.materials.get(m["oyun_adi"])
            if baska is not None and baska != m:
                baska.name = m["oyun_adi"] + "_eski"
            m.name = m["oyun_adi"]
    yol = os.path.join(OUT, dosya)
    opts = dict(filepath=yol, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                export_texcoords=True, export_normals=True, export_image_format="AUTO")
    if "export_jpeg_quality" in EXPORT_OPTS:
        opts["export_jpeg_quality"] = 88
    for k in ("export_variants", "export_gltf_variants"):
        if k in EXPORT_OPTS:
            opts[k] = False
    bpy.ops.export_scene.gltf(**opts)
    print("DIŞA AKTARILDI %-26s %7d üçgen  %7.0f KB  %s" % (dosya, ucgen(o), os.path.getsize(yol) / 1024,
          ",".join(m.name for m in o.data.materials if m)))
    return yol


def bilgi_yaz():
    BILGI["_aciklama"] = {
        "eksen": "glTF/Godot: +Y yukarı, metre; boyut = sınır kutusu [x, y, z]",
        "esyalar": "taban y = 0, sınır kutusunun ortası x = z = 0; önü olanların önü +Z",
        "binalar": "ön cephe +Z'ye bakar, blok -Z yönünde uzanır, orijin ön cephenin alt ortası; boyut saçak ve "
                   "kepenk kutusu çıkıntılarını içerir, genislik/derinlik/yukseklik yalın kütleyi verir",
        "lisans": "Poly Haven modelleri, CC0; kaynak = Poly Haven varlık kimliği",
        "uretim": "tools/blender/sehir.py",
    }
    sira = ["_aciklama"] + ESYA_ADLARI + ["ortulu_araba"] + ["bina_%d" % i for i in range(1, 6)]
    duzenli = {k: BILGI[k] for k in sira if k in BILGI}
    duzenli.update({k: v for k, v in BILGI.items() if k not in duzenli})
    metin = json.dumps(duzenli, ensure_ascii=False, indent=2)
    # sayı ve kısa ad listeleri tek satıra
    metin = re.sub(r"\[\s+([^\[\]{}]*?)\s+\]",
                   lambda m: "[" + ", ".join(x.strip() for x in m.group(1).split(",")) + "]", metin)
    with open(BILGI_YOLU, "w") as f:
        f.write(metin + "\n")


# ------------------------------------------------------------------ 1. sokak eşyaları
def esya_kaydet(o, ad, kaynak, ek=None):
    kullanilmayan_yuvalari_sil(o)
    ortala_tabana(o)
    disa_aktar(o, ad + ".glb")
    BILGI[ad] = {"dosyalar": [ad + ".glb"], "ucgen": {ad + ".glb": ucgen(o)}, "boyut": godot_boyut([o]),
                 "kaynak": [kaynak], "malzemeler": [m.name for m in o.data.materials if m]}
    if ek:
        BILGI[ad].update(ek)


def kapak_yerlestir(kapak, govde):
    """Kova kapağı yerde, kovaya dayalı duruyor: ana eksenleriyle yatırılır, tutamak yukarı bakacak
    biçimde kovanın ağzına oturtulur"""
    mw = kapak.matrix_world
    co = np.array([tuple(mw @ v.co) for v in kapak.data.vertices])
    c = co.mean(axis=0)
    _, vec = np.linalg.eigh((co - c).T @ (co - c))
    n = Vector(vec[:, 0])
    d = (co - c) @ np.array(n)
    if -d.min() > d.max():          # tutamak tarafı daha çok çıkıntılıdır: yukarı o yön
        n = -n
    R = n.rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4()
    me = kapak.data
    me.transform(R @ Matrix.Translation(-Vector(c)) @ mw)
    kapak.matrix_world = Matrix.Identity(4)
    klo, khi = sinirlar([kapak])
    glo, ghi = sinirlar([govde])
    hedef = Vector(((glo.x + ghi.x) / 2, (glo.y + ghi.y) / 2, ghi.z - 0.025))
    me.transform(Matrix.Translation(hedef - Vector(((klo.x + khi.x) / 2, (klo.y + khi.y) / 2, klo.z))))


def esyalar():
    # Çöp kutusu: galvaniz kova, iki kulp ve kapak
    sifirla()
    O = ice_aktar(gltf("metal_trash_can", "1k"))
    govde = O["metal_trash_can"]
    kapak_yerlestir(O["metal_trash_can_lid"], govde)
    parcalar = [govde, O["metal_trash_can_handle_left"], O["metal_trash_can_handle_right"], O["metal_trash_can_lid"]]
    o = birlestir(kopya(parcalar), "cop_kutusu")
    hedefe_sadelestir(o, 2450, 50.0)
    malzemeleri_degistir(o, {"metal_trash_can": kaynak_malzeme(bpy.data.materials["metal_trash_can"], "cop_kutusu",
                                                                512, cift_yuz=True)})
    esya_kaydet(o, "cop_kutusu", "metal_trash_can")

    # Bank: arkalıklı oturak modülü (iki uç ayak, orta destek, kolçaklar, arkalık)
    sifirla()
    O = ice_aktar(gltf("modular_street_seating", "1k"))
    ahsap = birlestir(kopya([O["seat"], O["seat_back"]]), "ahsap")
    metal = birlestir(kopya([O[n] for n in ("legs_single", "legs_double", "suspended_support_01", "crossbar",
                                            "back_support_l", "back_support_r", "arm_rest_01", "arm_rest_02")]),
                      "metal")
    hedefe_sadelestir(metal, 2980 - ucgen(ahsap), 40.0)
    o = birlestir([ahsap, metal], "bank")
    malzemeleri_degistir(o, {
        "modular_street_seating_timber": kaynak_malzeme(bpy.data.materials["modular_street_seating_timber"], "ahsap", 512),
        "modular_street_seating_supports": kaynak_malzeme(bpy.data.materials["modular_street_seating_supports"],
                                                          "metal_ayak", 512, cift_yuz=True),
        "modular_street_seating_armrests": kaynak_malzeme(bpy.data.materials["modular_street_seating_armrests"],
                                                          "metal_kol", 512, cift_yuz=True)})
    kullanilmayan_yuvalari_sil(o)
    esya_kaydet(o, "bank", "modular_street_seating", {"not": "oturağın önü +Z"})

    # Yangın musluğu: eskimiş boyalı olan; zincir (14 bin üçgen) atılır
    sifirla()
    O = ice_aktar(gltf("fire_hydrant", "1k"))
    o = birlestir(kopya([O[n] for n in ("fire_hydrant_aged", "fire_hydrant_cap_01_aged", "fire_hydrant_cap_02_aged",
                                        "fire_hydrant_cap_03_aged")]), "yangin_musluk")
    hedefe_sadelestir(o, 1980, 45.0)
    malzemeleri_degistir(o, {"fire_hydrant_aged": kaynak_malzeme(bpy.data.materials["fire_hydrant_aged"],
                                                                 "yangin_musluk", 512)})
    esya_kaydet(o, "yangin_musluk", "fire_hydrant", {"not": "büyük ağız +Z yönünde"})

    # Elektrik dağıtım kutusu
    sifirla()
    O = ice_aktar(gltf("utility_box_01", "1k"))
    o = birlestir(kopya([O["utility_box_01_box"]]), "elektrik_kutusu")
    hedefe_sadelestir(o, 1480, 35.0)
    malzemeleri_degistir(o, {"utility_box_01": kaynak_malzeme(bpy.data.materials["utility_box_01"],
                                                              "elektrik_kutusu", 512)})
    esya_kaydet(o, "elektrik_kutusu", "utility_box_01", {"not": "kapak +Z yönünde"})

    # Beton bariyer (New Jersey tipi); uzun ekseni zaten X
    sifirla()
    O = ice_aktar(gltf("concrete_road_barrier_02", "1k"))
    o = birlestir(kopya([O["concrete_road_barrier_02"]]), "beton_bariyer")
    hedefe_sadelestir(o, 2480, 40.0)
    malzemeleri_degistir(o, {"concrete_road_barrier_02": kaynak_malzeme(
        bpy.data.materials["concrete_road_barrier_02"], "beton", 1024, 1024, 512)})
    esya_kaydet(o, "beton_bariyer", "concrete_road_barrier_02", {"not": "uzun ekseni X"})

    # Klima dış ünitesi: temiz olan. Izgara malzemesinin glTF'teki renk dokusu aslında saydamlık
    # maskesi (kaynakta hatalı); ızgara koyu gri boyanır, maske alfa kesme olarak kullanılır.
    sifirla()
    O = ice_aktar(gltf("exterior_aircon_unit", "1k"))
    o = birlestir(kopya([O["exterior_aircon_unit"]]), "klima")
    hedefe_sadelestir(o, 1480, 40.0)
    maske = resimler(bpy.data.materials["exterior_aircon_unit_02"])["renk"]
    izgara = izgara_resmi(maske, 512, (0.035, 0.037, 0.04))
    r2 = resimler(bpy.data.materials["exterior_aircon_unit_02"])
    malzemeleri_degistir(o, {
        "exterior_aircon_unit_01": kaynak_malzeme(bpy.data.materials["exterior_aircon_unit_01"], "klima", 512,
                                                  cift_yuz=True),
        "exterior_aircon_unit_02": malzeme("klima_izgara", izgara, kucult(r2["normal"], 256, "Non-Color"),
                                           kucult(r2["arm"], 256, "Non-Color"), alfa_kes=True, cift_yuz=True)})
    esya_kaydet(o, "klima", "exterior_aircon_unit", {"not": "ızgara +Z yönünde; arka yüz duvara dayanır"})

    # Kepenk (yazısız olan); ön yüz +Z
    sifirla()
    O = ice_aktar(gltf("rollershutter_door", "1k"))
    o = birlestir(kopya([O["rollershutter_door"]]), "kepenk")
    duz_normaller(o, 30.0)
    malzemeleri_degistir(o, {"rollershutter_door": kaynak_malzeme(bpy.data.materials["rollershutter_door"],
                                                                  "kepenk", 512, cift_yuz=True)})
    esya_kaydet(o, "kepenk", "rollershutter_door", {"not": "ön yüz +Z; arka düzlem z = -0,15"})
    bilgi_yaz()


def izgara_resmi(maske, boyut, renk):
    """Saydamlık maskesinden RGBA PNG: sabit renk + alfa (glTF alfası renk dokusunun 4. kanalıdır)"""
    c = maske.copy()
    w, h = c.size
    k = min(1.0, boyut / max(w, h))
    if k < 1.0:
        c.scale(int(w * k), int(h * k))
    px = np.empty(c.size[0] * c.size[1] * 4, dtype=np.float32)
    c.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    a = px[:, 0].copy()
    px[:, 0], px[:, 1], px[:, 2] = renk
    px[:, 3] = a
    c.pixels.foreach_set(px.ravel())
    yol = os.path.join(GECICI, "klima_izgara.png")
    c.filepath_raw = yol
    c.file_format = "PNG"
    c.save(filepath=yol)
    bpy.data.images.remove(c)
    img = bpy.data.images.load(yol)
    img.colorspace_settings.name = "sRGB"
    img.alpha_mode = "STRAIGHT"
    return img


# ------------------------------------------------------------------ 2. örtülü araba
def araba():
    sifirla()
    O = ice_aktar(gltf("covered_car", "1k"))
    ortu = O["covered_car"]
    tekerler = [O["covered_car_wheel_0%d" % i] for i in (1, 2, 3, 4)]
    # Kaynakta ön −Y: Z çevresinde +90° dönünce ön +X olur; merkez ve taban iki ayrıntı düzeyinde aynı
    R = Matrix.Rotation(math.pi / 2, 4, "Z")
    tum = kopya([ortu] + tekerler, R)
    lo, hi = sinirlar(tum)
    for x in tum:
        bpy.data.objects.remove(x, do_unlink=True)
    M = Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)) @ R
    m0 = kaynak_malzeme(bpy.data.materials["covered_car"], "ortu", 1024, 1024, 512)
    m1 = kaynak_malzeme(bpy.data.materials["covered_car"], "ortu", 256)
    harita0 = {"covered_car": m0}
    # lod0: örtü olduğu gibi, tekerler yarıya
    ortu0 = kopya([ortu], M)[0]
    duz_normaller(ortu0, 60.0)
    t0 = [sadelestir(t, 0.42, 40.0) for t in kopya(tekerler, M)]
    o0 = birlestir([ortu0] + t0, "ortulu_araba_lod0")
    malzemeleri_degistir(o0, harita0)
    kullanilmayan_yuvalari_sil(o0)
    # lod1: örtü ~%25, teker birkaç düzine üçgen
    ortu1 = hedefe_sadelestir(kopya([ortu], M)[0], 1150, 60.0)
    t1 = [hedefe_sadelestir(t, 85, 50.0) for t in kopya(tekerler, M)]
    o1 = birlestir([ortu1] + t1, "ortulu_araba_lod1")
    malzemeleri_degistir(o1, {"covered_car": m1})
    kullanilmayan_yuvalari_sil(o1)
    disa_aktar(o0, "ortulu_araba_lod0.glb")
    disa_aktar(o1, "ortulu_araba_lod1.glb")
    BILGI["ortulu_araba"] = {"dosyalar": ["ortulu_araba_lod0.glb", "ortulu_araba_lod1.glb"],
                             "ucgen": {"ortulu_araba_lod0.glb": ucgen(o0), "ortulu_araba_lod1.glb": ucgen(o1)},
                             "boyut": godot_boyut([o0]), "boyut_lod1": godot_boyut([o1]), "kaynak": ["covered_car"],
                             "malzemeler": ["ortu"], "not": "uzun ekseni X, ön +X; lod1 dokusu 256 piksel"}
    bilgi_yaz()


# ------------------------------------------------------------------ 3. binalar
# Kit sözlüğü. Modül: (sütun x, değişke y, satır). Sütun x, kitteki hücrenin sağ ucudur (nesne orijini);
# satır None ise katın satırı kullanılır (zemin 0, üst katlar binanın "sira" listesinden), "uzun" ise
# kat boyu pencere yığınının sırası (alt, orta, tepe). Satır r'nin kitteki yüksekliği satir_z * r'dir.
KITLER = {
    "kent": dict(
        varlik="modular_urban_apartments_facade",
        malzeme={"_plaster": "cephe", "_trim_01": "silme", "_trim_02": "kornis", "_objects": "dograma",
                 "_glass": "cam"},
        modul={"duz": (0, 0, 0), "kapi_genis": (11, 0, 0), "kepenk": (11, 0, 0), "kapi_dar": (15, 0, 0),
               "kapi_cift": (19, 0, 0), "kapi_yan": (23, 0, 0), "vitrin": (27, 0, 1), "vitrin2": (27, 2, 1),
               "pencere_genis": (11, 0, None), "pencere_dar": (15, 0, None), "pencere_cift": (19, 0, None),
               "pencere_yan": (23, 0, None), "pencere_yan2": (23, 2, None), "balkon": (27, 0, None),
               "balkon2": (27, 2, None)},
        duz=0, kose_L={3: -4, 2: -12}, kose_ayak=-20, ara_ayak=-22,
        dado=-1.0, bantlar={"silme": 3.4}, tepe=4.0, korkuluk=0.70, tepe_korkulukta=False),
    "fabrika": dict(
        varlik="modular_factory_facade",
        malzeme={"_brick_doors": "kapi", "_brick": "cephe", "_trim_01": "silme", "_windows_glass": "cam",
                 "_windows": "dograma", "_garage": "garaj"},
        modul={"duz": (-17, 0, 0), "garaj_kapi": (7, 0, 0), "garaj_kapi2": (7, 2, 0), "garaj": (-10, 0, 0),
               "garaj_cift": (0, 0, 0), "kapi_gomme_genis": (11, 0, 0), "kapi_gomme_dar": (15, 0, 0),
               "kapi_genis": (19, 0, 0), "kapi_dar": (23, 0, 0), "pencere_genis": (3, 0, None),
               "pencere_orta": (7, 0, None), "pencere_dar": (11, 0, None), "pencere_cift": (15, 0, None),
               "pencere_yan": (19, 0, None), "pencere_yan2": (19, 2, None), "yukleme": (23, 0, None),
               "uzun_genis": (-9, 0, "uzun"), "uzun_dar": (-1, 0, "uzun"), "kor_genis": (-13, 0, "uzun"),
               "kor_dar": (-5, 0, "uzun"), "zemin_pencere": (3, 0, 1), "zemin_pencere_orta": (7, 0, 1)},
        duz=-17, kose_L={3: -21, 2: -25}, kose_ayak=-29, ara_ayak=-28,
        dado=-1.0, bantlar={"silme3": 4.0, "silme2": 5.0, "silme1": 6.0}, tepe=7.0, korkuluk=0.80,
        tepe_korkulukta=True),
}
SATIR_Z = 4.0
KAT = 3.0
UST_SINIR = 40000
PARCA_SINIRI = 2200

# Bina tarifleri. Cephe şeridi soldan sağa (dışarıdan bakınca) bölmelerden oluşur; bölme =
# (zemin kat modülü, üst kat modülü ya da 3 m'lik alt bölmelerin modülleri). Yan cephelerin ikisi de
# "yan" listesini kullanır. kose: "ayak" (düz modüller, köşede pilastr) ya da "L3"/"L2" (köşede 3/2 m'lik
# sağır köşe parçası). ara_ayak: bölme sınırlarında pilastr ("zemin": yalnız zemin katta, "hepsi").
BINALAR = [
    dict(ad="bina_1", kit="kent", g=12, d=9, kat=4, kose="ayak", sira=[1, 2, 3], ara_ayak="zemin",
         boya=None, tur="kiremit renkli sıvalı apartman, zeminde üç dükkân kepengi",
         on=[("kepenk", "pencere_dar"), ("kapi_genis", "pencere_genis"), ("kepenk", "pencere_genis"),
             ("kepenk", "pencere_dar")],
         yan=[("duz", "pencere_dar"), ("duz", "duz"), ("duz", "pencere_dar")],
         arka=[("duz", "pencere_dar"), ("kapi_dar", "pencere_dar"), ("duz", "pencere_dar"), ("duz", "pencere_dar")],
         bantlar=[("silme", 1)]),
    dict(ad="bina_2", kit="kent", g=16, d=13, kat=5, kose="L2", sira=[1, 2, 2, 3], ara_ayak=None,
         boya=((0.80, 0.70, 0.55), 0.85), tur="bej sıvalı apartman, sağır köşeler, zeminde dükkânlar",
         on=[("kepenk", "pencere_cift"), ("vitrin", "pencere_genis"), ("kapi_genis", "pencere_genis"),
             ("kepenk", "pencere_cift")],
         yan=[("duz", "pencere_yan"), ("duz", "duz"), ("duz", "pencere_yan2")],
         arka=[("duz", "pencere_dar"), ("kapi_dar", "pencere_dar"), ("duz", "pencere_dar"), ("duz", "pencere_dar")],
         bantlar=[("silme", 1)]),
    dict(ad="bina_3", kit="kent", g=15, d=12, kat=3, kose="ayak", sira=[1, 3], ara_ayak="hepsi",
         boya=((0.78, 0.77, 0.73), 0.9), tur="kırık beyaz, pilastrlı alçak blok, zemin kat çarşı",
         on=[("kepenk", "pencere_genis"), ("vitrin2", "pencere_genis"), ("kapi_cift", "pencere_dar"),
             ("vitrin", "pencere_genis"), ("kepenk", "pencere_genis")],
         yan=[("duz", "pencere_dar"), ("duz", "pencere_genis"), ("duz", "pencere_genis"), ("duz", "pencere_dar")],
         arka=[("duz", "pencere_dar"), ("kapi_yan", "pencere_dar"), ("duz", "duz"), ("duz", "pencere_dar"),
               ("duz", "pencere_dar")],
         bantlar=[("silme", 1)]),
    dict(ad="bina_4", kit="fabrika", g=18, d=12, kat=4, kose="ayak", sira=[1, 1, 1], ara_ayak="hepsi",
         boya=None, tur="tuğla fabrika: garaj kapıları, üç kat boyu kemerli pencereler",
         on=[("garaj_kapi", ("uzun_dar", "uzun_dar")), ("garaj", ("uzun_genis", "uzun_genis")),
             ("kapi_gomme_genis", "uzun_dar"), ("zemin_pencere_orta", "uzun_dar")],
         yan=[("zemin_pencere_orta", "pencere_orta"), ("duz", "pencere_orta"), ("kapi_dar", "pencere_orta"),
              ("zemin_pencere_orta", "pencere_orta")],
         arka=[("garaj_cift", ("pencere_dar", "pencere_dar", "pencere_dar")), ("duz", "pencere_dar"),
               ("duz", "pencere_dar"), ("kapi_genis", "pencere_dar")],
         bantlar=[("silme3", 1)]),
    dict(ad="bina_5", kit="fabrika", g=10, d=10, kat=6, kose="L2", sira=[1, 1, 3, 1, 2], ara_ayak=None,
         boya=None, tur="tuğla depo/ofis kulesi, üst katta kemerli pencereler",
         on=[("kapi_genis", "pencere_genis"), ("zemin_pencere", "pencere_genis")],
         yan=[("zemin_pencere_orta", "pencere_orta"), ("zemin_pencere_orta", "pencere_orta")],
         arka=[("kapi_dar", "pencere_yan"), ("duz", "pencere_yan2")],
         bantlar=[("silme3", 1), ("silme1", 3), ("silme2", 5)]),
]


class Kit:
    """İçe aktarılmış modüler kit: parçalar orijinlerine göre dizinlenir, sadeleştirilmiş ağlar önbelleğe alınır"""

    def __init__(self, ad):
        self.ad = ad
        self.t = KITLER[ad]
        self.nesne = {n: o for n, o in ice_aktar(gltf(self.t["varlik"], "2k")).items() if o.type == "MESH"}
        self.konum = {}
        for o in self.nesne.values():
            o.hide_render = True
        for n, o in self.nesne.items():
            k = (round(o.location.x, 2), round(o.location.y, 2), round(o.location.z, 2))
            self.konum.setdefault(k, []).append(n)
        self._ag = {}

    def hucre(self, x, y, z, onek=None):
        ns = sorted(self.konum.get((round(x, 2), round(y, 2), round(z, 2)), []))
        return [n for n in ns if onek is None or n.startswith(onek)]

    def parca_genisligi(self, ad):
        return round(-min(v.co.x for v in self.nesne[ad].data.vertices))

    def genislik(self, x, y, z):
        duvar = [n for n in self.hucre(x, y, z) if n.startswith("wall_")]
        o = self.nesne[duvar[0]]
        return round(-min(v.co.x for v in o.data.vertices))

    def ag(self, ad, kalite="tam", oran=1.0):
        """Parçanın yerel (orijine göre) ağı: düzlemsel eritilmiş; kalite "sade" ise ayrıca sadeleştirilmiş,
        "dilimN" ise üstten N cm'lik dilim (korkuluğun dış yüzü için)"""
        k = (ad, kalite, round(oran, 3))
        if k in self._ag:
            return self._ag[k]
        me = self.nesne[ad].data.copy()
        erit(me)
        if len(me.polygons) > PARCA_SINIRI:      # tek parça çok ağırsa (kemerli pencere tepesi) kırpılır
            me = _sade_ag(me, PARCA_SINIRI / len(me.polygons))
        if kalite == "sade" and oran < 1.0:
            me = _sade_ag(me, oran)
        elif kalite.startswith("dilim"):
            p = int(kalite[5:]) / 100.0
            z1 = max(v.co.z for v in me.vertices)
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                                   plane_co=(0, 0, z1 - p), plane_no=(0, 0, 1), clear_inner=True)
            bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, -(z1 - p)))
            bm.to_mesh(me)
            bm.free()
        self._ag[k] = me
        return me


def _sade_ag(me, oran):
    o = bpy.data.objects.new("_gecici", me)
    sahne().collection.objects.link(o)
    md = o.modifiers.new("sadelestir", "DECIMATE")
    md.ratio = oran
    md.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    yeni = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o, do_unlink=True)
    return yeni


def kepenk_parcasi(kit):
    """Kepengi kentsel kitin geniş kapı boşluğuna oturtur: kapı nesnesinin kutusuna ölçeklenir, arka düzlemi
    duvar düzleminde (yerel koordinat: hücrenin sağ ucu x = 0)"""
    O = ice_aktar(gltf("rollershutter_door", "1k"))
    k = O["rollershutter_door"]
    kapi = kit.nesne["door_centered_large_01"]
    xs = [v.co.x for v in kapi.data.vertices]
    zs = [v.co.z for v in kapi.data.vertices]
    me = k.data.copy()
    klo, khi = sinirlar([k])
    S = Matrix.Diagonal(((max(xs) - min(xs)) / (khi.x - klo.x), 1.0, (max(zs) - min(zs)) / (khi.z - klo.z), 1.0))
    me.transform(Matrix.Translation(((max(xs) + min(xs)) / 2, 0.0, min(zs))) @ S @
                 Matrix.Translation((-(klo.x + khi.x) / 2, -khi.y, -klo.z)) @ k.matrix_world)
    o = bpy.data.objects.new("kepenk_parca", me)
    sahne().collection.objects.link(o)
    o.hide_render = True
    kit.nesne["kepenk_parca"] = o
    for x in O.values():
        x.hide_render = True


def bina_kur(b, kit, oran_arka, oran_on):
    """Tarife göre parçaları yerleştirir; (birleşik nesne, çatı yüksekliği) verir"""
    t = kit.t
    W, D, N = b["g"], b["d"], b["kat"]
    H = KAT * N
    p = t["korkuluk"]
    kose = b["kose"]
    a = 0 if kose == "ayak" else int(kose[1:])
    parcalar = []

    dokum = {}      # NNSIM_DOKUM=1 ortam değişkeniyle cephe ve parça türüne göre üçgen dökümü yazılır

    def koy(ad, M, kalite="tam", oran=1.0):
        if ad in kit.nesne:
            me = kit.ag(ad, kalite, oran)
            parcalar.append((me, M))
            k = (taraf_simdi[0], ad.split("_")[0])
            dokum[k] = dokum.get(k, 0) + len(me.polygons)

    def kalite(ad, on):
        """Duvarlar yalnız eritilir (kemerli ağır duvarlar arka ve yanlarda sadeleşir); pencere, kapı ve
        saçaklar ön cephede tam, ötekilerde sadeleşir"""
        oran = oran_on if on else oran_arka
        if ad.startswith("wall_") and (on or len(kit.ag(ad).polygons) < 200):
            return "tam", 1.0
        return ("sade" if oran < 1.0 else "tam"), oran

    def tepe_z(ad):
        return H + p - max(v.co.z for v in kit.ag(ad).vertices) if t["tepe_korkulukta"] else H

    seritler = [(Vector((-W / 2, 0, 0)), 0, W, "on"), (Vector((W / 2, 0, 0)), 90, D, "yan"),
                (Vector((W / 2, D, 0)), 180, W, "arka"), (Vector((-W / 2, D, 0)), 270, D, "yan")]
    taraf_simdi = [""]
    for org, aci, L, taraf in seritler:
        taraf_simdi[0] = taraf if taraf != "yan" else ("sag" if aci == 90 else "sol")
        S = Matrix.Translation(org) @ Matrix.Rotation(math.radians(aci), 4, "Z")
        on = taraf == "on"
        pkal, poran = kalite("crown", on)

        def T(u, z):
            return S @ Matrix.Translation((u, 0.0, z))

        # köşe (şeridin sol ucu u = 0)
        if a:
            kx = t["kose_L"][a]
            for f in range(N):
                for n in kit.hucre(kx, 0, 0, "wall_"):
                    koy(n, T(a, KAT * f))
            for n in kit.hucre(kx, 0, t["dado"], "dado"):
                koy(n, T(a, 0))
            for bant, f in b["bantlar"]:
                for n in kit.hucre(kx, 0, t["bantlar"][bant]):
                    koy(n, T(a, KAT * f))
            for n in kit.hucre(kx, 0, t["tepe"]):
                koy(n, T(a, tepe_z(n)), pkal, poran)
            if t["tepe_korkulukta"]:
                for n in kit.hucre(kx, 0, 0, "wall_"):
                    koy(n, T(a, H), "dilim%d" % round(p * 100))
        else:
            kx = t["kose_ayak"]
            for f in range(N):
                for n in kit.hucre(kx, 0, 0, "wall_"):
                    koy(n, T(0, KAT * f))
            for n in kit.hucre(kx, 0, t["dado"], "dado"):
                koy(n, T(0, 0))
            for bant, f in b["bantlar"]:
                for n in kit.hucre(kx, 0, t["bantlar"][bant]):
                    koy(n, T(0, KAT * f))
            for n in kit.hucre(kx, 0, t["tepe"]):
                koy(n, T(0, tepe_z(n)), pkal, poran)
            if t["tepe_korkulukta"]:
                for n in kit.hucre(kx, 0, 0, "wall_"):
                    koy(n, T(0, H), "dilim%d" % round(p * 100))

        # bölmeler
        u = float(a)
        bolmeler = b[taraf]
        for i, (zemin, ust) in enumerate(bolmeler):
            mx, my, ms = t["modul"][zemin]
            zr = 0 if ms is None else ms
            w = kit.genislik(mx, my, SATIR_Z * zr)
            # zemin kat
            for n in kit.hucre(mx, my, SATIR_Z * zr):
                if zemin == "kepenk" and n.startswith("door_"):
                    n = "kepenk_parca"
                koy(n, T(u + w, 0.0), *kalite(n, on))
            # Hücrenin kendi süpürgeliği (kapı boşluklu) yalnız genişliği tutuyorsa; yoksa düz süpürgelik
            dado = [n for n in (kit.hucre(mx, my, t["dado"], "dado") or kit.hucre(mx, 0, t["dado"], "dado"))
                    if kit.parca_genisligi(n) == w]
            if not dado:
                dado = kit.hucre(t["duz"], 0, t["dado"], "dado") * (w // 3)
                dado = [(n, 3 * (k + 1) - w) for k, n in enumerate(dado)]
            else:
                dado = [(n, 0) for n in dado]
            for n, kay in dado:
                koy(n, T(u + w + kay, 0.0))
            # üst katlar
            alt = list(ust) if isinstance(ust, tuple) else [ust] * (w // 3)
            for f in range(1, N):
                for k, mod in enumerate(alt):
                    ux, uy, us = t["modul"][mod]
                    if us == "uzun":
                        r = 1 if f == 1 else (5 if f == N - 1 else 2)
                    elif us is not None:
                        r = us
                    else:
                        r = b["sira"][f - 1]
                    if mod == "duz":
                        r = 0
                    for n in kit.hucre(ux, uy, SATIR_Z * r):
                        koy(n, T(u + 3 * (k + 1), KAT * f), *kalite(n, on))
            # bantlar, saçak ve korkuluk dilimi: 3 m'lik düz parçalar
            for k in range(w // 3):
                uu = u + 3 * (k + 1)
                for bant, f in b["bantlar"]:
                    for n in kit.hucre(t["duz"], 0, t["bantlar"][bant]):
                        koy(n, T(uu, KAT * f))
                for n in kit.hucre(t["duz"], 0, t["tepe"]):
                    koy(n, T(uu, tepe_z(n)), pkal, poran)
                if t["tepe_korkulukta"]:
                    for n in kit.hucre(t["duz"], 0, 0, "wall_"):
                        koy(n, T(uu, H), "dilim%d" % round(p * 100))
            u += w
            # bölme sınırında pilastr
            if b["ara_ayak"] and i < len(bolmeler) - 1:
                ax = t["ara_ayak"]
                katlar = range(N) if b["ara_ayak"] == "hepsi" else range(1)
                for f in katlar:
                    for n in kit.hucre(ax, 0, 0, "wall_"):
                        koy(n, T(u, KAT * f))
                for n in kit.hucre(ax, 0, t["dado"], "dado"):
                    koy(n, T(u, 0))
                for bant, f in b["bantlar"]:
                    if b["ara_ayak"] == "hepsi" or f == 1:
                        for n in kit.hucre(ax, 0, t["bantlar"][bant]):
                            koy(n, T(u, KAT * f))
                if b["ara_ayak"] == "hepsi":
                    for n in kit.hucre(ax, 0, t["tepe"]):
                        koy(n, T(u, tepe_z(n)), pkal, poran)
                    if t["tepe_korkulukta"]:
                        for n in kit.hucre(ax, 0, 0, "wall_"):
                            koy(n, T(u, H), "dilim%d" % round(p * 100))
        if abs(u - (L - a)) > 1e-6:
            raise ValueError("%s %s cephesi %.1f m, beklenen %.1f m" % (b["ad"], taraf, u + a, L))

    if os.environ.get("NNSIM_DOKUM"):
        for k in sorted(dokum):
            print("DÖKÜM %s %-6s %-8s %6d" % (b["ad"], k[0], k[1], dokum[k]))
    nesneler = []
    for me, M in parcalar:
        c = me.copy()
        c.transform(M)
        o = bpy.data.objects.new("parca", c)
        sahne().collection.objects.link(o)
        nesneler.append(o)
    nesneler.append(cati_ve_korkuluk(W, D, H, p))
    o = birlestir(nesneler, b["ad"] + "_lod0")
    duz_normaller(o, 30.0)
    return o, H + (p if t["tepe_korkulukta"] else max(p, 0.75))


def cati_ve_korkuluk(W, D, H, p, t=0.25):
    """Düz çatı (z = H) ve korkuluğun iç yüzleri ile üst başlığı; "cati" malzemesi, UV metre/3"""
    bm = bmesh.new()
    bm.loops.layers.uv.new("UVMap")
    dis = [(-W / 2, 0), (W / 2, 0), (W / 2, D), (-W / 2, D)]
    ic = [(-W / 2 + t, t), (W / 2 - t, t), (W / 2 - t, D - t), (-W / 2 + t, D - t)]
    zt = H + p

    def yuz(pts):
        return bm.faces.new([bm.verts.new(q) for q in pts])

    yuz([(x, y, H) for x, y in ic])                     # çatı döşemesi (yukarı bakar)
    for i in range(4):
        a0, a1 = ic[i], ic[(i + 1) % 4]
        yuz([(a1[0], a1[1], H), (a0[0], a0[1], H), (a0[0], a0[1], zt), (a1[0], a1[1], zt)])  # iç yüz
        d0, d1 = dis[i], dis[(i + 1) % 4]
        yuz([(d0[0], d0[1], zt), (d1[0], d1[1], zt), (a1[0], a1[1], zt), (a0[0], a0[1], zt)])  # başlık
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:                  # yatay yüzler yukarı, korkuluğun iç yüzleri çatıya baksın
        c = f.calc_center_median()
        if abs(f.normal.z) > 0.5:
            if f.normal.z < 0:
                f.normal_flip()
        else:
            ice = Vector((0 - c.x, D / 2 - c.y, 0))
            if f.normal.dot(ice) < 0:
                f.normal_flip()
    me = bpy.data.meshes.new("cati")
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:            # UV: yatay yüzlerde (x, y), düşey yüzlerde (yatay, z); 3 m'de bir tekrar
        n = poly.normal
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if abs(n.z) > 0.5:
                me.uv_layers[0].data[li].uv = (co.x / 3.0, co.y / 3.0)
            else:
                yatay = co.x if abs(n.y) > 0.5 else co.y
                me.uv_layers[0].data[li].uv = (yatay / 3.0, co.z / 3.0)
    me.materials.append(bpy.data.materials.get("cati") or cati_malzemesi())
    o = bpy.data.objects.new("cati", me)
    sahne().collection.objects.link(o)
    return o


def cati_malzemesi():
    k = os.path.join(DOKULAR, "concrete_floor_02", "concrete_floor_02_%s_1k.jpg")
    if os.path.exists(k % "diff"):
        imgs = []
        for tur, uzay in (("diff", "sRGB"), ("nor_gl", "Non-Color"), ("arm", "Non-Color")):
            im = bpy.data.images.load(k % tur, check_existing=True)
            im.colorspace_settings.name = uzay
            imgs.append(kucult(im, 512, uzay))
        return malzeme("cati", *imgs)
    return malzeme("cati", taban=(0.32, 0.32, 0.31), puruz=0.9)


def parlaklik(m):
    """Malzemenin renk dokusunun ortalama parlaklığı (boyamada referans)"""
    img = resimler(m)["renk"]
    px = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    return float((px.reshape(-1, 4)[:, :3] @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)).mean())


def bina_malzemeleri(o, kit, b):
    """Kit malzemeleri oyun malzemelerine çevrilir (dokular küçültülür, sıva binaya göre boyanır)"""
    yeni = {}
    for m in list(o.data.materials):
        if m is None or m.get("oyun_adi"):
            continue
        hedef = next((v for k, v in kit.t["malzeme"].items() if k in m.name), None)
        if hedef is None and m.name.startswith("rollershutter_door"):
            hedef = "kepenk"
        if hedef is None or m.name in yeni:
            continue
        boya = None
        if b["boya"] is not None and hedef in ("cephe", "silme"):
            boya = (*b["boya"], parlaklik(next(x for x in o.data.materials if x and "_plaster" in x.name)))
        if hedef == "cam":      # kitin yarı saydam camı yerine koyu, parlak, opak cam
            yeni[m.name] = malzeme("cam", taban=(0.018, 0.022, 0.027), puruz=0.06)
        elif hedef == "cephe":
            yeni[m.name] = kaynak_malzeme(m, "cephe", 1024, boya=boya)
        elif hedef == "silme":
            yeni[m.name] = kaynak_malzeme(m, "silme", 1024, 1024, 512, boya=boya)
        elif hedef in ("kepenk", "kapi"):
            yeni[m.name] = kaynak_malzeme(m, hedef, 512)
        else:
            yeni[m.name] = kaynak_malzeme(m, hedef, 1024, 1024, 512)
    malzemeleri_degistir(o, yeni)
    kullanilmayan_yuvalari_sil(o)



# ------------------------------------------------------------------ 3b. uzak bina (lod1): kutu + pişmiş atlas
def atlas_yerlesimi(dikdortgenler, boyut=2048, bosluk=8):
    """Raf yerleşimi: en büyük ölçeği (piksel/metre) ikili aramayla bulur; (ölçek, {ad: (x, y, w, h)})"""
    def dene(s):
        x = y = raf = 0
        yer = {}
        for ad, w, h in sorted(dikdortgenler, key=lambda r: -r[2]):
            pw, ph = int(math.ceil(w * s)), int(math.ceil(h * s))
            if x + pw + bosluk > boyut:
                x, y, raf = 0, y + raf + bosluk, 0
            if pw + bosluk > boyut or y + ph + bosluk > boyut:
                return None
            yer[ad] = (x + bosluk // 2, y + bosluk // 2, pw, ph)
            x += pw + bosluk
            raf = max(raf, ph)
        return yer
    lo, hi = 1.0, 400.0
    for _ in range(40):
        orta = (lo + hi) / 2
        if dene(orta):
            lo = orta
        else:
            hi = orta
    return lo, dene(lo)


def cycles_hazirla():
    sc = sahne()
    sc.render.engine = "CYCLES"
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for tur in ("METAL", "CUDA", "OPTIX", "HIP", "ONEAPI"):
            try:
                prefs.compute_device_type = tur
                prefs.get_devices()
                if any(d.type == tur for d in prefs.devices):
                    for d in prefs.devices:
                        d.use = d.type == tur
                    sc.cycles.device = "GPU"
                    break
            except TypeError:
                continue
    except KeyError:
        pass
    sc.cycles.samples = 48
    sc.cycles.use_denoising = False
    w = bpy.data.worlds.get("pisirme") or bpy.data.worlds.new("pisirme")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 1.0, 1.0, 1.0)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sc.world = w


def lod1_pisir(o0, b, Ht):
    """lod0'ı kutunun atlasına pişirir: renk × gökyüzü görünürlüğü (girintiler ve saçak altı koyulaşır)"""
    W, D = b["g"], b["d"]
    s, yer = atlas_yerlesimi([("on", W, Ht), ("arka", W, Ht), ("sag", D, Ht), ("sol", D, Ht), ("cati", W, D)])
    boy = 2048
    yuzler = {   # köşeler soldan sağa, alttan üste (dışarıdan bakınca)
        "on": [(-W / 2, 0, 0), (W / 2, 0, 0), (W / 2, 0, Ht), (-W / 2, 0, Ht)],
        "sag": [(W / 2, 0, 0), (W / 2, D, 0), (W / 2, D, Ht), (W / 2, 0, Ht)],
        "arka": [(W / 2, D, 0), (-W / 2, D, 0), (-W / 2, D, Ht), (W / 2, D, Ht)],
        "sol": [(-W / 2, D, 0), (-W / 2, 0, 0), (-W / 2, 0, Ht), (-W / 2, D, Ht)],
        "cati": [(-W / 2, 0, Ht), (W / 2, 0, Ht), (W / 2, D, Ht), (-W / 2, D, Ht)],
    }
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    for ad, pts in yuzler.items():
        f = bm.faces.new([bm.verts.new(q) for q in pts])
        x, y, pw, ph = yer[ad]
        for lp, (du, dv) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            lp[uv].uv = ((x + du * pw) / boy, (y + dv * ph) / boy)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(b["ad"] + "_lod1")
    bm.to_mesh(me)
    bm.free()
    o1 = bpy.data.objects.new(b["ad"] + "_lod1", me)
    sahne().collection.objects.link(o1)
    img = bpy.data.images.new(b["ad"] + "_atlas", boy, boy, alpha=False)
    img.generated_color = (0.5, 0.5, 0.5, 1.0)
    m = bpy.data.materials.new("pisirme_" + b["ad"])
    m.use_nodes = True
    n = m.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = img
    m.node_tree.nodes.active = n
    me.materials.append(m)
    # Cam pişirmede koyu mavi-gri görünsün (uzaktan gökyüzünü yansıtan pencere)
    cam = next((x for x in o0.data.materials if x and x.name.startswith("cam")), None)
    eski = None
    if cam is not None:
        bb = bsdf(cam)
        eski = tuple(bb.inputs["Base Color"].default_value)
        bb.inputs["Base Color"].default_value = (0.09, 0.105, 0.12, 1.0)
    # Metal yüzeylerin dağınık rengi yoktur: pişirme süresince metallik 0 (kepenk, garaj kapısı siyah çıkmasın)
    metaller = []
    for mt in {x for x in o0.data.materials if x is not None}:
        sk = bsdf(mt).inputs["Metallic"]
        metaller.append((mt, sk.links[0].from_socket if sk.is_linked else None, sk.default_value))
        if sk.is_linked:
            mt.node_tree.links.remove(sk.links[0])
        sk.default_value = 0.0
    for x in sahne().objects:
        x.select_set(x in (o0, o1))
        if x not in (o0, o1):
            x.hide_render = True
    o0.hide_render = False
    o1.hide_render = False
    bpy.context.view_layer.objects.active = o1
    cycles_hazirla()
    bk = sahne().render.bake
    bk.use_selected_to_active = True
    bk.cage_extrusion = 0.75
    bk.max_ray_distance = 0.0
    bk.margin = 8
    bk.use_clear = True
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR", "DIRECT", "INDIRECT"}, use_selected_to_active=True,
                        cage_extrusion=0.75, margin=8)
    if cam is not None:
        bsdf(cam).inputs["Base Color"].default_value = eski
    for mt, kaynak, deger in metaller:
        sk = bsdf(mt).inputs["Metallic"]
        sk.default_value = deger
        if kaynak is not None:
            mt.node_tree.links.new(kaynak, sk)
    yol = os.path.join(GECICI, b["ad"] + "_atlas.jpg")
    img.filepath_raw = yol
    img.file_format = "JPEG"
    img.save(filepath=yol, quality=90)
    atlas = bpy.data.images.load(yol)
    me.materials[0] = malzeme("cephe", atlas, puruz=0.88)
    o0.hide_render = True
    o1.hide_render = True
    return o1, s


def binalar():
    sifirla()
    kitler = {}
    for b in BINALAR:
        if b["kit"] not in kitler:
            kitler[b["kit"]] = Kit(b["kit"])
            if b["kit"] == "kent":
                kepenk_parcasi(kitler["kent"])
    for b in BINALAR:
        if SECILI_BINALAR and b["ad"] not in SECILI_BINALAR:
            continue
        kit = kitler[b["kit"]]
        # Üçgen sınırı aşılırsa sırayla: arka/yan pencereler, sonra ön cephe pencereleri de sadeleşir
        for oran_arka, oran_on in ((0.35, 1.0), (0.24, 1.0), (0.24, 0.85), (0.2, 0.75), (0.17, 0.65),
                                   (0.12, 0.55), (0.1, 0.45)):
            o, Ht = bina_kur(b, kit, oran_arka, oran_on)
            n = ucgen(o)
            print("BİNA %s arka oranı %.2f ön oranı %.2f → %d üçgen" % (b["ad"], oran_arka, oran_on, n))
            if n <= UST_SINIR:
                break
            bpy.data.objects.remove(o, do_unlink=True)
        else:
            raise RuntimeError("%s üçgen sınırına sığmadı" % b["ad"])
        bina_malzemeleri(o, kit, b)
        disa_aktar(o, b["ad"] + "_lod0.glb")
        malzemeler0 = [m.name for m in o.data.materials if m]
        boyut0 = godot_boyut([o])
        o1, olcek = lod1_pisir(o, b, Ht)
        disa_aktar(o1, b["ad"] + "_lod1.glb")
        BILGI[b["ad"]] = {
            "dosyalar": [b["ad"] + "_lod0.glb", b["ad"] + "_lod1.glb"],
            "ucgen": {b["ad"] + "_lod0.glb": ucgen(o), b["ad"] + "_lod1.glb": ucgen(o1)},
            "boyut": boyut0, "boyut_lod1": godot_boyut([o1]),
            "genislik": b["g"], "derinlik": b["d"], "yukseklik": round(Ht, 2), "kat": b["kat"],
            "kaynak": [KITLER[b["kit"]]["varlik"]] + (["rollershutter_door"] if any(
                z == "kepenk" for z, _ in b["on"] + b["yan"] + b["arka"]) else []),
            "malzemeler": malzemeler0, "lod1_atlas": "2048 piksel, %.0f piksel/metre" % olcek,
            "tur": b["tur"],
        }
        bilgi_yaz()



# ------------------------------------------------------------------ 5. önizleme
ESYA_SIRASI = ESYA_ADLARI + ["ortulu_araba_lod0", "ortulu_araba_lod1"]


def onizleme():
    """Üç şerit ayrı ayrı çizilir ve alt alta eklenir: lod0 binalar, lod1 kutular, sokak eşyaları"""
    sifirla()
    sc = sahne()
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "AgX"
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass
    # Işık: gökyüzü HDRI'si + güneş; kameraya düz açık gri arka plan
    w = bpy.data.worlds.new("onizleme")
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    hdr = os.path.join(os.path.dirname(OUT), "gokyuzu", "kloofendal_48d_partly_cloudy_puresky_2k.hdr")
    if os.path.exists(hdr):
        env = nt.nodes.new("ShaderNodeTexEnvironment")
        env.image = bpy.data.images.load(hdr)
        nt.links.new(env.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.9
    duz = nt.nodes.new("ShaderNodeBackground")
    duz.inputs["Color"].default_value = (0.78, 0.79, 0.8, 1.0)
    lp = nt.nodes.new("ShaderNodeLightPath")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(bg.outputs[0], mix.inputs[1])
    nt.links.new(duz.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], nt.nodes["World Output"].inputs["Surface"])
    sc.world = w
    gunes = bpy.data.objects.new("gunes", bpy.data.lights.new("gunes", "SUN"))
    sc.collection.objects.link(gunes)
    gunes.rotation_euler = (math.radians(48), 0, math.radians(-38))
    gunes.data.energy = 3.2
    gunes.data.angle = math.radians(1.5)
    zm = malzeme("zemin_onizleme", taban=(0.46, 0.46, 0.45), puruz=0.95)
    yazi_m = malzeme("yazi", taban=(0.015, 0.015, 0.015), puruz=0.9)

    def yukle(dosya, x, y=0.0):
        objs = list(ice_aktar(os.path.join(OUT, dosya)).values())
        for o in objs:
            if o.parent is None:
                o.location.x += x
                o.location.y += y
        return [o for o in objs if o.type == "MESH"]

    def yazi(metin, konum, boy, rot):
        cu = bpy.data.curves.new("yazi", "FONT")
        cu.body = metin
        cu.size = boy
        cu.align_x = "CENTER"
        o = bpy.data.objects.new("yazi", cu)
        o.location = konum
        o.rotation_euler = rot
        o.data.materials.append(yazi_m)
        sc.collection.objects.link(o)
        return o

    yon = Vector((-0.30, -1.0, 0.36)).normalized()         # hedeften kameraya: önden, biraz soldan ve yukarıdan
    rot = (-yon).to_track_quat("-Z", "Y").to_euler()
    kam = bpy.data.objects.new("kamera", bpy.data.cameras.new("kamera"))
    sc.collection.objects.link(kam)
    sc.camera = kam
    kam.data.type = "ORTHO"
    kam.data.sensor_fit = "HORIZONTAL"
    kam.rotation_euler = rot
    R = rot.to_matrix()

    def serit(objs, ek, genislik, yukseklik, dosya, pay=0.04):
        """Yalnız bu şeridin nesneleri görünür; kamera onları kaplayacak biçimde yerleşir"""
        for o in sc.objects:
            if o.type in ("MESH", "FONT"):
                o.hide_render = o not in objs and o not in ek
        pts = [R.transposed() @ (o.matrix_world @ v.co) for o in objs if o.type == "MESH" for v in o.data.vertices]
        xs, ys, zs = [p.x for p in pts], [p.y for p in pts], [p.z for p in pts]
        dx, dy = max(xs) - min(xs), max(ys) - min(ys)
        merkez = Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2 - dy * 0.02, max(zs) + 200.0))
        kam.location = R @ merkez
        kam.data.ortho_scale = max(dx, dy * genislik / yukseklik) * (1 + 2 * pay)
        kam.data.clip_end = 2000.0
        sc.render.resolution_x, sc.render.resolution_y = genislik, yukseklik
        sc.render.filepath = os.path.join(GECICI, dosya)
        bpy.ops.render.render(write_still=True)
        return sc.render.filepath

    # 1. sıra: lod0 binalar, 2. sıra: lod1 kutular (aynı yerlerde, ayrı çizilir), 3. sıra: eşyalar
    binalar_ = [b for b in BINALAR if os.path.exists(os.path.join(OUT, b["ad"] + "_lod0.glb"))]
    x = 0.0
    sira0, sira1, yazilar0, yazilar1 = [], [], [], []
    for b in binalar_:
        x += b["g"] / 2
        sira0 += yukle(b["ad"] + "_lod0.glb", x, 0.0)
        sira1 += yukle(b["ad"] + "_lod1.glb", x, 400.0)
        yazilar0.append(yazi(b["ad"], (x, -4.5, 0.6), 1.7, rot))
        yazilar1.append(yazi(b["ad"] + "  lod1", (x, 395.5, 0.6), 1.7, rot))
        x += b["g"] / 2 + 9.0
    esyalar_, yazilar2 = [], []
    x = 0.0
    for ad in ESYA_SIRASI:
        if not os.path.exists(os.path.join(OUT, ad + ".glb")):
            continue
        objs = yukle(ad + ".glb", 0.0, 800.0)
        lo, hi = sinirlar(objs)
        for o in objs:
            if o.parent is None:
                o.location.x += x - lo.x
        esyalar_ += objs
        yazilar2.append(yazi(ad, (x + (hi.x - lo.x) / 2, 800.0 + lo.y - 0.6, 0.08), 0.22, rot))
        x += (hi.x - lo.x) + 0.6
    for yy in (0.0, 400.0, 800.0):
        bpy.ops.mesh.primitive_plane_add(size=600, location=(0, yy + 100, 0))
        bpy.context.object.data.materials.append(zm)
    zeminler = [o for o in sc.objects if o.name.startswith("Plane")]
    parcalar = [serit(sira0, yazilar0 + zeminler, 1600, 420, "s0.png"),
                serit(sira1, yazilar1 + zeminler, 1600, 250, "s1.png"),
                serit(esyalar_, yazilar2 + zeminler, 1600, 230, "s2.png")]
    # alt alta ekle (Blender resimlerinde ilk satır alttadır)
    katmanlar = []
    for yol in reversed(parcalar):
        im = bpy.data.images.load(yol)
        px = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32)
        im.pixels.foreach_get(px)
        katmanlar.append(px.reshape(im.size[1], im.size[0], 4))
    tum = np.concatenate(katmanlar, axis=0)
    out = bpy.data.images.new("sehir_onizleme", tum.shape[1], tum.shape[0], alpha=False)
    out.pixels.foreach_set(tum.ravel())
    os.makedirs(os.path.dirname(ONIZLEME), exist_ok=True)
    out.filepath_raw = ONIZLEME
    out.file_format = "PNG"
    out.save()
    print("ÖNİZLEME", ONIZLEME, tum.shape[1], "x", tum.shape[0])


# ------------------------------------------------------------------ ana akış
if "esya" in SECIM:
    esyalar()
if "araba" in SECIM:
    araba()
if "bina" in SECIM:
    binalar()
if "onizleme" in SECIM:
    onizleme()
shutil.rmtree(GECICI, ignore_errors=True)
print("BİTTİ")
