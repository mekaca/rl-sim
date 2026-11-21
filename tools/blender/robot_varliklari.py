# NN-SIM · Robot Laboratuvarı 3D modelleri: dört bacaklı robot köpek (fizikteki dokuz katı parça) ve iç mekân
# robotik laboratuvarı (salon, zemin işaretleri, eşyalar)
# (Blender 5.x; her şey bu betikte üretilir, internetten hiçbir şey indirilmez)
#
# Üretilenler (glTF ikili, metre, +Y yukarı; hepsi verilen klasöre, oyunda shell/assets/modeller/):
#   robot_govde_lod0.glb    izlenen robotun gövdesi: fizikteki 0,50 × 0,12 × 0,24 m kutunun üstünde kabuk paneller
#                           (yuvarlatılmış üst kabuk, çevresinde "serit" kuşağı, yanlarda ve arkada LED oluğu), koyu
#                           şase, önde sensör başı (koyu cam vizör, stereo kameralar, yan kameralar, LED kaş, üstte
#                           küçük LIDAR kubbesi, çenede aşağı bakan derinlik kamerası), ön ve arka kauçuk tamponlar,
#                           arkada taşıma kolu, üstte batarya kapağı (mandal ve şarj LED'leri), iki yük rayı, IMU
#                           montaj pedi, iki anten; altta kızak plakası, yanlarda havalandırma kanatçıkları; dört kalça
#                           aktüatörü (ekseni Z, menteşeyle eş eksenli, soğutma kanatlı silindir)
#   robot_uyluk_lod0.glb    uyluk: üstte kalça göbeği (ekseni Z, menteşede), sivrilen kiriş (iki yanında "serit"
#                           şerit, arkası koyu, kablo kanalı), altta diz aktüatörü (ekseni Z, menteşede)
#   robot_baldir_lod0.glb   baldır: üstte diz çatalı (diz aktüatörünü iki yandan saran yanaklar ve köprü), ince
#                           sivrilen koyu baldır, ayak bileziği, kauçuk küre ayak (alt noktası y = −0,115)
#   robot_govde_lod1.glb, robot_uyluk_lod1.glb, robot_baldir_lod1.glb   kalabalık (64 robot, MultiMesh) için
#                           sade sürümler (her biri ≤ 600 üçgen), aynı malzeme adları, aynı siluet
#   robot_imu.glb           açılıp kapanabilen denge sensörü (IMU) modülü: taban plakası, eloksal kutu, yön oku,
#                           durum LED'i, kablo soketi; orijin alt yüzün ortası
#   robot_yuk.glb           sırtta taşınan yük: sert kasa (kapak, kaburgalar, mandallar, sap), yük raylarına oturan
#                           kızaklar, raylara kancalanan iki kayış; orijin alt yüzün ortası
#   robot_bilgi.json        her parçanın orijini, sınır kutusu, menteşe noktaları (parçanın kendi ekseninde),
#                           IMU ve yük bağlantı noktaları, fizik ölçüleri, poz sırası, varsayılan duruşun dokuz pozu,
#                           kamera önerileri (takip, yan, robotun gözü, vitrin), üçgen sayıları, malzemeler
#   lab_*.glb, lab_bilgi.json   laboratuvar salonu, zemin işaretleri ve eşyalar (ayrıntı aşağıda, "LABORATUVAR")
#
# Eksenler: Blender'da ön +X, sol +Y, yukarı +Z. glTF'e +Y yukarı aktarılır; oyunda (Godot) ön +X, yukarı +Y,
# sağ +Z olur (Blender'daki −Y). Fizik (core/nnsim-envs/src/quadruped_env.rs, Rapier) Godot'la aynı eksenleri
# kullanır: her parçanın orijini fizik gövdesinin merkezidir, oyun parçayı fizik gövdesinin konumuna ve dönüşüne
# koyar. Gövde kutusu 0,50 × 0,12 × 0,24 m; kalça menteşeleri gövdenin alt yüzünde (±0,20, −0,06, ±0,14);
# uyluk kapsülü yarı boy 0,09, yarıçap 0,03 (kalça menteşesi yerel (0, +0,09, 0), diz (0, −0,09, 0)); baldır
# kapsülü yarı boy 0,09, yarıçap 0,025 (diz menteşesi (0, +0,09, 0), ayak teması (0, −0,115, 0)). Kalça ve diz Z
# ekseni çevresinde döner; varsayılan duruş kalça −0,4, diz +0,8 rad. Uyluk ve baldır kendi Z = 0 düzlemine göre
# simetriktir: dört bacakta da aynı dosya, aynalamadan kullanılır.
#
# Her model tek bir nesnede birleştirilir; yüzeyler malzeme adlarıyla ayrılır, oyun bunları adla bulur:
#   robot   "govde" (ana boya; oyun renklendirebilir), "serit" (vurgu kuşağı ve uyluk şeritleri; oyun her robota
#           ayrı renk verir), "metal", "koyu" (şase, eklemler, baldır), "kaucuk" (ayaklar, tamponlar, sap),
#           "kamera" (vizör, mercekler, LIDAR penceresi), "led" (ışıyan; oyun yürürken yeşil, düşünce kırmızı yapar)
#   yük     "yuk" (kasa), "kayis", "metal", "koyu"
#
# Çalıştırma (ikinci ve üçüncü argüman isteğe bağlı: Eevee önizlemeleri, 1600 × 900; "-" verilirse atlanır):
#   nice -n 10 /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/robot_varliklari.py -- shell/assets/modeller \
#       reports/ekran/robot_onizleme.png reports/ekran/lab_onizleme.png
#   Ek bayraklar: --sadece=robot ya da --sadece=lab (yalnızca o grup üretilir), --gecici=<klasör> (önizleme ara
#   görüntüleri), --dogrula (hiçbir şey üretmez: klasördeki glb dosyalarını temiz oturumda yeniden içe aktarır,
#   üçgen sayılarını ve sınır kutularını bilgi dosyalarıyla karşılaştırır, robotu yalnızca bilgi dosyasındaki
#   orijin ve menteşe noktalarından varsayılan duruşta kurup ayakların zemine değdiğini ve eklem açıları boyunca
#   parçaların birbirine girmediğini denetler), --rapor=<json> (doğrulama sonucunu da bu dosyaya yazar)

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
BAYRAK = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in _A if a.startswith("--"))
ARGS = [a for a in _A if not a.startswith("--")]
OUT = ARGS[0] if ARGS else "/tmp/nnsim_modeller"
ONIZLEME_ROBOT = ARGS[1] if len(ARGS) > 1 else None
ONIZLEME_LAB = ARGS[2] if len(ARGS) > 2 else None
SADECE = BAYRAK.get("sadece")
DOGRULA = "dogrula" in BAYRAK
GECICI = BAYRAK.get("gecici") or (tempfile.mkdtemp(prefix="nnsim_robot_")   # önizleme ara görüntüleri
                                  if (ONIZLEME_ROBOT or ONIZLEME_LAB) and not DOGRULA else None)
os.makedirs(OUT, exist_ok=True)

UCGEN = {}      # dosya → üçgen sayısı
SINIR = {}      # dosya → Godot koordinatında sınır kutusu
MALZ = {}       # dosya → malzeme adları
BOYUT = {}      # dosya → bayt
BILGI = {}      # ölçüler (önizleme ve bilgi dosyaları için)
SINIR_UCGEN = {"robot_govde_lod1.glb": 600, "robot_uyluk_lod1.glb": 600, "robot_baldir_lod1.glb": 600,
               "robot_imu.glb": 700, "robot_yuk.glb": 1800}
ROBOT_UCGEN_SINIRI = 25000      # izlenen robot: gövde + 4 uyluk + 4 baldır (+ IMU)
ESYA_UCGEN_SINIRI = 8000        # her laboratuvar eşyası
TOPLAM_BOYUT_SINIRI = 20 * 1024 * 1024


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
Y_EKSEN = Rx(-90)             # lathe'in Z ekseni → +Y (göbek ve aktüatörler)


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
    """numpy dizisinden (satır 0 alt kenar, RGBA ya da RGB, 0–1; renkler sRGB) dosyaya gömülecek görüntü"""
    h, w = rgba.shape[:2]
    if rgba.shape[2] == 3:
        rgba = np.concatenate([rgba, np.ones((h, w, 1), np.float32)], axis=2)
        img = bpy.data.images.new(name, w, h, alpha=False)
    else:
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
    """Yükseklik haritasından (döşenir) OpenGL düzeninde normal haritası (RGB)"""
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5
    nx, ny = -K * dx, -K * dy
    L = np.sqrt(nx * nx + ny * ny + 1.0)
    n = np.ones(h.shape + (3,), np.float32)
    n[..., 0] = nx / L * 0.5 + 0.5
    n[..., 1] = ny / L * 0.5 + 0.5
    n[..., 2] = 1.0 / L * 0.5 + 0.5
    return n


def gurultu(n, olcek, tohum, oktav=4, m=None):
    """Döşenebilir değer gürültüsü (0–1), n × m (m verilmezse kare)"""
    m = n if m is None else m
    rng = np.random.default_rng(tohum)
    out = np.zeros((n, m), np.float32)
    top = 0.0
    for o in range(oktav):
        k = olcek * 2 ** o
        g = rng.random((k, k)).astype(np.float32)
        ty, tx = np.arange(n) / n * k, np.arange(m) / m * k
        y0, x0 = np.floor(ty).astype(int), np.floor(tx).astype(int)
        fy, fx = ty - y0, tx - x0
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        y1, x1 = (y0 + 1) % k, (x0 + 1) % k
        y0, x0 = y0 % k, x0 % k
        a = g[y0][:, x0] * (1 - fx)[None, :] + g[y0][:, x1] * fx[None, :]
        b = g[y1][:, x0] * (1 - fx)[None, :] + g[y1][:, x1] * fx[None, :]
        out += (a * (1 - fy)[:, None] + b * fy[:, None]) * 0.5 ** o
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


def rrect_ek(x0, x1, y0, y1, r, n=4, ekx=(), eky=()):
    """rrect gibi (saat yönünün tersine), ayrıca düz kenarlara ara noktalar: ekx x'e paralel kenarlara (y = y0
    ve y = y1), eky y'ye paralel kenarlara (x = x1 ve x = x0). Aynı n, ekx, eky ile çağrılan halkaların nokta sayısı
    ve sırası aynıdır; malzeme kenar kenar atanabilir"""
    pts = []

    def yay(cx, cy, a0):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))

    yay(x1 - r, y0 + r, -90)
    pts += [(x1, y) for y in sorted(eky)]
    yay(x1 - r, y1 - r, 0)
    pts += [(x, y1) for x in sorted(ekx, reverse=True)]
    yay(x0 + r, y1 - r, 90)
    pts += [(x0, y) for y in sorted(eky, reverse=True)]
    yay(x0 + r, y0 + r, 180)
    pts += [(x, y0) for x in sorted(ekx)]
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


def boru(p0, p1, r0, r1=None, seg=8, kapak=True, phase=0.0):
    """p0'dan p1'e konik boru"""
    r1 = r0 if r1 is None else r1
    b = lathe([(0.0, 0.0), (r0, 0.0), (r1, 1.0), (0.0, 1.0)] if kapak else [(r0, 0.0), (r1, 1.0)], seg, phase=phase)
    d = Vector(p1) - Vector(p0)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    M = Tr(*p0) @ q.to_matrix().to_4x4() @ Sc(1.0, 1.0, d.length)
    bmesh.ops.transform(b, matrix=M, verts=b.verts)
    return b


def cubuk(p0, p1, a, b=None, up=(0, 0, 1)):
    """p0–p1 arasında a × b kesitli dikdörtgen çubuk; kesitin a kenarı yatay (up'a dik), b kenarı up yönüne yakın"""
    b = a if b is None else b
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    L = d.length
    x = d / L
    u = Vector(up)
    if abs(x.dot(u)) > 0.99:
        u = Vector((1, 0, 0)) if abs(x.x) < 0.9 else Vector((0, 1, 0))
    y = u.cross(x).normalized()
    z = x.cross(y)
    M = Matrix(((x.x, y.x, z.x, p0.x), (x.y, y.y, z.y, p0.y), (x.z, y.z, z.z, p0.z), (0, 0, 0, 1)))
    bm = kutu(0.0, L, -a / 2, a / 2, -b / 2, b / 2)
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return bm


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


def yuvarla_yol(noktalar, r, n=4):
    """Kırık çizginin iç köşelerini r yarıçaplı yaylarla yuvarlar (borular, kollar, kayışlar)"""
    P = [Vector(p) for p in noktalar]
    out = [P[0]]
    for i in range(1, len(P) - 1):
        a, b, c = P[i - 1], P[i], P[i + 1]
        u, v = (a - b).normalized(), (c - b).normalized()
        aci = u.angle(v)
        if aci > math.pi - 1e-3:
            out.append(b)
            continue
        d = min(r / math.tan(aci / 2), (a - b).length * 0.5, (c - b).length * 0.5)
        p0, p2 = b + u * d, b + v * d
        for k in range(n + 1):
            t = k / n
            out.append((1 - t) ** 2 * p0 + 2 * t * (1 - t) * b + t * t * p2)
    out.append(P[-1])
    return [tuple(p) for p in out]


def katman(seviyeler, plan, malz, alt=0, ust=0):
    """Yatay halkalardan (alttan üste) kapalı cisim. seviyeler: [(z, ofset, etiket)]; plan(ofset, z) → halka
    noktaları (saat yönünün tersine, her seviyede aynı sayıda); malz(etiket, p, q) → o seviyeden bir üstüne uzanan
    şeritte p–q kenarının malzeme sırası; alt/ust: kapakların malzeme sırası (None: kapak yok)"""
    b = new_bm()
    rings = [[b.verts.new((x, y, z)) for x, y in plan(o, z)] for z, o, _ in seviyeler]
    n = len(rings[0])
    for k in range(len(rings) - 1):
        A, B = rings[k], rings[k + 1]
        for i in range(n):
            j = (i + 1) % n
            f = b.faces.new((A[i], A[j], B[j], B[i]))
            f.material_index = malz(seviyeler[k][2], A[i].co, A[j].co)
    if alt is not None:
        f = b.faces.new(rings[0][::-1])
        f.material_index = alt
    if ust is not None:
        f = b.faces.new(rings[-1])
        f.material_index = ust
    return b


def yuvarlak_seviyeler(z0, z1, r_alt, r_ust, n_alt, n_ust, ara=(), etiket="govde"):
    """z0–z1 arasında katman seviyeleri: altta r_alt, üstte r_ust yarıçaplı yuvarlatma (n_* adım) ve araya
    eklenen düz seviyeler [(z, ofset, etiket)]; her seviyenin etiketi kendisinden yukarı uzanan şeridindir"""
    s = []
    for k in range(n_alt + 1):
        a = math.pi / 2 * k / max(n_alt, 1)
        s.append((z0 + r_alt * (1 - math.cos(a)), r_alt * (1 - math.sin(a)), etiket))
    s += [tuple(a) for a in ara]
    for k in range(n_ust + 1):
        a = math.pi / 2 * k / max(n_ust, 1)
        s.append((z1 - r_ust + r_ust * math.sin(a), r_ust * (1 - math.cos(a)), etiket))
    s.sort(key=lambda t: t[0])
    out = []
    for t in s:   # aynı yükseklikte iki seviye olmasın
        if out and abs(out[-1][0] - t[0]) < 1e-6:
            continue
        out.append(t)
    return out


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


def export(o, filename, tangents=False, jpeg=False):
    for x in bpy.context.scene.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    path = os.path.join(OUT, filename)
    opts = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                export_texcoords=True, export_normals=True, export_tangents=tangents, export_animations=False,
                export_image_format="JPEG" if jpeg else "AUTO", export_jpeg_quality=90)
    bpy.ops.export_scene.gltf(**{k: v for k, v in opts.items() if k in EXPORT_OPTS or k == "filepath"})
    n = tris(o)
    UCGEN[filename] = n
    SINIR[filename] = sinir(o)
    MALZ[filename] = [m.name for m in o.data.materials]
    BOYUT[filename] = os.path.getsize(path)
    print("DIŞA AKTARILDI %-30s %6d üçgen %7.0f KB  %s" % (filename, n, BOYUT[filename] / 1024,
                                                         ",".join(MALZ[filename])))
    sn = SINIR_UCGEN.get(filename, ESYA_UCGEN_SINIRI if filename.startswith("lab_") and filename not in
                         ("lab_salon.glb", "lab_zemin_isaretleri.glb") else 10 ** 9)
    if n > sn:
        raise SystemExit("ÜÇGEN SINIRI AŞILDI: %s %d > %d" % (filename, n, sn))


# ================================================================== ROBOT
# Fizik (core/nnsim-envs/src/quadruped_env.rs) Godot ekseninde; burada Blender ekseninde (x ileri, y sol, z yukarı)
GOVDE_YARI = (0.25, 0.12, 0.06)            # gövde kutusu yarı ölçüleri (Blender x, y, z)
GOVDE_YOGUNLUK, UYLUK_YOGUNLUK, BALDIR_YOGUNLUK = 350.0, 800.0, 700.0
KALCA_X, KALCA_Y, KALCA_Z = 0.20, 0.14, -0.06   # kalça menteşeleri (±x, ±y, z), gövde merkezine göre
UYLUK_YARI, UYLUK_R = 0.09, 0.03
BALDIR_YARI, BALDIR_R = 0.09, 0.025
AYAK_Z = -(BALDIR_YARI + BALDIR_R)         # baldırda ayak teması (kapsülün alt ucu)
KALCA_ACI, DIZ_ACI = -0.4, 0.8             # varsayılan duruş (rad, fizikte Z çevresinde)
KALCA_SINIR, DIZ_SINIR = (-1.2, 1.2), (-0.2, 2.2)
BASLANGIC_H = (GOVDE_YARI[2] + 2 * UYLUK_YARI * math.cos(KALCA_ACI) +
               2 * BALDIR_YARI * math.cos(KALCA_ACI + DIZ_ACI) + BALDIR_R + 0.005)   # fizik: start_height
AYAKTA_H = BASLANGIC_H - 0.005             # ayaklar yere değerken gövde merkezinin yüksekliği
# Fizikteki bacak sırası (sx, sz: Godot/fizik): ön sağ, ön sol, arka sağ, arka sol; pozlarda her bacak için
# önce uyluk, sonra baldır gelir
BACAKLAR = [("on_sag", 1, 1), ("on_sol", 1, -1), ("arka_sag", -1, 1), ("arka_sol", -1, -1)]

# Kabuk ve baş (Blender gövde ekseni)
KABUK = dict(x0=-0.238, x1=0.178, y=0.119, z0=-0.020, z1=0.060, r_plan=0.040, r_ust=0.022, r_alt=0.005)
SERIT_Z = (-0.010, -0.002)                 # gövdeyi ve başı saran vurgu kuşağı
OLUK_Z = (0.0295, 0.0365)                  # LED oluğu (yanlarda x = ±0,13 arası ve arkada |y| < 0,05 ışır)
OLUK_D = 0.0015
LED_X, LED_ARKA_Y = 0.13, 0.05
KAFA = dict(x0=0.150, y=0.088, z0=-0.018, z1=0.050, r_plan=0.028, r_ust=0.016, r_alt=0.004)
VIZOR = dict(x=0.2900, y=0.075, z0=0.000, z1=0.032)
MERCEK = dict(y=0.046, z=0.016)            # stereo kameralar (iki göz arası 0,092 m)
LIDAR = (0.222, 0.0, 0.050)
AKTUATOR = dict(r=0.037, y0=0.066, y1=0.1105)   # kalça aktüatörü: yarıçap, iç ve dış yüz (|y|)
GOBEK = dict(r=0.033, y=0.0265)             # uyluğun kalça göbeği (yarıçap, |y|)
DIZ_TAMBUR = dict(r=0.032, y=0.028)         # uyluğun diz aktüatörü
YANAK = dict(r=0.026, y0=0.0285, y1=0.0335)  # baldırın diz çatalı yanakları
AYAK_R = BALDIR_R                           # ayak küresi: merkez (0, 0, −0,09), alt nokta z = −0,115
IMU_YERI = (0.120, 0.0, 0.0615)             # IMU modülünün alt yüzünün ortası (gövde ekseninde, ped üstü)
YUK_YERI = (-0.050, 0.0, 0.066)             # yükün alt yüzünün ortası (yük raylarının üstü)
RAY = dict(x0=-0.175, x1=0.075, y=0.070, w=0.012, h=0.006)
KAPAK = dict(x0=-0.1645, x1=0.0595, y=0.0535)  # batarya kapağı


def robot_malzemeleri():
    return dict(
        govde=mat("govde", (0.80, 0.81, 0.80), rough=0.36, coat=0.25),
        serit=mat("serit", (0.95, 0.40, 0.05), rough=0.42, coat=0.2),
        metal=mat("metal", (0.62, 0.63, 0.65), rough=0.3, metal=1.0),
        koyu=mat("koyu", (0.030, 0.032, 0.036), rough=0.5),
        kaucuk=mat("kaucuk", (0.022, 0.022, 0.022), rough=0.88),
        kamera=mat("kamera", (0.006, 0.008, 0.014), rough=0.06, coat=1.0),
        led=mat("led", (0.75, 1.0, 0.8), rough=0.4, emit=(0.25, 1.0, 0.45), strength=4.0),
    )


def kabuk_plani(n, arka=True):
    """Kabuğun planı; yanlarda LED şeridinin uçlarında, arka (ve ön) yüzde arka LED'in uçlarında ara noktalar"""
    K = KABUK

    def plan(o, z):
        return rrect_ek(K["x0"] + o, K["x1"] - o, -K["y"] + o, K["y"] - o, K["r_plan"] - o, n,
                        ekx=(-LED_X, LED_X), eky=(-LED_ARKA_Y, LED_ARKA_Y) if arka else ())
    return plan


def kafa_on_x(z):
    """Başın ön yüzü: çene (z < −0,006) geriye çekik, üstü dikey (vizör), tepesi yuvarlatılır"""
    return float(np.interp(z, [KAFA["z0"], -0.006, KAFA["z1"]], [0.282, VIZOR["x"], VIZOR["x"]]))


def kafa_plani(n):
    K = KAFA

    def plan(o, z):
        return rrect_ek(K["x0"] + o, kafa_on_x(z) - o, -K["y"] + o, K["y"] - o, K["r_plan"] - o, n)
    return plan


def mercek(md, M, T, r=0.0115, seg=20):
    """Kamera merceği: metal yuva ve koyu cam; T: merceğin oturduğu yüzeye dönüşüm (yerel +Z dışarı)"""
    md.add(lathe([(r, 0.0), (r, 0.0015), (r * 0.87, 0.0025), (r * 0.74, 0.0025), (r * 0.74, 0.0010)], seg),
           M["metal"], T, 40)
    md.add(lathe([(r * 0.74, 0.0010), (r * 0.52, 0.0018), (0.0, 0.0022)], seg), M["kamera"], T, 60)


def aktuator_kalca(md, M, s, x, hi):
    """Kalça aktüatörü: ekseni Y (fizikte Z), menteşenin üstünde; s = +1 sol (Blender +y), −1 sağ"""
    A = AKTUATOR
    T = Tr(x, 0.0, KALCA_Z) @ (AYNA_Y if s < 0 else Matrix.Identity(4)) @ Y_EKSEN
    if not hi:
        md.add(lathe([(0.0, A["y0"]), (A["r"], A["y0"]), (A["r"], A["y1"]), (0.0, A["y1"])], 6), M["koyu"], T, 30)
        return
    r = A["r"]
    prof = [(0.0, A["y0"]), (r - 0.007, A["y0"]), (r - 0.002, A["y0"] + 0.003), (r - 0.001, A["y0"] + 0.007)]
    for y in (0.0775, 0.0855, 0.0935):   # soğutma kanatları
        prof += [(r - 0.0012, y), (r, y + 0.0008), (r, y + 0.0042), (r - 0.0012, y + 0.005)]
    prof += [(r - 0.0012, 0.1015), (r, 0.102), (r, 0.104)]
    md.add(lathe(prof + [(r - 0.0015, 0.1045), (0.0, 0.1045)], 24), M["koyu"], T, 30)
    md.add(lathe([(0.0, 0.1045), (r - 0.0015, 0.1045), (r - 0.0015, 0.1075), (r - 0.0025, 0.1080),
                  (0.0, 0.1080)], 24), M["serit"], T, 30)
    md.add(lathe([(0.0, 0.1080), (r - 0.0030, 0.1080), (r - 0.0040, A["y1"]), (0.0, A["y1"])], 24), M["metal"], T, 30)


