# NN-SIM · Gerçekçi yayalar: çocuk ve yetişkin (Blender 5.x; her şey bu betikte üretilir, indirme yok)
#
# Üretilenler (glTF ikili, metre, +Y yukarı, yaya +X yönüne bakar; hepsi shell/assets/modeller/ içine):
#   insan_cocuk_govde.glb     çocuk (oyunda 1,30 m): kafa ve yüz (burun ve burun delikleri, badem göz
#                             yarığı, göz küreleri, kaşlar, dudaklar, kulaklar), boyun, saç kütlesi,
#                             kapüşonlu kapitone şişme mont ("tisort"), pantolonun kalça kısmı, sırt
#                             çantası ve yassı askıları (≤ 4 000 üçgen)
#   insan_cocuk_bacak.glb     bir bacak: kot pantolon (diz kapağı ve baldır belirgin, paçada kırışık),
#                             beyaz tabanlı spor ayakkabı; orijin kalça ekleminde, bacak aşağı (≤ 1 200)
#   insan_cocuk_kol.glb       bir kol: kapitone mont kolu, lastikli manşet, el (dört parmak, başparmak);
#                             orijin omuz ekleminde, kol aşağı sarkar (≤ 1 000 üçgen)
#   insan_yetiskin_govde.glb  yetişkin erkek (oyunda 1,75 m): kafa ve yüz, kısa saç, bomber ceket
#                             ("tisort"; lastikli etek, dik yaka, fermuar), pantolonun kalça kısmı; çanta yok
#   insan_yetiskin_bacak.glb  kumaş pantolon (paçada kırışık), kahverengi deri ayakkabı
#   insan_yetiskin_kol.glb    ceket kolu, lastikli manşet ve el
#   insan_bilgi.json          eklemler (dosyada ve oyunda), boylar, kafa oranı, yan genişlik, el ucu
#                             yüksekliği, üçgen sayıları (dosya ve parça), malzemeler, sınır kutuları
#   Önizleme (ikinci argüman): reports/ekran/insan_onizleme.png, 1600 × 900, Eevee. Üstte önden, altta
#   3/4: eski cocuk.glb, yeni çocuk, yetişkin (ham ve oyunun ölçeğiyle); hepsi oyundaki gibi eklemlerden
#   kurulu, sol bacak ve sağ kol 25° önde. Sağda yüzlerin yakın planı.
#   Eski cocuk*.glb dosyalarına dokunulmaz (yedek olarak kalır).
#
# Oyunla sözleşme (shell/academy/world_view.gd: _ensure_peds, _animate_walker):
#   - Eklemler aynı kalır: HIP_Y 0,62, HIP_Z 0,09, SHOULDER_Y 1,06, SHOULDER_Z 0,234 (dosyadaki, ölçeksiz
#     değerler), iki karakter için de. Bacak ve kol dosyalarının orijini eklemdir; yerel Z (Godot)
#     ekseni çevresinde salınırlar. Aynı dosya iki yanda aynalanmadan kullanıldığından bacak ve kol kendi
#     Z = 0 düzlemlerine göre simetriktir (el yassı, avuç içe/dışa simetrik, başparmak önde).
#   - Oyun parçaları ölçekler: çocuk (1, 1, 1,25), yetişkin (1,25, 1,35, 1,25). Şekiller oyunda görünecek
#     ölçüde tasarlanır, dışa aktarırken bu ölçeğe bölünür (dosyada kafa yandan basık görünür, oyunda
#     yuvarlak olur); köşe normalleri de ölçekle çarpılır ki oyun ölçekleyince doğru yöne baksın.
#   - Yan genişlik oyunda ≈ 0,7 m (çarpışma yarıçapı 0,35 m): kollar eklemlerde, ortadan 0,29 m yanda
#     sarkar. Bu genişlik ince giysiyle doğal görünmediği için çocuğa kapitone şişme mont, yetişkine bol
#     bir bomber ceket giydirilir. Kol başı küresi eklemin biraz altındadır, omzun üstünü gövdedeki omuz
#     kısmı örter: kol sallanırken omuz çizgisi yerinde kalır.
#   - Bacağın üst ucu eklem merkezli kalça topudur: bacak dönerken pantolonun kalça kısmının içinde
#     kalır; mont/ceket eteği kalça ekleminin hemen üstünde biter.
#   - Malzemeler: "ten", "sac" (saç ve kaşlar), "tisort" (oyun her yaya için yeniden boyar; gövde ve
#     kolda), "pantolon", "ayakkabi", "taban", "canta" (yalnızca çocuk), "yuz" (göz ve dudak atlası:
#     128 × 64 PNG, dosyaya gömülü; göz akı, iris, göz bebeği, dudak rengi). Kumaş pürüzlülüğü 0,85;
#     deri sıcak, hafif kırmızımsı bir renkle (yüzey altı saçılma izlenimi), saç koyu.
#
# Yöntem (heykel gibi yumuşak yüzeyler; kutu ve silindir yok):
#   1. Her parça işaretli uzaklık alanıdır (SDF): elipsoitler, yuvarlak uçlu koniler, simit, süperelips
#      kesitli gövde yumuşak birleşimle (smin) kaynaşır; oyuklar yumuşak çıkarmayla açılır (burun
#      delikleri, ağız çizgisi, göz yarığı, kapitone dikişleri, fermuar).
#   2. Alan ızgarada örneklenir (1,6–4,5 mm), "surface nets" ile dörtgen ağa çevrilir, köşeler Newton
#      adımlarıyla yüzeye oturtulur; manifold olmayan yer varsa Blender'ın voksel yeniden örgüsüyle
#      temizlenir.
#   3. Blender Decimate (collapse) her parçayı üçgen bütçesine indirir; köşe normalleri alanın
#      gradyanından alınır: az üçgenli ağ yüksek çözünürlüklü yüzey gibi gölgelenir.
#   4. Göz küreleri UV'li küçük kürelerdir (iris dokudan); dudaklar yüz yüzeyine göre yerleşir.
#
# Çalıştırma (M4 Pro'da ~30 s, önizlemeyle):
#   nice -n 10 /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/insanlar.py -- shell/assets/modeller reports/ekran/insan_onizleme.png
#   İsteğe bağlı: üçüncü argüman eski cocuk.glb'nin yolu (yoksa çıktı klasöründe aranır); "--yalniz
#   cocuk|yetiskin" yalnızca birini üretir; "--inceleme <klasör>" geliştirme görünümleri (önden, 3/4,
#   yandan, arkadan, yürürken; kafa ve yüz yakın plan); "--gevsek" üçgen sınırı aşılınca durmaz.

import json
import math
import os
import shutil
import sys
import tempfile
import time

import bpy
import numpy as np
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def _arg(ad, varsayilan=None):
    if ad in ARGS:
        i = ARGS.index(ad)
        v = ARGS[i + 1]
        del ARGS[i:i + 2]
        return v
    return varsayilan


YALNIZ = _arg("--yalniz")                 # "cocuk" ya da "yetiskin": yalnızca biri üretilir
INCELEME = _arg("--inceleme")             # klasör: geliştirme için ayrıntılı görünümler
GEVSEK = "--gevsek" in ARGS                # geliştirme: üçgen sınırı aşılırsa yalnızca uyar
if GEVSEK:
    ARGS.remove("--gevsek")
OUT = ARGS[0] if ARGS else "/tmp/nnsim_modeller"
ONIZLEME = ARGS[1] if len(ARGS) > 1 else None
ESKI = ARGS[2] if len(ARGS) > 2 else None   # karşılaştırma için eski cocuk.glb (yoksa OUT'ta aranır)
os.makedirs(OUT, exist_ok=True)

# Oyunun eklem sabitleri (shell/academy/world_view.gd): metre, ölçeksiz (çocuk) değerler
HIP_Y, HIP_Z, SHOULDER_Y, SHOULDER_Z = 0.62, 0.09, 1.06, 0.234
# Oyunun parçalara verdiği ölçek, Blender eksenlerinde (x ileri, y yan, z yukarı). Godot'da çocuk
# (1, 1, 1,25), yetişkin (1,25, 1,35, 1,25); Godot'un z'si (yan) Blender'ın y'sidir.
OLCEK = {"cocuk": np.array([1.0, 1.25, 1.0]), "yetiskin": np.array([1.25, 1.25, 1.35])}
SINIR_UCGEN = {"govde": 4000, "bacak": 1200, "kol": 1000}
UCGEN = {}


def log(*a):
    print("[insanlar %6.1f s]" % (time.time() - T0), *a, flush=True)


T0 = time.time()


# ------------------------------------------------------------------ işaretli uzaklık alanları (SDF)
# Her şekil, noktaların (N × 3 numpy dizisi) yüzeye işaretli uzaklığını verir: içeride eksi.
# Yumuşak birleşim (smin) şekilleri heykel gibi kaynaştırır; yüzey sonra "surface nets" ile ağa
# çevrilir, yüzeye oturtulur ve Blender'ın Decimate'iyle üçgen bütçesine indirilir.
def _n(v):
    return np.sqrt(np.einsum("ij,ij->i", v, v))


def ayna(P):
    """Y'de ayna: iki yandaki eş şekiller (göz, kulak...) bir kez tanımlanır"""
    A = P.copy()
    A[:, 1] = np.abs(A[:, 1])
    return A


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def kure(P, c, r):
    return _n(P - np.asarray(c, float)) - r


def elipsoid(P, c, r, R=None):
    q = P - np.asarray(c, float)
    if R is not None:
        q = q @ R
    r = np.asarray(r, float)
    k0 = _n(q / r)
    k1 = _n(q / (r * r))
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-12)


def koni(P, a, b, r1, r2):
    """Yuvarlak uçlu koni (iki ucunda farklı yarıçaplı kapsül); Inigo Quilez'in tam uzaklığı"""
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    ba = b - a
    l2 = float(ba @ ba)
    rr = r1 - r2
    a2 = l2 - rr * rr
    il2 = 1.0 / l2
    pa = P - a
    y = pa @ ba
    z = y - l2
    w = pa * l2 - np.outer(y, ba)
    x2 = np.einsum("ij,ij->i", w, w)
    y2 = y * y * l2
    z2 = z * z * l2
    k = math.copysign(1.0, rr) * rr * rr * x2
    d1 = np.sqrt(x2 + z2) * il2 - r2
    d2 = np.sqrt(x2 + y2) * il2 - r1
    d3 = (np.sqrt(np.maximum(x2 * a2 * il2, 0.0)) + y * rr) * il2 - r1
    return np.where(np.sign(z) * a2 * z2 > k, d1, np.where(np.sign(y) * a2 * y2 < k, d2, d3))


def zincir(P, noktalar, yaricaplar, k):
    """Uç uca yuvarlak koniler (kol, parmak, kayış gibi bükülen borular)"""
    d = None
    for i in range(len(noktalar) - 1):
        e = koni(P, noktalar[i], noktalar[i + 1], yaricaplar[i], yaricaplar[i + 1])
        d = e if d is None else smin(d, e, k)
    return d


def kutu(P, c, h, r, R=None):
    q = P - np.asarray(c, float)
    if R is not None:
        q = q @ R
    d = np.abs(q) - (np.asarray(h, float) - r)
    return _n(np.maximum(d, 0.0)) + np.minimum(d.max(axis=1), 0.0) - r


def simit(P, c, R, r, M=None, zs=1.0):
    """Simit (torus); M: yerel eksenler (sütunlar), zs: kesitin düşeyde uzaması"""
    q = P - np.asarray(c, float)
    if M is not None:
        q = q @ M
    a = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2) - R
    return np.sqrt(a * a + (q[:, 2] / zs) ** 2) - r


def don(eksen, derece):
    """3 × 3 dönme matrisi; sütunları dönmüş eksenler (q_yerel = (p - c) @ M)"""
    return np.array(Matrix.Rotation(math.radians(derece), 3, eksen))


