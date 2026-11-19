# NN-SIM · Poly Haven bitki modellerini oyuna hazırlar: ağaçlar, çalılar, çimen (Blender 5.x)
#
# Kaynak: Poly Haven (https://polyhaven.com), hepsi CC0 (kamu malı, atıf gerekmez):
#   tree_small_02   Tree Small 02 (Rico Cilliers)                                  -> agac_ince
#   jacaranda_tree  Jacaranda Tree (Rico Cilliers, Rob Tuytel)                     -> agac_genis
#   island_tree_02  Island Tree 02 (Rob Tuytel, Rico Cilliers)                     -> agac_zeytin
#   fir_tree_01     Fir Tree 01, "a" ağacı (Rob Tuytel, Rico Cilliers)             -> agac_cam
#   shrub_02        Shrub 02, "a" çalısı (Rico Cilliers)                           -> cali_1
#   shrub_04        Shrub 04, dört fidan bir öbekte (Rico Cilliers)                -> cali_2
#   searsia_lucida  Searsia Lucida, "c" çeşidi (James Ray Cock, Jenelle van Heerden) -> cali_3
#   grass_medium_01 Grass Medium 01 (Rob Tuytel, Rico Cilliers)                    -> cimen_kart, cimen_kart_kuru
#   İndirilen dosyalar (glTF, dokular ve ayrıca indirilen alfa haritaları, kuru çimen dokusu):
#   tools/blender/kaynak/polyhaven/<varlık>/ (depoya girmez; indirme komutları:
#   tools/blender/kaynak/polyhaven_bitki.md). Poly Haven'ın glTF'lerinde yaprak dokuları JPG
#   olduğundan saydamlık yoktur; ayrı indirilen alfa haritası renk dokusuyla birleştirilir.
#
# Yapılanlar:
#   1. Yapraklar gövde ve dallardan malzemeye göre ayrılır. Her yaprak (ya da yaprak kartı) UV
#      adasının yönlü sınır kutusunu kaplayan tek bir düz dörtgene çevrilir; yaprağın biçimini alfa
#      dokusu verir. Yaprakların rastgele bir alt kümesi tutulur ve tutulan her kart kendi merkezi
#      çevresinde 1/sqrt(tutulan oran) kadar büyütülür: taç aynı ölçüde dolu görünür, biçimi korunur.
#      Çamın iğneleri tek tek geometri olduğundan iğneler sürgünlerine göre öbeklenir; her sürgüne
#      Poly Haven atlasındaki hazır sürgün resimlerinden biriyle bir kart konur.
#   2. Gövde ve dallar: küçük dal parçaları atılır, kalanlar Decimate (collapse) ile sadeleştirilir;
#      bütün kabuk malzemeleri Cycles ile yeni bir UV'ye tek bir "kabuk" dokusu olarak pişirilir.
#   3. Ağaçlar: lod0 (yakın, ≤ 25 000 üçgen), lod1 (orta, ≤ 5 000 üçgen), uzak (lod0'ın yandan,
#      saydam arka planla render edilmiş RGBA görüntüsünü taşıyan, gövde ekseninde 60°'de kesişen
#      3 dikey, çift yüzlü dörtgen, 6 üçgen). Çalılar: lod0 (≤ 6 000 üçgen) ve uzak (2 dörtgen, 90°).
#      Yaprak kartlarının ön yüzü taçtan dışa bakar, normalleri taç elipsoidinin dışa doğrultusuna
#      eğiktir; köşe rengi (COLOR_0) tacın içinde ve altında koyulaşan ortam gölgesidir.
#   4. Çimen: grass_medium_01 öbekleri ~0,6 m'lik bir tutamda toplanıp yandan render edilir ve 60°'de
#      kesişen 3 dikey dörtgene konur (6 üçgen, çift yüzlü). Kuru sürüm Poly Haven'ın kuru çimen
#      dokusuyla (dry_diff) render edilir ve biraz daha sarartılır.
#   5. Malzeme adları: "yaprak", "kabuk", "uzak", "cimen"; hepsi çift yüzlü. Yaprak, uzak, çimen ve
#      çalıların kabuğu (yaprakla aynı atlası kullanır) glTF alphaMode MASK (eşik 0,4). Dokular
#      ≤ 1024 px: saydam olanlar PNG, ötekiler JPG. Saydam piksellerin rengi çevre renkle doldurulur
#      (mipmap'te yaprak kenarları kararmasın).
#   6. Koordinatlar: glTF/Godot, +Y yukarı, metre; taban y = 0, gövdenin dibi (çalıda öbeğin ortası)
#      orijinde. Oyun her örneğe rastgele dönüş ve ±%20 ölçek verir.
#   Çıktılar: shell/assets/modeller/{agac_*,cali_*,cimen_kart*}.glb ve bitki_bilgi.json (dosyalar,
#   üçgen sayıları, boy, taç yarıçapı, kaynak); önizleme: reports/ekran/bitki_onizleme.png
#   (üstte lod0'lar, ortada lod1'ler ve çimen kartları, altta uzak görüntüler).
#
# Çalıştırma (M4 Pro'da ~1,5 dakika; en çok bellek çamın kaynağını açarken, ~6 GB):
#   /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/bitki.py -- tools/blender/kaynak/polyhaven shell/assets/modeller \
#       reports/ekran/bitki_onizleme.png
#   İsteğe bağlı "--yalniz agac_cam,cimen": yalnızca adı verilenleri üretir (bitki_bilgi.json'daki
#   ötekiler korunur, önizleme klasördeki dosyalardan yapılır).

import json
import math
import os
import shutil
import sys
import tempfile
import time

import bpy
import numpy as np
from mathutils import Matrix
from mathutils.kdtree import KDTree

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
YALNIZ = None
konum = []
i = 0
while i < len(argv):
    a = argv[i]
    if a.startswith("--yalniz"):
        deger = a.split("=", 1)[1] if "=" in a else argv[i + 1]
        i += 0 if "=" in a else 1
        YALNIZ = set(deger.split(","))
    else:
        konum.append(a)
    i += 1
KAYNAK, OUT = os.path.abspath(konum[0]), os.path.abspath(konum[1])
ONIZLEME = os.path.abspath(konum[2]) if len(konum) > 2 else None
os.makedirs(OUT, exist_ok=True)
IS = tempfile.mkdtemp(prefix="nnsim_bitki_")  # ara dokular (dışa aktarım bitince silinir)
T0 = time.time()
ESIK = 0.4  # alfa kesme eşiği (glTF alphaCutoff)
TOHUM = 20261119
LOD0_UST, LOD1_UST = 24900, 4950  # ağaç üçgen üst sınırları (25 000 / 5 000, biraz pay)


def log(*a):
    print("[%6.1fs]" % (time.time() - T0), *a, flush=True)


def secili(ad):
    return YALNIZ is None or ad in YALNIZ or ad.split("_")[0] in YALNIZ


# ======================================================================== sahne ve görüntü
def sahne_sifirla():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.view_settings.exposure = 0.0
    sc.view_settings.gamma = 1.0
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    return sc


def oku(yol):
    """Görüntüyü (yükseklik, genişlik, 4) float32 dizi olarak okur; satır 0 alt kenardır (Blender düzeni)"""
    im = bpy.data.images.load(yol, check_existing=False)
    w, h = im.size
    px = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    return px.reshape(h, w, 4)


def boyutla(arr, w, h):
    """Blender'ın küçültme süzgeciyle yeniden boyutlandırır"""
    if arr.shape[1] == w and arr.shape[0] == h:
        return arr
    ih, iw = arr.shape[:2]
    im = bpy.data.images.new("boyutla", iw, ih, alpha=True, float_buffer=True)
    im.pixels.foreach_set(arr.astype(np.float32).ravel())
    im.scale(w, h)
    out = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(out)
    bpy.data.images.remove(im)
    return out.reshape(h, w, 4)


def yaz(arr, yol, bicim="PNG", kalite=88):
    """RGBA diziyi 8 bit PNG (saydam) ya da JPG olarak kaydeder (renk dönüşümü yok)"""
    sc = bpy.context.scene
    h, w = arr.shape[:2]
    if arr.shape[2] == 3:
        arr = np.concatenate([arr, np.ones((h, w, 1), arr.dtype)], 2)
    im = bpy.data.images.new("yaz", w, h, alpha=True)
    im.pixels.foreach_set(np.clip(arr, 0.0, 1.0).astype(np.float32).ravel())
    s = sc.render.image_settings
    s.file_format = bicim
    s.color_mode = "RGBA" if bicim == "PNG" else "RGB"
    s.color_depth = "8"
    s.compression = 100
    s.quality = kalite
    im.save_render(yol, scene=sc)
    bpy.data.images.remove(im)
    return yol