def make_govde(lod):
    """Gövde: orijin fizik kutusunun merkezi"""
    hi = lod == 0
    M = robot_malzemeleri()
    md = Model("robot_govde_lod%d" % lod)
    K = KABUK
    L = [M["govde"], M["serit"], M["koyu"], M["led"]]
    GOV, SER, KOY, LED = range(4)

    def kabuk_malz(etiket, p, q):
        xm, ym = (p.x + q.x) / 2, (p.y + q.y) / 2
        if etiket == "serit":
            return SER
        if etiket == "oluk":
            return KOY
        if etiket == "led":
            if (abs(ym) > 0.09 and abs(xm) < LED_X) or (xm < K["x0"] + 0.01 and abs(ym) < LED_ARKA_Y):
                return LED
            return KOY
        return GOV

    # ---- şase (koyu): kabuğun altında kalan gövde, alt yüz z = −0,059; ön kısmı başın altında daralır (köşesi
    # kabuğun yuvarlak ön köşesinden ve başın yanından taşmasın)
    for (x0, x1, yy) in ((-0.232, 0.150, 0.098), (0.140, 0.208, 0.085)):
        if hi:
            md.add(rbox((x1 - x0, 2 * yy, 0.086), 0.010, 2), M["koyu"], Tr((x0 + x1) / 2, 0.0, -0.016), 35)
        else:
            md.add(rbox((x1 - x0, 2 * yy, 0.086)), M["koyu"], Tr((x0 + x1) / 2, 0.0, -0.016), None)
    # ---- üst kabuk: katmanlı halkalar (alt kenarı yuvarlatılmış etek, kuşak, LED oluğu, yuvarlak üst kenar)
    if hi:
        ara = [(SERIT_Z[0], 0.0, "serit"), (SERIT_Z[1], 0.0, "govde"),
               (OLUK_Z[0], 0.0, "oluk"), (OLUK_Z[0] + 0.0005, OLUK_D, "led"), (OLUK_Z[1] - 0.0005, OLUK_D, "oluk"),
               (OLUK_Z[1], 0.0, "govde")]
        sev = yuvarlak_seviyeler(K["z0"], K["z1"], K["r_alt"], K["r_ust"], 2, 6, ara)
        md.add(katman(sev, kabuk_plani(5), kabuk_malz, GOV, GOV), L, None, 40)
    else:
        ara = [(SERIT_Z[0], 0.0, "serit"), (SERIT_Z[1], 0.0, "govde"), (OLUK_Z[0], 0.0, "led"),
               (OLUK_Z[1], 0.0, "govde")]
        sev = [(K["z0"], 0.0, "govde")] + ara + [(K["z1"] - 0.010, 0.0, "govde"), (K["z1"], 0.010, "govde")]
        md.add(katman(sev, kabuk_plani(1, arka=False), kabuk_malz, GOV, GOV), L, None, 40)
        b = new_bm()   # arka LED şeridi (tek dörtgen)
        q = [b.verts.new((K["x0"] - 0.0006, y, z)) for y, z in ((LED_ARKA_Y, OLUK_Z[0]), (-LED_ARKA_Y, OLUK_Z[0]),
                                                                  (-LED_ARKA_Y, OLUK_Z[1]), (LED_ARKA_Y, OLUK_Z[1]))]
        b.faces.new(q)
        md.add(b, M["led"], None, None)
    # ---- sensör başı: kuşak önden dolanır, ön yüz koyu çerçeve, vizör, mercekler, LED kaş, LIDAR
    def kafa_malz(etiket, p, q):
        if etiket == "serit":
            return SER
        xm = (p.x + q.x) / 2
        if etiket == "on" and xm > VIZOR["x"] - 0.004:
            return KOY
        return GOV

    if hi:
        ara = [(SERIT_Z[0], 0.0, "serit"), (-0.006, 0.0, "serit"), (SERIT_Z[1], 0.0, "on"), (0.010, 0.0, "on"),
               (0.024, 0.0, "on")]
        sev = yuvarlak_seviyeler(KAFA["z0"], KAFA["z1"], KAFA["r_alt"], KAFA["r_ust"], 1, 4, ara)
        sev = [(z, o, "on" if (et == "govde" and SERIT_Z[1] <= z < KAFA["z1"] - KAFA["r_ust"]) else et)
               for z, o, et in sev]
        md.add(katman(sev, kafa_plani(4), kafa_malz, GOV, GOV), L, None, 40)
    else:
        sev = [(KAFA["z0"], 0.0, "govde"), (SERIT_Z[0], 0.0, "serit"), (SERIT_Z[1], 0.0, "on"),
               (KAFA["z1"] - 0.010, 0.0, "govde"), (KAFA["z1"], 0.010, "govde")]
        md.add(katman(sev, kafa_plani(1), kafa_malz, GOV, GOV), L, None, 40)
    V = VIZOR
    if hi:
        md.add(prism(rrect(-V["y"], V["y"], V["z0"], V["z1"], 0.008, 3), V["x"] - 0.0004, V["x"] + 0.0008),
               M["kamera"], YZX, None)
    else:
        b = new_bm()
        q = [b.verts.new((V["x"] + 0.0008, y, z)) for y, z in ((-V["y"], V["z0"]), (V["y"], V["z0"]), (V["y"], V["z1"]),
                                                                (-V["y"], V["z1"]))]
        b.faces.new(q)
        md.add(b, M["kamera"], None, None)
    if hi:
        for s in (1, -1):
            mercek(md, M, Tr(V["x"] + 0.0008, s * MERCEK["y"], MERCEK["z"]) @ Ry(90))
            # yan kameralar (başın iki yanında)
            T = Tr(0.236, s * KAFA["y"], 0.016) @ (AYNA_Y if s < 0 else Matrix.Identity(4)) @ Y_EKSEN
            mercek(md, M, T, 0.0085, 14)
        # IR verici ve iki küçük IR LED'i (vizörün ortasında)
        md.add(rbox((0.0015, 0.016, 0.009), 0.0006, 1), M["metal"], Tr(V["x"] + 0.0012, 0.0, MERCEK["z"]), None)
        md.add(rbox((0.0015, 0.013, 0.006), 0.0005, 1), M["kamera"], Tr(V["x"] + 0.0018, 0.0, MERCEK["z"]), None)
        # LED kaş: kuşağın üstünde, ön yüzde
        md.add(rbox((0.0016, 0.070, 0.0045), 0.0006, 1), M["led"], Tr(kafa_on_x(-0.006) + 0.0003, 0.0, -0.006), None)
    # LIDAR (başın tepesinde): koyu taban, cam pencere bandı, kubbe
    x, y, z = LIDAR
    seg = 28 if hi else 6
    if hi:
        md.add(lathe([(0.0, z), (0.031, z), (0.031, z + 0.0025), (0.0285, z + 0.0045), (0.0285, z + 0.0095),
                      (0.0270, z + 0.0100)], seg), M["koyu"], Tr(x, y, 0), 35)
        md.add(lathe([(0.0270, z + 0.0100), (0.0265, z + 0.0105), (0.0265, z + 0.0205), (0.0270, z + 0.0210)], seg),
               M["kamera"], Tr(x, y, 0), 35)
        md.add(lathe([(0.0270, z + 0.0210), (0.0285, z + 0.0215), (0.0285, z + 0.0245), (0.0255, z + 0.0285),
                      (0.0180, z + 0.0315), (0.0090, z + 0.0328), (0.0, z + 0.0330)], seg), M["koyu"], Tr(x, y, 0), 35)
    else:
        md.add(lathe([(0.0, z), (0.029, z), (0.029, z + 0.010)], seg), M["koyu"], Tr(x, y, 0), 35)
        md.add(lathe([(0.029, z + 0.010), (0.0265, z + 0.010), (0.0265, z + 0.021)], seg), M["kamera"], Tr(x, y, 0), 35)
        md.add(lathe([(0.0265, z + 0.021), (0.028, z + 0.024), (0.0, z + 0.033)], seg), M["koyu"], Tr(x, y, 0), 35)
    # ---- çene (başın altında, aktüatörlerin arasında) ve kauçuk tamponlar
    md.add(rbox((0.052, 0.110, 0.027), 0.006 if hi else 0.0, 2), M["koyu"], Tr(0.229, 0.0, -0.0315), 35 if hi else None)
    for boy, merkez in (((0.036, 0.090, 0.024), (0.274, 0.0, -0.034)), ((0.032, 0.110, 0.030), (-0.247, 0.0, -0.033))):
        if hi:
            md.add(rbox(boy, 0.0095, 3), M["kaucuk"], Tr(*merkez), 35)
        else:
            md.add(rbox(boy), M["kaucuk"], Tr(*merkez), None)
    if hi:   # çenenin altında aşağı bakan derinlik kamerası
        mercek(md, M, Tr(0.236, 0.0, -0.045) @ Rx(180), 0.0075, 14)
    # ---- kalça aktüatörleri
    for sx in (1, -1):
        for s in (1, -1):
            aktuator_kalca(md, M, s, sx * KALCA_X, hi)
    # ---- üst: yük rayları, batarya kapağı, IMU pedi, arka taşıma kolu, antenler
    R = RAY
    for s in (1, -1):
        if hi:
            md.add(rbox((R["x1"] - R["x0"], R["w"], R["h"]), 0.0015, 1), M["metal"],
                   Tr((R["x0"] + R["x1"]) / 2, s * R["y"], K["z1"] + R["h"] / 2), 30)
            for xe in (R["x0"] + 0.004, R["x1"] - 0.004):
                md.add(rbox((0.009, R["w"] + 0.002, R["h"] + 0.0008), 0.0015, 1), M["koyu"],
                       Tr(xe, s * R["y"], K["z1"] + R["h"] / 2 + 0.0004), 30)
            md.add(rbox((R["x1"] - R["x0"] - 0.020, 0.0035, 0.0012)), M["koyu"],
                   Tr((R["x0"] + R["x1"]) / 2, s * R["y"], K["z1"] + R["h"] - 0.0004), None)
        else:
            md.add(rbox((R["x1"] - R["x0"], R["w"], R["h"])), M["metal"],
                   Tr((R["x0"] + R["x1"]) / 2, s * R["y"], K["z1"] + R["h"] / 2), None)
    C = KAPAK
    cx, cl = (C["x0"] + C["x1"]) / 2, C["x1"] - C["x0"]
    if hi:
        md.add(rbox((cl + 0.004, 2 * C["y"] + 0.004, 0.0016), 0.0006, 1), M["koyu"], Tr(cx, 0.0, K["z1"] + 0.0003), None)
        md.add(rbox((cl, 2 * C["y"], 0.0024), 0.0009, 1), M["govde"], Tr(cx, 0.0, K["z1"] + 0.0012), 30)
        md.add(lathe([(0.0, 0.0), (0.0075, 0.0), (0.0072, 0.0010), (0.0060, 0.0014), (0.0, 0.0015)], 20), M["serit"],
               Tr(C["x1"] - 0.0125, 0.0, K["z1"] + 0.0024), 40)
        for k in range(4):
            md.add(rbox((0.004, 0.0065, 0.0008), 0.0003, 1), M["led"],
                   Tr(C["x0"] + 0.014, -0.0165 + 0.011 * k, K["z1"] + 0.0026), None)
        # IMU montaj pedi ve dört dişli yuva (yüzeyle aynı hizada; modül takılınca altında kalır)
        px, py, pz = IMU_YERI
        md.add(prism(rrect(-0.025, 0.025, -0.020, 0.020, 0.004, 3), K["z1"] - 0.0005, pz), M["koyu"], Tr(px, py, 0), 30)
        for dx in (-0.019, 0.019):
            for dy in (-0.014, 0.014):
                md.add(lathe([(0.0024, -0.0004), (0.0024, 0.0001), (0.0012, 0.0001), (0.0012, -0.0003),
                              (0.0, -0.0003)], 8), M["metal"], Tr(px + dx, py + dy, pz), 40)
        # arka taşıma kolu: iki ayak ve kauçuk kaplı yatay sap
        yol = yuvarla_yol([(-0.180, 0.062, K["z1"] - 0.002), (-0.186, 0.062, 0.074), (-0.204, 0.062, 0.088),
                           (-0.204, -0.062, 0.088), (-0.186, -0.062, 0.074), (-0.180, -0.062, K["z1"] - 0.002)],
                          0.012, 3)
        md.add(sweep(yol, circle(0.0065, 10)), M["metal"], None, 50)
        md.add(sweep([(-0.204, 0.044, 0.088), (-0.204, -0.044, 0.088)],
                     [(0.0085 * math.cos(a), 0.0085 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 13)[:-1]]),
               M["kaucuk"], None, 50)
        for s in (1, -1):
            md.add(rbox((0.024, 0.018, 0.005), 0.002, 1), M["koyu"], Tr(-0.181, s * 0.062, K["z1"] + 0.0022), 30)
            # antenler
            md.add(lathe([(0.0, 0.0), (0.0068, 0.0), (0.0068, 0.0035), (0.0048, 0.0045), (0.0042, 0.026),
                          (0.0030, 0.0295), (0.0, 0.030)], 12), M["koyu"], Tr(-0.212, s * 0.090, K["z1"] - 0.0005), 40)
        # alt: kızak plakası ve vidalar; yanlarda havalandırma kanatçıkları
        md.add(prism(rrect(-0.150, 0.130, -0.062, 0.062, 0.015, 3), -0.0615, -0.0585), M["metal"], None, 30)
        for vx in (-0.135, -0.010, 0.115):
            for vy in (-0.050, 0.050):
                md.add(lathe([(0.0, 0.0), (0.0024, 0.0), (0.0021, 0.0006), (0.0, 0.0009)], 8), M["koyu"],
                       Tr(vx, vy, -0.0615) @ Rx(180), 40)
        for s in (1, -1):
            for k in range(5):
                md.add(rbox((0.180, 0.003, 0.0022)), M["metal"], Tr(0.0, s * 0.0985, -0.050 + 0.0048 * k), None)
    else:
        md.add(rbox((cl, 2 * C["y"], 0.003)), M["govde"], Tr(cx, 0.0, K["z1"] + 0.0010), None)
        yol = [(-0.180, 0.062, K["z1"] - 0.002), (-0.204, 0.062, 0.088), (-0.204, -0.062, 0.088),
               (-0.180, -0.062, K["z1"] - 0.002)]
        md.add(sweep(yol, rect(0.012, 0.012), up=(1, 0, 0)), M["metal"], None, None)
    return md.finish()


# ------------------------------------------------------------------ uyluk ve baldır
def tambur(md, M, zc, r, yy, hi, kanat=0, kapak_r=None):
    """Ekseni Y olan aktüatör tamburu (merkez z = zc, |y| ≤ yy): koyu gövde, iki yüzde metal kapak"""
    T = Tr(0.0, 0.0, zc) @ Y_EKSEN
    if not hi:
        md.add(lathe([(0.0, -yy), (r, -yy), (r, yy), (0.0, yy)], 8), M["koyu"], T, 30)
        return
    kr = kapak_r or r * 0.62
    prof = [(kr, -yy + 0.0005), (r - 0.0035, -yy + 0.0005), (r, -yy + 0.004)]
    if kanat:
        ys = np.linspace(-yy + 0.008, yy - 0.008, kanat + 1)
        for a, b in zip(ys[:-1], ys[1:]):
            m_ = (a + b) / 2
            prof += [(r, a), (r - 0.0012, a + 0.0008), (r - 0.0012, m_ - 0.0008), (r, m_)]
        prof += [(r, ys[-1])]
    prof += [(r, yy - 0.004), (r - 0.0035, yy - 0.0005), (kr, yy - 0.0005)]
    md.add(lathe(prof, 22), M["koyu"], T, 30)
    md.add(lathe([(0.0, -yy), (kr, -yy), (kr, -yy + 0.0005)], 22), M["metal"], T, 30)
    md.add(lathe([(kr, yy - 0.0005), (kr, yy), (0.0, yy)], 22), M["metal"], T, 30)


def make_uyluk(lod):
    """Uyluk: orijin kapsülün merkezi, kalça menteşesi (0, 0, +0,09), diz menteşesi (0, 0, −0,09); y'de simetrik"""
    hi = lod == 0
    M = robot_malzemeleri()
    md = Model("robot_uyluk_lod%d" % lod)
    zt, zb = UYLUK_YARI, -UYLUK_YARI
    # kalça göbeği (gövdedeki aktüatörün çıkış flanşı) ve diz aktüatörü
    tambur(md, M, zt, GOBEK["r"], GOBEK["y"], hi, kanat=0, kapak_r=0.021)
    tambur(md, M, zb, DIZ_TAMBUR["r"], DIZ_TAMBUR["y"], hi, kanat=2, kapak_r=0.019)
    if hi:   # göbeğin iki yüzünde altışar cıvata
        for s in (1, -1):
            for k in range(6):
                a = math.radians(60 * k + 30)
                T = Tr(0.0255 * math.cos(a), s * GOBEK["y"], zt + 0.0255 * math.sin(a)) @ \
                    (AYNA_Y if s < 0 else Matrix.Identity(4)) @ Y_EKSEN
                md.add(lathe([(0.0, -0.0004), (0.0021, -0.0004), (0.0021, 0.0006), (0.0, 0.0009)], 6), M["metal"], T, 40)
    # kiriş: alttan üste halkalar (sivrilir, ortası hafif şişkin); yanlarda serit, arkası koyu
    L = [M["govde"], M["serit"], M["koyu"]]

    def w_t(z):
        f = (z - (zb + 0.015)) / (zt - zb - 0.030)
        return 0.036 + 0.010 * f + 0.004 * math.sin(math.pi * f), 0.0170 + 0.0025 * f

    def plan(o, z):
        w, t = w_t(z)
        return rrect_ek(-w / 2, w / 2, -t, t, 0.008 if hi else 0.006, 3 if hi else 1, ekx=(-0.006, 0.006) if hi else ())

    def malz(etiket, p, q):
        xm, ym = (p.x + q.x) / 2, (p.y + q.y) / 2
        if xm < -0.012 and abs(ym) < 0.012:
            return 2
        if etiket == "serit" and abs(xm) < 0.0061 and abs(ym) > 0.012:
            return 1
        return 0

    if hi:
        zs = [zb + 0.014, -0.060, -0.045, -0.030, -0.010, 0.010, 0.030, 0.045, 0.060, zt - 0.014]
        sev = [(z, 0.0, "serit" if -0.046 < z < 0.044 else "govde") for z in zs]
    else:
        sev = [(zb + 0.014, 0.0, "serit"), (zt - 0.014, 0.0, "govde")]
    md.add(katman(sev, plan, malz, 0, 0), L, None, 45)
    if hi:   # kiriş arkasında kablo kanalı
        md.add(sweep([(-0.019, 0.0, 0.066), (-0.0245, 0.0, 0.030), (-0.0235, 0.0, -0.030), (-0.0185, 0.0, -0.066)],
                     circle(0.0042, 10)), M["koyu"], None, 50)
    return md.finish()


def yanak_cizgisi(hi):
    """Diz çatalı yanağı (yan görünüş, x–z): menteşe çevresinde r = 0,026 yay, aşağıda dile daralır"""
    r, zc = YANAK["r"], BALDIR_YARI
    a0, a1 = -38.0, 218.0
    yay = [(r * math.cos(math.radians(a)), zc + r * math.sin(math.radians(a)))
           for a in np.linspace(a0, a1, 22 if hi else 6)]
    return [(0.0135, 0.034)] + yay + [(-0.0135, 0.034)]


def make_baldir(lod):
    """Baldır: orijin kapsülün merkezi, diz menteşesi (0, 0, +0,09), ayak küresinin alt noktası (0, 0, −0,115)"""
    hi = lod == 0
    M = robot_malzemeleri()
    md = Model("robot_baldir_lod%d" % lod)
    zc = BALDIR_YARI
    cz = yanak_cizgisi(hi)
    for s in (1, -1):
        y0, y1 = sorted((s * YANAK["y0"], s * YANAK["y1"]))
        md.add(prism(cz, y0, y1), M["metal"], XZY, 35)
        if hi:   # yanağın dış yüzünde menteşe cıvatası
            T = Tr(0.0, s * YANAK["y1"], zc) @ (AYNA_Y if s < 0 else Matrix.Identity(4)) @ Y_EKSEN
            md.add(lathe([(0.0, 0.0), (0.0068, 0.0), (0.0068, 0.0012), (0.0058, 0.0018), (0.0, 0.0018)], 6,
                         phase=math.pi / 6), M["metal"], T, 30)
            md.add(lathe([(0.0, 0.0018), (0.0032, 0.0018), (0.0032, 0.0022), (0.0, 0.0022)], 6), M["koyu"], T, 30)
    # köprü (iki yanağı birleştirir; diz tamburunun 7 mm altında)
    md.add(rbox((0.027, 2 * YANAK["y1"], 0.016), 0.003 if hi else 0.0, 2), M["koyu"], Tr(0.0, 0.0, 0.043), 35 if hi else None)
    # baldır borusu (koyu, aşağı doğru incelir)
    L = [M["koyu"]]

    def plan(o, z):
        f = (z + 0.071) / 0.116
        w, t = 0.017 + 0.009 * f, 0.0080 + 0.0025 * f
        return rrect_ek(-w / 2, w / 2, -t, t, min(t, w / 2) - 0.0015, 2 if hi else 1)

    def malz(etiket, p, q):
        return 0

    if hi:
        sev = [(z, 0.0, "boru") for z in (-0.071, -0.050, -0.025, 0.000, 0.022, 0.045)]
    else:
        sev = [(-0.071, 0.0, "boru"), (0.045, 0.0, "boru")]
    md.add(katman(sev, plan, malz, 0, 0), L, None, 40)
    # ayak bileziği ve kauçuk küre ayak
    if hi:
        md.add(lathe([(0.0095, -0.058), (0.0128, -0.0605), (0.0128, -0.0690), (0.0140, -0.0705), (0.0140, -0.0730),
                      (0.0110, -0.0745)], 16), M["metal"], None, 35)
        md.add(kure(AYAK_R, 20, 10), M["kaucuk"], Tr(0.0, 0.0, -BALDIR_YARI), 60)
    else:
        md.add(kure(AYAK_R, 8, 4), M["kaucuk"], Tr(0.0, 0.0, -BALDIR_YARI), 60)
    return md.finish()


# ------------------------------------------------------------------ IMU modülü ve yük
def make_imu():
    """Denge sensörü: orijin alt yüzün ortası; gövdeye IMU_YERI noktasında, eksenleri gövdeyle aynı konur"""
    M = robot_malzemeleri()
    md = Model("robot_imu")
    md.add(prism(rrect(-0.030, 0.030, -0.023, 0.023, 0.004, 3), 0.0, 0.003), M["koyu"], None, 30)
    for dx in (-0.025, 0.025):
        for dy in (-0.018, 0.018):
            md.add(lathe([(0.0, 0.0), (0.0021, 0.0), (0.0018, 0.0007), (0.0, 0.0009)], 6), M["metal"],
                   Tr(dx, dy, 0.003), 40)
    md.add(rbox((0.050, 0.038, 0.0175), 0.003, 2, 0.002), M["metal"], Tr(-0.001, 0.0, 0.003 + 0.0175 / 2), 35)
    zt = 0.003 + 0.0175
    md.add(prism(rrect(-0.021, 0.009, -0.013, 0.013, 0.002, 2), zt - 0.0002, zt + 0.0003), M["koyu"], None, None)
    ok = [(0.003, -0.0065), (0.0075, 0.0), (0.003, 0.0065), (0.003, 0.0022), (-0.016, 0.0022), (-0.016, -0.0022),
          (0.003, -0.0022)]
    md.add(prism(ok, zt + 0.0003, zt + 0.0006), M["serit"], None, None)
    md.add(lathe([(0.0055, 0.0), (0.0055, 0.0008), (0.0040, 0.0008)], 12), M["koyu"], Tr(0.0155, 0.0, zt), 40)
    md.add(lathe([(0.0040, 0.0), (0.0040, 0.0010), (0.0028, 0.0022), (0.0, 0.0027)], 12), M["led"], Tr(0.0155, 0.0, zt), 60)
    # arka yüzde kablo soketi, kısa kablo taban plakasına iner
    md.add(lathe([(0.0, 0.0), (0.0046, 0.0), (0.0046, 0.006), (0.0038, 0.0075), (0.0, 0.0075)], 8), M["koyu"],
           Tr(-0.0255, 0.0, 0.0115) @ Ry(-90), 40)
    yol = yuvarla_yol([(-0.031, 0.0, 0.0115), (-0.0335, 0.0, 0.0115), (-0.0335, 0.0, 0.004), (-0.0275, 0.0, 0.004)],
                      0.003, 3)
    md.add(sweep(yol, circle(0.0019, 6)), M["koyu"], None, 50)
    return md.finish()