def herm(x, xs, ys):
    """Kübik Hermite ara değerleme (tablo satırlarında kırık oluşmasın)"""
    xs = np.asarray(xs, float)
    ys = np.asarray(ys, float)
    m = len(xs)
    d = np.gradient(ys, xs)
    i = np.clip(np.searchsorted(xs, x, side="right") - 1, 0, m - 2)
    x0 = xs[i]
    dx = xs[i + 1] - x0
    t = np.clip((x - x0) / dx, 0.0, 1.0)
    t2 = t * t
    t3 = t2 * t
    return ((2 * t3 - 3 * t2 + 1) * ys[i] + (t3 - 2 * t2 + t) * dx * d[i] + (-2 * t3 + 3 * t2) * ys[i + 1]
            + (t3 - t2) * dx * d[i + 1])


def loft(P, prof, us=2.0, kapak=0.0):
    """Düşey eksen boyunca değişen süperelips kesitli gövde. prof: z, cx (kesit merkezi x), w (yarı en),
    f (öne derinlik), b (arkaya derinlik) tabloları"""
    z = P[:, 2]
    zs = prof["z"]
    zc = np.clip(z, zs[0], zs[-1])
    cx = herm(zc, zs, prof["cx"])
    W = herm(zc, zs, prof["w"])
    F = herm(zc, zs, prof["f"])
    B = herm(zc, zs, prof["b"])
    dx = P[:, 0] - cx
    rx = np.where(dx > 0, F, B)
    u = np.abs(dx) / rx
    v = np.abs(P[:, 1]) / W
    rho = np.maximum((u ** us + v ** us) ** (1.0 / us), 1e-9)
    gu = u ** (us - 1.0) / rx
    gv = v ** (us - 1.0) / W
    g = rho ** (1.0 - us) * np.sqrt(gu * gu + gv * gv)
    d = (rho - 1.0) / np.maximum(g, 1e-6)
    de = np.maximum(zs[0] - z, z - zs[-1])
    return smax(d, de, kapak) if kapak > 0 else np.maximum(d, de)


def gurultu(P, olcek, genlik, tohum, adet=7):
    """Rastgele yönlü sinüslerin toplamı: saç tutamları, kumaş kabarması"""
    rng = np.random.default_rng(tohum)
    yon = rng.normal(size=(adet, 3))
    yon /= np.linalg.norm(yon, axis=1)[:, None]
    faz = rng.uniform(0, 2 * math.pi, adet)
    k = 2 * math.pi / olcek
    s = np.zeros(len(P))
    for i in range(adet):
        s += np.sin(k * (P @ yon[i]) + faz[i])
    return s * (genlik / math.sqrt(adet / 2.0))


# ------------------------------------------------------------------ alan → ağ
def gradyan(f, V, e=2.0e-4):
    g = np.empty_like(V)
    for a in range(3):
        d = np.zeros(3)
        d[a] = e
        g[:, a] = (f(V + d) - f(V - d)) / (2.0 * e)
    return g


def yuzey_ag(F, o, h):
    """'Surface nets': işaret değiştiren her hücreye bir köşe (kenar kesişimlerinin ortalaması),
    işaret değiştiren her ızgara kenarına bir dörtgen"""
    nx, ny, nz = F.shape
    s = F < 0.0
    with np.errstate(divide="ignore", invalid="ignore"):
        ex = s[:-1] != s[1:]
        tx = np.where(ex, F[:-1] / (F[:-1] - F[1:]), 0.0)
        ey = s[:, :-1] != s[:, 1:]
        ty = np.where(ey, F[:, :-1] / (F[:, :-1] - F[:, 1:]), 0.0)
        ez = s[:, :, :-1] != s[:, :, 1:]
        tz = np.where(ez, F[:, :, :-1] / (F[:, :, :-1] - F[:, :, 1:]), 0.0)
    C = (nx - 1, ny - 1, nz - 1)
    acc = np.zeros(C + (3,))
    cnt = np.zeros(C)
    for a in (0, 1):
        for b in (0, 1):
            e = ex[:, a:a + ny - 1, b:b + nz - 1]
            acc[..., 0] += tx[:, a:a + ny - 1, b:b + nz - 1] * e
            acc[..., 1] += e * a
            acc[..., 2] += e * b
            cnt += e
            e = ey[a:a + nx - 1, :, b:b + nz - 1]
            acc[..., 0] += e * a
            acc[..., 1] += ty[a:a + nx - 1, :, b:b + nz - 1] * e
            acc[..., 2] += e * b
            cnt += e
            e = ez[a:a + nx - 1, b:b + ny - 1, :]
            acc[..., 0] += e * a
            acc[..., 1] += e * b
            acc[..., 2] += tz[a:a + nx - 1, b:b + ny - 1, :] * e
            cnt += e
    act = cnt > 0
    idx = np.full(C, -1, dtype=np.int64)
    idx[act] = np.arange(int(act.sum()))
    I = np.argwhere(act)
    V = o + h * (I + acc[act] / cnt[act][:, None])
    quads = []
    E = np.argwhere(ex[:, 1:-1, 1:-1]) + (0, 1, 1)
    i, j, k = E.T
    q = np.stack([idx[i, j - 1, k - 1], idx[i, j, k - 1], idx[i, j, k], idx[i, j - 1, k]], 1)
    q[~s[i, j, k]] = q[~s[i, j, k]][:, ::-1]
    quads.append(q)
    E = np.argwhere(ey[1:-1, :, 1:-1]) + (1, 0, 1)
    i, j, k = E.T
    q = np.stack([idx[i - 1, j, k - 1], idx[i - 1, j, k], idx[i, j, k], idx[i, j, k - 1]], 1)
    q[~s[i, j, k]] = q[~s[i, j, k]][:, ::-1]
    quads.append(q)
    E = np.argwhere(ez[1:-1, 1:-1, :]) + (1, 1, 0)
    i, j, k = E.T
    q = np.stack([idx[i - 1, j - 1, k], idx[i, j - 1, k], idx[i, j, k], idx[i - 1, j, k]], 1)
    q[~s[i, j, k]] = q[~s[i, j, k]][:, ::-1]
    quads.append(q)
    return V, np.concatenate(quads)


def manifold_disi(Q):
    """İkiden farklı sayıda yüze komşu kenar sayısı (ince yerlerde 'surface nets' bunu üretebilir)"""
    E = np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]])
    E.sort(axis=1)
    _, c = np.unique(E, axis=0, return_counts=True)
    return int((c != 2).sum())


def voksel(V, Q, h):
    """Voksel yeniden örgü (OpenVDB): kapalı, manifold dörtgen ağ"""
    me = bpy.data.meshes.new("gecici")
    me.from_pydata(V.tolist(), [], Q.tolist())
    o = bpy.data.objects.new("gecici", me)
    bpy.context.scene.collection.objects.link(o)
    md = o.modifiers.new("voksel", "REMESH")
    md.mode = "VOXEL"
    md.voxel_size = h
    md.adaptivity = 0.0
    dg = bpy.context.evaluated_depsgraph_get()
    m2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    co = np.empty(len(m2.vertices) * 3)
    m2.vertices.foreach_get("co", co)
    lt = np.empty(len(m2.polygons), dtype=np.int32)
    m2.polygons.foreach_get("loop_total", lt)
    vi = np.empty(len(m2.loops), dtype=np.int32)
    m2.loops.foreach_get("vertex_index", vi)
    bpy.data.objects.remove(o)
    bpy.data.meshes.remove(me)
    bpy.data.meshes.remove(m2)
    if not (lt == 4).all():
        raise SystemExit("voksel ağı dörtgen değil")
    return co.reshape(-1, 3), vi.reshape(-1, 4).astype(np.int64)


def seyrelt(V, Q, hedef):
    """Blender Decimate (collapse, ikinci dereceden hata) ile hedef üçgen sayısına indirir"""
    me = bpy.data.meshes.new("gecici")
    me.from_pydata(V.tolist(), [], Q.tolist())
    o = bpy.data.objects.new("gecici", me)
    bpy.context.scene.collection.objects.link(o)
    n = 2 * len(Q)
    if hedef < n:
        md = o.modifiers.new("seyrelt", "DECIMATE")
        md.decimate_type = "COLLAPSE"
        md.ratio = hedef / n
        md.use_collapse_triangulate = True
        # Not: Decimate'in simetri seçeneği ince parçalarda ters dönmüş üçgenler bırakıyor ve hedefe
        # inemiyordu; simetrik ızgara zaten simetrik bir yüzey verir, seyreltme simetrisiz yapılır.
    dg = bpy.context.evaluated_depsgraph_get()
    m2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    m2.calc_loop_triangles()
    co = np.empty(len(m2.vertices) * 3)
    m2.vertices.foreach_get("co", co)
    tri = np.empty(len(m2.loop_triangles) * 3, dtype=np.int32)
    m2.loop_triangles.foreach_get("vertices", tri)
    bpy.data.objects.remove(o)
    bpy.data.meshes.remove(me)
    bpy.data.meshes.remove(m2)
    V, T = co.reshape(-1, 3), tri.reshape(-1, 3).astype(np.int64)
    alan = _n(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]))
    T = T[alan > 1e-12]
    kullan = np.zeros(len(V), bool)
    kullan[T.ravel()] = True
    yeni = np.cumsum(kullan) - 1
    return V[kullan], yeni[T]


class Parca:
    """Tek malzemeli bir parça: köşeler, üçgenler, köşe normalleri (alanın gradyanından), UV"""

    def __init__(self, ad, mat, V, T, N, uv=None):
        self.ad, self.mat, self.V, self.T, self.N, self.uv = ad, mat, V, T, N, uv


def alan_parca(ad, mat, f, lo, hi, h, hedef, simetrik=True, uv=None):
    lo = np.asarray(lo, float)
    hi = np.asarray(hi, float)
    nx = int(math.ceil((hi[0] - lo[0]) / h)) + 1
    nz = int(math.ceil((hi[2] - lo[2]) / h)) + 1
    if simetrik:
        ny = 2 * int(math.ceil(max(abs(lo[1]), abs(hi[1])) / h)) + 1
        ys = (np.arange(ny) - (ny - 1) / 2.0) * h
    else:
        ny = int(math.ceil((hi[1] - lo[1]) / h)) + 1
        ys = lo[1] + h * np.arange(ny)
    xs = lo[0] + h * np.arange(nx)
    zs = lo[2] + h * np.arange(nz)
    X, Y, Z = np.meshgrid(xs, ys, zs, indexing="ij")
    P = np.stack([X.ravel(), Y.ravel(), Z.ravel()], 1)
    F = f(P).reshape(nx, ny, nz)
    kenar = min(F[0].min(), F[-1].min(), F[:, 0].min(), F[:, -1].min(), F[:, :, 0].min(), F[:, :, -1].min())
    if kenar < 0:
        log("UYARI: %s yüzeyi ızgara sınırına değiyor (%.4f)" % (ad, kenar))
    V, Q = yuzey_ag(F, np.array([xs[0], ys[0], zs[0]]), h)
    nm = manifold_disi(Q)
    if nm:
        V, Q = voksel(V, Q, h * 0.9)
        log("  %s: %d manifold dışı kenar → voksel ağı" % (ad, nm))
    for _ in range(3):   # köşeleri yüzeye oturt (Newton adımları, en çok yarım hücre)
        d = f(V)
        g = gradyan(f, V)
        st = (d / np.maximum((g * g).sum(1), 1e-12))[:, None] * g
        L = _n(st)
        V = V - st * np.minimum(1.0, 0.5 * h / np.maximum(L, 1e-12))[:, None]
    nq = len(Q)
    V, T = seyrelt(V, Q, hedef)
    N, ters = normaller(f, V, T, h)
    log("%-14s ızgara %3d×%3d×%3d  %6d dörtgen → %5d üçgen  (%d köşede ağ normali)" % (ad, nx, ny, nz, nq,
                                                                                    len(T), ters))
    return Parca(ad, mat, V, T, N, uv)


def ag_normali(V, T):
    """Alanla ağırlıklı köşe normalleri"""
    fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    N = np.zeros_like(V)
    for k in range(3):
        np.add.at(N, T[:, k], fn)
    return N / np.maximum(_n(N), 1e-12)[:, None]


