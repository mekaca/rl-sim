# NN-SIM · Uçuş akademisi 3D modelleri: yarış drone'u, yarış kapıları ve parkur eşyaları
# (Blender 5.x; her şey bu betikte üretilir, internetten hiçbir şey indirilmez)
#
# Üretilenler (glTF ikili, metre, +Y yukarı; hepsi shell/assets/modeller/ içine):
#   drone_lod0.glb         izlenen drone, pervanesiz gövde (≤ 15 000 üçgen): 7 inçlik "X" şase, karbon
#                          plakalar ve kollar (512 piksellik karbon örgü dokusu ve normal haritası betikte
#                          üretilir, dosyaya gömülür), dört fırçasız motor (çan, pencereli kapak, bakır
#                          sargılar, mil, somun), uçuş kontrol + ESC yığını, görüntü verici, ön kafeste 25°
#                          yukarı bakan FPV kamera, TPU yuvada aksiyon kamerası, üstte kayışlı LiPo batarya,
#                          arkada antenler, kolların altında LED şeritler, kol uçlarında TPU tampon ve ayaklar
#   drone_lod1.glb         kalabalık drone'u, pervanesiz (≤ 1 200 üçgen), aynı malzeme adları
#   pervane_lod0.glb       tek pervane: 7 inç (0,178 m), 4 inç hatve, üç kanat; üstten bakınca saat yönünde
#                          (CW) dönerken itki verir; göbek merkezi orijinde, dönme ekseni +Y (≤ 1 200 üçgen)
#   pervane_lod1.glb       aynısı, ≤ 120 üçgen
#   pervane_ters_lod0.glb, pervane_ters_lod1.glb   aynalanmış pervane: saat yönünün tersine (CCW) döner
#   pervane_disk.glb       hızlı dönen pervanenin bulanık diski: aynı çap, göbek dahil, yarı saydam (alfa
#                          BLEND), göbek merkezinde y = 0 düzleminde
#   drone_bilgi.json       pervane göbeği merkezleri ve dönüş yönleri, pervane yarıçapı, FPV kamera, sınır
#                          kutusu, kütle merkezi tablosu, üçgen sayıları
#   kapi_cerceve_lod0.glb  kare yarış kapısı (≤ 6 000 üçgen): iç açıklık tam 2,0 × 2,0 m (X–Y düzleminde),
#                          uçuş yönü ±Z, açıklığın ortası orijinde; 0,12 m genişliğinde yumuşak köşeli
#                          dolgulu profil, iç kenarda ve ön/arka yüzlerin iç kenarında LED şerit, ön ve arka
#                          yüzlerde baskı bandı (düz, logosuz), dış köşelerde bağlantı blokları
#   kapi_cerceve_lod1.glb  aynısı, ≤ 500 üçgen
#   kapi_ayak.glb          kapı ayağı: taban plakası y = 0'da, boru y = 1'e kadar; oyun Y'de ölçekler
#   kalkis_pisti.glb       2,2 × 2,2 m kalkış/iniş pisti: kauçuk mat (üst yüzü y = 0,03), beyaz H ve
#                          çember, köşelerde LED
#   ag_parcasi.glb         6 m'lik güvenlik ağı parçası: X boyunca, ortası orijinde, x = ±3'te iki direk,
#                          3 m yükseklik, alfa MASK dokulu ağ
#   bayrak.glb             2,8 m'lik parkur bayrağı (tüy bayrak), çapraz ayaklı
#   kapi_bilgi.json        kapı açıklığı, profil ölçüleri, ayak yerleri, pist/ağ/bayrak ölçüleri, üçgenler
#
# Eksenler: Blender'da ön +X, sol +Y, yukarı +Z. glTF'e +Y yukarı aktarılır; oyunda (Godot) ön +X, yukarı
# +Y, sağ +Z olur (Blender'daki −Y). Drone'un orijini kütle merkezidir: 0,8 kg'lık kaba bileşen
# tablosundan (KUTLE) hesaplanır, batarya ileri-geri dengeyi tutturacak yere konur. Kapının orijini
# açıklığın ortası; ayak, pist, ağ ve bayrağın orijini tabanın ortası.
#
# Her model tek bir nesnede birleştirilir; yüzeyler malzeme adlarıyla ayrılır, oyun bunları adla bulup
# boyar ya da değiştirir:
#   drone   "karbon", "motor", "batarya", "kayis", "kamera", "lens", "anten", "led" (ışıyan, beyaz, güç 3;
#           rengini oyun verir), "renk" (takım/oyuncu rengi alan TPU parçalar: motor tamponları ve ayakları,
#           aksiyon kamerası yuvası, ön tampon, anten yuvası); yalnızca izlenen drone'da ayrıca "bakir",
#           "metal", "pcb", "plastik", "konnektor"
#   pervane "pervane" (iki yüzlü), disk "pervane_disk" (iki yüzlü, alfa BLEND)
#   kapı    "kapi" (dolgu), "bant" (baskı bandı), "led_kapi" (ışıyan); ayak "ayak", "taban"
#   pist    "pist", "isaret", "led"; ağ "ag" (iki yüzlü, alfa MASK), "direk", "halat";
#   bayrak  "bayrak" (iki yüzlü, boyanabilir), "direk", "taban"
#
# Çalıştırma (ikinci argüman isteğe bağlı: Eevee önizleme görüntüsü, 1600 × 900):
#   nice -n 10 /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/drone_varliklari.py -- shell/assets/modeller reports/ekran/drone_onizleme.png

import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, geometry

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else "/tmp/nnsim_modeller"
ONIZLEME = ARGS[1] if len(ARGS) > 1 else None
os.makedirs(OUT, exist_ok=True)

UCGEN = {}      # dosya → üçgen sayısı
SINIR = {}      # dosya → Godot koordinatında sınır kutusu
BILGI = {}      # drone ölçüleri (önizleme ve bilgi dosyası için)
SINIR_UCGEN = {"drone_lod0.glb": 15000, "drone_lod1.glb": 1200, "pervane_lod0.glb": 1200,
               "pervane_lod1.glb": 120, "pervane_ters_lod0.glb": 1200, "pervane_ters_lod1.glb": 120,
               "pervane_disk.glb": 64, "kapi_cerceve_lod0.glb": 6000, "kapi_cerceve_lod1.glb": 500,
               "kapi_ayak.glb": 400, "kalkis_pisti.glb": 800, "ag_parcasi.glb": 300, "bayrak.glb": 400}


# ------------------------------------------------------------------ dönüşümler
def Rx(d):
    return Matrix.Rotation(math.radians(d), 4, "X")


def Ry(d):
    return Matrix.Rotation(math.radians(d), 4, "Y")


def Rz(d):
    return Matrix.Rotation(math.radians(d), 4, "Z")


def Tr(x, y, z):
    return Matrix.Translation((x, y, z))


# Yerel (x, y, z) → dünya (z, x, y): XY'de çizilen çokgen YZ düzlemine, çekim yönü +X olur
YZX = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def godot(v):
    """Blender (x ileri, y sol, z yukarı) → Godot (x ileri, y yukarı, z sağ)"""
    return [round(v[0], 4) + 0.0, round(v[2], 4) + 0.0, round(-v[1], 4) + 0.0]


# ------------------------------------------------------------------ malzemeler ve dokular
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def mat(name, color, rough=0.5, metal=0.0, coat=0.0, emit=None, strength=0.0, two_sided=False):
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
    # glTF: arka yüz ayıklaması açıksa tek yüzlü (doubleSided yok), kapalıysa iki yüzlü yazılır
    m.use_backface_culling = not two_sided
    m.diffuse_color = (*color, 1.0)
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


def karbon_dizileri(n=512, demet=8):
    """2/2 dimi (twill) karbon örgüsü: renk (sRGB) ve normal haritası. Karoda 8 × 8 demet; döşenir."""
    t = (np.arange(n) + 0.5) / n * demet
    X, Y = np.meshgrid(t, t)            # X: u (sütun), Y: v (satır)
    i, j = np.floor(X), np.floor(Y)
    fu, fv = X - i, Y - j
    cu = np.sqrt(np.clip(1.0 - (2.0 * fu - 1.0) ** 2, 0.0, 1.0))   # demet kesiti (ortası kabarık)
    cv = np.sqrt(np.clip(1.0 - (2.0 * fv - 1.0) ** 2, 0.0, 1.0))
    # Boyuna demet i, v boyunca iki demetin üstünden, iki demetin altından geçer (dört demetlik
    # periyot, her sütunda bir demet kayar); hücrede (i − j) mod 4 < 2 ise boyuna demet üsttedir.
    # Yükseklik: demet kesiti ve üstte kaldığı iki hücre boyunca kabarıp uçlarda alçalması
    ust = np.mod(i - j, 4) < 2
    hw = 0.35 * np.cos(np.pi / 2 * (Y - i)) + 0.65 * cu
    hf = 0.35 * np.cos(np.pi / 2 * (X - j - 3)) + 0.65 * cv
    h = np.where(ust, hw, hf)
    rng = np.random.default_rng(7)

    def lif():
        """Demet boyunca uzanan ince lif çizgileri (karo kenarında kesintisiz)"""
        s = rng.normal(0.0, 1.0, n)
        s = np.convolve(np.concatenate([s[-2:], s, s[:2]]), np.ones(5) / 5, mode="valid")
        return 1.0 + 0.14 * s / max(1e-6, s.std())

    lw = lif()[None, :]
    lf = lif()[:, None]
    tw = (0.9 + 0.2 * rng.random(demet))[i.astype(int) % demet]
    tf = (0.9 + 0.2 * rng.random(demet))[j.astype(int) % demet]
    # İki yöndeki demetler ışığı farklı yansıtır: boyuna demetler biraz açık, enine demetler koyu
    parl = np.where(ust, 0.20 * (0.45 + 0.55 * cu) * lw * tw, 0.125 * (0.45 + 0.55 * cv) * lf * tf)
    renk = np.ones((n, n, 4), np.float32)
    renk[..., 0] = parl
    renk[..., 1] = parl
    renk[..., 2] = parl * 1.06
    K = 7.0
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5
    nx, ny = -K * dx, -K * dy
    L = np.sqrt(nx * nx + ny * ny + 1.0)
    nrm = np.ones((n, n, 4), np.float32)
    nrm[..., 0] = nx / L * 0.5 + 0.5
    nrm[..., 1] = ny / L * 0.5 + 0.5
    nrm[..., 2] = 1.0 / L * 0.5 + 0.5
    return np.clip(renk, 0.0, 1.0), nrm