def make_yuk():
    """Sırttaki yük: orijin alt yüzün ortası (kızakların altı); gövdeye YUK_YERI noktasında konur"""
    Mk = mat("yuk", (0.11, 0.14, 0.17), rough=0.55)
    Ms = mat("kayis", (0.028, 0.028, 0.030), rough=0.9)
    Mm = mat("metal", (0.62, 0.63, 0.65), rough=0.3, metal=1.0)
    Mo = mat("koyu", (0.030, 0.032, 0.036), rough=0.5)
    md = Model("robot_yuk")
    Lx, Ly = 0.200, 0.150
    z0, zk, z1 = 0.004, 0.076, 0.103   # kasa altı, kapak çizgisi, kapak üstü
    # yük raylarına oturan iki kızak
    for s in (1, -1):
        md.add(rbox((Lx - 0.03, 0.014, z0 + 0.001), 0.0015, 1), Mo, Tr(0.0, s * RAY["y"], (z0 + 0.001) / 2), 30)
    md.add(rbox((Lx, Ly, zk - z0), 0.010, 2, 0.004), Mk, Tr(0.0, 0.0, (z0 + zk) / 2), 35)
    md.add(rbox((Lx + 0.003, Ly + 0.003, z1 - zk), 0.010, 2, 0.004), Mk, Tr(0.0, 0.0, (zk + z1) / 2 + 0.0005), 35)
    md.add(rbox((Lx + 0.0015, Ly + 0.0015, 0.003), 0.001, 1), Mo, Tr(0.0, 0.0, zk), None)
    # yan kaburgalar
    for s in (1, -1):
        for xk in (-0.075, -0.025, 0.025, 0.075):
            md.add(rbox((0.008, 0.004, zk - z0 - 0.018)), Mk, Tr(xk, s * (Ly / 2 + 0.0015), (z0 + zk) / 2), None)
    # ön ve arkada mandallar
    for s in (1, -1):
        for yl in (-0.045, 0.045):
            md.add(rbox((0.006, 0.020, 0.026), 0.002, 1), Mm, Tr(s * (Lx / 2 + 0.003), yl, zk), 30)
            md.add(rbox((0.004, 0.012, 0.008)), Mo, Tr(s * (Lx / 2 + 0.0055), yl, zk + 0.006), None)
    # kapakta katlanır sap
    yol = yuvarla_yol([(0.0, -0.045, z1), (0.0, -0.040, z1 + 0.016), (0.0, 0.040, z1 + 0.016), (0.0, 0.045, z1)], 0.008, 4)
    md.add(sweep(yol, rrect(-0.006, 0.006, -0.004, 0.004, 0.002, 1)), Mo, None, 40)
    for yl in (-0.045, 0.045):
        md.add(rbox((0.016, 0.010, 0.006), 0.002, 1), Mo, Tr(0.0, yl, z1 + 0.002), 30)
    # iki kayış: kapağın üstünden geçip yanlardan iner, raylara kancalanır
    for xs in (-0.060, 0.060):
        yw, zt = Ly / 2 + 0.0038, z1 + 0.0028
        yol = yuvarla_yol([(xs, -yw, -0.0045), (xs, -yw, zt), (xs, yw, zt), (xs, yw, -0.0045)], 0.008, 3)
        md.add(sweep(yol, rrect(-0.011, 0.011, -0.0009, 0.0009, 0.0004, 1), up=(1, 0, 0)), Ms, None, 40)
        md.add(rbox((0.026, 0.030, 0.004), 0.0012, 1), Mm, Tr(xs, 0.020, zt + 0.0012), 30)
        for s in (1, -1):   # kayış ucunda rayın dış yüzüne oturan kanca plakası (rayın 1,5 mm dışında)
            md.add(rbox((0.020, 0.004, 0.0085), 0.001, 1), Mm, Tr(xs, s * (RAY["y"] + RAY["w"] / 2 + 0.0035), -0.0013), 30)
    return md.finish()


# ------------------------------------------------------------------ robot: duruş ve kurma
def fizik_pozlari(h=AYAKTA_H, kalca=KALCA_ACI, diz=DIZ_ACI):
    """Varsayılan duruşta (ya da verilen açılarda) dokuz gövdenin fizik pozları, gövde dik ve orijinin üstünde:
    [(ad, konum (Godot/fizik), Z çevresinde açı (rad))]. kalca/diz: sayı ya da bacak başına dört öğeli liste"""
    ks = kalca if isinstance(kalca, (list, tuple)) else [kalca] * 4
    ds = diz if isinstance(diz, (list, tuple)) else [diz] * 4
    out = [("govde", (0.0, h, 0.0), 0.0)]
    for (ad, sx, sz), th, tk in zip(BACAKLAR, ks, ds):
        kx, ky, kz = sx * KALCA_X, h + KALCA_Z, sz * KALCA_Y
        uc = (kx + UYLUK_YARI * math.sin(th), ky - UYLUK_YARI * math.cos(th), kz)
        dz = (kx + 2 * UYLUK_YARI * math.sin(th), ky - 2 * UYLUK_YARI * math.cos(th), kz)
        ts = th + tk
        bc = (dz[0] + BALDIR_YARI * math.sin(ts), dz[1] - BALDIR_YARI * math.cos(ts), kz)
        out += [("uyluk_" + ad, uc, th), ("baldir_" + ad, bc, ts)]
    return out


def poz_matrisi(konum, aci):
    """Fizik pozu (Godot ekseni) → Blender dünya matrisi: konum (x, y, z) → (x, −z, y); Z çevresinde aci → −aci Y"""
    x, y, z = konum
    return Tr(x, -z, y) @ Matrix.Rotation(-aci, 4, "Y")


def dortlu(aci):
    """Fizikte Z çevresinde dönüşün dördeyi (x, y, z, w)"""
    return [0.0, 0.0, round(math.sin(aci / 2), 6) + 0.0, round(math.cos(aci / 2), 6)]


# ------------------------------------------------------------------ önizleme yardımcıları
def yukle(fname, gizle=True):
    """glb'yi içe aktarır; tek ağ nesnesi döndürür (gizli: yalnızca kopyaları görünür)"""
    once = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, fname))
    yeni = [o for o in bpy.data.objects if o not in once]
    agler = [o for o in yeni if o.type == "MESH"]
    o = agler[0]
    for x in yeni:
        if x is not o:
            bpy.data.objects.remove(x)
    o.parent = None
    o.matrix_world = Matrix.Identity(4)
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


def isik(ad, tur, konum, hedef=None, guc=100.0, boy=1.0, renk=(1.0, 1.0, 1.0), boy_y=None):
    L = bpy.data.lights.new(ad, tur)
    L.energy = guc
    L.color = renk
    if tur == "AREA":
        if boy_y is not None:
            L.shape = "RECTANGLE"
            L.size, L.size_y = boy, boy_y
        else:
            L.size = boy
    o = bpy.data.objects.new(ad, L)
    bpy.context.scene.collection.objects.link(o)
    o.location = konum
    if hedef is not None:
        o.rotation_euler = (Vector(hedef) - Vector(konum)).to_track_quat("-Z", "Y").to_euler()
    return o


def dunya(renk, guc):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("dunya")
    sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*renk, 1.0)
    bg.inputs["Strength"].default_value = guc


def kamera(konum, hedef, lens=35.0, orto=None, kayma=(0.0, 0.0), yakin=0.01):
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("kamera")
    cam.lens = lens
    cam.clip_start = yakin
    cam.clip_end = 500.0
    cam.shift_x, cam.shift_y = kayma
    if orto:
        cam.type = "ORTHO"
        cam.ortho_scale = orto
    co = bpy.data.objects.new("kamera", cam)
    sc.collection.objects.link(co)
    co.location = Vector(konum)
    co.rotation_euler = (Vector(hedef) - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    return co


def ciz(yol, w=1600, h=900, ornek=64, pozlama=0.0, isin=False):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100
    sc.eevee.taa_render_samples = ornek
    if isin:
        try:
            sc.eevee.use_raytracing = True
            sc.eevee.use_fast_gi = True
        except Exception as e:
            print("ışın izleme açılamadı:", e)
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    sc.view_settings.exposure = pozlama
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


# ------------------------------------------------------------------ robot önizlemesi
def robot_parcalari(lod=0):
    P = {"govde": yukle("robot_govde_lod%d.glb" % lod), "uyluk": yukle("robot_uyluk_lod%d.glb" % lod),
         "baldir": yukle("robot_baldir_lod%d.glb" % lod)}
    P["imu"] = yukle("robot_imu.glb")
    P["yuk"] = yukle("robot_yuk.glb")
    return P


def robot_kur(P, kok=None, h=AYAKTA_H, kalca=KALCA_ACI, diz=DIZ_ACI, imu=False, yuk=False):
    """Robotu fizik pozlarından kurar: her parça kendi pozuna, orijini fizik gövdesinin merkezine.
    kok: robotun zemindeki dünya matrisi (Blender)"""
    kok = kok if kok is not None else Matrix.Identity(4)
    for ad, konum, aci in fizik_pozlari(h, kalca, diz):
        parca = P["govde"] if ad == "govde" else (P["uyluk"] if ad.startswith("uyluk") else P["baldir"])
        koy(parca, matris=kok @ poz_matrisi(konum, aci))
    G = kok @ poz_matrisi((0.0, h, 0.0), 0.0)
    if imu:
        koy(P["imu"], matris=G @ Tr(*IMU_YERI))
    if yuk:
        koy(P["yuk"], matris=G @ Tr(*YUK_YERI))


def yuruyus(faz):
    """Önizleme için tırıs adımı: çapraz bacak çiftleri karşı fazda (kalça, diz listeleri)"""
    ks, ds = [], []
    for k, (ad, sx, sz) in enumerate(BACAKLAR):
        f = faz + (0.0 if k in (0, 3) else math.pi)
        ks.append(KALCA_ACI + 0.35 * math.sin(f))
        ds.append(DIZ_ACI + 0.35 * max(0.0, math.cos(f)))
    return ks, ds


def studyo():
    dunya((0.42, 0.44, 0.47), 0.5)
    duzlem("zemin", -40, 40, -40, 40, 0.0,
           zemin_malzemesi("studyo_zemin", (0.17, 0.175, 0.18), (0.27, 0.275, 0.28), (80.0, 0.8), 0.5))
    isik("anahtar", "AREA", (1.5, 1.6, 1.7), (0.0, 0.0, 0.25), 240.0, 1.6)
    isik("dolgu", "AREA", (0.2, -1.9, 0.8), (0.0, 0.0, 0.25), 60.0, 1.4)
    isik("arka", "AREA", (-1.7, 0.4, 1.2), (0.0, 0.0, 0.3), 170.0, 0.9)


def fizik_cizgileri(h, yy=-0.32):
    """Yandan görünüş için fizik şekillerinin dış çizgileri (gövde kutusu, sağ bacak kapsülleri) ve menteşe
    noktaları; y = yy düzleminde, turuncu ışıyan ince borular"""
    m = mat("fizik_cizgi", (1.0, 0.45, 0.05), rough=0.5, emit=(1.0, 0.45, 0.05), strength=6.0)
    mn = mat("mentese_nokta", (0.1, 0.7, 1.0), rough=0.5, emit=(0.1, 0.7, 1.0), strength=6.0)
    md = Model("fizik")

    def cizgi(pts):
        md.add(sweep([(x, yy, z) for x, z in pts], circle(0.0012, 6), closed=True), m, None, None)

    a, c = GOVDE_YARI[0], GOVDE_YARI[2]
    cizgi([(-a, h - c), (a, h - c), (a, h + c), (-a, h + c)])
    for ad, (px, py, pz), aci in fizik_pozlari(h):
        if ad == "govde" or not ad.endswith("sag"):
            continue
        r = UYLUK_R if ad.startswith("uyluk") else BALDIR_R
        hl = UYLUK_YARI if ad.startswith("uyluk") else BALDIR_YARI
        pts = [(r * math.cos(t), hl + r * math.sin(t)) for t in np.linspace(0, math.pi, 13)] + \
              [(r * math.cos(t), -hl + r * math.sin(t)) for t in np.linspace(math.pi, 2 * math.pi, 13)]
        f = -aci   # Blender'da Y çevresinde
        cizgi([(px + x * math.cos(f) + z * math.sin(f), py - x * math.sin(f) + z * math.cos(f)) for x, z in pts])
        for zz in (hl, -hl):
            md.add(kure(0.0042, 10, 5), mn, Tr(px + zz * math.sin(f), yy - 0.002, py + zz * math.cos(f)), 40)
    return md.finish()


def robot_onizleme(yol):
    d = GECICI
    # 1) büyük 3/4 görünüş: izlenen robot (LOD0) varsayılan duruşta, IMU takılı
    reset()
    P = robot_parcalari(0)
    studyo()
    robot_kur(P, imu=True)
    kamera((1.50, 1.30, 0.78), (0.0, 0.02, 0.22), 50.0, kayma=(0.165, 0.0))
    ana_y = os.path.join(d, "_robot_ana.png")
    ciz(ana_y)
    # 2) yandan (sağdan) ortografik: görsel parçalar ve fizik şekillerinin çizgileri, menteşeler mavi
    reset()
    P = robot_parcalari(0)
    studyo()
    robot_kur(P, imu=True)
    fizik_cizgileri(AYAKTA_H)
    kamera((0.0, -3.0, 0.255), (0.0, 0.0, 0.255), orto=1.02)
    yan = os.path.join(d, "_robot_yan.png")
    ciz(yan, 480, 270, 32)
    # 3) kalabalık sürümü (LOD1): yürüyüş adımında dört robot, biri yüklü
    reset()
    P = robot_parcalari(1)
    studyo()
    for k, (x, y, faz) in enumerate(((0.0, 0.0, 0.0), (-0.9, 0.85, 1.6), (-1.7, -0.6, 3.1), (0.55, -1.05, 4.4))):
        ks, ds = yuruyus(faz)
        robot_kur(P, Tr(x, y, 0.0) @ Rz(8.0 * k - 6.0), kalca=ks, diz=ds, yuk=(k == 1))
    kamera((2.2, -2.6, 1.25), (-0.45, -0.05, 0.22), 40.0)
    l1 = os.path.join(d, "_robot_lod1.png")
    ciz(l1, 480, 270, 32)
    # 4) arkadan 3/4: yük ve IMU takılı izlenen robot
    reset()
    P = robot_parcalari(0)
    studyo()
    robot_kur(P, imu=True, yuk=True)
    kamera((-1.20, -1.00, 0.80), (0.0, 0.0, 0.27), 50.0)
    l2 = os.path.join(d, "_robot_yuk.png")
    ciz(l2, 480, 270, 32)
    ana = png_oku(ana_y)
    for k, p in enumerate((yan, l1, l2)):
        yerlestir(ana, png_oku(p), 1600 - 480 - 24, 24 + k * 288)
    png_yaz(ana, yol)
    for p in (ana_y, yan, l1, l2):
        os.remove(p)
    print("ÖNİZLEME:", os.path.abspath(yol))


# ------------------------------------------------------------------ robot bilgi dosyası
def robot_bilgi_yaz():
    def dosya(f, **ek):
        d = {"dosya": f, "ucgen": UCGEN[f], "bayt": BOYUT[f], "sinir_kutusu": SINIR[f], "malzemeler": MALZ[f]}
        d.update(ek)
        return d

    hero = UCGEN["robot_govde_lod0.glb"] + 4 * (UCGEN["robot_uyluk_lod0.glb"] + UCGEN["robot_baldir_lod0.glb"])
    kalabalik = UCGEN["robot_govde_lod1.glb"] + 4 * (UCGEN["robot_uyluk_lod1.glb"] + UCGEN["robot_baldir_lod1.glb"])
    if hero + UCGEN["robot_imu.glb"] > ROBOT_UCGEN_SINIRI:
        raise SystemExit("İZLENEN ROBOT ÜÇGEN SINIRI AŞILDI: %d" % (hero + UCGEN["robot_imu.glb"]))
    kalca = {ad: [sx * KALCA_X, KALCA_Z, sz * KALCA_Y] for ad, sx, sz in BACAKLAR}
    v_uyluk = math.pi * UYLUK_R ** 2 * 2 * UYLUK_YARI + 4 / 3 * math.pi * UYLUK_R ** 3
    v_baldir = math.pi * BALDIR_R ** 2 * 2 * BALDIR_YARI + 4 / 3 * math.pi * BALDIR_R ** 3
    m_govde = 8 * GOVDE_YARI[0] * GOVDE_YARI[1] * GOVDE_YARI[2] * GOVDE_YOGUNLUK
    pozlar = fizik_pozlari()
    goz = (VIZOR["x"] + 0.0035, 0.0, MERCEK["z"])
    egim = math.radians(-12.0)
    bilgi = {
        "aciklama": "Godot koordinatı = fizik (Rapier) koordinatı: +X ileri, +Y yukarı, +Z sağ; metre. Her dosyanın "
                    "orijini ilgili fizik gövdesinin merkezidir (gövde: kutunun merkezi; uyluk ve baldır: kapsülün "
                    "merkezi); eksenleri fizik gövdesiyle aynıdır. Oyun her parçayı fizikten gelen konum ve dördeyle "
                    "olduğu gibi yerleştirir, ek kaydırma ya da döndürme gerekmez. Üretici: "
                    "tools/blender/robot_varliklari.py",
        "fizik": {
            "kaynak": "core/nnsim-envs/src/quadruped_env.rs",
            "govde_kutusu": [2 * GOVDE_YARI[0], 2 * GOVDE_YARI[2], 2 * GOVDE_YARI[1]],
            "govde_kutle_kg": round(m_govde, 4),
            "uyluk": {"kapsul_ekseni": "yerel Y", "yari_boy": UYLUK_YARI, "yaricap": UYLUK_R,
                      "kutle_kg": round(v_uyluk * UYLUK_YOGUNLUK, 4)},
            "baldir": {"kapsul_ekseni": "yerel Y", "yari_boy": BALDIR_YARI, "yaricap": BALDIR_R,
                       "kutle_kg": round(v_baldir * BALDIR_YOGUNLUK, 4)},
            "toplam_kutle_kg": round(m_govde + 4 * (v_uyluk * UYLUK_YOGUNLUK + v_baldir * BALDIR_YOGUNLUK), 3),
            "eklem_ekseni": [0.0, 0.0, 1.0],
            "eklem_ekseni_aciklama": "kalça ve diz, ebeveyn gövdenin yerel Z ekseni çevresinde döner; pozitif açı "
                                     "bacağın alt ucunu öne (+X) götürür",
            "varsayilan_aci_rad": {"kalca": KALCA_ACI, "diz": DIZ_ACI},
            "eklem_sinirlari_rad": {"kalca": list(KALCA_SINIR), "diz": list(DIZ_SINIR)},
            "baslangic_govde_yuksekligi": round(BASLANGIC_H, 4),
            "ayakta_govde_yuksekligi": round(AYAKTA_H, 4),
            "yukseklik_notu": ("fizik robotu ayaklar 5 mm havada başlatır (start_height); ayaklar yere değdiğinde "
                               "gövde merkezi %.4f m'dedir" % AYAKTA_H).replace(".", ","),
        },
        "poz_sirasi": ["govde"] + [p + "_" + ad for ad, _, _ in BACAKLAR for p in ("uyluk", "baldir")],
        "poz_sirasi_aciklama": "QuadrupedEnv::pose() sırası (her gövde x, y, z, qx, qy, qz, qw): gövde, sonra her "
                               "bacak için uyluk ve baldır; bacaklar ön sağ (+X, +Z), ön sol (+X, −Z), arka sağ "
                               "(−X, +Z), arka sol (−X, −Z)",
        "parcalar": {
            "govde": {
                "lod0": dosya("robot_govde_lod0.glb"), "lod1": dosya("robot_govde_lod1.glb"),
                "orijin": "fizik kutusunun merkezi (kutu: x ±0,25, y ±0,06, z ±0,12)",
                "fizik_kutusu": {"min": [-GOVDE_YARI[0], -GOVDE_YARI[2], -GOVDE_YARI[1]],
                                 "max": [GOVDE_YARI[0], GOVDE_YARI[2], GOVDE_YARI[1]]},
                "kalca_menteseleri": kalca,
                "kalca_aktuatoru": {"eksen": [0.0, 0.0, 1.0], "yaricap": AKTUATOR["r"],
                                    "z_araligi_mutlak": [AKTUATOR["y0"], AKTUATOR["y1"]],
                                    "not": "her kalçada menteşeyle eş eksenli silindir; gövdenin parçasıdır, dönmez"},
                "ust_yuzey_y": KABUK["z1"],
                "tasan_kisimlar": ("kutunun dışına taşanlar (lod0): önde baş ve tampon x = %.3f'e, arkada tampon x = %.3f'e, "
                                   "üstte LIDAR y = %.3f'e, taşıma kolu y = %.3f'e, altta kalça aktüatörleri y = %.3f'e "
                                   "uzanır; yanlarda kabuk z = ±%.3f (kutu ±0,12)" % (
                                       SINIR["robot_govde_lod0.glb"]["max"][0], SINIR["robot_govde_lod0.glb"]["min"][0],
                                       LIDAR[2] + 0.033, SINIR["robot_govde_lod0.glb"]["max"][1],
                                       SINIR["robot_govde_lod0.glb"]["min"][1], KABUK["y"])).replace(".", ","),
            },
            "uyluk": {
                "lod0": dosya("robot_uyluk_lod0.glb"), "lod1": dosya("robot_uyluk_lod1.glb"),
                "orijin": "kapsülün merkezi (fizik gövdesinin merkezi)",
                "kalca_mentesesi": [0.0, UYLUK_YARI, 0.0], "diz_mentesesi": [0.0, -UYLUK_YARI, 0.0],
                "kalca_gobegi": {"yaricap": GOBEK["r"], "z_araligi": [-GOBEK["y"], GOBEK["y"]]},
                "diz_aktuatoru": {"yaricap": DIZ_TAMBUR["r"], "z_araligi": [-DIZ_TAMBUR["y"], DIZ_TAMBUR["y"]]},
                "simetri": "yerel Z = 0 düzlemine göre simetrik: dört bacakta aynı dosya, aynalamadan",
            },
            "baldir": {
                "lod0": dosya("robot_baldir_lod0.glb"), "lod1": dosya("robot_baldir_lod1.glb"),
                "orijin": "kapsülün merkezi (fizik gövdesinin merkezi)",
                "diz_mentesesi": [0.0, BALDIR_YARI, 0.0], "ayak_temas_noktasi": [0.0, round(AYAK_Z, 4), 0.0],
                "ayak_temas_notu": "kapsülün yerel alt ucu; baldır eğikken zemine değen nokta küre merkezinin dünya "
                                   "ekseninde 0,025 m altıdır (varsayılan duruşta tam kalçanın altında)",
                "ayak_kuresi": {"merkez": [0.0, -BALDIR_YARI, 0.0], "yaricap": AYAK_R,
                                "not": "fizik kapsülünün alt yarıküresiyle aynı: ayak her açıda fizikle aynı yerde "
                                       "yere değer"},
                "diz_catali": {"yanak_yaricapi": YANAK["r"], "z_araligi_mutlak": [YANAK["y0"], YANAK["y1"]]},
                "simetri": "yerel Z = 0 düzlemine göre simetrik: dört bacakta aynı dosya, aynalamadan",
            },
        },
        "ekler": {
            "imu": dosya("robot_imu.glb", orijin="alt yüzün ortası",
                         govdede_konum=godot(IMU_YERI), govdede_donus="yok (eksenler gövdeyle aynı; ok +X'i gösterir)",
                         led_konumu=godot((0.0155, 0.0, 0.0232)),
                         not_="gövdenin parçası gibi davranır: gövde düğümüne çocuk olarak konur; denge sensörü "
                              "kapalıyken gizlenir, altındaki koyu montaj pedi ve dört vida gövdede kalır"),
            "yuk": dosya("robot_yuk.glb", orijin="alt yüzün ortası (kızakların altı)",
                         govdede_konum=godot(YUK_YERI), govdede_donus="yok",
                         not_="kızaklar gövdedeki iki yük rayının üstüne oturur, kayışlar raylara kancalanır. Fizikte "
                              "yük gövde merkezine eklenen kütledir (payload_kg); model yalnızca görüntüdür"),
        },
        "montaj": {
            "fizikten": "Her karede 9 gövdenin pozu (poz_sirasi) doğrudan parçalara verilir: "
                        "parca.global_transform = Transform3D(Basis(Quaternion(qx, qy, qz, qw)), Vector3(x, y, z)). "
                        "Gövde → robot_govde, uyluk_* → robot_uyluk, baldir_* → robot_baldir (dördü aynı dosya). "
                        "IMU ve yük gövdenin çocuğudur (govdede_konum).",
            "eklem_acilarindan": "Fizik yokken (vitrin, garaj): gövde T_g; kalça noktası H = T_g * kalca_menteseleri[bacak]; "
                                 "uyluk dönüşü R_u = T_g.basis * Basis(Vector3(0,0,1), kalca); uyluk konumu = H − R_u * "
                                 "kalca_mentesesi; diz noktası D = uyluk konumu + R_u * diz_mentesesi(uyluk); baldır dönüşü "
                                 "R_b = R_u * Basis(Vector3(0,0,1), diz); baldır konumu = D − R_b * diz_mentesesi(baldır)",
            "varsayilan_durus_pozlari": [{"ad": ad, "konum": [round(c, 5) + 0.0 for c in k], "dortlu_xyzw": dortlu(a),
                                          "z_acisi_rad": round(a, 5)} for ad, k, a in pozlar],
        },
        "kameralar": {
            "takip": {"konum": [-1.5, 0.75, 0.0], "bakis_noktasi": [0.45, 0.0, 0.0], "fov_dikey": 50,
                      "cerceve": "gövdenin konumu ve yalnızca yaw dönüşü (eğilme ve yuvarlanma alınmaz): yaw = "
                                 "atan2(-basis.x.z, basis.x.x); kamera = govde.origin + Basis(Vector3.UP, yaw) * konum",
                      "not": "arkadan ve yukarıdan; 0,1–0,2 s'lik yumuşatma önerilir"},
            "yan": {"konum": [0.0, 0.10, 1.9], "bakis_noktasi": [0.0, -0.15, 0.0], "fov_dikey": 35,
                    "cerceve": "takip ile aynı (gövde konumu + yaw)", "not": "sağdan (+Z); robot ekranda sağa yürür"},
            "robot_gozu": {"konum": godot(goz), "ileri": [round(math.cos(egim), 5), round(math.sin(egim), 5), 0.0],
                           "yukari": [round(-math.sin(egim), 5), round(math.cos(egim), 5), 0.0], "fov_dikey": 62,
                           "yakin_kirpma": 0.01, "cerceve": "gövdenin tam dönüşüyle (gövdeye çocuk kamera)",
                           "stereo_kameralar": {"sol": godot((VIZOR["x"] + 0.0025, MERCEK["y"], MERCEK["z"])),
                                                "sag": godot((VIZOR["x"] + 0.0025, -MERCEK["y"], MERCEK["z"])),
                                                "taban_cizgisi_m": 2 * MERCEK["y"]},
                           "not": "vizörün 3,5 mm önünde, iki stereo merceğin ortasında; 12° aşağı bakar (vizör dikey, "
                                  "eğim önerilir). Başın kendisi görünmez"},
            "vitrin": {"konum": [1.1, 0.6, -1.0], "bakis_noktasi": [0.0, 0.25, 0.0], "fov_dikey": 35,
                       "cerceve": "dünya; robot orijinde varsayılan duruşta (+X'e bakar)"},
        },
        "ucgen": {k: v for k, v in UCGEN.items() if k.startswith("robot")},
        "ucgen_toplam": {"izlenen_robot_lod0": hero, "izlenen_robot_lod0_imu_ile": hero + UCGEN["robot_imu.glb"],
                         "izlenen_robot_lod0_imu_ve_yuk_ile": hero + UCGEN["robot_imu.glb"] + UCGEN["robot_yuk.glb"],
                         "kalabalik_robot_lod1": kalabalik, "kalabalik_64_robot": 64 * kalabalik,
                         "sinir_izlenen": ROBOT_UCGEN_SINIRI, "sinir_lod1_parca": 600},
        "malzemeler": {
            "govde": "ana boya (kabuk, baş, uyluk kirişi, batarya kapağı); oyun renklendirebilir",
            "serit": "vurgu: gövdeyi ve başı saran kuşak, kalça aktüatörlerinin dış halkası, uyluğun iki yanındaki "
                     "şerit, batarya mandalı, IMU oku; oyun her robota ayrı renk verir",
            "metal": "aktüatör kapakları, yük rayları, taşıma kolu, kızak plakası, diz yanakları, ayak bileziği",
            "koyu": "şase, LED oluğu, başın ön çerçevesi, eklem gövdeleri, baldır, LIDAR gövdesi, antenler",
            "kaucuk": "küre ayaklar, ön ve arka tampon, kol sapı",
            "kamera": "vizör, stereo ve yan mercekler, LIDAR penceresi (parlak koyu cam)",
            "led": "ışıyan (varsayılan yeşil, güç 4): yan ve arka LED şeritleri, ön LED kaş, batarya göstergesi, IMU "
                   "LED'i; oyun yürürken yeşil, düşünce kırmızı yapar (emission rengi)",
            "kalabalik_not": "MultiMesh'te robot başına renk için 'serit' (ve istenirse 'led') malzemesinde "
                             "vertex_color_use_as_albedo açılıp örnek rengi (set_instance_color) kullanılabilir; "
                             "dosyalarda köşe rengi yoktur (beyaz sayılır)",
        },
    }
    for p in ("imu", "yuk"):
        bilgi["ekler"][p]["not"] = bilgi["ekler"][p].pop("not_")
    with open(os.path.join(OUT, "robot_bilgi.json"), "w") as f:
        json.dump(bilgi, f, ensure_ascii=False, indent=2)
    print("ROBOT BİLGİSİ yazıldı: izlenen %d üçgen (+IMU %d), kalabalık %d üçgen" %
          (hero, UCGEN["robot_imu.glb"], kalabalik))


# ------------------------------------------------------------------ doğrulama (temiz oturumda yeniden içe aktarma)
def agi_al(fname):
    """glb'yi içe aktarır, bütün ağ nesnelerini dünya ekseninde tek bir (köşeler, üçgenler) listesine toplar"""
    once = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, fname))
    yeni = [o for o in bpy.data.objects if o not in once]
    V, F, n = [], [], 0
    malz = []
    for o in yeni:
        if o.type != "MESH":
            continue
        mw = o.matrix_world
        base = len(V)
        V += [mw @ v.co for v in o.data.vertices]
        for p in o.data.polygons:
            vs = list(p.vertices)
            for k in range(1, len(vs) - 1):
                F.append((base + vs[0], base + vs[k], base + vs[k + 1]))
            n += len(vs) - 2
        for m in o.data.materials:   # aynı oturumda yinelenen adların ".001" ekini at
            ad = m.name.rsplit(".", 1)[0] if m and len(m.name) > 4 and m.name[-4] == "." and m.name[-3:].isdigit() else m.name
            if ad not in malz:
                malz.append(ad)
    for o in yeni:
        bpy.data.objects.remove(o)
    return V, F, n, malz