def normaller(f, V, T, h):
    """Köşe normalleri alanın gradyanından (seyreltilmiş ağ yüksek çözünürlüklü yüzey gibi gölgelenir);
    gradyanın ağ normalinden 60°'den çok saptığı yerlerde (ince kısımlar, kıvrımlar) ağ normali"""
    G = gradyan(f, V, max(4e-4, 0.25 * h))
    G /= np.maximum(_n(G), 1e-12)[:, None]
    M = ag_normali(V, T)
    kotu = (G * M).sum(1) < 0.5
    G[kotu] = M[kotu]
    return G, int(kotu.sum())


def yuzey_bul(f, p0, yon, t_max=0.2, adim=0.002):
    """p0'dan yon boyunca ilerleyip alanın dışarı çıktığı ilk noktayı (ikiye bölmeyle) bulur"""
    p0 = np.asarray(p0, float)
    yon = np.asarray(yon, float) / np.linalg.norm(yon)
    ts = np.arange(0.0, t_max, adim)
    d = f(p0[None, :] + ts[:, None] * yon[None, :])
    i = int(np.argmax(d > 0))
    a, b = ts[max(i - 1, 0)], ts[i]
    for _ in range(40):
        m = 0.5 * (a + b)
        if f((p0 + m * yon)[None, :])[0] > 0:
            b = m
        else:
            a = m
    return p0 + 0.5 * (a + b) * yon


def yuzeye_tasi(f, p, aci=0.0, n=8):
    """Noktayı alanın yüzeyine çeker, sonra normal boyunca 'aci' kadar dışarı iter"""
    p = np.asarray(p, float)[None, :]
    for _ in range(n):
        g = gradyan(f, p)
        p = p - (f(p) / np.maximum((g * g).sum(1), 1e-12))[:, None] * g
    g = gradyan(f, p)
    g /= np.linalg.norm(g)
    return (p + aci * g)[0]


# ------------------------------------------------------------------ malzemeler
def lin(rgb):
    """sRGB (0–255) → doğrusal renk (Blender'ın Base Color girişi)"""
    c = np.asarray(rgb, float) / 255.0
    return tuple(float(x) for x in np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4))


def bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def mat(ad, renk, puruz, metal=0.0, doku=None):
    m = bpy.data.materials.get(ad) or bpy.data.materials.new(ad)
    b = bsdf(m)
    b.inputs["Base Color"].default_value = (*lin(renk), 1.0)
    b.inputs["Roughness"].default_value = puruz
    b.inputs["Metallic"].default_value = metal
    m.use_backface_culling = True       # glTF: tek yüzlü (kapalı ağlar)
    m.diffuse_color = (*lin(renk), 1.0)
    if doku is not None:
        t = m.node_tree.nodes.new("ShaderNodeTexImage")
        t.image = doku
        t.interpolation = "Linear"
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    return m


def yuz_dokusu(ad, iris, dudak, goz_r, iris_r, bebek_r):
    """128 × 64 atlas: solda göz (göz akı, iris, göz bebeği; kutupsal açıyla), sağda dudak rengi.
    Göz küresinin UV'si ön kutuptan açıya göre kutupsal: merkezden uzaklık = açı / π."""
    H, W = 64, 128
    yy, xx = np.mgrid[0:H, 0:W] + 0.5
    r = np.sqrt((xx - 32.0) ** 2 + (yy - 32.0) ** 2) / 32.0          # açı / π
    th = r * math.pi
    psi = np.arctan2(yy - 32.0, xx - 32.0)
    ti, tb = math.asin(iris_r / goz_r), math.asin(bebek_r / goz_r)
    sclera = np.array([232.0, 226.0, 218.0])
    rgb = np.empty((H, W, 3))
    rgb[:] = sclera
    # göz akı: kenarlara doğru hafif pembe-gri
    kenar = ss(ti * 1.1, 1.3, th)[..., None]
    rgb = rgb * (1 - 0.18 * kenar) + np.array([205.0, 160.0, 150.0]) * 0.18 * kenar
    # iris: ışınsal lifler, dışta koyu halka, bebeğe doğru biraz açık
    rng = np.random.default_rng(3)
    lif = sum(np.sin(n * psi + rng.uniform(0, 6.3)) for n in (17, 29, 43)) / 3.0
    ic = np.clip(th / ti, 0, 1)[..., None]
    renk_i = np.array(iris, float) * (0.92 + 0.16 * lif[..., None]) * (1.15 - 0.45 * ic ** 3)
    m_iris = (th < ti)[..., None]
    rgb = np.where(m_iris, renk_i, rgb)
    rgb = np.where((th < tb)[..., None], np.array([16.0, 13.0, 12.0]), rgb)
    rgb[:, 64:] = np.array(dudak, float)
    rgba = np.concatenate([np.clip(rgb / 255.0, 0, 1), np.ones((H, W, 1))], 2)
    img = bpy.data.images.new(ad, W, H, alpha=False)
    img.pixels.foreach_set(np.ascontiguousarray(rgba, dtype=np.float32).ravel())
    img.pack()
    return img


def goz_kuresi(c, r, seg=6, halkalar=(0.35, 0.75, 1.4)):
    """Ön kutbu +X'te küre; UV kutupsal (yuz_dokusu ile aynı)"""
    th = [0.0] + list(halkalar) + [math.pi]
    V, UV = [], []
    for t in th:
        n = 1 if t in (0.0, math.pi) else seg
        for k in range(n):
            psi = 2 * math.pi * k / seg
            d = np.array([math.cos(t), math.sin(t) * math.cos(psi), math.sin(t) * math.sin(psi)])
            V.append(np.asarray(c) + r * d)
            UV.append((0.25 + 0.25 * t / math.pi * math.cos(psi), 0.5 + 0.5 * t / math.pi * math.sin(psi)))
    T = []
    for k in range(seg):
        T.append((0, 1 + k, 1 + (k + 1) % seg))
    for h in range(len(halkalar) - 1):
        a, b = 1 + h * seg, 1 + (h + 1) * seg
        for k in range(seg):
            k2 = (k + 1) % seg
            T += [(a + k, b + k, b + k2), (a + k, b + k2, a + k2)]
    son = len(V) - 1
    a = 1 + (len(halkalar) - 1) * seg
    for k in range(seg):
        T.append((a + k, son, a + (k + 1) % seg))
    V = np.array(V)
    N = (V - np.asarray(c)) / r
    return V, np.array(T, dtype=np.int64), N, np.array(UV)


# ------------------------------------------------------------------ kafa, yüz ve saç
def kafa_parcalari(K):
    """Kafa (ten), kulaklar ve boyun; dudaklar ve gözler (yuz atlası); kaşlar ve saç (sac). Kafa yerel
    koordinatında kurulur (orijin kafanın ortası), sonra gövdedeki yerine (K["merkez"]) taşınır."""

    def taban(P):
        if K.get("cene_daralma"):     # alt yüz daralır (çene kafatasından dar)
            z0, z1 = K["daralma_z"]
            P = P.copy()
            P[:, 1] *= 1.0 + K["cene_daralma"] * ss(z0, z1, P[:, 2])
        A = ayna(P)
        d = elipsoid(P, K["kafatasi_c"], K["kafatasi_r"])
        d = smin(d, elipsoid(P, K["alin_c"], K["alin_r"]), K["alin_k"])
        d = smin(d, elipsoid(P, K["yuz_c"], K["yuz_r"]), K["yuz_k"])
        d = smin(d, koni(A, K["cene_uc"], K["cene_aci"], *K["cene_r"]), K["cene_k"])
        d = smin(d, elipsoid(P, K["cene_ucu_c"], K["cene_ucu_r"]), K["cene_ucu_k"])
        d = smin(d, elipsoid(A, K["yanak_c"], K["yanak_r"]), K["yanak_k"])
        d = smin(d, elipsoid(A, K["elmacik_c"], K["elmacik_r"]), K["elmacik_k"])
        d = smin(d, koni(A, K["kas_a"], K["kas_b"], *K["kas_r"]), K["kas_k"])
        d = smin(d, elipsoid(P, K["agiz_c"], K["agiz_r"]), K["agiz_k"])
        d = smin(d, koni(P, K["burun_kok"], K["burun_uc"], *K["burun_r"]), K["burun_k"])
        d = smin(d, kure(P, K["burun_uc"], K["burun_uc_r"]), 0.004)
        d = smin(d, elipsoid(A, K["kanat_c"], K["kanat_r"]), 0.004)
        return d

    s = yuzey_bul(taban, (0.0, K["goz_y"], K["goz_z"]), (1, 0, 0))
    E = np.array([s[0] - K["goz_r"] + K["goz_ileri"], K["goz_y"], K["goz_z"]])
    # dudaklar yüz yüzeyine göre yerleşir: deriden 'dudak_cikinti' kadar öne taşar
    zu, za, zc = K["dudak_z"]
    xu = yuzey_bul(taban, (0.0, 0.0, zu), (1, 0, 0))[0]
    xa = yuzey_bul(taban, (0.0, 0.0, za), (1, 0, 0))[0]
    xc = yuzey_bul(taban, (0.0, 0.0, zc), (1, 0, 0))[0]
    xk = yuzey_bul(taban, (0.0, K["agiz_en"], zc), (1, 0, 0))[0]
    ru, ra = np.asarray(K["ust_dudak_r"]), np.asarray(K["alt_dudak_r"])
    K = dict(K, ust_dudak_c=(xu - ru[0] + K["dudak_cikinti"], 0.0, zu),
             alt_dudak_c=(xa - ra[0] + K["dudak_cikinti"], 0.0, za),
             dudak_cukur_c=(xc + 0.0004, 0.0, zc),
             agiz_cizgi=((xc + K["dudak_cikinti"] + 0.0015, 0.0, zc),
                         (xk + 0.0008, K["agiz_en"], zc + 0.0006)))
    s = yuzey_bul(taban, (K["kulak_x"], 0.0, K["kulak_z"]), (0, 1, 0))
    KC = np.array([K["kulak_x"], s[1] + K["kulak_dis"], K["kulak_z"]])
    KM = don("Z", K["kulak_acik"]) @ don("Y", K["kulak_egim"])
    agiz_a, agiz_b = K["agiz_cizgi"]

    def kulak(A):
        q = (A - KC) @ KM
        g, t, w = K["kulak_en"], K["kulak_kal"], K["kulak_boy"]
        d = elipsoid(q, (0, 0, 0), (g, t, w))
        d = smax(d, -elipsoid(q, (0.15 * g, 0.95 * t, -0.10 * w), (0.58 * g, 0.75 * t, 0.58 * w)), 0.0012)
        return d

    ka = K["kapak_a"]
    kbu, kba = K["kapak_b"]
    Ru, Rb = (ka * ka + kbu * kbu) / (2 * kbu), (ka * ka + kba * kba) / (2 * kba)

    def yarik(A):
        """Göz yarığı: üst ve alt kapak yaylarını veren iki çemberin kesişimi (sivri köşeli badem),
        dış köşe biraz yukarıda; yalnızca göz küresinin önünde"""
        q = A - E
        yy = q[:, 1]
        zz = q[:, 2] - K["kapak_egim"] * q[:, 1]
        du = np.sqrt(yy * yy + (zz - (kbu - Ru)) ** 2) - Ru
        db = np.sqrt(yy * yy + (zz + (kba - Rb)) ** 2) - Rb
        return np.maximum(np.maximum(du, db), -q[:, 0] - 0.3 * K["goz_r"])

    def kafa(P):
        A = ayna(P)
        d = taban(P)
        d = smax(d, -elipsoid(A, K["delik_c"], K["delik_r"]), 0.0015)
        d = smax(d, -elipsoid(P, K["dudak_cukur_c"], K["dudak_cukur_r"]), 0.003)
        d = smax(d, -koni(A, agiz_a, agiz_b, K["agiz_cizgi_r"], K["agiz_cizgi_r"]), 0.0015)
        if "kirpik_c" in K:     # üst kapak kıvrımı: kaşın altında hafif çukur
            d = smax(d, -elipsoid(A, E + np.asarray(K["kirpik_c"]), K["kirpik_r"]), 0.004)
        y = yarik(A)
        d = smax(d, -y, 0.0012)
        kabuk = _n(A - E) - (K["goz_r"] + K["kapak_kal"])
        kabuk = smax(kabuk, -y, 0.0006)
        kabuk = smax(kabuk, E[0] - A[:, 0], 0.002)
        d = smin(d, kabuk, K["kapak_k"])
        d = smin(d, kulak(A), K["kulak_k"])
        d = smin(d, koni(P, K["boyun_a"], K["boyun_b"], *K["boyun_r"]), K["boyun_k"])
        return d

    def dudak(P):
        A = ayna(P)
        d = smin(elipsoid(P, K["ust_dudak_c"], K["ust_dudak_r"]), elipsoid(P, K["alt_dudak_c"], K["alt_dudak_r"]),
                 0.004)
        return smax(d, -koni(A, agiz_a, agiz_b, K["agiz_cizgi_r"], K["agiz_cizgi_r"]), 0.0008)

    # kaşlar: deri yüzeyine oturtulmuş küçük elipsoidler zinciri
    ky = np.array([q[0] for q in K["kas_kil"]])
    kz = np.array([q[1] for q in K["kas_kil"]])
    yy = np.linspace(ky[0], ky[-1], 9)
    ham = np.array([yuzey_bul(kafa, (0.0, y, float(herm(np.array([y]), ky, kz)[0])), (1, 0, 0)) for y in yy])
    xs = np.polyval(np.polyfit(yy, ham[:, 0], 2), yy)
    kas_noktalari = [np.array([x + K["kas_gom"], p[1], p[2]]) for x, p in zip(xs, ham)]
    r0, r1 = K["kas_kil_r"]
    kas_r = [r0 + (r1 - r0) * (i / 8.0) ** 1.5 for i in range(9)]

    def kas(P):
        return zincir(ayna(P), kas_noktalari, kas_r, 0.0015)

    hz_aci, hz_z = K["sac_aci"], K["sac_z"]

    def sac(P):
        d = elipsoid(P, K["kafatasi_c"], K["kafatasi_r"])
        d = smin(d, elipsoid(P, K["alin_c"], K["alin_r"]), K["alin_k"])
        x = P[:, 0] - K["kafatasi_c"][0]
        th = np.degrees(np.arctan2(np.abs(P[:, 1]), x))
        z = P[:, 2]
        hz = herm(th, hz_aci, hz_z) + K["sac_dalga"] * np.sin(math.radians(1) * th * K["sac_dalga_n"] + 1.0) \
            * ss(70.0, 30.0, th)
        t = herm(th, K["sac_kal_aci"], K["sac_kal"]) * (1.0 + K["sac_tepe"] * ss(0.0, 0.09, z))
        S = ss(hz - 0.0015, hz + 0.004, z)
        t = t * S - 0.004 * (1.0 - S)
        return d - t + gurultu(P, K["sac_tutam"], K["sac_gurultu"], 7) * S

    b = K["butce"]
    h = K["h"]
    parcalar = [
        alan_parca("kafa", "ten", kafa, K["kutu"][0], K["kutu"][1], h, b["kafa"]),
        alan_parca("sac", "sac", sac, (-0.13, -0.10, -0.10), (0.11, 0.10, 0.14), h * 1.15, b["sac"]),
        alan_parca("kas", "sac", kas, (0.03, -0.065, -0.005), (0.11, 0.065, 0.045), 0.0009, b["kas"]),
        alan_parca("dudak", "yuz", dudak, (0.06, -0.035, -0.085), (0.105, 0.035, -0.04), 0.0009, b["dudak"]),
    ]
    parcalar[-1].uv = np.tile([0.75, 0.5], (len(parcalar[-1].V), 1))
    for sy in (1.0, -1.0):
        V, T, N, UV = goz_kuresi(E * np.array([1.0, sy, 1.0]), K["goz_r"])
        parcalar.append(Parca("goz", "yuz", V, T, N, UV))
    on = parcalar[0].V[:, 0] > 0.045                 # yüzün önü (boyun değil): en alttaki nokta çenenin ucu
    cene_z = float(parcalar[0].V[on, 2].min()) + K["merkez"][2]
    for p in parcalar:
        p.V = p.V + np.asarray(K["merkez"])
    return parcalar, E, cene_z