def doldur(rgb, agirlik):
    """Ağırlığı sıfır olan piksellerin rengini çevredeki renklerden doldurur (push-pull):
    alfa kesmeli dokularda mipmap ve süzme kenarları karartmasın"""
    seviyeler = []
    c = rgb * agirlik[..., None]
    a = agirlik.astype(np.float32)
    while True:
        seviyeler.append((c, a))
        h, w = a.shape
        if h == 1 and w == 1:
            break
        if h % 2 or w % 2:
            c = np.pad(c, ((0, h % 2), (0, w % 2), (0, 0)))
            a = np.pad(a, ((0, h % 2), (0, w % 2)))
        c = c[0::2, 0::2] + c[1::2, 0::2] + c[0::2, 1::2] + c[1::2, 1::2]
        a = a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]
    dolu = seviyeler[-1][0] / np.maximum(seviyeler[-1][1], 1e-8)[..., None]
    for c, a in reversed(seviyeler[:-1]):
        h, w = a.shape
        ust = np.repeat(np.repeat(dolu, 2, 0), 2, 1)[:h, :w]
        t = np.clip(a, 0.0, 1.0)[..., None]
        dolu = c / np.maximum(a, 1e-8)[..., None] * t + ust * (1.0 - t)
    return dolu


def saydam_doku(rgb, alfa, yol, en_fazla=1024, kirp=None):
    """Renk + alfa -> kenar renkleri doldurulmuş RGBA PNG. kirp: (u0, v0, u1, v1) UV dikdörtgeni
    (dokunun dışına taşabilir; dışarısı saydam). En uzun kenar en_fazla pikseli geçmez."""
    h, w = alfa.shape
    if kirp is not None:
        u0, v0, u1, v1 = kirp
        x0, x1 = int(math.floor(u0 * w)), int(math.ceil(u1 * w))
        y0, y1 = int(math.floor(v0 * h)), int(math.ceil(v1 * h))
        px0, py0 = max(0, -x0), max(0, -y0)
        rgb2 = np.zeros((y1 - y0, x1 - x0, 3), np.float32)
        alfa2 = np.zeros((y1 - y0, x1 - x0), np.float32)
        sx0, sx1, sy0, sy1 = max(0, x0), min(w, x1), max(0, y0), min(h, y1)
        rgb2[py0:py0 + sy1 - sy0, px0:px0 + sx1 - sx0] = rgb[sy0:sy1, sx0:sx1]
        alfa2[py0:py0 + sy1 - sy0, px0:px0 + sx1 - sx0] = alfa[sy0:sy1, sx0:sx1]
        rgb, alfa = rgb2, alfa2
        kirp = (x0 / w, y0 / h, x1 / w, y1 / h)
    dolu = doldur(rgb, (alfa > 0.6).astype(np.float32))
    rgba = np.concatenate([dolu, alfa[..., None]], 2)
    h, w = alfa.shape
    k = min(1.0, en_fazla / max(h, w))
    rgba = boyutla(rgba, max(4, int(round(w * k / 4)) * 4), max(4, int(round(h * k / 4)) * 4))
    yaz(rgba, yol, "PNG")
    return yol, kirp


# ======================================================================== malzemeler
def _bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def malzeme(ad, doku, saydam=True, cift=True, puruz=0.8, golge=False):
    """glTF'e uygun malzeme: renk dokusu; saydamsa alfa 1 - (a < eşik) düzeniyle MASK olarak çıkar.
    golge: renk, köşe rengiyle ("ao", glTF COLOR_0) çarpılır (tacın içi daha koyu)"""
    m = bpy.data.materials.new(ad)
    m["oyun_adi"] = ad
    if m.node_tree is None:
        m.use_nodes = True
    nt = m.node_tree
    b = _bsdf(m)
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(doku, check_existing=True)
    t.image.alpha_mode = "STRAIGHT"
    if golge:
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "ao"
        mx = nt.nodes.new("ShaderNodeMix")
        mx.data_type = "RGBA"
        mx.blend_type = "MULTIPLY"
        mx.inputs["Factor"].default_value = 1.0
        nt.links.new(t.outputs["Color"], mx.inputs["A"])
        nt.links.new(vc.outputs["Color"], mx.inputs["B"])
        nt.links.new(mx.outputs["Result"], b.inputs["Base Color"])
    else:
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if saydam:
        kucuk = nt.nodes.new("ShaderNodeMath")
        kucuk.operation = "LESS_THAN"
        kucuk.inputs[1].default_value = ESIK
        cikar = nt.nodes.new("ShaderNodeMath")
        cikar.operation = "SUBTRACT"
        cikar.inputs[0].default_value = 1.0
        nt.links.new(t.outputs["Alpha"], kucuk.inputs[0])
        nt.links.new(kucuk.outputs[0], cikar.inputs[1])
        nt.links.new(cikar.outputs[0], b.inputs["Alpha"])
        m.surface_render_method = "DITHERED"
    b.inputs["Roughness"].default_value = puruz
    b.inputs["Metallic"].default_value = 0.0
    m.use_backface_culling = not cift
    return m


def renk_niteligi_kaldir(m):
    """Kaynak malzemelerdeki köşe rengi çarpımı (hep beyaz) pişirmede siyah vermesin diye kaldırılır"""
    if m is None or m.node_tree is None:
        return
    nt = m.node_tree
    for n in list(nt.nodes):
        if n.type == "VERTEX_COLOR":
            for out in n.outputs:
                for l in list(out.links):
                    s = l.to_socket
                    nt.links.remove(l)
                    if s.type == "RGBA":
                        s.default_value = (1.0, 1.0, 1.0, 1.0)
                    elif s.type == "VALUE":
                        s.default_value = 1.0
            nt.nodes.remove(n)


# ======================================================================== ağ yardımcıları
def ctx(o, objs=None):
    objs = objs or [o]
    return bpy.context.temp_override(object=o, active_object=o, selected_objects=objs,
                                     selected_editable_objects=objs)


def etkin(o):
    for x in bpy.context.scene.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o


def ucgen(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def diziler(o):
    """Nesnenin dünya koordinatlı dizileri: köşeler, üçgenler, malzeme, köşe başına UV'ler"""
    me = o.data
    M = np.array(o.matrix_world)
    nv = len(me.vertices)
    co = np.empty(nv * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3).astype(np.float64) @ M[:3, :3].T + M[:3, 3]
    nl, nf = len(me.loops), len(me.polygons)
    lv = np.empty(nl, np.int32)
    me.loops.foreach_get("vertex_index", lv)
    ls = np.empty(nf, np.int32)
    lt = np.empty(nf, np.int32)
    mi = np.empty(nf, np.int32)
    me.polygons.foreach_get("loop_start", ls)
    me.polygons.foreach_get("loop_total", lt)
    me.polygons.foreach_get("material_index", mi)
    # çokgenler yelpaze biçiminde üçgenlenir (kartlar dörtgendir)
    yuz = np.repeat(np.arange(nf), lt - 2)
    j = np.arange(len(yuz)) - np.repeat(np.cumsum(lt - 2) - (lt - 2), lt - 2)
    li = np.stack([ls[yuz], ls[yuz] + j + 1, ls[yuz] + j + 2], 1)
    mi = mi[yuz]
    uvs = {}
    for u in me.uv_layers:
        a = np.empty(nl * 2, np.float32)
        u.data.foreach_get("uv", a)
        uvs[u.name] = a.reshape(-1, 2)[li]
    render_uv = next((u.name for u in me.uv_layers if u.active_render), None)
    return dict(co=co, tri=lv[li], mi=mi, uvs=uvs, mats=list(me.materials), render_uv=render_uv)


def bilesenler(nv, tri):
    """Köşeleri paylaşan üçgenler aynı parçadır: etiket yayma + işaretçi atlama (numpy)"""
    lab = np.arange(nv, dtype=np.int64)
    a = np.concatenate([tri[:, 0], tri[:, 1]])
    b = np.concatenate([tri[:, 1], tri[:, 2]])
    while True:
        la, lb = lab[a], lab[b]
        if not (la != lb).any():
            break
        m = np.minimum(la, lb)
        np.minimum.at(lab, a, m)
        np.minimum.at(lab, b, m)
        while True:
            nl = lab[lab]
            if (nl == lab).all():
                break
            lab = nl
    return lab[tri[:, 0]]


def parca_olcu(co, tri, flab, alt=False):
    """Parça başına üçgen sayısı ve sınır kutusu köşegeni (alt=True: ayrıca en alçak z)"""
    _, pid = np.unique(flab, return_inverse=True)
    K = pid.max() + 1
    P = co[tri]
    lo = np.full((K, 3), np.inf)
    hi = np.full((K, 3), -np.inf)
    for j in range(3):
        np.minimum.at(lo, pid, P[:, j])
        np.maximum.at(hi, pid, P[:, j])
    if alt:
        return pid, np.bincount(pid, minlength=K), np.linalg.norm(hi - lo, axis=1), lo[:, 2]
    return pid, np.bincount(pid, minlength=K), np.linalg.norm(hi - lo, axis=1)


def ag_nesnesi(ad, co, tri, uvs=None, mi=None, mats=(), render_uv=None):
    """numpy dizilerinden (üçgen) Blender nesnesi; kullanılmayan köşeler atılır"""
    kul, yeni = np.unique(tri, return_inverse=True)
    yeni = yeni.reshape(-1, 3)
    me = bpy.data.meshes.new(ad)
    me.vertices.add(len(kul))
    me.vertices.foreach_set("co", co[kul].astype(np.float32).ravel())
    n = len(tri)
    me.loops.add(n * 3)
    me.loops.foreach_set("vertex_index", yeni.astype(np.int32).ravel())
    me.polygons.add(n)
    me.polygons.foreach_set("loop_start", np.arange(0, n * 3, 3, dtype=np.int32))
    me.polygons.foreach_set("loop_total", np.full(n, 3, np.int32))
    for name, uv in (uvs or {}).items():
        l = me.uv_layers.new(name=name)
        l.data.foreach_set("uv", uv.astype(np.float32).ravel())
    if render_uv and render_uv in me.uv_layers:
        me.uv_layers[render_uv].active_render = True
    for m in mats:
        me.materials.append(m)
    if mi is not None:
        me.polygons.foreach_set("material_index", mi.astype(np.int32))
    me.update(calc_edges=True)
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def seyrelt(o, hedef, aci=60.0):
    """Decimate (collapse) ile hedef üçgen sayısına indirir, yüzeyleri açıya göre yumuşatır"""
    n = ucgen(o)
    if n > hedef:
        md = o.modifiers.new("seyrelt", "DECIMATE")
        md.decimate_type = "COLLAPSE"
        md.ratio = hedef / n
        md.use_collapse_triangulate = True
        with ctx(o):
            bpy.ops.object.modifier_apply(modifier=md.name)
    with ctx(o):
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(aci))
    return o