def sinir_v(V):
    lo = Vector((min(v.x for v in V), min(v.y for v in V), min(v.z for v in V)))
    hi = Vector((max(v.x for v in V), max(v.y for v in V), max(v.z for v in V)))
    return {"min": godot((lo.x, hi.y, lo.z)), "max": godot((hi.x, lo.y, hi.z))}


def g2b(p):
    """Godot (x, y, z) → Blender (x, −z, y)"""
    return Vector((p[0], -p[2], p[1]))


def dogrula():
    sonuc = {"hatalar": [], "dosyalar": {}, "robot": {}}

    def hata(s):
        print("HATA:", s)
        sonuc["hatalar"].append(s)

    beklenen = {}
    rb = lb = None
    p = os.path.join(OUT, "robot_bilgi.json")
    if os.path.exists(p):
        rb = json.load(open(p))
        for ad, d in rb["parcalar"].items():
            for lod in ("lod0", "lod1"):
                beklenen[d[lod]["dosya"]] = d[lod]
        for ad, d in rb["ekler"].items():
            beklenen[d["dosya"]] = d
    p = os.path.join(OUT, "lab_bilgi.json")
    if os.path.exists(p):
        lb = json.load(open(p))
        for d in [lb["salon"], lb["zemin_isaretleri"]] + list(lb["esyalar"].values()):
            beklenen[d["dosya"]] = d
    toplam = 0
    reset()
    for f in sorted(beklenen):
        b = beklenen[f]
        V, F, n, malz = agi_al(f)
        sb = sinir_v(V)
        fark = max(abs(sb[k][i] - b["sinir_kutusu"][k][i]) for k in ("min", "max") for i in range(3))
        boyut = os.path.getsize(os.path.join(OUT, f))
        toplam += boyut
        sonuc["dosyalar"][f] = {"ucgen": n, "bilgi_ucgen": b["ucgen"], "sinir_kutusu": sb, "sinir_farki": round(fark, 5),
                                "bayt": boyut, "malzemeler": malz}
        durum = "tamam"
        if n != b["ucgen"]:
            hata("%s: üçgen %d, bilgi dosyasında %d" % (f, n, b["ucgen"]))
            durum = "ÜÇGEN FARKLI"
        if fark > 1e-3:
            hata("%s: sınır kutusu bilgi dosyasından %.4f m farklı" % (f, fark))
            durum = "SINIR FARKLI"
        if set(malz) != set(b["malzemeler"]):
            hata("%s: malzemeler %s, bilgi dosyasında %s" % (f, malz, b["malzemeler"]))
        print("DOĞRULA %-30s %6d üçgen  %7.1f KB  sınır farkı %.5f  %s" % (f, n, boyut / 1024, fark, durum))
    sonuc["toplam_bayt"] = toplam
    print("DOĞRULA toplam boyut: %.2f MB" % (toplam / 1024 / 1024))
    if rb:
        sonuc["robot"] = robot_dogrula(rb, hata)
    if lb:
        sonuc["lab"] = lab_dogrula(lb, hata)
    rapor = BAYRAK.get("rapor")
    if rapor:
        with open(rapor, "w") as fh:
            json.dump(sonuc, fh, ensure_ascii=False, indent=2)
    print("DOĞRULAMA BİTTİ: %d hata" % len(sonuc["hatalar"]))


def robot_dogrula(rb, hata):
    """Robotu yalnızca bilgi dosyasındaki orijin ve menteşe noktalarından kurar (Godot ekseninde hesaplar,
    Blender'a çevirir); ayakların zemine değdiğini ve eklem açıları boyunca parçaların birbirine girmediğini denetler"""
    out = {}
    P = rb["parcalar"]
    V = {}
    for ad in ("govde", "uyluk", "baldir"):
        V[ad], F_, _, _ = agi_al(P[ad]["lod0"]["dosya"])
        V[ad + "_F"] = F_
    h = rb["fizik"]["ayakta_govde_yuksekligi"]
    kh, kd = rb["fizik"]["varsayilan_aci_rad"]["kalca"], rb["fizik"]["varsayilan_aci_rad"]["diz"]
    u_k, u_d = Vector(P["uyluk"]["kalca_mentesesi"]), Vector(P["uyluk"]["diz_mentesesi"])
    b_d = Vector(P["baldir"]["diz_mentesesi"])
    b_k, b_r = Vector(P["baldir"]["ayak_kuresi"]["merkez"]), P["baldir"]["ayak_kuresi"]["yaricap"]

    def Rzg(a):   # Godot/fizik Z çevresinde
        return Matrix.Rotation(a, 3, "Z")

    def kur(kalca, diz):
        """Godot ekseninde 9 parça: (ad, konum, 3×3 dönüş); Blender matrisine poz_matrisi'yle çevrilir"""
        g = Vector((0.0, h, 0.0))
        parcalar = [("govde", g, 0.0)]
        ayaklar = {}
        for ad, H in P["govde"]["kalca_menteseleri"].items():
            Hw = g + Vector(H)
            Ru = Rzg(kalca)
            uk = Hw - Ru @ u_k
            Dw = uk + Ru @ u_d
            Rb = Rzg(kalca + diz)
            bk = Dw - Rb @ b_d
            parcalar += [("uyluk_" + ad, uk, kalca), ("baldir_" + ad, bk, kalca + diz)]
            ayaklar[ad] = bk + Rb @ b_k - Vector((0.0, b_r, 0.0))   # küre ayağın en alt noktası
        return parcalar, ayaklar

    parcalar, ayaklar = kur(kh, kd)
    # bilgi dosyasındaki dokuz pozla karşılaştır
    for (ad, k, a), d in zip(parcalar, rb["montaj"]["varsayilan_durus_pozlari"]):
        if ad != d["ad"] or (k - Vector(d["konum"])).length > 2e-4 or abs(a - d["z_acisi_rad"]) > 1e-4:
            hata("varsayılan poz tutarsız: %s" % ad)

    def dunya_v(ad, konum, aci):
        M = poz_matrisi(tuple(konum), aci)
        tur = "govde" if ad == "govde" else ad.split("_")[0]
        return [M @ v for v in V[tur]], V[tur + "_F"]

    alt = {}
    for ad, konum, aci in parcalar:
        vs, _ = dunya_v(ad, konum, aci)
        alt[ad] = min(v.z for v in vs)
    en_alt = min(alt.values())
    out["govde_merkezi_y"] = h
    out["parcalarin_en_alt_noktasi_y"] = {k: round(v, 5) for k, v in alt.items()}
    out["ayak_temas_noktalari"] = {k: [round(c, 5) for c in v] for k, v in ayaklar.items()}
    print("ROBOT: gövde merkezi y = %.4f; en alt nokta y = %.5f" % (h, en_alt))
    for ad, v in ayaklar.items():
        print("  ayak %-9s küre ayağın en alt noktası (Godot) = (%.4f, %.5f, %.4f); baldır ağının en alt noktası "
              "y = %.5f" % (ad, v.x, v.y, v.z, alt["baldir_" + ad]))
        if abs(v.y) > 5e-4 or abs(alt["baldir_" + ad]) > 1e-3:
            hata("ayak %s zemine değmiyor (küre %.4f, ağ %.4f)" % (ad, v.y, alt["baldir_" + ad]))
        if abs(v.x - (1 if ad.startswith("on") else -1) * KALCA_X) > 1e-3:
            hata("ayak %s kalçanın altında değil (x = %.4f)" % (ad, v.x))
    for ad, z in alt.items():
        if not ad.startswith("baldir") and z < 0.05:
            hata("%s zemine çok yakın (%.4f)" % (ad, z))
    # menteşe çevresinde ağların ortalanması: dairesel yüzlerin x aralığının ortası ve yarıçapı, en üst (ya da en
    # alt) noktadan bulunan merkez yüksekliği menteşeyle aynı olmalı (Blender yerel ekseninde z = Godot y)
    for ad, Vs, kosul, ust, beklenen in (
            ("uyluk kalça göbeği", V["uyluk"], lambda v: v.z > 0.0 and abs(v.y) > 0.0225, True, P["uyluk"]["kalca_mentesesi"][1]),
            ("uyluk diz tamburu", V["uyluk"], lambda v: v.z < 0.0 and abs(v.y) > 0.0225, False, P["uyluk"]["diz_mentesesi"][1]),
            ("baldır diz yanakları", V["baldir"], lambda v: v.z > 0.05 and abs(v.y) > 0.028, True, P["baldir"]["diz_mentesesi"][1])):
        sec = [v for v in Vs if kosul(v)]
        x0_, x1_ = min(v.x for v in sec), max(v.x for v in sec)
        r = (x1_ - x0_) / 2
        cz = max(v.z for v in sec) - r if ust else min(v.z for v in sec) + r
        print("  %-22s merkez (x, y) = (%.4f, %.4f), yarıçap %.4f; menteşe y = %.4f" % (ad, (x0_ + x1_) / 2, cz, r, beklenen))
        if abs((x0_ + x1_) / 2) > 1e-3 or abs(cz - beklenen) > 1e-3:
            hata("%s menteşede ortalanmamış" % ad)
    # parçaların birbirine girmesi: varsayılan duruş ve eklem açıları taraması
    def bvh(ad, konum, aci):
        vs, F_ = dunya_v(ad, konum, aci)
        return BVHTree.FromPolygons(vs, F_)

    tarama = []
    G = bvh("govde", Vector((0, h, 0)), 0.0)
    acilar = [(kh, kd)] + [(a, b) for a in (-1.2, -0.8, -0.4, 0.0, 0.4) for b in (0.0, 0.4, 0.8, 1.2, 1.6)]
    for a, b in acilar:
        ps, _ = kur(a, b)
        d = {p[0]: p for p in ps}
        sayi = {"govde-uyluk": 0, "uyluk-baldir": 0, "govde-baldir": 0}
        for ad, _, _ in BACAKLAR:
            U = bvh(*d["uyluk_" + ad])
            B = bvh(*d["baldir_" + ad])
            sayi["govde-uyluk"] += len(G.overlap(U))
            sayi["uyluk-baldir"] += len(U.overlap(B))
            sayi["govde-baldir"] += len(G.overlap(B))
        tarama.append({"kalca": a, "diz": b, "kesisen_ucgen_ciftleri": sayi})
    out["kesisim_taramasi"] = tarama
    v0 = tarama[0]["kesisen_ucgen_ciftleri"]
    print("  varsayılan duruşta kesişen üçgen çiftleri:", v0)
    if any(v0.values()):
        hata("varsayılan duruşta parçalar birbirine giriyor: %s" % v0)
    kotu = [t for t in tarama[1:] if any(t["kesisen_ucgen_ciftleri"].values())]
    for t in kotu:
        print("  kesişim: kalça %.1f, diz %.1f → %s" % (t["kalca"], t["diz"], t["kesisen_ucgen_ciftleri"]))
    print("  eklem taraması: %d açı çiftinin %d'inde kesişme" % (len(tarama) - 1, len(kotu)))
    # IMU ve yük gövdeye girmesin: alt yüzleri montaj yüzeyine tam değdiğinden 0,3 mm yukarı kaldırılarak denenir
    for ek in ("imu", "yuk"):
        Ve, Fe, _, _ = agi_al(rb["ekler"][ek]["dosya"])
        T = Tr(*g2b(rb["ekler"][ek]["govdede_konum"]))
        vs = [T @ v for v in Ve]
        en_alt_ek = min(v.z for v in vs)
        n = len(BVHTree.FromPolygons(V["govde"], V["govde_F"]).overlap(
            BVHTree.FromPolygons([v + Vector((0, 0, 0.0003)) for v in vs], Fe)))
        out[ek + "_govde_kesisimi"] = n
        print("  %s: en alt nokta y = %.4f (gövde ekseninde), gövdeyle kesişen üçgen çifti %d" % (ek, en_alt_ek, n))
        if n:
            hata("%s gövdeye giriyor" % ek)
    return out


def lab_dogrula(lb, hata):
    """Test alanında (±0,5 m payla) zeminden 3 m yüksekliğe kadar salon geometrisi olmamalı (makaslar, lambalar,
    kanallar tavanda); zemin işaretleri yalnızca y = 0,002'de düz boya; yerleşim önerileri test alanının dışında"""
    out = {}
    V, F, _, _ = agi_al(lb["salon"]["dosya"])
    ta = lb["salon"]["test_alani"]
    x0, x1 = ta["x"]
    z0, z1 = ta["z"]
    icerde = [v for v in V if x0 - 0.5 <= v.x <= x1 + 0.5 and z0 - 0.5 <= -v.y <= z1 + 0.5 and 0.001 < v.z < 3.0]
    out["test_alaninda_zemin_ustu_kose"] = len(icerde)
    en_alt_tavan = min((v.z for v in V if x0 <= v.x <= x1 and z0 <= -v.y <= z1 and v.z > 0.001), default=None)
    out["test_alaninin_ustundeki_en_alcak_geometri_y"] = round(en_alt_tavan, 3) if en_alt_tavan else None
    print("LAB: test alanında (±0,5 m payla) zeminle 3 m arasında salon köşesi: %d; üstündeki en alçak geometri y = %s"
          % (len(icerde), out["test_alaninin_ustundeki_en_alcak_geometri_y"]))
    Vi, _, _, _ = agi_al(lb["zemin_isaretleri"]["dosya"])
    ys = sorted(set(round(v.z, 4) for v in Vi))
    out["zemin_isaretleri_y_degerleri"] = ys
    print("LAB: zemin işaretlerinin y değerleri: %s" % ys)
    if max(ys) > 0.0025 or min(ys) < 0.0015:
        hata("zemin işaretleri y = 0,002 düzleminde değil")
    if icerde:
        hata("salonun test alanında geometrisi var")
    for y in lb.get("yerlesim_onerisi", []):
        x, _, z = y["konum"]
        if x0 - 0.5 <= x <= x1 + 0.5 and z0 - 0.5 <= z <= z1 + 0.5:
            hata("yerleşim önerisi test alanında: %s %s" % (y["dosya"], y["konum"]))
    return out


# ================================================================== LABORATUVAR
# Robotlar orijinden +X'e doğru yürür (≈ 35 m), yana ±12 m kayabilir. Salonun iç zemini x = −12…48, z = −18…18
# (Godot), tavan altı 9 m; test alanında (x 0…35, z ±12) zeminden yükselen hiçbir geometri yoktur. Eşyaların
# orijini ayak izinin ortası, zeminde (y = 0); önleri +X'e bakar (büyük ekranın ekranı da +X'e).
#
#   lab_salon.glb            salon kabuğu: 6 m'lik derzli cilalı beton/epoksi zemin (1024 px doku, levhalar döndürülerek
#                            döşenir), boyalı alt duvar ve süpürgelik, beyaz sandviç panel duvarlar (normal haritası), uzun
#                            duvarlarda ve uç duvarlarda buzlu cam pencere bantları ("pencere", hafif ışıyan), çatıda ışıklıklar,
#                            duvar boyunca H kolonlar ve sarı kolon korumaları, Pratt çelik makaslar, aşıklar, trapez sac çatı
#                            altı, 40 asma LED armatür ("isik", ışıyan), iki havalandırma kanalı ve menfezler, kablo tavaları,
#                            seksiyonel kapı (tehlike şeritli kılavuzlar, babalar), iki yangın çıkış kapısı ve ışıklı "ÇIKIŞ"
#                            levhaları, arka duvarda kontrol odası camı, yangın dolapları, elektrik panoları, uç duvarda
#                            "ROBOT LABORATUVARI" yazısı
#   lab_zemin_isaretleri.glb zemin boyaları y = 0,002'de: x = 0'da başlangıç çizgisi, 1–35 m arası her metrede ince çizgi, her
#                            5 m'de kalın çizgi ve "5 m" … "35 m" sayıları, kesikli orta çizgi, sarı test alanı sınırları,
#                            "BAŞLANGIÇ" yazıları ("isaret" beyaz, "isaret_sari" sarı)
#   lab_tezgah.glb, lab_bilgisayar_masasi.glb, lab_raf.glb, lab_sunucu.glb, lab_sarj_istasyonu.glb, lab_bariyer.glb,
#   lab_koni.glb, lab_buyuk_ekran.glb, lab_kablo_kanali.glb, lab_yangin_sondurucu.glb   eşyalar (her biri ≤ 8 000 üçgen);
#                            ekranlar "ekran" malzemesini kullanır (ışıyan gösterge paneli dokusu, UV 0–1 ekran yüzeyine
#                            yayılır: oyun kendi görüntüsünü koyabilir)
#   lab_bilgi.json           salonun iç sınırları, test alanı, kolon, pencere, ışıklık ve lamba konumları, kapılar, zemin
#                            işaretlerinin ölçüleri, eşyaların boyutları, sınır kutuları, üçgen sayıları ve yerleşim önerileri
SALON = dict(x0=-12.0, x1=48.0, y=18.0, h=9.0, t=0.25)
CERCEVELER = [-6.0 + 6.0 * k for k in range(9)]        # iç çerçeveler: duvar kolonları ve makaslar (x)
UC_KOLON_Y = (-6.0, 6.0)                                 # uç duvarlardaki ara kolonlar (Blender y)
MAKAS = dict(ust=8.75, alt=7.25, panel=3.0)              # başlık eksenleri (z), panel aralığı (y)
CATI_ALTI = 9.0
TEST_ALANI = dict(x=(0.0, 35.0), z=(-12.0, 12.0))
PENCERE_Z = (4.2, 6.6)                                   # uzun duvarlarda pencere bandı
UC_PENCERE_Z = (5.4, 7.4)                                # uç duvarlarda
LAMBA_X = [-9.0 + 6.0 * k for k in range(10)]
LAMBA_Y = (-10.5, -3.5, 3.5, 10.5)
LAMBA_Z = 6.90                                           # armatürün ışıyan alt yüzü
LAMBA_BOY = (1.34, 0.26)
ISIKLIK_Y = (-7.5, 7.5)
ISIKLIK_BOY = (4.0, 1.6)
KANAL = dict(y=13.5, z=6.55, r=0.35)
DADO_Z = 1.2
RULO_KAPI = dict(y0=8.5, y1=13.5, h=5.0)                 # uzak duvarda (x = 48) seksiyonel kapı (Blender y)
INSAN_KAPI = [("uzak", 48.0, -12.6, -11.6), ("arka", -12.0, 11.4, 12.4)]   # (duvar, x, y0, y1), yükseklik 2,15
KONTROL_CAMI = dict(y0=-7.0, y1=7.0, z0=1.0, z1=2.6)    # arka duvar (x = −12)


def zemin_dizisi(n=1024):
    """Cilalı beton / epoksi: açık gri, iri bulutlar, ince taneler, tek tük koyu ve açık noktalar, kenarlarda derz
    (6 m'lik levha; döşenirken levhalar döndürülür ve aynalanır, tekrar belli olmasın)"""
    g1 = gurultu(n, 3, 21, 4)
    g2 = gurultu(n, 20, 22, 3)
    rng = np.random.default_rng(23)
    ince = rng.random((n, n)).astype(np.float32)
    ince = (ince + np.roll(ince, 1, 0) + np.roll(ince, 1, 1) + np.roll(ince, -1, 0) + np.roll(ince, -1, 1)) / 5.0
    c = 0.515 + 0.070 * (g1 - 0.5) + 0.026 * (g2 - 0.5) + 0.032 * (ince - 0.5)
    nokta = rng.random((n, n))
    c = np.where(nokta < 0.004, c - 0.06, c)
    c = np.where(nokta > 0.997, c + 0.04, c)
    # silik iz çizgileri (tekerlek, sürtünme): birkaç yumuşak yay
    yy, xx = np.mgrid[0:n, 0:n] / n
    for k in range(5):
        cx, cy, r = rng.random(), rng.random(), 0.3 + 0.5 * rng.random()
        d = np.abs(np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) - r)
        c -= 0.012 * np.exp(-(d / 0.006) ** 2) * (gurultu(n, 6, 30 + k, 2) > 0.5)
    c[:, :1] -= 0.16
    c[:, -1:] -= 0.16
    c[:1, :] -= 0.16
    c[-1:, :] -= 0.16
    a = np.empty((n, n, 3), np.float32)
    a[..., 0], a[..., 1], a[..., 2] = c * 0.985, c * 0.995, c * 1.01
    return np.clip(a, 0.0, 1.0)


def panel_normal(n=256):
    """Sandviç panel duvar: 1 m'de bir yatay panel derzi, araları ince yatay mikro nervürlü (1 m × 1 m karo)"""
    v = (np.arange(n) + 0.5) / n
    h = 0.15 * np.sin(v * 2 * np.pi * 10) ** 2
    h = h - 1.2 * np.exp(-((np.minimum(v, 1 - v)) / 0.006) ** 2)
    return normal_dizisi(np.tile(h[:, None], (1, 8)).astype(np.float32), 6.0)


def trapez_normal(n=128):
    """Trapez çatı sacı: u yönünde bir dalga (0,25 m)"""
    u = (np.arange(n) + 0.5) / n
    h = np.interp(u, [0.0, 0.12, 0.30, 0.70, 0.88, 1.0], [0.0, 0.0, 1.0, 1.0, 0.0, 0.0])
    return normal_dizisi(np.tile(h[None, :], (8, 1)).astype(np.float32), 7.0)


def lamel_normal(n=128):
    """Seksiyonel kapı lamelleri: v yönünde bir lamel (0,10 m), ortası hafif dışbükey, aralarda ince derz"""
    v = (np.arange(n) + 0.5) / n
    h = 0.6 * np.sin(np.pi * v) - 1.0 * np.exp(-((np.minimum(v, 1 - v)) / 0.03) ** 2)
    return normal_dizisi(np.tile(h[:, None], (1, 8)).astype(np.float32), 5.0)