# ------------------------------------------------------------------ gövde: mont, kalça, sırt çantası
def ceket_alani(G):
    prof = G["profil"]
    YM = don("Y", G["yaka_egim"])

    def ceket(P):
        A = ayna(P)
        z = P[:, 2]
        d = loft(P, prof, G["us"], G["kapak"])
        d = d + G["etek_oluk"] * np.exp(-((z - G["etek_z"]) / 0.0035) ** 2)
        d = smin(d, koni(A, G["omuz_a"], G["omuz_b"], *G["omuz_r"]), G["omuz_k"])
        d = smin(d, simit(P, G["yaka_c"], G["yaka_R"], G["yaka_r"], YM, G["yaka_zs"]), G["yaka_k"])
        yc, ye = np.asarray(G["yaka_c"], float), YM[:, 2]
        dr = G.get("yaka_dolgu", 0.006)
        d = smin(d, koni(P, yc - 0.05 * ye, yc + 0.002 * ye, G["yaka_R"] - dr, G["yaka_R"] - dr + 0.001), 0.008)
        if "kapson_c" in G:
            d = smin(d, elipsoid(P, G["kapson_c"], G["kapson_r"]), G["kapson_k"])
        for zk in G.get("kapitone", ()):
            d = d + G["kapitone_d"] * np.exp(-((z - zk) / G["kapitone_w"]) ** 2)
        zz = np.clip(z, prof["z"][0], prof["z"][-1])
        xf = herm(zz, prof["z"], prof["cx"]) + herm(zz, prof["z"], prof["f"])
        oluk = np.sqrt((P[:, 0] - xf) ** 2 + P[:, 1] ** 2) - G["fermuar_r"]
        d = smax(d, -oluk, 0.0015)
        return d

    return ceket


def kalca_alani(KP):
    def kalca(P):
        A = ayna(P)
        d = elipsoid(P, KP["ust_c"], KP["ust_r"])
        d = smin(d, elipsoid(A, KP["popo_c"], KP["popo_r"]), KP["k"])
        d = smin(d, elipsoid(P, KP["ag_c"], KP["ag_r"]), KP["k"])
        d = smin(d, elipsoid(P, KP["on_c"], KP["on_r"]), KP["k"])
        return smax(d, P[:, 2] - KP["ust_kes"], 0.01)

    return kalca


def canta_alani(C, ceket):
    """Sırt çantası ve askıları; askılar montun yüzeyine oturtulur (iki paralel boru: yassı kayış)"""
    kn = np.asarray(C["kayis"], float)
    uz = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(kn, axis=0), axis=1))])
    tt = np.linspace(0.0, uz[-1], max(8, int(uz[-1] / 0.012)))
    ornek = np.stack([herm(tt, uz, kn[:, i]) for i in range(3)], 1)
    yol = [yuzeye_tasi(ceket, p, C["kayis_aci"]) for p in ornek]
    normal = [gradyan(ceket, p[None, :])[0] for p in yol]
    seritler = []      # her parça: merkez, yerel eksenler (boyuna, enine, kalınlık), yarı ölçüler
    for i in range(len(yol) - 1):
        t = yol[i + 1] - yol[i]
        L = np.linalg.norm(t)
        t /= L
        n = normal[i] + normal[i + 1]
        n -= t * (n @ t)
        n /= np.linalg.norm(n)
        w = np.cross(n, t)
        seritler.append((0.5 * (yol[i] + yol[i + 1]), np.stack([t, w, n], 1),
                         (0.5 * L + 0.006, C["kayis_en"], C["kayis_kal"])))
    HM = don("X", 90.0)
    c0 = np.asarray(C["govde_c"])

    def canta(P):
        A = ayna(P)
        Pd = P.copy()
        Pd[:, 1] = P[:, 1] / (1.0 - C["daralma"] * np.clip((P[:, 2] - c0[2]) / C["govde_h"][2], -1, 1))
        d = kutu(Pd, c0, C["govde_h"], C["govde_r"])
        d = smin(d, elipsoid(P, C["sirt_c"], C["sirt_r"]), C["sirt_k"])
        d = smin(d, kutu(P, C["cep_c"], C["cep_h"], C["cep_r"]), C["cep_k"])
        d = smin(d, simit(P, C["sap_c"], C["sap_R"], C["sap_r"], HM), 0.004)
        k = None
        for c, M, hh in seritler:
            e = kutu(A, c, hh, C["kayis_kal"] * 0.95, M)
            k = e if k is None else smin(k, e, 0.006)
        return smin(d, k, 0.010)

    return canta


# ------------------------------------------------------------------ bacak ve ayakkabı (kalça ekleminde)
def bacak_alanlari(B):
    def pantolon(P):
        d = zincir(P, [(0.0, 0.0, 0.0), B["diz"], B["baldir"], B["paca"]],
                   [B["kalca_r"], B["diz_r"], B["baldir_r"], B["paca_r"]], 0.03)
        d = smin(d, elipsoid(P, B["dizkapak_c"], B["dizkapak_r"]), 0.02)
        d = smin(d, elipsoid(P, B["kas_c"], B["kas_r"]), 0.03)
        if B.get("kirisik"):
            z = P[:, 2]
            for zk, g in B["kirisik"]:
                d = d - g * np.exp(-((z - zk) / 0.006) ** 2)
        return smax(d, B["paca_z"] - P[:, 2], 0.004)

    def zc(x):
        """Tabanın orta düzlemi: burun ve topuk biraz kalkık"""
        return (B["zemin"] + B["taban_kal"] / 2 + B["burun_kalk"] * ss(*B["burun_x"], x) ** 2
                + B["topuk_kalk"] * ss(*B["topuk_x"], x))

    def taban(P):
        Pf = P.copy()
        Pf[:, 2] = 0.0
        dxy = zincir(Pf, B["taban_xy"], B["taban_r"], 0.02)
        dz = np.abs(P[:, 2] - zc(P[:, 0])) - B["taban_kal"] / 2
        return smax(dxy, dz, B["taban_yuv"])

    def ayakkabi(P):
        d = elipsoid(P, B["topuk_c"], B["topuk_r"])
        d = smin(d, elipsoid(P, B["orta_c"], B["orta_r"]), B["ust_k"])
        d = smin(d, elipsoid(P, B["burun_c"], B["burun_r"]), B["ust_k"])
        d = smin(d, koni(P, B["bilek_a"], B["bilek_b"], *B["bilek_r"]), B["ust_k"])
        if "dil_c" in B:
            d = smin(d, elipsoid(P, B["dil_c"], B["dil_r"]), 0.006)
        d = smax(d, zc(P[:, 0]) - P[:, 2], 0.003)
        return smax(d, P[:, 2] - B["ust_kes"], 0.004)

    return pantolon, taban, ayakkabi