def birlestir(objs, ad):
    objs = [o for o in objs if o is not None]
    if len(objs) > 1:
        with ctx(objs[0], objs):
            bpy.ops.object.join()
    o = objs[0]
    o.name = ad
    o.data.name = ad
    return o


def kopya(o, ad):
    c = o.copy()
    c.data = o.data.copy()
    c.name = ad
    bpy.context.scene.collection.objects.link(c)
    return c


EXPORT_OPTS = None


def disa_aktar(o, ad):
    """Tek nesneyi GLB olarak yazar (Godot'ta ilk MeshInstance3D'nin ağı kullanılır)"""
    global EXPORT_OPTS
    if EXPORT_OPTS is None:
        EXPORT_OPTS = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())
    etkin(o)
    # Blender'da malzeme adları tekildir: dışa aktarılan nesnenin malzemeleri oyunun beklediği adı alır
    for m in o.data.materials:
        if m is None or "oyun_adi" not in m:
            continue
        diger = bpy.data.materials.get(m["oyun_adi"])
        if diger is not None and diger != m:
            diger.name = m["oyun_adi"] + "_baska"
        m.name = m["oyun_adi"]
    yol = os.path.join(OUT, ad + ".glb")
    opts = dict(filepath=yol, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                export_texcoords=True, export_normals=True, export_tangents=False, export_materials="EXPORT",
                export_image_format="AUTO", export_vertex_color="MATERIAL", export_all_vertex_colors=False,
                export_attributes=False, export_extras=False, export_cameras=False, export_lights=False,
                export_animations=False, export_skins=False, export_morph=False, export_unused_images=False,
                export_unused_textures=False, export_draco_mesh_compression_enable=False)
    bpy.ops.export_scene.gltf(**{k: v for k, v in opts.items() if k in EXPORT_OPTS or k == "filepath"})
    log("DIŞA AKTARILDI %-24s %6d üçgen %7.0f KB  [%s]" % (
        ad + ".glb", ucgen(o), os.path.getsize(yol) / 1024, ", ".join(m.name for m in o.data.materials if m)))
    return yol


# ======================================================================== yaprak kartları
def kartlar(co, tri, uv, flab, doku_px=2048, pay=0.02):
    """Her yaprak parçasını UV adasının yönlü sınır kutusunu kaplayan tek bir düz dörtgene çevirir.
    3B konum, UV'nin doğrusal (afin) işlevi olarak en küçük karelerle oturtulur. Döner: köşeler
    (K, 4, 3), UV (K, 4, 2), parçanın yaprak alanı (K,)"""
    _, pid = np.unique(flab, return_inverse=True)
    K = pid.max() + 1
    cp = co[tri].reshape(-1, 3)
    cu = uv.reshape(-1, 2).astype(np.float64)
    cid = np.repeat(pid, 3)
    n = np.bincount(cid, minlength=K).astype(np.float64)
    mp = np.stack([np.bincount(cid, cp[:, j], K) for j in range(3)], 1) / n[:, None]
    mu = np.stack([np.bincount(cid, cu[:, j], K) for j in range(2)], 1) / n[:, None]
    dp = cp - mp[cid]
    du = cu - mu[cid]
    Suu = np.zeros((K, 2, 2))
    Spu = np.zeros((K, 3, 2))
    for a in range(2):
        for b in range(2):
            Suu[:, a, b] = np.bincount(cid, du[:, a] * du[:, b], K)
        for c in range(3):
            Spu[:, c, a] = np.bincount(cid, dp[:, c] * du[:, a], K)
    det = Suu[:, 0, 0] * Suu[:, 1, 1] - Suu[:, 0, 1] ** 2
    ok = det > 1e-18
    det = np.where(ok, det, 1.0)
    inv = np.empty((K, 2, 2))
    inv[:, 0, 0] = Suu[:, 1, 1] / det
    inv[:, 1, 1] = Suu[:, 0, 0] / det
    inv[:, 0, 1] = inv[:, 1, 0] = -Suu[:, 0, 1] / det
    A = Spu @ inv
    th = 0.5 * np.arctan2(2 * Suu[:, 0, 1], Suu[:, 0, 0] - Suu[:, 1, 1])
    e1 = np.stack([np.cos(th), np.sin(th)], 1)
    e2 = np.stack([-np.sin(th), np.cos(th)], 1)
    s1 = np.sum(du * e1[cid], 1)
    s2 = np.sum(du * e2[cid], 1)
    lo1 = np.full(K, np.inf)
    hi1 = np.full(K, -np.inf)
    lo2 = np.full(K, np.inf)
    hi2 = np.full(K, -np.inf)
    np.minimum.at(lo1, cid, s1)
    np.maximum.at(hi1, cid, s1)
    np.minimum.at(lo2, cid, s2)
    np.maximum.at(hi2, cid, s2)
    d1 = (hi1 - lo1) * pay + 1.5 / doku_px
    d2 = (hi2 - lo2) * pay + 1.5 / doku_px
    lo1, hi1, lo2, hi2 = lo1 - d1, hi1 + d1, lo2 - d2, hi2 + d2
    c1 = np.stack([lo1, hi1, hi1, lo1], 1)
    c2 = np.stack([lo2, lo2, hi2, hi2], 1)
    U = mu[:, None, :] + c1[..., None] * e1[:, None, :] + c2[..., None] * e2[:, None, :]
    P = mp[:, None, :] + np.einsum("kij,kcj->kci", A, U - mu[:, None, :])
    T = co[tri]
    fa = 0.5 * np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1)
    alan = np.bincount(pid, fa, K)
    qa = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 3] - P[:, 0]), axis=1)
    oran = qa / np.maximum(alan, 1e-12)
    k1 = np.linalg.norm(P[:, 1] - P[:, 0], axis=1)
    k2 = np.linalg.norm(P[:, 3] - P[:, 0], axis=1)
    incelik = np.maximum(k1, k2) / np.maximum(np.minimum(k1, k2), 1e-9)
    ok &= (oran > 0.3) & (oran < 12.0) & np.isfinite(P).all(axis=(1, 2))
    sap = ok & (incelik > 6.0)
    ok &= ~sap
    log("  kart: %d parça, %d geçerli (%d ince uzun sap atıldı); dörtgen/yaprak alan oranı ortanca %.2f" % (
        K, ok.sum(), sap.sum(), np.median(oran[ok])))
    return P[ok], U[ok], alan[ok]


def kart_sec(P, U, adet, rng):
    """Rastgele 'adet' kart tutar, her birini merkezi çevresinde 1/sqrt(tutulan oran) büyütür"""
    N = len(P)
    if adet >= N:
        return P.copy(), U.copy(), 1.0
    idx = rng.choice(N, adet, replace=False)
    s = 1.0 / math.sqrt(adet / N)
    Q = P[idx]
    c = Q.mean(1, keepdims=True)
    return c + (Q - c) * s, U[idx].copy(), s