def tehlike_dizisi(n=256, m=64):
    """Sarı–siyah çapraz tehlike şeridi; u yönünde 0,5 m'de iki şerit çifti"""
    u = (np.arange(n) + 0.5) / n
    v = (np.arange(m) + 0.5) / m
    U, V = np.meshgrid(u, v)
    f = np.mod((U * 4 + V * m / n * 4), 1.0)
    k = np.clip((np.abs(f - 0.5) - 0.25) * n / 4 + 0.5, 0.0, 1.0)   # yumuşak kenar
    sari, siyah = np.array([0.95, 0.72, 0.05]), np.array([0.04, 0.04, 0.045])
    a = sari[None, None, :] * (1 - k[..., None]) + siyah[None, None, :] * k[..., None]
    return a.astype(np.float32)


def ahsap_dizisi(n=512, m=128):
    """Kayın lamine tezgâh üstü: u boyunca damarlar, şeritler halinde ton farkı"""
    g = gurultu(m, 2, 41, 3, n) * 0.5 + gurultu(m, 12, 42, 3, n) * 0.5
    damar = gurultu(m, 40, 43, 2, n)
    seritler = (np.floor((np.arange(m) + 0.5) / m * 8) % 3)[:, None] * 0.03
    c = 0.62 + 0.10 * (g - 0.5) + 0.05 * (damar - 0.5) - seritler
    a = np.empty((m, n, 3), np.float32)
    a[..., 0], a[..., 1], a[..., 2] = c * 1.0, c * 0.74, c * 0.47
    return np.clip(a, 0, 1)


def delikli_dizisi(n=128):
    """Delikli pano: 25 mm aralıklı delikler (karo 0,25 m, 10 × 10 delik)"""
    t = (np.arange(n) + 0.5) / n * 10
    X, Y = np.meshgrid(t, t)
    d = np.sqrt((X - np.floor(X) - 0.5) ** 2 + (Y - np.floor(Y) - 0.5) ** 2)
    k = np.clip((d - 0.16) * n / 10 + 0.5, 0, 1)
    c = 0.10 + 0.62 * k
    a = np.empty((n, n, 3), np.float32)
    a[..., 0], a[..., 1], a[..., 2] = c, c * 0.99, c * 0.96
    return a


def karton_dizisi(n=128):
    g = gurultu(n, 6, 51, 3)
    c = 0.56 + 0.06 * (g - 0.5)
    a = np.empty((n, n, 3), np.float32)
    a[..., 0], a[..., 1], a[..., 2] = c, c * 0.78, c * 0.55
    a[n // 2 - 6:n // 2 + 6, :, :] = (0.72, 0.62, 0.45)   # koli bandı
    return a


def ekran_dizisi(w=1024, h=576):
    """Yer tutucu gösterge paneli (koyu lacivert): ödül eğrisi, çubuk grafik, robot izi, satır çizgileri"""
    a = np.zeros((h, w, 3), np.float32)
    a[...] = (0.055, 0.080, 0.150)
    rng = np.random.default_rng(61)

    def kutu_(x0, y0, x1, y1, c):
        a[max(0, y0):y1, max(0, x0):x1] = c

    def cizgi(xs, ys, c, k=2):
        for i in range(len(xs) - 1):
            n_ = int(max(abs(xs[i + 1] - xs[i]), abs(ys[i + 1] - ys[i]))) + 1
            for t in np.linspace(0, 1, n_):
                x = int(xs[i] + (xs[i + 1] - xs[i]) * t)
                y = int(ys[i] + (ys[i + 1] - ys[i]) * t)
                a[max(0, y - k):y + k, max(0, x - k):x + k] = c

    pan = (0.11, 0.16, 0.27)
    kutu_(0, h - 44, w, h, (0.09, 0.14, 0.25))                        # üst şerit
    kutu_(24, h - 30, 220, h - 16, (0.75, 0.80, 0.90))                 # başlık
    for k in range(4):
        kutu_(w - 300 + 70 * k, h - 30, w - 250 + 70 * k, h - 16, (0.30, 0.38, 0.55))
    kutu_(24, 200, 640, h - 64, pan)                                   # ödül eğrisi paneli
    for k in range(5):
        kutu_(40, 220 + k * 60, 624, 222 + k * 60, (0.18, 0.24, 0.38))
    xs = np.linspace(48, 616, 60)
    yv = 230 + 230 * (1 - np.exp(-np.linspace(0, 3.2, 60))) + rng.normal(0, 8, 60)
    cizgi(xs, yv, (0.98, 0.45, 0.09), 4)
    cizgi(xs, 230 + 0.8 * (yv - 230) - 10, (0.25, 0.70, 0.95), 3)
    kutu_(664, 300, w - 24, h - 64, pan)                               # robot izi (üstten)
    for k in range(8):
        kutu_(680 + 40 * k, 310, 682 + 40 * k, h - 74, (0.18, 0.24, 0.38))
    t = np.linspace(0, 1, 50)
    cizgi(690 + 300 * t, 330 + 120 * t + 20 * np.sin(t * 9), (0.20, 0.95, 0.50), 4)
    kutu_(664, 24, w - 24, 280, pan)                                   # çubuk grafik
    for k in range(9):
        hh = int(40 + 180 * rng.random())
        kutu_(682 + 34 * k, 40, 710 + 34 * k, 40 + hh, (0.25, 0.62, 0.95) if k % 3 else (0.98, 0.45, 0.09))
    kutu_(24, 24, 640, 180, pan)                                       # metin satırları
    for k in range(6):
        L = int(120 + 380 * rng.random())
        kutu_(44, 38 + k * 22, 44 + L, 52 + k * 22, (0.55, 0.62, 0.76))
    return np.clip(a, 0, 1)


def lab_malzemeleri():
    """Eşyalarda ortak malzemeler (adları dosyadan dosyaya aynı)"""
    def dokulu(ad, dizi_ad, dizi, rough, emit=None, strength=0.0):
        m = bpy.data.materials.get(ad)
        if m is not None:
            return m
        m = mat(ad, (1.0, 1.0, 1.0), rough=rough)
        img = image(dizi_ad, dizi)
        tex(m, img, "Base Color")
        if emit is not None:
            nt = m.node_tree
            t = next(n for n in nt.nodes if n.type == "TEX_IMAGE")
            nt.links.new(t.outputs["Color"], bsdf(m).inputs["Emission Color"])
            bsdf(m).inputs["Emission Strength"].default_value = strength
            bsdf(m).inputs["Base Color"].default_value = (0.02, 0.02, 0.02, 1.0)
            for l in list(nt.links):
                if l.to_socket == bsdf(m).inputs["Base Color"]:
                    nt.links.remove(l)
        return m

    return dict(
        metal=mat("metal", (0.62, 0.63, 0.65), rough=0.32, metal=1.0),
        celik=mat("celik", (0.13, 0.14, 0.15), rough=0.45, metal=0.5),
        koyu=mat("koyu", (0.030, 0.032, 0.036), rough=0.5),
        plastik=mat("plastik", (0.10, 0.105, 0.11), rough=0.55),
        beyaz=mat("beyaz", (0.82, 0.83, 0.83), rough=0.4),
        mavi=mat("boya_mavi", (0.06, 0.17, 0.36), rough=0.42, metal=0.3),
        gri=mat("boya_gri", (0.42, 0.44, 0.47), rough=0.45, metal=0.3),
        sari=mat("sari", (0.95, 0.70, 0.04), rough=0.45),
        kirmizi=mat("kirmizi", (0.62, 0.03, 0.03), rough=0.3, coat=0.4),
        turuncu=mat("turuncu", (0.98, 0.32, 0.03), rough=0.5),
        kaucuk=mat("kaucuk", (0.022, 0.022, 0.022), rough=0.88),
        kumas=mat("kumas", (0.07, 0.075, 0.085), rough=0.95),
        cam=mat("cam", (0.03, 0.05, 0.06), rough=0.05, coat=1.0, alpha=0.28),
        ahsap=dokulu("ahsap", "ahsap", AHSAP, 0.55),
        karton=dokulu("karton", "karton", KARTON, 0.85),
        tehlike=dokulu("tehlike", "tehlike", TEHLIKE, 0.5),
        ekran=dokulu("ekran", "ekran", EKRAN_DOKU, 0.35, emit=True, strength=1.8),
        isik=mat("isik", (0.95, 0.96, 1.0), rough=0.3, emit=(1.0, 0.98, 0.94), strength=5.0),
        led_yesil=mat("led_yesil", (0.6, 1.0, 0.7), rough=0.3, emit=(0.15, 1.0, 0.35), strength=5.0),
        led_mavi=mat("led_mavi", (0.6, 0.8, 1.0), rough=0.3, emit=(0.15, 0.5, 1.0), strength=5.0),
        led_turuncu=mat("led_turuncu", (1.0, 0.8, 0.5), rough=0.3, emit=(1.0, 0.45, 0.05), strength=5.0),
    )


def esya_ekle(md, nesne, M):
    """Başka bir modelin ağını bu modele kopyalar; nesne sonra silinir. Malzemeler "yedek_" önekli kopyalara
    çevrilir (oyunun robotta adla aradığı "led", "serit" gibi adlar eşyalarda bulunmasın)"""
    b = new_bm()
    b.from_mesh(nesne.data)
    mats = []
    for m in nesne.data.materials:
        y = bpy.data.materials.get("yedek_" + m.name)
        if y is None:
            y = m.copy()
            y.name = "yedek_" + m.name
        mats.append(y)
    md.add(b, mats if len(mats) > 1 else mats[0], M, "hazir")
    me = nesne.data
    bpy.data.objects.remove(nesne)
    bpy.data.meshes.remove(me)


def uv_duz(su, sv, ox=0.0, oy=0.0):
    """Düz yüzlerde metre başına (su, sv) tekrarla kutu izdüşümü (eksene göre)"""
    def f(b, uvl):
        for fc in b.faces:
            n = fc.normal
            ax = max(range(3), key=lambda k: abs(n[k]))
            for lp in fc.loops:
                c = lp.vert.co
                if ax == 2:
                    lp[uvl].uv = (c.x * su + ox, c.y * sv + oy)
                elif ax == 0:
                    lp[uvl].uv = (c.y * su + ox, c.z * sv + oy)
                else:
                    lp[uvl].uv = (c.x * su + ox, c.z * sv + oy)
    return f


def dortgen(pts, uvs=None):
    """Tek dörtgen yüz (köşeler saat yönünün tersine bakılan yönde); uvs verilirse köşelere"""
    b = new_bm()
    uvl = b.loops.layers.uv.active
    f = b.faces.new([b.verts.new(p) for p in pts])
    if uvs:
        for lp, uv in zip(f.loops, uvs):
            lp[uvl].uv = uv
    return b


# ------------------------------------------------------------------ salon kabuğu
def duvar(md, mats, ic, u0, u1, z0, z1, d0, d1, eksen, kapilar=(), delikler=(), uv=None):
    """Düz duvar parçası: (u, z) düzleminde dış çizgi (alttan kapı çentikleri) ve delikler, d0–d1 kalınlığında.
    eksen "x": u = x, kalınlık y yönünde; "y": u = y, kalınlık x yönünde. ic: iç yüzün normali (dünya);
    mats: [iç yüz, dış yüz, kenarlar]"""
    out = [(u0, z0)]
    for ua, ub, zt in sorted(kapilar):
        out += [(ua, z0), (ua, zt), (ub, zt), (ub, z0)]
    out += [(u1, z0), (u1, z1), (u0, z1)]
    b = prism(out, d0, d1, holes=delikler)
    T = XZY if eksen == "x" else YZX
    bmesh.ops.transform(b, matrix=T, verts=b.verts)
    if T.to_3x3().determinant() < 0:
        bmesh.ops.reverse_faces(b, faces=b.faces)
    b.normal_update()
    icv = Vector(ic)
    for f in b.faces:
        d = f.normal.dot(icv)
        f.material_index = 0 if d > 0.9 else (1 if d < -0.9 else 2)
    uvl = b.loops.layers.uv.active
    for f in b.faces:
        for lp in f.loops:
            c = lp.vert.co
            if abs(f.normal.z) > 0.7:
                lp[uvl].uv = (c.x, c.y)
            else:
                lp[uvl].uv = ((c.x if eksen == "x" else c.y), c.z)
    md.add(b, mats, None, None)


def pencere_takimi(md, M, eksen, d, u0, u1, z0, z1, ic, kayit=None, cam=None):
    """Duvar açıklığına pencere: kasa, dikmeler (≈ 1,2 m), ara kayıt, cam (tek yüz, içe bakar), iç denizlik"""
    cam = cam or M["pencere"]
    n = max(1, round((u1 - u0) / 1.25))
    w = 0.07
    s = 1 if ic > 0 else -1

    def kutu_d(ua, ub, za, zb, da, db):
        return kutu(ua, ub, da, db, za, zb) if eksen == "x" else kutu(da, db, ua, ub, za, zb)

    dm = d   # camın düzlemi (duvarın ortası)
    for ua, ub, za, zb in ((u0, u1, z0, z0 + w), (u0, u1, z1 - w, z1), (u0, u0 + w, z0, z1), (u1 - w, u1, z0, z1)):
        md.add(kutu_d(ua, ub, za, zb, dm - 0.05, dm + 0.05), M["cerceve"], None, None)
    for k in range(1, n):
        u = u0 + (u1 - u0) * k / n
        md.add(kutu_d(u - 0.03, u + 0.03, z0, z1, dm - 0.045, dm + 0.045), M["cerceve"], None, None)
    if kayit is not None:
        md.add(kutu_d(u0, u1, kayit - 0.03, kayit + 0.03, dm - 0.045, dm + 0.045), M["cerceve"], None, None)
    md.add(kutu_d(u0 - 0.02, u1 + 0.02, z0 - 0.04, z0, dm, dm + s * 0.20), M["cerceve"], None, None)
    if eksen == "x":
        pts = [(u0, dm, z0), (u1, dm, z0), (u1, dm, z1), (u0, dm, z1)]
    else:
        pts = [(dm, u0, z0), (dm, u1, z0), (dm, u1, z1), (dm, u0, z1)]
    b = dortgen(pts, [(0, 0), (1, 0), (1, 1), (0, 1)])
    b.normal_update()
    nrm = Vector((0, s, 0)) if eksen == "x" else Vector((s, 0, 0))
    for f in b.faces:
        if f.normal.dot(nrm) < 0:
            f.normal_flip()
    md.add(b, cam, None, None, lambda *_: None)


def salon_malzemeleri():
    M = lab_malzemeleri()
    z = mat("zemin", (1.0, 1.0, 1.0), rough=0.30)
    if not any(n.type == "TEX_IMAGE" for n in z.node_tree.nodes):
        tex(z, image("zemin", ZEMIN), "Base Color")
    d = mat("duvar", (0.86, 0.87, 0.88), rough=0.55)
    if not any(n.type == "TEX_IMAGE" for n in d.node_tree.nodes):
        tex(d, image("panel_normal", PANEL_N, noncolor=True), "Normal", 1.0)
    c = mat("cati", (0.78, 0.79, 0.80), rough=0.45, metal=0.4)
    if not any(n.type == "TEX_IMAGE" for n in c.node_tree.nodes):
        tex(c, image("trapez_normal", TRAPEZ_N, noncolor=True), "Normal", 1.0)
    k = mat("kapi", (0.55, 0.60, 0.66), rough=0.45, metal=0.4)
    if not any(n.type == "TEX_IMAGE" for n in k.node_tree.nodes):
        tex(k, image("lamel_normal", LAMEL_N, noncolor=True), "Normal", 1.0)
    M.update(
        zemin=z, duvar=d, cati=c, kapi=k,
        duvar_alt=mat("duvar_alt", (0.30, 0.33, 0.37), rough=0.6),
        supurgelik=mat("supurgelik", (0.05, 0.05, 0.055), rough=0.7),
        dis=mat("dis_cephe", (0.45, 0.46, 0.47), rough=0.8),
        pencere=mat("pencere", (0.80, 0.86, 0.92), rough=0.2, emit=(0.80, 0.87, 0.95), strength=1.4),
        cerceve=mat("cerceve", (0.70, 0.71, 0.73), rough=0.35, metal=1.0),
        lamba_govde=mat("lamba_govde", (0.85, 0.86, 0.87), rough=0.4, metal=0.3),
        kanal=mat("kanal", (0.70, 0.71, 0.72), rough=0.42, metal=1.0),
        kapi_insan=mat("kapi_insan", (0.28, 0.36, 0.46), rough=0.45),
        cam_koyu=mat("cam_koyu", (0.02, 0.03, 0.04), rough=0.05, coat=1.0),
        cikis=mat("cikis", (0.1, 0.8, 0.3), rough=0.3, emit=(0.05, 0.85, 0.25), strength=4.0),
        yazi_beyaz=mat("yazi_beyaz", (0.95, 0.97, 0.95), rough=0.3, emit=(0.9, 1.0, 0.92), strength=2.0),
        yazi=mat("yazi", (0.10, 0.16, 0.30), rough=0.5),
    )
    return M


def zemin_levhalari(md, m, x0, x1, y0, y1, a=6.0):
    """a × a m'lik levhalar; her levhaya dokunun döndürülmüş/aynalanmış bir sürümü (derzler kenarda kalır)"""
    rng = np.random.default_rng(5)
    b = new_bm()
    uvl = b.loops.layers.uv.active
    nx, ny = int(round((x1 - x0) / a)), int(round((y1 - y0) / a))
    for i in range(nx):
        for j in range(ny):
            xa, xb = x0 + (x1 - x0) * i / nx, x0 + (x1 - x0) * (i + 1) / nx
            ya, yb = y0 + (y1 - y0) * j / ny, y0 + (y1 - y0) * (j + 1) / ny
            f = b.faces.new([b.verts.new(p) for p in ((xa, ya, 0.0), (xb, ya, 0.0), (xb, yb, 0.0), (xa, yb, 0.0))])
            uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
            r = int(rng.integers(0, 4))
            uvs = uvs[r:] + uvs[:r]
            if rng.random() < 0.5:
                uvs = [(1 - u, v) for u, v in uvs]
            for lp, uv in zip(f.loops, uvs):
                lp[uvl].uv = uv
    md.add(b, m, None, None, lambda *_: None)


def make_salon():
    M = salon_malzemeleri()
    md = Model("lab_salon")
    S = SALON
    X0, X1, Y, H, t = S["x0"], S["x1"], S["y"], S["h"], S["t"]
    zemin_levhalari(md, M["zemin"], X0, X1, -Y, Y)
    W = [M["duvar"], M["dis"], M["duvar"]]
    A = [M["duvar_alt"], M["dis"], M["duvar_alt"]]
    # ---- uzun duvarlar (y = ±18): alt duvar, panel duvar (pencere bantlı), süpürgelik
    bolmeler = [X0] + CERCEVELER + [X1]
    for s in (1, -1):
        d0, d1 = sorted((s * Y, s * (Y + t)))
        ic = (0, -s, 0)
        duvar(md, A, ic, X0 - t, X1 + t, 0.0, DADO_Z, d0, d1, "x")
        delik = [rect_k(a + 0.75, b - 0.75, PENCERE_Z[0], PENCERE_Z[1]) for a, b in zip(bolmeler[:-1], bolmeler[1:])]
        duvar(md, W, ic, X0 - t, X1 + t, DADO_Z, H + 0.25, d0, d1, "x", delikler=delik)
        for a, b in zip(bolmeler[:-1], bolmeler[1:]):
            pencere_takimi(md, M, "x", s * (Y + t / 2), a + 0.75, b - 0.75, PENCERE_Z[0], PENCERE_Z[1], -s,
                           kayit=sum(PENCERE_Z) / 2)
        ya, yb = sorted((s * Y, s * (Y - 0.012)))
        md.add(kutu(X0, X1, ya, yb, 0.0, 0.10), M["supurgelik"], None, None)
    # ---- uç duvarlar: uzak (x = 48) seksiyonel kapı ve yangın kapısı; arka (x = −12) yangın kapısı ve kontrol camı
    uc_delik = [rect_k(-16.4, -6.6, *UC_PENCERE_Z), rect_k(-5.4, 5.4, *UC_PENCERE_Z), rect_k(6.6, 16.4, *UC_PENCERE_Z)]
    for x, s in ((X1, 1), (X0, -1)):
        d0, d1 = sorted((x, x + s * t))
        ic = (-s, 0, 0)
        kap = [(ya, yb, 2.15) for (_, xx, ya, yb) in INSAN_KAPI if xx == x]
        if s > 0:
            kap.append((RULO_KAPI["y0"], RULO_KAPI["y1"], RULO_KAPI["h"]))
        ys = [-Y] + [v for a, b, _ in sorted(kap) for v in (a, b)] + [Y]
        for ya, yb in zip(ys[::2], ys[1::2]):   # alt duvar kapıların arasında parça parça
            duvar(md, A, ic, ya, yb, 0.0, DADO_Z, d0, d1, "y")
        delik = list(uc_delik)
        if s < 0:
            delik.append(rect_k(KONTROL_CAMI["y0"], KONTROL_CAMI["y1"], max(KONTROL_CAMI["z0"], DADO_Z + 0.05),
                                KONTROL_CAMI["z1"]))
        duvar(md, W, ic, -Y, Y, DADO_Z, H + 0.25, d0, d1, "y", kapilar=[(a, b, zt) for a, b, zt in kap if zt > DADO_Z],
              delikler=delik)
        xm = x + s * t / 2
        for ya, yb in ((-16.4, -6.6), (-5.4, 5.4), (6.6, 16.4)):
            pencere_takimi(md, M, "y", xm, ya, yb, UC_PENCERE_Z[0], UC_PENCERE_Z[1], -s)
        aralik = sorted([(a, b) for a, b, _ in kap])
        ys = [-Y] + [v for a, b in aralik for v in (a, b)] + [Y]
        for ya, yb in zip(ys[::2], ys[1::2]):
            md.add(kutu(x - 0.012, x, ya, yb, 0.0, 0.10) if s > 0 else kutu(x, x + 0.012, ya, yb, 0.0, 0.10),
                   M["supurgelik"], None, None)
    # kontrol odası camı (arka duvarda; dado'nun üstüne taşar: alt duvarda ayrıca açıklık yok, cam dado üstünden başlar)
    K = KONTROL_CAMI
    pencere_takimi(md, M, "y", X0 - t / 2, K["y0"], K["y1"], max(K["z0"], DADO_Z + 0.05), K["z1"], 1, cam=M["cam_koyu"])
    # ---- seksiyonel kapı (uzak duvar), kılavuzlar, sarım kutusu, babalar, zemin şeridi
    R = RULO_KAPI
    md.add(kutu(X1 + 0.06, X1 + 0.12, R["y0"], R["y1"], 0.0, R["h"]), M["kapi"], None, None, uv_duz(1.0, 10.0))
    for yk in (R["y0"] - 0.06, R["y1"] + 0.06):
        md.add(kutu(X1 - 0.16, X1, yk - 0.07, yk + 0.07, 0.0, R["h"] + 0.4), M["tehlike"], None, None,
               lambda b, uvl: [setattr(lp[uvl], "uv", (lp.vert.co.z * 1.0, lp.vert.co.y * 1.0)) for f in b.faces
                               for lp in f.loops])
        md.add(lathe([(0.0, 0.0), (0.10, 0.0), (0.10, 1.05), (0.07, 1.12), (0.0, 1.13)], 16), M["sari"],
               Tr(X1 - 0.55, yk + (-0.35 if yk < 10 else 0.35), 0.0), 40)
        for zb in (0.75, 0.92):
            md.add(lathe([(0.1005, zb), (0.1005, zb + 0.08)], 16), M["koyu"],
                   Tr(X1 - 0.55, yk + (-0.35 if yk < 10 else 0.35), 0.0), 40)
    md.add(rbox((0.55, R["y1"] - R["y0"] + 0.6, 0.62), 0.04, 2), M["cerceve"],
           Tr(X1 - 0.30, (R["y0"] + R["y1"]) / 2, R["h"] + 0.36), 35)
    b = dortgen([(X1 - 1.2, R["y0"], 0.002), (X1, R["y0"], 0.002), (X1, R["y1"], 0.002), (X1 - 1.2, R["y1"], 0.002)],
                [(0, 0), (0, 1.2), (5.0, 1.2), (5.0, 0)])
    md.add(b, M["tehlike"], None, None, lambda *_: None)
    # ---- yangın çıkış kapıları ve ışıklı ÇIKIŞ levhaları
    for duv, x, ya, yb in INSAN_KAPI:
        s = 1 if x > 0 else -1
        xi = x - s * 0.0           # iç yüz
        md.add(kutu(min(xi, xi - s * 0.05), max(xi, xi - s * 0.05), ya - 0.07, yb + 0.07, 0.0, 2.22), M["cerceve"],
               None, None)
        md.add(kutu(min(x + s * 0.06, x + s * 0.11), max(x + s * 0.06, x + s * 0.11), ya, yb, 0.0, 2.15),
               M["kapi_insan"], None, None)
        md.add(kutu(min(x + s * 0.055, x + s * 0.06), max(x + s * 0.055, x + s * 0.06), (ya + yb) / 2 - 0.12,
                    (ya + yb) / 2 + 0.12, 1.35, 1.85), M["cam_koyu"], None, None)
        md.add(boru((x - s * 0.0 + s * 0.03, ya + 0.12, 1.02), (x + s * 0.03, yb - 0.12, 1.02), 0.018, seg=8),
               M["cerceve"], None, None)
        lv = Tr(x - s * 0.04, (ya + yb) / 2, 2.45)
        md.add(rbox((0.06, 0.40, 0.15), 0.01, 1), M["lamba_govde"], lv, 30)
        b = dortgen([(-s * 0.0315, 0.18 * s, -0.06), (-s * 0.0315, -0.18 * s, -0.06), (-s * 0.0315, -0.18 * s, 0.06),
                     (-s * 0.0315, 0.18 * s, 0.06)])
        md.add(b, M["cikis"], lv, None)
        md.add(yazi_bm("ÇIKIŞ", 0.075, 2), M["yazi_beyaz"],
               lv @ Tr(-s * 0.0335, 0.0, 0.0) @ Matrix(((0, 0, -s, 0), (-s, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))), None)
    # ---- kolonlar (uzun duvarlar boyunca ve uç duvarlarda), kolon korumaları
    kolonlar = [(x, s * (Y - 0.15), "x") for x in CERCEVELER for s in (1, -1)]
    kolonlar += [(x + s2 * 0.15, s * (Y - 0.15), "y") for x, s2 in ((X0, 1), (X1, -1)) for s in (1, -1)]
    kolonlar += [(x + s2 * 0.15, y, "y") for x, s2 in ((X0, 1), (X1, -1)) for y in UC_KOLON_Y]
    BILGI["kolonlar"] = [godot((x, y, 0.0))[::2] for x, y, _ in kolonlar]
    for x, y, yon in kolonlar:
        Rk = Matrix.Identity(4) if yon == "x" else Rz(90)
        T = Tr(x, y, 0.0) @ Rk
        for yy in (-0.135, 0.135):   # başlıklar (duvara paralel) ve gövde
            md.add(kutu(-0.15, 0.15, yy - 0.01, yy + 0.01, 0.0, MAKAS["ust"] + 0.10), M["celik"], T, None)
        md.add(kutu(-0.0075, 0.0075, -0.125, 0.125, 0.0, MAKAS["ust"] + 0.10), M["celik"], T, None)
        md.add(kutu(-0.22, 0.22, -0.20, 0.20, 0.0, 0.02), M["celik"], T, None)
        if yon == "x" and abs(abs(y) - (Y - 0.15)) < 1e-6:   # duvar kolonlarında sarı–siyah koruma (salona bakan yüz)
            sgn = -1 if y > 0 else 1
            md.add(kutu(-0.21, 0.21, sgn * 0.17, sgn * 0.19, 0.0, 1.0) if sgn > 0 else
                   kutu(-0.21, 0.21, sgn * 0.19, sgn * 0.17, 0.0, 1.0), M["tehlike"], T, None,
                   lambda b, uvl: [setattr(lp[uvl], "uv", (lp.vert.co.x * 1.0 + lp.vert.co.z * 0.0, lp.vert.co.z * 1.0))
                                   for f in b.faces for lp in f.loops])
            for xx in (-0.21, 0.19):
                md.add(kutu(xx, xx + 0.02, min(0.0, sgn * 0.19), max(0.0, sgn * 0.19), 0.0, 1.0), M["sari"], T, None)
    # ---- makaslar (Pratt), aşıklar, çatı
    n_panel = int(2 * Y / MAKAS["panel"])
    for x in CERCEVELER:
        md.add(kutu(x - 0.10, x + 0.10, -Y, Y, MAKAS["ust"] - 0.10, MAKAS["ust"] + 0.10), M["celik"], None, None)
        md.add(kutu(x - 0.09, x + 0.09, -Y + 0.3, Y - 0.3, MAKAS["alt"] - 0.09, MAKAS["alt"] + 0.09), M["celik"], None, None)
        for k in range(n_panel + 1):
            y = -Y + MAKAS["panel"] * k
            yk = max(-Y + 0.3, min(Y - 0.3, y))
            md.add(cubuk((x, yk, MAKAS["alt"] + 0.09), (x, yk, MAKAS["ust"] - 0.10), 0.10, 0.10, up=(1, 0, 0)),
                   M["celik"], None, None)
        for k in range(n_panel):
            ya, yb = -Y + MAKAS["panel"] * k, -Y + MAKAS["panel"] * (k + 1)
            ya, yb = max(ya, -Y + 0.3), min(yb, Y - 0.3)
            if (ya + yb) / 2 < 0:
                p0, p1 = (x, ya, MAKAS["ust"] - 0.10), (x, yb, MAKAS["alt"] + 0.09)
            else:
                p0, p1 = (x, yb, MAKAS["ust"] - 0.10), (x, ya, MAKAS["alt"] + 0.09)
            md.add(cubuk(p0, p1, 0.09, 0.09, up=(1, 0, 0)), M["celik"], None, None)
    for k in range(1, n_panel):
        y = -Y + MAKAS["panel"] * k
        md.add(kutu(X0, X1, y - 0.04, y + 0.04, MAKAS["ust"] + 0.10, CATI_ALTI), M["celik"], None, None)
    b = prism(rect(X1 - X0 + 2 * t, 2 * (Y + t)), CATI_ALTI, CATI_ALTI + 0.25)
    bmesh.ops.translate(b, vec=((X0 + X1) / 2, 0.0, 0.0), verts=b.verts)
    b.normal_update()
    for f in b.faces:
        f.material_index = 0 if f.normal.z < -0.9 else 1
    md.add(b, [M["cati"], M["dis"]], None, None, uv_duz(1.0 / 0.25, 0.25))
    # ---- ışıklıklar
    isiklik = []
    for x in LAMBA_X:
        for y in ISIKLIK_Y:
            a, c = ISIKLIK_BOY[0] / 2, ISIKLIK_BOY[1] / 2
            b = dortgen([(x - a, y - c, CATI_ALTI - 0.012), (x - a, y + c, CATI_ALTI - 0.012),
                         (x + a, y + c, CATI_ALTI - 0.012), (x + a, y - c, CATI_ALTI - 0.012)])
            md.add(b, M["pencere"], None, None)
            for ua, ub, va, vb in ((-a - 0.06, a + 0.06, -c - 0.06, -c), (-a - 0.06, a + 0.06, c, c + 0.06),
                                   (-a - 0.06, -a, -c, c), (a, a + 0.06, -c, c)):
                md.add(kutu(x + ua, x + ub, y + va, y + vb, CATI_ALTI - 0.06, CATI_ALTI), M["cerceve"], None, None)
            isiklik.append(godot((x, y, CATI_ALTI - 0.012)))
    BILGI["isikliklar"] = isiklik
    # ---- asma LED armatürler
    lambalar = []
    for x in LAMBA_X:
        for y in LAMBA_Y:
            a, c = LAMBA_BOY[0] / 2, LAMBA_BOY[1] / 2
            md.add(rbox((LAMBA_BOY[0] + 0.06, LAMBA_BOY[1] + 0.06, 0.07), 0.012, 1), M["lamba_govde"],
                   Tr(x, y, LAMBA_Z + 0.035), 30)
            b = dortgen([(x - a, y - c, LAMBA_Z - 0.001), (x - a, y + c, LAMBA_Z - 0.001), (x + a, y + c, LAMBA_Z - 0.001),
                         (x + a, y - c, LAMBA_Z - 0.001)])
            md.add(b, M["isik"], None, None)
            for xx in (x - 0.55, x + 0.55):
                md.add(boru((xx, y, LAMBA_Z + 0.07), (xx, y, CATI_ALTI), 0.003, seg=4, kapak=False), M["koyu"], None, None)
            lambalar.append(godot((x, y, LAMBA_Z - 0.001)))
    BILGI["lambalar"] = lambalar
    # ---- havalandırma kanalları, askılar, menfezler
    for s in (1, -1):
        yk = s * KANAL["y"]
        T = Tr(X0 + 0.4, yk, KANAL["z"]) @ Ry(90)
        md.add(lathe([(0.0, 0.0), (KANAL["r"], 0.0), (KANAL["r"], X1 - X0 - 0.8), (0.0, X1 - X0 - 0.8)], 20), M["kanal"],
               T, 40, None)
        for x in CERCEVELER:
            md.add(lathe([(KANAL["r"] + 0.004, -0.025), (KANAL["r"] + 0.004, 0.025)], 20), M["kanal"],
                   Tr(x, yk, KANAL["z"]) @ Ry(90), 40)
            for dy in (-1, 1):
                md.add(boru((x, yk + dy * (KANAL["r"] + 0.01), KANAL["z"]),
                            (x, yk + dy * (KANAL["r"] + 0.01), MAKAS["alt"] - 0.09), 0.006, seg=4), M["koyu"], None, None)
        for x in LAMBA_X:
            md.add(rbox((0.45, 0.45, 0.10), 0.01, 1), M["kanal"], Tr(x, yk, KANAL["z"] - KANAL["r"] - 0.02), 30)
            for k in range(5):
                md.add(kutu(x - 0.19, x + 0.19, yk - 0.19 + 0.085 * k, yk - 0.17 + 0.085 * k, KANAL["z"] - KANAL["r"] - 0.075,
                            KANAL["z"] - KANAL["r"] - 0.069), M["koyu"], None, None)
    # ---- kablo tavaları (uzun duvarlar), yangın dolapları, elektrik panoları
    for s in (1, -1):
        y0, y1 = sorted((s * (Y - 0.38), s * (Y - 0.70)))
        for ya, yb in ((y0, y0 + 0.004), (y1 - 0.004, y1)):
            md.add(kutu(X0 + 0.3, X1 - 0.3, ya, yb, 3.40, 3.48), M["cerceve"], None, None)
        md.add(kutu(X0 + 0.3, X1 - 0.3, y0, y1, 3.40, 3.404), M["cerceve"], None, None)
        for k in range(3):
            yc = y0 + 0.07 + 0.09 * k
            md.add(boru((X0 + 0.3, yc, 3.425), (X1 - 0.3, yc, 3.425), 0.018, seg=6, kapak=False), M["koyu"], None, None)
        for x in np.arange(X0 + 1.5, X1 - 1.0, 3.0):
            md.add(kutu(x - 0.02, x + 0.02, min(s * Y, s * (Y - 0.72)), max(s * Y, s * (Y - 0.72)), 3.36, 3.40),
                   M["cerceve"], None, None)
        for x in (12.6, 30.6):
            yc = s * (Y - 0.13)
            md.add(rbox((0.72, 0.25, 0.92), 0.01, 1), M["kirmizi"], Tr(x, yc, 1.35), 30)
            md.add(kutu(x - 0.28, x + 0.28, yc - s * 0.127 - 0.002, yc - s * 0.127 + 0.002, 1.00, 1.70), M["cam_koyu"],
                   None, None)
    for k, y in enumerate((-15.0, -14.0, -13.0)):
        md.add(rbox((0.25, 0.80, 1.20), 0.01, 1), M["gri"], Tr(X0 + 0.13, y, 1.40), 30)
        md.add(boru((X0 + 0.05, y, 2.0), (X0 + 0.05, y, 3.40), 0.025, seg=6, kapak=False), M["cerceve"], None, None)
    # ---- uzak duvarda yazı
    md.add(yazi_bm("ROBOT LABORATUVARI", 0.62, 2), M["yazi"],
           Tr(X1 - 0.004, 0.0, 4.65) @ Matrix(((0, 0, -1, 0), (-1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))), None)
    return md.finish()


def rect_k(u0, u1, z0, z1):
    return [(u0, z0), (u1, z0), (u1, z1), (u0, z1)]


# ------------------------------------------------------------------ zemin işaretleri
ISARET = dict(y=0.002, ince=0.035, kalin=0.09, baslangic=0.15, orta=0.04, sinir=0.10, sinir_z=12.25,
              sayi_boy=0.50, sayi_z=(2.5, 9.5))


def make_isaretler():
    Mb = mat("isaret", (0.92, 0.93, 0.92), rough=0.55)
    Ms = mat("isaret_sari", (0.95, 0.72, 0.05), rough=0.55)
    md = Model("lab_zemin_isaretleri")
    I = ISARET
    z = I["y"]
    Y0, Y1 = TEST_ALANI["z"]

    def serit(x0, x1, y0, y1, m):
        b = dortgen([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)])
        md.add(b, m, None, None)

    cizgiler = []
    for k in range(0, int(TEST_ALANI["x"][1]) + 1):
        w = I["baslangic"] if k == 0 else (I["kalin"] if k % 5 == 0 else I["ince"])
        serit(k - w / 2, k + w / 2, Y0, Y1, Mb)
        cizgiler.append({"x": float(k), "genislik": w})
    for k in range(int(TEST_ALANI["x"][1])):   # kesikli orta çizgi: metre aralarının ortasında 0,5 m
        serit(k + 0.25, k + 0.75, -I["orta"] / 2, I["orta"] / 2, Mb)
    for s in (1, -1):   # sarı test alanı sınırları (yanlarda ve sonda)
        yy = s * I["sinir_z"]
        serit(-1.0, TEST_ALANI["x"][1] + 1.0, yy - I["sinir"] / 2, yy + I["sinir"] / 2, Ms)
    serit(TEST_ALANI["x"][1] + 1.0 - I["sinir"], TEST_ALANI["x"][1] + 1.0, -I["sinir_z"], I["sinir_z"], Ms)
    serit(-1.0, -1.0 + I["sinir"], -I["sinir_z"], I["sinir_z"], Ms)
    # sayılar: her kalın çizginin önünde (x − 0,45), okuma yönü +Z (Godot), harflerin üstü +X
    Rsayi = Rz(-90)
    sayilar = []
    for k in range(5, int(TEST_ALANI["x"][1]) + 1, 5):
        for zz in I["sayi_z"]:
            for s in (1, -1):
                md.add(yazi_bm("%d m" % k, I["sayi_boy"], 2), Mb, Tr(k - 0.48, -s * zz, z + 0.0002) @ Rsayi, None)
                sayilar.append({"metin": "%d m" % k, "merkez": godot((k - 0.48, -s * zz, z))})
    for s in (1, -1):
        md.add(yazi_bm("BAŞLANGIÇ", 0.42, 2), Mb, Tr(-0.55, -s * 6.0, z + 0.0002) @ Rsayi, None)
    BILGI["isaretler"] = {"cizgiler": cizgiler, "sayilar": sayilar}
    return md.finish()