# ------------------------------------------------------------------ kol ve el (omuz ekleminde)
def kol_alanlari(KL):
    dirsek, bilek = np.asarray(KL["dirsek"], float), np.asarray(KL["bilek"], float)
    ax = (bilek - dirsek) / np.linalg.norm(bilek - dirsek)
    phi = math.atan2(ax[0], -ax[2]) + math.radians(KL["el_egim"])
    a = np.array([math.sin(phi), 0.0, -math.cos(phi)])     # el boyunca aşağı
    f = np.array([math.cos(phi), 0.0, math.sin(phi)])      # başparmak yanı (ön)
    W0 = bilek + KL["el_ofset"] * ax

    kol_bas = np.array([0.0, 0.0, -KL["omuz_dus"]])   # kol başı küresi eklemin biraz altında: omuz alçak

    def kol(P):
        d = zincir(P, [kol_bas, KL["pazu"], dirsek, bilek],
                   [KL["omuz_r"], KL["pazu_r"], KL["dirsek_r"], KL["bilek_r"]], 0.02)
        s = (P - bilek) @ ax
        if KL.get("kirisik"):
            for zk, g in KL["kirisik"]:
                d = d - g * np.exp(-((P[:, 2] - zk) / 0.007) ** 2)
        for zk in KL.get("kapitone", ()):
            d = d + KL["kapitone_d"] * np.exp(-((P[:, 2] - zk) / KL["kapitone_w"]) ** 2)
        d = smax(d, s - KL["manset_bas"], 0.006)
        # manşet: bileği saran dar lastikli bant, kolun içinden çıkar
        d = smin(d, koni(P, bilek + ax * (KL["manset_bas"] - 0.012), bilek + ax * KL["kol_uzat"],
                         KL["manset_r"], KL["manset_r"]), 0.003)
        return smax(d, s - KL["kol_uzat"], 0.003)

    s = KL["el_s"]
    parmaklar = []
    for fx, ln, r in ((0.0178, 0.046, 0.0068), (0.0060, 0.051, 0.0071), (-0.0060, 0.048, 0.0068),
                      (-0.0176, 0.038, 0.0062)):
        seg = [np.array([fx, 0.0, 0.068]) * s]
        ang = 0.0
        for frac, bend in ((0.45, 5.0), (0.30, 9.0), (0.25, 11.0)):
            ang += math.radians(bend)
            seg.append(seg[-1] + np.array([math.sin(ang), 0.0, math.cos(ang)]) * ln * frac * s)
        parmaklar.append((seg, [r * s, r * 0.95 * s, r * 0.88 * s, r * 0.80 * s]))
    bas = [np.array(p) * s for p in ((0.018, 0.0, 0.010), (0.029, 0.0, 0.036), (0.035, 0.0, 0.057),
                                      (0.037, 0.0, 0.074))]

    def el(P):
        q = P - W0
        L = np.stack([q @ f, q[:, 1], q @ a], 1)
        d = elipsoid(L, (0.0, 0.0, 0.0), np.array([0.021, 0.0160, 0.024]) * s)
        d = smin(d, kutu(L, np.array([0.002, 0.0, 0.040]) * s, np.array([0.0265, 0.0130, 0.032]) * s, 0.0110 * s),
                 0.008 * s)
        fd = None
        for seg, rr in parmaklar:
            e = zincir(L, seg, rr, 0.002 * s)
            fd = e if fd is None else smin(fd, e, 0.0025 * s)
        d = smin(d, fd, 0.007 * s)
        return smin(d, zincir(L, bas, [0.0085 * s, 0.0075 * s, 0.0065 * s, 0.0056 * s], 0.003 * s), 0.006 * s)

    return kol, el, W0, a


# ------------------------------------------------------------------ karakter → üç glTF dosyası
def karakter(ad, C, mats):
    s = OLCEK[ad]
    log("=== %s" % ad)
    kafa, E, cene_z = kafa_parcalari(C["kafa"])
    ceket = ceket_alani(C["govde"])
    g = C["govde"]
    b = C["butce"]
    govde = kafa + [
        alan_parca("mont", "tisort", ceket, g["kutu"][0], g["kutu"][1], g["h"], b["mont"]),
        alan_parca("kalca", "pantolon", kalca_alani(C["kalca"]), C["kalca"]["kutu"][0], C["kalca"]["kutu"][1],
                   C["kalca"]["h"], b["kalca"]),
    ]
    if "canta" in C:
        cn = C["canta"]
        govde.append(alan_parca("canta", "canta", canta_alani(cn, ceket), cn["kutu"][0], cn["kutu"][1], cn["h"],
                                b["canta"]))
    B = C["bacak"]
    pantolon, taban, ayakkabi = bacak_alanlari(B)
    bacak = [
        alan_parca("pantolon", "pantolon", pantolon, B["kutu"][0], B["kutu"][1], B["h"], b["pantolon"]),
        alan_parca("ayakkabi", "ayakkabi", ayakkabi, B["ayak_kutu"][0], B["ayak_kutu"][1], B["h_ayak"],
                   b["ayakkabi"]),
        alan_parca("taban", "taban", taban, B["ayak_kutu"][0], B["ayak_kutu"][1], B["h_ayak"], b["taban"]),
    ]
    KL = C["kol"]
    kolf, elf, W0, ea = kol_alanlari(KL)
    ef = np.array([-ea[2], 0.0, ea[0]])
    kose = [W0 + (ta * ea + tf * ef) * KL["el_s"] + np.array([0.0, ty * KL["el_s"], 0.0])
            for ta in (-0.04, 0.14) for tf in (-0.045, 0.065) for ty in (-0.03, 0.03)]
    el_kutu = (np.min(kose, 0) - 0.006, np.max(kose, 0) + 0.006)
    kol = [
        alan_parca("kol", "tisort", kolf, KL["kutu"][0], KL["kutu"][1], KL["h"], b["kol"]),
        alan_parca("el", "ten", elf, el_kutu[0], el_kutu[1], KL["h_el"], b["el"]),
    ]
    kalca_ek = np.array([0.0, HIP_Z * s[1], HIP_Y * s[2]])
    omuz_ek = np.array([0.0, SHOULDER_Z * s[1], SHOULDER_Y * s[2]])
    dosyalar = {"govde": "insan_%s_govde.glb" % ad, "bacak": "insan_%s_bacak.glb" % ad,
                "kol": "insan_%s_kol.glb" % ad}
    sonuc = {}
    sonuc["govde"] = aktar(govde, dosyalar["govde"], s, np.zeros(3), mats, "govde")
    sonuc["bacak"] = aktar(bacak, dosyalar["bacak"], s, np.zeros(3), mats, "bacak")
    sonuc["kol"] = aktar(kol, dosyalar["kol"], s, np.zeros(3), mats, "kol")
    # oyunda görünen ölçüler (parçalar burada oyundaki boyutlarında)
    gv = np.concatenate([p.V for p in govde])
    kv = np.concatenate([p.V for p in kol])
    bv = np.concatenate([p.V for p in bacak])
    boy = float(gv[:, 2].max())
    yan = max(float(np.abs(gv[:, 1]).max()), omuz_ek[1] + float(np.abs(kv[:, 1]).max()),
              kalca_ek[1] + float(np.abs(bv[:, 1]).max()))
    olcu = dict(boy=boy, cene=cene_z, kafa=boy - cene_z, yan=2.0 * yan,
                kol_dis=omuz_ek[1] + float(np.abs(kv[:, 1]).max()),
                el_ucu=omuz_ek[2] + float(kv[:, 2].min()), taban=kalca_ek[2] + float(bv[:, 2].min()),
                on=float(max(gv[:, 0].max(), bv[:, 0].max())), arka=float(gv[:, 0].min()))
    log("%s oyunda: boy %.3f m, kafa %.3f m (boyun 1/%.2f'i), yan genişlik %.3f m, el ucu %.3f m, taban %.4f m"
        % (ad, boy, olcu["kafa"], boy / olcu["kafa"], olcu["yan"], olcu["el_ucu"], olcu["taban"]))
    return dosyalar, sonuc, olcu


EXPORT_OPTS = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())


def aktar(parcalar, dosya, s, ofset, mats, tur):
    """Parçaları tek nesnede birleştirir, oyunun ölçeğini geri alır (köşe / ölçek; normaller ölçekle
    çarpılır ki oyun ölçekleyince doğru yöne dönsün) ve glTF ikili olarak yazar"""
    V, T, N, M, UV, adlar = [], [], [], [], [], []
    taban = 0
    for p in parcalar:
        v = (p.V - ofset) / s
        n = p.N * s
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
        if p.mat not in adlar:
            adlar.append(p.mat)
        V.append(v)
        N.append(n)
        T.append(p.T + taban)
        M.append(np.full(len(p.T), adlar.index(p.mat)))
        UV.append(p.uv if p.uv is not None else np.zeros((len(v), 2)))
        taban += len(v)
    V, T, N, M, UV = (np.concatenate(x) for x in (V, T, N, M, UV))
    ad = os.path.splitext(dosya)[0]
    me = bpy.data.meshes.new(ad)
    me.from_pydata(V.tolist(), [], T.tolist())
    for m in adlar:
        me.materials.append(mats[m])
    me.polygons.foreach_set("material_index", M.astype(np.int32))
    me.polygons.foreach_set("use_smooth", np.ones(len(T), dtype=bool))
    if any(p.uv is not None for p in parcalar):
        uvl = me.uv_layers.new(name="UVMap")
        li = np.empty(len(me.loops), dtype=np.int32)
        me.loops.foreach_get("vertex_index", li)
        uvl.uv.foreach_set("vector", np.ascontiguousarray(UV[li], dtype=np.float32).ravel())
    me.update()
    me.normals_split_custom_set_from_vertices([tuple(x) for x in N])
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    for x in bpy.context.scene.objects:
        x.select_set(x == o)
    bpy.context.view_layer.objects.active = o
    yol = os.path.join(OUT, dosya)
    opts = dict(filepath=yol, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                export_texcoords=True, export_normals=True, export_tangents=False, export_animations=False,
                export_extras=False, export_cameras=False, export_lights=False)
    bpy.ops.export_scene.gltf(**{k: v for k, v in opts.items() if k in EXPORT_OPTS or k == "filepath"})
    n = len(T)
    UCGEN[dosya] = n
    sinir = SINIR_UCGEN[tur]
    lo, hi = V.min(0), V.max(0)
    log("DIŞA AKTARILDI %-26s %5d üçgen (sınır %d) %6.0f KB  %s" % (dosya, n, sinir, os.path.getsize(yol) / 1024,
                                                                      ",".join(adlar)))
    if n > sinir:
        if GEVSEK:
            log("UYARI: ÜÇGEN SINIRI AŞILDI: %s %d > %d" % (dosya, n, sinir))
        else:
            raise SystemExit("ÜÇGEN SINIRI AŞILDI: %s %d > %d" % (dosya, n, sinir))
    bpy.data.objects.remove(o)
    return dict(ucgen=n, malzemeler=adlar, min=lo, max=hi,
                parca_ucgen={p.ad: int(sum(len(q.T) for q in parcalar if q.ad == p.ad)) for p in parcalar})


# ------------------------------------------------------------------ önizleme sahnesi
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def sahne_kur(ornek=48, gok=(0.60, 0.66, 0.74)):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = ornek
    try:
        sc.eevee.use_shadows = True
        sc.eevee.use_raytracing = True
        sc.eevee.use_fast_gi = True
    except Exception:
        pass
    for vt, look in (("AgX", "AgX - Medium High Contrast"), ("Filmic", "Medium High Contrast")):
        try:
            sc.view_settings.view_transform = vt
            sc.view_settings.look = look
            break
        except Exception:
            continue
    w = bpy.data.worlds.new("gok")
    sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*gok, 1.0)
    bg.inputs["Strength"].default_value = 0.9
    gl = bpy.data.lights.new("gunes", "SUN")
    gl.energy = 3.2
    gl.angle = math.radians(4.0)
    go = bpy.data.objects.new("gunes", gl)
    sc.collection.objects.link(go)
    go.rotation_euler = (math.radians(0.0), math.radians(48.0), math.radians(-35.0))
    # zemin: açık gri, hafif dokulu
    me = bpy.data.meshes.new("zemin")
    me.from_pydata([(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], [], [(0, 1, 2, 3)])
    z = bpy.data.objects.new("zemin", me)
    sc.collection.objects.link(z)
    zm = bpy.data.materials.new("zemin")
    bsdf(zm).inputs["Base Color"].default_value = (*lin((168, 168, 162)), 1.0)
    bsdf(zm).inputs["Roughness"].default_value = 0.95
    me.materials.append(zm)
    return sc


def glb_yukle(yol):
    once = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=yol)
    yeni = [o for o in bpy.data.objects if o not in once]
    me = next(o for o in yeni if o.type == "MESH").data
    me.use_fake_user = True
    for o in yeni:
        bpy.data.objects.remove(o)
    return me


def nesne(me, konum=(0, 0, 0), don_y=0.0, don_z=0.0, olcek=(1, 1, 1), ebeveyn=None):
    o = bpy.data.objects.new(me.name if me is not None else "bos", me)
    bpy.context.scene.collection.objects.link(o)
    o.location = konum
    o.rotation_euler = (0.0, don_y, don_z)
    o.scale = tuple(olcek)
    o.parent = ebeveyn
    if me is None:
        o.empty_display_size = 0.05
    return o