def kart_nesnesi(ad, P, U, mat, merkez, yaricap, egim=0.7):
    """Kartları dörtgen yüzlü nesneye çevirir. Ön yüzler taç merkezinden dışa bakar; köşe normalleri
    yüz normali ile taç elipsoidinin dışa doğrultusu karışımıdır (taç küre gibi yumuşak ışık alır)"""
    P = P.copy()
    U = U.copy()
    n = np.cross(P[:, 1] - P[:, 0], P[:, 3] - P[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    ters = np.einsum("ij,ij->i", n, P.mean(1) - merkez) < 0
    P[ters] = P[ters][:, ::-1]
    U[ters] = U[ters][:, ::-1]
    n[ters] *= -1
    K = len(P)
    co = P.reshape(-1, 3)
    me = bpy.data.meshes.new(ad)
    me.vertices.add(4 * K)
    me.vertices.foreach_set("co", co.astype(np.float32).ravel())
    me.loops.add(4 * K)
    me.loops.foreach_set("vertex_index", np.arange(4 * K, dtype=np.int32))
    me.polygons.add(K)
    me.polygons.foreach_set("loop_start", np.arange(0, 4 * K, 4, dtype=np.int32))
    me.polygons.foreach_set("loop_total", np.full(K, 4, np.int32))
    l = me.uv_layers.new(name="UVMap")
    l.data.foreach_set("uv", U.reshape(-1, 2).astype(np.float32).ravel())
    me.materials.append(mat)
    me.update(calc_edges=True)
    r = (co - merkez) / yaricap
    r /= np.maximum(np.linalg.norm(r, axis=1, keepdims=True), 1e-9)
    nn = np.repeat(n, 4, 0) + egim * r
    nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    me.normals_split_custom_set(nn.tolist())
    # ortam gölgesi: tacın içindeki ve altındaki kartlar daha koyu (0,47–1)
    d = np.linalg.norm((co - merkez) / yaricap, axis=1)
    ao = 0.55 + 0.45 * np.clip((d - 0.2) / 0.8, 0.0, 1.0)
    zlo, zhi = merkez[2] - yaricap[2], merkez[2] + yaricap[2]
    ao *= 0.85 + 0.15 * np.clip((co[:, 2] - zlo) / max(zhi - zlo, 1e-6), 0.0, 1.0)
    renk_ekle(me, np.repeat(ao[:, None], 3, 1))
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def renk_ekle(me, rgb=None):
    """Köşe başına 'ao' rengi (bayt, köşe/corner alanı); rgb verilmezse beyaz. rgb: köşe noktası başına"""
    ca = me.color_attributes.get("ao") or me.color_attributes.new("ao", "BYTE_COLOR", "CORNER")
    nl = len(me.loops)
    if rgb is None:
        col = np.ones((nl, 4), np.float32)
    else:
        lv = np.empty(nl, np.int32)
        me.loops.foreach_get("vertex_index", lv)
        col = np.ones((nl, 4), np.float32)
        col[:, :3] = rgb[lv]
    ca.data.foreach_set("color", col.ravel())
    me.color_attributes.active_color = ca
    me.color_attributes.render_color_index = me.color_attributes.find("ao")


def uv_yeniden(U, kirp):
    u0, v0, u1, v1 = kirp
    V = U.copy()
    V[..., 0] = (U[..., 0] - u0) / (u1 - u0)
    V[..., 1] = (U[..., 1] - v0) / (v1 - v0)
    return V


def uv_kirp(*Us, pay=0.004):
    allu = np.concatenate([u.reshape(-1, 2) for u in Us])
    lo = allu.min(0) - pay
    hi = allu.max(0) + pay
    return (lo[0], lo[1], hi[0], hi[1])


# ======================================================================== kabuk
def kabuk_pisir(o, boyut, yol):
    """Kabuk malzemelerini Cycles ile yeni UV'ye tek dokuya pişirir; nesne tek 'kabuk' malzemesi alır"""
    me = o.data
    for m in me.materials:
        renk_niteligi_kaldir(m)
    render_uv = next((u.name for u in me.uv_layers if u.active_render), me.uv_layers[0].name)
    yeni = me.uv_layers.new(name="pisir")
    me.uv_layers.active = yeni
    me.uv_layers[render_uv].active_render = True
    etkin(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.003, area_weight=0.0,
                             correct_aspect=True, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    img = bpy.data.images.new("kabuk_pisir", boyut, boyut, alpha=False)
    for m in me.materials:
        nt = m.node_tree
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = img
        for x in nt.nodes:
            x.select = False
        tn.select = True
        nt.nodes.active = tn
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 4
    bk = sc.render.bake
    bk.margin = 8
    bk.margin_type = "EXTEND"
    bk.use_clear = True
    bk.target = "IMAGE_TEXTURES"
    with ctx(o):
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, margin=8, use_clear=True)
    px = np.empty(boyut * boyut * 4, np.float32)
    img.pixels.foreach_get(px)
    yaz(px.reshape(boyut, boyut, 4), yol, "JPEG", 88)
    bpy.data.images.remove(img)
    for u in [u for u in me.uv_layers if u.name != "pisir"]:
        me.uv_layers.remove(u)
    me.uv_layers["pisir"].name = "UVMap"
    me.materials.clear()
    me.materials.append(malzeme("kabuk", yol, saydam=False, cift=True, puruz=0.92))
    me.polygons.foreach_set("material_index", np.zeros(len(me.polygons), np.int32))
    me.update()
    return o


def parca_sec(boy, zalt, en_kucuk, azami=None):
    """Dal parçası seçimi: en_kucuk metreden büyük olanların en büyük 'azami' tanesi; yere değen
    parçalar (gövde dibi, kökler) boyutuna bakılmadan tutulur"""
    yer = zalt < 0.4
    tut = boy >= en_kucuk
    if azami is not None and tut.sum() > azami:
        tut &= boy >= np.sort(boy)[::-1][azami - 1]
    return tut | yer


def kabuk_ayir(ad, D, yuz, en_kucuk, mats, azami=None):
    """Kabuk yüzlerinden küçük parçaları atıp nesne kurar (kaynak malzemeler ve UV'ler korunur).
    azami: en büyük kaç parça tutulur (sadeleştirmede her parça birkaç üçgen ister; parça çok olursa
    Decimate gövdeyi aşırı inceltir)"""
    tri = D["tri"][yuz]
    flab = bilesenler(len(D["co"]), tri)
    pid, cnt, boy, zalt = parca_olcu(D["co"], tri, flab, alt=True)
    tut_p = parca_sec(boy, zalt, en_kucuk, azami)
    tut = tut_p[pid]
    esik = boy[tut_p].min()
    log("  kabuk %s: %d üçgen, %d parça; %d parça atıldı (kalan en küçük %.2f m; %d parça, %d üçgen)" % (
        ad, len(tri), len(cnt), (~tut_p).sum(), esik, tut_p.sum(), tut.sum()))
    uvs = {k: v[yuz][tut] for k, v in D["uvs"].items()}
    return ag_nesnesi(ad, D["co"], tri[tut], uvs, D["mi"][yuz][tut], mats, D["render_uv"])


# ======================================================================== uzak görüntü (impostor)
def dunya_isigi(sc, gok=1.0, yer=0.6):
    """Üstten gelen yumuşak ortam ışığı: gök beyaz, yer koyu (pişmiş ortam gölgesi verir)"""
    w = bpy.data.worlds.new("dunya")
    sc.world = w
    if w.node_tree is None:
        w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = -0.3
    mr.inputs["From Max"].default_value = 0.6
    mr.inputs["To Min"].default_value = yer
    mr.inputs["To Max"].default_value = gok
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], bg.inputs["Strength"])
    bg.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)