# ------------------------------------------------------------------ eşyalar (orijin ayak izinin ortası, zeminde; önü +X)
def uv_ahsap(b, uvl):
    """Tezgâh üstü: damar tezgâh boyunca (y), şeritler 5 cm"""
    for f in b.faces:
        for lp in f.loops:
            c = lp.vert.co
            lp[uvl].uv = (c.y / 1.8, c.x / 0.4 + c.z * 2.0)


def ekran_dortgeni(x, ya, yb, za, zb, s=1):
    """+X'e (s = −1: −X'e) bakan ekran dörtgeni; UV 0–1 (izleyenin solu u = 0, alt v = 0)"""
    if s > 0:
        return dortgen([(x, ya, za), (x, yb, za), (x, yb, zb), (x, ya, zb)], [(0, 0), (1, 0), (1, 1), (0, 1)])
    return dortgen([(x, yb, za), (x, ya, za), (x, ya, zb), (x, yb, zb)], [(0, 0), (1, 0), (1, 1), (0, 1)])


def make_tezgah():
    M = lab_malzemeleri()
    pano = mat("delikli_pano", (1.0, 1.0, 1.0), rough=0.6)
    if not any(n.type == "TEX_IMAGE" for n in pano.node_tree.nodes):
        tex(pano, image("delikli", DELIKLI), "Base Color")
    md = Model("lab_tezgah")
    D, W, H = 0.75, 1.80, 0.90
    # ayaklar, ayar ayakları, alt ve üst çerçeve, alt raf
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = sx * (D / 2 - 0.04), sy * (W / 2 - 0.04)
            md.add(kutu(x - 0.025, x + 0.025, y - 0.025, y + 0.025, 0.02, H - 0.04), M["mavi"], None, None)
            md.add(lathe([(0.0, 0.0), (0.024, 0.0), (0.024, 0.010), (0.009, 0.020)], 10), M["koyu"], Tr(x, y, 0.0), 30)
    for z in (0.16, H - 0.07):
        for sx in (1, -1):
            x = sx * (D / 2 - 0.04)
            md.add(kutu(x - 0.02, x + 0.02, -W / 2 + 0.065, W / 2 - 0.065, z - 0.03, z + 0.03), M["mavi"], None, None)
        for sy in (1, -1):
            y = sy * (W / 2 - 0.04)
            md.add(kutu(-D / 2 + 0.065, D / 2 - 0.065, y - 0.02, y + 0.02, z - 0.03, z + 0.03), M["mavi"], None, None)
    md.add(kutu(-D / 2 + 0.06, D / 2 - 0.06, -W / 2 + 0.06, W / 2 - 0.06, 0.19, 0.20), M["gri"], None, None)
    md.add(rbox((D + 0.03, W + 0.03, 0.04), 0.004, 1), M["ahsap"], Tr(0.0, 0.0, H - 0.02), 30, uv_ahsap)
    # çekmeceli dolap (sol uçta)
    y0, y1 = 0.24, W / 2 - 0.07
    md.add(kutu(-D / 2 + 0.07, D / 2 - 0.06, y0, y1, 0.21, H - 0.10), M["mavi"], None, None)
    for k in range(4):
        z0 = 0.225 + k * 0.142
        md.add(rbox((0.012, y1 - y0 - 0.02, 0.132), 0.002, 1), M["gri"], Tr(D / 2 - 0.054, (y0 + y1) / 2, z0 + 0.066), 30)
        md.add(kutu(D / 2 - 0.048, D / 2 - 0.032, (y0 + y1) / 2 - 0.09, (y0 + y1) / 2 + 0.09, z0 + 0.10, z0 + 0.112),
               M["metal"], None, None)
    # arka dikmeler, delikli pano, üst raf ve altında LED aydınlatma
    xb = -D / 2 + 0.03
    for sy in (1, -1):
        y = sy * (W / 2 - 0.04)
        md.add(kutu(xb - 0.02, xb + 0.02, y - 0.02, y + 0.02, H, 1.95), M["mavi"], None, None)
    xp = xb + 0.017
    md.add(kutu(xb + 0.005, xp, -W / 2 + 0.065, W / 2 - 0.065, H + 0.03, 1.78), pano, None, None,
           lambda b, uvl: [setattr(lp[uvl], "uv", (lp.vert.co.y / 0.25, lp.vert.co.z / 0.25)) for f in b.faces
                           for lp in f.loops])
    md.add(kutu(xb - 0.02, xb + 0.30, -W / 2 + 0.02, W / 2 - 0.02, 1.86, 1.885), M["gri"], None, None)
    md.add(rbox((0.06, W - 0.30, 0.028), 0.005, 1), M["beyaz"], Tr(xb + 0.20, 0.0, 1.844), 30)
    md.add(dortgen([(xb + 0.18, -W / 2 + 0.17, 1.829), (xb + 0.18, W / 2 - 0.17, 1.829), (xb + 0.22, W / 2 - 0.17, 1.829),
                    (xb + 0.22, -W / 2 + 0.17, 1.829)]), M["isik"], None, None)
    # panodaki aletler: anahtarlar, tornavidalar, pense, çekiç, şerit metre, kablo kangalı
    for k in range(6):
        L = 0.11 + 0.018 * k
        y, zc = -0.80 + 0.055 * k, 1.42
        md.add(kutu(xp, xp + 0.004, y - 0.006, y + 0.006, zc - L / 2, zc + L / 2), M["metal"], None, None)
        for zz, rr in ((zc + L / 2, 0.012 + 0.0015 * k), (zc - L / 2, 0.010 + 0.0012 * k)):
            md.add(lathe([(0.0, 0.0), (rr, 0.0), (rr, 0.004), (0.0, 0.004)], 10), M["metal"], Tr(xp, y, zz) @ Ry(90), 30)
    md.add(kutu(xp, xp + 0.03, -0.46, 0.02, 1.33, 1.345), M["gri"], None, None)   # tornavida askısı
    for k in range(6):
        y = -0.43 + 0.085 * k
        md.add(lathe([(0.0, 0.0), (0.012, 0.004), (0.014, 0.05), (0.012, 0.10), (0.0, 0.104)], 8),
               M["kirmizi"] if k % 2 == 0 else M["sari"], Tr(xp + 0.016, y, 1.345), 40)
        md.add(boru((xp + 0.016, y, 1.345), (xp + 0.016, y, 1.21 - 0.01 * k), 0.0028, seg=6), M["metal"], None, None)
    for k, y in enumerate((0.12, 0.24)):   # pense
        md.add(cubuk((xp + 0.006, y - 0.025, 1.18), (xp + 0.006, y + 0.012, 1.40), 0.008, 0.006, up=(1, 0, 0)), M["metal"], None, None)
        md.add(cubuk((xp + 0.010, y + 0.025, 1.18), (xp + 0.010, y - 0.012, 1.40), 0.008, 0.006, up=(1, 0, 0)), M["metal"], None, None)
        for yy in (y - 0.025, y + 0.025):
            md.add(boru((xp + 0.008, yy, 1.18), (xp + 0.008, yy * 0.5 + y * 0.5, 1.27), 0.007, seg=6), M["kirmizi"], None, None)
    md.add(boru((xp + 0.012, 0.40, 1.20), (xp + 0.012, 0.40, 1.50), 0.011, seg=8), M["ahsap"], None, None, uv_ahsap)
    md.add(rbox((0.035, 0.11, 0.032), 0.004, 1), M["metal"], Tr(xp + 0.020, 0.40, 1.51), 30)
    md.add(rbox((0.035, 0.075, 0.075), 0.012, 2), M["sari"], Tr(xp + 0.019, 0.55, 1.45), 30)
    md.add(lathe([(0.075 + 0.012 * math.cos(a), 0.012 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 9)[:-1]], 16,
                 closed=True), M["koyu"], Tr(xp + 0.014, 0.72, 1.40) @ Ry(90), 40)
    # tezgâh üstü: mengene, alet kutusu, açık dizüstü bilgisayar, yedek robot bacağı (uyluk + baldır)
    zt = H
    md.add(rbox((0.16, 0.12, 0.05), 0.006, 1), M["mavi"], Tr(0.20, -0.66, zt + 0.025), 30)
    for xx in (0.17, 0.27):
        md.add(rbox((0.035, 0.15, 0.075), 0.004, 1), M["mavi"], Tr(xx, -0.66, zt + 0.085), 30)
        md.add(kutu(xx - 0.018 + (0.035 if xx < 0.2 else -0.004), xx - 0.018 + (0.039 if xx < 0.2 else 0.0), -0.73, -0.59,
                    zt + 0.09, zt + 0.12), M["metal"], None, None)
    md.add(boru((0.29, -0.66, zt + 0.07), (0.40, -0.66, zt + 0.07), 0.009, seg=8), M["metal"], None, None)
    md.add(boru((0.40, -0.74, zt + 0.07), (0.40, -0.58, zt + 0.07), 0.005, seg=6), M["metal"], None, None)
    md.add(rbox((0.24, 0.48, 0.20), 0.012, 2), M["kirmizi"], Tr(-0.17, 0.52, zt + 0.10), 30)
    md.add(kutu(-0.292, -0.048, 0.278, 0.762, zt + 0.145, zt + 0.15), M["koyu"], None, None)
    md.add(sweep(yuvarla_yol([(-0.17, 0.42, zt + 0.20), (-0.17, 0.42, zt + 0.24), (-0.17, 0.62, zt + 0.24),
                              (-0.17, 0.62, zt + 0.20)], 0.015, 3), circle(0.007, 8)), M["koyu"], None, 40)
    md.add(rbox((0.23, 0.33, 0.016), 0.004, 1), M["plastik"], Tr(0.10, -0.20, zt + 0.008), 30)
    T = Tr(-0.015, -0.20, zt + 0.016) @ Ry(-12)
    md.add(rbox((0.008, 0.33, 0.22), 0.003, 1), M["plastik"], T @ Tr(-0.004, 0.0, 0.11), 30)
    md.add(ekran_dortgeni(0.0015, -0.155, 0.155, 0.012, 0.205), M["ekran"], T, None, lambda *_: None)
    md.add(rbox((0.12, 0.52, 0.006), 0.002, 1), M["koyu"], Tr(0.10, 0.06, zt + 0.003), 30)
    Tu = Tr(0.10, 0.18, zt + 0.0395) @ Rx(90)
    esya_ekle(md, make_uyluk(0), Tu)
    Tb = Tu @ Tr(0.0, 0.0, -UYLUK_YARI) @ Ry(55) @ Tr(0.0, 0.0, -BALDIR_YARI)
    esya_ekle(md, make_baldir(0), Tb)
    return md.finish()