def yaya(parca, s, konum, yaw_derece, bacak=(0.0, 0.0), kol=(0.0, 0.0)):
    """Oyundaki gibi kurar: gövde, kalça eklemlerinde iki bacak, omuz eklemlerinde iki kol; her parça
    oyunun ölçeğiyle, eklemler ölçeksiz döner. bacak/kol: (sol, sağ) öne salınım açısı (derece)"""
    govde, bac, kl = parca
    kok = nesne(None, konum, don_z=math.radians(yaw_derece))
    if bac is None:     # eski tek parça cocuk.glb
        nesne(govde, olcek=s, ebeveyn=kok)
        return kok
    nesne(govde, olcek=s, ebeveyn=kok)
    for i, yan in enumerate((1.0, -1.0)):          # Blender +Y: yayanın solu
        k = nesne(None, (0.0, yan * HIP_Z * s[1], HIP_Y * s[2]), don_y=-math.radians(bacak[i]), ebeveyn=kok)
        nesne(bac, olcek=s, ebeveyn=k)
        o = nesne(None, (0.0, yan * SHOULDER_Z * s[1], SHOULDER_Y * s[2]), don_y=-math.radians(kol[i]), ebeveyn=kok)
        nesne(kl, olcek=s, ebeveyn=o)
    return kok


def yazi(metin, konum, boyut=0.06, renk=(30, 32, 36)):
    """Kameraya (+X'ten bakan) dönük yazı"""
    cu = bpy.data.curves.new("yazi", "FONT")
    cu.body = metin
    cu.size = boyut
    cu.align_x = "CENTER"
    o = bpy.data.objects.new("yazi", cu)
    bpy.context.scene.collection.objects.link(o)
    o.location = konum
    o.rotation_euler = (math.radians(90), 0.0, math.radians(90))
    m = bpy.data.materials.new("yazi")
    bsdf(m).inputs["Base Color"].default_value = (*lin(renk), 1.0)
    bsdf(m).inputs["Roughness"].default_value = 1.0
    cu.materials.append(m)
    return o


def kamera(merkez, genislik, w, h, yon=(1.0, 0.0, 0.0), uzak=6.0, dik=True, lens=85.0, egim=0.0):
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("kamera")
    if dik:
        cam.type = "ORTHO"
        cam.ortho_scale = genislik
    else:
        cam.lens = lens
    cam.clip_start = 0.05
    cam.clip_end = 100.0
    co = bpy.data.objects.new("kamera", cam)
    sc.collection.objects.link(co)
    yon = Vector(yon).normalized()
    hedef = Vector(merkez)
    co.location = hedef + yon * uzak + Vector((0, 0, egim * uzak))
    co.rotation_euler = (hedef - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100
    return co


def render(yol):
    sc = bpy.context.scene
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = os.path.abspath(yol)
    bpy.ops.render.render(write_still=True)
    return yol


def png_oku(yol):
    im = bpy.data.images.load(yol)
    w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)


def png_yaz(a, yol):
    h, w = a.shape[:2]
    im = bpy.data.images.new("bilesik", w, h, alpha=False)
    im.pixels.foreach_set(np.ascontiguousarray(a, dtype=np.float32).ravel())
    im.filepath_raw = os.path.abspath(yol)
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


# ------------------------------------------------------------------ ölçüler (oyunda görünen, metre)
# Bütün şekiller oyunda görünecekleri ölçüde (Blender ekseni: x ileri, y sol, z yukarı) tanımlanır;
# dışa aktarırken oyunun parça ölçeğine bölünür. Kafa ölçüleri kafa yerel koordinatında (orijin
# kafanın ortası), bacak ölçüleri kalça ekleminde, kol ölçüleri omuz ekleminde.
COCUK = dict(
    renk=dict(ten=((216, 160, 126), 0.55), sac=((50, 35, 26), 0.6), tisort=((59, 130, 196), 0.85),
              pantolon=((48, 62, 92), 0.85), ayakkabi=((74, 80, 92), 0.7), taban=((226, 223, 215), 0.8),
              canta=((168, 46, 42), 0.65), iris=(96, 62, 36), dudak=(186, 124, 110)),
    boy=1.30,
    kafa=dict(
        merkez=(0.010, 0.0, 1.183), kutu=((-0.125, -0.10, -0.255), (0.13, 0.10, 0.135)), h=0.0018,
        kafatasi_c=(-0.010, 0.0, 0.012), kafatasi_r=(0.091, 0.0705, 0.092),
        alin_c=(0.036, 0.0, 0.040), alin_r=(0.046, 0.058, 0.055), alin_k=0.03,
        yuz_c=(0.028, 0.0, -0.038), yuz_r=(0.055, 0.048, 0.060), yuz_k=0.035,
        cene_uc=(0.056, 0.0, -0.087), cene_aci=(-0.006, 0.041, -0.060), cene_r=(0.015, 0.013), cene_k=0.025,
        cene_ucu_c=(0.064, 0.0, -0.084), cene_ucu_r=(0.017, 0.020, 0.016), cene_ucu_k=0.012,
        yanak_c=(0.050, 0.032, -0.026), yanak_r=(0.026, 0.024, 0.024), yanak_k=0.03,
        elmacik_c=(0.042, 0.046, -0.006), elmacik_r=(0.024, 0.020, 0.015), elmacik_k=0.015,
        kas_a=(0.077, 0.006, 0.021), kas_b=(0.064, 0.046, 0.022), kas_r=(0.008, 0.0065), kas_k=0.01,
        agiz_c=(0.059, 0.0, -0.056), agiz_r=(0.019, 0.027, 0.021), agiz_k=0.02,
        burun_kok=(0.079, 0.0, 0.002), burun_uc=(0.093, 0.0, -0.028), burun_r=(0.0055, 0.0085), burun_k=0.012,
        burun_uc_r=0.0092,
        kanat_c=(0.085, 0.0105, -0.033), kanat_r=(0.0075, 0.0065, 0.0065),
        delik_c=(0.0895, 0.0056, -0.0378), delik_r=(0.0034, 0.0022, 0.0017),
        dudak_z=(-0.0536, -0.0597, -0.0566), agiz_en=0.0158, dudak_cikinti=0.0016,
        dudak_cukur_r=(0.0030, 0.0158, 0.0085),
        ust_dudak_r=(0.0036, 0.0150, 0.0032), alt_dudak_r=(0.0040, 0.0134, 0.0037), agiz_cizgi_r=0.0006,
        goz_y=0.0285, goz_z=-0.004, goz_r=0.0118, goz_ileri=0.0002,
        kapak_kal=0.0014, kapak_a=0.0118, kapak_b=(0.0068, 0.0052), kapak_egim=0.04, kapak_k=0.0015,
        kirpik_c=(0.009, 0.002, 0.0088), kirpik_r=(0.006, 0.0100, 0.0032), cene_daralma=0.16,
        daralma_z=(-0.030, -0.098),
        kas_kil=[(0.011, 0.0160), (0.022, 0.0198), (0.033, 0.0208), (0.043, 0.0182), (0.049, 0.0145)],
        kas_kil_r=(0.0021, 0.0013), kas_gom=-0.0008,
        kulak_x=-0.012, kulak_z=-0.008, kulak_dis=0.0045, kulak_boy=0.026, kulak_en=0.0155, kulak_kal=0.0048,
        kulak_egim=-15.0, kulak_acik=-22.0, kulak_k=0.004,
        boyun_a=(-0.016, 0.0, -0.050), boyun_b=(-0.020, 0.0, -0.205), boyun_r=(0.036, 0.040), boyun_k=0.014,
        sac_aci=[0, 20, 40, 55, 70, 82, 95, 110, 130, 155, 180],
        sac_z=[0.048, 0.046, 0.040, 0.030, 0.010, 0.028, 0.030, 0.008, -0.030, -0.052, -0.058],
        sac_kal_aci=[0, 45, 90, 135, 180], sac_kal=[0.010, 0.011, 0.010, 0.011, 0.012], sac_tepe=0.5,
        sac_dalga=0.004, sac_dalga_n=11, sac_gurultu=0.0012, sac_tutam=0.05,
        butce=dict(kafa=1380, sac=470, kas=80, dudak=60),
    ),
    govde=dict(
        kutu=((-0.14, -0.32, 0.58), (0.14, 0.32, 1.15)), h=0.004,
        profil=dict(z=[0.600, 0.625, 0.700, 0.800, 0.900, 0.955, 0.995, 1.025, 1.052],
                    w=[0.212, 0.214, 0.216, 0.219, 0.224, 0.225, 0.220, 0.200, 0.140],
                    f=[0.097, 0.099, 0.101, 0.105, 0.108, 0.104, 0.094, 0.078, 0.058],
                    b=[0.103, 0.104, 0.103, 0.102, 0.104, 0.104, 0.098, 0.086, 0.068],
                    cx=[-0.003, -0.003, -0.001, 0.000, 0.001, 0.000, -0.003, -0.007, -0.010]),
        us=2.4, kapak=0.016, etek_z=0.632, etek_oluk=0.003,
        kapitone=[0.700, 0.785, 0.870, 0.950], kapitone_d=0.0035, kapitone_w=0.0045,
        omuz_a=(-0.009, 0.050, 1.050), omuz_b=(-0.004, 0.252, 1.012), omuz_r=(0.050, 0.054), omuz_k=0.045,
        yaka_c=(-0.008, 0.0, 1.066), yaka_R=0.054, yaka_r=0.011, yaka_zs=2.2, yaka_egim=22.0, yaka_k=0.010,
        kapson_c=(-0.070, 0.0, 1.066), kapson_r=(0.040, 0.085, 0.036), kapson_k=0.02,
        fermuar_r=0.0025,
    ),
    kalca=dict(
        kutu=((-0.12, -0.20, 0.53), (0.11, 0.20, 0.72)), h=0.004,
        ust_c=(-0.004, 0.0, 0.668), ust_r=(0.078, 0.168, 0.070),
        popo_c=(-0.034, 0.056, 0.622), popo_r=(0.050, 0.066, 0.060),
        ag_c=(-0.002, 0.0, 0.600), ag_r=(0.052, 0.046, 0.034),
        on_c=(0.020, 0.0, 0.640), on_r=(0.050, 0.105, 0.048),
        k=0.025, ust_kes=0.70,
    ),
    canta=dict(
        kutu=((-0.29, -0.26, 0.64), (0.14, 0.26, 1.13)), h=0.003,
        govde_c=(-0.157, 0.0, 0.840), govde_h=(0.058, 0.130, 0.165), govde_r=0.045, daralma=0.12,
        sirt_c=(-0.193, 0.0, 0.842), sirt_r=(0.034, 0.110, 0.145), sirt_k=0.03,
        cep_c=(-0.219, 0.0, 0.758), cep_h=(0.022, 0.100, 0.070), cep_r=0.020, cep_k=0.008,
        sap_c=(-0.127, 0.0, 1.008), sap_R=0.022, sap_r=0.0055,
        kayis=[(-0.125, 0.092, 0.985), (-0.080, 0.100, 1.050), (-0.010, 0.106, 1.070), (0.050, 0.112, 1.050),
               (0.092, 0.120, 0.990), (0.104, 0.128, 0.920), (0.098, 0.150, 0.860), (0.050, 0.200, 0.818),
               (-0.040, 0.212, 0.790), (-0.112, 0.160, 0.735)],
        kayis_en=0.018, kayis_kal=0.0042, kayis_aci=0.0036,
    ),
    bacak=dict(
        kutu=((-0.10, -0.09, -0.565), (0.17, 0.09, 0.085)), h=0.0035,
        ayak_kutu=((-0.085, -0.055, -0.627), (0.165, 0.055, -0.535)), h_ayak=0.0022,
        zemin=-0.62, kalca_r=0.070,
        diz=(0.010, 0.0, -0.275), diz_r=0.053,
        baldir=(0.004, 0.0, -0.430), baldir_r=0.049,
        paca=(0.000, 0.0, -0.548), paca_r=0.048, paca_z=-0.548,
        dizkapak_c=(0.044, 0.0, -0.275), dizkapak_r=(0.020, 0.036, 0.030),
        kas_c=(-0.018, 0.0, -0.370), kas_r=(0.040, 0.045, 0.080),
        kirisik=[(-0.505, 0.0012), (-0.525, 0.0010)],
        taban_xy=[(-0.032, 0.0, 0.0), (0.072, 0.0, 0.0), (0.118, 0.0, 0.0)], taban_r=[0.034, 0.040, 0.031],
        taban_kal=0.022, taban_yuv=0.005, burun_kalk=0.012, burun_x=(0.06, 0.15), topuk_kalk=0.004,
        topuk_x=(-0.02, -0.07),
        topuk_c=(-0.028, 0.0, -0.580), topuk_r=(0.036, 0.034, 0.036),
        orta_c=(0.030, 0.0, -0.583), orta_r=(0.062, 0.037, 0.034),
        burun_c=(0.098, 0.0, -0.594), burun_r=(0.046, 0.034, 0.022),
        bilek_a=(0.002, 0.0, -0.585), bilek_b=(-0.004, 0.0, -0.552), bilek_r=(0.041, 0.041),
        dil_c=(0.050, 0.0, -0.568), dil_r=(0.040, 0.022, 0.016),
        ust_k=0.018, ust_kes=-0.548,
    ),
    kol=dict(
        h=0.003, h_el=0.0016,
        kutu=((-0.08, -0.07, -0.46), (0.08, 0.07, 0.06)),
        omuz_r=0.046, omuz_dus=0.040, pazu=(-0.002, 0.0, -0.085), pazu_r=0.057,
        dirsek=(-0.008, 0.0, -0.243), dirsek_r=0.052,
        bilek=(0.023, 0.0, -0.428), bilek_r=0.045,
        kol_uzat=0.006, manset_bas=-0.010, manset_r=0.033,
        kapitone=[-0.120, -0.198, -0.282, -0.356], kapitone_d=0.003, kapitone_w=0.0045,
        el_egim=6.0, el_ofset=-0.006, el_s=1.08,
    ),
    butce=dict(mont=1180, kalca=160, canta=520, pantolon=620, ayakkabi=380, taban=160, kol=540, el=420),
)