def disk_dizisi(n=128):
    """Dönen pervanenin bulanıklığı: ortada opak göbek, kanat kökünde yoğun, uca doğru seyrelen,
    uçta ince bir iz halkası"""
    t = (np.arange(n) + 0.5) / n * 2.0 - 1.0
    X, Y = np.meshgrid(t, t)
    r = np.sqrt(X * X + Y * Y)
    a = np.interp(r, [0.0, 0.075, 0.10, 0.15, 0.45, 0.86, 0.93, 0.975, 1.0],
                  [0.95, 0.95, 0.62, 0.52, 0.40, 0.22, 0.30, 0.16, 0.0])
    a = np.clip(a * (1.0 + 0.05 * np.sin(r * 140.0)), 0.0, 1.0)
    c = np.interp(r, [0.0, 0.08, 1.0], [0.16, 0.22, 0.30])
    return np.stack([c, c, c * 1.04, a], axis=-1).astype(np.float32)


AG_KARO = 0.30   # ağ dokusunun bir tekrarı (m): karoda iki baklava gözü


def ag_dizisi(n=256, w=0.014):
    """Düğümlü baklava gözlü ağ: ipler opak, gözler saydam (alfa MASK)"""
    t = (np.arange(n) + 0.5) / n
    U, V = np.meshgrid(t, t)

    def uzak(s):   # u ± v = k/2 doğrularına dik uzaklık (karo biriminde)
        f = s / 0.5
        return np.abs(f - np.round(f)) * 0.5 / math.sqrt(2.0)

    d1, d2 = uzak(U + V), uzak(U - V)
    d = np.minimum(d1, d2)
    px = 1.0 / n
    a = np.clip((w - d) / px + 0.5, 0.0, 1.0)
    a = np.maximum(a, np.clip((0.022 - np.sqrt(d1 * d1 + d2 * d2)) / px + 0.5, 0.0, 1.0))   # düğümler
    c = 0.07 + 0.06 * np.clip(1.0 - d / w, 0.0, 1.0)
    return np.stack([c, c, c * 1.05, a], axis=-1).astype(np.float32)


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
        shade(b, smooth)
        for f in b.faces:
            f.material_index = remap[f.material_index] if len(mats) > 1 else remap[0]
        me = bpy.data.meshes.new("gecici")
        b.to_mesh(me)
        b.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)

    def finish(self, shift=None, triangulate=False):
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


def circle(r, n, phase=0.0):
    return [(r * math.cos(phase + 2 * math.pi * i / n), r * math.sin(phase + 2 * math.pi * i / n)) for i in range(n)]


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


def prism(outline, z0, z1, holes=(), bottom=True, outer=True):
    """XY düzlemindeki çokgeni (delikleriyle) z0–z1 arasında katı cisme çeker; bottom/outer False ise
    alt yüz ya da dış kenar duvarı (görünmeyecekse) atlanır"""
    b = new_bm()
    loops = [oriented(outline, True)] + [oriented(h, False) for h in holes]
    bot = [[b.verts.new((x, y, z0)) for x, y in lp] for lp in loops]
    top = [[b.verts.new((x, y, z1)) for x, y in lp] for lp in loops]
    if not holes:
        b.faces.new(top[0])
        if bottom:
            b.faces.new(bot[0][::-1])
    else:
        flat = [p for lp in loops for p in lp]
        tv = [v for lp in top for v in lp]
        bv = [v for lp in bot for v in lp]
        for i, j, k in geometry.tessellate_polygon([[Vector((x, y, 0.0)) for x, y in lp] for lp in loops]):
            if area2([flat[i], flat[j], flat[k]]) < 0:
                j, k = k, j
            b.faces.new((tv[i], tv[j], tv[k]))
            if bottom:
                b.faces.new((bv[i], bv[k], bv[j]))
    for li, (lb, lt) in enumerate(zip(bot, top)):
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
    b = prism(outline, z - 1e-4, z, holes, bottom=False, outer=False)
    b.normal_update()
    for f in [f for f in b.faces if abs(f.normal.z) < 0.5 or f.calc_center_median().z < z - 5e-5]:
        b.faces.remove(f)
    for v in [v for v in b.verts if not v.link_faces]:
        b.verts.remove(v)
    return b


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
    """Kenarları r ile yuvarlatılmış kutu. inset: büyük düz yüzlere iç halka (yumuşak gölgelemede düz
    yüzün ortası düz kalsın, eğim kenardaki ince şeride sıkışsın)"""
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
        rings.append([b.verts.new(P[i] + s * (pa * N + pb * B)) for pa, pb in prof])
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


