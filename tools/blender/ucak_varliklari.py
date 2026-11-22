# NN-SIM · Uçak Akademisi 3D modelleri: yüksek kanatlı eğitim uçağı ve küçük havaalanı eşyaları
# (Blender 5.x; her şey bu betikte üretilir, internetten hiçbir şey indirilmez)
#
# Üretilenler (glTF ikili, metre, +Y yukarı; hepsi verilen klasöre, oyunda shell/assets/modeller/):
#   ucak_lod0.glb            izlenen eğitim uçağı (Cessna 172 sınıfı, yüksek kanatlı, tek motorlu; ≤ 40 000 üçgen),
#                            PERVANESİZ ve dört kumanda yüzeyi OLMADAN: yuvarlatılmış dikdörtgen kesitlerden örülmüş
#                            gövde (burunda iki hava girişi, egzoz, yağ kapağı ve kaporta çizgileri), pervane konisi,
#                            ön cam, kapı ve arka yan camlar, tavanın arkasında arka cam (yarı saydam), kapı ve bagaj
#                            kapısı aralıkları, kapı kolları; NACA 2412 kanat (gövde yanından 2° V açısı, uca doğru
#                            daralan dış kısım), sabit flaplar, yuvarlak kanat uçları, dikmeler, yakıt kapakları, pitot,
#                            sol kanatta iniş feneri, bağlama halkaları; yatay ve dikey kuyruk (sırt yüzgeci), kuyruk
#                            konisi ucu ve beyaz fener, kanat uçlarında kırmızı (sol) ve yeşil (sağ) seyir fenerleri,
#                            dikey kuyrukta kırmızı çakar; antenler (iki telsiz çubuğu, VOR bıyığı, transponder); sabit
#                            üç tekerlekli iniş takımı (yaylı boru ana bacaklar, basamaklar, burun dikmesi ve makas,
#                            lastikler, jantlar, fren diskleri, tekerlek kaportaları), kuyruk pabucu; kabin içi: iç
#                            kaplama ve pervazlar, halı, gösterge panosu (altı temel kadran, motor göstergeleri, telsiz
#                            yığını), iki kumanda volanı, pedallar, iki ön koltuk, arka koltuk, sol koltukta kulaklıklı
#                            pilot (eller volanda, ayaklar pedalda); yanlarda iki şerit ve uydurma kuyruk kodu "TC-NNS"
#   ucak_lod1.glb            kalabalık uçağı (≤ 2 500 üçgen): kumanda yüzeyleri kanada ve kuyruğa katılmış, dönen
#                            pervanenin yarı saydam diski dahil; iç mekân yok, cam opak; aynı malzeme adları
#   ucak_kanatcik_sol.glb, ucak_kanatcik_sag.glb   kanatçıklar (dış firar kenarı, açıklıkta 2,92–4,98 m, veter 0,35 m)
#   ucak_irtifa_dumeni.glb   irtifa dümeni, iki yarısı tek dosyada
#   ucak_istikamet_dumeni.glb  istikamet dümeni (dikey kuyruk şeritleri dahil)
#                            Bu dört dosyanın orijini MENTEŞE ÇİZGİSİNİN ORTASIDIR, eksenleri uçağınkiyle aynıdır:
#                            oyun parçayı menteşe merkezine koyup menteşe ekseni çevresinde döndürür
#   ucak_pervane.glb         iki kanatlı pervane (çap 1,90 m, hatve 1,5 m; uçlarda açık bant); orijin göbek merkezi,
#                            dönme ekseni +X; kokpitten bakınca saat yönünde (+X çevresinde pozitif) döner
#   ucak_pervane_disk.glb    hızlı dönen pervanenin bulanık diski (alfa BLEND, iki yüzlü), aynı merkez
#   ucak_bilgi.json          sınır kutusu, açıklık, boy; pervane göbeği ve yarıçapı; her kumanda yüzeyi için menteşe
#                            merkezi, ekseni, pozitif komut işareti ve azami sapma; fener konumları, pilot gözü, takip
#                            kamerası önerisi, lastik temas noktaları, alanlar, üçgen sayıları, malzemeler
#   havaalani_hangar.glb     genel havacılık hangarı (30 × 24 m, 9 m; kemerli oluklu sac çatı, oluklu duvarlar; ön yüz
#                            +X'te, altı sürgülü kanadın ortası açık, içi karanlık ve tavan lambalı; yan servis kapısı,
#                            pencereli ofis eki, oluklar, iniş boruları, "HANGAR 2" yazısı)
#   havaalani_kule.glb       ≈ 14 m kontrol kulesi: taban binası, gövde, dışa eğik camlı sekizgen kabin, balkon
#                            korkuluğu, antenler, rüzgâr ölçer, döner işaret feneri
#   havaalani_ruzgar_direk.glb  6 m rüzgâr tulumu direği (menteşeli taban, kırmızı–beyaz bantlar, sabit yatak)
#   havaalani_ruzgar_tulumu_dolu.glb, havaalani_ruzgar_tulumu_bos.glb   turuncu–beyaz beş bantlı 3 m tulum (dolu:
#                            yatay; boş: sarkık) ve dönen çerçevesi; orijin direğin tepesindeki pivot, tulum +X'e uzanır
#   havaalani_pist_lambasi.glb  pist kenar lambası (0,36 m; "isik" ışıyan kubbe, rengini oyun verir)
#   havaalani_papi.glb       PAPI birimi (ayaklı kutu, +X'e bakan iki mercek "papi_lens")
#   havaalani_tabela_pist.glb, havaalani_tabela_yol.glb   kırmızı "09-27" pist bekleme tabelası ve sarı–siyah "A"
#                            yol konum tabelası (yazılar geometri; iki yüzde de)
#   havaalani_cit.glb        10 m örgü tel çit parçası (X boyunca, alfa MASK doku, dikenli tel kolları)
#   havaalani_yakit_kamyonu.glb  ≈ 7 m AVGAS dolum kamyonu
#   havaalani_bilgi.json     eşyaların ölçüleri, tulum pivot yüksekliği, PAPI mercek konumları, tabela ölçüleri,
#                            hangar kapı açıklığı, üçgen sayıları, malzemeler
#
# Eksenler: Blender'da ön +X, sol +Y, yukarı +Z (fizikteki gövde ekseniyle aynı). glTF'e +Y yukarı aktarılır;
# oyunda (Godot) ön +X, yukarı +Y, sağ +Z olur (Blender'daki −Y). Uçağın orijini ağırlık merkezidir; ölçüler
# core/nnsim-physics/src/plane.rs (PlaneParams::trainer) ile aynıdır: kanat açıklığı 11,0 m, kanat alanı 16,5 m²,
# ortalama aerodinamik veterin çeyreği x = 0,20 (kök kesitte z = 0,80), yatay kuyruk 3,0 m² (çeyrek veter
# x = −4,60, z = 0,10), dikey kuyruk 1,5 m², burun tekerleği x = 1,40, ana tekerlekler x = −0,35, y = ±1,25;
# yerde lastik altları z = −1,00. Havaalanı eşyalarının orijini ayak izinin ortası, zeminde.
#
# Her model tek bir nesnede birleştirilir; yüzeyler malzeme adlarıyla ayrılır, oyun bunları adla bulup boyar ya
# da değiştirir:
#   uçak    "govde" (beyaz boya), "serit" (şeritler, kuyruk bantları, kuyruk kodu, pervane konisi; oyun her uçağa
#           ayrı renk verir), "cam" (LOD0'da yarı saydam), "metal", "lastik" (lastikler, aralık çizgileri,
#           antenler), "ic" (kabin ve pilot: 512 piksellik renk atlası ve ışıma atlası, betikte üretilir),
#           "fener_sol" (kırmızı), "fener_sag" (yeşil), "fener_beyaz", "beacon" (kırmızı), "inis_feneri"
#           (hepsi ışıyan); pervane "pervane", disk ve LOD1'deki disk "pervane_disk"
#   hangar  "hangar_duvar", "hangar_cati", "hangar_kapi" (oluklu sac normal haritası), "ic_karanlik", "beton",
#           "metal", "cephe", "cam", "lamba" (ışıyan), "koyu", "yazi"
#   kule    "cephe", "beton", "koyu", "metal", "cam", "kule_cam" (yarı saydam), "isik_doner" (ışıyan)
#   diğer   tulum "tulum" (bant dokusu, iki yüzlü), direk "direk"/"direk_kirmizi"; lamba "isik"; PAPI
#           "papi_lens"; tabelalar "tabela_*_zemin", "tabela_*_yazi", "tabela_kasa"; çit "cit_ag" (alfa MASK),
#           "cit_direk"; kamyon "kamyon_boya", "tank", "kamyon_yazi", "far", "stop" ve ortak adlar
#
# Çalıştırma (ikinci ve üçüncü argüman isteğe bağlı: Eevee önizlemeleri, 1600 × 900):
#   nice -n 10 /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/ucak_varliklari.py -- shell/assets/modeller \
#       reports/ekran/ucak_onizleme.png reports/ekran/havaalani_onizleme.png
#   Ek bayraklar: --sadece=ucak ya da --sadece=havaalani (yalnızca o grup üretilir),
#   --kokpit=<png> (pilot gözünden denetim görüntüsü), --gecici=<klasör> (önizleme ara görüntüleri için)

import json
import math
import os
import sys
import tempfile

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, geometry
from mathutils.bvhtree import BVHTree

_A = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
BAYRAK = dict(a[2:].split("=", 1) for a in _A if a.startswith("--") and "=" in a)
ARGS = [a for a in _A if not a.startswith("--")]
OUT = ARGS[0] if ARGS else "/tmp/nnsim_modeller"
ONIZLEME_UCAK = ARGS[1] if len(ARGS) > 1 else None
ONIZLEME_ALAN = ARGS[2] if len(ARGS) > 2 else None
SADECE = BAYRAK.get("sadece")
GECICI = BAYRAK.get("gecici") or (tempfile.mkdtemp(prefix="nnsim_ucak_")   # önizleme ara görüntüleri
                                  if ONIZLEME_UCAK or ONIZLEME_ALAN else None)
os.makedirs(OUT, exist_ok=True)

UCGEN = {}      # dosya → üçgen sayısı
SINIR = {}      # dosya → Godot koordinatında sınır kutusu
MALZ = {}       # dosya → malzeme adları
BILGI = {}      # ölçüler (önizleme ve bilgi dosyaları için)
SINIR_UCGEN = {"ucak_lod0.glb": 40000, "ucak_lod1.glb": 2500, "ucak_pervane.glb": 3000,
               "ucak_pervane_disk.glb": 200, "ucak_kanatcik_sol.glb": 1500, "ucak_kanatcik_sag.glb": 1500,
               "ucak_irtifa_dumeni.glb": 1500, "ucak_istikamet_dumeni.glb": 1500,
               "havaalani_hangar.glb": 20000, "havaalani_kule.glb": 15000, "havaalani_pist_lambasi.glb": 300,
               "havaalani_papi.glb": 1000, "havaalani_tabela_pist.glb": 500, "havaalani_tabela_yol.glb": 500,
               "havaalani_yakit_kamyonu.glb": 8000, "havaalani_ruzgar_direk.glb": 1500,
               "havaalani_ruzgar_tulumu_dolu.glb": 1500, "havaalani_ruzgar_tulumu_bos.glb": 1500,
               "havaalani_cit.glb": 600}


# ------------------------------------------------------------------ dönüşümler
def Rx(d):
    return Matrix.Rotation(math.radians(d), 4, "X")


def Ry(d):
    return Matrix.Rotation(math.radians(d), 4, "Y")


def Rz(d):
    return Matrix.Rotation(math.radians(d), 4, "Z")


def Tr(x, y, z):
    return Matrix.Translation((x, y, z))


def Sc(x, y, z):
    return Matrix.Diagonal((x, y, z, 1.0))


# Yerel (x, y, z) → dünya (z, x, y): XY'de çizilen çokgen YZ düzlemine, çekim yönü +X olur
YZX = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
# Yerel (x, y, z) → dünya (x, z, y): XY'de çizilen çokgen XZ düzlemine (yandan görünüş), çekim yönü +Y
XZY = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
AYNA_Y = Sc(1.0, -1.0, 1.0)   # sol yarıdan sağ yarıya (Model.add yüzleri kendisi çevirir)


def godot(v):
    """Blender (x ileri, y sol, z yukarı) → Godot (x ileri, y yukarı, z sağ)"""
    return [round(v[0], 4) + 0.0, round(v[2], 4) + 0.0, round(-v[1], 4) + 0.0]


def godot_yon(v):
    v = Vector(v).normalized()
    return [round(v[0], 5) + 0.0, round(v[2], 5) + 0.0, round(-v[1], 5) + 0.0]


# ------------------------------------------------------------------ malzemeler ve dokular
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def mat(name, color, rough=0.5, metal=0.0, coat=0.0, emit=None, strength=0.0, two_sided=False, alpha=None):
    """alpha: sayı verilirse yarı saydam (glTF alphaMode BLEND, temel renk alfası)"""
    m = bpy.data.materials.get(name)
    if m is not None:
        return m
    m = bpy.data.materials.new(name)
    b = bsdf(m)
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    if emit is not None:
        b.inputs["Emission Color"].default_value = (*emit, 1.0)
        b.inputs["Emission Strength"].default_value = strength
    if alpha is not None:
        b.inputs["Alpha"].default_value = alpha
        m.surface_render_method = "BLENDED"
    # glTF: arka yüz ayıklaması açıksa tek yüzlü (doubleSided yok), kapalıysa iki yüzlü yazılır
    m.use_backface_culling = not two_sided
    m.diffuse_color = (*color, 1.0 if alpha is None else alpha)
    return m


def image(name, rgba, noncolor=False):
    """numpy dizisinden (satır 0 alt kenar, RGBA, 0–1; renkler sRGB) dosyaya gömülecek PNG görüntü"""
    h, w = rgba.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True)
    if noncolor:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.ascontiguousarray(rgba, dtype=np.float32).ravel())
    img.pack()
    return img


def tex(m, img, socket, strength=1.0, alpha=None):
    """Görüntüyü malzemeye bağlar. alpha="MASK": Math(Round) üzerinden (glTF alphaMode MASK, eşik 0,5);
    alpha="BLEND": doğrudan Alpha'ya (glTF alphaMode BLEND)"""
    nt = m.node_tree
    b = bsdf(m)
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    if socket == "Normal":
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = strength
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    else:
        nt.links.new(t.outputs["Color"], b.inputs[socket])
    if alpha == "MASK":
        r = nt.nodes.new("ShaderNodeMath")
        r.operation = "ROUND"
        nt.links.new(t.outputs["Alpha"], r.inputs[0])
        nt.links.new(r.outputs[0], b.inputs["Alpha"])
        m.surface_render_method = "DITHERED"
    elif alpha == "BLEND":
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
        m.surface_render_method = "BLENDED"


def normal_dizisi(h, K):
    """Yükseklik haritasından (döşenir) OpenGL düzeninde normal haritası"""
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5
    nx, ny = -K * dx, -K * dy
    L = np.sqrt(nx * nx + ny * ny + 1.0)
    n = np.ones(h.shape + (4,), np.float32)
    n[..., 0] = nx / L * 0.5 + 0.5
    n[..., 1] = ny / L * 0.5 + 0.5
    n[..., 2] = 1.0 / L * 0.5 + 0.5
    return n


def gurultu(n, olcek, tohum, oktav=4):
    """Döşenebilir değer gürültüsü (0–1), n × n"""
    rng = np.random.default_rng(tohum)
    out = np.zeros((n, n), np.float32)
    top = 0.0
    for o in range(oktav):
        k = olcek * 2 ** o
        g = rng.random((k, k)).astype(np.float32)
        t = np.arange(n) / n * k
        i0 = np.floor(t).astype(int)
        f = t - i0
        f = f * f * (3 - 2 * f)
        i1 = (i0 + 1) % k
        i0 %= k
        a = g[i0][:, i0] * (1 - f)[None, :] + g[i0][:, i1] * f[None, :]
        b = g[i1][:, i0] * (1 - f)[None, :] + g[i1][:, i1] * f[None, :]
        out += (a * (1 - f)[:, None] + b * f[:, None]) * 0.5 ** o
        top += 0.5 ** o
    return out / top


# ------------------------------------------------------------------ geometri
def new_bm():
    b = bmesh.new()
    b.loops.layers.uv.new("UVMap")
    return b


def shade(b, angle):
    """angle None: düz gölgeleme; sayı: yüzleri arasındaki açı bundan küçük kenarlar yumuşak"""
    if angle is None:
        for f in b.faces:
            f.smooth = False
        return
    lim = math.radians(angle) + 1e-4
    for f in b.faces:
        f.smooth = True
    for e in b.edges:
        lf = e.link_faces
        e.smooth = len(lf) == 2 and lf[0].normal.angle(lf[1].normal, 0.0) <= lim


def uv_box(b, uvl, s):
    """Parçanın kendi eksenlerinde kutu izdüşümü; s: metre başına doku tekrarı"""
    for f in b.faces:
        n = f.normal
        ax = max(range(3), key=lambda k: abs(n[k]))
        for lp in f.loops:
            c = lp.vert.co
            lp[uvl].uv = (c.x * s, c.y * s) if ax == 2 else ((c.y * s, c.z * s) if ax == 0 else (c.x * s, c.z * s))


def uv_nokta(u, v):
    """Bütün yüzleri atlasın tek bir noktasına eşler (düz renkli parça)"""
    def f(b, uvl):
        for fc in b.faces:
            for lp in fc.loops:
                lp[uvl].uv = (u, v)
    return f


class Model:
    """Parçaları tek bir bmesh'te toplar; her parça kendi malzemesini, gölgelemesini ve UV'sini taşır"""

    def __init__(self, name):
        self.name = name
        self.bm = new_bm()
        self.mats = []

    def add(self, b, m, M=None, smooth=None, uv=None):
        """b: parçanın bmesh'i (tüketilir); m: malzeme ya da yüzlerin material_index'iyle seçilen liste;
        M: parça → model dönüşümü; smooth: shade(); uv: None, metre başına tekrar (kutu izdüşümü,
        parçanın kendi eksenlerinde) ya da işlev(b, uv_katmanı)"""
        mats = list(m) if isinstance(m, (list, tuple)) else [m]
        remap = []
        for mm in mats:
            if mm not in self.mats:
                self.mats.append(mm)
            remap.append(self.mats.index(mm))
        uvl = b.loops.layers.uv.active
        b.normal_update()
        if callable(uv):
            uv(b, uvl)
        elif uv is not None:
            uv_box(b, uvl, uv)
        if M is not None:
            bmesh.ops.transform(b, matrix=M, verts=b.verts)
            if M.to_3x3().determinant() < 0:
                bmesh.ops.reverse_faces(b, faces=b.faces)
        b.normal_update()
        if smooth != "hazir":
            shade(b, smooth)
        for f in b.faces:
            f.material_index = remap[min(f.material_index, len(remap) - 1)] if len(mats) > 1 else remap[0]
        me = bpy.data.meshes.new("gecici")
        b.to_mesh(me)
        b.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)

    def finish(self, shift=None, triangulate=True):
        """triangulate: beşgen ve üstü yüzler üçgenlenir (glTF teğetleri yalnızca üçgen ve dörtgenle
        hesaplanabiliyor; üçgen sayısı değişmez)"""
        if shift is not None:
            bmesh.ops.translate(self.bm, vec=shift, verts=self.bm.verts)
        if triangulate:
            bmesh.ops.triangulate(self.bm, faces=[f for f in self.bm.faces if len(f.verts) > 4],
                                  quad_method="BEAUTY", ngon_method="EAR_CLIP")
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(self.name, me)
        bpy.context.collection.objects.link(o)
        return o


def area2(pts):
    n = len(pts)
    return sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))


def oriented(pts, ccw):
    pts = list(pts)
    return pts if (area2(pts) > 0) == ccw else pts[::-1]


def circle(r, n, phase=0.0, cx=0.0, cy=0.0):
    return [(cx + r * math.cos(phase + 2 * math.pi * i / n), cy + r * math.sin(phase + 2 * math.pi * i / n))
            for i in range(n)]


def rect(a, b):
    return [(-a / 2, -b / 2), (a / 2, -b / 2), (a / 2, b / 2), (-a / 2, b / 2)]


def rrect(x0, x1, y0, y1, r, n=4):
    """Köşeleri r yarıçapıyla yuvarlatılmış dikdörtgen (n = 1: pah kırılmış)"""
    pts = []
    for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def prism(outline, z0, z1, holes=(), bottom=True, outer=True, top=True):
    """XY düzlemindeki çokgeni (delikleriyle) z0–z1 arasında katı cisme çeker; bottom/outer/top False
    ise o yüz atlanır"""
    b = new_bm()
    loops = [oriented(outline, True)] + [oriented(h, False) for h in holes]
    bot = [[b.verts.new((x, y, z0)) for x, y in lp] for lp in loops]
    tp = [[b.verts.new((x, y, z1)) for x, y in lp] for lp in loops]
    if not holes:
        if top:
            b.faces.new(tp[0])
        if bottom:
            b.faces.new(bot[0][::-1])
    else:
        flat_ = [p for lp in loops for p in lp]
        tv = [v for lp in tp for v in lp]
        bv = [v for lp in bot for v in lp]
        for i, j, k in geometry.tessellate_polygon([[Vector((x, y, 0.0)) for x, y in lp] for lp in loops]):
            if area2([flat_[i], flat_[j], flat_[k]]) < 0:
                j, k = k, j
            if top:
                b.faces.new((tv[i], tv[j], tv[k]))
            if bottom:
                b.faces.new((bv[i], bv[k], bv[j]))
    for li, (lb, lt) in enumerate(zip(bot, tp)):
        if li == 0 and not outer:
            continue
        n = len(lb)
        for i in range(n):
            j = (i + 1) % n
            b.faces.new((lb[i], lb[j], lt[j], lt[i]))
    for v in [v for v in b.verts if not v.link_faces]:
        b.verts.remove(v)
    return b


def flat(outline, z, holes=()):
    """Yalnızca üst yüz: z yüksekliğinde (delikli) düz çokgen, yukarı bakar"""
    return prism(outline, z - 1e-4, z, holes, bottom=False, outer=False)


def lathe(prof, seg, closed=False, phase=0.0):
    """(r, z) profilini Z ekseni çevresinde döndürür; r = 0 noktaları kutup olur. Profil alttan dışa,
    yukarı ve içe doğru gider (yüzler dışa bakar); closed=True: kapalı kesit (halka)"""
    b = new_bm()
    rings = []
    for r, z in prof:
        if r < 1e-9:
            rings.append([b.verts.new((0.0, 0.0, z))])
        else:
            rings.append([b.verts.new((r * math.cos(phase + 2 * math.pi * i / seg),
                                       r * math.sin(phase + 2 * math.pi * i / seg), z)) for i in range(seg)])
    n = len(rings)
    for k0, k1 in [(k, k + 1) for k in range(n - 1)] + ([(n - 1, 0)] if closed else []):
        A, B = rings[k0], rings[k1]
        if len(A) == 1 and len(B) == 1:
            continue
        for i in range(seg):
            j = (i + 1) % seg
            if len(A) == 1:
                b.faces.new((A[0], B[j], B[i]))
            elif len(B) == 1:
                b.faces.new((A[i], A[j], B[0]))
            else:
                b.faces.new((A[i], A[j], B[j], B[i]))
    return b


def rbox(size, r=0.0, seg=2, inset=0.0):
    """Kenarları r ile yuvarlatılmış kutu (merkezi orijinde)"""
    b = new_bm()
    bmesh.ops.create_cube(b, size=1.0)
    bmesh.ops.scale(b, vec=Vector(size), verts=b.verts)
    if r > 0:
        bmesh.ops.bevel(b, geom=list(b.edges), offset=r, offset_type="OFFSET", segments=seg, profile=0.5,
                        affect="EDGES", clamp_overlap=True)
        if inset > 0:
            b.normal_update()
            big = [f for f in b.faces if max(abs(c) for c in f.normal) > 0.9999]
            bmesh.ops.inset_individual(b, faces=big, thickness=inset, depth=0.0, use_even_offset=True)
    return b