def uzak_render(objs, ad, piksel=512 * 1024, en_fazla=1024):
    """Nesneleri önden (−Y'den +Y'ye) dik izdüşümle, saydam arka planla render eder. Çerçeve gövde
    ekseninde (x = 0) ortalanır. Döner: PNG yolu, yarı genişlik, alt ve üst z"""
    sc = bpy.context.scene
    co = np.concatenate([diziler(o)["co"] for o in objs])
    hw = np.abs(co[:, 0]).max() * 1.02
    z0 = min(0.0, co[:, 2].min())
    z1 = co[:, 2].max() * 1.01
    W, H = 2 * hw, z1 - z0
    w = int(round(math.sqrt(piksel * W / H) / 8)) * 8
    h = int(round(math.sqrt(piksel * H / W) / 8)) * 8
    k = min(1.0, en_fazla / max(w, h))
    w, h = max(8, int(w * k) // 8 * 8), max(8, int(h * k) // 8 * 8)
    cam = bpy.data.cameras.new("uzak_kamera")
    cam.type = "ORTHO"
    cam.ortho_scale = max(W, H)
    cam.clip_start = 0.1
    cam.clip_end = 1000.0
    cam.shift_x = cam.shift_y = 0.0
    co_ = bpy.data.objects.new("uzak_kamera", cam)
    sc.collection.objects.link(co_)
    co_.location = (0.0, -200.0, (z0 + z1) / 2)
    co_.rotation_euler = (math.radians(90), 0.0, 0.0)
    sc.camera = co_
    R = sc.render
    R.resolution_x, R.resolution_y = w, h
    R.resolution_percentage = 100
    R.pixel_aspect_x = R.pixel_aspect_y = 1.0
    R.film_transparent = True
    R.filter_size = 1.0
    sc.cycles.samples = 48
    sc.cycles.use_denoising = False
    sc.cycles.transparent_max_bounces = 64
    sc.cycles.max_bounces = 4
    dunya_isigi(sc)
    for x in sc.objects:
        if x.type == "MESH":
            x.hide_render = x not in objs
    s = R.image_settings
    s.file_format = "PNG"
    s.color_mode = "RGBA"
    s.color_depth = "8"
    ham = os.path.join(IS, ad + "_ham.png")
    R.filepath = ham
    bpy.ops.render.render(write_still=True)
    sc.collection.objects.unlink(co_)
    rgba = oku(ham)
    # alfa ikili yapılır (MASK zaten keser; PNG çok daha iyi sıkışır)
    alfa = (rgba[..., 3] >= 0.5).astype(np.float32)
    dolu = doldur(rgba[..., :3], alfa)
    yol = os.path.join(IS, ad + ".png")
    yaz(np.concatenate([dolu, alfa[..., None]], 2), yol, "PNG")
    log("  uzak render %s: %dx%d px, %.2f x %.2f m" % (ad, w, h, W, H))
    return yol, hw, z0, z1


def uzak_nesnesi(ad, doku, hw, z0, z1, duzlem=3, mat_ad="uzak"):
    """Gövde ekseninde eşit açılarla (3 düzlem: 60°, 2 düzlem: 90°) kesişen dikey dörtgenler; çift
    yüzlü malzeme, düz yüz normalleri (çift yüzlü çizimde arka yüzün normali ters çevrildiği için
    eğik normal arka yüzde yanlış ışık verirdi). Her ikinci düzlemde görüntü aynalanır."""
    co, uv = [], []
    for k in range(duzlem):
        t = math.pi * k / duzlem
        d = np.array([math.cos(t), math.sin(t), 0.0])
        co += [-hw * d + [0, 0, z0], hw * d + [0, 0, z0], hw * d + [0, 0, z1], -hw * d + [0, 0, z1]]
        Uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
        uv += [(1 - u, v) for u, v in Uv] if k % 2 else Uv
    co = np.array(co)
    K = len(co) // 4
    me = bpy.data.meshes.new(ad)
    me.vertices.add(len(co))
    me.vertices.foreach_set("co", co.astype(np.float32).ravel())
    me.loops.add(len(co))
    me.loops.foreach_set("vertex_index", np.arange(len(co), dtype=np.int32))
    me.polygons.add(K)
    me.polygons.foreach_set("loop_start", np.arange(0, len(co), 4, dtype=np.int32))
    me.polygons.foreach_set("loop_total", np.full(K, 4, np.int32))
    me.polygons.foreach_set("use_smooth", np.zeros(K, bool))
    l = me.uv_layers.new(name="UVMap")
    l.data.foreach_set("uv", np.array(uv, np.float32).ravel())
    me.materials.append(malzeme(mat_ad, doku, saydam=True, cift=True, puruz=0.9))
    me.update(calc_edges=True)
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    return o


# ======================================================================== ortak adımlar
BILGI_YOL = os.path.join(OUT, "bitki_bilgi.json")
BILGI = {}
if os.path.exists(BILGI_YOL):
    with open(BILGI_YOL) as f:
        BILGI = {k: v for k, v in json.load(f).items() if not k.startswith("_")}


def kaynak_ac(varlik, gltf):
    sahne_sifirla()
    yol = os.path.join(KAYNAK, varlik, gltf)
    bpy.ops.import_scene.gltf(filepath=yol)
    return {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}


def doku_yolu(varlik, ad):
    return os.path.join(KAYNAK, varlik, "textures", ad)


def yaprak_dokusu(varlik, diff, alfa, Us, yol, en_fazla, kirp=None, carpan=1.0):
    """Renk + alfa dokusundan, kullanılan UV bölgesine kırpılmış RGBA PNG; UV'ler yeni dokuya göre.
    carpan: renk çarpanı (çamın hazır sürgün resimleri iğne geometrisinden açık renklidir)"""
    d = oku(doku_yolu(varlik, diff))
    if carpan != 1.0:
        d[..., :3] *= carpan
    a = oku(doku_yolu(varlik, alfa))
    if a.shape[:2] != d.shape[:2]:
        a = boyutla(a, d.shape[1], d.shape[0])
    kirp = kirp or uv_kirp(*Us)
    _, kirp = saydam_doku(d[..., :3], a[..., 0], yol, en_fazla, kirp)
    return [uv_yeniden(U, kirp) for U in Us], kirp


def dosya_bilgisi(ad, dosyalar, ucgenler, boy, yaricap, kaynak, ek=None):
    b = {"source": kaynak, "files": {k: os.path.basename(v) for k, v in dosyalar.items()},
         "triangles": ucgenler, "bytes": {k: os.path.getsize(v) for k, v in dosyalar.items()},
         "height_m": round(float(boy), 3)}
    if yaricap is not None:
        b["canopy_radius_m"] = round(float(yaricap), 3)
    if ek:
        b.update(ek)
    BILGI[ad] = b


def tac_olcusu(objs):
    co = np.concatenate([diziler(o)["co"] for o in objs])
    r = np.hypot(co[:, 0], co[:, 1])
    return co[:, 2].max(), float(np.percentile(r, 99.5))


def taban_merkezi(co, yukseklik=0.3):
    """Gövdenin dibi: en alt 'yukseklik' metre içindeki köşelerin sınır kutusu ortası"""
    z0 = co[:, 2].min()
    alt = co[co[:, 2] < z0 + yukseklik]
    return (alt[:, 0].min() + alt[:, 0].max()) / 2, (alt[:, 1].min() + alt[:, 1].max()) / 2


# ======================================================================== ağaçlar
AGACLAR = [
    dict(ad="agac_ince", varlik="tree_small_02", gltf="tree_small_02_2k.gltf", nesne="tree_small_02_LOD0",
         yaprak="leaves", diff="tree_small_02_leaves_diff_2k.jpg", alfa="tree_small_02_leaves_alpha_2k.png",
         kart0=10000, kart1=2000, kabuk0=4500, kabuk1=850, dal0=0.06, dal1=0.35),
    dict(ad="agac_genis", varlik="jacaranda_tree", gltf="jacaranda_tree_2k.gltf", nesne="jacaranda_tree_LOD0",
         yaprak="leaves", diff="jacaranda_tree_leaves_diff_2k.jpg", alfa="jacaranda_tree_leaves_alpha_2k.png",
         kart0=10000, kart1=2000, kabuk0=5000, kabuk1=1200, dal0=0.5, dal1=2.0),
    dict(ad="agac_zeytin", varlik="island_tree_02", gltf="island_tree_02_2k.gltf", nesne="island_tree_02_LOD0",
         yaprak="leaves", diff="island_tree_02_leaves_diff_2k.jpg", alfa="island_tree_02_leaves_alpha_2k.png",
         kart0=10000, kart1=2000, kabuk0=4500, kabuk1=850, dal0=0.20, dal1=0.45),
    dict(ad="agac_cam", varlik="fir_tree_01", gltf="fir_tree_01_2k.gltf", nesne="fir_tree_01_a_LOD0",
         yaprak="twig", diff="fir_tree_01_twig_diff_2k.jpg", alfa="fir_tree_01_twig_alpha_2k.png",
         kart0=10000, kart1=2000, kabuk0=4500, kabuk1=1200, dal0=0.3, dal1=1.2, ibre=True, renk=0.72),
]


def sprite_bul(alfa, haric_u=0.27, n=512):
    """Atlastaki ayrık sürgün resimlerini bulur: alfa n px'e küçültülür, alfa > 0.5 bölgeleri 5 px
    genişletilip bağlı bölgelere ayrılır. Soldaki sap şeridi (u < haric_u) ve seyrek dolu (alttaki
    ince saplar) bölgeler atılır. Döner: [(u0, v0, u1, v1), ...]"""
    h, w = alfa.shape
    a = alfa.reshape(n, h // n, n, w // n).mean(axis=(1, 3))
    m = a > 0.5
    dm = m.copy()
    for _ in range(5):
        d2 = dm.copy()
        d2[1:] |= dm[:-1]
        d2[:-1] |= dm[1:]
        d2[:, 1:] |= dm[:, :-1]
        d2[:, :-1] |= dm[:, 1:]
        dm = d2
    ys, xs = np.nonzero(dm)
    idx = -np.ones((n, n), np.int64)
    idx[ys, xs] = np.arange(len(ys))
    ea, eb = [], []
    yy, xx = np.nonzero(dm[:, :-1] & dm[:, 1:])
    ea.append(idx[yy, xx])
    eb.append(idx[yy, xx + 1])
    yy, xx = np.nonzero(dm[:-1, :] & dm[1:, :])
    ea.append(idx[yy, xx])
    eb.append(idx[yy + 1, xx])
    lab = _etiket_yay(len(ys), np.concatenate(ea), np.concatenate(eb))
    out = []
    for k in np.unique(lab):
        s = lab == k
        py, px = ys[s], xs[s]
        ic = m[py, px]
        if ic.sum() < 400:
            continue
        x0, x1, y0, y1 = px[ic].min(), px[ic].max() + 1, py[ic].min(), py[ic].max() + 1
        doluluk = ic.sum() / ((x1 - x0) * (y1 - y0))
        if x1 / n <= haric_u or doluluk < 0.08:
            continue
        out.append(((x0 - 1) / n, (y0 - 1) / n, (x1 + 1) / n, (y1 + 1) / n))
    return out


def _etiket_yay(nv, a, b):
    lab = np.arange(nv, dtype=np.int64)
    while True:
        la, lb = lab[a], lab[b]
        if not (la != lb).any():
            break
        m = np.minimum(la, lb)
        np.minimum.at(lab, a, m)
        np.minimum.at(lab, b, m)
        while True:
            nl = lab[lab]
            if (nl == lab).all():
                break
            lab = nl
    return lab


def ibre_kartlari(co, tri, flab, spritelar, rng):
    """Çam: iğneler (4 üçgenlik şeritler) en yakın sürgün sapına bağlanır; her sürgün için iğnelerin
    ana eksenleri boyunca, atlastaki sürgün resimlerinden biriyle bir kart kurulur"""
    pid, cnt, boy = parca_olcu(co, tri, flab)
    K = len(cnt)
    fc = co[tri].mean(1)
    pc = np.stack([np.bincount(pid, fc[:, j], K) for j in range(3)], 1) / cnt[:, None]
    igne = (cnt <= 8) & (boy < 0.2)
    sap = ~igne
    sf = np.nonzero(sap[pid])[0][::3]
    kd = KDTree(len(sf))
    for j, f in enumerate(sf):
        kd.insert(fc[f], j)
    kd.balance()
    ig = np.nonzero(igne)[0]
    grup = np.empty(len(ig), np.int64)
    uzak = np.empty(len(ig))
    for j, p in enumerate(pc[ig]):
        _, k, d = kd.find(p)
        grup[j] = pid[sf[k]]
        uzak[j] = d
    log("  iğne %d, sap %d; iğne-sap uzaklığı ortanca %.3f m, %%95 %.3f m" % (
        len(ig), sap.sum(), np.median(uzak), np.percentile(uzak, 95)))
    _, g = np.unique(grup, return_inverse=True)
    G = g.max() + 1
    X = pc[ig]
    n = np.bincount(g, minlength=G).astype(np.float64)
    m = np.stack([np.bincount(g, X[:, j], G) for j in range(3)], 1) / n[:, None]
    d = X - m[g]
    C = np.zeros((G, 3, 3))
    for a in range(3):
        for b in range(3):
            C[:, a, b] = np.bincount(g, d[:, a] * d[:, b], G) / n
    _, V = np.linalg.eigh(C)
    e1, e2 = V[:, :, 2], V[:, :, 1]
    radyal = m.copy()
    radyal[:, 2] = 0
    radyal /= np.maximum(np.linalg.norm(radyal, axis=1, keepdims=True), 1e-9)
    e1 *= np.where(np.einsum("ij,ij->i", e1, radyal) < 0, -1.0, 1.0)[:, None]
    e3 = np.cross(e1, e2)
    ters = e3[:, 2] < 0
    e2[ters] *= -1
    s1 = np.einsum("ij,ij->i", d, e1[g])
    s2 = np.einsum("ij,ij->i", d, e2[g])
    lo1 = np.full(G, np.inf)
    hi1 = np.full(G, -np.inf)
    lo2 = np.full(G, np.inf)
    hi2 = np.full(G, -np.inf)
    np.minimum.at(lo1, g, s1)
    np.maximum.at(hi1, g, s1)
    np.minimum.at(lo2, g, s2)
    np.maximum.at(hi2, g, s2)
    L = hi1 - lo1 + 0.08
    Wt = hi2 - lo2 + 0.08
    gecerli = n >= 6
    sp = np.array(spritelar)
    sp_en = (sp[:, 2] - sp[:, 0])
    sp_boy = (sp[:, 3] - sp[:, 1])
    sp_oran = sp_en / sp_boy
    P, U = [], []
    for k in np.nonzero(gecerli)[0]:
        fark = np.abs(np.log(sp_oran / max(Wt[k] / L[k], 0.05)))
        aday = np.argsort(fark)[:2]
        s = aday[rng.integers(len(aday))]
        uzunluk = L[k] * 1.08
        en = uzunluk * sp_oran[s]
        en = math.sqrt(en * Wt[k] * 1.08)
        c = m[k] + e1[k] * (lo1[k] + hi1[k]) / 2 + e2[k] * (lo2[k] + hi2[k]) / 2
        a1, a2 = e1[k] * uzunluk / 2, e2[k] * en / 2
        P.append([c - a1 - a2, c - a1 + a2, c + a1 + a2, c + a1 - a2])
        u0, v0, u1, v1 = sp[s]
        # resmin altı (v0) sapın dibi; resmin eni karta, boyu sürgün eksenine
        U.append([(u1, v0), (u0, v0), (u0, v1), (u1, v1)])
    P, U = np.array(P), np.array(U)
    log("  sürgün kartı %d (ortanca boy %.2f m, en %.2f m)" % (len(P), np.median(L[gecerli]), np.median(Wt[gecerli])))
    return P, U


def agac_yap(A):
    ad = A["ad"]
    log("== %s (%s)" % (ad, A["varlik"]))
    rng = np.random.default_rng(TOHUM + len(ad))
    nesneler = kaynak_ac(A["varlik"], A["gltf"])
    o = nesneler[A["nesne"]]
    D = diziler(o)
    for x in list(bpy.context.scene.objects):
        if x.type == "MESH":
            bpy.data.objects.remove(x)
    yaprak_mi = [i for i, m in enumerate(D["mats"]) if A["yaprak"] in m.name]
    ymask = np.isin(D["mi"], yaprak_mi)
    kmask = ~ymask
    bx, by = taban_merkezi(D["co"][np.unique(D["tri"][kmask])])
    D["co"] -= [bx, by, 0.0]
    log("  taban merkezi (%.3f, %.3f), %d üçgen" % (bx, by, len(D["tri"])))
    ytri = D["tri"][ymask]
    flab = bilesenler(len(D["co"]), ytri)
    # yaprak UV katmanı: yaprak malzemesinin renk dokusunun UV'si
    ym = D["mats"][yaprak_mi[0]]
    uvad = D["render_uv"]
    for nd in ym.node_tree.nodes:
        if nd.type == "UVMAP" and nd.uv_map:
            uvad = nd.uv_map
    yuv = D["uvs"][uvad][ymask]
    if A.get("ibre"):
        alfa = oku(doku_yolu(A["varlik"], A["alfa"]))[..., 0]
        spr = sprite_bul(alfa)
        log("  atlasta %d sürgün resmi: %s" % (len(spr), ", ".join("u%.2f-%.2f v%.2f-%.2f" % (a[0], a[2], a[1], a[3]) for a in spr)))
        P, U = ibre_kartlari(D["co"], ytri, flab, spr, rng)
    else:
        P, U, _ = kartlar(D["co"], ytri, yuv, flab)
    # taç merkezi ve yarıçapı (normaller için)
    mer = P.reshape(-1, 3)
    lo, hi = np.percentile(mer, 1, axis=0), np.percentile(mer, 99, axis=0)
    merkez = (lo + hi) / 2
    yaricap = np.maximum((hi - lo) / 2, 0.3)
    # kabuk önce: kalan üçgen bütçesi kartlara
    kab_mats = list(D["mats"])
    k0 = kabuk_ayir(ad + "_k0", D, kmask, A["dal0"], kab_mats, azami=A["kabuk0"] // 16)
    seyrelt(k0, A["kabuk0"])
    kabuk_pisir(k0, 1024, os.path.join(IS, ad + "_kabuk0.jpg"))
    k1 = kopya(k0, ad + "_k1")
    D1 = diziler(k1)
    fl = bilesenler(len(D1["co"]), D1["tri"])
    pid, _, boy, zalt = parca_olcu(D1["co"], D1["tri"], fl, alt=True)
    tut_p = parca_sec(boy, zalt, A["dal1"], A["kabuk1"] // 25)
    tut = tut_p[pid]
    bpy.data.objects.remove(k1)
    k1 = ag_nesnesi(ad + "_k1", D1["co"], D1["tri"][tut], {"UVMap": D1["uvs"]["UVMap"][tut]})
    kd1 = os.path.join(IS, ad + "_kabuk1.jpg")
    yaz(boyutla(oku(os.path.join(IS, ad + "_kabuk0.jpg")), 512, 512), kd1, "JPEG", 85)
    k1.data.materials.append(malzeme("kabuk", kd1, saydam=False, cift=True, puruz=0.92))
    seyrelt(k1, A["kabuk1"])
    log("  kabuk: lod0 %d, lod1 %d üçgen (lod1'de %d parça)" % (ucgen(k0), ucgen(k1), tut_p.sum()))
    kart0 = min(A["kart0"], (LOD0_UST - ucgen(k0)) // 2)
    kart1 = min(A["kart1"], (LOD1_UST - ucgen(k1)) // 2)
    P0, U0, s0 = kart_sec(P, U, kart0, rng)
    P1, U1, s1 = kart_sec(P, U, kart1, rng)
    log("  kartlar: lod0 %d (x%.2f), lod1 %d (x%.2f) / %d" % (len(P0), s0, len(P1), s1, len(P)))
    # yaprak dokuları (lod0 1024, lod1 512 px)
    yd0 = os.path.join(IS, ad + "_yaprak0.png")
    yd1 = os.path.join(IS, ad + "_yaprak1.png")
    c = A.get("renk", 1.0)
    (U0n, U1n), kirp = yaprak_dokusu(A["varlik"], A["diff"], A["alfa"], [U0, U1], yd0, 1024, carpan=c)
    yaprak_dokusu(A["varlik"], A["diff"], A["alfa"], [U1], yd1, 512, kirp=kirp, carpan=c)
    y0 = kart_nesnesi(ad + "_y0", P0, U0n, malzeme("yaprak", yd0, golge=True), merkez, yaricap)
    y1 = kart_nesnesi(ad + "_y1", P1, U1n, malzeme("yaprak", yd1, golge=True), merkez, yaricap)
    renk_ekle(k0.data)
    renk_ekle(k1.data)
    yr = np.hypot(P0[..., 0], P0[..., 1]).ravel()
    tac_r = float(np.percentile(yr, 99.5))
    # kabuk ilk yüzey, yaprak ikinci: Godot'nun glTF okuyucusu köşe rengini (ortam gölgesi) yalnızca
    # ikinci ve sonraki yüzeylerin malzemesine uyguluyor (4.7)
    lod0 = birlestir([k0, y0], ad + "_lod0")
    lod1 = birlestir([k1, y1], ad + "_lod1")
    lod1.hide_render = True
    # uzak görüntü lod0'dan
    png, hw, z0, z1 = uzak_render([lod0], ad + "_uzak")
    uz = uzak_nesnesi(ad + "_uzak", png, hw, z0, z1, duzlem=3)
    dosyalar = {"lod0": disa_aktar(lod0, ad + "_lod0"), "lod1": disa_aktar(lod1, ad + "_lod1"),
                "uzak": disa_aktar(uz, ad + "_uzak")}
    dosya_bilgisi(ad, dosyalar, {"lod0": ucgen(lod0), "lod1": ucgen(lod1), "uzak": ucgen(uz)},
                  tac_olcusu([lod0])[0], tac_r, A["varlik"],
                  {"impostor_half_width_m": round(hw, 3)})


# ======================================================================== çalılar
CALILAR = [
    dict(ad="cali_1", varlik="shrub_02", gltf="shrub_02_1k.gltf", nesneler=["shrub_02_a"],
         diff="shrub_02_diff_1k.jpg", alfa="shrub_02_alpha_1k.png", hedef=5900, kart=False),
    dict(ad="cali_2", varlik="shrub_04", gltf="shrub_04_1k.gltf", nesneler=["shrub_04"],
         diff="shrub_04_diff_1k.jpg", alfa="shrub_04_alpha_1k.png", hedef=5900, kart=True, demet=True),
    dict(ad="cali_3", varlik="searsia_lucida", gltf="searsia_lucida_1k.gltf", nesneler=["searsia_lucida_c_LOD0"],
         diff="searsia_lucida_diff_1k.jpg", alfa="searsia_lucida_alpha_1k.png", hedef=5900, kart=True),
]


def cali_yap(A):
    ad = A["ad"]
    log("== %s (%s)" % (ad, A["varlik"]))
    rng = np.random.default_rng(TOHUM + len(ad) * 7)
    nesneler = kaynak_ac(A["varlik"], A["gltf"])
    D = diziler(nesneler[A["nesneler"][0]])
    for x in list(bpy.context.scene.objects):
        if x.type == "MESH":
            bpy.data.objects.remove(x)
    co, tri = D["co"], D["tri"]
    uv = D["uvs"][D["render_uv"]]
    flab = bilesenler(len(co), tri)
    pid, cnt, boy = parca_olcu(co, tri, flab)
    if A.get("demet"):
        # dört fidan bir sıradadır: x'e göre ayrılıp tabanları bir öbekte toplanır
        K = len(cnt)
        fc = co[tri].mean(1)
        pcx = np.bincount(pid, fc[:, 0], K) / cnt
        sirala = np.sort(pcx)
        bosluk = np.argsort(np.diff(sirala))[-3:]
        esikler = np.sort((sirala[bosluk] + sirala[bosluk + 1]) / 2)
        fidan = np.searchsorted(esikler, pcx)[pid]
        yeni = co.copy()
        aci = [0.0, 1.9, 3.6, 5.1]
        kay = [(0.0, 0.0), (0.07, 0.03), (-0.05, 0.06), (0.01, -0.07)]
        for f in range(4):
            vs = np.unique(tri[fidan == f])
            c = co[vs]
            alt = c[c[:, 2] < c[:, 2].min() + 0.02]
            b = np.array([alt[:, 0].mean(), alt[:, 1].mean(), 0.0])
            ca, sa = math.cos(aci[f]), math.sin(aci[f])
            Rz = np.array([[ca, -sa, 0], [sa, ca, 0], [0, 0, 1]])
            yeni[vs] = (c - b) @ Rz.T + [kay[f][0], kay[f][1], 0.0]
        co = yeni
    bx, by = taban_merkezi(co, 0.1)
    co = co - [bx, by, 0.0]
    yd = os.path.join(IS, ad + "_yaprak.png")
    if A["kart"]:
        # küçük parçalar (yapraklar, dal kartları) dörtgen kart; büyük parçalar (gövde, dallar) seyreltilir
        yap = (cnt[pid] <= 64) & (boy[pid] < 0.25) & (boy[pid] >= 0.012)
        sap = (boy[pid] >= 0.25) | (cnt[pid] > 64)
        P, U, _ = kartlar(co, tri[yap], uv[yap], flab[yap], doku_px=1024)
        so = ag_nesnesi(ad + "_sap", co, tri[sap], {"UVMap": uv[sap]})
        sap_hedef = min(ucgen(so), 1400)
        kart_hedef = (A["hedef"] - sap_hedef) // 2
        P, U, s = kart_sec(P, U, kart_hedef, rng)
        log("  çalı kart %d (x%.2f), sap %d -> %d üçgen" % (len(P), s, ucgen(so), sap_hedef))
        Ds = diziler(so)
        Us, _ = yaprak_dokusu(A["varlik"], A["diff"], A["alfa"], [U, Ds["uvs"]["UVMap"]], yd, 1024)
        # saplar ve kartlar aynı atlası kullanır; iki malzeme (kabuk önce: Godot'nun glTF okuyucusu köşe
        # rengini ilk yüzeyin malzemesine uygulamıyor, yaprak ikinci yüzey olunca ortam gölgesi çalışır)
        mat_k = malzeme("kabuk", yd, puruz=0.8)
        mat_y = malzeme("yaprak", yd, puruz=0.75, golge=True)
        bpy.data.objects.remove(so)
        so = ag_nesnesi(ad + "_sap", Ds["co"], Ds["tri"], {"UVMap": Us[1]}, mats=[mat_k])
        seyrelt(so, sap_hedef)
        renk_ekle(so.data)
        mer = P.reshape(-1, 3)
        lo, hi = mer.min(0), mer.max(0)
        kart = kart_nesnesi(ad + "_y", P, Us[0], mat_y, (lo + hi) / 2 * [1, 1, 0.8],
                            np.maximum((hi - lo) / 2, 0.1), egim=0.7)
        parcalar = [so, kart]
    else:
        (Un,), _ = yaprak_dokusu(A["varlik"], A["diff"], A["alfa"], [uv], yd, 1024)
        mat = malzeme("yaprak", yd, puruz=0.75)
        o = ag_nesnesi(ad + "_ag", co, tri, {"UVMap": Un}, mats=[mat])
        seyrelt(o, A["hedef"], aci=80)
        parcalar = [o]
    lod0 = birlestir(parcalar, ad + "_lod0")
    png, hw, z0, z1 = uzak_render([lod0], ad + "_uzak", piksel=384 * 384, en_fazla=512)
    uz = uzak_nesnesi(ad + "_uzak", png, hw, z0, z1, duzlem=2)
    dosyalar = {"lod0": disa_aktar(lod0, ad + "_lod0"), "uzak": disa_aktar(uz, ad + "_uzak")}
    boy, r = tac_olcusu([lod0])
    dosya_bilgisi(ad, dosyalar, {"lod0": ucgen(lod0), "uzak": ucgen(uz)}, boy, r, A["varlik"],
                  {"impostor_half_width_m": round(hw, 3)})


# ======================================================================== çimen
CIMEN_OBEK = [  # (öbek, x, y, dönüş derece)
    ("large_a", 0.00, 0.00, 0), ("large_b", -0.13, 0.05, 40), ("large_c", 0.14, -0.04, 100),
    ("mid_a", -0.06, -0.05, 200), ("mid_b", 0.08, 0.06, 300), ("mid_c", 0.20, 0.02, 30),
    ("tall_a", 0.02, 0.02, 10), ("tall_b", -0.09, 0.01, 150), ("tall_c", 0.11, -0.01, 250),
    ("small_a", -0.21, -0.02, 70), ("small_b", 0.25, 0.03, 120), ("mid_b", -0.19, 0.04, 220),
]


def cimen_yap():
    log("== cimen_kart (grass_medium_01)")
    v = "grass_medium_01"
    nesneler = kaynak_ac(v, "grass_medium_01_1k.gltf")
    sc = bpy.context.scene
    d = oku(doku_yolu(v, "grass_medium_01_diff_1k.jpg"))
    a = oku(doku_yolu(v, "grass_medium_01_alpha_1k.png"))
    kuru = oku(doku_yolu(v, "grass_medium_01_dry_diff_1k.jpg"))
    yesil_yol = yaz(np.concatenate([d[..., :3], a[..., :1]], 2), os.path.join(IS, "cimen_kaynak.png"))
    # kuru: Poly Haven kuru dokusu, biraz daha sarı ve açık
    k = kuru[..., :3].copy()
    lum = k @ np.array([0.3, 0.59, 0.11])
    k = np.clip(k * 0.85 + lum[..., None] * np.array([0.32, 0.26, 0.10]) * 0.6 + 0.02, 0, 1)
    kuru_yol = yaz(np.concatenate([k, a[..., :1]], 2), os.path.join(IS, "cimen_kuru_kaynak.png"))
    m = malzeme("cimen_kaynak", yesil_yol, puruz=0.8)
    kaynaklar = {n.split("grass_medium_01_")[1].replace("_LOD0", ""): o for n, o in nesneler.items()}
    parcalar = []
    for ad, x, y, rz in CIMEN_OBEK:
        src = kaynaklar[ad]
        c = src.copy()
        c.data = src.data.copy()
        c.data.materials.clear()
        c.data.materials.append(m)
        c.location = (x, y, 0.0)
        c.rotation_euler = (0.0, 0.0, math.radians(rz))
        c.scale = (1.25, 1.25, 1.3)
        sc.collection.objects.link(c)
        parcalar.append(c)
    for o in nesneler.values():
        bpy.data.objects.remove(o)
    bpy.context.view_layer.update()
    co = np.concatenate([diziler(o)["co"] for o in parcalar])
    log("  çimen tutamı: en %.2f m, derinlik %.2f m, boy %.2f m" % (
        np.ptp(co[:, 0]), np.ptp(co[:, 1]), co[:, 2].max()))
    sonuc = {}
    for ad, kaynak in (("cimen_kart", yesil_yol), ("cimen_kart_kuru", kuru_yol)):
        m.node_tree.nodes["Image Texture"].image = bpy.data.images.load(kaynak, check_existing=True)
        png, hw, z0, z1 = uzak_render(parcalar, ad, piksel=512 * 512, en_fazla=512)
        z0 = -0.02
        o = uzak_nesnesi(ad, png, hw, z0, z1, duzlem=3, mat_ad="cimen")
        sonuc[ad] = (disa_aktar(o, ad), ucgen(o), z1, hw)
    for ad, (yol, n, boy, hw) in sonuc.items():
        dosya_bilgisi(ad, {"card": yol}, {"card": n}, boy, None, v, {"width_m": round(2 * hw, 3)})


# ======================================================================== önizleme
def onizleme(yol):
    log("== önizleme")
    sc = sahne_sifirla()
    sutun = ["agac_ince", "agac_genis", "agac_zeytin", "agac_cam", "cali_1", "cali_2", "cali_3"]
    satirlar = [
        [(a, "lod0") for a in sutun],
        [(a, "lod1") for a in sutun[:4]] + [("cimen_kart", None), ("cimen_kart_kuru", None)],
        [(a, "uzak") for a in sutun],
    ]
    GEN, YUK = 1.0, 1.3125
    for r, satir in enumerate(satirlar):
        for c, (ad, lod) in enumerate(satir):
            dosya = os.path.join(OUT, ad + ("_" + lod if lod else "") + ".glb")
            if not os.path.exists(dosya):
                continue
            once = set(sc.objects)
            bpy.ops.import_scene.gltf(filepath=dosya)
            yeni = [o for o in sc.objects if o not in once and o.type == "MESH"]
            co = np.concatenate([diziler(o)["co"] for o in yeni])
            lo, hi = co.min(0), co.max(0)
            boy = hi[2] - min(lo[2], 0)
            en = max(hi[0] - lo[0], 1e-3)
            k = min(0.86 * GEN / en, (YUK - 0.22) / boy)
            ox = (c + 0.5) * GEN - 3.5
            oz = (2 - r) * YUK - 1.96875 + 0.17
            for o in yeni:
                o.matrix_world = Matrix.Translation((ox, 0, oz)) @ Matrix.Scale(k, 4) @ o.matrix_world
            b = BILGI.get(ad, {})
            n = b.get("triangles", {}).get(lod or "card", sum(ucgen(o) for o in yeni))
            yazi = "%s %s\n%d üçgen · %.1f m · %.0f KB" % (
                ad, lod or "", n, b.get("height_m", boy), os.path.getsize(dosya) / 1024)
            t = bpy.data.curves.new("yazi", "FONT")
            t.body = yazi
            t.size = 0.055
            t.align_x = "CENTER"
            to = bpy.data.objects.new("yazi", t)
            to.location = (ox, -5.0, oz - 0.075)
            to.rotation_euler = (math.radians(90), 0, 0)
            mt = bpy.data.materials.new("yazi")
            mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.02, 0.02, 0.03, 1)
            mt.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
            t.materials.append(mt)
            sc.collection.objects.link(to)
    # zemin şeritleri
    for r in range(3):
        bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0.6, (2 - r) * YUK - 1.96875 + 0.17))
        p = bpy.context.active_object
        p.scale = (7.2, 1.2, 1)
        mz = bpy.data.materials.new("zemin")
        mz.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.36, 0.33, 0.28, 1)
        p.data.materials.append(mz)
    cam = bpy.data.cameras.new("kamera")
    cam.type = "ORTHO"
    cam.ortho_scale = 7.0
    co_ = bpy.data.objects.new("kamera", cam)
    co_.location = (0, -50, 0)
    co_.rotation_euler = (math.radians(90), 0, 0)
    sc.collection.objects.link(co_)
    sc.camera = co_
    gunes = bpy.data.lights.new("gunes", "SUN")
    gunes.energy = 3.2
    gunes.angle = math.radians(3)
    go = bpy.data.objects.new("gunes", gunes)
    go.rotation_euler = (math.radians(55), 0, math.radians(-35))
    sc.collection.objects.link(go)
    w = bpy.data.worlds.new("gok")
    sc.world = w
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.62, 0.72, 0.85, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    R = sc.render
    R.resolution_x, R.resolution_y = 1600, 900
    R.film_transparent = False
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.cycles.transparent_max_bounces = 64
    sc.view_settings.view_transform = "AgX"
    R.image_settings.file_format = "PNG"
    R.image_settings.color_mode = "RGB"
    R.filepath = yol
    os.makedirs(os.path.dirname(yol), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    log("ÖNİZLEME", yol)


# ======================================================================== çalıştır
for A in AGACLAR:
    if secili(A["ad"]):
        agac_yap(A)
for A in CALILAR:
    if secili(A["ad"]):
        cali_yap(A)
if secili("cimen_kart") or secili("cimen"):
    cimen_yap()

sirali = {"_aciklama": "NN-SIM bitkileri (tools/blender/bitki.py). Kaynak: Poly Haven, CC0. Koordinatlar glTF/Godot: "
                       "+Y yukarı, metre, taban y = 0, gövde dibi orijinde. height_m: en yüksek nokta; "
                       "canopy_radius_m: gövde ekseninden yatay taç yarıçapı (lod0, %99,5 dilim); "
                       "impostor_half_width_m: uzak dörtgenlerin yarı genişliği. Malzemeler: yaprak, kabuk, "
                       "uzak, cimen (alfa MASK 0,4). yaprak rengi köşe rengiyle (COLOR_0, taç içi ortam "
                       "gölgesi) çarpılır; Godot bunu yalnızca ikinci yüzeyde açtığı için kabuk ilk yüzeydir "
                       "(gerekirse yaprak malzemesinde vertex_color_use_as_albedo = true yapılabilir)."}
for ad in [a["ad"] for a in AGACLAR] + [a["ad"] for a in CALILAR] + ["cimen_kart", "cimen_kart_kuru"]:
    if ad in BILGI:
        sirali[ad] = BILGI[ad]
with open(BILGI_YOL, "w") as f:
    json.dump(sirali, f, ensure_ascii=False, indent=2)
log("BİLGİ yazıldı", BILGI_YOL)
if ONIZLEME:
    onizleme(ONIZLEME)
shutil.rmtree(IS, ignore_errors=True)
log("BİTTİ")