YETISKIN = dict(
    renk=dict(ten=((204, 148, 114), 0.55), sac=((40, 31, 26), 0.6), tisort=((78, 92, 66), 0.85),
              pantolon=((56, 58, 64), 0.85), ayakkabi=((60, 39, 27), 0.42), taban=((30, 26, 24), 0.7),
              iris=(78, 52, 32), dudak=(176, 120, 106)),
    boy=1.75,
    kafa=dict(
        merkez=(0.012, 0.0, 1.634), kutu=((-0.135, -0.105, -0.295), (0.14, 0.105, 0.14)), h=0.0019,
        kafatasi_c=(-0.014, 0.0, 0.014), kafatasi_r=(0.096, 0.0740, 0.089),
        alin_c=(0.040, 0.0, 0.040), alin_r=(0.047, 0.060, 0.052), alin_k=0.03,
        yuz_c=(0.032, 0.0, -0.044), yuz_r=(0.058, 0.052, 0.069), yuz_k=0.035,
        cene_uc=(0.066, 0.0, -0.099), cene_aci=(-0.004, 0.050, -0.072), cene_r=(0.016, 0.015), cene_k=0.02,
        cene_ucu_c=(0.073, 0.0, -0.095), cene_ucu_r=(0.018, 0.024, 0.017), cene_ucu_k=0.01,
        yanak_c=(0.054, 0.036, -0.036), yanak_r=(0.025, 0.023, 0.025), yanak_k=0.025,
        elmacik_c=(0.048, 0.052, -0.004), elmacik_r=(0.026, 0.020, 0.014), elmacik_k=0.012,
        kas_a=(0.087, 0.007, 0.022), kas_b=(0.073, 0.050, 0.024), kas_r=(0.0100, 0.0080), kas_k=0.012,
        agiz_c=(0.073, 0.0, -0.068), agiz_r=(0.020, 0.030, 0.024), agiz_k=0.018,
        burun_kok=(0.087, 0.0, 0.006), burun_uc=(0.108, 0.0, -0.038), burun_r=(0.0060, 0.0092), burun_k=0.012,
        burun_uc_r=0.0098,
        kanat_c=(0.096, 0.0125, -0.044), kanat_r=(0.0080, 0.0068, 0.0070),
        delik_c=(0.1005, 0.0066, -0.0495), delik_r=(0.0040, 0.0025, 0.0019),
        dudak_z=(-0.0658, -0.0722, -0.0688), agiz_en=0.0196, dudak_cikinti=0.0015,
        dudak_cukur_r=(0.0030, 0.0195, 0.0088),
        ust_dudak_r=(0.0036, 0.0190, 0.0030), alt_dudak_r=(0.0042, 0.0172, 0.0038), agiz_cizgi_r=0.0006,
        goz_y=0.032, goz_z=0.004, goz_r=0.0120, goz_ileri=0.0,
        kapak_kal=0.0015, kapak_a=0.0122, kapak_b=(0.0058, 0.0044), kapak_egim=0.04, kapak_k=0.0016,
        kirpik_c=(0.009, 0.002, 0.0085), kirpik_r=(0.006, 0.0105, 0.0032), cene_daralma=0.12,
        daralma_z=(-0.030, -0.112),
        kas_kil=[(0.012, 0.0215), (0.023, 0.0255), (0.034, 0.0262), (0.044, 0.0240), (0.051, 0.0200)],
        kas_kil_r=(0.0026, 0.0016), kas_gom=-0.0010,
        kulak_x=-0.016, kulak_z=-0.004, kulak_dis=0.005, kulak_boy=0.031, kulak_en=0.0175, kulak_kal=0.0052,
        kulak_egim=-15.0, kulak_acik=-18.0, kulak_k=0.004,
        boyun_a=(-0.020, 0.0, -0.050), boyun_b=(-0.026, 0.0, -0.225), boyun_r=(0.056, 0.060), boyun_k=0.014,
        sac_aci=[0, 25, 45, 60, 75, 88, 100, 115, 140, 165, 180],
        sac_z=[0.066, 0.062, 0.054, 0.042, 0.012, 0.030, 0.030, 0.006, -0.040, -0.054, -0.056],
        sac_kal_aci=[0, 45, 90, 135, 180], sac_kal=[0.012, 0.010, 0.0075, 0.0075, 0.007], sac_tepe=0.3,
        sac_dalga=0.002, sac_dalga_n=9, sac_gurultu=0.0008, sac_tutam=0.05,
        butce=dict(kafa=1500, sac=420, kas=80, dudak=60),
    ),
    govde=dict(     # bomber ceket: lastikli etek, manşet ve yaka
        kutu=((-0.15, -0.33, 0.89), (0.15, 0.33, 1.56)), h=0.0045,
        profil=dict(z=[0.915, 0.945, 0.985, 1.050, 1.150, 1.250, 1.320, 1.370, 1.410, 1.445],
                    w=[0.186, 0.188, 0.200, 0.204, 0.207, 0.213, 0.215, 0.212, 0.198, 0.150],
                    f=[0.100, 0.101, 0.108, 0.112, 0.115, 0.120, 0.118, 0.110, 0.095, 0.075],
                    b=[0.097, 0.098, 0.104, 0.106, 0.108, 0.114, 0.118, 0.117, 0.108, 0.088],
                    cx=[0.004, 0.004, 0.004, 0.004, 0.004, 0.003, 0.000, -0.004, -0.008, -0.012]),
        us=2.4, kapak=0.012, etek_z=0.957, etek_oluk=0.003,
        omuz_a=(-0.012, 0.065, 1.448), omuz_b=(-0.005, 0.255, 1.405), omuz_r=(0.058, 0.053), omuz_k=0.05,
        yaka_c=(-0.012, 0.0, 1.478), yaka_R=0.064, yaka_r=0.013, yaka_zs=1.8, yaka_egim=18.0, yaka_k=0.010,
        yaka_dolgu=0.009,
        fermuar_r=0.0028,
    ),
    kalca=dict(
        kutu=((-0.14, -0.21, 0.76), (0.13, 0.21, 1.01)), h=0.0045,
        ust_c=(-0.005, 0.0, 0.905), ust_r=(0.093, 0.180, 0.085),
        popo_c=(-0.044, 0.064, 0.856), popo_r=(0.052, 0.076, 0.068),
        ag_c=(-0.004, 0.0, 0.842), ag_r=(0.056, 0.036, 0.032),
        on_c=(0.038, 0.0, 0.882), on_r=(0.058, 0.118, 0.058),
        k=0.028, ust_kes=0.99,
    ),
    bacak=dict(
        kutu=((-0.12, -0.105, -0.775), (0.19, 0.105, 0.10)), h=0.004,
        ayak_kutu=((-0.10, -0.068, -0.845), (0.235, 0.068, -0.74)), h_ayak=0.0025,
        zemin=-0.837, kalca_r=0.086,
        diz=(0.012, 0.0, -0.345), diz_r=0.062,
        baldir=(0.006, 0.0, -0.560), baldir_r=0.057,
        paca=(0.000, 0.0, -0.762), paca_r=0.056, paca_z=-0.762,
        dizkapak_c=(0.054, 0.0, -0.345), dizkapak_r=(0.024, 0.044, 0.036),
        kas_c=(-0.022, 0.0, -0.470), kas_r=(0.048, 0.054, 0.100),
        kirisik=[(-0.722, 0.0016), (-0.744, 0.0013)],
        taban_xy=[(-0.045, 0.0, 0.0), (0.105, 0.0, 0.0), (0.178, 0.0, 0.0)], taban_r=[0.040, 0.050, 0.036],
        taban_kal=0.018, taban_yuv=0.003, burun_kalk=0.008, burun_x=(0.10, 0.215), topuk_kalk=0.0,
        topuk_x=(-0.03, -0.09),
        topuk_c=(-0.040, 0.0, -0.792), topuk_r=(0.044, 0.042, 0.040),
        orta_c=(0.045, 0.0, -0.797), orta_r=(0.085, 0.046, 0.034),
        burun_c=(0.150, 0.0, -0.807), burun_r=(0.068, 0.041, 0.020),
        bilek_a=(0.002, 0.0, -0.795), bilek_b=(-0.004, 0.0, -0.766), bilek_r=(0.047, 0.047),
        dil_c=(0.075, 0.0, -0.783), dil_r=(0.055, 0.030, 0.014),
        ust_k=0.02, ust_kes=-0.764,
    ),
    kol=dict(
        kutu=((-0.09, -0.075, -0.635), (0.10, 0.075, 0.07)), h=0.0035, h_el=0.002,
        omuz_r=0.054, omuz_dus=0.035, pazu=(-0.004, 0.0, -0.090), pazu_r=0.057,
        dirsek=(-0.010, 0.0, -0.330), dirsek_r=0.050,
        bilek=(0.036, 0.0, -0.590), bilek_r=0.044,
        kol_uzat=0.006, manset_bas=-0.012, manset_r=0.037,
        kirisik=[(-0.315, 0.0015), (-0.345, 0.0012)],
        el_egim=6.0, el_ofset=-0.008, el_s=1.45,
    ),
    butce=dict(mont=1500, kalca=300, pantolon=640, ayakkabi=380, taban=150, kol=560, el=420),
)


# ------------------------------------------------------------------ üretim
def malzemeler(C):
    R = C["renk"]
    K = C["kafa"]
    doku = yuz_dokusu("yuz_atlas", R["iris"], R["dudak"], K["goz_r"], K["goz_r"] * 0.49, K["goz_r"] * 0.18)
    m = {ad: mat(ad, *R[ad]) for ad in ("ten", "sac", "tisort", "pantolon", "ayakkabi", "taban", "canta") if ad in R}
    m["yuz"] = mat("yuz", (255, 255, 255), 0.3, doku=doku)
    return m