def kutu(x0, x1, y0, y1, z0, z1):
    return prism([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1)


def sweep(path, prof, closed=False, caps=True, up=None, scales=None):
    """prof kesitini (yol normali ve binormali yönünde, saat yönünün tersine) yol boyunca paralel
    taşınan çerçeveyle çeker; scales: noktalara göre kesit ölçeği"""
    b = new_bm()
    P = [Vector(p) for p in path]
    n = len(P)
    T = []
    for i in range(n):
        if closed or 0 < i < n - 1:
            t = (P[(i + 1) % n] - P[i]).normalized() + (P[i] - P[i - 1]).normalized()
        elif i == 0:
            t = P[1] - P[0]
        else:
            t = P[-1] - P[-2]
        T.append(t.normalized())
    ref = Vector(up) if up is not None else (Vector((0, 0, 1)) if abs(T[0].z) < 0.9 else Vector((1, 0, 0)))
    N = (ref - T[0] * ref.dot(T[0])).normalized()
    rings = []
    for i in range(n):
        if i > 0:
            N = T[i - 1].rotation_difference(T[i]) @ N
            N = (N - T[i] * N.dot(T[i])).normalized()
        B = T[i].cross(N)
        s = scales[i] if scales else 1.0
        sx, sy = (float(s), float(s)) if not isinstance(s, (tuple, list)) else (float(s[0]), float(s[1]))
        rings.append([b.verts.new(P[i] + sx * pa * N + sy * pb * B) for pa, pb in prof])
    m = len(prof)
    for i0, i1 in [(i, i + 1) for i in range(n - 1)] + ([(n - 1, 0)] if closed else []):
        A, C = rings[i0], rings[i1]
        for k in range(m):
            k1 = (k + 1) % m
            b.faces.new((A[k], A[k1], C[k1], C[k]))
    if caps and not closed:
        b.faces.new(rings[0][::-1])
        b.faces.new(rings[-1])
    return b


def boru(p0, p1, r0, r1=None, seg=8, kapak=True):
    """p0'dan p1'e konik boru"""
    r1 = r0 if r1 is None else r1
    b = lathe([(0.0, 0.0), (r0, 0.0), (r1, 1.0), (0.0, 1.0)] if kapak else [(r0, 0.0), (r1, 1.0)], seg)
    d = Vector(p1) - Vector(p0)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    M = Tr(*p0) @ q.to_matrix().to_4x4() @ Sc(1.0, 1.0, d.length)
    bmesh.ops.transform(b, matrix=M, verts=b.verts)
    return b


def kure(r, seg=12, hat=6, sx=1.0, sy=1.0, sz=1.0):
    prof = [(r * math.sin(math.pi * k / hat), -r * math.cos(math.pi * k / hat)) for k in range(hat + 1)]
    prof[0] = (0.0, -r)
    prof[-1] = (0.0, r)
    b = lathe(prof, seg)
    bmesh.ops.scale(b, vec=(sx, sy, sz), verts=b.verts)
    return b


def bezier(p0, p1, p2, p3, n):
    out = []
    for i in range(n + 1):
        t = i / n
        a, bb, c, d = (1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3
        out.append(tuple(a * p0[k] + bb * p1[k] + c * p2[k] + d * p3[k] for k in range(len(p0))))
    return out


def pchip(xs, ys):
    """Monoton kübik ara değer (Fritsch–Carlson): kontrol noktaları arasında taşmasız, düzgün eğri.
    xs azalan da olabilir."""
    xs = np.asarray(xs, float)
    ys = np.asarray(ys, float)
    if xs[0] > xs[-1]:
        xs, ys = xs[::-1], ys[::-1]
    h = np.diff(xs)
    d = np.diff(ys) / h
    m = np.zeros_like(ys)
    m[0], m[-1] = d[0], d[-1]
    for k in range(1, len(xs) - 1):
        if d[k - 1] * d[k] > 0:
            w1, w2 = 2 * h[k] + h[k - 1], h[k] + 2 * h[k - 1]
            m[k] = (w1 + w2) / (w1 / d[k - 1] + w2 / d[k])

    def f(x):
        x = min(max(x, xs[0]), xs[-1])
        k = int(np.clip(np.searchsorted(xs, x) - 1, 0, len(xs) - 2))
        t = (x - xs[k]) / h[k]
        h00, h10, h01, h11 = 2 * t ** 3 - 3 * t ** 2 + 1, t ** 3 - 2 * t ** 2 + t, -2 * t ** 3 + 3 * t ** 2, t ** 3 - t ** 2
        return float(h00 * ys[k] + h10 * h[k] * m[k] + h01 * ys[k + 1] + h11 * h[k] * m[k + 1])
    return f


def icinde(p, poly):
    """(x, z) noktası çokgenin içinde mi (çift–tek kuralı)"""
    x, z = p
    ic = False
    n = len(poly)
    for i in range(n):
        x1, z1 = poly[i]
        x2, z2 = poly[(i + 1) % n]
        if (z1 > z) != (z2 > z):
            xk = x1 + (z - z1) * (x2 - x1) / (z2 - z1)
            if x < xk:
                ic = not ic
    return ic


def yazi_bm(metin, boy, cozunurluk=2, kalin=0.0):
    """Blender'ın gömülü yazı tipiyle düz (kalınlıksız) yazı ağı: XY düzleminde, ortası orijinde,
    +Z'ye bakar. kalin > 0: harfler bu kadar kalınlaştırılır (eğri ofseti)"""
    cu = bpy.data.curves.new("yazi", "FONT")
    cu.body = metin
    cu.size = boy
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    cu.resolution_u = cozunurluk
    cu.fill_mode = "BOTH"
    if kalin:
        cu.offset = kalin
    o = bpy.data.objects.new("yazi", cu)
    bpy.context.collection.objects.link(o)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    b = new_bm()
    b.from_mesh(me)
    bpy.data.objects.remove(o)
    bpy.data.curves.remove(cu)
    bpy.data.meshes.remove(me)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
    b.normal_update()
    for f in b.faces:
        if f.normal.z < 0:
            f.normal_flip()
    return b


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def sinir(o):
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return {"min": godot((lo.x, hi.y, lo.z)), "max": godot((hi.x, lo.y, hi.z))}


EXPORT_OPTS = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())


def export(o, filename, tangents=False):
    for x in bpy.context.scene.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    path = os.path.join(OUT, filename)
    opts = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                export_texcoords=True, export_normals=True, export_tangents=tangents, export_animations=False)
    bpy.ops.export_scene.gltf(**{k: v for k, v in opts.items() if k in EXPORT_OPTS or k == "filepath"})
    n = tris(o)
    UCGEN[filename] = n
    SINIR[filename] = sinir(o)
    MALZ[filename] = [m.name for m in o.data.materials]
    print("DIŞA AKTARILDI %-34s %6d üçgen %7.0f KB  %s" % (filename, n, os.path.getsize(path) / 1024,
                                                         ",".join(MALZ[filename])))
    if n > SINIR_UCGEN.get(filename, 10 ** 9):
        raise SystemExit("ÜÇGEN SINIRI AŞILDI: %s %d > %d" % (filename, n, SINIR_UCGEN[filename]))


# ================================================================== UÇAK
# Ölçüler fizikle (core/nnsim-physics/src/plane.rs, PlaneParams::trainer) aynı gövde ekseninde: x ileri,
# y sol, z yukarı, metre, orijin ağırlık merkezi.
KANAT_HK_X = 0.58          # kanat hücum kenarı (planda düz); çeyrek veter ortalama aerodinamik veterde x = 0,20
KANAT_Z = 0.80             # kök kesitte çeyrek veterin yüksekliği
KANAT_KIRIK = 0.55         # V açısı (dihedral) gövde yanında başlar
KANAT_DUZ = 2.90           # sabit veterli iç kısım burada biter, dış kısım uca doğru daralır
KANAT_UC = 5.50            # yarım açıklık (11,0 m)
VETER_KOK, VETER_UC = 1.61, 1.15   # alan 16,5 m²
DIHEDRAL = 2.0
TAKILMA = 2.0              # kanat takılma açısı (fizik: 0,035 rad)
FLAP = (0.58, 2.88)        # sabit (kapalı) flap açıklığı
FLAP_ORAN = 0.745          # kanadın flap önünde bittiği veter oranı
KANATCIK = (2.92, 4.98)    # kanatçık açıklığı (gövde ortasından, kanat düzleminde)
KANATCIK_VETER = 0.35
# Yatay kuyruk: alan 3,0 m², çeyrek veter x = −4,60, z = 0,10; irtifa dümeni veterin arka %40'ı
YK_MENTESE_X = -4.90
YK_Z = 0.10
YK_YARI = 1.70
YK_TAKILMA = -0.022        # rad (fizik)
YK_VETER = (0.66, 0.36)    # sabit kısım kökte ve uçta
ID_VETER = (0.44, 0.30)    # irtifa dümeni kökte ve uçta
ID_KOK_Y = 0.16
# Dikey kuyruk: alan ≈ 1,5 m²; istikamet dümeni arka ≈ %40
DK_KOK_Z = 0.42
DK_UST_Z = 1.62
DK_HK = (-3.95, -4.92)     # hücum kenarı x: kökte ve üstte
IST_MENTESE = ((-5.13, 0.22), (-5.27, 1.62))   # mentese çizgisi (x, z): alt ve üst uç
IST_VETER = (0.45, 0.35)
DK_SERIT = ((1.16, 1.29), (1.33, 1.36))   # dikey kuyruktaki şerit bantları (z)
# Pervane: iki kanat, çap 1,90 m; göbek merkezi; kök kesitinde kanat ucu yerden 0,25 m yukarıda
PERVANE_R = 0.95
PERVANE_X = 2.13
GOBEK_Z = 0.20
PERVANE_HATVE = 1.50
KONIK = (2.03, 2.42, 0.205)        # pervane konisi (spinner): arka x, uç x, yarıçap
# Tekerlekler (yerde dururken lastik altı z = −1,00; fizikteki temas noktaları z = −1,05, yay sıkışmasıyla)
YER_Z = -1.00
BURUN_TEKER = (1.40, 0.0, 0.19, 0.125)     # x, y, yarıçap, genişlik
ANA_TEKER = (-0.35, 1.25, 0.215, 0.15)
KUYRUK_PABUC = (-5.00, 0.0, -0.05)
BURUN_SERT = (2.30, 0.0, -0.75)
# Kokpit: sol koltuk, pilotun gözü
KOLTUK_Y = 0.26           # ön koltukların ortası (sol +y, sağ −y)
GOZ = (0.05, KOLTUK_Y, 0.54)
TABAN_Z = -0.35
PANO_X = 0.78
ATES_X = 1.06              # yangın perdesi / ön cam tabanı
ARKA_PERDE_X = -1.95
SIYAH_UV = None            # iç atlasında siyah (atlas kurulunca doldurulur)


def _k(pts):
    return pchip([p[0] for p in pts], [p[1] for p in pts])


# Gövde kesiti: yuvarlatılmış dikdörtgen. Üst çizgi, alt çizgi, yarı genişlik (alt yan), üst daralma
# oranı ve köşe yarıçapları istasyona göre (x azalan) monoton kübik eğrilerle verilir.
G_ZT = _k([(2.00, 0.43), (1.75, 0.44), (1.40, 0.447), (1.06, 0.45), (0.98, 0.50), (0.86, 0.585), (0.74, 0.665),
           (0.64, 0.73), (0.56, 0.78), (0.48, 0.80), (-0.55, 0.80), (-0.75, 0.79), (-0.90, 0.77), (-1.00, 0.75),
           (-1.10, 0.73), (-1.25, 0.70), (-1.45, 0.66), (-1.65, 0.61), (-1.85, 0.57), (-2.10, 0.53),
           (-2.50, 0.49), (-3.00, 0.455), (-3.50, 0.435), (-4.00, 0.42), (-4.50, 0.41), (-5.12, 0.40)])
G_ZB = _k([(2.00, -0.12), (1.94, -0.20), (1.86, -0.28), (1.75, -0.345), (1.58, -0.39), (1.35, -0.415),
           (1.10, -0.42), (-0.90, -0.42), (-1.30, -0.40), (-1.70, -0.355), (-2.10, -0.30), (-2.60, -0.22),
           (-3.10, -0.145), (-3.60, -0.075), (-4.10, -0.01), (-4.60, 0.045), (-5.12, 0.10)])
G_W = _k([(2.00, 0.44), (1.90, 0.465), (1.70, 0.485), (1.40, 0.50), (1.06, 0.51), (0.70, 0.53), (-0.80, 0.53),
          (-1.20, 0.51), (-1.60, 0.47), (-2.00, 0.42), (-2.50, 0.355), (-3.00, 0.295), (-3.50, 0.24),
          (-4.00, 0.19), (-4.50, 0.145), (-5.12, 0.095)])
G_WT = _k([(2.00, 0.95), (1.06, 0.95), (0.80, 0.90), (-1.20, 0.89), (-2.00, 0.92), (-5.12, 0.95)])
G_RT = _k([(2.00, 0.20), (1.06, 0.22), (0.70, 0.20), (0.40, 0.13), (-1.20, 0.12), (-2.00, 0.13), (-3.00, 0.11),
           (-4.00, 0.085), (-5.12, 0.06)])
G_RB = _k([(2.00, 0.20), (1.70, 0.20), (1.06, 0.17), (0.60, 0.12), (-1.20, 0.12), (-2.50, 0.11), (-4.00, 0.08),
           (-5.12, 0.06)])
BURUN_X, KUYRUK_X = 2.00, -5.12
ISTASYON = [2.000, 1.998, 1.992, 1.982, 1.968, 1.945, 1.91, 1.86, 1.80, 1.72, 1.62, 1.50, 1.36, 1.22, 1.10, 1.06,
            1.02, 0.96, 0.90, 0.84, 0.78, 0.72, 0.66, 0.60, 0.54, 0.46, 0.30, 0.12, -0.06, -0.24, -0.42, -0.60,
            -0.76, -0.90, -1.00, -1.10, -1.20, -1.32, -1.45, -1.60, -1.75, -1.90, -2.06, -2.25, -2.50, -2.80,
            -3.10, -3.40, -3.70, -4.00, -4.30, -4.60, -4.85, -5.00, -5.12]
BURUN_PAH = {2.000: 0.045, 1.998: 0.028, 1.992: 0.014, 1.982: 0.005}   # burun dudağının yuvarlatılması


def kesit(x, inset=0.0):
    zt, zb, w = G_ZT(x) - inset, G_ZB(x) + inset, G_W(x) - inset
    wt = w * G_WT(x)
    h = zt - zb
    rt = max(0.008, min(G_RT(x) - inset, 0.95 * wt, 0.42 * h))
    rb = max(0.008, min(G_RB(x) - inset, 0.95 * w, 0.42 * h))
    return zt, zb, w, wt, rt, rb


def yarim_halka(x, inset=0.0, k=(2, 6, 5, 7, 3)):
    """Kesitin sol yarısı (y ≥ 0): alt ortadan üst ortaya (y, z) noktaları"""
    zt, zb, w, wt, rt, rb = kesit(x, inset)
    k1, k2, k3, k4, k5 = k
    pts = [(0.0, zb)]
    pts += [((w - rb) * j / k1, zb) for j in range(1, k1 + 1)]
    for j in range(1, k2 + 1):
        a = -math.pi / 2 + math.pi / 2 * j / k2
        pts.append((w - rb + rb * math.cos(a), zb + rb + rb * math.sin(a)))
    for j in range(1, k3 + 1):
        t = j / k3
        pts.append((w + (wt - w) * t, zb + rb + (zt - rt - zb - rb) * t))
    for j in range(1, k4 + 1):
        a = math.pi / 2 * j / k4
        pts.append((wt - rt + rt * math.cos(a), zt - rt + rt * math.sin(a)))
    pts += [((wt - rt) * (1 - j / k5), zt) for j in range(1, k5 + 1)]
    return pts


def halka(x, inset=0.0, k=(2, 6, 5, 7, 3)):
    """Tam kesit: alt orta → sol yan → üst orta → sağ yan (y, z)"""
    h = yarim_halka(x, inset, k)
    return h + [(-y, z) for y, z in h[-2:0:-1]]


def _taraf(f, taraf):
    if taraf == "iki":
        return True
    c = f.calc_center_median()
    if taraf == "sol":
        return c.y > 0.02 and f.normal.y > 0.2
    return c.y < -0.02 and f.normal.y < -0.2


def bolge_kes(b, poly, taraf, pay=0.004):
    """Yandan görünüşte (x, z) çokgenin kenarları boyunca yüzeyi keser: kenarın düzlemi y eksenini içerir,
    yalnızca kenarın çevresindeki yüzler kesilir"""
    n = len(poly)
    for i in range(n):
        (x1, z1), (x2, z2) = poly[i], poly[(i + 1) % n]
        if math.hypot(x2 - x1, z2 - z1) < 1e-6:
            continue
        no = Vector((-(z2 - z1), 0.0, x2 - x1)).normalized()
        xa, xb, za, zb = min(x1, x2) - pay, max(x1, x2) + pay, min(z1, z2) - pay, max(z1, z2) + pay
        yuz = []
        for f in b.faces:
            vx = [v.co.x for v in f.verts]
            vz = [v.co.z for v in f.verts]
            if max(vx) < xa or min(vx) > xb or max(vz) < za or min(vz) > zb:
                continue
            if _taraf(f, taraf):
                yuz.append(f)
        if yuz:
            ed = list({e for f in yuz for e in f.edges})
            vs = list({v for f in yuz for v in f.verts})
            bmesh.ops.bisect_plane(b, geom=yuz + ed + vs, dist=1e-5, plane_co=(x1, 0.0, z1), plane_no=no)
            b.normal_update()


def bolge_ata(b, poly, taraf, mi, yalniz=None):
    """Merkezi çokgenin içinde kalan yüzlere malzeme verir (yalniz: yalnızca bu malzemedekiler)"""
    for f in b.faces:
        if yalniz is not None and f.material_index not in yalniz:
            continue
        if not _taraf(f, taraf):
            continue
        c = f.calc_center_median()
        if icinde((c.x, c.z), poly):
            f.material_index = mi


# Pencereler ve şeritler yandan görünüşte (x, z). Ön cam sütunu (A sütunu) doğrusu:
def _a_sutun(z):
    return 1.04 - (z - 0.34) / 0.8636


ON_CAM = [(ATES_X + 0.002, 0.34 + (1.04 - ATES_X - 0.002) * 0.8636), (ATES_X + 0.002, 1.2), (0.52, 1.2),
          (0.52, 0.34 + (1.04 - 0.52) * 0.8636)]
KAPI_CAMI = [(0.93, 0.20), (0.93, 0.370), (_a_sutun(0.66) - 0.075, 0.66), (-0.06, 0.66), (-0.06, 0.20)]
ARKA_YAN_CAM = [(-0.17, 0.20), (-0.95, 0.20), (-1.16, 0.60), (-0.17, 0.66)]
ARKA_CAM = [(-1.13, 0.68), (-1.13, 1.2), (-1.80, 1.2), (-1.80, 0.52)]
_SU = [(1.85, 0.06), (1.06, 0.10), (-0.9, 0.15), (-2.5, 0.22), (-4.0, 0.29), (-5.16, 0.33)]
_SA = [(1.85, -0.04), (1.06, -0.01), (-0.9, 0.04), (-2.5, 0.12), (-4.0, 0.205), (-5.16, 0.26)]
SERIT_ANA = _SU + _SA[::-1] + [(1.95, 0.01)]
_IU = [(1.85, -0.075), (1.06, -0.045), (-0.9, 0.005), (-2.5, 0.075), (-4.0, 0.15), (-5.16, 0.205)]
SERIT_INCE = _IU + [(x, z - 0.03) for x, z in _IU[::-1]] + [(1.90, -0.09)]
KAPI_KENARI = [(0.975, -0.36), (0.975, 0.33), (_a_sutun(0.70) - 0.035, 0.70), (-0.10, 0.70), (-0.10, -0.36)]
BAGAJ_KAPISI = [(-1.96, -0.10), (-1.96, 0.20), (-2.42, 0.20), (-2.42, -0.10)]
YAZI = ("TC-NNS", -3.05, 0.32, 0.15)   # kuyruk kodu (uydurma), merkez x, z, harf boyu


def govde_derisi(lod):
    """Dış deri: kesitlerden örülür, burun yüzünde iki hava girişi; pencereler ve şeritler kesilir.
    Malzeme sırası: 0 govde, 1 serit, 2 cam, 3 ic (giriş içleri)"""
    hi = lod == 0
    b = new_bm()
    if hi:
        ist, kk = ISTASYON, (2, 6, 5, 7, 3)
    else:
        ist, kk = [2.0, 1.97, 1.80, 1.45, 1.06, 0.80, 0.54, -0.55, -1.05, -1.60, -2.50, -3.60, -4.60, -5.12], (1, 2, 1, 2, 1)
    rings = []
    for x in ist:
        e = BURUN_PAH.get(x, 0.0) if hi else (0.03 if x == 2.0 else 0.0)
        rings.append([b.verts.new((x, y, z)) for y, z in halka(x, e, kk)])
    n = len(rings[0])
    for i in range(len(rings) - 1):
        A, B = rings[i], rings[i + 1]
        for k in range(n):
            j = (k + 1) % n
            b.faces.new((A[k], A[j], B[j], B[k]))
    # Arka kapak
    c = b.verts.new((KUYRUK_X, 0.0, sum(v.co.z for v in rings[-1]) / n))
    for k in range(n):
        b.faces.new((rings[-1][k], rings[-1][(k + 1) % n], c))
    b.normal_update()
    sol = [f for f in b.faces if f.calc_center_median().y > 0.2 and abs(f.calc_center_median().x) < 1.0]
    if sum(f.normal.y for f in sol) < 0:
        bmesh.ops.reverse_faces(b, faces=b.faces)
    # Burun yüzü: hava girişleri (delik + içe doğru tünel ve koyu arka duvar)
    on = [(v.co.y, v.co.z) for v in rings[0]]
    girisler = []
    if hi:
        for s in (1, -1):
            g = rrect(0.215, 0.352, 0.125, 0.262, 0.045, 3)
            girisler.append([(s * y, z) for y, z in g])
    loops = [oriented(on, True)] + [oriented(g, False) for g in girisler]
    flat_ = [p for lp in loops for p in lp]
    vv = [b.verts.new((BURUN_X, y, z)) for y, z in flat_]
    # ön yüz: önceki halkayla aynı noktalar ayrı köşelerle (keskin kenar)
    for i, j, k in geometry.tessellate_polygon([[Vector((y, z, 0.0)) for y, z in lp] for lp in loops]):
        f = b.faces.new((vv[i], vv[j], vv[k]))
        f.normal_update()
        if f.normal.x < 0:
            f.normal_flip()
    # kenar halkasını ön yüze dik olarak bağla (burun pahının ilk halkası ön yüzle aynı yerde)
    o = 0
    for gi, g in enumerate(loops[1:]):
        o += len(loops[gi])
        m = len(g)
        d0 = [vv[o + q] for q in range(m)]
        d1 = [b.verts.new((BURUN_X - 0.10, y, z)) for y, z in g]
        for q in range(m):
            f = b.faces.new((d0[q], d0[(q + 1) % m], d1[(q + 1) % m], d1[q]))
            f.material_index = 3
        f = b.faces.new(d1)
        f.material_index = 3
        f.normal_update()
        if f.normal.x < 0:
            f.normal_flip()
    # tünel duvarları içe baksın
    b.normal_update()
    for f in b.faces:
        if f.material_index == 3 and abs(f.normal.x) < 0.5:
            c = f.calc_center_median()
            gc = Vector((0.0, math.copysign(0.2835, c.y), 0.1935))
            if (f.normal.y * (c.y - gc.y) + f.normal.z * (c.z - gc.z)) > 0:
                f.normal_flip()
    # Pencereler ve şeritler
    if hi:
        for poly in (ON_CAM, ARKA_CAM):
            bolge_kes(b, poly, "iki")
        for taraf, sg in (("sol", 1), ("sag", -1)):
            for poly in (KAPI_CAMI, ARKA_YAN_CAM, SERIT_ANA, SERIT_INCE):
                bolge_kes(b, poly, taraf)
        for poly in (ON_CAM, ARKA_CAM):
            bolge_ata(b, poly, "iki", 2, yalniz=(0,))
        for taraf in ("sol", "sag"):
            for poly in (KAPI_CAMI, ARKA_YAN_CAM):
                bolge_ata(b, poly, taraf, 2, yalniz=(0,))
            for poly in (SERIT_ANA, SERIT_INCE):
                bolge_ata(b, poly, taraf, 1, yalniz=(0,))
    else:
        for poly in (ON_CAM, ARKA_CAM):
            bolge_ata(b, poly, "iki", 2, yalniz=(0,))
    b.normal_update()
    return b


def astar(b, mi_cam=2, kalinlik=0.025):
    """Kabin iç kaplaması: derinin kabin bölümündeki (cam olmayan) yüzlerinin içe kaydırılmış, içe bakan
    kopyası; pencere kenarlarında deriyle iç kaplamayı birleştiren pervaz şeritleri"""
    b.normal_update()
    bolge = []
    for f in b.faces:
        c = f.calc_center_median()
        if f.material_index != mi_cam and ARKA_PERDE_X - 0.02 <= c.x <= ATES_X - 0.005 and c.z > TABAN_Z + 0.02:
            bolge.append(f)
    a = new_bm()
    es = {}

    def ic_v(v):
        if v not in es:
            es[v] = a.verts.new(v.co - v.normal * kalinlik)
        return es[v]

    for f in bolge:
        a.faces.new([ic_v(v) for v in reversed(f.verts)])
    for f in bolge:
        for e in f.edges:
            for g in e.link_faces:
                if g is not f and g.material_index == mi_cam:
                    v1, v2 = e.verts
                    q = a.faces.new((a.verts.new(v1.co.copy()), a.verts.new(v2.co.copy()), ic_v(v2), ic_v(v1)))
                    q.normal_update()
                    mid = (v1.co + v2.co) * 0.5
                    if q.normal.dot(g.calc_center_median() - mid) < 0:
                        q.normal_flip()
    a.normal_update()
    return a


def isin(bvh, o, d, uzak=6.0):
    """BVH'de ışın: (nokta, normal) ya da (None, None)"""
    h = bvh.ray_cast(Vector(o), Vector(d).normalized(), uzak)
    return (h[0], h[1]) if h[0] is not None else (None, None)


def ornekle(pts, adim, kapali=False):
    out = []
    n = len(pts)
    for i in range(n if kapali else n - 1):
        p, q = Vector(pts[i]), Vector(pts[(i + 1) % n])
        k = max(1, int(math.ceil((q - p).length / adim)))
        out += [p.lerp(q, t / k) for t in range(k)]
    if not kapali:
        out.append(Vector(pts[-1]))
    return out


def yuzey_bandi(noktalar, normaller, gen, yuk, kapali=False):
    """Yüzeye yapışık ince bant (kapı aralığı, kaporta çizgisi): noktalar yüzeyde, normaller dışa"""
    b = new_bm()
    n = len(noktalar)
    L, R = [], []
    for i in range(n):
        p, nn = noktalar[i], normaller[i]
        t = (noktalar[(i + 1) % n] - noktalar[i - 1]) if kapali else (noktalar[min(i + 1, n - 1)] - noktalar[max(i - 1, 0)])
        s = nn.cross(t).normalized()
        L.append(b.verts.new(p + nn * yuk + s * gen / 2))
        R.append(b.verts.new(p + nn * yuk - s * gen / 2))
    for i in range(n if kapali else n - 1):
        j = (i + 1) % n
        f = b.faces.new((L[i], R[i], R[j], L[j]))
        f.normal_update()
        if f.normal.dot(normaller[i] + normaller[j]) < 0:
            f.normal_flip()
    return b


def yan_cizgi(bvh, poly, taraf, kapali=True, gen=0.007, yuk=0.0022, adim=0.03):
    """Yandan görünüşte (x, z) çizgiyi gövdenin bir yanına izdüşürüp bant yapar"""
    s = 1.0 if taraf == "sol" else -1.0
    P, N = [], []
    for p in ornekle([(x, 0.0, z) for x, z in poly], adim, kapali):
        h, nn = isin(bvh, (p.x, s * 2.0, p.z), (0.0, -s, 0.0), 4.0)
        if h is not None:
            P.append(h)
            N.append(nn)
    return yuzey_bandi(P, N, gen, yuk, kapali)