def make_masa():
    M = lab_malzemeleri()
    ust = mat("masa_ust", (0.86, 0.86, 0.84), rough=0.45)
    md = Model("lab_bilgisayar_masasi")
    D, W, H = 0.80, 1.60, 0.74
    md.add(rbox((D, W, 0.025), 0.004, 1), ust, Tr(0.0, 0.0, H - 0.0125), 30)
    for sy in (1, -1):
        y = sy * (W / 2 - 0.10)
        md.add(rbox((0.07, 0.07, H - 0.07), 0.004, 1), M["koyu"], Tr(-0.05, y, 0.035 + (H - 0.07) / 2), 30)
        md.add(rbox((0.70, 0.07, 0.035), 0.006, 1), M["koyu"], Tr(0.0, y, 0.0175), 30)
        md.add(rbox((0.66, 0.05, 0.03), 0.004, 1), M["koyu"], Tr(0.0, y, H - 0.04), 30)
    md.add(rbox((0.05, W - 0.27, 0.06), 0.004, 1), M["koyu"], Tr(-0.05, 0.0, H - 0.20), 30)
    md.add(kutu(-D / 2 + 0.035, -D / 2 + 0.047, -W / 2 + 0.14, W / 2 - 0.14, H - 0.40, H - 0.06), M["gri"], None, None)
    # iki monitör (ekran "ekran", içe dönük), klavye, fare, kupa, kâğıtlar
    for sy in (1, -1):
        T = Tr(-0.17, sy * 0.31, H) @ Rz(-sy * 12)
        md.add(prism(rrect(-0.09, 0.09, -0.11, 0.11, 0.02, 2), 0.0, 0.012), M["koyu"], T, 30)
        md.add(rbox((0.03, 0.06, 0.26), 0.006, 1), M["koyu"], T @ Tr(-0.045, 0.0, 0.14), 30)
        md.add(rbox((0.018, 0.62, 0.37), 0.006, 2), M["koyu"], T @ Tr(-0.007, 0.0, 0.36), 30)
        md.add(rbox((0.04, 0.30, 0.20), 0.02, 2), M["koyu"], T @ Tr(-0.03, 0.0, 0.35), 30)
        md.add(prism(rect_k(-0.31, 0.31, 0.175, 0.545), 0.002, 0.008, holes=[rect_k(-0.299, 0.299, 0.192, 0.528)]),
               M["koyu"], T @ YZX, None)
        md.add(ekran_dortgeni(0.0045, -0.299, 0.299, 0.192, 0.528), M["ekran"], T, None, lambda *_: None)
    md.add(rbox((0.14, 0.44, 0.016), 0.004, 1), M["koyu"], Tr(0.15, -0.04, H + 0.008), 30)
    md.add(rbox((0.115, 0.415, 0.006)), M["gri"], Tr(0.15, -0.04, H + 0.016), None)
    md.add(rbox((0.22, 0.25, 0.003), 0.002, 1), M["koyu"], Tr(0.17, 0.33, H + 0.0015), 30)
    md.add(kure(0.032, 10, 5, 1.0, 0.62, 0.45), M["plastik"], Tr(0.17, 0.33, H + 0.003), 40)
    kupa = mat("kupa", (0.80, 0.30, 0.10), rough=0.35)
    md.add(lathe([(0.0, 0.0), (0.040, 0.0), (0.040, 0.10), (0.036, 0.10), (0.036, 0.008), (0.0, 0.008)], 16), kupa,
           Tr(0.05, 0.62, H), 40)
    md.add(sweep(yuvarla_yol([(0.05, 0.66, H + 0.075), (0.05, 0.69, H + 0.07), (0.05, 0.69, H + 0.03),
                              (0.05, 0.66, H + 0.025)], 0.012, 3), circle(0.005, 6)), kupa, None, 40)
    for k, (x, y, a) in enumerate(((0.12, 0.55, 8), (0.10, 0.52, -5))):
        md.add(rbox((0.21, 0.297, 0.0015)), M["beyaz"], Tr(x, y, H + 0.001 + 0.0016 * k) @ Rz(a), None)
    # masanın altında bilgisayar kasası
    md.add(rbox((0.42, 0.20, 0.44), 0.006, 1), M["koyu"], Tr(-0.10, -0.50, 0.225), 30)
    md.add(kutu(0.1105, 0.1115, -0.58, -0.42, 0.40, 0.408), M["led_mavi"], None, None)
    for k in range(6):
        md.add(kutu(0.1100, 0.1112, -0.57, -0.43, 0.10 + 0.03 * k, 0.112 + 0.03 * k), M["gri"], None, None)
    # ofis sandalyesi (masaya dönük)
    T = Tr(0.62, 0.05, 0.0) @ Rz(180 - 14)
    for k in range(5):
        a = math.radians(72 * k)
        md.add(cubuk((0.0, 0.0, 0.085), (0.30 * math.cos(a), 0.30 * math.sin(a), 0.065), 0.035, 0.028), M["koyu"], T, None)
        md.add(kure(0.027, 8, 4), M["koyu"], T @ Tr(0.30 * math.cos(a), 0.30 * math.sin(a), 0.027), 40)
    md.add(lathe([(0.0, 0.07), (0.045, 0.07), (0.035, 0.23), (0.0, 0.23)], 12), M["koyu"], T, 40)
    md.add(lathe([(0.022, 0.23), (0.022, 0.42)], 12), M["metal"], T, 40)
    md.add(rbox((0.48, 0.48, 0.075), 0.03, 2), M["kumas"], T @ Tr(0.02, 0.0, 0.46), 30)
    md.add(rbox((0.30, 0.20, 0.03), 0.01, 1), M["koyu"], T @ Tr(0.0, 0.0, 0.42), 30)
    md.add(cubuk((-0.12, 0.0, 0.43), (-0.25, 0.0, 0.62), 0.05, 0.02), M["koyu"], T, None)
    md.add(rbox((0.05, 0.46, 0.56), 0.02, 2), M["kumas"], T @ Tr(-0.25, 0.0, 0.84) @ Ry(-10), 30)
    for sy in (1, -1):
        md.add(cubuk((-0.02, sy * 0.25, 0.44), (-0.02, sy * 0.25, 0.64), 0.03, 0.02, up=(1, 0, 0)), M["koyu"], T, None)
        md.add(rbox((0.24, 0.06, 0.03), 0.01, 1), M["koyu"], T @ Tr(0.0, sy * 0.25, 0.655), 30)
    return md.finish()


def make_raf():
    M = lab_malzemeleri()
    bidon = mat("plastik_mavi", (0.08, 0.25, 0.58), rough=0.5)
    md = Model("lab_raf")
    D, W, H = 0.60, 1.80, 2.00
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = sx * (D / 2 - 0.02), sy * (W / 2 - 0.02)
            md.add(kutu(x - 0.02, x + 0.02, y - 0.002, y + 0.002, 0.0, H), M["mavi"], None, None)
            md.add(kutu(x - 0.002, x + 0.002, y - 0.02, y + 0.02, 0.0, H), M["mavi"], None, None)
            md.add(kutu(x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.0, 0.006), M["koyu"], None, None)
    raflar = (0.10, 0.55, 1.00, 1.45, 1.90)
    for z in raflar:
        md.add(kutu(-D / 2, D / 2, -W / 2, W / 2, z - 0.025, z), M["gri"], None, None)
        md.add(kutu(D / 2 - 0.004, D / 2, -W / 2, W / 2, z - 0.045, z), M["gri"], None, None)
    for z0, z1 in ((0.10, 1.00), (1.00, 1.90)):
        for sgn in (1, -1):
            md.add(cubuk((-D / 2 + 0.01, -sgn * (W / 2 - 0.03), z0), (-D / 2 + 0.01, sgn * (W / 2 - 0.03), z1), 0.004, 0.03,
                         up=(1, 0, 0)), M["mavi"], None, None)

    def koli(x, y, z, a, b, c, aci=0.0):
        md.add(rbox((a, b, c), 0.003, 1), M["karton"], Tr(x, y, z + c / 2) @ Rz(aci), 30, uv_duz(2.0, 2.0))

    # en alt: büyük koliler ve batarya kasası
    koli(0.0, -0.52, 0.10, 0.50, 0.55, 0.36, 3)
    koli(0.02, 0.06, 0.10, 0.46, 0.50, 0.30, -2)
    md.add(rbox((0.40, 0.42, 0.24), 0.01, 2), M["koyu"], Tr(0.0, 0.60, 0.10 + 0.12), 30)
    md.add(kutu(0.20, 0.201, 0.45, 0.75, 0.30, 0.31), M["led_yesil"], None, None)
    # ikinci raf: dört mavi kutu ve etiketleri
    for k in range(4):
        y = -0.66 + 0.44 * k
        md.add(rbox((0.40, 0.38, 0.19), 0.008, 1), bidon, Tr(0.02, y, 0.55 + 0.095), 30)
        md.add(kutu(0.2205, 0.2215, y - 0.06, y + 0.06, 0.55 + 0.11, 0.55 + 0.15), M["beyaz"], None, None)
    # üçüncü raf: yedek bacaklar (kalabalık modeli), aktüatörler, kablo makarası
    for k, y in enumerate((-0.55, -0.20)):
        Tu = Tr(0.02, y, 1.00 + 0.034) @ Rx(90) @ Rz(0)
        esya_ekle(md, make_uyluk(1), Tu)
        esya_ekle(md, make_baldir(1), Tu @ Tr(0.0, 0.0, -UYLUK_YARI) @ Ry(40) @ Tr(0.0, 0.0, -BALDIR_YARI))
    for k, y in enumerate((0.18, 0.30)):
        md.add(lathe([(0.0, 0.0), (0.040, 0.0), (0.042, 0.004), (0.042, 0.050), (0.040, 0.054), (0.0, 0.054)], 16),
               M["koyu"], Tr(0.05, y, 1.00), 40)
        md.add(lathe([(0.0, 0.054), (0.034, 0.054), (0.034, 0.058), (0.0, 0.058)], 16), M["turuncu"], Tr(0.05, y, 1.00), 40)
    md.add(lathe([(0.0, 0.0), (0.16, 0.0), (0.16, 0.012), (0.06, 0.012), (0.06, 0.13), (0.16, 0.13), (0.16, 0.142),
                  (0.0, 0.142)], 20), M["koyu"], Tr(0.05, 0.62, 1.00 + 0.16) @ Rx(90) @ Tr(0, 0, -0.071), 40)
    md.add(lathe([(0.061, 0.012), (0.14, 0.012), (0.14, 0.13), (0.061, 0.13)], 20), M["turuncu"],
           Tr(0.05, 0.62, 1.00 + 0.16) @ Rx(90) @ Tr(0, 0, -0.071), 40)
    # dördüncü raf: yedek gövde kabuğu (kalabalık modeli) ve küçük koliler
    esya_ekle(md, make_govde(1), Tr(0.02, -0.38, 1.45 + 0.098) @ Rz(90))
    koli(0.05, 0.30, 1.45, 0.30, 0.25, 0.20, 4)
    koli(0.0, 0.62, 1.45, 0.34, 0.30, 0.26, -3)
    # en üst: koliler
    koli(0.0, -0.45, 1.90, 0.48, 0.60, 0.08, 2)
    koli(0.02, 0.30, 1.90, 0.40, 0.45, 0.10, -4)
    return md.finish()


def make_sunucu():
    M = lab_malzemeleri()
    md = Model("lab_sunucu")
    D, W, H = 1.00, 0.60, 2.00
    xf = D / 2 - 0.05      # sunucu ön yüzleri
    md.add(kutu(-D / 2, D / 2, -W / 2, W / 2, 0.0, 0.06), M["koyu"], None, None)
    for sy in (1, -1):
        y0, y1 = sorted((sy * W / 2, sy * (W / 2 - 0.018)))
        md.add(kutu(-D / 2, D / 2 - 0.03, y0, y1, 0.06, H - 0.03), M["koyu"], None, None)
    md.add(kutu(-D / 2, D / 2, -W / 2, W / 2, H - 0.03, H), M["koyu"], None, None)
    md.add(kutu(-D / 2, -D / 2 + 0.015, -W / 2 + 0.018, W / 2 - 0.018, 0.06, H - 0.03), M["koyu"], None, None)
    for sy in (1, -1):
        md.add(kutu(xf - 0.02, xf, sy * 0.232 - 0.012, sy * 0.232 + 0.012, 0.08, H - 0.05), M["metal"], None, None)
    for k in range(2):
        md.add(lathe([(0.0, 0.0), (0.09, 0.0), (0.09, 0.003), (0.0, 0.003)], 16), M["plastik"],
                Tr(-0.15 + 0.3 * k, 0.0, H), 30)
    # sunucular: 1U = 44,45 mm; ön yüz, sürücü yuvaları, LED'ler
    rng = np.random.default_rng(71)
    U = 0.04445
    duzen = [1, 1, 2, 1, 2, 4, 2, 1, 1, 2, 2, 4, 1, 1, 2, 2, 1, 4, 2]
    z = 0.10
    ledler = [M["led_yesil"], M["led_mavi"], M["led_yesil"], M["led_turuncu"]]
    for k, n in enumerate(duzen):
        z1 = z + n * U
        if z1 > H - 0.20:
            break
        renk = M["metal"] if k % 3 != 2 else M["plastik"]
        md.add(kutu(xf - 0.02, xf + 0.002, -0.22, 0.22, z + 0.001, z1 - 0.001), renk, None, None)
        if n >= 2:
            for i in range(6):
                for j in range(n - 1):
                    yy = -0.17 + 0.062 * i
                    zz = z + 0.008 + j * U
                    md.add(kutu(xf + 0.002, xf + 0.006, yy, yy + 0.054, zz, zz + U - 0.012), M["koyu"], None, None)
        for i in range(2 + int(rng.integers(0, 3))):
            yy = 0.195 - 0.012 * i
            md.add(kutu(xf + 0.002, xf + 0.005, yy - 0.003, yy + 0.003, z + 0.012, z + 0.018), ledler[(k + i) % 4], None, None)
        z = z1
    # en üstte ağ anahtarı ve renkli bağlantı kabloları
    zs = H - 0.17
    md.add(kutu(xf - 0.02, xf + 0.002, -0.22, 0.22, zs, zs + U), M["plastik"], None, None)
    kablo = [mat("kablo_mavi", (0.05, 0.25, 0.70), rough=0.5), mat("kablo_sari", (0.85, 0.65, 0.05), rough=0.5)]
    for i in range(12):
        yy = -0.20 + 0.034 * i
        md.add(kutu(xf + 0.002, xf + 0.006, yy, yy + 0.014, zs + 0.012, zs + 0.024), M["koyu"], None, None)
        md.add(kutu(xf + 0.002, xf + 0.004, yy + 0.016, yy + 0.020, zs + 0.030, zs + 0.034), M["led_yesil"], None, None)
        if i % 3 != 1:
            yol = yuvarla_yol([(xf + 0.006, yy + 0.007, zs + 0.018), (xf + 0.03, yy + 0.007, zs + 0.018),
                               (xf + 0.03, (yy + 0.007) * 0.4 + 0.12 * (1 if i > 5 else -1), zs - 0.06),
                               (xf + 0.004, 0.232 * (1 if i > 5 else -1), zs - 0.12)], 0.02, 3)
            md.add(sweep(yol, circle(0.0028, 5)), kablo[i % 2], None, 40)
    # cam ön kapak (yarı saydam), çerçeve ve kol
    xk = D / 2 - 0.02
    for ya, yb, za, zb in ((-W / 2, W / 2, 0.06, 0.10), (-W / 2, W / 2, H - 0.07, H - 0.03),
                           (-W / 2, -W / 2 + 0.04, 0.06, H - 0.03), (W / 2 - 0.04, W / 2, 0.06, H - 0.03)):
        md.add(kutu(xk, xk + 0.02, ya, yb, za, zb), M["koyu"], None, None)
    md.add(kutu(xk + 0.008, xk + 0.012, -W / 2 + 0.04, W / 2 - 0.04, 0.10, H - 0.07), M["cam"], None, None)
    md.add(kutu(xk + 0.02, xk + 0.04, -W / 2 + 0.05, -W / 2 + 0.07, 0.85, 1.15), M["metal"], None, None)
    for sx in (1, -1):
        for sy in (1, -1):
            md.add(lathe([(0.0, 0.0), (0.025, 0.0), (0.025, 0.02)], 8), M["metal"], Tr(sx * (D / 2 - 0.06), sy * (W / 2 - 0.06), 0.0), 30)
    return md.finish()


def make_sarj():
    M = lab_malzemeleri()
    bakir = mat("bakir", (0.85, 0.50, 0.28), rough=0.3, metal=1.0)
    md = Model("lab_sarj_istasyonu")
    L, Wd = 0.95, 0.70
    md.add(rbox((L, Wd, 0.03), 0.008, 1), M["kaucuk"], Tr(0.0, 0.0, 0.015), 30)
    md.add(prism([(0.0, 0.0), (0.09, 0.0), (0.0, 0.028)], -Wd / 2 + 0.01, Wd / 2 - 0.01), M["kaucuk"],
           Tr(L / 2 - 0.004, 0.0, 0.0) @ XZY, None)
    for sy in (1, -1):
        md.add(dortgen([(-L / 2 + 0.02, sy * 0.33 - 0.02, 0.0302), (L / 2 - 0.02, sy * 0.33 - 0.02, 0.0302),
                        (L / 2 - 0.02, sy * 0.33 + 0.02, 0.0302), (-L / 2 + 0.02, sy * 0.33 + 0.02, 0.0302)]),
               M["sari"], None, None)
        md.add(rbox((0.62, 0.035, 0.07), 0.012, 2), M["beyaz"], Tr(-0.08, sy * 0.27, 0.065), 30)
        md.add(rbox((0.11, 0.035, 0.008), 0.002, 1), bakir, Tr(-0.02, sy * 0.045, 0.034), 30)
    # arka kule: beyaz gövde, durum ekranı, şarj LED'i, koyu yüz
    md.add(rbox((0.13, 0.26, 0.56), 0.03, 3), M["beyaz"], Tr(-0.40, 0.0, 0.31), 35)
    md.add(rbox((0.006, 0.20, 0.30), 0.003, 1), M["koyu"], Tr(-0.335, 0.0, 0.40), 30)
    md.add(ekran_dortgeni(-0.3305, -0.075, 0.075, 0.42, 0.505), M["ekran"], None, None, lambda *_: None)
    md.add(dortgen([(-0.3335, -0.08, 0.32), (-0.3335, 0.08, 0.32), (-0.3335, 0.08, 0.335), (-0.3335, -0.08, 0.335)]),
           M["led_yesil"], None, None)
    md.add(rbox((0.05, 0.16, 0.05), 0.01, 2), M["koyu"], Tr(-0.33, 0.0, 0.07), 30)
    md.add(rbox((0.02, 0.08, 0.03), 0.004, 1), bakir, Tr(-0.30, 0.0, 0.07), 30)
    md.add(sweep(yuvarla_yol([(-0.465, 0.0, 0.12), (-0.50, 0.0, 0.12), (-0.50, 0.0, 0.012), (-0.56, 0.0, 0.012)], 0.03, 4),
                 circle(0.011, 8)), M["koyu"], None, 40)
    # zemine boyalı park çerçevesi
    a, b, w = 0.60, 0.46, 0.05
    for x0, x1, y0, y1 in ((-a, a, -b, -b + w), (-a, a, b - w, b), (-a, -a + w, -b, b), (a - w, a, -b, b)):
        md.add(dortgen([(x0, y0, 0.0015), (x1, y0, 0.0015), (x1, y1, 0.0015), (x0, y1, 0.0015)]), M["sari"], None, None)
    return md.finish()


def make_bariyer():
    M = lab_malzemeleri()
    md = Model("lab_bariyer")
    for x in (-0.95, 0.95):
        md.add(rbox((0.05, 0.05, 1.0), 0.006, 1), M["sari"], Tr(x, 0.0, 0.52), 30)
        md.add(rbox((0.056, 0.056, 0.02), 0.006, 1), M["koyu"], Tr(x, 0.0, 1.03), 30)
        md.add(rbox((0.08, 0.55, 0.04), 0.01, 2), M["kaucuk"], Tr(x, 0.0, 0.02), 30)
        for sy in (1, -1):
            md.add(rbox((0.07, 0.06, 0.02), 0.005, 1), M["sari"], Tr(x, sy * 0.24, 0.05), 30)
        md.add(lathe([(0.020 + 0.005 * math.cos(t), 0.005 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 7)[:-1]],
                     10, closed=True), M["metal"], Tr(x + (0.035 if x > 0 else -0.035), 0.0, 0.90) @ Ry(90), 30)
    md.add(boru((-0.95, 0.0, 0.97), (0.95, 0.0, 0.97), 0.024, seg=16), M["sari"], None, 40)
    md.add(boru((-0.95, 0.0, 0.50), (0.95, 0.0, 0.50), 0.020, seg=16), M["sari"], None, 40)
    md.add(rbox((1.84, 0.018, 0.26), 0.004, 1), M["tehlike"], Tr(0.0, 0.0, 0.73), 30,
           lambda b, uvl: [setattr(lp[uvl], "uv", (lp.vert.co.x * 2.0 * (1 if lp.vert.co.y > 0 else -1),
                                                    lp.vert.co.z * 2.0)) for f in b.faces for lp in f.loops])
    for x in (-0.6, 0.0, 0.6):
        for z in (0.60, 0.86):
            md.add(rbox((0.03, 0.026, 0.02), 0.004, 1), M["metal"], Tr(x, 0.0, z), 30)
    return md.finish()


def make_koni():
    M = lab_malzemeleri()
    refl = mat("reflektor", (0.92, 0.92, 0.92), rough=0.25)
    md = Model("lab_koni")
    md.add(rbox((0.36, 0.36, 0.03), 0.02, 2), M["kaucuk"], Tr(0.0, 0.0, 0.015), 30)
    md.add(lathe([(0.15, 0.03), (0.15, 0.04), (0.135, 0.045)], 24), M["kaucuk"], None, 40)

    def r(z):
        return 0.135 + (0.028 - 0.135) * (z - 0.045) / (0.50 - 0.045)

    bantlar = [(0.045, 0.24, M["turuncu"]), (0.24, 0.31, refl), (0.31, 0.36, M["turuncu"]), (0.36, 0.41, refl),
               (0.41, 0.50, M["turuncu"])]
    for z0, z1, m in bantlar:
        md.add(lathe([(r(z0), z0), (r(z1), z1)], 24), m, None, 40)
    md.add(lathe([(0.028, 0.50), (0.024, 0.506), (0.0, 0.506)], 24), M["turuncu"], None, 40)
    return md.finish()


BUYUK_EKRAN = dict(w=3.0, h=1.6875, kasa=0.025, derin=0.06, aski=0.05)


def make_buyuk_ekran():
    """Duvar ekranı: orijin kasanın alt kenarının ortası, duvar düzleminde (askının arkası); ekran +X'e bakar"""
    M = lab_malzemeleri()
    md = Model("lab_buyuk_ekran")
    E = BUYUK_EKRAN
    W, H = E["w"] + 2 * E["kasa"], E["h"] + 2 * E["kasa"]
    x0 = E["aski"]
    for sy in (1, -1):
        md.add(kutu(0.0, x0, sy * 0.55 - 0.03, sy * 0.55 + 0.03, 0.25, H - 0.25), M["koyu"], None, None)
    for z in (0.40, H - 0.40):
        md.add(kutu(0.01, x0, -0.70, 0.70, z - 0.03, z + 0.03), M["koyu"], None, None)
    # gövde (koyu), önünde 10 mm'lik çerçeve halkası; ekran yüzeyi çerçevenin 6 mm gerisinde, gövdenin 4 mm önünde
    # (uzaktan bakınca derinlik çakışması olmasın)
    xg = x0 + E["derin"] - 0.010
    md.add(rbox((E["derin"] - 0.010, W, H), 0.008, 2), M["koyu"], Tr(x0 + (E["derin"] - 0.010) / 2, 0.0, H / 2), 30)
    md.add(prism(rect_k(-W / 2, W / 2, 0.0, H), xg, xg + 0.010, holes=[rect_k(-E["w"] / 2, E["w"] / 2, E["kasa"],
                                                                              E["kasa"] + E["h"])]), M["koyu"], YZX, None)
    xs = xg + 0.004
    md.add(ekran_dortgeni(xs, -E["w"] / 2, E["w"] / 2, E["kasa"], E["kasa"] + E["h"]), M["ekran"], None, None,
           lambda *_: None)
    md.add(rbox((0.035, 0.30, 0.035), 0.008, 2), M["koyu"], Tr(x0 + E["derin"] - 0.012, 0.0, H + 0.0175), 30)
    mercek(md, dict(metal=M["metal"], kamera=mat("kamera_cam", (0.006, 0.008, 0.014), rough=0.06, coat=1.0)),
           Tr(x0 + E["derin"] + 0.0058, 0.0, H + 0.0175) @ Ry(90), 0.007, 12)
    md.add(kutu(xg + 0.010, xg + 0.012, -0.004, 0.004, 0.008, 0.014), M["led_mavi"], None, None)
    return md.finish()


def make_kablo_kanali():
    M = lab_malzemeleri()
    md = Model("lab_kablo_kanali")
    L = 2.0
    prof = [(-0.15, 0.0), (0.15, 0.0), (0.05, 0.05), (-0.05, 0.05)]
    b = prism(prof, -L / 2 + 0.01, L / 2 - 0.01, bottom=False)
    bmesh.ops.transform(b, matrix=YZX, verts=b.verts)
    b.normal_update()
    for f in b.faces:
        f.material_index = 1 if f.normal.z > 0.99 else 0
    md.add(b, [M["kaucuk"], M["sari"]], None, None)
    for sy in (1, -1):   # kaymaz nervürler
        for k in range(3):
            yy = sy * (0.07 + 0.024 * k)
            zz = 0.05 * (0.15 - abs(yy)) / 0.10
            md.add(cubuk((-L / 2 + 0.03, yy, zz), (L / 2 - 0.03, yy, zz), 0.008, 0.006), M["kaucuk"], None, None)
    md.add(kutu(L / 2 - 0.01, L / 2 + 0.02, -0.03, 0.03, 0.0, 0.03), M["kaucuk"], None, None)   # birleştirme dili
    md.add(kutu(-L / 2 - 0.0, -L / 2 + 0.01, -0.12, 0.12, 0.0, 0.035), M["kaucuk"], None, None)
    return md.finish()