def bezier(p0, p1, p2, p3, n):
    out = []
    for i in range(n + 1):
        t = i / n
        a, bb, c, d = (1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3
        out.append(tuple(a * p0[k] + bb * p1[k] + c * p2[k] + d * p3[k] for k in range(len(p0))))
    return out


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
    print("DIŞA AKTARILDI %-24s %6d üçgen %7.0f KB  %s" % (filename, n, os.path.getsize(path) / 1024,
                                                         ",".join(m.name for m in o.data.materials)))
    if n > SINIR_UCGEN.get(filename, 10 ** 9):
        raise SystemExit("ÜÇGEN SINIRI AŞILDI: %s %d > %d" % (filename, n, SINIR_UCGEN[filename]))


# ------------------------------------------------------------------ drone ölçüleri
CAPRAZ = 0.42                        # motorlar arası çapraz mesafe (m)
A = CAPRAZ / (2.0 * math.sqrt(2.0))  # motor merkezlerinin x ve y uzaklığı ("X" düzen)
KOL_U = CAPRAZ / 2.0                 # kol boyunca motor merkezi
UVK = 1.0 / 0.024                    # karbon örgüsü 24 mm'de bir tekrar eder (8 demet × 3 mm)
PERVANE_R = 0.1778 / 2.0             # 7 inç
PERVANE_HATVE = 0.1016               # 4 inç
# Düşey yerleşim: kolların alt yüzü z = 0 (sonunda kütle merkezi orijine taşınır)
KOL_Z = (0.0, 0.006)                 # 6 mm karbon kollar
ALT_Z = (-0.002, 0.0)                # alt plaka
UST_Z = (0.040, 0.042)               # üst plaka (34 mm dikmeler)
PED_Z = (0.042, 0.044)               # batarya pedi
BAT = (0.076, 0.037, 0.040)          # 6S LiPo: boy, en, yükseklik
# Motor (2806,5 sınıfı); kolun üst yüzüne göre
M_TABAN = 0.0035
M_CAN = (0.0050, 0.0195)
M_KAPAK = 0.0183
M_R = 0.0168
M_GOBEK = 0.0212                     # pervanenin oturduğu yüzey
GOBEK_H = 0.0075                     # pervane göbeğinin yüksekliği
GOBEK_Z = KOL_Z[1] + M_GOBEK + GOBEK_H / 2.0
FPV = (0.066, 0.022, 25.0)           # FPV kamera mafsalı x, z ve yukarı eğim (derece)
AKSIYON = (0.048, 0.045, 20.0)       # aksiyon kamerasının arka alt kenarı x, z ve eğim
ANTEN = (30.0, 28.0)                 # görüntü verici antenlerinin yukarı ve yana açısı (derece)

# Kütle merkezi için kaba bileşen tablosu: (bileşen, gram, x, z); batarya ayrı (yeri hesaplanır)
KUTLE = [
    ("kollar", 84, 0.0, 0.003), ("alt plaka", 12, 0.0, -0.001), ("üst plaka", 14, 0.0, 0.041),
    ("kamera kafesi", 4, 0.064, 0.020), ("dikmeler ve vidalar", 12, -0.010, 0.020),
    ("motorlar", 190, 0.0, KOL_Z[1] + 0.010), ("pervaneler", 28, 0.0, GOBEK_Z),
    ("uçuş kontrol ve ESC", 22, -0.010, 0.016), ("görüntü verici", 36, -0.064, 0.012),
    ("FPV kamera", 9, 0.068, 0.023), ("kablolar ve kondansatör", 20, -0.030, 0.018),
    ("aksiyon kamerası", 30, 0.062, 0.060), ("TPU motor ayakları", 12, 0.0, -0.008),
    ("TPU kamera yuvası", 6, 0.062, 0.048), ("TPU ön tampon", 4, 0.084, 0.020),
    ("TPU anten yuvası", 3, -0.088, 0.022), ("antenler ve alıcı", 8, -0.100, 0.045),
    ("XT60 ve batarya kabloları", 15, -0.060, 0.048), ("LED şeritler", 6, 0.0, -0.001),
]
BATARYA_G = 285                       # batarya, ped ve kayışlar (toplam 0,8 kg)
_m = sum(k[1] for k in KUTLE)
X_BAT = -sum(k[1] * k[2] for k in KUTLE) / BATARYA_G
Z_BAT = PED_Z[1] + BAT[2] / 2.0
Z_KM = (sum(k[1] * k[3] for k in KUTLE) + BATARYA_G * Z_BAT) / (_m + BATARYA_G)
KAYIS_X = (X_BAT - 0.020, X_BAT + 0.020)
if X_BAT + BAT[0] / 2.0 > AKSIYON[0] - 0.001:
    raise SystemExit("batarya aksiyon kamerası yuvasına çarpıyor: x = %.4f" % X_BAT)


def drone_malzemeleri(hi):
    k = mat("karbon", (0.03, 0.03, 0.032), rough=0.3, coat=0.35)
    tex(k, image("karbon_renk", KARBON_RENK), "Base Color")
    if hi:
        tex(k, image("karbon_normal", KARBON_NORMAL, noncolor=True), "Normal", strength=0.6)
    M = dict(
        karbon=k,
        motor=mat("motor", (0.085, 0.085, 0.095), rough=0.3, metal=0.9),
        batarya=mat("batarya", (0.055, 0.058, 0.065), rough=0.45),
        kayis=mat("kayis", (0.022, 0.022, 0.022), rough=0.85),
        kamera=mat("kamera", (0.03, 0.03, 0.034), rough=0.4, metal=0.4),
        lens=mat("lens", (0.02, 0.012, 0.045), rough=0.03, coat=1.0),
        anten=mat("anten", (0.02, 0.02, 0.022), rough=0.55),
        led=mat("led", (0.9, 0.9, 0.9), rough=0.4, emit=(1.0, 1.0, 1.0), strength=3.0),
        renk=mat("renk", (0.95, 0.36, 0.05), rough=0.55),
    )
    if hi:
        M.update(
            bakir=mat("bakir", (0.80, 0.42, 0.20), rough=0.35, metal=1.0),
            metal=mat("metal", (0.72, 0.72, 0.75), rough=0.3, metal=1.0),
            pcb=mat("pcb", (0.012, 0.05, 0.03), rough=0.45),
            plastik=mat("plastik", (0.025, 0.025, 0.027), rough=0.6),
            konnektor=mat("konnektor", (0.85, 0.62, 0.05), rough=0.5),
        )
    return M


def kol_cizgisi(hi):
    """Kolun üstten görünüşü (u: kol boyunca, v: yana); dış ucunda yuvarlak motor yuvası"""
    w0, w1, R, U0 = 0.017, 0.0115, 0.0165, 0.030
    uj = KOL_U - math.sqrt(R * R - w1 * w1)
    th = math.pi - math.asin(w1 / R)
    arc = [(KOL_U + R * math.cos(t), R * math.sin(t)) for t in np.linspace(-th, th, (18 if hi else 6) + 1)]
    if not hi:
        return [(U0, -w0)] + arc + [(U0, w0)]
    um, wm = (U0 + uj) / 2.0, (w0 + w1) / 2.0 - 0.0012
    return [(U0, -w0), (um, -wm)] + arc + [(um, wm), (U0, w0)]


def kol_delikleri():
    """Hafifletme oluğu (dışa doğru daralır) ve motor milinin deliği"""
    a0, a1, r0, r1 = 0.066, 0.150, 0.0040, 0.0027
    slot = [(a0 + r0 * math.cos(t), r0 * math.sin(t)) for t in np.linspace(math.pi / 2, 3 * math.pi / 2, 7)]
    slot += [(a1 + r1 * math.cos(t), r1 * math.sin(t)) for t in np.linspace(-math.pi / 2, math.pi / 2, 7)]
    mil = [(KOL_U + x, y) for x, y in circle(0.0045, 10)]
    return [slot, mil]


def vida(r=0.0028, h=0.0018, seg=8):
    """Yuvarlak başlı vida başı (tabanı z = 0'da, yukarı bakar)"""
    return lathe([(r, 0.0), (r * 0.93, h * 0.5), (r * 0.6, h * 0.9), (0.0, h)], seg)


def motor(md, M, T, hi):
    """Fırçasız motor; T: kolun üst yüzündeki motor merkezine dönüşüm"""
    if not hi:
        md.add(lathe([(0.0150, 0.0), (M_R, M_CAN[0]), (M_R, M_CAN[1]), (0.0056, M_GOBEK), (0.0, M_GOBEK)], 10),
               M["motor"], T, 35)
        return
    md.add(lathe([(0.0148, 0.0), (0.0150, 0.0004), (0.0150, 0.0026), (0.0140, M_TABAN), (0.0, M_TABAN)], 32),
           M["motor"], T, 35)
    md.add(lathe([(0.0122, M_TABAN), (0.0122, 0.0155), (0.0, 0.0155)], 24), M["motor"], T, 35)
    for i in range(12):   # stator dişlerine sarılı bakır bobinler
        md.add(rbox((0.0074, 0.0038, 0.0118)), M["bakir"], T @ Rz(30 * i) @ Tr(0.0100, 0.0, 0.0099), None)
    md.add(lathe([(0.0158, M_CAN[0]), (M_R, M_CAN[0]), (M_R, M_KAPAK), (M_R - 0.0005, M_CAN[1] - 0.0003),
                  (0.0152, M_CAN[1]), (0.0152, M_KAPAK)], 32, closed=True), M["motor"], T, 35)
    windows = []
    for k in range(6):   # çanın üst kapağındaki altı pencere: içinden sargılar görünür
        a0, a1 = math.radians(60 * k + 8), math.radians(60 * k + 52)
        windows.append([(0.0137 * math.cos(a), 0.0137 * math.sin(a)) for a in np.linspace(a0, a1, 5)] +
                       [(0.0066 * math.cos(a), 0.0066 * math.sin(a)) for a in np.linspace(a1 - 0.08, a0 + 0.08, 3)])
    md.add(prism(circle(0.0153, 32), M_KAPAK, M_CAN[1], windows, bottom=False, outer=False), M["motor"], T, 35)
    md.add(lathe([(0.0057, M_CAN[1]), (0.0057, M_GOBEK - 0.0006), (0.0051, M_GOBEK), (0.0, M_GOBEK)], 16),
           M["metal"], T, 35)
    md.add(lathe([(0.0025, M_GOBEK), (0.0025, M_GOBEK + GOBEK_H)], 8), M["metal"], T, 50)   # mil
    z = M_GOBEK + GOBEK_H   # pervaneyi tutan somun ve milin ucu
    md.add(lathe([(0.0040, z), (0.0046, z + 0.0005), (0.0046, z + 0.0045), (0.0040, z + 0.0050),
                  (0.0025, z + 0.0050), (0.0025, z + 0.0058), (0.0019, z + 0.0062), (0.0, z + 0.0062)],
                 6, phase=math.pi / 6), M["metal"], T, 30)


def make_drone(lod):
    hi = lod == 0
    M = drone_malzemeleri(hi)
    md = Model("drone_lod%d" % lod)
    kol = kol_cizgisi(hi)
    delik = kol_delikleri() if hi else ()
    if hi:
        ayak = [(0.0, -0.016), (0.0060, -0.0158), (0.0086, -0.0146), (0.0098, -0.0122), (0.0100, -0.0030),
                (0.0108, 0.0)]
    else:
        ayak = [(0.0, -0.016), (0.0090, -0.0130), (0.0108, 0.0)]
    # ---- kollar, LED şeritler, TPU ayaklar, motorlar
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        R = Rz(math.degrees(math.atan2(sy, sx)))
        md.add(prism(kol, KOL_Z[0], KOL_Z[1], delik), M["karbon"], R, None, UVK)
        md.add(rbox((0.120, 0.009, 0.0016)), M["led"], R @ Tr(0.112, 0.0, -0.0008), None)
        md.add(lathe(ayak, 12 if hi else 6), M["renk"], R @ Tr(KOL_U, 0.0, 0.0), 40 if hi else None)
        # TPU motor tamponu: kol ucunu dıştan sarar, üstten çanın çevresinde renkli bir yay olarak görünür
        ang = np.linspace(-math.radians(125), math.radians(125), 16 if hi else 5)
        tampon = ([(KOL_U + 0.0215 * math.cos(a), 0.0215 * math.sin(a)) for a in ang] +
                  [(KOL_U + 0.0166 * math.cos(a), 0.0166 * math.sin(a)) for a in ang[::-1]])
        md.add(prism(tampon, -0.003, 0.0095), M["renk"], R, 40 if hi else None)
        motor(md, M, R @ Tr(KOL_U, 0.0, KOL_Z[1]) @ Rz(17 * k), hi)
        if hi:
            for du, dv in ((1, 1), (1, -1), (-1, 1), (-1, -1)):   # motor vidaları (kolun altında)
                md.add(lathe([(0.0, -0.0014), (0.0024, -0.0014), (0.0024, 0.0)], 6), M["metal"],
                       R @ Tr(KOL_U + 0.0095 * du, 0.0095 * dv, 0.0), 30)
            yol = [(KOL_U - 0.0145, 0.0062, 0.0072), (KOL_U - 0.024, 0.0086, 0.0070), (0.080, 0.0100, 0.0070),
                   (0.036, 0.0120, 0.0076)]   # motor kabloları (makaron içinde, kolun üstünde)
            md.add(sweep(yol, rect(0.0018, 0.005), up=(0, 0, 1)), M["plastik"], R, 35)
    # ---- plakalar
    alt_d = [rrect(-0.066, -0.040, -0.0065, 0.0065, 0.005, 3), rrect(0.020, 0.042, -0.0065, 0.0065, 0.005, 3)]
    md.add(prism(rrect(-0.088, 0.086, -0.030, 0.030, 0.008, 4 if hi else 1), ALT_Z[0], ALT_Z[1],
                 alt_d if hi else ()), M["karbon"], None, None, UVK)
    ust_d = [rrect(xs - 0.0095, xs + 0.0095, *sorted((s * 0.0178, s * 0.0230)), 0.0015, 1)
             for xs in KAYIS_X for s in (1, -1)]   # batarya kayışlarının geçtiği yuvalar
    md.add(prism(rrect(-0.088, 0.086, -0.028, 0.028, 0.007, 4 if hi else 1), UST_Z[0], UST_Z[1],
                 ust_d if hi else ()), M["karbon"], None, None, UVK)
    Tc = Tr(FPV[0], 0.0, FPV[1]) @ Ry(-FPV[2])
    Ta = Tr(AKSIYON[0], 0.0, AKSIYON[1]) @ Ry(-AKSIYON[2])
    if hi:
        # ön kamera kafesi (iki karbon yan plaka)
        kafes = [(0.046, 0.0), (0.075, 0.0), (0.084, 0.009), (0.084, 0.031), (0.075, 0.040), (0.046, 0.040)]
        for y0, y1 in ((0.011, 0.013), (-0.013, -0.011)):
            md.add(prism(kafes, -y1, -y0), M["karbon"], Rx(90), None, UVK)
        # dikmeler ve vidalar
        for x in (0.040, -0.030, -0.074):
            for y in (0.0215, -0.0215):
                md.add(lathe([(0.0029, ALT_Z[1]), (0.0029, UST_Z[0])], 6, phase=math.pi / 6), M["metal"],
                       Tr(x, y, 0.0), 30)
                md.add(vida(), M["metal"], Tr(x, y, UST_Z[1]), 40)
                md.add(lathe([(0.0, -0.0015), (0.0027, -0.0015), (0.0027, 0.0)], 6), M["metal"],
                       Tr(x, y, ALT_Z[0]), 30)
        # uçuş kontrol (üstte) ve ESC (altta) yığını, lastik takozlar, somunlar
        sx0 = -0.010
        md.add(prism(rrect(-0.020, 0.020, -0.020, 0.020, 0.003, 2), 0.0090, 0.0106), M["pcb"], Tr(sx0, 0, 0), None)
        md.add(prism(rrect(-0.018, 0.018, -0.018, 0.018, 0.003, 2), 0.0170, 0.0186), M["pcb"], Tr(sx0, 0, 0), None)
        for dx in (0.01525, -0.01525):
            for dy in (0.01525, -0.01525):
                T = Tr(sx0 + dx, dy, 0.0)
                md.add(lathe([(0.0032, ALT_Z[1]), (0.0032, 0.0090)], 8), M["plastik"], T, 50)
                md.add(lathe([(0.0032, 0.0106), (0.0032, 0.0170)], 8), M["plastik"], T, 50)
                md.add(lathe([(0.0028, 0.0186), (0.0028, 0.0204), (0.0, 0.0204)], 6, phase=math.pi / 6),
                       M["metal"], T, 30)
        for cx, cy in ((0.015, 0.007), (0.015, -0.007), (-0.015, 0.007), (-0.015, -0.007),
                       (0.007, 0.015), (-0.007, 0.015), (0.007, -0.015), (-0.007, -0.015)):   # ESC MOSFET'leri
            md.add(rbox((0.005, 0.006, 0.0011)), M["plastik"], Tr(sx0 + cx, cy, 0.01115), None)
        md.add(rbox((0.0075, 0.0075, 0.0010)), M["plastik"], Tr(sx0, 0.0, 0.0191), None)          # işlemci
        md.add(rbox((0.0030, 0.0030, 0.0008)), M["plastik"], Tr(sx0 + 0.008, 0.006, 0.0190), None)  # jiroskop
        for y in (0.008, -0.008):
            md.add(rbox((0.0025, 0.0080, 0.0028)), M["plastik"], Tr(sx0 - 0.0135, y, 0.0200), None)
        md.add(rbox((0.0090, 0.0070, 0.0032)), M["metal"], Tr(sx0 + 0.002, 0.0150, 0.0202), None)    # USB-C
        md.add(lathe([(0.0, 0.0), (0.0050, 0.0), (0.0050, 0.020), (0.0044, 0.0205), (0.0, 0.0205)], 12),
               M["plastik"], Tr(-0.046, -0.024, 0.0062) @ Ry(90), 40)                                  # kondansatör
        # görüntü verici (soğutucu kanatlı)
        md.add(rbox((0.032, 0.030, 0.013), 0.0015, 1), M["plastik"], Tr(-0.064, 0.0, 0.0085), 30)
        for k in range(7):
            md.add(rbox((0.030, 0.0011, 0.0060)), M["metal"], Tr(-0.064, -0.012 + 0.004 * k, 0.0180), None)
        # FPV kamera: gövde, lens yuvası, cam; kafese iki vidayla bağlı
        md.add(rbox((0.016, 0.019, 0.019), 0.0015, 2), M["kamera"], Tc @ Tr(-0.002, 0.0, 0.0), 35)
        Tl = Tc @ Tr(0.006, 0.0, 0.0) @ Ry(90)
        md.add(lathe([(0.0068, 0.0), (0.0068, 0.0082), (0.0073, 0.0086), (0.0073, 0.0094), (0.0060, 0.0094)], 20),
               M["kamera"], Tl, 35)
        md.add(lathe([(0.0060, 0.0090), (0.0047, 0.0097), (0.0026, 0.0101), (0.0, 0.0102)], 20), M["lens"], Tl, 60)
        for s in (1, -1):
            md.add(vida(0.0026, 0.0015), M["metal"], Tc @ Tr(0.0, s * 0.013, 0.0) @ Rx(-90 * s), 40)
    else:
        md.add(rbox((0.150, 0.040, 0.034)), M["kamera"], Tr(-0.008, 0.0, 0.023), None)   # yığın ve kafes
        md.add(rbox((0.016, 0.019, 0.019)), M["kamera"], Tc @ Tr(-0.002, 0.0, 0.0), None)
        md.add(lathe([(0.0065, 0.0), (0.0, 0.0012)], 8), M["lens"], Tc @ Tr(0.006, 0.0, 0.0) @ Ry(90), None)
    # ---- ön TPU tampon (lensi korur)
    tampon = [(-0.018, 0.004), (-0.014, 0.0), (0.014, 0.0), (0.018, 0.004), (0.018, 0.040), (0.0118, 0.040),
              (0.0118, 0.009), (-0.0118, 0.009), (-0.0118, 0.040), (-0.018, 0.040)]
    md.add(prism(tampon, 0.077, 0.091), M["renk"], YZX, None)
    # ---- aksiyon kamerası: TPU kama yuva, yan duvarlar, gövde, lens çerçevesi, lens
    tan = math.tan(math.radians(AKSIYON[2]))
    kama = [(0.046, UST_Z[1]), (0.077, UST_Z[1]), (0.077, AKSIYON[1] + (0.077 - AKSIYON[0]) * tan),
            (0.046, AKSIYON[1] + (0.046 - AKSIYON[0]) * tan)]
    md.add(prism(kama, -0.024, 0.024), M["renk"], Rx(90), None)
    if hi:
        for s in (1, -1):
            md.add(rbox((0.018, 0.0025, 0.016), 0.0008, 1), M["renk"], Ta @ Tr(0.011, s * 0.02325, 0.007), 30)
        md.add(rbox((0.026, 0.044, 0.031), 0.0035, 3, 0.0015), M["kamera"], Ta @ Tr(0.013, 0.0, 0.0155), 35)
        md.add(rbox((0.004, 0.020, 0.020), 0.002, 2), M["kamera"], Ta @ Tr(0.0275, 0.0085, 0.0165), 35)
        Tl = Ta @ Tr(0.0295, 0.0085, 0.0165) @ Ry(90)
        md.add(lathe([(0.0082, 0.0), (0.0082, 0.0040), (0.0072, 0.0048), (0.0063, 0.0048)], 24), M["kamera"], Tl, 35)
        md.add(lathe([(0.0063, 0.0044), (0.0047, 0.0056), (0.0026, 0.0061), (0.0, 0.0062)], 24), M["lens"], Tl, 60)
    else:
        md.add(rbox((0.026, 0.044, 0.031)), M["kamera"], Ta @ Tr(0.013, 0.0, 0.0155), None)
        md.add(lathe([(0.0080, 0.0), (0.0, 0.0030)], 8), M["lens"], Ta @ Tr(0.026, 0.0085, 0.0165) @ Ry(90), None)
    # ---- batarya, ped, kayışlar, tokalar, kablolar ve XT60
    md.add(rbox(BAT, 0.003, 3 if hi else 1, 0.002 if hi else 0.0), M["batarya"], Tr(X_BAT, 0.0, Z_BAT),
           35 if hi else None)
    yw = BAT[1] / 2.0 + 0.0006
    kz0, kz1 = UST_Z[0] - 0.0006, PED_Z[1] + BAT[2] + 0.0006
    for xs in KAYIS_X:
        if hi:
            yol = []
            for cy, cz, a0 in ((yw - 0.003, kz0 + 0.003, -90), (yw - 0.003, kz1 - 0.003, 0),
                               (-yw + 0.003, kz1 - 0.003, 90), (-yw + 0.003, kz0 + 0.003, 180)):
                yol += [(xs, cy + 0.003 * math.cos(math.radians(a0 + 30 * i)),
                         cz + 0.003 * math.sin(math.radians(a0 + 30 * i))) for i in range(4)]
        else:
            yol = [(xs, -yw, kz0), (xs, yw, kz0), (xs, yw, kz1), (xs, -yw, kz1)]
        md.add(sweep(yol, rect(0.016, 0.0012), closed=True, up=(1, 0, 0)), M["kayis"], None, 35 if hi else None)
        if hi:
            md.add(rbox((0.019, 0.013, 0.0022), 0.0005, 1), M["metal"], Tr(xs, 0.006, kz1 + 0.0017), 40)
    if hi:
        md.add(rbox((BAT[0] - 0.006, BAT[1] - 0.003, 0.002)), M["kayis"], Tr(X_BAT, 0.0, sum(PED_Z) / 2.0), None)
        xr = X_BAT - BAT[0] / 2.0
        for y in (0.0045, -0.0045):
            yol = [(xr + 0.002, y, PED_Z[1] + 0.009), (xr - 0.007, y, PED_Z[1] + 0.008),
                   (xr - 0.013, y, UST_Z[1] + 0.0046), (-0.0585, y * 0.8, UST_Z[1] + 0.0042)]
            md.add(sweep(yol, circle(0.0017, 6)), M["plastik"], None, 40)
            yol = [(-0.0835, y * 0.8, UST_Z[1] + 0.0041), (-0.0880, y * 0.8, UST_Z[1] + 0.0032),
                   (-0.0905, y * 0.8, UST_Z[0] - 0.0020)]
            md.add(sweep(yol, circle(0.0017, 6)), M["plastik"], None, 40)
        md.add(rbox((0.026, 0.0158, 0.0081), 0.0008, 1), M["konnektor"], Tr(-0.071, 0.0, UST_Z[1] + 0.0041), 40)
    # ---- arkada TPU anten yuvası, arka LED, görüntü verici antenleri, alıcı anteni
    md.add(rbox((0.016, 0.034, 0.036), 0.002 if hi else 0.0, 2), M["renk"], Tr(-0.088, 0.0, 0.022),
           35 if hi else None)
    md.add(rbox((0.003, 0.022, 0.006)), M["led"], Tr(-0.0975, 0.0, 0.022), None)
    el, az = math.radians(ANTEN[0]), math.radians(ANTEN[1])
    for s in (1, -1):
        d = Vector((-math.cos(el) * math.cos(az), s * math.cos(el) * math.sin(az), math.sin(el)))
        p0 = Vector((-0.090, s * 0.011, 0.038))
        if hi:
            md.add(sweep([p0 + d * t for t in (0.0, 0.024, 0.0245, 0.049, 0.0515)], circle(1.0, 8),
                         scales=[0.0021, 0.0021, 0.0031, 0.0031, 0.0017]), M["anten"], None, 50)
        else:
            md.add(sweep([p0, p0 + d * 0.0515], circle(0.0028, 4)), M["anten"], None, None)
    if hi:
        md.add(sweep([(-0.090, 0.0, 0.040), (-0.093, 0.0, 0.062)], circle(0.0011, 5)), M["anten"], None, 50)
        md.add(sweep([(-0.093, -0.023, 0.0625), (-0.093, 0.023, 0.0625)], circle(0.0015, 6)), M["anten"], None, 50)
    o = md.finish(Vector((0.0, 0.0, -Z_KM)), triangulate=hi)
    if hi:
        lens = Tc @ Vector((0.0162, 0.0, 0.0)) - Vector((0.0, 0.0, Z_KM))
        bakis = (Tc.to_3x3() @ Vector((1.0, 0.0, 0.0))).normalized()
        BILGI.update(
            pervane_merkezleri=[godot((sx * A, sy * A, GOBEK_Z - Z_KM)) for sx, sy in ((1, 1), (1, -1), (-1, 1), (-1, -1))],
            fpv_kamera={"konum": godot(lens), "bakis": godot(bakis), "egim_derece": FPV[2]},
            aksiyon_kamera_egim_derece=AKSIYON[2],
        )
    return o


# ------------------------------------------------------------------ pervane
def naca(x, t):
    return 5.0 * t * (0.2969 * math.sqrt(x) - 0.1260 * x - 0.3516 * x ** 2 + 0.2843 * x ** 3 - 0.1036 * x ** 4)


def kambur(x, m=0.04, p=0.4):
    return m / p ** 2 * (2 * p * x - x * x) if x < p else m / (1 - p) ** 2 * ((1 - 2 * p) + 2 * p * x - x * x)


def kiris(s):
    """Kanat veteri: kökte göbeğe sığacak kadar dar, %30'da en geniş, uçta yuvarlanarak kapanır"""
    if s > 0.88:
        return max(0.0012, 0.0130 * math.sqrt(max(0.0, 1.0 - ((s - 0.88) / 0.12) ** 2)))
    return float(np.interp(s, [0.0, 0.08, 0.30, 0.55, 0.78, 0.88], [0.0080, 0.0145, 0.0198, 0.0185, 0.0150, 0.0130]))


def kanat(hi):
    """+X boyunca uzanan tek kanat. Üstten bakınca saat yönünde (CW) dönen pervane: kanat −Y yönünde
    ilerler, hücum kenarı −Y tarafında ve yukarıda; kesitler 4 inç hatveye göre burulur, uca doğru
    hafifçe geriye süpürülür"""
    b = new_bm()
    r0 = 0.0045   # kök kesiti göbeğin içinde kalır
    if hi:
        S = [0.0, 0.07, 0.16, 0.27, 0.39, 0.51, 0.63, 0.74, 0.83, 0.90, 0.95, 0.985, 1.0]
        XC = [0.0, 0.02, 0.07, 0.18, 0.38, 0.62, 1.0]
    else:
        S = [0.0, 0.3, 0.6, 0.85, 1.0]
    rings = []
    for s in S:
        r = r0 + s * (PERVANE_R - r0)
        c = kiris(s)
        th = min(math.atan(PERVANE_HATVE / (2 * math.pi * r)), math.radians(28))
        d = Vector((0.0, math.cos(th), -math.sin(th)))   # hücum kenarından firar kenarına
        nv = Vector((0.0, math.sin(th), math.cos(th)))   # emme (üst) yüzü
        base = Vector((r, 0.006 * s * s, 0.0))
        if hi:
            t = max(float(np.interp(s, [0.0, 0.25, 1.0], [0.15, 0.11, 0.075])), 0.0005 / c)
            sec = [(x, kambur(x) + naca(x, t)) for x in XC] + [(x, kambur(x) - naca(x, t)) for x in XC[-2:0:-1]]
        else:
            sec = [(0.0, 0.0), (0.45, 0.05), (1.0, 0.0)]
        rings.append([b.verts.new(base + (x - 0.25) * c * d + y * c * nv) for x, y in sec])
    n = len(rings[0])
    if hi:
        for i in range(len(S) - 1):
            P, Q = rings[i], rings[i + 1]
            for k in range(n):
                b.faces.new((P[k], P[(k + 1) % n], Q[(k + 1) % n], Q[k]))
        b.faces.new(rings[0])
        b.faces.new(rings[-1][::-1])
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
    else:
        for i in range(len(S) - 1):
            P, Q = rings[i], rings[i + 1]
            for k in range(n - 1):
                b.faces.new((P[k], Q[k], Q[k + 1], P[k + 1]))
        b.normal_update()
        if sum(f.normal.z for f in b.faces) < 0:
            bmesh.ops.reverse_faces(b, faces=b.faces)
    return b


def make_pervane(lod, ters=False):
    hi = lod == 0
    m = mat("pervane", (0.045, 0.045, 0.05), rough=0.28, two_sided=True)
    md = Model("pervane%s_lod%d" % ("_ters" if ters else "", lod))
    Mi = Matrix.Scale(-1.0, 4, Vector((0.0, 1.0, 0.0))) if ters else Matrix.Identity(4)
    h = GOBEK_H / 2.0
    if hi:
        md.add(lathe([(0.0, -h), (0.0068, -h), (0.0072, -h + 0.0006), (0.0072, h - 0.0006), (0.0068, h), (0.0, h)], 20),
               m, Mi, 40)
    else:
        md.add(lathe([(0.0, -h), (0.0072, -h), (0.0072, h), (0.0, h)], 6), m, Mi, None)
    for k in range(3):
        md.add(kanat(hi), m, Mi @ Rz(120 * k), 80 if hi else 60)
    return md.finish()


def make_disk():
    m = mat("pervane_disk", (1.0, 1.0, 1.0), rough=0.5, two_sided=True)
    tex(m, image("pervane_disk", DISK), "Base Color", alpha="BLEND")
    md = Model("pervane_disk")
    b = new_bm()
    c = b.verts.new((0.0, 0.0, 0.0))
    ring = [b.verts.new((x, y, 0.0)) for x, y in circle(PERVANE_R, 32)]
    for i in range(32):
        b.faces.new((c, ring[i], ring[(i + 1) % 32]))

    def duz_uv(bb, uvl):
        for f in bb.faces:
            for lp in f.loops:
                lp[uvl].uv = (0.5 + lp.vert.co.x / (2 * PERVANE_R), 0.5 + lp.vert.co.y / (2 * PERVANE_R))

    md.add(b, m, None, 10, duz_uv)
    return md.finish()


# ------------------------------------------------------------------ yarış kapısı
KAPI_IC = 2.0         # iç açıklık (m)
KAPI_W = 0.12         # profil genişliği (açıklık düzleminde)
KAPI_D = 0.10         # profil derinliği (uçuş yönünde)
KAPI_LED = 0.016      # ön ve arka yüzün iç kenarındaki LED şeridi
KAPI_LED_IC = 0.026   # iç yüzdeki LED şeridi
KOSE = (0.04, 0.16, 0.06)   # köşe bloğu: iç kenardan başlangıç, bitiş ve yarı derinlik
AYAK_X = KAPI_IC / 2.0 + (KOSE[0] + KOSE[1]) / 2.0   # ayaklar alt köşe bloklarının altında


def kapi_profili(hi):
    """Profilin kesiti: (w: iç kenardan dışa, d: uçuş yönünde, bu noktadan sonrakine kadar malzeme)"""
    h, W = KAPI_D / 2.0, KAPI_W
    rf, n = (0.022, 4) if hi else (0.016, 1)
    pts = []

    def yay(cw, cd, a0, a1):
        for i in range(n):
            a = math.radians(a0 + (a1 - a0) * i / n)
            pts.append((cw + rf * math.cos(a), cd + rf * math.sin(a), "kapi"))

    li = KAPI_LED_IC / 2.0
    if hi:
        pts += [(0.0, -h + rf, "kapi"), (0.0, -li, "led_kapi"), (0.0, li, "kapi")]
    else:
        pts += [(0.0, -h + rf, "led_kapi")]
    yay(rf, h - rf, 180, 90)
    # ön yüz: LED şerit, koyu ara, baskı bandı
    pts += [(rf, h, "led_kapi"), (rf + KAPI_LED, h, "kapi"), (rf + KAPI_LED + 0.008, h, "bant")]
    yay(W - rf, h - rf, 90, 0)
    pts += [(W, h - rf, "kapi")]
    yay(W - rf, -h + rf, 0, -90)
    pts += [(W - rf, -h, "bant"), (rf + KAPI_LED + 0.008, -h, "kapi"), (rf + KAPI_LED, -h, "led_kapi")]
    yay(rf, -h + rf, -90, -180)
    return pts


def make_kapi(lod):
    hi = lod == 0
    names = ["kapi", "bant", "led_kapi"]
    mats = [mat("kapi", (0.040, 0.042, 0.046), rough=0.75), mat("bant", (0.60, 0.61, 0.60), rough=0.8),
            mat("led_kapi", (0.9, 0.9, 0.9), rough=0.4, emit=(1.0, 1.0, 1.0), strength=3.0)]
    md = Model("kapi_cerceve_lod%d" % lod)
    prof = kapi_profili(hi)
    n = len(prof)
    H = KAPI_IC / 2.0
    corners = [(1, 1), (-1, 1), (-1, -1), (1, -1)]
    b = new_bm()
    uvl = b.loops.layers.uv.active
    V = [[b.verts.new((sx * (H + w), d, sz * (H + w))) for sx, sz in corners] for w, d, _ in prof]
    vacc = [0.0]
    for k in range(n):
        p, q = prof[k], prof[(k + 1) % n]
        vacc.append(vacc[-1] + math.hypot(q[0] - p[0], q[1] - p[1]))
    for k in range(n):
        kk = (k + 1) % n
        for c in range(4):
            cc = (c + 1) % 4
            f = b.faces.new((V[k][c], V[k][cc], V[kk][cc], V[kk][c]))
            f.material_index = names.index(prof[k][2])
            # UV: u kenar boyunca (metre, kenarın ortası 0), v profil boyunca (metre)
            for lp, (pk, pc, vv) in zip(f.loops, ((k, c, vacc[k]), (k, cc, vacc[k]), (kk, cc, vacc[k + 1]),
                                                  (kk, c, vacc[k + 1]))):
                lp[uvl].uv = ((1.0 if pc == cc else -1.0) * (H + prof[pk][0]), vv)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    md.add(b, mats, None, 40 if hi else 30)
    mk = H + (KOSE[0] + KOSE[1]) / 2.0
    sk = KOSE[1] - KOSE[0]
    for sx, sz in corners:
        md.add(rbox((sk, 2 * KOSE[2], sk), 0.015 if hi else 0.0, 3, 0.004 if hi else 0.0), mats[0],
               Tr(sx * mk, 0.0, sz * mk), 35 if hi else None)
    return md.finish()


def sekizgen(a, c):
    """a kenarlı, köşeleri c kadar pahlı kare"""
    h = a / 2.0
    return [(h - c, -h), (h, -h + c), (h, h - c), (h - c, h), (-h + c, h), (-h, h - c), (-h, -h + c), (-h + c, -h)]


def make_ayak():
    md = Model("kapi_ayak")
    md.add(prism(sekizgen(0.36, 0.04), 0.0, 0.008), mat("taban", (0.03, 0.03, 0.032), rough=0.7, metal=0.3),
           None, None)
    md.add(lathe([(0.030, 0.008), (0.030, 1.0), (0.0, 1.0)], 12),
           mat("ayak", (0.06, 0.06, 0.065), rough=0.45, metal=0.6), None, 40)
    return md.finish()


# ------------------------------------------------------------------ pist, ağ, bayrak
def make_pist():
    Mp = mat("pist", (0.055, 0.057, 0.06), rough=0.9)
    Mi = mat("isaret", (0.85, 0.85, 0.83), rough=0.6)
    Ml = mat("led", (0.9, 0.9, 0.9), rough=0.4, emit=(1.0, 1.0, 1.0), strength=3.0)
    md = Model("kalkis_pisti")
    md.add(rbox((2.2, 2.2, 0.03), 0.012, 2, 0.01), Mp, Tr(0.0, 0.0, 0.015), 35, 1.0)
    harf = [(-0.45, -0.35), (-0.45, -0.19), (-0.08, -0.19), (-0.08, 0.19), (-0.45, 0.19), (-0.45, 0.35),
            (0.45, 0.35), (0.45, 0.19), (0.08, 0.19), (0.08, -0.19), (0.45, -0.19), (0.45, -0.35)]
    md.add(flat(harf, 0.032), Mi, None, None)
    b = new_bm()
    ic = [b.verts.new((x, y, 0.0318)) for x, y in circle(0.80, 96)]
    dis = [b.verts.new((x, y, 0.0318)) for x, y in circle(0.88, 96)]
    for i in range(96):
        b.faces.new((ic[i], dis[i], dis[(i + 1) % 96], ic[(i + 1) % 96]))
    md.add(b, Mi, None, None)
    md.add(flat(rect(2.04, 2.04), 0.0316, [rect(1.96, 1.96)]), Mi, None, None)
    for sx in (1, -1):
        for sy in (1, -1):
            md.add(rbox((0.12, 0.12, 0.02), 0.008, 1), Mp, Tr(sx * 0.95, sy * 0.95, 0.040), 30)
            md.add(lathe([(0.042, 0.0), (0.038, 0.006), (0.0, 0.0075)], 12), Ml, Tr(sx * 0.95, sy * 0.95, 0.050), 50)
    return md.finish()


def make_ag():
    Md = mat("direk", (0.55, 0.56, 0.58), rough=0.4, metal=0.8)
    Mh = mat("halat", (0.03, 0.03, 0.03), rough=0.8)
    Ma = mat("ag", (1.0, 1.0, 1.0), rough=0.8, two_sided=True)
    tex(Ma, image("ag", AG), "Base Color", alpha="MASK")
    md = Model("ag_parcasi")
    for x in (-3.0, 3.0):
        md.add(lathe([(0.040, 0.0), (0.040, 3.05), (0.033, 3.08), (0.0, 3.08)], 10), Md, Tr(x, 0.0, 0.0), 40)
        md.add(prism(sekizgen(0.24, 0.03), 0.0, 0.012), Md, Tr(x, 0.0, 0.0), None)
    b = new_bm()
    nu, nv, x0, z0, z1 = 6, 2, 2.96, 0.03, 3.0
    G = [[b.verts.new((-x0 + 2 * x0 * i / nu, 0.03 * math.sin(math.pi * i / nu) * math.sin(math.pi * j / nv),
                       z0 + (z1 - z0) * j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            b.faces.new((G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]))

    def ag_uv(bb, uvl):
        for f in bb.faces:
            for lp in f.loops:
                lp[uvl].uv = (lp.vert.co.x / AG_KARO, lp.vert.co.z / AG_KARO)

    md.add(b, Ma, None, 40, ag_uv)
    for z in (z0, z1):
        md.add(sweep([(-2.97, 0.0, z), (2.97, 0.0, z)], circle(0.006, 6)), Mh, None, 50)
    return md.finish()


def make_bayrak():
    Mb = mat("bayrak", (0.92, 0.22, 0.06), rough=0.7, two_sided=True)
    Md = mat("direk", (0.75, 0.75, 0.78), rough=0.35, metal=0.3)
    Mt = mat("taban", (0.03, 0.03, 0.032), rough=0.7)
    md = Model("bayrak")
    ust = ((0.0, 2.15), (0.0, 2.52), (0.22, 2.82), (0.62, 2.80))       # direğin kıvrılan ucu (x, z)
    serbest = ((0.20, 0.72), (0.58, 1.15), (0.76, 2.25), (0.62, 2.80))   # bayrağın serbest kenarı
    yay = bezier(*ust, 8)
    yol = [(0.0, 0.0, 0.10)] + [(x, 0.0, z) for x, z in yay]
    olcek = [0.012 - 0.005 * max(0.0, (i - 1) / (len(yol) - 2)) for i in range(len(yol))]
    md.add(sweep(yol, circle(1.0, 6), scales=olcek), Md, None, 50)
    # Kumaş: dört kenarı verilen Coons yaması (sol kenar direğin düz kısmı, üst kenar kıvrımı)
    nu, nv = 6, 10
    P00, P01, P10, P11 = Vector((0, 0, 0.78)), Vector((0, 0, 2.15)), Vector((0.20, 0, 0.72)), Vector((0.62, 0, 2.80))
    T_ = [Vector((x, 0, z)) for x, z in bezier(*ust, nu)]
    R_ = [Vector((x, 0, z)) for x, z in bezier(*serbest, nv)]
    b = new_bm()
    uvl = b.loops.layers.uv.active
    G = []
    for j in range(nv + 1):
        v = j / nv
        row = []
        for i in range(nu + 1):
            u = i / nu
            Lv, Bu = P00.lerp(P01, v), P00.lerp(P10, u)
            p = (1 - u) * Lv + u * R_[j] + (1 - v) * Bu + v * T_[i] - (
                (1 - u) * (1 - v) * P00 + u * (1 - v) * P10 + (1 - u) * v * P01 + u * v * P11)
            p.y = 0.07 * u * (1.0 - v ** 3) * math.sin(math.pi * (1.5 * v + 0.15))   # rüzgârda dalga
            row.append(b.verts.new(p))
        G.append(row)
    for j in range(nv):
        for i in range(nu):
            f = b.faces.new((G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]))
            for lp, (ui, vj) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                lp[uvl].uv = (ui / nu, vj / nv)
    md.add(b, Mb, None, 45)
    for a in (0, 90):
        md.add(rbox((0.70, 0.06, 0.035)), Mt, Rz(a) @ Tr(0.0, 0.0, 0.0175), None)
    md.add(lathe([(0.035, 0.035), (0.035, 0.14), (0.018, 0.16), (0.0, 0.16)], 8), Mt, None, 40)
    return md.finish()


# ------------------------------------------------------------------ önizleme
def onizleme(yol):
    reset()
    sc = bpy.context.scene
    col = sc.collection

    def yukle(fname):
        once = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, fname))
        o = next(o for o in bpy.data.objects if o not in once and o.type == "MESH")
        o.hide_render = True
        o.hide_viewport = True
        return o

    def koy(src, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), parent=None):
        c = bpy.data.objects.new(src.name + "_k", src.data)
        col.objects.link(c)
        c.location, c.rotation_euler, c.scale = loc, rot, scale
        c.parent = parent
        return c

    g0, g1 = yukle("drone_lod0.glb"), yukle("drone_lod1.glb")
    p0, p0t = yukle("pervane_lod0.glb"), yukle("pervane_ters_lod0.glb")
    p1, p1t = yukle("pervane_lod1.glb"), yukle("pervane_ters_lod1.glb")
    disk = yukle("pervane_disk.glb")
    kapi, ayak = yukle("kapi_cerceve_lod0.glb"), yukle("kapi_ayak.glb")
    pist, ag, bayrak = yukle("kalkis_pisti.glb"), yukle("ag_parcasi.glb"), yukle("bayrak.glb")
    yer = 0.03 - SINIR["drone_lod0.glb"]["min"][1]   # TPU ayaklar pistin üstüne değsin

    def drone(govde, cw, ccw, loc, yaw, disk_=None):
        kok = bpy.data.objects.new("drone", None)
        col.objects.link(kok)
        kok.location, kok.rotation_euler = loc, (0.0, 0.0, math.radians(yaw))
        koy(govde, parent=kok)
        for k, ((x, y, z), s) in enumerate(zip(BILGI["pervane_merkezleri"], BILGI["pervane_yonleri"])):
            koy(disk_ or (cw if s > 0 else ccw), (x, -z, y), (0.0, 0.0, math.radians(37 * k + 11)), parent=kok)
        return kok

    # Önde pistin üstünde izlenen drone (yakın plan, 3/4) ve yanında kalabalık drone'u
    koy(pist, (0.30, 0.50, 0.0), (0.0, 0.0, math.radians(90)))
    drone(g0, p0, p0t, (0.0, 0.0, yer), -128.0)
    drone(g1, p1, p1t, (0.62, 0.80, yer), -62.0)
    # Arkada kapı: açıklığın ortası 1,7 m yüksekte, iki ayak üstünde; önünde boyut için diskli bir drone
    kc, kyaw = Vector((1.2, 13.0, 1.7)), 12.0
    kok = bpy.data.objects.new("kapi", None)
    col.objects.link(kok)
    kok.location, kok.rotation_euler = kc, (0.0, 0.0, math.radians(kyaw))
    koy(kapi, parent=kok)
    alt = -SINIR["kapi_cerceve_lod0.glb"]["min"][1]
    for sx in (1, -1):
        koy(ayak, (sx * AYAK_X, 0.0, -kc.z), scale=(1.0, 1.0, kc.z - alt), parent=kok)
    on = Vector((math.sin(math.radians(kyaw)), -math.cos(math.radians(kyaw)), 0.0))
    drone(g0, p0, p0t, kc + on * 1.1 - Vector((0.25, 0.0, 0.12)), kyaw + 90.0, disk)
    for x in (-9.0, -3.0, 3.0, 9.0):
        koy(ag, (x, 22.0, 0.0))
    koy(bayrak, (-3.4, 10.5, 0.0), (0.0, 0.0, math.radians(-25)))
    koy(bayrak, (5.6, 12.5, 0.0), (0.0, 0.0, math.radians(205)))
    koy(pist, (-3.6, 7.0, 0.0), (0.0, 0.0, math.radians(15)))
    # zemin: çim saha
    zm = bpy.data.meshes.new("zemin")
    bz = bmesh.new()
    bmesh.ops.create_grid(bz, x_segments=1, y_segments=1, size=400.0)
    bz.to_mesh(zm)
    bz.free()
    z = bpy.data.objects.new("zemin", zm)
    col.objects.link(z)
    zmat = bpy.data.materials.new("zemin")
    nt = zmat.node_tree
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (0.030, 0.050, 0.020, 1.0)
    ramp.color_ramp.elements[1].color = (0.075, 0.105, 0.040, 1.0)
    karis = nt.nodes.new("ShaderNodeMath")
    karis.operation = "MULTIPLY_ADD"
    karis.inputs[1].default_value = 0.6
    ince = nt.nodes.new("ShaderNodeTexNoise")
    ince.inputs["Scale"].default_value = 90.0
    kaba = nt.nodes.new("ShaderNodeTexNoise")
    kaba.inputs["Scale"].default_value = 0.6
    nt.links.new(ince.outputs["Fac"], karis.inputs[0])
    nt.links.new(kaba.outputs["Fac"], karis.inputs[2])
    nt.links.new(karis.outputs[0], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf(zmat).inputs["Base Color"])
    bsdf(zmat).inputs["Roughness"].default_value = 0.95
    zm.materials.append(zmat)
    # gökyüzü ve güneş
    w = bpy.data.worlds.new("gok")
    sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    try:
        sky = w.node_tree.nodes.new("ShaderNodeTexSky")
        sky.sky_type = "MULTIPLE_SCATTERING"
        sky.sun_elevation = math.radians(40.0)
        sky.sun_rotation = math.radians(130.0)
        sky.sun_disc = False
        sky.aerosol_density = 2.0
        w.node_tree.links.new(sky.outputs["Color"], bg.inputs["Color"])
        bg.inputs["Strength"].default_value = 0.13
    except Exception as e:   # gökyüzü dokusu yoksa düz renk
        print("gökyüzü dokusu kullanılamadı:", e)
        bg.inputs["Color"].default_value = (0.45, 0.58, 0.78, 1.0)
        bg.inputs["Strength"].default_value = 0.6
    gl = bpy.data.lights.new("gunes", "SUN")
    gl.energy = 4.5
    gl.angle = math.radians(1.5)
    go = bpy.data.objects.new("gunes", gl)
    col.objects.link(go)
    go.rotation_euler = (0.0, math.radians(52.0), math.radians(-150.0))
    cam = bpy.data.cameras.new("kamera")
    cam.lens = 30.0
    cam.clip_start = 0.02
    co = bpy.data.objects.new("kamera", cam)
    col.objects.link(co)
    co.location = Vector((-0.12, -0.92, 0.31))
    co.rotation_euler = (Vector((0.50, 9.3, -0.85)) - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1600, 900, 100
    sc.eevee.taa_render_samples = 64
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = os.path.abspath(yol)
    os.makedirs(os.path.dirname(os.path.abspath(yol)), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print("ÖNİZLEME:", os.path.abspath(yol))


# ------------------------------------------------------------------ üretim
KARBON_RENK, KARBON_NORMAL = karbon_dizileri()
DISK = disk_dizisi()
AG = ag_dizisi()
BILGI["pervane_yonleri"] = [1, -1, -1, 1]   # Betaflight varsayılanı ("props in"): ön sol CW, ön sağ CCW

for fname, builder, kw in (
        ("drone_lod0.glb", lambda: make_drone(0), {"tangents": True}),
        ("drone_lod1.glb", lambda: make_drone(1), {}),
        ("pervane_lod0.glb", lambda: make_pervane(0), {}),
        ("pervane_lod1.glb", lambda: make_pervane(1), {}),
        ("pervane_ters_lod0.glb", lambda: make_pervane(0, True), {}),
        ("pervane_ters_lod1.glb", lambda: make_pervane(1, True), {}),
        ("pervane_disk.glb", make_disk, {}),
        ("kapi_cerceve_lod0.glb", lambda: make_kapi(0), {}),
        ("kapi_cerceve_lod1.glb", lambda: make_kapi(1), {}),
        ("kapi_ayak.glb", make_ayak, {}),
        ("kalkis_pisti.glb", make_pist, {}),
        ("ag_parcasi.glb", make_ag, {}),
        ("bayrak.glb", make_bayrak, {})):
    reset()
    export(builder(), fname, **kw)

govde = SINIR["drone_lod0.glb"]
tum = {"min": list(govde["min"]), "max": list(govde["max"])}
for x, y, z in BILGI["pervane_merkezleri"]:   # pervane diskleri dahil
    for k, (a, b) in enumerate(((x - PERVANE_R, x + PERVANE_R), (y - 0.004, y + 0.004), (z - PERVANE_R, z + PERVANE_R))):
        tum["min"][k] = round(min(tum["min"][k], a), 4)
        tum["max"][k] = round(max(tum["max"][k], b), 4)
drone_bilgi = {
    "aciklama": "Godot koordinatı: ön +X, yukarı +Y, sağ +Z; metre. Orijin kütle merkezi. Üretici: "
                "tools/blender/drone_varliklari.py",
    "kutle_kg": round((_m + BATARYA_G) / 1000.0, 3),
    "motor_capraz_mesafe": CAPRAZ,
    "pervane_adlari": ["on_sol", "on_sag", "arka_sol", "arka_sag"],
    "pervane_merkezleri": BILGI["pervane_merkezleri"],
    "pervane_yonleri": BILGI["pervane_yonleri"],
    "pervane_yonu_aciklama": "+1: üstten bakınca saat yönünde (CW), Godot'da rotate_y(-hiz * dt); bu göbeklere "
                             "pervane_lod0/1.glb konur. -1: saat yönünün tersine (CCW), rotate_y(+hiz * dt); bu "
                             "göbeklere aynalı pervane_ters_lod0/1.glb konur. Pervane ve disk dosyalarının orijini "
                             "göbek merkezidir, dönme ekseni +Y.",
    "pervane_yaricap": round(PERVANE_R, 4),
    "pervane_hatve": PERVANE_HATVE,
    "pervane_gobek_yuksekligi": GOBEK_H,
    "pervane_disk": "pervane_disk.glb: pervaneyle aynı yarıçap, göbek dahil, alfa BLEND; hızlı dönerken pervane "
                    "yerine (aynı merkeze) gösterilir",
    "fpv_kamera": BILGI["fpv_kamera"],
    "aksiyon_kamera_egim_derece": BILGI["aksiyon_kamera_egim_derece"],
    "govde_sinir_kutusu": govde,
    "sinir_kutusu": tum,
    "yerde_orijin_yuksekligi": round(-govde["min"][1], 4),   # TPU ayaklar zemine değerken orijinin yüksekliği
    "kutle_tablosu_g": {k[0]: k[1] for k in KUTLE} | {"batarya, ped ve kayışlar": BATARYA_G},
    "ucgen": {k: v for k, v in UCGEN.items() if k.startswith(("drone", "pervane"))},
    "malzemeler": {
        "drone_lod0": ["karbon", "motor", "bakir", "metal", "pcb", "plastik", "konnektor", "batarya", "kayis",
                       "kamera", "lens", "anten", "led", "renk"],
        "drone_lod1": ["karbon", "motor", "batarya", "kayis", "kamera", "lens", "anten", "led", "renk"],
        "renk": "takım/oyuncu rengi alan TPU parçalar (motor tamponları ve ayakları, aksiyon kamerası yuvası, ön "
                "tampon, anten yuvası)",
        "led": "ışıyan, beyaz (güç 3): kolların altındaki şeritler ve arka LED; rengini oyun verir",
        "karbon": "512 piksellik karbon örgü dokusu (lod0'da ayrıca normal haritası); 24 mm'de bir tekrar eder",
    },
}
with open(os.path.join(OUT, "drone_bilgi.json"), "w") as f:
    json.dump(drone_bilgi, f, ensure_ascii=False, indent=2)

kc = SINIR["kapi_cerceve_lod0.glb"]
kapi_bilgi = {
    "aciklama": "Godot koordinatı, metre. Kapı açıklığın ortasında; açıklık X–Y düzleminde, uçuş yönü ±Z. "
                "Üretici: tools/blender/drone_varliklari.py",
    "aciklik": [KAPI_IC, KAPI_IC],
    "cerceve_kalinligi": KAPI_W,
    "cerceve_derinligi": KAPI_D,
    "dis_olcu": [KAPI_IC + 2 * KAPI_W, KAPI_IC + 2 * KAPI_W],
    "kose_bloklari": ("dış köşelerde %.2f m'lik bloklar; köşede dış ölçü %.2f m" % (
        KOSE[1] - KOSE[0], KAPI_IC + 2 * KOSE[1])).replace(".", ","),
    "sinir_kutusu": kc,
    "alt_kenar_y": kc["min"][1],
    "ayak": {
        "dosya": "kapi_ayak.glb",
        "x": [-round(AYAK_X, 4), round(AYAK_X, 4)],
        "z": 0.0,
        "yukseklik": 1.0,
        "olcekleme": "ayak zeminde (y = 0) durur ve Y'de (kapı merkezi y + alt_kenar_y) katına ölçeklenir; alt "
                     "köşe bloklarının altına girer",
        "boru_yaricap": 0.03,
        "taban": [0.36, 0.008, 0.36],
    },
    "malzemeler": {"kapi_cerceve": ["kapi", "bant", "led_kapi"], "kapi_ayak": ["taban", "ayak"],
                   "kalkis_pisti": ["pist", "isaret", "led"], "ag_parcasi": ["direk", "ag", "halat"],
                   "bayrak": ["direk", "bayrak", "taban"]},
    "led_kapi": "ışıyan, beyaz (güç 3); iç yüzde %.0f mm, ön ve arka yüzün iç kenarında %.0f mm şerit; rengini oyun verir"
                % (KAPI_LED_IC * 1000, KAPI_LED * 1000),
    "pist": {"dosya": "kalkis_pisti.glb", "boyut": [2.2, 2.2], "ust_y": 0.03,
             "led_konumlari": [[sx * 0.95, 0.05, sz * 0.95] for sx in (1, -1) for sz in (1, -1)],
             "sinir_kutusu": SINIR["kalkis_pisti.glb"]},
    "ag": {"dosya": "ag_parcasi.glb", "uzunluk": 6.0, "yukseklik": 3.0, "direk_x": [-3.0, 3.0],
           "doku_tekrari_m": AG_KARO,
           "not": "alfa MASK (eşik 0,5); uzaktan mipmap'le ipler incelir ve ağ silikleşir",
           "sinir_kutusu": SINIR["ag_parcasi.glb"]},
    "bayrak": {"dosya": "bayrak.glb", "yukseklik": round(SINIR["bayrak.glb"]["max"][1], 3),
               "sinir_kutusu": SINIR["bayrak.glb"]},
    "ucgen": {k: v for k, v in UCGEN.items() if not k.startswith(("drone", "pervane"))},
}
with open(os.path.join(OUT, "kapi_bilgi.json"), "w") as f:
    json.dump(kapi_bilgi, f, ensure_ascii=False, indent=2)
print("KÜTLE MERKEZİ z = %.4f m (kol altına göre), batarya x = %.4f m" % (Z_KM, X_BAT))
print("PERVANE MERKEZLERİ", BILGI["pervane_merkezleri"])
print("MODELLER HAZIR:", OUT)

if ONIZLEME:
    onizleme(ONIZLEME)