def yazi_yuzeye(bvh, metin, cx, cz, boy, taraf, yuk=0.003, izgara=0.02):
    """Yazıyı gövdenin yanına yapıştırır: düz yazı ağı ince ızgarayla bölünür, her köşe yüzeye izdüşer"""
    b = yazi_bm(metin, boy, 2)
    xs = [v.co.x for v in b.verts]
    ys = [v.co.y for v in b.verts]
    for ax, lo, hi in ((0, min(xs), max(xs)), (1, min(ys), max(ys))):
        k = math.floor(lo / izgara)
        while k * izgara < hi:
            no = (1.0, 0.0, 0.0) if ax == 0 else (0.0, 1.0, 0.0)
            co = (k * izgara, 0.0, 0.0) if ax == 0 else (0.0, k * izgara, 0.0)
            bmesh.ops.bisect_plane(b, geom=list(b.verts) + list(b.edges) + list(b.faces), dist=1e-6,
                                   plane_co=co, plane_no=no)
            k += 1
    s = 1.0 if taraf == "sol" else -1.0
    for v in b.verts:
        u, w = v.co.x, v.co.y
        x = cx - s * u
        h, nn = isin(bvh, (x, s * 2.0, cz + w), (0.0, -s, 0.0), 4.0)
        v.co = h + nn * yuk
    b.normal_update()
    for f in b.faces:
        if f.normal.y * s < 0:
            f.normal_flip()
    return b


# ------------------------------------------------------------------ kanat ve kuyruk kesitleri
KANAT_T, KANAT_M = 0.12, 0.02      # NACA 2412
KUYRUK_T = 0.09                    # NACA 0009
I_K = math.radians(TAKILMA)
M_DIH = Tr(0, KANAT_KIRIK, KANAT_Z) @ Rx(DIHEDRAL) @ Tr(0, -KANAT_KIRIK, -KANAT_Z)
ARALIK = 0.012                     # hareketli yüzey ile sabit yüzey arasındaki boşluk (m)


def naca(f, t, m=0.0, p=0.4):
    """NACA dört haneli kesit: veter oranı f'de (kambur yüksekliği, yarı kalınlık, kambur eğimi)"""
    f = min(max(f, 0.0), 1.0)
    yt = 5 * t * (0.2969 * math.sqrt(f) - 0.1260 * f - 0.3516 * f ** 2 + 0.2843 * f ** 3 - 0.1015 * f ** 4)
    if m == 0.0:
        return 0.0, yt, 0.0
    if f < p:
        yc, dy = m / p ** 2 * (2 * p * f - f * f), 2 * m / p ** 2 * (p - f)
    else:
        yc, dy = m / (1 - p) ** 2 * ((1 - 2 * p) + 2 * p * f - f * f), 2 * m / (1 - p) ** 2 * (p - f)
    return yc, yt, math.atan(dy)


def pn(f, ust, t, m):
    """Kesit noktası (veter boyunca, kalınlık yönünde), veter birimiyle"""
    yc, yt, th = naca(f, t, m)
    s = 1.0 if ust else -1.0
    return (f - s * yt * math.sin(th), yc + s * yt * math.cos(th))


def kosinus(K):
    return [(1 - math.cos(math.pi * k / K)) / 2 for k in range(1, K + 1)]


def kutu_dongusu(sigma, K, t, m):
    """Hücum kenarından sigma oranına kadar kesit: üst yüz arkadan öne, hücum kenarı, alt yüz önden arkaya
    (sigma < 1: arkada düz kiriş yüzü)"""
    g = kosinus(K)
    return [pn(sigma * gk, True, t, m) for gk in reversed(g)] + [(0.0, 0.0)] + \
           [pn(sigma * gk, False, t, m) for gk in g]


def burun_dongusu(fh, K, t, m, nb=6, r_olcek=0.97):
    """Hareketli yüzey kesiti: burun mentesede (fh, kambur çizgisi) merkezli yarım daire, oradan firar
    kenarına üst ve alt yüz. Döngü: firar üst → mentese üstü → burun → mentese altı → firar alt"""
    yc, yt, _ = naca(fh, t, m)
    r = yt * r_olcek
    g = [fh + (1.0 - fh) * gk for gk in kosinus(K)]
    ust = [pn(f, True, t, m) for f in reversed(g)]
    burun = [(fh - r * math.sin(a), yc + r * math.cos(a)) for a in np.linspace(0.0, math.pi, nb + 1)]
    alt = [pn(f, False, t, m) for f in g]
    return ust + burun + alt, (fh, yc), r


def loft(halkalar, bas=True, son=True):
    b = new_bm()
    R = [[b.verts.new(p) for p in h] for h in halkalar]
    n = len(R[0])
    for i in range(len(R) - 1):
        for k in range(n):
            j = (k + 1) % n
            b.faces.new((R[i][k], R[i][j], R[i + 1][j], R[i + 1][k]))
    if bas:
        b.faces.new(R[0])
    if son:
        b.faces.new(R[-1][::-1])
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    return b


def kanat_veter(s):
    s = abs(s)
    if s <= KANAT_DUZ:
        return VETER_KOK
    return VETER_KOK + (VETER_UC - VETER_KOK) * (s - KANAT_DUZ) / (KANAT_UC - KANAT_DUZ)


def kanat_yerel(s, f, zz, c=None, hk=None):
    """Düz kanat çerçevesinde (V açısından önce) nokta: s açıklık, f veter oranı, zz kalınlık (veter birimi);
    takılma açısı çeyrek veter çevresinde"""
    c = kanat_veter(s) if c is None else c
    hk = KANAT_HK_X if hk is None else hk
    xq = hk - 0.25 * c
    dx, dz = (0.25 - f) * c, zz * c
    return Vector((xq + dx * math.cos(I_K) - dz * math.sin(I_K), s, KANAT_Z + dx * math.sin(I_K) + dz * math.cos(I_K)))


def kanat_dunya(p):
    """Düz çerçeveden dünyaya (sol kanat): gövde yanının dışı V açısıyla döner"""
    return M_DIH @ p if p.y > KANAT_KIRIK + 1e-6 else p.copy()


def kanat_nokta(s, f, ust, d=0.0):
    """Sol kanat yüzeyinde nokta ve dışa normal (d: normal boyunca öteleme)"""
    def P(ss, ff):
        x, zz = pn(ff, ust, KANAT_T, KANAT_M)
        return kanat_dunya(kanat_yerel(ss, x, zz))
    p = P(s, f)
    a = P(s + 0.01, f) - P(s - 0.01, f)
    b_ = P(s, f + 0.004) - P(s, max(f - 0.004, 0.0))
    n = a.cross(b_).normalized() if ust else b_.cross(a).normalized()
    return p + n * d, n


def kanatcik_mentese(s):
    """Kanatçık mentesesinin veter oranı (kanatçık veteri sabit 0,35 m)"""
    return 1.0 - KANATCIK_VETER / kanat_veter(s)


def kanat_parcalari(lod, isik=False):
    """Sol kanat yarısının parçaları (dünyada): [(bmesh, malzeme dizini)], 0 govde, 1 inis_feneri,
    2 fener (uç ışığı). Gövde üstündeki orta bölüm ayrı (orta_bolum)."""
    hi = lod == 0
    K = 12 if hi else 4
    t, m = KANAT_T, KANAT_M

    def halka_(s, sigma, c=None, hk=None, ts=1.0):
        return [kanat_dunya(kanat_yerel(s, x, zz * ts, c, hk)) for x, zz in kutu_dongusu(sigma, K, t, m)]

    out = []
    if hi:
        # iç bölüm (flap önünde biter); iniş ışığı istasyonları 2,02–2,32
        ss = [KANAT_KIRIK, 2.02, 2.32, KANAT_DUZ]
        b = loft([halka_(s, FLAP_ORAN) for s in ss])
        if isik:
            # hücum kenarı çevresindeki yüzler (2,02–2,32 arası) iniş ışığının camı
            for f in b.faces:
                c = f.calc_center_median()
                if 2.03 < c.y < 2.31 and len(f.verts) == 4:
                    fr = [(KANAT_HK_X - v.co.x) for v in f.verts]
                    if max(fr) < 0.045 * VETER_KOK:
                        f.material_index = 1
        out.append(b)
        # dış bölüm (kanatçık önünde biter)
        ring = []
        for s in (KANAT_DUZ, KANATCIK[1] + 0.02):
            fh = kanatcik_mentese(s)
            r = naca(fh, t, m)[1]
            ring.append(halka_(s, fh - r - ARALIK / kanat_veter(s)))
        out.append(loft(ring))
        # uç bölümü ve yuvarlatılmış uç kapağı
        uc = [(KANATCIK[1] + 0.02, 0.0, 0.0, 1.0), (5.42, 0.0, 0.0, 1.0), (5.455, 0.02, 0.005, 0.86),
              (5.48, 0.06, 0.02, 0.64), (5.494, 0.12, 0.05, 0.38), (KANAT_UC - 0.002, 0.20, 0.09, 0.12)]
    else:
        out.append(loft([halka_(s, 1.0) for s in (KANAT_KIRIK, KANAT_DUZ)]))
        uc = [(KANAT_DUZ, 0.0, 0.0, 1.0), (5.42, 0.0, 0.0, 1.0), (5.485, 0.06, 0.02, 0.6),
              (KANAT_UC - 0.002, 0.20, 0.09, 0.12)]
    out.append(loft([halka_(s, 1.0, kanat_veter(s) - a - e, KANAT_HK_X - a, ts) for s, a, e, ts in uc]))
    if hi:
        # sabit flap: burnu kanadın arkasındaki oyuğa girer
        ring = []
        for s in FLAP:
            lp, _, _ = burun_dongusu(0.765, 9, t, m)
            ring.append([kanat_dunya(kanat_yerel(s, x, zz)) for x, zz in lp])
        out.append(loft(ring))
    return out


def orta_bolum(lod):
    """Kanadın gövde üstündeki orta bölümü (V açısız, tam veter)"""
    K = 12 if lod == 0 else 4
    return loft([[kanat_yerel(s, x, zz) for x, zz in kutu_dongusu(1.0, K, KANAT_T, KANAT_M)]
                 for s in (-KANAT_KIRIK, KANAT_KIRIK)])


def kanatcik(lod=0):
    """Sol kanatçık (dünyada) ve mentese uçları"""
    K = 10 if lod == 0 else 3
    ring, H = [], []
    for s in KANATCIK:
        fh = kanatcik_mentese(s)
        lp, (hx, hz), _ = burun_dongusu(fh, K, KANAT_T, KANAT_M)
        ring.append([kanat_dunya(kanat_yerel(s, x, zz)) for x, zz in lp])
        H.append(kanat_dunya(kanat_yerel(s, hx, hz)))
    return loft(ring), H


# Yatay kuyruk: mentese çizgisi düz (x sabit), sabit kısım ve irtifa dümeni uca doğru daralır
def yk_veter(y):
    a = min(abs(y), YK_YARI) / YK_YARI
    return (YK_VETER[0] + (YK_VETER[1] - YK_VETER[0]) * a, ID_VETER[0] + (ID_VETER[1] - ID_VETER[0]) * a)


def yk_nokta(y, f, zz, c, hk):
    """Yatay kuyruk kesit noktası; takılma açısı (−1,26°) (−4,60; 0,10) çevresinde"""
    X, Z = hk - f * c, zz * c
    dx = X + 4.60
    ci, si = math.cos(YK_TAKILMA), math.sin(YK_TAKILMA)
    return Vector((-4.60 + dx * ci - Z * si, y, YK_Z + dx * si + Z * ci))


def yatay_kuyruk(lod, parca):
    """parca: "sabit" (her iki yan, gövdenin içinden geçer), "dumen" (sol yarı irtifa dümeni) ya da
    "tam" (LOD1: sabit + dümen birleşik). Dönüş: bmesh (dünyada)"""
    K = 10 if lod == 0 else 3
    if parca == "dumen":
        ring = []
        for y, ts, ke in ((ID_KOK_Y, 1.0, 0.0), (1.62, 1.0, 0.0), (1.665, 0.8, 0.02), (1.69, 0.45, 0.06)):
            cs, ce = yk_veter(y)
            c = cs + ce - ke
            fh = cs / c
            lp, _, _ = burun_dongusu(fh, K, KUYRUK_T, 0.0)
            ring.append([yk_nokta(y, x, zz * ts, c, YK_MENTESE_X + cs) for x, zz in lp])
        return loft(ring)
    ring = []
    uc = [(-1.69, 0.45, 0.06), (-1.665, 0.8, 0.02), (-1.62, 1.0, 0.0), (0.0, 1.0, 0.0), (1.62, 1.0, 0.0),
          (1.665, 0.8, 0.02), (1.69, 0.45, 0.06)]
    if lod != 0:
        uc = [uc[0], uc[2], uc[3], uc[4], uc[6]]
    for y, ts, ke in uc:
        cs, ce = yk_veter(y)
        c = cs + ce
        fh = cs / c
        if parca == "tam":
            sigma, hk, cc = 1.0, YK_MENTESE_X + cs - ke, c - 2 * ke
        else:
            sigma = fh - naca(fh, KUYRUK_T)[1] - ARALIK / c
            hk, cc = YK_MENTESE_X + cs - ke, c - ke
            sigma = (sigma * c - ke) / cc
        ring.append([yk_nokta(y, x, zz * ts, cc, hk) for x, zz in kutu_dongusu(sigma, K, KUYRUK_T, 0.0)])
    return loft(ring)


def yk_mentese():
    cs, ce = yk_veter(0.0)
    p = yk_nokta(0.0, cs / (cs + ce), 0.0, cs + ce, YK_MENTESE_X + cs)
    return p.x, p.z


# Dikey kuyruk: kesitler yükseklik boyunca; veter x yönünde, kalınlık y yönünde
def dk_hk(z):
    return DK_HK[0] + (DK_HK[1] - DK_HK[0]) * (z - DK_KOK_Z) / (DK_UST_Z - DK_KOK_Z)


def ist_mentese(z):
    (x0, z0), (x1, z1) = IST_MENTESE
    return x0 + (x1 - x0) * (z - z0) / (z1 - z0)


def ist_veter(z):
    (_, z0), (_, z1) = IST_MENTESE
    return IST_VETER[0] + (IST_VETER[1] - IST_VETER[0]) * (z - z0) / (z1 - z0)


def dk_halka(z, lp, c, hk, ts=1.0):
    return [Vector((hk - x * c, zz * c * ts, z)) for x, zz in lp]


def dikey_kuyruk(lod, parca):
    """parca: "sabit" (dikey stabilize, sırt yüzgeci), "dumen" (istikamet dümeni) ya da "tam" (LOD1)"""
    K = 10 if lod == 0 else 3
    ring = []
    if parca == "dumen":
        zs = [(IST_MENTESE[0][1], 1.0, 0.0)] + ([(z, 1.0, 0.0) for bant in DK_SERIT for z in bant] if lod == 0 else []) + \
             [(1.56, 1.0, 0.0), (1.60, 0.8, 0.02), (DK_UST_Z, 0.45, 0.05)]
        for z, ts, ke in zs:
            hk = dk_hk(z)
            c = hk - (ist_mentese(z) - ist_veter(z)) - ke
            fh = (hk - ist_mentese(z)) / c
            lp, _, _ = burun_dongusu(fh, K, KUYRUK_T, 0.0)
            ring.append(dk_halka(z, lp, c, hk, ts))
        return loft(ring)
    zs = [(0.34, 1.0, 0.0)] + [(z, 1.0, 0.0) for bant in DK_SERIT for z in bant] + \
         [(1.56, 1.0, 0.0), (1.60, 0.8, 0.02), (DK_UST_Z + 0.012, 0.42, 0.06)]
    if lod != 0:
        zs = [zs[0], zs[-3], zs[-1]]
    for z, ts, ke in zs:
        hk0 = dk_hk(z)
        c = hk0 - (ist_mentese(z) - ist_veter(z))
        if parca == "tam":
            sigma, hk, cc = 1.0, hk0 - ke, c - ke - (0.02 if ke else 0.0)
        else:
            fh = (hk0 - ist_mentese(z)) / c
            sigma = fh - naca(fh, KUYRUK_T)[1] - ARALIK / c
            hk, cc = hk0 - ke, c - ke
            sigma = (sigma * c - ke) / cc
        ring.append(dk_halka(z, kutu_dongusu(sigma, K, KUYRUK_T, 0.0), cc, hk, ts))
    b = loft(ring)
    if parca == "tam":
        # LOD1: dümenin gövde arkasına sarkan alt kısmı
        z0 = IST_MENTESE[0][1]
        ring = []
        for z in (z0, 0.40):
            hk = ist_mentese(z) + 0.02
            ring.append(dk_halka(z, kutu_dongusu(1.0, K, KUYRUK_T * 2.2, 0.0), ist_veter(z) + 0.02, hk))
        b2 = loft(ring)
        me = bpy.data.meshes.new("g")
        b2.to_mesh(me)
        b2.free()
        b.from_mesh(me)
        bpy.data.meshes.remove(me)
    return b


def sirt_yuzgeci():
    """Dikey kuyruğun önündeki alçak sırt yüzgeci"""
    halkalar = []
    for x, h in ((-3.00, 0.0), (-3.30, 0.045), (-3.60, 0.095), (-3.90, 0.15), (-4.16, 0.20)):
        zb = G_ZT(x) - 0.04
        zt = G_ZT(x) + max(h, 0.004)
        w = 0.004 + 0.026 * min(1.0, h / 0.08)
        halkalar.append([Vector((x, y, z)) for y, z in ((w, zb), (w, zt - w), (0.0, zt), (-w, zt - w), (-w, zb))])
    return loft(halkalar)


# ------------------------------------------------------------------ iç mekân atlası ("ic")
# 512 × 512: üst yarıda 8 × 4 düz renk gözü (64 piksel), alt yarıda 4 × 2 gösterge kadranı (128 piksel).
# Işıma haritası kadranlardaki çizgi, rakam yerine çentik ve ibrelerle telsiz ekranlarında ışır.
GOZLER = ["hali", "koltuk", "koltuk_koyu", "pano", "plastik", "tavan", "ten", "gomlek",
          "pantolon", "kulaklik", "kulaklik_yastik", "siyah", "metal", "sac", "telsiz", "kapi_paneli",
          "ayakkabi", "kemer"]
GOZ_RENK = {"hali": (0.16, 0.16, 0.17), "koltuk": (0.33, 0.35, 0.40), "koltuk_koyu": (0.12, 0.12, 0.13),
            "pano": (0.14, 0.14, 0.15), "plastik": (0.05, 0.05, 0.055), "tavan": (0.55, 0.53, 0.50),
            "ten": (0.80, 0.60, 0.48), "gomlek": (0.58, 0.70, 0.84), "pantolon": (0.14, 0.16, 0.22),
            "kulaklik": (0.07, 0.07, 0.075), "kulaklik_yastik": (0.22, 0.22, 0.23), "siyah": (0.012, 0.012, 0.012),
            "metal": (0.58, 0.59, 0.61), "sac": (0.12, 0.08, 0.05), "telsiz": (0.10, 0.10, 0.11),
            "kapi_paneli": (0.42, 0.41, 0.39), "ayakkabi": (0.10, 0.08, 0.07), "kemer": (0.10, 0.10, 0.12)}
KADRANLAR = ["hiz", "ufuk", "irtifa", "donus", "pusula", "dikey", "devir", "motor"]