def make_sondurucu():
    M = lab_malzemeleri()
    etiket = mat("etiket", (0.90, 0.89, 0.84), rough=0.5)
    md = Model("lab_yangin_sondurucu")
    # ayaklı tutucu: taban, arka direk, levha, kelepçe
    md.add(rbox((0.30, 0.30, 0.015), 0.004, 1), M["kirmizi"], Tr(0.0, 0.0, 0.0075), 30)
    md.add(rbox((0.04, 0.05, 1.45), 0.004, 1), M["kirmizi"], Tr(-0.13, 0.0, 0.74), 30)
    md.add(rbox((0.012, 0.22, 0.30), 0.004, 1), M["kirmizi"], Tr(-0.104, 0.0, 1.30), 30)
    for k, satir in enumerate(("YANGIN", "SÖNDÜRÜCÜ")):
        md.add(yazi_bm(satir, 0.034, 2), etiket,
               Tr(-0.0975, 0.0, 1.335 - 0.05 * k) @ Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))), None)
    md.add(sweep(yuvarla_yol([(-0.11, -0.085, 0.42), (0.02, -0.095, 0.42), (0.10, 0.0, 0.42), (0.02, 0.095, 0.42),
                              (-0.11, 0.085, 0.42)], 0.05, 4), rect(0.012, 0.03)), M["koyu"], None, 40)
    # söndürücü: gövde, etiket bandı, vana başı, kol, manometre, hortum ve nozul, emniyet pimi
    xc = 0.0
    md.add(lathe([(0.0, 0.015), (0.075, 0.015), (0.080, 0.025), (0.080, 0.47), (0.070, 0.51), (0.045, 0.535),
                  (0.022, 0.545), (0.0, 0.546)], 20), M["kirmizi"], Tr(xc, 0.0, 0.0), 40)
    md.add(lathe([(0.0806, 0.17), (0.0806, 0.33)], 20), etiket, Tr(xc, 0.0, 0.0), 40)
    md.add(lathe([(0.0, 0.54), (0.020, 0.54), (0.020, 0.575), (0.016, 0.58), (0.0, 0.58)], 12), M["metal"], Tr(xc, 0, 0), 40)
    md.add(rbox((0.07, 0.035, 0.03), 0.006, 1), M["metal"], Tr(xc + 0.01, 0.0, 0.595), 30)
    md.add(cubuk((xc - 0.02, 0.0, 0.61), (xc + 0.11, 0.0, 0.62), 0.022, 0.008), M["koyu"], None, None)
    md.add(cubuk((xc - 0.02, 0.0, 0.585), (xc + 0.10, 0.0, 0.565), 0.022, 0.008), M["koyu"], None, None)
    md.add(lathe([(0.0, 0.0), (0.018, 0.0), (0.018, 0.006), (0.0, 0.006)], 14), M["metal"],
           Tr(xc + 0.03, 0.0, 0.60) @ Ry(90) @ Tr(0, 0, 0.012), 30)
    md.add(lathe([(0.0, 0.0061), (0.015, 0.0061)], 14), etiket, Tr(xc + 0.03, 0.0, 0.60) @ Ry(90) @ Tr(0, 0, 0.012), None)
    md.add(sweep(yuvarla_yol([(xc - 0.02, 0.0, 0.59), (xc - 0.06, 0.0, 0.56), (xc - 0.09, 0.03, 0.40),
                              (xc - 0.085, 0.05, 0.24)], 0.05, 4), circle(0.009, 8)), M["koyu"], None, 40)
    md.add(lathe([(0.0, 0.0), (0.012, 0.0), (0.010, 0.07), (0.0, 0.072)], 10), M["koyu"],
           Tr(xc - 0.085, 0.05, 0.24) @ Rx(180), 40)
    md.add(lathe([(0.012 + 0.003 * math.cos(t), 0.003 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 7)[:-1]], 10,
                 closed=True), M["sari"], Tr(xc + 0.05, 0.03, 0.60) @ Rx(90), 30)
    return md.finish()


# ------------------------------------------------------------------ laboratuvar bilgi dosyası, yerleşim, önizleme
LAB_DOSYALARI = [("lab_salon.glb", make_salon), ("lab_zemin_isaretleri.glb", make_isaretler),
                 ("lab_tezgah.glb", make_tezgah), ("lab_bilgisayar_masasi.glb", make_masa), ("lab_raf.glb", make_raf),
                 ("lab_sunucu.glb", make_sunucu), ("lab_sarj_istasyonu.glb", make_sarj), ("lab_bariyer.glb", make_bariyer),
                 ("lab_koni.glb", make_koni), ("lab_buyuk_ekran.glb", make_buyuk_ekran),
                 ("lab_kablo_kanali.glb", make_kablo_kanali), ("lab_yangin_sondurucu.glb", make_sondurucu)]


def yerlesim():
    """Önerilen yerleşim (Godot): (dosya, x, z, yaw derece). Sağ duvar z = +18 (önü −Z: yaw +90), sol duvar z = −18
    (yaw −90), uzak duvar x = 48 (yaw 180), arka duvar x = −12 (yaw 0). Eşyalar kolonların arasına (bölme ortaları) gelir"""
    Y = SALON["y"]
    y = []
    sag = [("lab_bilgisayar_masasi.glb", -9.0, 0.45), ("lab_bilgisayar_masasi.glb", -3.0, 0.45),
           ("lab_tezgah.glb", 3.0, 0.42), ("lab_tezgah.glb", 9.0, 0.42), ("lab_raf.glb", 14.0, 0.34),
           ("lab_raf.glb", 16.0, 0.34), ("lab_sunucu.glb", 20.4, 0.55), ("lab_sunucu.glb", 21.0, 0.55),
           ("lab_sunucu.glb", 21.6, 0.55), ("lab_tezgah.glb", 27.0, 0.42), ("lab_raf.glb", 33.0, 0.34),
           ("lab_raf.glb", 39.0, 0.34), ("lab_yangin_sondurucu.glb", 0.75, 0.30),
           ("lab_yangin_sondurucu.glb", 18.75, 0.30), ("lab_yangin_sondurucu.glb", 36.75, 0.30)]
    sol = [("lab_sarj_istasyonu.glb", -10.0, 0.62), ("lab_sarj_istasyonu.glb", -8.6, 0.62),
           ("lab_sarj_istasyonu.glb", -4.0, 0.62), ("lab_sarj_istasyonu.glb", -2.6, 0.62),
           ("lab_raf.glb", 3.0, 0.34), ("lab_tezgah.glb", 9.0, 0.42), ("lab_bilgisayar_masasi.glb", 15.0, 0.45),
           ("lab_raf.glb", 21.0, 0.34), ("lab_tezgah.glb", 27.0, 0.42), ("lab_bilgisayar_masasi.glb", 33.0, 0.45),
           ("lab_yangin_sondurucu.glb", 0.75, 0.30), ("lab_yangin_sondurucu.glb", 18.75, 0.30),
           ("lab_yangin_sondurucu.glb", 36.75, 0.30)]
    for d, x, derin in sag:
        y.append((d, x, Y - derin, 90.0))
    for d, x, derin in sol:
        y.append((d, x, -(Y - derin), -90.0))
    y.append(("lab_buyuk_ekran.glb", SALON["x1"], 0.0, 180.0, 2.2))
    y.append(("lab_buyuk_ekran.glb", SALON["x0"], 0.0, 0.0, 2.9))   # arka duvarda kontrol odası camının üstünde
    for x in range(0, 37, 2):
        for s in (1, -1):
            y.append(("lab_bariyer.glb", float(x), s * 13.3, 0.0))
    for x, z in ((36.6, -11.0), (36.6, -5.0), (36.6, 5.0), (36.6, 11.0), (-1.6, -13.3), (-1.6, 13.3), (37.6, -13.3),
                 (37.6, 13.3)):
        y.append(("lab_koni.glb", x, z, 0.0))
    for x in (-10.0, -8.0, -6.0):
        y.append(("lab_kablo_kanali.glb", x, 16.2, 0.0))
    return [t if len(t) == 5 else t + (0.0,) for t in y]


def lab_bilgi_yaz():
    def ogeler(dosya, **ek):
        sb = SINIR[dosya]
        d = {"dosya": dosya, "ucgen": UCGEN[dosya], "bayt": BOYUT[dosya], "sinir_kutusu": sb, "malzemeler": MALZ[dosya],
             "boyut": [round(sb["max"][k] - sb["min"][k], 3) for k in range(3)]}
        d.update(ek)
        return d

    S = SALON
    pencereler = []
    bolmeler = [S["x0"]] + CERCEVELER + [S["x1"]]
    for s in (1, -1):
        for a, b in zip(bolmeler[:-1], bolmeler[1:]):
            pencereler.append({"merkez": godot(((a + b) / 2, s * (S["y"] + S["t"] / 2), sum(PENCERE_Z) / 2)),
                               "boyut": [round(b - a - 1.5, 3), round(PENCERE_Z[1] - PENCERE_Z[0], 3)],
                               "ic_normal": godot_yon((0, -s, 0))})
    for x, s in ((S["x1"], 1), (S["x0"], -1)):
        for ya, yb in ((-16.4, -6.6), (-5.4, 5.4), (6.6, 16.4)):
            pencereler.append({"merkez": godot((x + s * S["t"] / 2, (ya + yb) / 2, sum(UC_PENCERE_Z) / 2)),
                               "boyut": [round(yb - ya, 3), round(UC_PENCERE_Z[1] - UC_PENCERE_Z[0], 3)],
                               "ic_normal": godot_yon((-s, 0, 0))})
    yer = [{"dosya": d, "konum": [x, yy, z], "yaw_derece": a} for d, x, z, a, yy in yerlesim()]
    toplam = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)   # klasördeki bütün robot_/lab_ glb'leri
                 if f.endswith(".glb") and f.startswith(("robot_", "lab_")))
    bilgi = {
        "aciklama": "Godot koordinatı: +X ileri (robotların yürüme yönü), +Y yukarı, +Z sağ; metre. Salonun ve zemin "
                    "işaretlerinin orijini dünya orijini (robotların başlangıç noktası, zemin y = 0). Eşyaların orijini "
                    "ayak izinin ortası, zeminde (büyük ekranın orijini kasanın alt kenarının ortası, duvar düzleminde); "
                    "eşyaların önü +X'e bakar, yaw = Y ekseni çevresinde (Godot rotation.y, derece). Üretici: "
                    "tools/blender/robot_varliklari.py",
        "salon": ogeler("lab_salon.glb",
                        ic_sinirlar={"x": [S["x0"], S["x1"]], "y": [0.0, CATI_ALTI], "z": [-S["y"], S["y"]]},
                        duvar_kalinligi=S["t"], zemin_y=0.0,
                        test_alani={"x": list(TEST_ALANI["x"]), "z": list(TEST_ALANI["z"]),
                                    "not": "zeminden yükselen hiçbir geometri yok (salon dosyası burada yalnızca zemindir); "
                                           "yerleşim önerilerindeki eşyalar |z| ≥ 13 ya da x ≤ −1,6 / x ≥ 36,6'da"},
                        makas_alt_y=round(MAKAS["alt"] - 0.09, 3), makas_ust_y=round(MAKAS["ust"] + 0.10, 3),
                        cati_alti_y=CATI_ALTI,
                        cerceve_x=CERCEVELER,
                        kolonlar_xz=BILGI["kolonlar"],
                        kolon_notu="H kolonlar (0,30 × 0,29 m) yalnızca duvar boyunca; uzun duvarlardakilerin önünde "
                                   "1 m'lik sarı–siyah koruma (duvardan 0,35 m içeri taşar)",
                        pencereler=pencereler,
                        pencere_notu="'pencere' malzemesi buzlu cam: opak, hafif ışıyan (güç 1,4); dışarısı görünmez. "
                                     "Gerçek cam istenirse malzeme saydam yapılabilir (arkasında gökyüzü olmalı)",
                        isikliklar={"merkezler": BILGI["isikliklar"], "boyut_xz": list(ISIKLIK_BOY), "y": round(CATI_ALTI - 0.012, 3)},
                        tavan_lambalari={"isik_yuzeyi_merkezleri": BILGI["lambalar"], "boyut_xz": list(LAMBA_BOY),
                                         "yon": [0.0, -1.0, 0.0], "malzeme": "isik (ışıyan, beyaz, güç 5)",
                                         "oneri": "ışıyan malzeme sahneyi aydınlatmaz: her lamba satırına (aynı z'deki 10 "
                                                  "lamba) bir ya da iki aşağı bakan SpotLight3D/OmniLight3D, ya da 40 "
                                                  "lambanın yerine 8–12 gruplu ışık + WorldEnvironment ortam ışığı; "
                                                  "gölge yalnızca test alanının üstündekilerde"},
                        kapilar={"seksiyonel": {"merkez": godot((S["x1"], (RULO_KAPI["y0"] + RULO_KAPI["y1"]) / 2, 0.0)),
                                                "genislik": RULO_KAPI["y1"] - RULO_KAPI["y0"], "yukseklik": RULO_KAPI["h"],
                                                "duvar": "uzak (x = 48)"},
                                 "yangin_cikislari": [{"duvar": d, "merkez": godot((x, (a + b) / 2, 0.0)),
                                                       "genislik": round(b - a, 3), "yukseklik": 2.15}
                                                      for d, x, a, b in INSAN_KAPI],
                                 "kontrol_odasi_cami": {"duvar": "arka (x = −12)",
                                                        "merkez": godot((S["x0"], 0.0, (KONTROL_CAMI["z0"] + KONTROL_CAMI["z1"]) / 2)),
                                                        "genislik": KONTROL_CAMI["y1"] - KONTROL_CAMI["y0"]}},
                        havalandirma_kanallari={"z": [KANAL["y"], -KANAL["y"]], "y": KANAL["z"], "yaricap": KANAL["r"]},
                        zemin="cilalı beton / epoksi: 6 m'lik levhalar (derzler dokunun kenarında), 1024 px renk dokusu "
                              "(JPEG, dosyaya gömülü), levhalar rastgele döndürülüp aynalanır; pürüzlülük 0,30",
                        yazi="uzak duvarda 'ROBOT LABORATUVARI' (y ≈ 4,65)"),
        "zemin_isaretleri": ogeler("lab_zemin_isaretleri.glb", y=ISARET["y"],
                                   baslangic_cizgisi={"x": 0.0, "genislik": ISARET["baslangic"], "z": list(TEST_ALANI["z"])},
                                   metre_cizgileri={"x": "1 … 35 (her metre)", "ince_genislik": ISARET["ince"],
                                                    "kalin_genislik_5m": ISARET["kalin"], "z": list(TEST_ALANI["z"]),
                                                    "not": "çizgiler adlarındaki x'in ortasında"},
                                   orta_cizgi={"z": 0.0, "genislik": ISARET["orta"], "kesik": "her metrenin x + 0,25 … x + 0,75 arası"},
                                   sinirlar={"z": [-ISARET["sinir_z"], ISARET["sinir_z"]], "x": [-1.0, TEST_ALANI["x"][1] + 1.0],
                                             "genislik": ISARET["sinir"], "renk": "sarı (isaret_sari); sonda ve başta da"},
                                   sayilar={"metin": ["%d m" % k for k in range(5, 36, 5)], "z": [-9.5, -2.5, 2.5, 9.5],
                                            "x": "çizginin 0,48 m önü", "yukseklik": ISARET["sayi_boy"],
                                            "okuma": "başlangıçtan +X'e bakan kişi okur (harflerin üstü +X, satır +Z yönünde)"},
                                   baslangic_yazisi={"metin": "BAŞLANGIÇ", "merkezler": [godot((-0.55, -6.0, 0.0)), godot((-0.55, 6.0, 0.0))]}),
        "esyalar": {
            "tezgah": ogeler("lab_tezgah.glb", on_yon=[1, 0, 0],
                             notlar="0,75 × 1,80 m, tezgâh 0,90 m; delikli pano ve aletler, üst raf altında LED (isik), "
                                    "mengene, alet kutusu, açık dizüstü (ekran), yedek robot bacağı (robot malzemeleriyle)"),
            "bilgisayar_masasi": ogeler("lab_bilgisayar_masasi.glb", on_yon=[1, 0, 0],
                                        ekranlar="iki 24\" monitör, içe 12° dönük; 'ekran' UV'si her ekranda 0–1",
                                        notlar="1,60 × 0,80 m, 0,74 m; sandalye önde (+X'e 0,9 m'ye kadar uzanır)"),
            "raf": ogeler("lab_raf.glb", on_yon=[1, 0, 0],
                          notlar="1,80 × 0,60 × 2,00 m çelik raf; koliler, mavi kutular, yedek bacaklar ve gövde kabuğu "
                                 "(robot kalabalık modelleri), aktüatörler, kablo makarası"),
            "sunucu": ogeler("lab_sunucu.glb", on_yon=[1, 0, 0],
                             notlar="0,60 × 1,00 × 2,00 m kabin; cam kapak (cam, alfa BLEND), sunucular ve ağ anahtarı "
                                    "(led_yesil, led_mavi, led_turuncu ışıyan); kabinler yan yana 0,60 m aralıkla dizilir"),
            "sarj_istasyonu": ogeler("lab_sarj_istasyonu.glb", on_yon=[1, 0, 0],
                                     robot_konumu={"govde_merkezi": [0.0, 0.10, 0.0], "yaw_derece": 180.0,
                                                   "not": "robot önden (+X'ten) girip kuleye bakarak yatar; bakır kontaklar "
                                                          "x = −0,02'de"},
                                     notlar="kauçuk taban ve rampa, beyaz kılavuzlar, kule (durum ekranı 'ekran', şarj "
                                            "LED'i led_yesil), kablo, zeminde sarı park çerçevesi"),
            "bariyer": ogeler("lab_bariyer.glb", uzunluk=2.0, eksen="X",
                              notlar="x = ±1,0 arasında; uç uca 2 m aralıkla dizilir; sarı–siyah tehlike panosu iki yüzde"),
            "koni": ogeler("lab_koni.glb", notlar="0,51 m trafik konisi; turuncu, iki reflektör bandı, kauçuk taban"),
            "buyuk_ekran": ogeler("lab_buyuk_ekran.glb", on_yon=[1, 0, 0],
                                  ekran={"genislik": BUYUK_EKRAN["w"], "yukseklik": BUYUK_EKRAN["h"],
                                         "yuzey_x": round(BUYUK_EKRAN["aski"] + BUYUK_EKRAN["derin"] - 0.006, 4),
                                         "alt_kenar_y": BUYUK_EKRAN["kasa"], "uv": "0–1 ekranın tamamı (sol alt 0,0)"},
                                  orijin="kasanın alt kenarının ortası, duvar düzleminde (askının arkası); kasa y = 0 … "
                                         "%.3f, çerçevenin önü x = +%.3f, ekran yüzeyi x = +%.3f" % (
                                             BUYUK_EKRAN["h"] + 2 * BUYUK_EKRAN["kasa"], BUYUK_EKRAN["aski"] + BUYUK_EKRAN["derin"],
                                             BUYUK_EKRAN["aski"] + BUYUK_EKRAN["derin"] - 0.006)),
            "kablo_kanali": ogeler("lab_kablo_kanali.glb", uzunluk=2.0, eksen="X",
                                   notlar="0,30 m geniş, 0,05 m yüksek kauçuk kablo köprüsü (x = ±1,0), sarı kapak; +X ucunda "
                                          "2 cm'lik birleştirme dili; uç uca 2 m aralıkla dizilir"),
            "yangin_sondurucu": ogeler("lab_yangin_sondurucu.glb",
                                       notlar="6 kg'lık söndürücü ayaklı tutucuda; levhada 'YANGIN SÖNDÜRÜCÜ' yazısı"),
        },
        "yerlesim_onerisi": yer,
        "ucgen": {k: v for k, v in UCGEN.items() if k.startswith("lab_")},
        "toplam_bayt_tum_yeni_glb": toplam,
        "toplam_bayt_aciklama": "klasördeki bütün robot_*.glb ve lab_*.glb dosyaları (sınır 20 MB)",
    }
    with open(os.path.join(OUT, "lab_bilgi.json"), "w") as f:
        json.dump(bilgi, f, ensure_ascii=False, indent=2)
    print("LAB BİLGİSİ yazıldı; yeni glb dosyalarının toplamı %.2f MB" % (toplam / 1024 / 1024))
    if toplam > TOPLAM_BOYUT_SINIRI:
        raise SystemExit("TOPLAM BOYUT SINIRI AŞILDI: %d" % toplam)


def lab_sahnesi(robotlar=True):
    """Salon, işaretler, önerilen yerleşimdeki eşyalar, başlangıç çizgisinde izlenen robot ve arkasında kalabalık"""
    o = {d: yukle(d) for d, _ in LAB_DOSYALARI}
    koy(o["lab_salon.glb"])
    koy(o["lab_zemin_isaretleri.glb"])
    for d, x, z, a, yy in yerlesim():
        koy(o[d], matris=Tr(x, -z, yy) @ Rz(a))
    if robotlar:
        P = robot_parcalari(0)
        robot_kur(P, imu=True)
        P1 = robot_parcalari(1)
        for k, (x, z) in enumerate(((2.6, -2.4), (3.9, 1.6), (5.6, -4.1), (6.7, 3.3), (8.2, -1.1), (9.8, 4.6),
                                    (11.2, -3.2), (13.4, 1.2), (15.5, -5.0), (17.0, 3.0))):
            ks, ds = yuruyus(0.9 * k)
            robot_kur(P1, Tr(x, -z, 0.0) @ Rz(6.0 * math.sin(1.7 * k)), kalca=ks, diz=ds)
        for d, x, z, a, yy in yerlesim():   # şarj istasyonlarından birinde, kuleye dönük bir robot
            if d == "lab_sarj_istasyonu.glb" and x == -8.6:
                robot_kur(P1, Tr(x, -z, 0.03) @ Rz(a + 180.0))
    # önizleme ışıkları: her armatürün altında dikdörtgen alan ışığı, ortam
    for x in LAMBA_X:
        for y in LAMBA_Y:
            L = isik("lamba", "AREA", (x, y, LAMBA_Z - 0.01), (x, y, 0.0), 240.0, LAMBA_BOY[0], (1.0, 0.97, 0.92),
                     LAMBA_BOY[1])
            L.data.use_shadow = x < 16.0 and abs(y) < 6.0   # gölge havuzu taşmasın: yalnızca başlangıç bölgesinde
    dunya((0.55, 0.60, 0.68), 0.35)
    return o


def lab_onizleme(yol):
    d = GECICI
    reset()
    lab_sahnesi()
    sc = bpy.context.scene
    try:
        sc.eevee.shadow_pool_size = "1024"
    except Exception:
        pass
    # 1) başlangıç çizgisinde izlenen robot (IMU takılı), arkasında kalabalık, ileride salon
    kamera((-2.45, 1.55, 0.95), (4.5, -0.7, 0.40), 22.0, kayma=(0.17, 0.0), yakin=0.1)
    ana = os.path.join(d, "_lab_ana.png")
    ciz(ana, 1600, 900, 48, pozlama=0.0, isin=True)
    ekler = [os.path.join(d, "_lab_%d.png" % k) for k in range(3)]
    # 2) arka duvardan genel görünüş, 3) sağ duvar eşyaları, 4) sol duvarda şarj istasyonları
    kamera((-11.4, 0.0, 5.6), (22.0, 0.0, 0.0), 15.0, yakin=0.1)
    ciz(ekler[0], 480, 270, 32, pozlama=0.0, isin=True)
    kamera((4.2, -12.6, 1.9), (9.6, -17.6, 0.9), 22.0, yakin=0.05)
    ciz(ekler[1], 480, 270, 32, pozlama=0.0, isin=True)
    kamera((-7.7, 14.9, 1.25), (-9.3, 17.45, 0.28), 26.0, yakin=0.05)
    ciz(ekler[2], 480, 270, 32, pozlama=0.0, isin=True)
    a = png_oku(ana)
    for k, p in enumerate(ekler):
        yerlestir(a, png_oku(p), 1600 - 480 - 24, 24 + k * 288)
    png_yaz(a, yol)
    for p in ekler + [ana]:
        os.remove(p)
    print("ÖNİZLEME:", os.path.abspath(yol))


def lab_uret():
    for fname, builder in LAB_DOSYALARI:
        reset()
        export(builder(), fname, tangents=fname == "lab_salon.glb", jpeg=fname == "lab_salon.glb")
    lab_bilgi_yaz()
    if ONIZLEME_LAB and ONIZLEME_LAB != "-":
        lab_onizleme(ONIZLEME_LAB)


ZEMIN = zemin_dizisi()
PANEL_N = panel_normal()
TRAPEZ_N = trapez_normal()
LAMEL_N = lamel_normal()
TEHLIKE = tehlike_dizisi()
AHSAP = ahsap_dizisi()
DELIKLI = delikli_dizisi()
KARTON = karton_dizisi()
EKRAN_DOKU = ekran_dizisi()


# ================================================================== üretim
if DOGRULA:
    dogrula()
else:
    if SADECE in (None, "robot"):
        for fname, builder in (("robot_govde_lod0.glb", lambda: make_govde(0)),
                               ("robot_uyluk_lod0.glb", lambda: make_uyluk(0)),
                               ("robot_baldir_lod0.glb", lambda: make_baldir(0)),
                               ("robot_govde_lod1.glb", lambda: make_govde(1)),
                               ("robot_uyluk_lod1.glb", lambda: make_uyluk(1)),
                               ("robot_baldir_lod1.glb", lambda: make_baldir(1)),
                               ("robot_imu.glb", make_imu), ("robot_yuk.glb", make_yuk)):
            reset()
            export(builder(), fname)
        robot_bilgi_yaz()
        if ONIZLEME_ROBOT and ONIZLEME_ROBOT != "-":
            robot_onizleme(ONIZLEME_ROBOT)
    if SADECE in (None, "lab") and "lab_uret" in globals():
        lab_uret()
    print("MODELLER HAZIR:", OUT)