def inceleme(klasor, karakterler):
    """Geliştirme görünümleri: her karakter için önden, 3/4, yandan, arkadan, yürürken; kafa yakın plan"""
    os.makedirs(klasor, exist_ok=True)
    for ad in karakterler:
        C = KARAKTER[ad]
        s = OLCEK[ad]
        dos = URETIM[ad][0]
        goruntuler = []
        for yaw, bac, kl in ((0, (0, 0), (0, 0)), (-40, (0, 0), (0, 0)), (-90, (0, 0), (0, 0)), (180, (0, 0), (0, 0)),
                             (-50, (25, -25), (-25, 25)), (-90, (40, -40), (-35, 35))):
            reset()
            sahne_kur(ornek=16)
            parca = tuple(glb_yukle(os.path.join(OUT, dos[k])) for k in ("govde", "bacak", "kol"))
            yaya(parca, s, (0, 0, 0), yaw, bac, kl)
            boy = C["boy"]
            kamera((0, 0, boy * 0.53), boy * 1.12, 340, 760, egim=0.05)
            goruntuler.append(png_oku(render(os.path.join(klasor, "_gecici.png"))))
        png_yaz(np.concatenate(goruntuler, 1), os.path.join(klasor, ad + "_govde.png"))
        goruntuler = []
        for yaw in (0, -30, -90, 160, 35):
            reset()
            sahne_kur(ornek=24)
            parca = tuple(glb_yukle(os.path.join(OUT, dos[k])) for k in ("govde", "bacak", "kol"))
            yaya(parca, s, (0, 0, 0), yaw)
            hz = C["kafa"]["merkez"][2]
            kamera((0.0, 0, hz - 0.03), 0.40, 380, 440, egim=0.0)
            goruntuler.append(png_oku(render(os.path.join(klasor, "_gecici.png"))))
        png_yaz(np.concatenate(goruntuler, 1), os.path.join(klasor, ad + "_kafa.png"))
        goruntuler = []
        for yaw in (0, -35):
            reset()
            sahne_kur(ornek=32)
            parca = tuple(glb_yukle(os.path.join(OUT, dos[k])) for k in ("govde", "bacak", "kol"))
            yaya(parca, s, (0, 0, 0), yaw)
            hz = C["kafa"]["merkez"][2]
            kamera((0.0, 0, hz - 0.015), 0.20, 600, 600, egim=0.0)
            goruntuler.append(png_oku(render(os.path.join(klasor, "_gecici.png"))))
        png_yaz(np.concatenate(goruntuler, 1), os.path.join(klasor, ad + "_yuz.png"))
        if os.path.exists(os.path.join(klasor, "_gecici.png")):
            os.remove(os.path.join(klasor, "_gecici.png"))
        log("inceleme yazıldı:", klasor, ad)


def onizleme(yol, eski_yol):
    """Önizleme (1600 × 900, Eevee): üstte önden, altta 3/4; soldan sağa eski cocuk.glb, yeni çocuk,
    yeni yetişkin ham ve oyunun ölçeğiyle; sağda yüz yakın planları. Her yaya oyundaki gibi kurulur
    (gövde, kalça ve omuz eklemlerinde bacak/kol); sol bacak ve sağ kol 25° öne salınmış."""
    gecici = tempfile.mkdtemp(prefix="insan_onizleme_")
    dos = {ad: URETIM[ad][0] for ad in URETIM}
    sutunlar = [
        ("eski", OLCEK["cocuk"], "eski cocuk.glb", "oyun ölçeği (1; 1; 1,25)"),
        ("cocuk", OLCEK["cocuk"], "yeni çocuk", "oyun ölçeği (1; 1; 1,25)"),
        ("yetiskin", np.ones(3), "yeni yetişkin, ham", "betiğin yazdığı ölçü"),
        ("yetiskin", OLCEK["yetiskin"], "yeni yetişkin", "oyun ölçeği (1,25; 1,35; 1,25)"),
    ]

    def kur():
        reset()
        sahne_kur(ornek=64)
        parca = {}
        if eski_yol and os.path.exists(eski_yol):
            parca["eski"] = (glb_yukle(eski_yol), None, None)
        for ad in dos:
            parca[ad] = tuple(glb_yukle(os.path.join(OUT, dos[ad][k])) for k in ("govde", "bacak", "kol"))
        return parca

    satirlar = []
    for yaw, baslik in ((0.0, "önden"), (-35.0, "3/4")):
        parca = kur()
        for i, (ad, s, ust, alt) in enumerate(sutunlar):
            if ad not in parca:
                continue
            y = (i - 1.5) * 1.30
            yaya(parca[ad], s, (0.0, y, 0.0), yaw, bacak=(25.0, 0.0), kol=(0.0, 25.0))
            yazi(ust, (0.6, y, 1.865), 0.075)
            yazi(alt, (0.6, y, 1.80), 0.052, renk=(60, 64, 70))
        yazi(baslik, (0.6, -2.42, 0.06), 0.07, renk=(70, 74, 80))
        kamera((0.0, 0.0, 0.94), 5.36, 1200, 450, egim=0.04)
        satirlar.append(png_oku(render(os.path.join(gecici, "satir.png"))))
    yakin = []
    for ad, yaw in (("cocuk", -28.0), ("yetiskin", -28.0)):
        if ad not in dos:
            yakin.append(np.ones((450, 400, 4), dtype=np.float32))
            continue
        reset()
        sahne_kur(ornek=64)
        parca = tuple(glb_yukle(os.path.join(OUT, dos[ad][k])) for k in ("govde", "bacak", "kol"))
        yaya(parca, OLCEK[ad], (0.0, 0.0, 0.0), yaw)
        hz = KARAKTER[ad]["kafa"]["merkez"][2]
        yazi("çocuk yüzü" if ad == "cocuk" else "yetişkin yüzü (oyun ölçeği)", (0.5, 0.0, hz + 0.142), 0.020)
        kamera((0.0, 0.0, hz - 0.015), 0.36, 400, 450, egim=0.0)
        yakin.append(png_oku(render(os.path.join(gecici, "yakin.png"))))
    ust = np.concatenate([satirlar[0], yakin[0]], 1)
    alt = np.concatenate([satirlar[1], yakin[1]], 1)
    bilesik = np.concatenate([alt, ust], 0)     # görüntü satırları alttan başlar
    os.makedirs(os.path.dirname(os.path.abspath(yol)), exist_ok=True)
    png_yaz(bilesik, yol)
    shutil.rmtree(gecici, ignore_errors=True)
    log("ÖNİZLEME:", os.path.abspath(yol))


KARAKTER = {"cocuk": COCUK}
if "YETISKIN" in globals():
    KARAKTER["yetiskin"] = YETISKIN
URETIM = {}
for ad, C in KARAKTER.items():
    if YALNIZ and ad != YALNIZ:
        continue
    reset()
    mats = malzemeler(C)
    URETIM[ad] = karakter(ad, C, mats)

def godot(v):
    """Blender (x ileri, y sol, z yukarı) → Godot (x ileri, y yukarı, z sağ)"""
    return [round(float(v[0]), 4) + 0.0, round(float(v[2]), 4) + 0.0, round(float(-v[1]), 4) + 0.0]


def bilgi_yaz():
    yol = os.path.join(OUT, "insan_bilgi.json")
    try:
        with open(yol) as f:
            bilgi = json.load(f)
    except (OSError, ValueError):
        bilgi = {}
    bilgi["_aciklama"] = (
        "NN-SIM gerçekçi yayaları (tools/blender/insanlar.py). Koordinatlar glTF/Godot: +Y yukarı, +X ileri "
        "(yaya +X'e bakar), +Z sağ, metre; taban y = 0. Her yaya üç dosyadan kurulur: gövde (orijin ayakların "
        "ortası, zeminde), bacak (orijin kalça ekleminde, bacak aşağı sarkar; iki bacak için aynı dosya), kol "
        "(orijin omuz ekleminde, kol aşağı sarkar; iki kol için aynı dosya). Bacak ve kol yerel Z (Godot) "
        "ekseni çevresinde salınır ve kendi Z = 0 düzlemine göre simetriktir (aynalanmadan iki yanda kullanılır). "
        "Oyun her parçayı 'oyun_olcegi' ile ölçekler, eklemleri ölçeksiz döndürür; şekiller bu ölçeğe göre "
        "önceden sıkıştırılmıştır (dosyadaki ölçü = oyundaki ölçü / oyun_olcegi), oyunda doğru oranda görünür. "
        "'tisort' malzemesini oyun her yaya için yeniden boyar (gövde ve kol). 'yuz' malzemesi göz ve dudak "
        "atlasıdır (128 × 64 PNG, dosyaya gömülü).")
    bilgi["eklem_sabitleri"] = {
        "HIP_Y": HIP_Y, "HIP_Z": HIP_Z, "SHOULDER_Y": SHOULDER_Y, "SHOULDER_Z": SHOULDER_Z,
        "aciklama": "shell/academy/world_view.gd sabitleri; iki karakter için de geçerli (dosyadaki, ölçeksiz "
                    "eklem yerleri). Oyundaki yer = sabit × oyun_olcegi."}
    for ad, (dos, sonuc, olcu) in URETIM.items():
        s = OLCEK[ad]
        sg = [float(s[0]), float(s[2]), float(s[1])]
        bilgi[ad] = {
            "dosyalar": dos,
            "oyun_olcegi": [round(x, 4) for x in sg],
            "eklemler_dosyada": {"kalca": [[0.0, HIP_Y, -HIP_Z], [0.0, HIP_Y, HIP_Z]],
                                 "omuz": [[0.0, SHOULDER_Y, -SHOULDER_Z], [0.0, SHOULDER_Y, SHOULDER_Z]]},
            "eklemler_oyunda": {"kalca": [[0.0, round(HIP_Y * sg[1], 4), round(z * HIP_Z * sg[2], 4)] for z in (-1, 1)],
                                "omuz": [[0.0, round(SHOULDER_Y * sg[1], 4), round(z * SHOULDER_Z * sg[2], 4)]
                                         for z in (-1, 1)]},
            "boy_oyunda_m": round(olcu["boy"], 3),
            "boy_dosyada_m": round(olcu["boy"] / s[2], 3),
            "kafa_boyu_oyunda_m": round(olcu["kafa"], 3),
            "kafa_orani": "1/%.2f" % (olcu["boy"] / olcu["kafa"]),
            "cene_yuksekligi_oyunda_m": round(olcu["cene"], 3),
            "yan_genislik_oyunda_m": round(olcu["yan"], 3),
            "kol_dis_kenari_oyunda_m": round(olcu["kol_dis"], 3),
            "el_ucu_yuksekligi_oyunda_m": round(olcu["el_ucu"], 3),
            "on_arka_oyunda_m": [round(olcu["arka"], 3), round(olcu["on"], 3)],
            "ucgen": {k: v["ucgen"] for k, v in sonuc.items()},
            "parca_ucgen": {k: v["parca_ucgen"] for k, v in sonuc.items()},
            "malzemeler": {k: v["malzemeler"] for k, v in sonuc.items()},
            "sinir_kutusu_dosyada": {k: {"min": godot((v["min"][0], v["max"][1], v["min"][2])),
                                         "max": godot((v["max"][0], v["min"][1], v["max"][2]))}
                                     for k, v in sonuc.items()},
        }
    bilgi["malzeme_aciklamasi"] = {
        "ten": "deri (sıcak, hafif kırmızımsı ton; pürüzlülük 0,55)", "sac": "saç ve kaşlar (koyu kahve, 0,6)",
        "tisort": "mont/ceket ve kolları; oyun her yaya için yeniden boyar (0,85)",
        "pantolon": "pantolon (0,85)", "ayakkabi": "ayakkabının üstü", "taban": "ayakkabı tabanı",
        "canta": "çocuğun sırt çantası ve askıları (0,65)", "yuz": "göz (iris, göz bebeği) ve dudak atlası (0,3)"}
    with open(yol, "w") as f:
        json.dump(bilgi, f, ensure_ascii=False, indent=2)
    log("BİLGİ:", yol)


bilgi_yaz()
if ONIZLEME:
    onizleme(ONIZLEME, ESKI or os.path.join(OUT, "cocuk.glb"))
if INCELEME:
    inceleme(INCELEME, list(URETIM))
log("BİTTİ")