def SW(ad):
    i = GOZLER.index(ad)
    return ((i % 8 + 0.5) / 8.0, 0.5 + (i // 8 + 0.5) / 8.0)


def KD(ad):
    """Kadranın atlas hücresi: (u merkez, v merkez, yarı boy)"""
    i = KADRANLAR.index(ad)
    return ((i % 4 + 0.5) / 4.0, (i // 4 + 0.5) / 4.0, 0.125)


def ic_atlasi(n=512):
    renk = np.zeros((n, n, 4), np.float32)
    renk[..., 3] = 1.0
    isik = np.zeros((n, n, 4), np.float32)
    isik[..., 3] = 1.0
    gr = gurultu(64, 8, 3)
    for i, ad in enumerate(GOZLER):
        c0, r0 = (i % 8) * 64, n // 2 + (i // 8) * 64
        c = np.array(GOZ_RENK[ad], np.float32)
        a = 0.10 if ad in ("hali", "koltuk", "koltuk_koyu", "pantolon", "gomlek") else 0.04
        renk[r0:r0 + 64, c0:c0 + 64, :3] = c[None, None, :] * (1.0 - a + 2 * a * gr[..., None])
        if ad == "telsiz":   # üç telsiz birimi: yeşil sayı ekranı ve düğmeler
            for k in range(3):
                y0 = r0 + 6 + k * 20
                renk[y0:y0 + 16, c0 + 2:c0 + 62, :3] = (0.05, 0.05, 0.055)
                renk[y0 + 5:y0 + 11, c0 + 8:c0 + 34, :3] = (0.10, 0.55, 0.20)
                isik[y0 + 5:y0 + 11, c0 + 8:c0 + 34, :3] = (0.15, 0.9, 0.3)
                for kx in (42, 54):
                    renk[y0 + 4:y0 + 12, c0 + kx:c0 + kx + 7, :3] = (0.5, 0.5, 0.52)
    t = (np.arange(128) + 0.5) / 128 * 2 - 1
    X, Y = np.meshgrid(t, t)
    R = np.sqrt(X * X + Y * Y)
    A = np.arctan2(X, Y)   # 0 yukarı, saat yönünde artar

    def cizgi(a, r0_, r1_, w):
        """a açısında r0–r1 arası çentik maskesi"""
        d = np.abs(np.angle(np.exp(1j * (A - a)))) * R
        return (d < w) & (R > r0_) & (R < r1_)

    def ibre(a, uz, w=0.035):
        ux, uy = math.sin(a), math.cos(a)
        p = X * ux + Y * uy
        q = np.abs(-X * uy + Y * ux)
        return (p > -0.12) & (p < uz) & (q < w * (1.0 - 0.6 * np.clip(p / uz, 0, 1)))

    for i, ad in enumerate(KADRANLAR):
        c0, r0 = (i % 4) * 128, (i // 4) * 128
        c = np.zeros((128, 128, 3), np.float32)
        e = np.zeros((128, 128, 3), np.float32)
        c[:] = 0.03
        c[R > 0.90] = 0.16
        c[R > 0.98] = 0.10
        beyaz = np.zeros((128, 128), bool)
        if ad == "ufuk":
            gok = Y > 0.08 * X
            c[gok & (R < 0.90)] = (0.15, 0.35, 0.70)
            c[~gok & (R < 0.90)] = (0.38, 0.22, 0.10)
            beyaz |= (np.abs(Y - 0.08 * X) < 0.025) & (R < 0.88)
            for k in (-60, -30, 30, 60):
                beyaz |= cizgi(math.radians(k), 0.72, 0.86, 0.02)
            turuncu = ((np.abs(Y + 0.02) < 0.035) & (np.abs(X) > 0.14) & (np.abs(X) < 0.48)) | (R < 0.05)
            c[turuncu] = (0.95, 0.55, 0.08)
            e[turuncu] = (0.6, 0.35, 0.05)
        elif ad == "donus":
            beyaz |= (np.abs(Y + 0.05) < 0.03) & (np.abs(X) < 0.55)
            beyaz |= (np.abs(X) < 0.03) & (Y > -0.05) & (Y < 0.18)
            beyaz |= (np.abs(Y + 0.55) < 0.07) & (np.abs(X) < 0.35) & (np.abs(Y + 0.55) > 0.05)
            beyaz |= (np.hypot(X, Y + 0.55) < 0.06)
            for k in (-110, -90, 90, 110):
                beyaz |= cizgi(math.radians(k), 0.66, 0.84, 0.025)
        elif ad == "pusula":
            for k in range(0, 360, 10):
                beyaz |= cizgi(math.radians(k), 0.72 if k % 30 else 0.62, 0.86, 0.018)
            beyaz |= (np.abs(X) < 0.03) & (Y > -0.35) & (Y < 0.35)
            beyaz |= (np.abs(Y - 0.05) < 0.03) & (np.abs(X) < 0.28)
        elif ad == "motor":
            c[:] = 0.06
            for k in range(4):
                y0 = 0.6 - k * 0.38
                beyaz |= (np.abs(Y - y0) < 0.025) & (np.abs(X) < 0.75)
                yesil = (np.abs(Y - y0 + 0.08) < 0.05) & (X > -0.3) & (X < 0.4)
                c[yesil] = (0.1, 0.6, 0.2)
                e[yesil] = (0.1, 0.6, 0.2)
        else:
            aralik = {"hiz": (-150, 150, 15), "irtifa": (0, 360, 36), "dikey": (-160, 160, 20),
                      "devir": (-130, 130, 13)}[ad]
            for k in np.arange(aralik[0], aralik[1] + 0.1, aralik[2]):
                beyaz |= cizgi(math.radians(k), 0.68, 0.86, 0.022)
            if ad == "hiz":
                for a0, a1, rk in ((-110, 40, (0.1, 0.7, 0.2)), (40, 110, (0.9, 0.8, 0.1))):
                    yay = (R > 0.60) & (R < 0.67) & (A > math.radians(a0)) & (A < math.radians(a1))
                    c[yay] = rk
                    e[yay] = rk
                kirmizi = cizgi(math.radians(112), 0.58, 0.88, 0.03)
                c[kirmizi] = (0.9, 0.1, 0.05)
            if ad == "devir":
                yay = (R > 0.60) & (R < 0.67) & (A > math.radians(-20)) & (A < math.radians(90))
                c[yay] = (0.1, 0.7, 0.2)
                e[yay] = (0.1, 0.7, 0.2)
            a = {"hiz": math.radians(-40), "irtifa": math.radians(70), "dikey": math.radians(-90),
                 "devir": math.radians(40)}[ad]
            beyaz |= ibre(a, 0.78)
            if ad == "irtifa":
                beyaz |= ibre(math.radians(200), 0.5, 0.05)
        c[beyaz] = 0.92
        e[beyaz] = 0.55
        renk[r0:r0 + 128, c0:c0 + 128, :3] = c
        isik[r0:r0 + 128, c0:c0 + 128, :3] = e
    return np.clip(renk, 0, 1), isik


def ucak_malzemeleri(hi):
    M = dict(
        govde=mat("govde", (0.80, 0.81, 0.80), rough=0.3, coat=0.4),
        serit=mat("serit", (0.05, 0.13, 0.40), rough=0.32, coat=0.4),
        metal=mat("metal", (0.68, 0.69, 0.71), rough=0.32, metal=1.0),
        lastik=mat("lastik", (0.022, 0.022, 0.024), rough=0.85),
        fener_sol=mat("fener_sol", (0.85, 0.05, 0.03), rough=0.15, emit=(1.0, 0.04, 0.02), strength=4.0),
        fener_sag=mat("fener_sag", (0.05, 0.85, 0.2), rough=0.15, emit=(0.05, 1.0, 0.25), strength=4.0),
        fener_beyaz=mat("fener_beyaz", (0.92, 0.92, 0.92), rough=0.15, emit=(1.0, 1.0, 1.0), strength=4.0),
        beacon=mat("beacon", (0.85, 0.06, 0.03), rough=0.15, emit=(1.0, 0.05, 0.02), strength=5.0),
    )
    if hi:
        M["cam"] = mat("cam", (0.02, 0.03, 0.04), rough=0.04, alpha=0.38)
        m = mat("ic", (1.0, 1.0, 1.0), rough=0.75)
        tex(m, image("ic_atlas", IC_RENK), "Base Color")
        tex(m, image("ic_isik", IC_ISIK), "Emission Color")
        bsdf(m).inputs["Emission Strength"].default_value = 1.0
        M["ic"] = m
        M["inis_feneri"] = mat("inis_feneri", (0.75, 0.76, 0.74), rough=0.05, coat=1.0, emit=(1.0, 0.97, 0.9),
                               strength=0.4)
    else:
        M["cam"] = mat("cam", (0.02, 0.028, 0.036), rough=0.06, coat=1.0)
    return M


# ------------------------------------------------------------------ iniş takımı
def lastik_profili(R, W, hi):
    Rr = 0.42 * R
    h = R - Rr
    p = [(Rr, -0.40 * W), (Rr + 0.25 * h, -0.49 * W), (Rr + 0.6 * h, -0.5 * W), (Rr + 0.86 * h, -0.44 * W),
         (R - 0.018, -0.32 * W), (R, -0.17 * W)]
    if hi:
        p += [(R, -0.10 * W), (R - 0.005, -0.085 * W), (R - 0.005, -0.035 * W), (R, -0.02 * W)]
    p = p + [(r, -z) for r, z in reversed(p)]
    return p, Rr


def teker(md, M, merkez, R, W, hi, fren=False):
    """Lastik ve jant; eksen y; merkez (x, y, z). fren: iç yanda (−y yönü sol tekerde) fren diski"""
    T = Tr(*merkez) @ Rx(90)
    prof, Rr = lastik_profili(R, W, hi)
    md.add(lathe(prof, 30 if hi else 8), M["lastik"], T, 45)
    j = [(0.0, -0.43 * W), (0.30 * Rr, -0.44 * W), (0.45 * Rr, -0.40 * W), (0.92 * Rr, -0.38 * W),
         (Rr * 1.02, -0.36 * W)]
    j = j + [(r, -z) for r, z in reversed(j)]
    md.add(lathe(j, 18 if hi else 6), M["metal"], T, 35)
    if fren and hi:
        # Rx(90) yerel z'yi dünya −y'ye çevirir: iç yan (gövdeye doğru) yerel +z
        md.add(lathe([(0.0, 0.5 * W + 0.004), (0.8 * Rr, 0.5 * W + 0.004), (0.8 * Rr, 0.5 * W + 0.012),
                      (0.0, 0.5 * W + 0.012)], 16), M["metal"], T, 30)
        md.add(rbox((0.05, 0.035, 0.03), 0.006, 1), M["metal"], T @ Tr(0.0, 0.8 * Rr - 0.01, 0.5 * W + 0.02), 30)


def damla(L, R, n=12, seg=16):
    """Burnu +X'te damla gövde (tekerlek kaportası): uzunluk L, yarıçap R; burnu orijinde"""
    def th(t):
        return 0.2969 * math.sqrt(t) - 0.126 * t - 0.3516 * t * t + 0.2843 * t ** 3 - 0.1036 * t ** 4
    ts = [(1 - math.cos(math.pi * k / n)) / 2 for k in range(n + 1)]
    prof = [(R * th(t) / 0.1 if 0 < t < 1 else 0.0, -t * L) for t in reversed(ts)]
    b = lathe(prof, seg)
    bmesh.ops.transform(b, matrix=Ry(90), verts=b.verts)
    return b


def ana_takim(md, M, hi):
    """Sol ana iniş takımı (sağdaki aynası ayrıca eklenir): yaylı çelik boru bacak, teker, kaporta, basamak"""
    x, y, R, W = ANA_TEKER
    z = YER_Z + R
    md.add(boru((x + 0.05, 0.34, -0.40), (x, y - 0.5 * W - 0.03, z + 0.02), 0.036, 0.027, 10 if hi else 5),
           M["govde"], None, 40)
    if hi:
        md.add(boru((x, y - 0.5 * W - 0.035, z), (x, y + 0.5 * W + 0.02, z), 0.016, seg=10), M["metal"], None, 40)
    teker(md, M, (x, y, z), R, W, hi, fren=True)
    md.add(damla(0.92, 0.20, 12 if hi else 5, 18 if hi else 6), M["govde"],
           Tr(x + 0.37, y, z + 0.085) @ Sc(1.0, 0.125 / 0.20, 1.0), 40)
    if hi:
        # basamak: bacağın gövdeye yakın kısmında
        p = Vector((x + 0.04, 0.62, -0.47))
        md.add(boru(p, p + Vector((0.0, 0.0, -0.10)), 0.012, seg=8), M["metal"], None, 40)
        md.add(rbox((0.13, 0.09, 0.012), 0.004, 1), M["metal"], Tr(p.x, p.y, p.z - 0.105), 30)


def burun_takimi(md, M, hi):
    x, y, R, W = BURUN_TEKER
    z = YER_Z + R
    xs = x + 0.04
    if hi:
        md.add(lathe([(0.0, -0.585), (0.046, -0.585), (0.046, -0.36), (0.0, -0.36)], 14), M["metal"], Tr(xs, 0, 0), 40)
        md.add(lathe([(0.030, -0.70), (0.030, -0.58)], 14), M["metal"], Tr(xs, 0, 0), 40)
        # çatal ve makas bağlantısı
        for s in (1, -1):
            y0_, y1_ = sorted((s * (0.5 * W + 0.008), s * (0.5 * W + 0.026)))
            md.add(prism([(xs + 0.03, -0.69), (xs - 0.02, -0.69), (x - 0.03, z - 0.01), (x + 0.03, z - 0.01)],
                         y0_, y1_), M["metal"], XZY, None)
        md.add(rbox((0.06, 0.5 * W * 2 + 0.06, 0.03), 0.008, 1), M["metal"], Tr(xs, 0.0, -0.69), 30)
        md.add(boru((xs + 0.05, 0.0, -0.50), (xs + 0.11, 0.0, -0.585), 0.012, seg=6), M["metal"], None, 30)
        md.add(boru((xs + 0.11, 0.0, -0.585), (xs + 0.04, 0.0, -0.67), 0.012, seg=6), M["metal"], None, 30)
        md.add(boru((x, -0.5 * W - 0.03, z), (x, 0.5 * W + 0.03, z), 0.014, seg=8), M["metal"], None, 40)
    else:
        md.add(boru((xs, 0, -0.36), (x, 0, z), 0.035, seg=5), M["metal"], None, None)
    teker(md, M, (x, y, z), R, W, hi)
    md.add(damla(0.70, 0.165, 12 if hi else 5, 18 if hi else 6), M["govde"],
           Tr(x + 0.31, y, z + 0.075) @ Sc(1.0, 0.098 / 0.165, 1.0), 40)


# ------------------------------------------------------------------ kokpit ve pilot
def kesit_genislik(x, z, inset=0.0):
    """Kesitin z yüksekliğindeki yarı genişliği (sol yan)"""
    zt, zb, w, wt, rt, rb = kesit(x, inset)
    z = min(max(z, zb + 1e-4), zt - 1e-4)
    if z < zb + rb:
        return w - rb + math.sqrt(max(rb * rb - (zb + rb - z) ** 2, 0.0))
    if z > zt - rt:
        return wt - rt + math.sqrt(max(rt * rt - (z - (zt - rt)) ** 2, 0.0))
    return w + (wt - w) * (z - zb - rb) / max(zt - rt - zb - rb, 1e-6)


def kesit_cokgen(x, z0, z1, inset, n=10):
    """x istasyonunda z0–z1 arasında kesitin (inset kadar içeride) ön görünüş çokgeni (y, z)"""
    zt = kesit(x, inset)[0]
    z1 = min(z1, zt - 1e-3)
    zs = list(np.linspace(z0, z1, n))
    sol = [(kesit_genislik(x, z, inset), z) for z in zs]
    return sol + [(-y, z) for y, z in reversed(sol)]


def kokpit(md, M):
    ic = M["ic"]
    # halı: bagaj bölümünde gövde altıyla birlikte yükselir
    b = new_bm()
    xs = list(np.linspace(ATES_X - 0.02, ARKA_PERDE_X, 14))
    L, R = [], []
    for x in xs:
        z = max(TABAN_Z, G_ZB(x) + 0.07)
        w = kesit_genislik(x, z, 0.03)
        L.append(b.verts.new((x, w, z)))
        R.append(b.verts.new((x, -w, z)))
    for i in range(len(xs) - 1):
        b.faces.new((L[i], L[i + 1], R[i + 1], R[i]))
    b.normal_update()
    for f in b.faces:
        if f.normal.z < 0:
            f.normal_flip()
    md.add(b, ic, None, 30, uv_nokta(*SW("hali")))
    # yangın perdesi (pano altında, ayak boşluğu) ve arka bölme
    md.add(prism(kesit_cokgen(ATES_X - 0.01, TABAN_Z - 0.01, 0.0, 0.03), 0.0, 0.01, bottom=False, outer=False),
           ic, Tr(ATES_X - 0.02, 0, 0) @ YZX @ Sc(1, 1, -1), None, uv_nokta(*SW("plastik")))
    md.add(prism(kesit_cokgen(ARKA_PERDE_X, G_ZB(ARKA_PERDE_X) + 0.02, 1.0, 0.03), 0.0, 0.01, bottom=False,
                 outer=False), ic, Tr(ARKA_PERDE_X, 0, 0) @ YZX, None, uv_nokta(*SW("kapi_paneli")))
    # gösterge panosu ve siper (öne, kaporta içine kadar uzanır ki ön camın altında boşluk görünmesin)
    pano = kesit_cokgen(ATES_X, -0.06, 0.60, 0.032, 12)
    md.add(prism(pano, PANO_X, 1.22), ic, YZX, 30, uv_nokta(*SW("plastik")))
    # pano yüzü: kadranlar, telsizler, torpido
    def kadran(ad, y, z, r=0.045):
        u0, v0, h = KD(ad)
        bb = new_bm()
        uvl = bb.loops.layers.uv.active
        c = bb.verts.new((PANO_X - 0.004, y, z))
        ring = [bb.verts.new((PANO_X - 0.004, y + r * math.cos(a), z + r * math.sin(a)))
                for a in np.linspace(0, 2 * math.pi, 21)[:-1]]
        for i in range(20):
            f = bb.faces.new((c, ring[(i + 1) % 20], ring[i]))
            for lp in f.loops:
                dy, dz = lp.vert.co.y - y, lp.vert.co.z - z
                lp[uvl].uv = (u0 - dy / r * h * 0.98, v0 + dz / r * h * 0.98)
        bb.normal_update()
        for f in bb.faces:
            if f.normal.x > 0:
                f.normal_flip()
        md.add(bb, ic, None, None, lambda *_: None)
        md.add(lathe([(r + 0.006, 0.0), (r + 0.006, 0.006), (r, 0.008)], 20), ic,
               Tr(PANO_X, y, z) @ Ry(-90), None, uv_nokta(*SW("siyah")))

    for ad, y, z in (("hiz", KOLTUK_Y + 0.115, 0.29), ("ufuk", KOLTUK_Y, 0.29), ("irtifa", KOLTUK_Y - 0.115, 0.29),
                     ("donus", KOLTUK_Y + 0.115, 0.17), ("pusula", KOLTUK_Y, 0.17), ("dikey", KOLTUK_Y - 0.115, 0.17),
                     ("devir", KOLTUK_Y + 0.13, 0.06), ("motor", -0.22, 0.25), ("devir", -0.33, 0.25)):
        kadran(ad, y, z, 0.045 if ad != "motor" else 0.05)
    # telsiz yığını
    bb = new_bm()
    uvl = bb.loops.layers.uv.active
    u0, v0 = SW("telsiz")
    q = [bb.verts.new((PANO_X - 0.006, y, z)) for y, z in ((0.07, 0.02), (-0.09, 0.02), (-0.09, 0.31), (0.07, 0.31))]
    f = bb.faces.new(q)
    for lp, (a, c) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        lp[uvl].uv = (u0 - 0.0625 + 0.125 * a, v0 - 0.0625 + 0.125 * c)
    md.add(bb, ic, None, None, lambda *_: None)
    md.add(kutu(PANO_X - 0.012, PANO_X - 0.006, -0.40, -0.16, 0.03, 0.12), ic, None, None, uv_nokta(*SW("pano")))
    # gaz kolu ve karışım düğmeleri
    for y, sw in ((0.0, "siyah"), (-0.035, "kemer")):
        md.add(boru((PANO_X, y, 0.0), (PANO_X - 0.07, y, 0.0), 0.004, seg=6), ic, None, 30, uv_nokta(*SW("metal")))
        md.add(kure(0.014, 8, 4), ic, Tr(PANO_X - 0.075, y, 0.0), 40, uv_nokta(*SW(sw)))
    for y0 in (KOLTUK_Y, -KOLTUK_Y):
        # kumanda volanı ("koç boynuzu"), mili ve göbeği
        md.add(boru((PANO_X, y0, 0.12), (0.575, y0, 0.12), 0.015, seg=10), ic, None, 40, uv_nokta(*SW("metal")))
        md.add(rbox((0.035, 0.05, 0.05), 0.01, 1), ic, Tr(0.565, y0, 0.12), 30, uv_nokta(*SW("plastik")))
        yol = [(0.556, y0 - 0.155, 0.10), (0.556, y0 - 0.15, 0.125), (0.556, y0 - 0.10, 0.13), (0.556, y0 + 0.10, 0.13),
               (0.556, y0 + 0.15, 0.125), (0.556, y0 + 0.155, 0.10)]
        md.add(sweep(yol, circle(0.013, 8)), ic, None, 50, uv_nokta(*SW("plastik")))
        for s in (1, -1):
            md.add(sweep([(0.556, y0 + s * 0.155, 0.10), (0.553, y0 + s * 0.16, 0.16), (0.552, y0 + s * 0.15, 0.215)],
                         circle(0.016, 8)), ic, None, 50, uv_nokta(*SW("plastik")))
        # pedallar
        for s in (1, -1):
            md.add(rbox((0.02, 0.075, 0.12), 0.006, 1), ic, Tr(0.87, y0 + s * 0.08, -0.25) @ Ry(20), 30,
                   uv_nokta(*SW("metal")))
        # koltuk: minder, sırt, başlık, ray
        md.add(rbox((0.46, 0.44, 0.10), 0.035, 2), ic, Tr(0.06, y0, -0.18), 35, uv_nokta(*SW("koltuk")))
        Rs = Tr(-0.17, y0, -0.16) @ Ry(-11)
        md.add(rbox((0.09, 0.44, 0.62), 0.035, 2), ic, Rs @ Tr(0.0, 0.0, 0.31), 35, uv_nokta(*SW("koltuk")))
        md.add(rbox((0.08, 0.26, 0.16), 0.03, 2), ic, Rs @ Tr(0.0, 0.0, 0.72), 35, uv_nokta(*SW("koltuk_koyu")))
        for s in (1, -1):
            md.add(kutu(-0.20, 0.30, y0 + s * 0.17 - 0.015, y0 + s * 0.17 + 0.015, TABAN_Z, -0.23), ic, None, None,
                   uv_nokta(*SW("metal")))
    # arka koltuk
    md.add(rbox((0.42, 0.96, 0.10), 0.035, 2), ic, Tr(-0.88, 0.0, -0.21), 35, uv_nokta(*SW("koltuk")))
    md.add(rbox((0.10, 0.96, 0.52), 0.035, 2), ic, Tr(-1.13, 0.0, -0.17) @ Ry(-13) @ Tr(0, 0, 0.26), 35,
           uv_nokta(*SW("koltuk")))
    md.add(kutu(-1.08, -0.68, -0.40, 0.40, TABAN_Z, -0.26), ic, None, None, uv_nokta(*SW("koltuk_koyu")))
    pilot(md, ic)


def uzuv(md, ic, noktalar, yaricaplar, sw, seg=8):
    md.add(sweep(noktalar, circle(1.0, seg), scales=yaricaplar), ic, None, 60, uv_nokta(*SW(sw)))


def pilot(md, ic):
    """Sol koltukta oturan basit pilot: kulaklıklı baş, gömlek, pantolon, eller volanda, ayaklar pedalda"""
    gx, y0, gz = GOZ
    H = Vector((0.0, y0, -0.07))
    S = H + 0.46 * Vector((-math.sin(math.radians(10)), 0.0, math.cos(math.radians(10))))
    # gövde: elips kesitli, arkaya 10° yatık
    prof = [(0.0, -0.02), (0.13, 0.0), (0.165, 0.06), (0.155, 0.18), (0.175, 0.30), (0.185, 0.38),
            (0.17, 0.43), (0.12, 0.47), (0.055, 0.49), (0.0, 0.495)]
    md.add(lathe(prof, 14), ic, Tr(*H) @ Ry(-10) @ Sc(0.62, 0.90, 1.0), 50, uv_nokta(*SW("gomlek")))
    md.add(lathe([(0.0, -0.08), (0.16, -0.06), (0.17, 0.02), (0.15, 0.10), (0.0, 0.11)], 12), ic,
           Tr(*H) @ Sc(0.85, 1.05, 1.0), 50, uv_nokta(*SW("pantolon")))
    # boyun ve baş
    C = Vector((gx - 0.075, y0, gz + 0.02))
    md.add(boru(S + Vector((0.0, 0, 0.02)), C - Vector((0.0, 0, 0.06)), 0.048, 0.045, 10), ic, None, 50,
           uv_nokta(*SW("ten")))
    md.add(kure(0.105, 16, 8, 1.0, 0.80, 1.08), ic, Tr(*C), 60, uv_nokta(*SW("ten")))
    # saç (başın üstü ve arkası) ve kulaklık
    kep = lathe([(0.111 * math.sin(math.radians(a)), 0.111 * math.cos(math.radians(a))) for a in range(80, -1, -10)], 16)
    md.add(kep, ic, Tr(*(C + Vector((-0.008, 0, 0.004)))) @ Ry(-32) @ Sc(1.0, 0.80, 1.08), 60, uv_nokta(*SW("sac")))
    bant = [(C.x - 0.01, y0 + 0.095 * math.cos(a), C.z + 0.115 * math.sin(a) + 0.01) for a in np.linspace(0.15, math.pi - 0.15, 9)]
    md.add(sweep(bant, rect(0.012, 0.03), up=(1, 0, 0)), ic, None, 40, uv_nokta(*SW("kulaklik")))
    for s in (1, -1):
        md.add(lathe([(0.0, 0.0), (0.048, 0.0), (0.05, 0.03), (0.04, 0.045), (0.0, 0.046)], 12), ic,
               Tr(C.x - 0.01, y0 + s * 0.075, C.z - 0.005) @ Rx(-90 * s), 40, uv_nokta(*SW("kulaklik")))
    md.add(sweep([(C.x - 0.01, y0 + 0.118, C.z - 0.03), (C.x + 0.05, y0 + 0.10, C.z - 0.06),
                  (C.x + 0.10, y0 + 0.04, C.z - 0.07)], circle(0.006, 5)), ic, None, 40, uv_nokta(*SW("kulaklik")))
    md.add(kure(0.012, 6, 3), ic, Tr(C.x + 0.105, y0 + 0.035, C.z - 0.07), 40, uv_nokta(*SW("kulaklik_yastik")))
    # kollar ve eller
    for s in (1, -1):
        om = S + Vector((0.01, s * 0.162, -0.035))
        dirsek = Vector((0.15, y0 + s * 0.195, 0.12))
        el = Vector((0.548, y0 + s * 0.155, 0.16))
        uzuv(md, ic, [om, om.lerp(dirsek, 0.5), dirsek], [0.05, 0.046, 0.042], "gomlek")
        uzuv(md, ic, [dirsek, dirsek.lerp(el, 0.5), el - (el - dirsek).normalized() * 0.05], [0.045, 0.04, 0.034], "gomlek")
        md.add(rbox((0.07, 0.045, 0.085), 0.018, 2), ic, Tr(*(el - Vector((0.012, 0, 0)))), 50, uv_nokta(*SW("ten")))
        # bacaklar ve ayakkabılar
        kalca = H + Vector((0.02, s * 0.095, 0.0))
        diz = Vector((0.43, y0 + s * 0.11, 0.01))
        bilek = Vector((0.73, y0 + s * 0.115, -0.24))
        uzuv(md, ic, [kalca, kalca.lerp(diz, 0.5), diz], [0.082, 0.07, 0.058], "pantolon")
        uzuv(md, ic, [diz, diz.lerp(bilek, 0.5), bilek], [0.058, 0.05, 0.042], "pantolon")
        md.add(rbox((0.26, 0.095, 0.075), 0.03, 2), ic, Tr(bilek.x + 0.08, bilek.y, bilek.z - 0.035) @ Ry(-28), 40,
               uv_nokta(*SW("ayakkabi")))
    # emniyet kemeri (omuz kayışı)
    md.add(sweep([S + Vector((0.07, 0.13, 0.0)), H + Vector((0.12, 0.0, 0.16)), H + Vector((0.11, -0.12, 0.02))],
                 rect(0.006, 0.045), up=(1, 0, 0)), ic, None, 40, uv_nokta(*SW("kemer")))


# ------------------------------------------------------------------ dış ayrıntılar


def serit_ata(b, bantlar, eksen=2, mi=1):
    for f in b.faces:
        c = f.calc_center_median()[eksen]
        if any(z0 < c < z1 for z0, z1 in bantlar):
            f.material_index = mi


def yonlu(p, n):
    """p noktasında +Z'yi n yönüne çeviren dönüşüm"""
    return Tr(*p) @ Vector((0, 0, 1)).rotation_difference(Vector(n)).to_matrix().to_4x4()


def konik(hi):
    """Pervane konisi (spinner); arka yüzü KONIK[0]'da"""
    x0, x1, R = KONIK
    L = x1 - x0 - 0.02
    n = 9 if hi else 3
    prof = [(0.0, 0.0), (R * 0.97, 0.0), (R, 0.012)]
    prof += [(R * (1 - t ** 1.6) ** 0.75, 0.02 + t * L) for t in np.linspace(0.0, 1.0, n + 1)[:-1]] + [(0.0, 0.02 + L)]
    return lathe(prof, 24 if hi else 8), Tr(x0, 0, GOBEK_Z) @ Ry(90)


def ucak_ayrintilari(md, M, bvh, hi):
    """Gövde ve kanattaki küçük parçalar; konumlar BILGI'ye yazılır"""
    b, T = konik(hi)
    md.add(b, M["serit"], T, 40)
    # kuyruk konisinin ucu (dümenin altında) ve beyaz seyir feneri
    md.add(lathe([(0.0, 0.0), (0.062, 0.0), (0.058, 0.18), (0.042, 0.33), (0.028, 0.40), (0.0, 0.405)], 12 if hi else 5),
           M["govde"], Tr(KUYRUK_X + 0.05, 0, 0.13) @ Ry(-90), 50)
    fb = Vector((KUYRUK_X + 0.05 - 0.405, 0.0, 0.13))
    md.add(kure(0.018, 10 if hi else 4, 5 if hi else 2, 1.5, 1.0, 1.0), M["fener_beyaz"], Tr(*fb), 50)
    # kanat ucu seyir fenerleri: sol kırmızı, sağ yeşil
    p = kanat_dunya(kanat_yerel(KANAT_UC - 0.012, 0.10, 0.0))
    for s, ad in ((1, "fener_sol"), (-1, "fener_sag")):
        md.add(kure(0.022, 10 if hi else 4, 5 if hi else 2, 2.3, 1.0, 1.0), M[ad], Tr(p.x, s * (p.y + 0.008), p.z), 50)
    BILGI["fener_sol"] = (p.x, p.y + 0.008, p.z)
    BILGI["fener_beyaz"] = tuple(fb - Vector((0.02, 0, 0)))
    # dikey kuyruğun üstünde kırmızı çakar (beacon)
    bz = DK_UST_Z + 0.012 + 0.006
    md.add(lathe([(0.0, 0.0), (0.04, 0.0), (0.036, 0.02), (0.0, 0.02)], 12 if hi else 5), M["metal"], Tr(-5.04, 0, bz - 0.012), 40)
    md.add(lathe([(0.0, 0.0), (0.03, 0.0), (0.028, 0.03), (0.016, 0.048), (0.0, 0.052)], 12 if hi else 5), M["beacon"],
           Tr(-5.04, 0, bz + 0.008), 50)
    BILGI["beacon"] = (-5.04, 0.0, bz + 0.035)
    # kanat dikmeleri (gövde altından kanadın ortasına)
    dik = [((0.035 - x * 0.11), zz * 0.11) for x, zz in kutu_dongusu(1.0, 8 if hi else 2, 0.30, 0.0)]
    for s in (1, -1):
        g = Vector((-0.12, s * 0.50, -0.32))
        w, _ = kanat_nokta(2.55, 0.27, False, 0.02)
        w.y *= s
        md.add(sweep([g, w], dik, up=(1, 0, 0)), M["govde"], None, 40)
        if hi:
            md.add(rbox((0.09, 0.05, 0.07), 0.01, 1), M["metal"], Tr(*g) @ Tr(0, s * 0.02, 0.0), 30)
            md.add(rbox((0.10, 0.05, 0.06), 0.01, 1), M["metal"], Tr(w.x, w.y, w.z - 0.02), 30)
    BILGI["dikme"] = [(-0.12, 0.50, -0.32), tuple(kanat_nokta(2.55, 0.27, False)[0])]
    if not hi:
        return
    # egzoz (sağ alt kaporta), kaporta tutamağı
    md.add(boru((1.30, -0.27, -0.33), (1.13, -0.30, -0.49), 0.026, 0.024, 10), M["metal"], None, 40)
    md.add(lathe([(0.024, 0.0), (0.024, 0.01), (0.020, 0.01), (0.020, 0.0)], 10, closed=True), M["lastik"],
           yonlu((1.13, -0.30, -0.49), (-0.17, -0.03, -0.16)), 40)
    # anten: kabin tavanında iki telsiz çubuğu, kuyrukta VOR bıyığı, karında transponder
    for y in (0.16, -0.16):
        p, n = kanat_nokta(abs(y), (KANAT_HK_X + 0.30) / VETER_KOK, True)
        p.y = y
        md.add(rbox((0.07, 0.025, 0.02), 0.008, 1), M["lastik"], Tr(*p), 30)
        d = Vector((-math.sin(math.radians(35)), 0.0, math.cos(math.radians(35))))
        md.add(boru(p, p + d * 0.56, 0.0055, 0.0025, 6), M["lastik"], None, 40)
    z = 1.50
    for s in (1, -1):
        md.add(boru((dk_hk(z) - 0.08, s * 0.012, z), (dk_hk(z) + 0.22, s * 0.30, z + 0.05), 0.004, 0.003, 5),
               M["metal"], None, 40)
    xb = -1.55
    md.add(prism([(0.0, 0.0), (0.06, 0.0), (0.035, -0.075), (0.005, -0.075)], -0.006, 0.006), M["lastik"],
           Tr(xb, 0.0, G_ZB(xb) + 0.004) @ XZY, None)
    # pitot borusu (sol kanat altı)
    p, _ = kanat_nokta(3.15, 0.12, False)
    q = p + Vector((0.0, 0.0, -0.07))
    md.add(boru(p + Vector((0, 0, 0.02)), q, 0.009, 0.007, 8), M["metal"], None, 40)
    md.add(boru(q + Vector((-0.02, 0, 0)), Vector((KANAT_HK_X + 0.16, q.y, q.z)), 0.0065, seg=8), M["metal"], None, 40)
    # yakıt kapakları ve bağlama halkaları
    for s in (1, -1):
        p, n = kanat_nokta(1.95, 0.22, True)
        p.y *= s
        n.y *= s
        md.add(lathe([(0.0, -0.01), (0.042, -0.01), (0.042, 0.004), (0.036, 0.009), (0.0, 0.01)], 16), M["metal"],
               yonlu(p, n), 40)
        p, n = kanat_nokta(2.66, 0.30, False)
        p.y *= s
        halka_ = [(p.x + 0.025 * math.cos(a), p.y, p.z - 0.035 + 0.025 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 13)[:-1]]
        md.add(sweep(halka_, circle(0.005, 6), closed=True), M["metal"], None, 50)
        md.add(boru((p.x, p.y, p.z + 0.01), (p.x, p.y, p.z - 0.012), 0.008, seg=6), M["metal"], None, 40)
    # kuyruk pabucu ve bağlama halkası
    x, _, zp = KUYRUK_PABUC
    md.add(boru((x, 0.0, G_ZB(x) + 0.02), (x, 0.0, zp + 0.045), 0.013, 0.011, 8), M["metal"], None, 40)
    halka_ = [(x + 0.025 * math.cos(a), 0.0, zp + 0.025 + 0.025 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 13)[:-1]]
    md.add(sweep(halka_, circle(0.006, 6), closed=True, up=(0, 1, 0)), M["metal"], None, 50)
    # kapı kolları
    for s in (1, -1):
        h, n = isin(bvh, (0.02, s * 2.0, 0.13), (0, -s, 0))
        md.add(rbox((0.10, 0.014, 0.018), 0.006, 1), M["metal"], Tr(*(h + n * 0.014)), 30)
        for dx in (0.04, -0.04):
            md.add(boru(h + Vector((dx, 0, 0)), h + n * 0.014 + Vector((dx, 0, 0)), 0.005, seg=6), M["metal"], None, 30)


def ust_cizgi(bvh, pts, kapali=True):
    P, N = [], []
    for p in ornekle([(x, y, 0.0) for x, y in pts], 0.03, kapali):
        h, n = isin(bvh, (p.x, p.y, 2.0), (0, 0, -1), 4.0)
        if h is not None:
            P.append(h)
            N.append(n)
    return yuzey_bandi(P, N, 0.007, 0.0022, kapali)


def halka_cizgi(bvh, x, zc=0.12, n=72):
    P, N = [], []
    for a in np.linspace(0, 2 * math.pi, n, endpoint=False):
        d = Vector((0.0, math.cos(a), math.sin(a)))
        h, nn = isin(bvh, Vector((x, 0.0, zc)) + 2.0 * d, -d, 4.0)
        if h is not None:
            P.append(h)
            N.append(nn)
    return yuzey_bandi(P, N, 0.007, 0.0022, True)


# ------------------------------------------------------------------ pervane
def pervane_dizisi():
    """Kanat dokusu (v: yarıçap/R): mat koyu gri kanat, uçta açık sarı-beyaz bant"""
    v = (np.arange(64) + 0.5) / 64
    c = np.where(v > 0.925, 0.0, 1.0)[:, None, None] * np.array([0.035, 0.035, 0.038]) + \
        np.where(v > 0.925, 1.0, 0.0)[:, None, None] * np.array([0.92, 0.85, 0.45])
    a = np.ones((64, 8, 4), np.float32)
    a[..., :3] = np.broadcast_to(c, (64, 8, 3))
    return a


def pervane_kanadi(hi):
    """+Z'de uzanan tek kanat (göbek orijinde, dönme ekseni +X). Pervane arkadan (kokpitten) bakınca saat
    yönünde, yani +X çevresinde pozitif döner: +Z'deki kanat −Y'ye ilerler, hücum kenarı −Y tarafında ve
    önde; kalın emme yüzü öne bakar"""
    b = new_bm()
    uvl = b.loops.layers.uv.active
    if hi:
        rs = [0.10, 0.16, 0.22, 0.30, 0.40, 0.50, 0.60, 0.70, 0.78, 0.85, 0.90, 0.93, 0.945, 0.95]
        K = 9
    else:
        rs = [0.12, 0.35, 0.70, 0.95]
        K = 3
    rings = []
    for r in rs:
        rt = r / PERVANE_R
        c = float(np.interp(r, [0.10, 0.18, 0.30, 0.45, 0.65, 0.85, 0.95], [0.075, 0.085, 0.140, 0.145, 0.130, 0.100, 0.080]))
        if r > 0.85:
            c *= math.sqrt(max(0.04, 1.0 - ((r - 0.85) / 0.103) ** 2))
        t = float(np.interp(r, [0.10, 0.20, 0.35, 0.95], [0.80, 0.45, 0.14, 0.07]))
        m = float(np.interp(r, [0.10, 0.25, 0.95], [0.0, 0.04, 0.03]))
        beta = min(math.atan(PERVANE_HATVE / (2 * math.pi * max(r, 0.15))), math.radians(42))
        d = Vector((-math.sin(beta), math.cos(beta), 0.0))
        n = Vector((math.cos(beta), math.sin(beta), 0.0))
        lp = kutu_dongusu(1.0, K, t, m)
        rings.append([(Vector((0.0, 0.0, r)) + (x - 0.35) * c * d + zz * c * n, x, rt) for x, zz in lp])
    V = [[b.verts.new(p) for p, _, _ in ring] for ring in rings]
    nl = len(V[0])
    for i in range(len(V) - 1):
        for k in range(nl):
            j = (k + 1) % nl
            f = b.faces.new((V[i][k], V[i][j], V[i + 1][j], V[i + 1][k]))
            for lp_, (ii, kk) in zip(f.loops, ((i, k), (i, j), (i + 1, j), (i + 1, k))):
                lp_[uvl].uv = (rings[ii][kk][1], rings[ii][kk][2])
    f = b.faces.new(V[-1][::-1])
    for lp_ in f.loops:
        lp_[uvl].uv = (0.5, 0.99)
    f = b.faces.new(V[0])
    for lp_ in f.loops:
        lp_[uvl].uv = (0.5, 0.1)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    return b


def make_pervane():
    m = mat("pervane", (1.0, 1.0, 1.0), rough=0.45)
    tex(m, image("pervane", PERVANE_DOKU), "Base Color")
    md = Model("ucak_pervane")
    md.add(lathe([(0.0, -0.07), (0.07, -0.07), (0.075, -0.05), (0.075, 0.05), (0.07, 0.07), (0.0, 0.07)], 16), m,
           Ry(90), 40, uv_nokta(0.5, 0.05))
    for k in range(2):
        md.add(pervane_kanadi(True), m, Rx(180 * k), 70, lambda *_: None)
    return md.finish()


def disk_dizisi(n=256):
    """Hızlı dönen pervanenin bulanıklığı: kökte koyu ve yoğun, uca doğru seyrelir, uçta açık renkli
    ince bir iz halkası (uç bandı)"""
    t = (np.arange(n) + 0.5) / n * 2.0 - 1.0
    X, Y = np.meshgrid(t, t)
    r = np.sqrt(X * X + Y * Y)
    a = np.interp(r, [0.0, 0.10, 0.20, 0.40, 0.80, 0.90, 0.925, 0.96, 0.985, 1.0],
                  [0.0, 0.0, 0.42, 0.30, 0.17, 0.15, 0.26, 0.28, 0.10, 0.0])
    a = np.clip(a * (1.0 + 0.06 * np.sin(r * 160.0)), 0.0, 1.0)
    uc = (r > 0.925) & (r < 0.985)
    c = np.where(uc, 0.80, 0.05)
    return np.stack([c, c * 0.95, np.where(uc, 0.55, 0.055), a], axis=-1).astype(np.float32)


def disk_ag(m, R, n=40):
    """YZ düzleminde (normali +X) disk, merkez orijinde"""
    b = new_bm()
    uvl = b.loops.layers.uv.active
    c = b.verts.new((0.0, 0.0, 0.0))
    ring = [b.verts.new((0.0, y, z)) for y, z in circle(R, n)]
    for i in range(n):
        f = b.faces.new((c, ring[i], ring[(i + 1) % n]))
        for lp in f.loops:
            lp[uvl].uv = (0.5 - lp.vert.co.y / (2 * R), 0.5 + lp.vert.co.z / (2 * R))
    b.normal_update()
    for f in b.faces:
        if f.normal.x < 0:
            f.normal_flip()
    return b


def disk_malzemesi():
    m = mat("pervane_disk", (1.0, 1.0, 1.0), rough=0.5, two_sided=True)
    if not m.node_tree.nodes.get("Image Texture"):
        tex(m, image("pervane_disk", DISK), "Base Color", alpha="BLEND")
    return m


def make_disk():
    md = Model("ucak_pervane_disk")
    md.add(disk_ag(disk_malzemesi(), PERVANE_R, 48), disk_malzemesi(), None, 10, lambda *_: None)
    return md.finish()


# ------------------------------------------------------------------ uçak (LOD0, LOD1) ve hareketli yüzeyler
def make_ucak(lod):
    hi = lod == 0
    M = ucak_malzemeleri(hi)
    md = Model("ucak_lod%d" % lod)
    deri = govde_derisi(lod)
    bvh = BVHTree.FromBMesh(deri)
    kaplama = astar(deri) if hi else None
    su = SW("siyah")

    def deri_uv(b, uvl):
        for f in b.faces:
            for lp in f.loops:
                lp[uvl].uv = su if f.material_index == 3 else (lp.vert.co.x * 0.5, lp.vert.co.z * 0.5)

    md.add(deri, [M["govde"], M["serit"], M["cam"], M.get("ic", M["lastik"])], None, 35, deri_uv)
    if hi:
        md.add(kaplama, M["ic"], None, 35, uv_nokta(*SW("tavan")))
        for taraf in ("sol", "sag"):
            md.add(yan_cizgi(bvh, KAPI_KENARI, taraf), M["lastik"], None, 40)
            md.add(yan_cizgi(bvh, [(1.965, 0.06), (1.095, 0.06)], taraf, kapali=False), M["lastik"], None, 40)
            md.add(yazi_yuzeye(bvh, YAZI[0], YAZI[1], YAZI[2], YAZI[3], taraf), M["serit"], None, None)
        md.add(yan_cizgi(bvh, BAGAJ_KAPISI, "sol"), M["lastik"], None, 40)
        md.add(halka_cizgi(bvh, 1.09), M["lastik"], None, 40)
        md.add(ust_cizgi(bvh, [(1.46, 0.13), (1.46, -0.13), (1.76, -0.13), (1.76, 0.13)]), M["lastik"], None, 40)
    # kanat: sol yarı (iniş ışığıyla), sağ yarı aynası, gövde üstündeki orta bölüm
    wm = [M["govde"], M.get("inis_feneri", M["govde"])]
    for b in kanat_parcalari(lod, isik=hi):
        md.add(b, wm, None, 40)
    for b in kanat_parcalari(lod, isik=False):
        md.add(b, wm, AYNA_Y, 40)
    md.add(orta_bolum(lod), M["govde"], None, 40)
    # kuyruk
    if hi:
        md.add(yatay_kuyruk(0, "sabit"), M["govde"], None, 40)
        dk = dikey_kuyruk(0, "sabit")
        serit_ata(dk, DK_SERIT)
        md.add(dk, [M["govde"], M["serit"]], None, 40)
        md.add(sirt_yuzgeci(), M["govde"], None, 40)
    else:
        md.add(yatay_kuyruk(1, "tam"), M["govde"], None, 40)
        md.add(dikey_kuyruk(1, "tam"), M["govde"], None, 40)
    # iniş takımı
    for T in (None, AYNA_Y):
        alt = Model("gecici")
        ana_takim(alt, M, hi)
        o = alt.finish(triangulate=False)
        bb = new_bm()
        bb.from_mesh(o.data)
        mats = list(o.data.materials)
        bpy.data.objects.remove(o)
        md.add(bb, mats, T, "hazir")
    burun_takimi(md, M, hi)
    ucak_ayrintilari(md, M, bvh, hi)
    if hi:
        kokpit(md, M)
        BILGI["inis_feneri"] = tuple(kanat_nokta(2.17, 0.0, True)[0])
    else:
        # LOD1: dönen pervanenin yarı saydam diski
        md.add(disk_ag(None, PERVANE_R, 16), disk_malzemesi(), Tr(PERVANE_X, 0.0, GOBEK_Z), 10, lambda *_: None)
    return md.finish()


def _ortala(b, merkez):
    bmesh.ops.translate(b, vec=-Vector(merkez), verts=b.verts)
    return b


def make_kanatcik(sol):
    m = mat("govde", (0.80, 0.81, 0.80), rough=0.3, coat=0.4)
    b, H = kanatcik(0)
    if not sol:
        bmesh.ops.transform(b, matrix=AYNA_Y, verts=b.verts)
        bmesh.ops.reverse_faces(b, faces=b.faces)
        H = [AYNA_Y @ h for h in H]
    merkez = (H[0] + H[1]) / 2
    ad = "ucak_kanatcik_%s" % ("sol" if sol else "sag")
    BILGI[ad] = {"mentese": merkez.copy(), "eksen": (H[1] - H[0]).normalized(), "uclar": [h.copy() for h in H]}
    md = Model(ad)
    md.add(_ortala(b, merkez), m, None, 40)
    return md.finish()


def make_irtifa():
    m = mat("govde", (0.80, 0.81, 0.80), rough=0.3, coat=0.4)
    hx, hz = yk_mentese()
    merkez = Vector((hx, 0.0, hz))
    BILGI["ucak_irtifa_dumeni"] = {"mentese": merkez.copy(), "eksen": Vector((0.0, -1.0, 0.0)),
                                   "uclar": [Vector((hx, YK_YARI, hz)), Vector((hx, -YK_YARI, hz))]}
    md = Model("ucak_irtifa_dumeni")
    md.add(_ortala(yatay_kuyruk(0, "dumen"), merkez), m, None, 40)
    md.add(_ortala(yatay_kuyruk(0, "dumen"), merkez), m, AYNA_Y, 40)
    return md.finish()


def make_istikamet():
    mg = mat("govde", (0.80, 0.81, 0.80), rough=0.3, coat=0.4)
    ms = mat("serit", (0.05, 0.13, 0.40), rough=0.32, coat=0.4)
    (x0, z0), (x1, z1) = IST_MENTESE
    a, c = Vector((x0, 0.0, z0)), Vector((x1, 0.0, z1))
    merkez = (a + c) / 2
    BILGI["ucak_istikamet_dumeni"] = {"mentese": merkez.copy(), "eksen": (c - a).normalized(), "uclar": [a, c]}
    b = dikey_kuyruk(0, "dumen")
    serit_ata(b, DK_SERIT)
    md = Model("ucak_istikamet_dumeni")
    md.add(_ortala(b, merkez), [mg, ms], None, 40)
    return md.finish()



# ================================================================== HAVAALANI
OLUK = 0.20        # oluklu sacın oluk adımı (m)


def oluk_normal(n=128):
    """Trapez profilli oluklu sac: u yönünde bir oluk (tepe, eğim, çukur, eğim); normal haritası"""
    u = (np.arange(n) + 0.5) / n
    h = np.interp(u, [0.0, 0.08, 0.32, 0.42, 0.58, 0.68, 0.92, 1.0], [0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 0.0, 0.0])
    h = np.interp(u, [0.0, 0.15, 0.35, 0.65, 0.85, 1.0], [0.0, 0.0, 1.0, 1.0, 0.0, 0.0])
    return normal_dizisi(np.tile(h[None, :], (8, 1)).astype(np.float32), 9.0)


def beton_dizisi(n=128):
    g = gurultu(n, 4, 11) * 0.6 + gurultu(n, 16, 12) * 0.4
    c = 0.52 + 0.10 * (g - 0.5)
    a = np.ones((n, n, 4), np.float32)
    a[..., 0], a[..., 1], a[..., 2] = c * 1.0, c * 0.99, c * 0.95
    return a


def uv_duvar(adim=OLUK):
    """Dikey oluk: u yatayda (duvar düzlemine göre x ya da y), v yukarı"""
    def f(b, uvl):
        for fc in b.faces:
            n = fc.normal
            for lp in fc.loops:
                c = lp.vert.co
                if abs(n.z) > 0.7:
                    lp[uvl].uv = (c.x / adim, c.y / adim)
                elif abs(n.x) > abs(n.y):
                    lp[uvl].uv = (c.y / adim, c.z / adim * 0.25)
                else:
                    lp[uvl].uv = (c.x / adim, c.z / adim * 0.25)
    return f


def alan_malzemeleri():
    on = image("oluk_normal", OLUK_NORMAL, noncolor=True)
    bt = image("beton", BETON)

    def oluklu(ad, renk, rough, metal):
        m = mat(ad, renk, rough=rough, metal=metal)
        if not any(n.type == "TEX_IMAGE" for n in m.node_tree.nodes):
            tex(m, on, "Normal", strength=1.0)
        return m

    M = dict(
        duvar=oluklu("hangar_duvar", (0.62, 0.62, 0.58), 0.55, 0.3),
        cati=oluklu("hangar_cati", (0.52, 0.54, 0.56), 0.42, 0.75),
        kapi=oluklu("hangar_kapi", (0.16, 0.30, 0.42), 0.5, 0.3),
        ic=mat("ic_karanlik", (0.035, 0.035, 0.038), rough=0.9),
        metal=mat("metal", (0.62, 0.63, 0.65), rough=0.35, metal=1.0),
        cephe=mat("cephe", (0.80, 0.79, 0.75), rough=0.8),
        cam=mat("cam", (0.03, 0.05, 0.06), rough=0.05, coat=1.0),
        lamba=mat("lamba", (0.95, 0.93, 0.85), rough=0.3, emit=(1.0, 0.95, 0.85), strength=3.0),
        yazi=mat("yazi", (0.06, 0.13, 0.30), rough=0.5),
        koyu=mat("koyu", (0.05, 0.05, 0.055), rough=0.6),
    )
    b = mat("beton", (1.0, 1.0, 1.0), rough=0.85)
    if not any(n.type == "TEX_IMAGE" for n in b.node_tree.nodes):
        tex(b, bt, "Base Color")
    M["beton"] = b
    return M


def ic_yuz_ata(b, merkez, mi):
    """Normali merkeze (içeri) bakan yüzlere mi malzemesi"""
    b.normal_update()
    for f in b.faces:
        c = f.calc_center_median()
        d = Vector(merkez) - c
        d.z = 0.0
        if d.length > 1e-6 and f.normal.dot(d.normalized()) > 0.7:
            f.material_index = mi


def duvar_xz(poly, y0, y1, holes=()):
    """Yandan görünüşte (x, z) çokgen duvar, y0–y1 kalınlığında"""
    return prism(poly, y0, y1, holes), XZY


def duvar_yz(poly, x0, x1, holes=()):
    """Önden görünüşte (y, z) çokgen duvar, x0–x1 kalınlığında"""
    return prism(poly, x0, x1, holes), YZX


# ------------------------------------------------------------------ hangar
HG_W, HG_D, HG_H, HG_SACAK = 30.0, 24.0, 9.0, 6.5
HG_KAPI = (26.0, 5.5)          # kapı açıklığı: genişlik, yükseklik
_HG_R = ((HG_W / 2) ** 2 + (HG_H - HG_SACAK) ** 2) / (2 * (HG_H - HG_SACAK))
_HG_ZC = HG_H - _HG_R
HG_KANAT = [(0, 9.0, 13.4), (1, 7.6, 12.0), (2, 6.2, 10.6)]   # (ray, y0, y1) sol yığın; sağ aynası


def kemer_z(y):
    return _HG_ZC + math.sqrt(max(_HG_R * _HG_R - y * y, 0.0))


def kemer_cokgeni(y_yari, n=24):
    """Ön/arka duvarın önden görünüşü: altta düz, üstte kemer"""
    return [(-y_yari, 0.0), (y_yari, 0.0)] + [(y, kemer_z(y)) for y in np.linspace(y_yari, -y_yari, n + 1)]


def make_hangar():
    M = alan_malzemeleri()
    md = Model("havaalani_hangar")
    D2, W2, t = HG_D / 2, HG_W / 2, 0.15
    mats = [M["duvar"], M["ic"]]
    # yan duvarlar (sol duvarda servis kapısı)
    kapi_x = (4.6, 5.6)
    for s in (1, -1):
        holes = [[(kapi_x[0], 0.0), (kapi_x[1], 0.0), (kapi_x[1], 2.1), (kapi_x[0], 2.1)]] if s > 0 else []
        poly = [(-D2, 0.0), (D2, 0.0), (D2, HG_SACAK), (-D2, HG_SACAK)]
        if holes:
            poly = [(-D2, 0.0), (kapi_x[0], 0.0), (kapi_x[0], 2.1), (kapi_x[1], 2.1), (kapi_x[1], 0.0), (D2, 0.0),
                    (D2, HG_SACAK), (-D2, HG_SACAK)]
        b, T = duvar_xz(poly, *sorted((s * W2, s * (W2 - t))))
        bmesh.ops.transform(b, matrix=T, verts=b.verts)
        if T.to_3x3().determinant() < 0:
            bmesh.ops.reverse_faces(b, faces=b.faces)
        ic_yuz_ata(b, (0, 0, 0), 1)
        md.add(b, mats, None, None, uv_duvar())
    # arka duvar, ön duvar (kapı açıklığıyla)
    arka = kemer_cokgeni(W2 - 0.001)
    b, T = duvar_yz(arka, -D2, -D2 + t)
    bmesh.ops.transform(b, matrix=T, verts=b.verts)
    ic_yuz_ata(b, (0, 0, 0), 1)
    md.add(b, mats, None, None, uv_duvar())
    kw, kh = HG_KAPI[0] / 2, HG_KAPI[1]
    on = [(-W2, 0.0), (-kw, 0.0), (-kw, kh), (kw, kh), (kw, 0.0), (W2, 0.0)] + \
         [(y, kemer_z(y)) for y in np.linspace(W2 - 0.001, -W2 + 0.001, 25)]
    b, T = duvar_yz(on, D2 - t, D2)
    bmesh.ops.transform(b, matrix=T, verts=b.verts)
    ic_yuz_ata(b, (0, 0, 0), 1)
    md.add(b, mats, None, None, uv_duvar())
    # çatı: kemerli kabuk, saçaklar 0,4 m taşar; üstü oluklu sac, altı karanlık iç
    b = new_bm()
    ys = list(np.linspace(-W2 - 0.4, W2 + 0.4, 33))
    ust = [[b.verts.new((x, y, kemer_z(y) + 0.03)) for y in ys] for x in (-D2 - 0.4, D2 + 0.4)]
    alt = [[b.verts.new((x, y, kemer_z(y) - 0.12)) for y in ys] for x in (-D2 - 0.4, D2 + 0.4)]
    for k in range(len(ys) - 1):
        f = b.faces.new((ust[0][k], ust[0][k + 1], ust[1][k + 1], ust[1][k]))
        f.material_index = 0
        f = b.faces.new((alt[0][k], alt[1][k], alt[1][k + 1], alt[0][k + 1]))
        f.material_index = 1
        for i in (0, 1):
            f = b.faces.new((ust[i][k], alt[i][k], alt[i][k + 1], ust[i][k + 1]))
            f.material_index = 2
    for i in (0, -1):
        f = b.faces.new((ust[0][i], ust[1][i], alt[1][i], alt[0][i]))
        f.material_index = 2
    bmesh.ops.recalc_face_normals(b, faces=b.faces)

    def cati_uv(bb, uvl):
        for fc in bb.faces:
            for lp in fc.loops:
                c = lp.vert.co
                lp[uvl].uv = (c.x / OLUK, c.y / OLUK * 0.25)
    md.add(b, [M["cati"], M["ic"], M["metal"]], None, 30, cati_uv)
    # mahya kapağı, oluklar, iniş boruları, taban kaidesi
    md.add(sweep([(-D2 - 0.42, 0.0, HG_H + 0.05), (D2 + 0.42, 0.0, HG_H + 0.05)], [(0.0, 0.25), (-0.06, 0.0), (0.0, -0.25), (0.03, 0.0)],
                 up=(0, 0, 1)), M["metal"], None, None)
    for s in (1, -1):
        y = s * (W2 + 0.48)
        z = kemer_z(W2 + 0.4) - 0.05
        md.add(sweep([(-D2 - 0.4, y, z), (D2 + 0.4, y, z)], rrect(-0.07, 0.07, -0.07, 0.07, 0.02, 1), up=(0, 0, 1)),
               M["metal"], None, 30)
        for x in (-D2 + 0.3, D2 - 0.3):
            md.add(boru((x, y, z), (x, y, 0.15), 0.05, seg=8), M["metal"], None, 40)
    md.add(prism(rrect(-D2 - 0.06, D2 + 0.06, -W2 - 0.06, W2 + 0.06, 0.02, 1),
                 0.0, 0.32, [rect(HG_D - 0.2, HG_W - 0.2)], bottom=False), M["beton"], None, None, 0.5)
    md.add(flat(rect(HG_D - 0.3, HG_W - 0.3), 0.012), M["beton"], None, None, 0.25)
    # kapı rayları ve sürgülü kanatlar (ortası açık)
    md.add(kutu(D2, D2 + 0.65, -kw - 0.5, kw + 0.5, kh, kh + 0.45), M["metal"], None, None)
    md.add(kutu(D2, D2 + 0.65, -kw - 0.5, kw + 0.5, 0.0, 0.04), M["metal"], None, None)
    for s in (1, -1):
        for ray, y0, y1 in HG_KANAT:
            x = D2 + 0.12 + 0.17 * ray
            ya, yb = sorted((s * y0, s * y1))
            b = rbox((0.10, yb - ya, kh - 0.06), 0.02, 1)
            md.add(b, M["kapi"], Tr(x, (ya + yb) / 2, (kh - 0.06) / 2 + 0.03), None, uv_duvar())
            for zz in (0.6, kh - 0.7):
                md.add(kutu(x + 0.05, x + 0.075, ya + 0.05, yb - 0.05, zz, zz + 0.10), M["metal"], None, None)
            md.add(kutu(x + 0.05, x + 0.06, ya + 0.3, yb - 0.3, kh - 1.35, kh - 0.85), M["cam"], None, None)
    # içerisi: tavan lambaları
    for x in (-6.0, 0.0, 6.0):
        for y in (-6.0, 6.0):
            z = kemer_z(y) - 0.9
            md.add(boru((x, y, kemer_z(y) - 0.1), (x, y, z), 0.012, seg=5), M["metal"], None, None)
            md.add(lathe([(0.0, 0.0), (0.22, 0.0), (0.16, 0.18), (0.0, 0.2)], 10), M["metal"], Tr(x, y, z - 0.2), 40)
            md.add(lathe([(0.0, 0.0), (0.2, 0.0)], 10), M["lamba"], Tr(x, y, z - 0.199) @ Rx(180), None)
    # servis kapısı (sol duvar), saçak ve lamba
    yw = W2
    md.add(kutu(kapi_x[0] - 0.08, kapi_x[1] + 0.08, yw - 0.02, yw + 0.04, 0.0, 2.18), M["metal"], None, None)
    md.add(kutu(kapi_x[0] + 0.02, kapi_x[1] - 0.02, yw - 0.12, yw - 0.06, 0.0, 2.08), M["cephe"], None, None)
    md.add(kutu(kapi_x[0] - 0.3, kapi_x[1] + 0.3, yw, yw + 0.9, 2.45, 2.55), M["metal"], None, None)
    md.add(kure(0.09, 10, 5, 1.0, 1.0, 0.6), M["lamba"], Tr(sum(kapi_x) / 2, yw + 0.12, 2.75), 40)
    md.add(rbox((0.04, 0.12, 0.02), 0.005, 1), M["metal"], Tr(kapi_x[1] - 0.15, yw - 0.04, 1.05), None)
    # ofis eki (sağ yanda): sıvalı duvarlar, pencereler, kapı, tek eğimli çatı
    ox0, ox1, oy0, oy1, oh = -3.0, 6.0, -W2, -W2 - 4.0, 3.3
    b = prism([(ox0, oy0 + 0.01), (ox1, oy0 + 0.01), (ox1, oy1), (ox0, oy1)], 0.0, oh)
    md.add(b, M["cephe"], None, None)
    md.add(prism([(ox0 - 0.3, oy0), (ox1 + 0.3, oy0), (ox1 + 0.3, oy1 - 0.3), (ox0 - 0.3, oy1 - 0.3)], 0.0, 0.18),
           M["koyu"], Tr(0, 0, oh) @ Tr(0, oy0, 0) @ Rx(-3.5) @ Tr(0, -oy0, 0), None)
    for x in (-1.6, 0.9, 3.4):
        md.add(kutu(x - 0.82, x + 0.82, oy1 - 0.06, oy1 + 0.01, 0.95, 2.35), M["metal"], None, None)
        md.add(kutu(x - 0.74, x + 0.74, oy1 - 0.08, oy1 - 0.04, 1.03, 2.27), M["cam"], None, None)
        md.add(kutu(x - 0.86, x + 0.86, oy1 - 0.14, oy1, 0.88, 0.95), M["metal"], None, None)
    md.add(kutu(ox1 - 0.01, ox1 + 0.06, oy0 - 1.55, oy0 - 0.45, 0.0, 2.2), M["metal"], None, None)
    md.add(kutu(ox1 + 0.04, ox1 + 0.08, oy0 - 1.48, oy0 - 0.52, 0.05, 2.12), M["cam"], None, None)
    md.add(kutu(ox1 - 0.01, ox1 + 0.06, oy0 - 3.55, oy0 - 2.05, 0.95, 2.3), M["metal"], None, None)
    md.add(kutu(ox1 + 0.04, ox1 + 0.08, oy0 - 3.48, oy0 - 2.12, 1.02, 2.23), M["cam"], None, None)
    md.add(kure(0.08, 10, 5, 1.0, 1.0, 0.6), M["lamba"], Tr(ox1 + 0.1, oy0 - 1.0, 2.45), 40)
    # ön kalkan üstünde hangar yazısı
    b = yazi_bm("HANGAR 2", 1.1, 2)
    md.add(b, M["yazi"], Tr(D2 + 0.012, 0.0, kh + 1.25) @ Rz(90) @ Rx(90), None)
    return md.finish()


# ------------------------------------------------------------------ kontrol kulesi
def sekizgen_r(r, n=8):
    return circle(r, n, math.pi / n)


def make_kule():
    M = alan_malzemeleri()
    M["kule_cam"] = mat("kule_cam", (0.04, 0.07, 0.08), rough=0.04, alpha=0.42)
    M["isik_doner"] = mat("isik_doner", (0.9, 0.95, 0.9), rough=0.1, emit=(0.6, 1.0, 0.7), strength=3.0)
    md = Model("havaalani_kule")
    # taban binası: 9 × 7 m, 3,6 m; pencere şeridi, kapı, korkuluk duvarı
    bx, by, bh = 4.5, 3.5, 3.6
    md.add(kutu(-bx, bx, -by, by, 0.0, bh), M["cephe"], None, None)
    md.add(kutu(-bx - 0.05, bx + 0.05, -by - 0.05, by + 0.05, bh, bh + 0.45), M["cephe"], None, None)
    md.add(kutu(-bx + 0.15, bx - 0.15, -by + 0.15, by - 0.15, bh + 0.30, bh + 0.46), M["koyu"], None, None)
    md.add(kutu(-bx - 0.03, bx + 0.03, -by - 0.03, by + 0.03, 0.0, 0.35), M["beton"], None, None, 0.5)
    for s in (1, -1):
        for x in np.linspace(-3.4, 3.4, 5):
            md.add(kutu(x - 0.62, x + 0.62, s * by - 0.03, s * by + 0.03, 1.1, 2.6), M["metal"], None, None)
            md.add(kutu(x - 0.55, x + 0.55, s * by - 0.05, s * by + 0.05, 1.17, 2.53), M["cam"], None, None)
    for y in (-1.8, 1.8):
        md.add(kutu(bx - 0.03, bx + 0.03, y - 0.62, y + 0.62, 1.1, 2.6), M["metal"], None, None)
        md.add(kutu(bx - 0.05, bx + 0.05, y - 0.55, y + 0.55, 1.17, 2.53), M["cam"], None, None)
    md.add(kutu(bx - 0.02, bx + 0.07, -0.65, 0.65, 0.0, 2.4), M["metal"], None, None)
    md.add(kutu(bx + 0.05, bx + 0.09, -0.58, 0.58, 0.05, 2.32), M["cam"], None, None)
    md.add(kutu(bx, bx + 1.4, -1.0, 1.0, 2.6, 2.72), M["cephe"], None, None)
    # gövde (şaft) ve merdiven pencereleri
    sw, sh = 1.7, 10.0
    md.add(kutu(-sw - 1.2, sw - 1.2, -sw, sw, bh, sh), M["beton"], Tr(0, 0, 0), None, 0.5)
    for z in np.arange(4.6, 9.6, 1.25):
        md.add(kutu(sw - 1.2 - 0.02, sw - 1.2 + 0.04, -0.35, 0.35, z, z + 0.7), M["cam"], None, None)
    # kabin: zemin döşemesi ve balkon, dolu alt bant, dışa eğik camlar, çatı
    cx = -1.2
    T = Tr(cx, 0, 0)
    md.add(prism(sekizgen_r(3.3), sh, sh + 0.28), M["beton"], T, None)
    md.add(prism(sekizgen_r(2.55), sh + 0.28, sh + 1.0), M["cephe"], T, None)
    r0, r1, z0, z1 = 2.55, 2.95, sh + 1.0, sh + 2.9
    b = new_bm()
    alt = [b.verts.new((x, y, z0)) for x, y in sekizgen_r(r0)]
    ust = [b.verts.new((x, y, z1)) for x, y in sekizgen_r(r1)]
    for i in range(8):
        b.faces.new((alt[i], alt[(i + 1) % 8], ust[(i + 1) % 8], ust[i]))
    md.add(b, M["kule_cam"], T, None)
    for (xa, ya), (xb, yb) in zip(sekizgen_r(r0), sekizgen_r(r1)):
        md.add(boru((xa, ya, z0), (xb, yb, z1), 0.05, seg=4), M["metal"], T, None)
    md.add(sweep([(x, y, z0) for x, y in sekizgen_r(r0 + 0.02)], rect(0.1, 0.1), closed=True), M["metal"], T, None)
    md.add(sweep([(x, y, z1) for x, y in sekizgen_r(r1 + 0.02)], rect(0.1, 0.1), closed=True), M["metal"], T, None)
    md.add(prism(sekizgen_r(3.25), z1, z1 + 0.32), M["cephe"], T, None)
    md.add(prism(sekizgen_r(2.5), z1 - 0.02, z1), M["koyu"], T, None)    # kabin tavanı (içten)
    # kabin içi: konsol halkası ve zemin
    md.add(prism(sekizgen_r(2.45), sh + 1.0, sh + 1.02), M["koyu"], T, None)
    md.add(prism(sekizgen_r(2.4), sh + 1.0, sh + 1.85, [sekizgen_r(1.75)]), M["koyu"], T, None)
    # balkon korkuluğu
    for x, y in sekizgen_r(3.22):
        md.add(boru((x, y, sh + 0.28), (x, y, sh + 1.38), 0.025, seg=6), M["metal"], T, None)
    for z in (sh + 0.83, sh + 1.38):
        md.add(sweep([(x, y, z) for x, y in sekizgen_r(3.22)], circle(0.025, 6), closed=True), M["metal"], T, 50)
    # çatıda dönen işaret feneri, antenler, rüzgâr ölçer
    zt = z1 + 0.32
    md.add(lathe([(0.0, 0.0), (0.32, 0.0), (0.32, 0.30), (0.26, 0.34), (0.0, 0.34)], 16), M["metal"], Tr(cx, 0, zt), 40)
    md.add(lathe([(0.0, 0.0), (0.24, 0.0), (0.24, 0.20), (0.18, 0.34), (0.0, 0.38)], 16), M["isik_doner"],
           Tr(cx, 0, zt + 0.34), 45)
    md.add(lathe([(0.0, 0.0), (0.1, 0.0), (0.0, 0.08)], 12), M["metal"], Tr(cx, 0, zt + 0.72), 40)
    for x, y, h in ((cx - 1.8, 1.2, 2.4), (cx - 1.8, -1.2, 1.6), (cx + 1.6, -1.5, 1.2)):
        md.add(boru((x, y, zt), (x, y, zt + h), 0.03, 0.012, 6), M["metal"], None, 40)
    x, y = cx + 1.5, 1.5
    md.add(boru((x, y, zt), (x, y, zt + 1.5), 0.035, seg=6), M["metal"], None, 40)
    for k in range(3):
        a = math.radians(120 * k)
        p = Vector((x + 0.25 * math.cos(a), y + 0.25 * math.sin(a), zt + 1.55))
        md.add(boru((x, y, zt + 1.55), p, 0.008, seg=4), M["metal"], None, None)
        md.add(kure(0.05, 8, 4, 1.0, 1.0, 1.0), M["metal"], Tr(*p), 40)
    BILGI["kule"] = {"kabin_zemin_y": sh + 1.0, "kabin_ust_y": z1, "isik_merkezi": godot((cx, 0.0, zt + 0.55)),
                     "yukseklik": zt + 0.80}
    return md.finish()



# ------------------------------------------------------------------ rüzgâr tulumu
TULUM = dict(pivot=6.0, halka_x=0.50, halka_r=0.42, boy=3.0, uc_r=0.15)


def tulum_dizisi():
    """Tulum dokusu (u: boy boyunca, ağızdan uca): turuncu–beyaz–turuncu–beyaz–turuncu beş bant"""
    u = (np.arange(160) + 0.5) / 160
    bant = np.floor(u * 5).astype(int) % 2
    c = np.where(bant[None, :, None] == 0, np.array([0.95, 0.33, 0.04]), np.array([0.92, 0.92, 0.90]))
    g = 0.94 + 0.06 * gurultu(32, 4, 21)[:, :1]
    a = np.ones((32, 160, 4), np.float32)
    a[..., :3] = np.broadcast_to(c, (32, 160, 3)) * g[:, :, None]
    return a


def make_ruzgar_direk():
    md = Model("havaalani_ruzgar_direk")
    mb = mat("direk", (0.82, 0.82, 0.80), rough=0.45)
    mk = mat("direk_kirmizi", (0.75, 0.08, 0.05), rough=0.45)
    mm = mat("metal", (0.62, 0.63, 0.65), rough=0.35, metal=1.0)
    mt = mat("beton", (0.50, 0.50, 0.48), rough=0.85)
    H = TULUM["pivot"]
    md.add(prism(rect(0.9, 0.9), 0.0, 0.18), mt, None, None)
    md.add(prism(rect(0.40, 0.40), 0.18, 0.20), mm, None, None)
    # menteşeli taban (direk bakım için yatırılabilir) ve konik direk; üstte kırmızı–beyaz bantlar
    for s in (1, -1):
        md.add(kutu(-0.10, 0.10, *sorted((s * 0.070, s * 0.082)), 0.20, 0.55), mm, None, None)
    md.add(boru((0.0, -0.09, 0.42), (0.0, 0.09, 0.42), 0.018, seg=8), mm, None, None)
    zs = [0.20, H - 1.6, H - 1.2, H - 0.8, H - 0.4, H - 0.12]
    for k in range(len(zs) - 1):
        r0 = 0.070 - 0.025 * zs[k] / H
        r1 = 0.070 - 0.025 * zs[k + 1] / H
        md.add(lathe([(r0, zs[k]), (r1, zs[k + 1])], 14), mk if k % 2 == 1 else mb, None, 40)
    # sabit yatak bileziği ve pim (dönen kovan tulum dosyasındadır)
    md.add(lathe([(0.0, H - 0.40), (0.062, H - 0.40), (0.062, H - 0.30), (0.0, H - 0.30)], 14), mm, None, 40)
    md.add(lathe([(0.03, H - 0.12), (0.03, H + 0.12), (0.022, H + 0.15), (0.0, H + 0.15)], 10), mm, None, 40)
    return md.finish()


def tulum_cercevesi(md, mm):
    """Dönen kovan, kollar ve ağız çemberi (orijin pivot)"""
    hx, hr = TULUM["halka_x"], TULUM["halka_r"]
    md.add(lathe([(0.0, -0.30), (0.055, -0.30), (0.055, 0.10), (0.045, 0.12), (0.0, 0.12)], 12), mm, None, 40)
    md.add(sweep([(hx, hr * math.cos(a), hr * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 29)[:-1]],
                 circle(0.012, 6), closed=True), mm, None, 50)
    for z0, z1 in ((0.08, hr), (-0.26, -hr)):
        md.add(boru((0.04, 0.0, z0), (hx, 0.0, z1), 0.012, seg=6), mm, None, 40)
    md.add(boru((0.05, 0.0, -0.05), (hx - hr, 0.0, 0.0), 0.012, seg=6), mm, None, 40)


def tulum_ag(yol, olcekler, buruşuk=0.0, n=16):
    """Kumaş: yol boyunca elips kesitli boru; u boy boyunca (0 ağız, 1 uç), v çevre"""
    b = sweep(yol, circle(1.0, n), caps=False, up=(0, 0, 1), scales=olcekler)
    uvl = b.loops.layers.uv.active
    L = [0.0]
    for i in range(1, len(yol)):
        L.append(L[-1] + (Vector(yol[i]) - Vector(yol[i - 1])).length)
    halkalar = len(yol)
    vs = list(b.verts)
    if buruşuk:
        rng = np.random.default_rng(5)
        for i in range(1, halkalar):
            c = Vector(yol[i])
            for k in range(n):
                v = vs[i * n + k]
                d = v.co - c
                v.co = c + d * (1.0 + buruşuk * math.sin(k * 2.7 + i * 1.9) * min(1.0, i / 3) + 0.03 * rng.normal())
    for f in b.faces:
        for lp in f.loops:
            idx = vs.index(lp.vert)
            i, k = divmod(idx, n)
            lp[uvl].uv = (L[i] / L[-1], k / n)
    return b


def make_tulum(dolu):
    md = Model("havaalani_ruzgar_tulumu_%s" % ("dolu" if dolu else "bos"))
    mm = mat("metal", (0.62, 0.63, 0.65), rough=0.35, metal=1.0)
    mf = mat("tulum", (1.0, 1.0, 1.0), rough=0.8, two_sided=True)
    tex(mf, image("tulum", TULUM_DOKU), "Base Color")
    tulum_cercevesi(md, mm)
    hx, hr, L, ur = TULUM["halka_x"], TULUM["halka_r"], TULUM["boy"], TULUM["uc_r"]
    if dolu:
        ts = np.linspace(0.0, 1.0, 13)
        yol = [(hx + L * t, 0.0, -0.10 * t * t) for t in ts]
        olc = [hr - (hr - ur) * t for t in ts]
        b = tulum_ag(yol, olc, 0.015)
    else:
        P = bezier((hx, 0.0, 0.0), (hx + 0.45, 0.0, -0.05), (hx + 0.28, 0.0, -1.2), (hx + 0.22, 0.0, -2.55), 14)
        olc = []
        for i, t in enumerate(np.linspace(0.0, 1.0, len(P))):
            r = hr - (hr - 0.55 * ur) * min(1.0, t * 1.6)
            olc.append((r, r * (1.0 - 0.55 * min(1.0, t * 3.0))) if i else (hr, hr))
        b = tulum_ag(P, olc, 0.10)
    md.add(b, mf, None, 50, lambda *_: None)
    return md.finish()


# ------------------------------------------------------------------ pist kenar lambası, PAPI
def make_pist_lambasi():
    md = Model("havaalani_pist_lambasi")
    mg = mat("lamba_govde", (0.85, 0.65, 0.05), rough=0.5)
    mm = mat("metal", (0.55, 0.56, 0.58), rough=0.4, metal=1.0)
    mi = mat("isik", (0.95, 0.95, 0.92), rough=0.1, emit=(1.0, 1.0, 1.0), strength=3.0)
    md.add(lathe([(0.0, 0.0), (0.055, 0.0), (0.05, 0.035), (0.0, 0.04)], 10), mm, None, 40)
    md.add(lathe([(0.018, 0.035), (0.018, 0.07), (0.024, 0.075), (0.024, 0.095), (0.018, 0.10), (0.018, 0.255)], 8),
           mg, None, 40)
    md.add(lathe([(0.0, 0.25), (0.03, 0.25), (0.046, 0.27), (0.046, 0.295)], 12), mg, None, 40)
    md.add(lathe([(0.04, 0.295), (0.04, 0.315), (0.034, 0.34), (0.018, 0.356), (0.0, 0.36)], 12), mi, None, 50)
    return md.finish()


PAPI = dict(kasa=(0.80, 0.56, 0.42), alt=0.42, lens_r=0.095, lens_y=0.135)


def make_papi():
    md = Model("havaalani_papi")
    mk = mat("papi_kasa", (0.85, 0.62, 0.05), rough=0.5)
    mm = mat("metal", (0.55, 0.56, 0.58), rough=0.4, metal=1.0)
    ml = mat("papi_lens", (0.95, 0.95, 0.92), rough=0.05, emit=(1.0, 1.0, 1.0), strength=4.0)
    mo = mat("koyu", (0.04, 0.04, 0.045), rough=0.6)
    a, b_, c = PAPI["kasa"]
    z0 = PAPI["alt"]
    md.add(rbox((a, b_, c), 0.025, 2), mk, Tr(0, 0, z0 + c / 2), 35)
    md.add(rbox((a * 0.7, b_ * 0.8, 0.05), 0.015, 1), mk, Tr(-0.04, 0, z0 + c + 0.025), 35)
    md.add(boru((-0.15, -0.12, z0 + c + 0.05), (-0.15, -0.12, z0 + c + 0.09), 0.012, seg=6), mm, None, None)
    md.add(boru((0.05, -0.12, z0 + c + 0.05), (0.05, -0.12, z0 + c + 0.09), 0.012, seg=6), mm, None, None)
    md.add(boru((-0.15, -0.12, z0 + c + 0.09), (0.05, -0.12, z0 + c + 0.09), 0.012, seg=6), mm, None, None)
    zl = z0 + c / 2 + 0.02
    lens = []
    for s in (1, -1):
        y = s * PAPI["lens_y"]
        # başlık (güneşlik) ve mercek
        md.add(lathe([(PAPI["lens_r"] + 0.012, 0.0), (PAPI["lens_r"] + 0.012, 0.11), (PAPI["lens_r"] + 0.002, 0.11),
                      (PAPI["lens_r"] + 0.002, 0.0)], 16), mo, Tr(a / 2, y, zl) @ Ry(90), 40)
        md.add(lathe([(PAPI["lens_r"], 0.0), (PAPI["lens_r"] * 0.7, 0.012), (0.0, 0.016)], 16), ml,
               Tr(a / 2 + 0.005, y, zl) @ Ry(90), 50)
        lens.append(godot((a / 2 + 0.02, y, zl)))
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = sx * (a / 2 - 0.08), sy * (b_ / 2 - 0.06)
            md.add(boru((x, y, 0.02), (x, y, z0), 0.022, seg=8), mm, None, 40)
            md.add(boru((x, y, z0 - 0.12), (x, y, z0 - 0.08), 0.03, seg=6), mm, None, 40)
            md.add(prism(rect(0.12, 0.12), 0.0, 0.02), mm, Tr(x, y, 0), None)
    md.add(boru((-a / 2, 0.0, z0 + 0.08), (-a / 2 - 0.08, 0.0, z0 + 0.08), 0.02, seg=6), mo, None, None)
    BILGI["papi_lens"] = lens
    return md.finish()


# ------------------------------------------------------------------ tabelalar
def tabela(ad, metin, gen, renk_zemin, renk_yazi, cerceve=False, yazi_boy=0.40):
    md = Model(ad)
    mz = mat(ad[10:] + "_zemin", renk_zemin, rough=0.5)
    my = mat(ad[10:] + "_yazi", renk_yazi, rough=0.45)
    mk = mat("tabela_kasa", (0.12, 0.12, 0.13), rough=0.5, metal=0.3)
    mm = mat("metal", (0.55, 0.56, 0.58), rough=0.4, metal=1.0)
    h, d, z0 = 0.75, 0.16, 0.30
    zc = z0 + h / 2
    md.add(kutu(-d / 2, d / 2, -gen / 2, gen / 2, z0, z0 + h), mk, None, None)
    for s in (1, -1):
        md.add(kutu(s * d / 2 - 0.004 if s > 0 else -d / 2 - 0.004, s * d / 2 + 0.004 if s > 0 else -d / 2 + 0.004,
                    -gen / 2 + 0.03, gen / 2 - 0.03, z0 + 0.03, z0 + h - 0.03), mz, None, None)
        if cerceve:
            ic = rect(gen - 0.18, h - 0.18)
            dis = rect(gen - 0.10, h - 0.10)
            md.add(flat(dis, 0.0, [ic]), my, Tr(s * (d / 2 + 0.006), 0, zc) @ Rz(90 * s) @ Rx(90), None)
        b = yazi_bm(metin, yazi_boy, 2, kalin=0.010)
        md.add(b, my, Tr(s * (d / 2 + 0.007), 0, zc) @ Rz(90 * s) @ Rx(90), None)
    for y in (-gen / 2 + 0.2, gen / 2 - 0.2):
        md.add(lathe([(0.03, 0.0), (0.03, z0)], 6), mm, Tr(0, y, 0), 40)
        md.add(lathe([(0.04, 0.08), (0.04, 0.12)], 6), mm, Tr(0, y, 0), 40)
        md.add(prism(rect(0.14, 0.14), 0.0, 0.02), mm, Tr(0, y, 0), None)
    BILGI[ad] = {"boyut": [d, h, gen], "panel_alt_y": z0, "metin": metin}
    return md.finish()


# ------------------------------------------------------------------ çit
CIT = dict(boy=10.0, yuk=2.0, karo=0.12)


def cit_dizisi(n=128, w=0.035):
    """Örgü tel çit: 45°'lik baklava gözler (karoda iki göz), tel opak, gözler saydam (alfa MASK)"""
    t = (np.arange(n) + 0.5) / n
    U, V = np.meshgrid(t, t)

    def uzak(s_):
        f = s_ / 0.5
        return np.abs(f - np.round(f)) * 0.5 / math.sqrt(2.0)

    d = np.minimum(uzak(U + V), uzak(U - V))
    a = np.clip((w * 0.5 - d) / (1.0 / n) + 0.5, 0.0, 1.0)
    c = 0.55 + 0.25 * np.clip(1.0 - d / (w * 0.5), 0.0, 1.0)
    return np.stack([c, c, c * 1.02, a], axis=-1).astype(np.float32)


def make_cit():
    md = Model("havaalani_cit")
    mm = mat("cit_direk", (0.60, 0.61, 0.62), rough=0.4, metal=0.9)
    ma = mat("cit_ag", (1.0, 1.0, 1.0), rough=0.5, metal=0.6, two_sided=True)
    tex(ma, image("cit_ag", CIT_DOKU), "Base Color", alpha="MASK")
    L, H = CIT["boy"] / 2, CIT["yuk"]
    for x in (-L, 0.0):
        md.add(lathe([(0.0, 0.0), (0.032, 0.0), (0.032, H + 0.05), (0.036, H + 0.07), (0.0, H + 0.08)], 10), mm,
               Tr(x, 0, 0), 40)
        md.add(lathe([(0.12, -0.05), (0.12, 0.05), (0.0, 0.05)], 8), mm, Tr(x, 0, 0), None)
        md.add(boru((x, 0.0, H), (x, 0.42, H + 0.42), 0.02, seg=6), mm, None, 40)
    md.add(boru((-L, 0.0, H), (L, 0.0, H), 0.021, seg=8), mm, None, 50)
    md.add(boru((-L, 0.0, 0.08), (L, 0.0, 0.08), 0.004, seg=4), mm, None, None)
    for k in range(3):
        f = 0.35 + 0.3 * k
        md.add(boru((-L, 0.42 * f, H + 0.42 * f), (L, 0.42 * f, H + 0.42 * f), 0.003, seg=4), mm, None, None)
    b = new_bm()
    uvl = b.loops.layers.uv.active
    q = [b.verts.new(p) for p in ((-L, 0.0, 0.04), (L, 0.0, 0.04), (L, 0.0, H), (-L, 0.0, H))]
    f = b.faces.new(q)
    for lp in f.loops:
        lp[uvl].uv = (lp.vert.co.x / CIT["karo"], lp.vert.co.z / CIT["karo"])
    md.add(b, ma, None, None, lambda *_: None)
    return md.finish()


# ------------------------------------------------------------------ yakıt kamyonu
def make_yakit_kamyonu():
    md = Model("havaalani_yakit_kamyonu")
    M = dict(
        boya=mat("kamyon_boya", (0.62, 0.05, 0.04), rough=0.35, coat=0.5),
        tank=mat("tank", (0.82, 0.83, 0.82), rough=0.3, coat=0.4),
        cam=mat("cam", (0.03, 0.04, 0.05), rough=0.05, coat=1.0),
        lastik=mat("lastik", (0.025, 0.025, 0.027), rough=0.85),
        metal=mat("metal", (0.62, 0.63, 0.65), rough=0.35, metal=1.0),
        siyah=mat("koyu", (0.04, 0.04, 0.045), rough=0.6),
        far=mat("far", (0.95, 0.95, 0.9), rough=0.1, emit=(1.0, 0.98, 0.9), strength=1.0),
        stop=mat("stop", (0.7, 0.04, 0.03), rough=0.2, emit=(1.0, 0.05, 0.03), strength=1.0),
        yazi=mat("kamyon_yazi", (0.05, 0.12, 0.35), rough=0.5),
    )
    W = 2.30
    # şasi
    for s in (1, -1):
        md.add(kutu(-3.25, 3.0, s * 0.42 - 0.05, s * 0.42 + 0.05, 0.62, 0.86), M["siyah"], None, None)
    # kabin (motor üstü): yuvarlatılmış kutu, cam, kapı aralıkları, farlar, ızgara, tampon, aynalar
    md.add(rbox((1.75, W, 1.85), 0.12, 3), M["boya"], Tr(2.55, 0, 1.98), 35)
    md.add(kutu(3.38, 3.44, -0.95, 0.95, 1.95, 2.72), M["cam"], None, None)
    for s in (1, -1):
        md.add(kutu(2.05, 3.05, *sorted((s * (W / 2 - 0.03), s * (W / 2 + 0.004))), 2.0, 2.68), M["cam"], None, None)
        md.add(boru((3.30, s * 1.10, 2.55), (3.40, s * 1.38, 2.62), 0.02, seg=5), M["siyah"], None, None)
        md.add(rbox((0.06, 0.18, 0.32), 0.02, 1), M["siyah"], Tr(3.42, s * 1.42, 2.45), None)
        md.add(lathe([(0.0, 0.0), (0.10, 0.0), (0.10, 0.03), (0.0, 0.035)], 12), M["far"], Tr(3.43, s * 0.80, 1.28) @ Ry(90), 40)
        md.add(kutu(-3.38, -3.33, s * 0.95 - 0.12, s * 0.95 + 0.12, 0.95, 1.12), M["stop"], None, None)
    md.add(kutu(3.42, 3.46, -0.55, 0.55, 1.05, 1.55), M["siyah"], None, None)
    md.add(rbox((0.22, W + 0.06, 0.30), 0.04, 2), M["siyah"], Tr(3.47, 0, 0.88), 35)
    # basamaklar
    for s in (1, -1):
        md.add(kutu(2.15, 2.75, *sorted((s * (W / 2 - 0.05), s * (W / 2 + 0.07))), 0.55, 0.60), M["metal"], None, None)
    # tank: eliptik kesitli, uçları bombeli; üstte yürüme yolu, kapaklar, korkuluk; arkada merdiven
    tx0, tx1, ty, tz, tc = -3.10, 1.55, 1.12, 0.78, 1.95
    # kesit (N = z, B = −y düzleminde saat yönünün tersine: yüzler dışa bakar)
    prof = [(tz * math.cos(a), ty * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 29)[:-1]]
    md.add(sweep([(tx0 + 0.18, 0, tc), (tx1 - 0.18, 0, tc)], prof, caps=False, up=(0, 0, 1)), M["tank"], None, 40)
    for x, s in ((tx0 + 0.18, -1), (tx1 - 0.18, 1)):
        yol = [(x + s * 0.18 * math.sin(f * math.pi / 2), 0, tc) for f in np.linspace(0, 1, 4)]
        olc = [max(math.cos(f * math.pi / 2), 0.02) for f in np.linspace(0, 1, 4)]
        md.add(sweep(yol, prof, caps=True, up=(0, 0, 1), scales=olc), M["tank"], None, 40)
    md.add(kutu(tx0 + 0.3, tx1 - 0.3, -0.35, 0.35, tc + tz - 0.02, tc + tz + 0.03), M["metal"], None, None)
    for x in (-2.2, -0.8, 0.6):
        md.add(lathe([(0.0, 0.0), (0.26, 0.0), (0.26, 0.06), (0.0, 0.07)], 14), M["metal"], Tr(x, 0, tc + tz + 0.02), 40)

    def tank_y(z, pay):
        return ty * math.sqrt(max(1.0 - ((z - tc) / tz) ** 2, 0.0)) + pay

    for s in (1, -1):
        for x in np.linspace(tx0 + 0.4, tx1 - 0.4, 5):
            md.add(boru((x, s * 0.42, tc + tz + 0.03), (x, s * 0.42, tc + tz + 0.75), 0.016, seg=5), M["metal"], None, None)
        md.add(boru((tx0 + 0.4, s * 0.42, tc + tz + 0.75), (tx1 - 0.4, s * 0.42, tc + tz + 0.75), 0.016, seg=5), M["metal"], None, None)
        # kırmızı bant (tankın yanında, yüzeyi izler) ve yazı
        bb = new_bm()
        zs_ = np.linspace(tc - 0.30, tc - 0.20, 3)
        R_ = [[bb.verts.new((x, s * tank_y(z, 0.004), z)) for z in zs_] for x in np.linspace(tx0 + 0.2, tx1 - 0.2, 2)]
        for k in range(2):
            f = bb.faces.new((R_[0][k], R_[1][k], R_[1][k + 1], R_[0][k + 1]))
            f.normal_update()
            if f.normal.y * s < 0:
                f.normal_flip()
        md.add(bb, M["boya"], None, None)
        b = yazi_bm("AVGAS 100LL", 0.30, 2)
        for zc_ in np.arange(-0.16, 0.17, 0.04):
            bmesh.ops.bisect_plane(b, geom=list(b.verts) + list(b.edges) + list(b.faces), dist=1e-6,
                                   plane_co=(0.0, zc_, 0.0), plane_no=(0.0, 1.0, 0.0))
        for v in b.verts:
            u, w = v.co.x, v.co.y
            z = tc + 0.10 + w
            v.co = Vector((-0.78 - s * u, s * tank_y(z, 0.006), z))
        b.normal_update()
        for f in b.faces:
            if f.normal.y * s < 0:
                f.normal_flip()
        md.add(b, M["yazi"], None, None)
    for z in np.arange(0.95, tc + tz, 0.3):
        md.add(boru((tx0 - 0.25, -0.25, z), (tx0 - 0.25, 0.25, z), 0.015, seg=5), M["metal"], None, None)
    for y in (-0.25, 0.25):
        md.add(boru((tx0 - 0.25, y, 0.85), (tx0 - 0.25, y, tc + tz + 0.4), 0.02, seg=5), M["metal"], None, None)
    # arka dolap ve hortum makarası
    md.add(kutu(-3.35, -2.30, -1.12, 1.12, 0.62, 1.20), M["boya"], None, None)
    md.add(lathe([(0.0, -0.40), (0.38, -0.40), (0.38, -0.36), (0.30, -0.34), (0.30, 0.34), (0.38, 0.36), (0.38, 0.40), (0.0, 0.40)], 16),
           M["siyah"], Tr(-2.82, 0, 1.55) @ Rx(90), 40)
    # çamurluklar ve tekerlekler (önde tek, arkada çift)
    R, Wt = 0.48, 0.30
    for x, cift in ((2.55, False), (-1.75, True)):
        for s in (1, -1):
            ys = [s * (W / 2 - 0.22)] if not cift else [s * (W / 2 - 0.20), s * (W / 2 - 0.52)]
            for y in ys:
                prof_, Rr = lastik_profili(R, Wt, True)
                md.add(lathe(prof_, 20), M["lastik"], Tr(x, y, R) @ Rx(90), 45)
                md.add(lathe([(0.0, -0.12), (Rr * 1.02, -0.13), (Rr * 1.02, 0.13), (0.0, 0.12)], 12), M["metal"], Tr(x, y, R) @ Rx(90), 35)
            md.add(sweep([(x - 0.65, s * (W / 2 - 0.25), 0.70), (x - 0.45, s * (W / 2 - 0.25), 1.08), (x + 0.45, s * (W / 2 - 0.25), 1.08),
                          (x + 0.65, s * (W / 2 - 0.25), 0.70)], rect(0.04, 0.5 if not cift else 0.72), up=(0, 0, 1)),
                   M["siyah"] if cift else M["boya"], None, 30)
    return md.finish()


# ------------------------------------------------------------------ önizleme yardımcıları
def yukle(fname, gizle=True):
    once = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, fname))
    yeni = [o for o in bpy.data.objects if o not in once]
    o = next(o for o in yeni if o.type == "MESH")
    for x in yeni:
        if x is not o:
            bpy.data.objects.remove(x)
    o.location = (0, 0, 0)
    o.rotation_mode = "XYZ"
    o.rotation_euler = (0, 0, 0)
    if gizle:
        o.hide_render = True
        o.hide_viewport = True
    return o


def koy(src, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), parent=None, matris=None):
    c = bpy.data.objects.new(src.name + "_k", src.data)
    bpy.context.scene.collection.objects.link(c)
    if matris is not None:
        c.matrix_world = matris
    else:
        c.location, c.rotation_euler, c.scale = loc, rot, scale
    c.parent = parent
    return c


def zemin_malzemesi(ad, r0, r1, olcek=(60.0, 0.5), puruz=0.9):
    m = bpy.data.materials.new(ad)
    nt = m.node_tree
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*r0, 1.0)
    ramp.color_ramp.elements[1].color = (*r1, 1.0)
    karis = nt.nodes.new("ShaderNodeMath")
    karis.operation = "MULTIPLY_ADD"
    karis.inputs[1].default_value = 0.6
    ince = nt.nodes.new("ShaderNodeTexNoise")
    ince.inputs["Scale"].default_value = olcek[0]
    kaba = nt.nodes.new("ShaderNodeTexNoise")
    kaba.inputs["Scale"].default_value = olcek[1]
    nt.links.new(ince.outputs["Fac"], karis.inputs[0])
    nt.links.new(kaba.outputs["Fac"], karis.inputs[2])
    nt.links.new(karis.outputs[0], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf(m).inputs["Base Color"])
    bsdf(m).inputs["Roughness"].default_value = puruz
    return m


def duzlem(ad, x0, x1, y0, y1, z, m):
    me = bpy.data.meshes.new(ad)
    me.from_pydata([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [], [(0, 1, 2, 3)])
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(m)
    return o


def gok_ve_gunes(yukselti=38.0, yon=130.0, guc=4.5, gunes_rot=(0.0, 52.0, -150.0)):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("gok")
    sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    try:
        sky = w.node_tree.nodes.new("ShaderNodeTexSky")
        sky.sky_type = "MULTIPLE_SCATTERING"
        sky.sun_elevation = math.radians(yukselti)
        sky.sun_rotation = math.radians(yon)
        sky.sun_disc = False
        sky.aerosol_density = 2.0
        w.node_tree.links.new(sky.outputs["Color"], bg.inputs["Color"])
        bg.inputs["Strength"].default_value = 0.13
    except Exception as e:
        print("gökyüzü dokusu kullanılamadı:", e)
        bg.inputs["Color"].default_value = (0.45, 0.58, 0.78, 1.0)
        bg.inputs["Strength"].default_value = 0.6
    gl = bpy.data.lights.new("gunes", "SUN")
    gl.energy = guc
    gl.angle = math.radians(1.5)
    go = bpy.data.objects.new("gunes", gl)
    sc.collection.objects.link(go)
    go.rotation_euler = tuple(math.radians(a) for a in gunes_rot)


def kamera(konum, hedef, lens=35.0, orto=None):
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("kamera")
    cam.lens = lens
    cam.clip_start = 0.02
    cam.clip_end = 2000.0
    if orto:
        cam.type = "ORTHO"
        cam.ortho_scale = orto
    co = bpy.data.objects.new("kamera", cam)
    sc.collection.objects.link(co)
    co.location = Vector(konum)
    co.rotation_euler = (Vector(hedef) - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    return co


def ciz(yol, w=1600, h=900, ornek=64):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100
    sc.eevee.taa_render_samples = ornek
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = os.path.abspath(yol)
    os.makedirs(os.path.dirname(os.path.abspath(yol)), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print("ÇİZİLDİ:", os.path.abspath(yol))


def png_oku(yol):
    img = bpy.data.images.load(os.path.abspath(yol))
    a = np.array(img.pixels[:], np.float32).reshape(img.size[1], img.size[0], 4)
    bpy.data.images.remove(img)
    return a


def png_yaz(a, yol):
    h, w = a.shape[:2]
    img = bpy.data.images.new("birlesik", w, h, alpha=True)
    img.pixels.foreach_set(np.ascontiguousarray(a, np.float32).ravel())
    img.filepath_raw = os.path.abspath(yol)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def yerlestir(ana, ek, x, y, cerceve=3):
    """ek görüntüyü ana görüntüye (x, y: sol üst köşe, piksel) beyaz çerçeveyle yapıştırır"""
    H = ana.shape[0]
    h, w = ek.shape[:2]
    y0 = H - y - h
    ana[y0 - cerceve:y0 + h + cerceve, x - cerceve:x + w + cerceve, :3] = 0.95
    ana[y0:y0 + h, x:x + w] = ek


def ucak_kur(govde, parcalar, kok_konum=(0, 0, 0), yaw=0.0, sapma=None, pervane=None, pervane_aci=0.0):
    """Uçağı parçalarıyla sahneye kurar (Blender ekseni; orijin ağırlık merkezi). sapma: dosya → derece"""
    kok = bpy.data.objects.new("ucak", None)
    bpy.context.scene.collection.objects.link(kok)
    kok.location = kok_konum
    kok.rotation_euler = (0.0, 0.0, math.radians(yaw))
    koy(govde, parent=kok)
    for ad, o in parcalar.items():
        bil = BILGI[ad]
        aci = math.radians((sapma or {}).get(ad, 0.0))
        M = Matrix.Translation(bil["mentese"]) @ Matrix.Rotation(aci, 4, bil["eksen"])
        koy(o, parent=kok, matris=M)
    if pervane is not None:
        koy(pervane, parent=kok, matris=Matrix.Translation((PERVANE_X, 0.0, GOBEK_Z)) @ Rx(pervane_aci))
    return kok


def ucak_onizleme(yol):
    reset()
    g0, perv = yukle("ucak_lod0.glb"), yukle("ucak_pervane.glb")
    parca = {ad: yukle(ad + ".glb") for ad in ("ucak_kanatcik_sol", "ucak_kanatcik_sag", "ucak_irtifa_dumeni",
                                                "ucak_istikamet_dumeni")}
    apron = zemin_malzemesi("apron", (0.20, 0.20, 0.19), (0.34, 0.33, 0.31), (40.0, 0.3), 0.85)
    cim = zemin_malzemesi("cim", (0.030, 0.050, 0.020), (0.075, 0.105, 0.040), (90.0, 0.6), 0.95)
    duzlem("apron", -40, 40, -40, 40, 0.0, apron)
    duzlem("cim", -400, 400, -400, 400, -0.01, cim)
    sari = mat("cizgi", (0.85, 0.62, 0.05), rough=0.6)
    duzlem("taksi", -40, 40, -0.08, 0.08, 0.002, sari)
    h = -YER_Z
    gok_ve_gunes(38.0, 140.0, 4.5, (0.0, 50.0, -140.0))
    # 1) büyük 3/4 görünüş: izlenen uçak, kumanda yüzeyleri ve pervane yerinde
    ucak_kur(g0, parca, (0, 0, h), 0.0, pervane=perv, pervane_aci=35.0)
    kamera((7.6, 7.4, 2.25), (-0.6, -0.3, 0.75), 30.0)
    gecici = os.path.join(GECICI, "_ucak_ana.png")
    ciz(gecici)
    # 2) yandan (soldan) ortografik görünüş, kumanda yüzeyleri saptırılmış
    reset()
    g0, perv = yukle("ucak_lod0.glb"), yukle("ucak_pervane.glb")
    parca = {ad: yukle(ad + ".glb") for ad in ("ucak_kanatcik_sol", "ucak_kanatcik_sag", "ucak_irtifa_dumeni",
                                                "ucak_istikamet_dumeni")}
    duzlem("apron", -40, 40, -40, 40, 0.0, zemin_malzemesi("apron", (0.20, 0.20, 0.19), (0.34, 0.33, 0.31), (40.0, 0.3), 0.85))
    gok_ve_gunes(38.0, 140.0, 4.5, (0.0, 50.0, -140.0))
    ucak_kur(g0, parca, (0, 0, h), 0.0, {"ucak_irtifa_dumeni": -20.0, "ucak_istikamet_dumeni": 0.0,
                                         "ucak_kanatcik_sol": 15.0, "ucak_kanatcik_sag": 15.0},
             pervane=perv, pervane_aci=90.0)
    kamera((-1.6, 30.0, 1.25), (-1.6, 0.0, 1.25), orto=9.4)
    yan = os.path.join(GECICI, "_ucak_yan.png")
    ciz(yan, 760, 300, 32)
    # 3) kalabalık modeli (LOD1) yakından
    reset()
    g1 = yukle("ucak_lod1.glb")
    duzlem("apron", -40, 40, -40, 40, 0.0, zemin_malzemesi("apron", (0.20, 0.20, 0.19), (0.34, 0.33, 0.31), (40.0, 0.3), 0.85))
    duzlem("cim", -400, 400, -400, 400, -0.01, zemin_malzemesi("cim", (0.030, 0.050, 0.020), (0.075, 0.105, 0.040), (90.0, 0.6), 0.95))
    gok_ve_gunes(38.0, 140.0, 4.5, (0.0, 50.0, -140.0))
    ucak_kur(g1, {}, (0, 0, h), 0.0)
    kamera((-15.5, 12.5, 5.6), (-0.4, 0.0, 0.5), 40.0)
    l1 = os.path.join(GECICI, "_ucak_lod1.png")
    ciz(l1, 460, 300, 32)
    ana = png_oku(gecici)
    yerlestir(ana, png_oku(yan), 24, 900 - 300 - 24)
    yerlestir(ana, png_oku(l1), 1600 - 460 - 24, 900 - 300 - 24)
    png_yaz(ana, yol)
    for p in (gecici, yan, l1):
        os.remove(p)
    print("ÖNİZLEME:", os.path.abspath(yol))


def kokpit_onizleme(yol):
    reset()
    g0, perv = yukle("ucak_lod0.glb"), yukle("ucak_pervane.glb")
    parca = {ad: yukle(ad + ".glb") for ad in ("ucak_kanatcik_sol", "ucak_kanatcik_sag", "ucak_irtifa_dumeni",
                                                "ucak_istikamet_dumeni")}
    duzlem("apron", -60, 60, -60, 60, 0.0, zemin_malzemesi("apron", (0.20, 0.20, 0.19), (0.34, 0.33, 0.31), (40.0, 0.3), 0.85))
    duzlem("cim", -400, 400, -400, 400, -0.01, zemin_malzemesi("cim", (0.030, 0.050, 0.020), (0.075, 0.105, 0.040), (90.0, 0.6), 0.95))
    gok_ve_gunes(38.0, 140.0, 4.5, (0.0, 50.0, -140.0))
    h = -YER_Z
    ucak_kur(g0, parca, (0, 0, h), 0.0, pervane=perv, pervane_aci=20.0)
    g = Vector(GOZ) + Vector((0, 0, h))
    kamera(g, g + Vector((1.0, -0.12, -0.10)), 16.0)
    ciz(yol, 1200, 800, 32)


# ------------------------------------------------------------------ uçak bilgi dosyası
def _alan_ve_merkez(fonk, a, b, n=400):
    """fonk(t) → (veter, x_ceyrek, t) için alan ve alan merkezi (t ekseninde)"""
    ts = np.linspace(a, b, n + 1)
    A = xs = ts_ = 0.0
    for t0, t1 in zip(ts[:-1], ts[1:]):
        tm = 0.5 * (t0 + t1)
        c, xq = fonk(tm)
        A += c * (t1 - t0)
        xs += xq * c * (t1 - t0)
        ts_ += tm * c * (t1 - t0)
    return A, xs / A, ts_ / A


def ucak_bilgi_yaz():
    g = SINIR["ucak_lod0.glb"]
    tum = {"min": list(g["min"]), "max": list(g["max"])}
    pg = godot((PERVANE_X, 0.0, GOBEK_Z))
    for k in (1, 2):
        tum["min"][k] = round(min(tum["min"][k], pg[k] - PERVANE_R), 4)
        tum["max"][k] = round(max(tum["max"][k], pg[k] + PERVANE_R), 4)
    for ad in ("ucak_istikamet_dumeni", "ucak_irtifa_dumeni", "ucak_kanatcik_sol", "ucak_kanatcik_sag"):
        sb = SINIR.get(ad + ".glb")
        if sb:
            m = godot(BILGI[ad]["mentese"])
            for k in range(3):
                tum["min"][k] = round(min(tum["min"][k], sb["min"][k] + m[k]), 4)
                tum["max"][k] = round(max(tum["max"][k], sb["max"][k] + m[k]), 4)
    # kumanda yüzeyleri: menteşe, eksen ve işaret (firar kenarının pozitif dönmede gittiği yön)
    s_orta = sum(KANATCIK) / 2
    te_k = kanat_dunya(kanat_yerel(s_orta, 1.0, 0.0))
    cs, ce = yk_veter(1.0)
    te_id = yk_nokta(1.0, 1.0, 0.0, cs + ce, YK_MENTESE_X + cs)
    z_ist = 0.9
    te_ist = Vector((ist_mentese(z_ist) - ist_veter(z_ist), 0.0, z_ist))
    tanim = (("kanatcik_sol", te_k, (0, -1, 0), 20.0, "sol kanatçık: +1 (sağa yatış) firar kenarını AŞAĞI indirir"),
             ("kanatcik_sag", AYNA_Y @ te_k, (0, 1, 0), 20.0, "sağ kanatçık: +1 (sağa yatış) firar kenarını YUKARI kaldırır"),
             ("irtifa_dumeni", te_id, (0, 1, 0), 25.0, "irtifa dümeni (iki yarı tek parça): +1 (burun yukarı) firar kenarını YUKARI kaldırır"),
             ("istikamet_dumeni", te_ist, (0, 0, 1), 25.0, "istikamet dümeni: +1 (burun sağa) firar kenarını SAĞA (Godot +Z) götürür"))
    yuzey = {}
    for ad, te, istenen, azami, acik in tanim:
        bil = BILGI["ucak_" + ad]
        m = Vector(godot(bil["mentese"]))
        e = Vector(godot_yon(bil["eksen"]))
        r = Vector(godot(te)) - m
        isaret = 1 if e.cross(r).dot(Vector(istenen)) > 0 else -1
        yuzey[ad] = {
            "dosya": "ucak_%s.glb" % ad,
            "aciklama": acik,
            "mentese_merkezi": godot(bil["mentese"]),
            "mentese_ekseni": godot_yon(bil["eksen"]),
            "mentese_uclari": [godot(u) for u in bil["uclar"]],
            "pozitif_komut_isareti": isaret,
            "azami_sapma_derece": azami,
            "ucgen": UCGEN.get("ucak_%s.glb" % ad),
        }
    # alanlar (planda) ve alan merkezleri: fizikle karşılaştırma için
    A_k, xq_k, _ = _alan_ve_merkez(lambda s: (kanat_veter(s), KANAT_HK_X - 0.25 * kanat_veter(s)), 0.0, KANAT_UC)
    A_y, xq_y, y_y = _alan_ve_merkez(lambda y: (sum(yk_veter(y)), YK_MENTESE_X + yk_veter(y)[0] - 0.25 * sum(yk_veter(y))),
                                     0.0, YK_YARI)
    z0 = IST_MENTESE[0][1]

    def dk(z):
        te = ist_mentese(z) - ist_veter(z)
        hk = dk_hk(z) if z >= DK_KOK_Z else ist_mentese(z) + 0.02
        return hk - te, hk - 0.25 * (hk - te)
    A_d, xq_d, z_d = _alan_ve_merkez(dk, z0, DK_UST_Z)
    A_ist = sum(ist_veter(z) for z in np.linspace(z0, DK_UST_Z, 201)) / 201 * (DK_UST_Z - z0)
    uc = kanat_dunya(kanat_yerel(KANAT_UC, 0.25, 0.0))
    x, y, R, W = ANA_TEKER
    bilgi = {
        "aciklama": "Godot koordinatı: ön +X, yukarı +Y, sağ +Z; metre. Orijin ağırlık merkezi (fizikteki gövde "
                    "ekseninin orijini). Üretici: tools/blender/ucak_varliklari.py",
        "kutle_kg": 900.0,
        "kanat_acikligi": round(tum["max"][2] - tum["min"][2], 3),
        "boy": round(tum["max"][0] - tum["min"][0], 3),
        "yukseklik": round(tum["max"][1] - YER_Z, 3),
        "sinir_kutusu": tum,
        "govde_sinir_kutusu": g,
        "yerde_orijin_yuksekligi": -YER_Z,
        "lastik_temas_noktalari": {"burun": godot((BURUN_TEKER[0], 0.0, YER_Z)),
                                   "sol_ana": godot((x, y, YER_Z)), "sag_ana": godot((x, -y, YER_Z))},
        "lastik_temas_fizik": {"burun": godot((1.4, 0.0, -1.05)), "sol_ana": godot((-0.35, 1.25, -1.05)),
                               "sag_ana": godot((-0.35, -1.25, -1.05)),
                               "not": "fizikteki yay boştaki temas noktaları; yerde yaylar ≈ 5 cm sıkışır, modelde "
                                      "lastik altı y = -1,00"},
        "teker_yaricap": {"burun": BURUN_TEKER[2], "ana": ANA_TEKER[2]},
        "teker_merkezleri": {"burun": godot((BURUN_TEKER[0], 0.0, YER_Z + BURUN_TEKER[2])),
                             "sol_ana": godot((x, y, YER_Z + R)), "sag_ana": godot((x, -y, YER_Z + R))},
        "kuyruk_pabucu": godot(KUYRUK_PABUC),
        "burun_sert_noktasi": godot(BURUN_SERT),
        "kanat_ucu_model": [godot((uc.x, uc.y, uc.z)), godot((uc.x, -uc.y, uc.z))],
        "kanat_ucu_fizik": [godot((0.2, 5.5, 0.8)), godot((0.2, -5.5, 0.8))],
        "kanat": {"aciklik": 2 * KANAT_UC, "alan_m2": round(2 * A_k, 3), "veter_kok": VETER_KOK, "veter_uc": VETER_UC,
                  "hucum_kenari_x": KANAT_HK_X, "ceyrek_veter_alan_merkezi_x": round(xq_k, 3),
                  "kok_ceyrek_veter_y": KANAT_Z, "dihedral_derece": DIHEDRAL, "takilma_derece": TAKILMA,
                  "profil": "NACA 2412", "flap": "sabit (kapalı), gövde ortasından %.2f–%.2f m açıklıkta" % FLAP},
        "yatay_kuyruk": {"alan_m2": round(2 * A_y, 3), "aciklik": 2 * YK_YARI,
                         "ceyrek_veter_alan_merkezi": godot((xq_y, 0.0, YK_Z)), "profil": "NACA 0009",
                         "irtifa_dumeni_payi": round(_alan_ve_merkez(lambda y: (yk_veter(y)[1], 0.0), ID_KOK_Y, YK_YARI)[0] / A_y, 3)},
        "dikey_kuyruk": {"alan_m2": round(A_d, 3), "ceyrek_veter_alan_merkezi": godot((xq_d, 0.0, z_d)),
                         "istikamet_dumeni_payi": round(A_ist / A_d, 3), "profil": "NACA 0009"},
        "pervane": {"dosya": "ucak_pervane.glb", "disk_dosyasi": "ucak_pervane_disk.glb",
                    "gobek_merkezi": godot((PERVANE_X, 0.0, GOBEK_Z)), "yaricap": PERVANE_R, "kanat_sayisi": 2,
                    "hatve_m": PERVANE_HATVE, "eksen": [1.0, 0.0, 0.0],
                    "donus": "kokpitten (arkadan) bakınca saat yönünde: Godot'da +X çevresinde pozitif, "
                             "rotate_object_local(Vector3.RIGHT, +hiz * dt). Dosyaların orijini göbek merkezi.",
                    "yerde_kanat_ucu_payi": round(GOBEK_Z - PERVANE_R - YER_Z, 3),
                    "konik": "pervane konisi (spinner) ucak_lod0.glb içinde, dönmeyen yüzey ('serit' malzemesi); "
                             "uç x = %.2f" % KONIK[1]},
        "kumanda_yuzeyleri": yuzey,
        "kumanda_kullanimi": "Parçayı uçağın düğümüne çocuk olarak 'mentese_merkezi' konumuna koyun; dosyanın "
                             "orijini menteşe çizgisinin ortası, eksenleri uçağınkiyle aynı. Açı = "
                             "pozitif_komut_isareti × komut (−1…1) × azami_sapma_derece; parca.transform.basis = "
                             "Basis(mentese_ekseni, deg_to_rad(açı)). Fizik komutları: irtifa +1 burun yukarı, "
                             "kanatçık +1 sağa yatış, istikamet +1 burun sağa.",
        "fenerler": {"sol_kirmizi": godot(BILGI["fener_sol"]),
                     "sag_yesil": godot((BILGI["fener_sol"][0], -BILGI["fener_sol"][1], BILGI["fener_sol"][2])),
                     "kuyruk_beyaz": godot(BILGI["fener_beyaz"]), "beacon_kirmizi": godot(BILGI["beacon"]),
                     "inis_feneri": godot(BILGI["inis_feneri"]), "inis_feneri_yonu": godot_yon((1.0, 0.0, -0.06)),
                     "not": "malzemeler fener_sol, fener_sag, fener_beyaz, beacon, inis_feneri ışıyan (emission); "
                            "beacon'ı ve iniş fenerini oyun açıp kapatabilir"},
        "kokpit_gozu": {"konum": godot(GOZ), "bakis": godot_yon((1.0, 0.0, -0.06)), "onerilen_fov": 70,
                        "not": "sol koltuk, pilotun gözü: pilot figürünün başının içinde, yüzün ≈ 3 cm gerisinde (baş tek "
                                "yüzlü olduğundan içeriden görünmez); mikrofon kolu görünmesin diye yakın kırpma 0,05 m "
                                "önerilir ya da bu kamerada pilot gizlenebilir"},
        "takip_kamerasi": {"konum": godot((-13.0, 0.0, 2.6)), "bakis_noktasi": godot((1.0, 0.0, 0.4)), "fov": 55,
                           "not": "uçağa göre; yumuşak izleme için konumu birkaç karede yaklaştırın"},
        "kanat_dikmesi": [godot(p) for p in BILGI["dikme"]],
        "ucgen": {k: v for k, v in UCGEN.items() if k.startswith("ucak")},
        "malzemeler": {k[:-4]: v for k, v in MALZ.items() if k.startswith("ucak")},
        "malzeme_notlari": {
            "govde": "beyaz boya (kanat, kuyruk, kaportalar, dikmeler de)",
            "serit": "gövde yanındaki iki şerit, dikey kuyruk bantları, kuyruk kodu yazısı (TC-NNS, uydurma) ve "
                     "pervane konisi; oyun her uçak için yeniden boyar",
            "cam": "LOD0'da yarı saydam (alfa BLEND, içerisi görünür); LOD1'de opak koyu cam",
            "ic": "kabin içi ve pilot: 512 piksellik renk atlası (+ ışıma atlası: kadran çizgileri ve telsiz "
                  "ekranları hafifçe ışır); kaporta hava girişlerinin koyu içi de bu malzemede",
            "lastik": "lastikler, kapı ve kaporta aralık çizgileri, antenler",
            "metal": "jantlar, burun dikmesi, egzoz, yakıt kapakları, pitot, bağlama halkaları",
            "pervane": "pervane kanatları (uçta açık bant dokusu)",
            "pervane_disk": "dönen pervane diski (alfa BLEND, iki yüzlü)",
        },
    }
    with open(os.path.join(OUT, "ucak_bilgi.json"), "w") as f:
        json.dump(bilgi, f, ensure_ascii=False, indent=2)
    print("UÇAK BİLGİSİ yazıldı; kanat alanı %.2f, yatay kuyruk %.2f, dikey kuyruk %.2f m²" % (2 * A_k, 2 * A_y, A_d))



# ------------------------------------------------------------------ havaalanı bilgi dosyası ve önizleme
def alan_bilgi_yaz():
    def ogeler(dosya, **ek):
        d = {"dosya": dosya, "sinir_kutusu": SINIR[dosya], "ucgen": UCGEN[dosya], "malzemeler": MALZ[dosya]}
        sb = SINIR[dosya]
        d["boyut"] = [round(sb["max"][k] - sb["min"][k], 3) for k in range(3)]
        d.update(ek)
        return d

    W2, kw = HG_W / 2, HG_KAPI[0] / 2
    bilgi = {
        "aciklama": "Godot koordinatı: +X ileri (ön), +Y yukarı, +Z sağ; metre. Orijin ayak izinin ortasında, zeminde "
                    "(y = 0); yalnızca rüzgâr tulumlarının orijini direğin tepesindeki dönme ekseni. Üretici: "
                    "tools/blender/ucak_varliklari.py",
        "hangar": ogeler("havaalani_hangar.glb",
                         on_yon=[1.0, 0.0, 0.0],
                         govde=[HG_D, HG_H, HG_W],
                         sacak_yuksekligi=HG_SACAK,
                         kapi_acikligi={"genislik": HG_KAPI[0], "yukseklik": HG_KAPI[1],
                                        "on_yuz_x": HG_D / 2, "z_araligi": [-kw, kw],
                                        "acik_kisim_z": [-HG_KANAT[-1][1], HG_KANAT[-1][1]],
                                        "not": "üç raylı altı sürgülü kanat, ortada %.1f m açık; içerisi karanlık "
                                               "(ic_karanlik), tavanda altı ışıyan lamba (lamba)" % (2 * HG_KANAT[-1][1])},
                         servis_kapisi=godot((5.1, W2, 0.0)),
                         ofis_eki={"min": godot((-3.0, -W2, 0.0)), "max": godot((6.0, -W2 - 4.0, 3.5))},
                         notlar="duvar ve çatı oluklu sac (normal haritası, oluk adımı %.2f m); kemerli çatı" % OLUK),
        "kule": ogeler("havaalani_kule.glb",
                       yukseklik=round(BILGI["kule"]["yukseklik"], 2),
                       kabin_zemin_y=BILGI["kule"]["kabin_zemin_y"], kabin_ust_y=BILGI["kule"]["kabin_ust_y"],
                       doner_isik_merkezi=BILGI["kule"]["isik_merkezi"],
                       notlar="kabin camı 'kule_cam' yarı saydam (içinde konsol ve tavan); 'isik_doner' çatıdaki "
                              "döner işaret feneri (yeşil–beyaz; oyun döndürüp yakıp söndürebilir)"),
        "ruzgar_tulumu": {
            "direk": ogeler("havaalani_ruzgar_direk.glb"),
            "dolu": ogeler("havaalani_ruzgar_tulumu_dolu.glb"),
            "bos": ogeler("havaalani_ruzgar_tulumu_bos.glb"),
            "pivot_yuksekligi": TULUM["pivot"],
            "pivot_konumu_direkte": [0.0, TULUM["pivot"], 0.0],
            "tulum_boyu": TULUM["boy"],
            "agiz_merkezi": [TULUM["halka_x"], 0.0, 0.0],
            "agiz_capi": 2 * TULUM["halka_r"],
            "kullanim": "tulum dosyasını direğin pivot noktasına koyun, Y ekseni çevresinde rüzgârın ESTİĞİ yöne "
                        "(rüzgâr vektörünün yatay yönüne) çevirin: tulum yerelde +X'e uzanır. Dönen kovan, kollar "
                        "ve ağız çemberi tulum dosyalarındadır; direkteki yatak simetriktir. Rüzgâr zayıfsa 'bos' "
                        "(sarkık), güçlüyse 'dolu' (yatay); ara durumlar için iki dosya arasında geçiş yapılabilir.",
        },
        "pist_lambasi": ogeler("havaalani_pist_lambasi.glb", isik_merkezi=godot((0.0, 0.0, 0.33)),
                               notlar="'isik' ışıyan cam kubbe; oyun beyaz/yeşil/kırmızı boyar"),
        "papi": ogeler("havaalani_papi.glb", lens_konumlari=BILGI["papi_lens"], lens_yaricap=PAPI["lens_r"],
                       bakis_yonu=[1.0, 0.0, 0.0], notlar="'papi_lens' ışıyan; oyun kırmızı/beyaz yapar"),
        "tabela_pist": ogeler("havaalani_tabela_pist.glb", panel=BILGI["havaalani_tabela_pist"],
                              notlar="kırmızı zemin, beyaz 09-27 yazısı; iki yüzde de yazı (±X)"),
        "tabela_yol": ogeler("havaalani_tabela_yol.glb", panel=BILGI["havaalani_tabela_yol"],
                             notlar="konum tabelası: siyah zemin, sarı A harfi ve sarı çerçeve; iki yüzde de (±X)"),
        "cit": ogeler("havaalani_cit.glb", boy=CIT["boy"], yukseklik=CIT["yuk"], dikenli_tel_ust_y=round(CIT["yuk"] + 0.42, 2),
                      direk_x=[-CIT["boy"] / 2, 0.0], doku_tekrari_m=CIT["karo"],
                      notlar="X boyunca; parçalar 10 m aralıkla dizilir (direkler −5 ve 0'da, +5'teki direk bir sonraki "
                             "parçanındır; dizinin son ucuna ayrıca direk gerekirse parçanın −5 direği kullanılabilir). "
                             "Örgü tel 'cit_ag' alfa MASK (eşik 0,5), iki yüzlü; dikenli tel kolları −Z (Godot) "
                             "yönüne eğiktir: bu yan dış taraf kabul edilmiştir"),
        "yakit_kamyonu": ogeler("havaalani_yakit_kamyonu.glb", on_yon=[1.0, 0.0, 0.0],
                                notlar="AVGAS 100LL dolum kamyonu; 'far' ve 'stop' ışıyan (güç 1)"),
        "ucgen": {k: v for k, v in UCGEN.items() if k.startswith("havaalani")},
    }
    with open(os.path.join(OUT, "havaalani_bilgi.json"), "w") as f:
        json.dump(bilgi, f, ensure_ascii=False, indent=2)
    print("HAVAALANI BİLGİSİ yazıldı")


def alan_sahnesi(ucak=True):
    o = {ad: yukle(ad + ".glb") for ad in ("havaalani_hangar", "havaalani_kule", "havaalani_ruzgar_direk",
                                            "havaalani_ruzgar_tulumu_dolu", "havaalani_ruzgar_tulumu_bos",
                                            "havaalani_pist_lambasi", "havaalani_papi", "havaalani_tabela_pist",
                                            "havaalani_tabela_yol", "havaalani_cit", "havaalani_yakit_kamyonu")}
    apron = zemin_malzemesi("apron", (0.30, 0.30, 0.29), (0.45, 0.45, 0.43), (30.0, 0.2), 0.85)
    asfalt = zemin_malzemesi("asfalt", (0.05, 0.05, 0.055), (0.11, 0.11, 0.115), (60.0, 0.3), 0.9)
    cim = zemin_malzemesi("cim", (0.030, 0.050, 0.020), (0.075, 0.105, 0.040), (90.0, 0.6), 0.95)
    duzlem("cim", -600, 600, -600, 600, -0.02, cim)
    duzlem("apron", 12.0, 64.0, -48.0, 40.0, 0.0, apron)
    duzlem("pist", 82.0, 112.0, -400.0, 400.0, 0.0, asfalt)
    beyaz = mat("pist_cizgi", (0.85, 0.85, 0.82), rough=0.6)
    for y in np.arange(-400, 400, 30):
        duzlem("orta", 96.6, 97.4, y, y + 18, 0.004, beyaz)
    duzlem("kenar1", 82.3, 82.9, -400, 400, 0.004, beyaz)
    sari = mat("taksi_cizgi", (0.85, 0.62, 0.05), rough=0.6)
    duzlem("taksi", 64.0, 82.0, -0.12, 0.12, 0.004, sari)
    duzlem("taksi_yol", 64.0, 82.0, -9.0, 9.0, 0.0, asfalt)
    for k in range(4):
        duzlem("bekleme%d" % k, 77.6 + 0.45 * k, 77.75 + 0.45 * k, -9.0, 9.0, 0.005, sari)
    koy(o["havaalani_hangar"])
    koy(o["havaalani_kule"], (2.0, -36.0, 0.0), (0, 0, math.radians(20)))
    koy(o["havaalani_yakit_kamyonu"], (30.0, -16.0, 0.0), (0, 0, math.radians(150)))
    for x in np.arange(64.0, 82.0, 6.0):
        for y in (-9.4, 9.4):
            koy(o["havaalani_pist_lambasi"], (x, y, 0.0))
    for y in np.arange(-80.0, 60.0, 30.0):
        koy(o["havaalani_pist_lambasi"], (81.4, y, 0.0))
    for k in range(4):
        koy(o["havaalani_papi"], (66.0 - 9.0 * k, -40.0, 0.0), (0, 0, math.radians(-90)))
    koy(o["havaalani_tabela_pist"], (77.0, -11.8, 0.0))
    koy(o["havaalani_tabela_yol"], (66.0, 11.8, 0.0))
    H = TULUM["pivot"]
    koy(o["havaalani_ruzgar_direk"], (60.0, 30.0, 0.0))
    koy(o["havaalani_ruzgar_tulumu_dolu"], (60.0, 30.0, H), (0, 0, math.radians(200)))
    koy(o["havaalani_ruzgar_direk"], (20.0, -34.0, 0.0))
    koy(o["havaalani_ruzgar_tulumu_bos"], (20.0, -34.0, H), (0, 0, math.radians(120)))
    for k in range(9):
        koy(o["havaalani_cit"], (-15.0 + 10.0 * k, 46.0, 0.0))
    if ucak and os.path.exists(os.path.join(OUT, "ucak_lod0.glb")):
        g0 = yukle("ucak_lod0.glb")
        kok = bpy.data.objects.new("ucak", None)
        bpy.context.scene.collection.objects.link(kok)
        kok.location = (38.0, 10.0, -YER_Z)
        kok.rotation_euler = (0, 0, math.radians(215))
        koy(g0, parent=kok)
        if os.path.exists(os.path.join(OUT, "ucak_pervane.glb")):
            koy(yukle("ucak_pervane.glb"), parent=kok, matris=Matrix.Translation((PERVANE_X, 0, GOBEK_Z)) @ Rx(30))
    return o


def katalog(yerlesim, kam, hedef, lens, yol, w=500, h=300):
    """Küçük eşyaların yakın planı: beton zemin, gökyüzü; yerlesim: [(dosya, konum, yaw)]"""
    reset()
    duzlem("apron", -60, 60, -60, 60, 0.0, zemin_malzemesi("apron", (0.30, 0.30, 0.29), (0.45, 0.45, 0.43), (30.0, 0.2), 0.85))
    duzlem("cim", -600, 600, -600, 600, -0.02, zemin_malzemesi("cim", (0.030, 0.050, 0.020), (0.075, 0.105, 0.040), (90.0, 0.6), 0.95))
    yuklu = {}
    for dosya, konum, yaw in yerlesim:
        if dosya not in yuklu:
            yuklu[dosya] = yukle(dosya)
        koy(yuklu[dosya], konum, (0, 0, math.radians(yaw)))
    gok_ve_gunes(32.0, 210.0, 4.5, (0.0, 56.0, 150.0))
    kamera(kam, hedef, lens)
    ciz(yol, w, h, 32)


def alan_onizleme(yol):
    d = GECICI
    reset()
    alan_sahnesi()
    gok_ve_gunes(32.0, 210.0, 4.5, (0.0, 56.0, 150.0))
    kamera((92.0, -66.0, 25.0), (24.0, -4.0, 1.0), 30.0)
    ana_y = os.path.join(d, "_alan_ana.png")
    ciz(ana_y)
    H = TULUM["pivot"]
    ekler = [os.path.join(d, "_alan_%d.png" % k) for k in range(3)]
    katalog([("havaalani_pist_lambasi.glb", (1.7, -1.25, 0.0), 0), ("havaalani_papi.glb", (0.0, -0.55, 0.0), 0),
             ("havaalani_tabela_pist.glb", (0.0, 1.3, 0.0), 0), ("havaalani_tabela_yol.glb", (0.0, 3.1, 0.0), 0)],
            (5.0, -1.15, 1.3), (0.2, 0.95, 0.5), 24.0, ekler[0])
    katalog([("havaalani_ruzgar_direk.glb", (0.0, -2.6, 0.0), 0),
             ("havaalani_ruzgar_tulumu_dolu.glb", (0.0, -2.6, H), 58),
             ("havaalani_ruzgar_direk.glb", (0.0, 3.0, 0.0), 0),
             ("havaalani_ruzgar_tulumu_bos.glb", (0.0, 3.0, H), 30),
             ("havaalani_cit.glb", (-6.0, 0.0, 0.0), 0), ("havaalani_cit.glb", (-6.0, 10.0, 0.0), 0)],
            (12.5, -0.6, 4.4), (0.0, 0.5, 4.2), 30.0, ekler[1])
    katalog([("havaalani_hangar.glb", (0.0, 0.0, 0.0), 0), ("havaalani_yakit_kamyonu.glb", (21.0, -8.5, 0.0), 160)],
            (34.0, -19.0, 4.2), (14.0, 0.0, 3.2), 28.0, ekler[2])
    ana = png_oku(ana_y)
    for k, p in enumerate(ekler):
        yerlestir(ana, png_oku(p), 24 + k * 524, 900 - 300 - 24)
    png_yaz(ana, yol)
    for p in ekler + [ana_y]:
        os.remove(p)
    print("ÖNİZLEME:", os.path.abspath(yol))

# ================================================================== üretim
IC_RENK, IC_ISIK = ic_atlasi()
PERVANE_DOKU = pervane_dizisi()
DISK = disk_dizisi()
OLUK_NORMAL = oluk_normal()
BETON = beton_dizisi()
TULUM_DOKU = tulum_dizisi()
CIT_DOKU = cit_dizisi()

if SADECE in (None, "ucak"):
    for fname, builder in (("ucak_lod0.glb", lambda: make_ucak(0)), ("ucak_lod1.glb", lambda: make_ucak(1)),
                           ("ucak_pervane.glb", make_pervane), ("ucak_pervane_disk.glb", make_disk),
                           ("ucak_kanatcik_sol.glb", lambda: make_kanatcik(True)),
                           ("ucak_kanatcik_sag.glb", lambda: make_kanatcik(False)),
                           ("ucak_irtifa_dumeni.glb", make_irtifa), ("ucak_istikamet_dumeni.glb", make_istikamet)):
        reset()
        export(builder(), fname)
    if "ucak_bilgi_yaz" in globals():
        ucak_bilgi_yaz()
    if ONIZLEME_UCAK and ONIZLEME_UCAK != "-":
        ucak_onizleme(ONIZLEME_UCAK)
    if "kokpit" in BAYRAK:
        kokpit_onizleme(BAYRAK["kokpit"])

if SADECE in (None, "havaalani"):
    for fname, builder in (("havaalani_hangar.glb", make_hangar), ("havaalani_kule.glb", make_kule),
                           ("havaalani_ruzgar_direk.glb", make_ruzgar_direk),
                           ("havaalani_ruzgar_tulumu_dolu.glb", lambda: make_tulum(True)),
                           ("havaalani_ruzgar_tulumu_bos.glb", lambda: make_tulum(False)),
                           ("havaalani_pist_lambasi.glb", make_pist_lambasi), ("havaalani_papi.glb", make_papi),
                           ("havaalani_tabela_pist.glb",
                            lambda: tabela("havaalani_tabela_pist", "09-27", 1.9, (0.62, 0.03, 0.03), (0.92, 0.92, 0.90), yazi_boy=0.46)),
                           ("havaalani_tabela_yol.glb",
                            lambda: tabela("havaalani_tabela_yol", "A", 0.95, (0.03, 0.03, 0.03), (0.92, 0.70, 0.05),
                                           cerceve=True, yazi_boy=0.46)),
                           ("havaalani_cit.glb", make_cit), ("havaalani_yakit_kamyonu.glb", make_yakit_kamyonu)):
        reset()
        export(builder(), fname, tangents=fname == "havaalani_hangar.glb")
    alan_bilgi_yaz()
    if ONIZLEME_ALAN and ONIZLEME_ALAN != "-":
        alan_onizleme(ONIZLEME_ALAN)
print("MODELLER HAZIR:", OUT)
