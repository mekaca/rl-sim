# NN-SIM · Uzay Üssü 3D modelleri: dikey inen küçük iniş roketi (gövde, yalpalı motor, alev), Ay ve Mars iniş alanları
# (zemin, kayalar), iniş pisti, üs eşyaları, Ay göğündeki Dünya ve yıldızlı gökyüzü dokusu
# (Blender 5.x; her şey bu betikte üretilir, internetten hiçbir şey indirilmez, dış dosya kullanılmaz)
#
# Üretilenler (glTF ikili, metre, +Y yukarı; hepsi verilen klasöre, oyunda shell/assets/modeller/):
#   roket_govde_lod0.glb    izlenen roketin gövdesi (motor YOK; ≤ 40 000 üçgen motorla birlikte): üstte beyaz boyalı
#                           silindir modül (panel dokusu ve normal haritası; "serit" kuşağı, iki ince koyu çizgi; iki
#                           yanda "NN-SIM" yazısı; +X'te yük kapağı, menteşeler, kol ve iki tutamak; −X'te kanatçıklı
#                           radyatör; yuvarlak omuz; dört RCS dörtlüsü (tehlike şeritli plaka, kutu, dört meme); dört LED
#                           şeridi ve seyir kamerası), beyaz tepe güvertesi (yük halkası, tepe ışığı, yönlü anten çanağı,
#                           iki çok yönlü anten, iki yıldız izleyici), tehlike şeritli orta güverte; altta itki bölümü:
#                           bacakların arasında yarı açıkta dört küresel yakıt tankı (altın MLI, kuşak halkası,
#                           taşıyıcılar, besleme ve basınç boruları, vana kutuları), bacak hizasında gümüş MLI'lı dört
#                           kolon (altlarında tehlike şeridi), tank bölmelerinin önünde yatay çubuklar, alt güverte (altı
#                           gümüş MLI ve koyu ısı kalkanı), motor yuvası ve yalpa çatalı; +X'te altta aşağı bakan sensör
#                           bölmesi (iki kamera, üç iniş radarı anteni, LIDAR); dört iniş bacağı (beyaz amortisör
#                           silindiri, koyu bilezik ve körük, krom piston, iki yardımcı dikme, yataklar, küresel mafsal,
#                           üstü altın folyolu yuvarlak ayak tabanı)
#   roket_motor_lod0.glb    motor: yanma odası, boğaz, kısa çan (ısıyla renklenmiş "nozul" dokusu, şapka halkaları, çıkış
#                           halkası), soğutma halkası, enjektör kubbesi, iki körüklü yakıt girişi, yalpa bileziği ve ±X
#                           pimleri. ORİJİN YALPA NOKTASI; çan −Y'ye sarkar, çıkış düzlemi y = −0,60, dış çap ≈ 0,90 m
#   roket_lod1.glb          kalabalık roketi (≤ 1 200 üçgen, 32 roket MultiMesh ile): aynı siluet, çan yalpa 0'da yerinde
#   roket_alev.glb          alev: orijin çan çıkışının ortası, −Y'ye 1,0 m; iç içe üç yarı saydam kabuk (parlak mavi-beyaz
#                           çekirdek, orta kabuk, geniş soluk dış kabuk), tek malzeme "alev" (ışıyan, alfa BLEND, iki
#                           yüzlü, UV atlası); oyun boyunu gazla ölçekler
#   roket_bacak_izi.glb     inen roketin bıraktığı iz: 6 × 6 m çıkartma (ortada yanık, dört ayak tabanı izi)
#   roket_bilgi.json        dosyaların orijinleri ve sınır kutuları, yalpa noktası, çan çıkışı, ayak noktaları (fizik
#                           sırasıyla), 16 RCS memesinin yeri, yönü ve fizik eksenindeki torku, LED'ler, kamera önerileri
#                           (takip, pist kamerası, iniş kamerası, yan, vitrin), montaj tarifi, üçgen sayıları, malzemeler
#   us_pist.glb             20 m çaplı iniş pisti: sinterlenmiş regolit altıgen karolar (2048 px renk + normal, 1 cm/px),
#                           derzler, ortada yanık, boyalı halkalar (beyaz dış halka, sarı hedef halkası), orta işaret,
#                           ölçü çentikleri, aşınma; 16 kenar ışığı ("isik"); üst yüzü y = 0,01, kenarı y = 0'a pahlı
#   us_habitat.glb, us_kubbe.glb, us_gunes_paneli.glb, us_anten.glb, us_yakit_tanki.glb, us_gezici.glb,
#   us_kule.glb, us_isik_diregi.glb, us_kargo.glb    üs eşyaları (her biri ≤ 10 000 üçgen; orijin ayak izinin ortası,
#                           zeminde): sert yaşam modülü, jeodezik sera kubbesi, güneşi izleyen dikey panel dizisi,
#                           haberleşme çanağı, yakıt tankı çiftliği, basınçlı gezgin, kontrol kulesi, iniş ışığı direği,
#                           kargo konteynerleri; iki gezegende de kullanılır
#   ay_zemin.glb, mars_zemin.glb   6 km çaplı zemin (üç nesne): "<gezegen>_zemin" kutupsal ağ (≈ 60 000 üçgen; pistin
#                           çevresinde 90 m'lik bölge tam y = 0, 90–170 m'de yumuşak geçiş, ötesinde kraterler,
#                           kenarlar, tepeler; Mars'ta kumul alanı ve mesalar; ufukta dağlar), 16 m'de bir tekrar eden
#                           ince doku (2048 px renk + normal: regolit, mikro kraterler, çakıllar; Mars'ta rüzgâr
#                           dalgacıkları) × büyük ölçekli renk (köşe rengi COLOR_0); "<gezegen>_izler" üs çevresinde
#                           tekerlek ve ayak izi şeritleri (alfa + normal, y = 0,006); "<gezegen>_kucuk_kraterler" düz
#                           bölgede 1,4–9 m'lik krater çıkartmaları (geometri yerine normal haritası, y = 0,004)
#   ay_kayalar.glb, mars_kayalar.glb   saçılabilecek sekiz kaya (0,2–3,8 m), adlı nesneler (<gezegen>_kaya_01 … _08);
#                           her birinin orijini zemin çizgisi (boyun %12'si altta gömülü); köşe renginde toz ve oyuklar
#   ay_dunya.glb            Ay göğündeki Dünya: "ay_dunya" yarıçapı 1 küre (2048 × 1024 doku: okyanuslar, kıtalar, buzullar,
#                           bulut girdapları) ve "ay_dunya_atmosfer" kameraya çevrilecek ince mavi halka
#   uzay_bilgi.json         düz bölge, pist (ışıklar, işaretler), zeminler (boyut, ufuk açıları, nesneler), kayalar (saçma
#                           önerisi), Dünya (önerilen yön, uzaklık, ölçek), gökyüzü, eşyaların ölçüleri ve notları,
#                           önerilen yerleşim (üs kümesi pistin −X yanında, 58–100 m), iz yolları, üçgen sayıları
#   ../gokyuzu/uzay_yildizlar.png   eşdikdörtgen yıldız alanı (4096 × 2048, sRGB): ≈ 48 000 yıldız (güç yasası
#                           parlaklık, renk sıcaklığı, kutuplara doğru yatayda uzayan, kürede yuvarlak), silik, düğümlü,
#                           toz şeritli Samanyolu (ekvatora 62° eğik)
#
# Eksenler: Blender'da +Z yukarı; glTF'e +Y yukarı aktarılır; oyunda (Godot) Blender (x, y, z) → (x, z, −y) olur.
# Roket fiziği (core/nnsim-physics/src/rocket.rs, RocketParams::lander) gövde ekseninde z'yi burun yönü alır ve
# Blender ekseniyle aynıdır; oyun (core/nnsim-godot/src/spaceport.rs) modelin yerel x'ini gövdenin yan ekseni (fizik
# x), yerel y'sini gövde ekseni (fizik z) yapar, yerel z = x × y (fizik −y). Roketin orijini ağırlık merkezidir: dört
# ayak tabanı (±1,697, −2,10, ±1,697) (eksenden 2,4 m, 2,1 m aşağıda) modelin en alt noktalarıdır; motorun yalpa
# noktası (0, −0,9, 0); çan çıkışı y = −1,5 (fizikteki belly_drop). Bacaklar dışında hiçbir parça y = −1,5'in altına
# ve eksene 1,9 m'den yakın inmez. Üs eşyalarının orijini ayak izinin ortası, zeminde; zeminin ve pistin orijini dünya
# orijini (pistin merkezi).
#
# Her model tek nesnede birleştirilir (zemin, kaya ve Dünya dosyaları adlı nesnelerden oluşur); yüzeyler malzeme
# adlarıyla ayrılır, oyun bunları adla bulur:
#   roket   "govde" (beyaz boya, panel dokusu; oyun renklendirebilir), "serit" (vurgu kuşağı ve tutamaklar; oyun her
#           rokete ayrı renk verir), "folyo" (altın MLI), "folyo_gumus" (gümüş MLI), "metal", "koyu" (ısı kalkanı,
#           yazı, koyu yapı), "uyari" (sarı–siyah tehlike şeridi), "nozul" (çan ve RCS memeleri), "cam" (mercekler),
#           "led" (ışıyan durum ışıkları; oyun rengini değiştirir), "alev" (alev dosyası), "iz" (iz dosyası)
#   pist    "pist" (doku), "isik" (kenar ışıkları, ışıyan), "metal", "koyu"
#   eşyalar "boya", "kumas" (MMOD kapitone örtü), "metal", "koyu", "cam" (alfa BLEND, iki yüzlü), "isik" (ışıyan),
#           "isik_kirmizi" (kule tepesi), "isik_mor" (sera yetiştirme ışıkları), "folyo_gumus", "uyari", "hucre" (güneş
#           hücreleri), "lastik", "turuncu" (vurgu), "bitki"
#   zemin   "ay_regolit" / "mars_toprak" (doku × köşe rengi), "iz" (izler), "krater" (krater çıkartmaları); kaya
#           "kaya"; Dünya "dunya", "atmosfer"
#
# Çalıştırma (ikinci–dördüncü argüman isteğe bağlı: Eevee önizlemeleri, 1600 × 900; "-" verilirse atlanır):
#   nice -n 10 /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
#       --python tools/blender/uzay_varliklari.py -- shell/assets/modeller \
#       reports/ekran/roket_onizleme.png reports/ekran/ay_onizleme.png reports/ekran/mars_onizleme.png
#   Ek bayraklar: --sadece=roket|us|ay|mars|gok (yalnızca o grup üretilir; uzay_bilgi.json yalnızca tam üretimde
#   yazılır), --onizleme (hiçbir şey üretmez, önizlemeleri klasördeki dosyalardan çizer), --gokyuzu=<klasör> (yıldız
#   dokusunun klasörü; verilmezse modeller klasörünün yanındaki gokyuzu/), --gecici=<klasör> (önizleme ara
#   görüntüleri), --katalog=<png> ve --denetim=<png> (yakın plan denetim sayfaları: üs eşyaları ve Dünya; roketin
#   ayrıntıları ve kayalar), --ucgen_dokum (parça başına üçgen dökümü), --dogrula (hiçbir şey üretmez: glb dosyalarını
#   temiz oturumda yeniden içe aktarır; üçgen sayılarını, sınır kutularını, malzemeleri bilgi dosyalarıyla
#   karşılaştırır; roketin ayak noktalarını, karın çizgisini, çan çıkışını, alevi, yalpa boyunca çanın gövdeye
#   girmediğini, zeminin düz bölgesini, çıkartmaların yüksekliğini, pistin üst yüzünü, eşyaların orijinlerini, kayaların
#   gömülme oranını, toplam boyutu ve yıldız dokusunu denetler), --rapor=<json> (doğrulama sonucunu da yazar)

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
ONIZLEME_ROKET = ARGS[1] if len(ARGS) > 1 and ARGS[1] != "-" else None
ONIZLEME_AY = ARGS[2] if len(ARGS) > 2 and ARGS[2] != "-" else None
ONIZLEME_MARS = ARGS[3] if len(ARGS) > 3 and ARGS[3] != "-" else None
SADECE = BAYRAK.get("sadece")
DOGRULA = "dogrula" in BAYRAK
YALNIZ_ONIZLEME = "onizleme" in BAYRAK
GOKYUZU = BAYRAK.get("gokyuzu") or os.path.join(os.path.dirname(os.path.abspath(OUT)), "gokyuzu")
GECICI = BAYRAK.get("gecici") or (tempfile.mkdtemp(prefix="nnsim_uzay_")   # önizleme ara görüntüleri
                                  if (ONIZLEME_ROKET or ONIZLEME_AY or ONIZLEME_MARS) and not DOGRULA else None)
os.makedirs(OUT, exist_ok=True)

UCGEN = {}      # dosya → üçgen sayısı
SINIR = {}      # dosya → Godot koordinatında sınır kutusu
MALZ = {}       # dosya → malzeme adları
BOYUT = {}      # dosya → bayt
NESNE = {}      # çok nesneli dosyalar: dosya → [{ad, ucgen, sinir_kutusu}]
BILGI = {}      # ölçüler (önizleme ve bilgi dosyaları için)
DOKUM = {}      # --ucgen_dokum: model → parça → üçgen
SINIR_UCGEN = {"roket_lod1.glb": 1200, "roket_alev.glb": 600, "roket_bacak_izi.glb": 50}
ROKET_UCGEN_SINIRI = 40000      # izlenen roket: gövde + motor
ESYA_UCGEN_SINIRI = 10000       # her üs eşyası
TOPLAM_BOYUT_SINIRI = 30 * 1024 * 1024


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


def godot(v):
    """Blender (x, y, z yukarı) → Godot (x, y yukarı, z = −y)"""
    return [round(v[0], 4) + 0.0, round(v[2], 4) + 0.0, round(-v[1], 4) + 0.0]


def godot_yon(v):
    v = Vector(v).normalized()
    return [round(v[0], 5) + 0.0, round(v[2], 5) + 0.0, round(-v[1], 5) + 0.0]


def g2b(p):
    """Godot (x, y, z) → Blender (x, −z, y)"""
    return Vector((p[0], -p[2], p[1]))


def kutupsal(r, aci_d, z=0.0):
    a = math.radians(aci_d)
    return Vector((r * math.cos(a), r * math.sin(a), z))


# ------------------------------------------------------------------ malzemeler ve dokular
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def mat(name, color, rough=0.5, metal=0.0, coat=0.0, emit=None, strength=0.0, two_sided=False, alpha=None):
    """alpha: sayı verilirse yarı saydam (glTF alphaMode BLEND, temel renk alfası). Renkler doğrusal"""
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
    img.pixels.foreach_set(np.ascontiguousarray(np.clip(rgba, 0.0, 1.0), dtype=np.float32).ravel())
    img.pack()
    return img


def tex(m, img, socket, strength=1.0, alpha=None, emit_strength=None):
    """Görüntüyü malzemeye bağlar. alpha="MASK": Math(Round) üzerinden (glTF alphaMode MASK, eşik 0,5);
    alpha="BLEND": doğrudan Alpha'ya (glTF alphaMode BLEND). emit_strength: renk dokusu ışımaya da bağlanır"""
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
    if emit_strength is not None:
        nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emit_strength
    if alpha == "MASK":
        r = nt.nodes.new("ShaderNodeMath")
        r.operation = "ROUND"
        nt.links.new(t.outputs["Alpha"], r.inputs[0])
        nt.links.new(r.outputs[0], b.inputs["Alpha"])
        m.surface_render_method = "DITHERED"
    elif alpha == "BLEND":
        nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
        m.surface_render_method = "BLENDED"
    return t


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


def gurultu(n, olcek, tohum, oktav=4, m=None, kazanc=0.5):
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
        out += (a * (1 - fy)[:, None] + b * fy[:, None]) * kazanc ** o
        top += kazanc ** o
    return out / top


def voronoi(n, k, tohum, m=None):
    """Döşenebilir titreşimli ızgara Voronoi'si: k × k hücre. Döndürür: en yakın hücrenin sırası (n × m), F1, F2
    (piksel cinsinden uzaklıklar)"""
    m = n if m is None else m
    rng = np.random.default_rng(tohum)
    jit = rng.random((k, k, 2)).astype(np.float32)
    yy, xx = np.meshgrid((np.arange(n) + 0.5) / n * k, (np.arange(m) + 0.5) / m * k, indexing="ij")
    cy, cx = np.floor(yy).astype(int), np.floor(xx).astype(int)
    f1 = np.full((n, m), 1e9, np.float32)
    f2 = np.full((n, m), 1e9, np.float32)
    idx = np.zeros((n, m), np.int32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            gy, gx = cy + dy, cx + dx
            j = jit[gy % k, gx % k]
            py, px = gy + j[..., 0], gx + j[..., 1]
            d = np.sqrt((py - yy) ** 2 * (n / k) ** 2 + (px - xx) ** 2 * (m / k) ** 2)
            hid = (gy % k) * k + (gx % k)
            yeni = d < f1
            f2 = np.where(yeni, f1, np.minimum(f2, d))
            idx = np.where(yeni, hid, idx)
            f1 = np.where(yeni, d, f1)
    return idx, f1, f2


def bulanik(a, r=1, eksen=(0, 1)):
    """Döşenir kutu bulanıklığı (r piksel)"""
    out = a.copy()
    for ax in eksen:
        acc = np.zeros_like(out)
        for k in range(-r, r + 1):
            acc += np.roll(out, k, axis=ax)
        out = acc / (2 * r + 1)
    return out


def srgb2lin(c):
    c = np.asarray(c, np.float32)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin(*c):
    """sRGB renk → doğrusal (malzeme varsayılanları için)"""
    return tuple(float(x) for x in srgb2lin(c))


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


def uv_sabit(u, v):
    """Bütün köşelere aynı UV (dokunun temiz bir bölgesi: düz boya)"""
    def f(b, uvl):
        for fa in b.faces:
            for lp in fa.loops:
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
        M: parça → model dönüşümü; smooth: shade(); uv: None (parçanın kendi UV'si), metre başına tekrar (kutu
        izdüşümü, parçanın kendi eksenlerinde) ya da işlev(b, uv_katmanı)"""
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
        if "ucgen_dokum" in BAYRAK:
            import inspect
            fr = inspect.stack()[1]
            k = "%s:%d" % (fr.function, fr.lineno)
            DOKUM.setdefault(self.name, {})
            DOKUM[self.name][k] = DOKUM[self.name].get(k, 0) + sum(len(f.verts) - 2 for f in b.faces)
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


def lathe(prof, seg, closed=False, phase=0.0, bant=None, uv=None, a0=0.0, a1=None):
    """(r, z) profilini Z ekseni çevresinde döndürür; r = 0 noktaları kutup olur. Profil alttan dışa,
    yukarı ve içe doğru gider (yüzler dışa bakar); closed=True: kapalı kesit (halka). bant: profil
    aralıklarının malzeme sırası; uv: işlev(r, z, açı kesri 0–1) → (u, v). a0, a1 (radyan) verilirse yalnızca
    o yay döndürülür (açık şerit)"""
    b = new_bm()
    uvl = b.loops.layers.uv.active
    acik = a1 is not None
    nv = seg + 1 if acik else seg
    rings = []
    for r, z in prof:
        if r < 1e-9:
            rings.append([b.verts.new((0.0, 0.0, z))])
        else:
            rings.append([b.verts.new((r * math.cos(phase + (a0 + (a1 - a0) * i / seg if acik else 2 * math.pi * i / seg)),
                                       r * math.sin(phase + (a0 + (a1 - a0) * i / seg if acik else 2 * math.pi * i / seg)),
                                       z)) for i in range(nv)])
    n = len(rings)
    for kk, (k0, k1) in enumerate([(k, k + 1) for k in range(n - 1)] + ([(n - 1, 0)] if closed else [])):
        A, B = rings[k0], rings[k1]
        if len(A) == 1 and len(B) == 1:
            continue
        for i in range(seg):
            j = (i + 1) % nv
            if len(A) == 1:
                f = b.faces.new((A[0], B[j], B[i]))
                idx = [(k0, i + 0.5), (k1, i + 1), (k1, i)]
            elif len(B) == 1:
                f = b.faces.new((A[i], A[j], B[0]))
                idx = [(k0, i), (k0, i + 1), (k1, i + 0.5)]
            else:
                f = b.faces.new((A[i], A[j], B[j], B[i]))
                idx = [(k0, i), (k0, i + 1), (k1, i + 1), (k1, i)]
            if bant is not None:
                f.material_index = bant[min(kk, len(bant) - 1)]
            if uv is not None:
                for lp, (k, a) in zip(f.loops, idx):
                    lp[uvl].uv = uv(prof[k][0], prof[k][1], a / seg)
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


def eksene(p0, p1):
    """Yerel +Z'yi p0 → p1 yönüne çeviren ve p0'a taşıyan dönüşüm"""
    d = Vector(p1) - Vector(p0)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return Tr(*p0) @ q.to_matrix().to_4x4()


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
    """Kırık çizginin iç köşelerini r yarıçaplı yaylarla yuvarlar (borular, tutamaklar)"""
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


def yazi_bm(metin, boy, cozunurluk=2, kalin=0.0):
    """Blender'ın gömülü yazı tipiyle düz (kalınlıksız) yazı ağı: XY düzleminde, ortası orijinde,
    +Z'ye bakar; büyük harflerin boyu 'boy' olacak biçimde ölçeklenir"""
    cu = bpy.data.curves.new("yazi", "FONT")
    cu.body = metin
    cu.size = 1.0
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
    ys = [v.co.y for v in b.verts]
    xs = [v.co.x for v in b.verts]
    h = max(ys) - min(ys)
    cy, cx = (max(ys) + min(ys)) / 2, (max(xs) + min(xs)) / 2
    for v in b.verts:
        v.co = ((v.co.x - cx) * boy / h, (v.co.y - cy) * boy / h, 0.0)
    b.normal_update()
    for f in b.faces:
        if f.normal.z < 0:
            f.normal_flip()
    return b


def silindire(b, R, th0, zc, dis=0.0):
    """Düz parçayı (x: çevre boyunca metre, y: yukarı, z: dışarı) R yarıçaplı dikey silindirin yüzüne sarar:
    açı = th0 + x / R (radyan), yükseklik zc + y, yarıçap R + dis + z. Yerel +Z dışa bakar, yazı dışarıdan okunur"""
    for v in b.verts:
        x, y, z = v.co
        th = th0 + x / R
        rr = R + dis + z
        v.co = (rr * math.cos(th), rr * math.sin(th), zc + y)
    return b


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def sinir_v(vs):
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return {"min": godot((lo.x, hi.y, lo.z)), "max": godot((hi.x, lo.y, hi.z))}


def sinir(o):
    return sinir_v([o.matrix_world @ v.co for v in o.data.vertices])


EXPORT_OPTS = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())


def export(objs, filename, tangents=False, jpeg=False, renk=False, sinir_ucgen=None):
    """objs: nesne ya da nesne listesi (çok nesneli dosya: kayalar, Dünya). jpeg: renk ve normal dokuları JPEG
    (alfalılar PNG kalır); renk: etkin köşe rengi COLOR_0 olarak yazılır"""
    objs = objs if isinstance(objs, (list, tuple)) else [objs]
    for x in bpy.context.scene.objects:
        x.select_set(x in objs)
    bpy.context.view_layer.objects.active = objs[0]
    path = os.path.join(OUT, filename)
    opts = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                export_texcoords=True, export_normals=True, export_tangents=tangents, export_animations=False,
                export_image_format="JPEG" if jpeg else "AUTO", export_jpeg_quality=88, export_image_quality=88,
                export_vertex_color="ACTIVE" if renk else "NONE", export_all_vertex_colors=False)
    bpy.ops.export_scene.gltf(**{k: v for k, v in opts.items() if k in EXPORT_OPTS or k == "filepath"})
    n = sum(tris(o) for o in objs)
    UCGEN[filename] = n
    SINIR[filename] = sinir_v([o.matrix_world @ v.co for o in objs for v in o.data.vertices])
    MALZ[filename] = list(dict.fromkeys(m.name for o in objs for m in o.data.materials))
    BOYUT[filename] = os.path.getsize(path)
    if len(objs) > 1:
        NESNE[filename] = [{"ad": o.name, "ucgen": tris(o), "konum_dosyada": godot(o.location),
                            "sinir_kutusu": sinir_v([v.co for v in o.data.vertices])} for o in objs]
    print("DIŞA AKTARILDI %-26s %6d üçgen %8.0f KB  %s" % (filename, n, BOYUT[filename] / 1024,
                                                         ",".join(MALZ[filename])))
    sn = sinir_ucgen or SINIR_UCGEN.get(filename, ESYA_UCGEN_SINIRI if filename.startswith("us_") else 10 ** 9)
    if n > sn:
        raise SystemExit("ÜÇGEN SINIRI AŞILDI: %s %d > %d" % (filename, n, sn))


# ================================================================== ROKET DOKULARI
def panel_dizisi(n=1024):
    """Üst modülün boya dokusu: karo dört tekrarla çevreyi (iki panel), 1,36 m'yi (iki sıra) kaplar. Panel aralıkları
    (oluk), perçin sıraları, bir bakım kapağı, bir etiket; çok hafif boya ve kir değişimi. Döndürür: renk, normal.
    Temiz bölge (düz boya): UV (0,25, 0,25) çevresi"""
    yy, xx = np.meshgrid((np.arange(n) + 0.5) / n, (np.arange(n) + 0.5) / n, indexing="ij")
    h = np.zeros((n, n), np.float32)
    koyu = np.zeros((n, n), np.float32)

    def oluk(d, gen):
        """d: oluk eksenine piksel uzaklığı"""
        return np.clip(1.0 - (d / gen) ** 2, 0.0, 1.0)

    for c in (0.0, 0.5, 1.0):
        du = np.abs(xx - c) * n
        dv = np.abs(yy - c) * n
        h -= np.maximum(oluk(du, 2.2), oluk(dv, 3.2))
    koyu = np.maximum(koyu, -h)
    # perçinler: aralıkların iki yanında, ≈ 5 cm arayla
    ri = np.zeros((n, n), np.float32)
    for c in (0.0, 0.5, 1.0):
        for s in (-1, 1):
            # dikey aralık boyunca (u = c ± 7 px), v'de 38 px arayla
            cx = c + s * 7.0 / n
            d = np.sqrt(((xx - cx) * n) ** 2 + (((yy * n) % 38.0) - 19.0) ** 2)
            ri = np.maximum(ri, np.clip(1.0 - d / 2.4, 0.0, 1.0))
            cy = c + s * 10.0 / n
            d = np.sqrt(((yy - cy) * n) ** 2 + (((xx * n) % 23.0) - 11.5) ** 2)
            ri = np.maximum(ri, np.clip(1.0 - d / 2.0, 0.0, 1.0))
    h += 0.55 * ri
    # bakım kapağı (sağ üst panel) ve dört vida; etiket (sağ alt panel)
    kx0, kx1, ky0, ky1 = 0.62, 0.86, 0.60, 0.74
    dx = np.maximum(np.maximum(kx0 - xx, xx - kx1), 0.0) * n
    dy = np.maximum(np.maximum(ky0 - yy, yy - ky1), 0.0) * n
    ic = (xx > kx0) & (xx < kx1) & (yy > ky0) & (yy < ky1)
    kenar = np.minimum(np.minimum(np.abs(xx - kx0), np.abs(xx - kx1)) * n, np.minimum(np.abs(yy - ky0), np.abs(yy - ky1)) * n)
    kapak = np.where(ic | ((dx < 1.5) & (dy < 1.5)), oluk(np.where(ic, kenar, np.maximum(dx, dy)), 1.6), 0.0)
    h -= 0.8 * kapak
    koyu = np.maximum(koyu, 0.8 * kapak)
    for vx, vy in ((kx0 + 0.012, ky0 + 0.02), (kx1 - 0.012, ky0 + 0.02), (kx0 + 0.012, ky1 - 0.02), (kx1 - 0.012, ky1 - 0.02)):
        d = np.sqrt(((xx - vx) * n) ** 2 + ((yy - vy) * n) ** 2)
        h += 0.4 * np.clip(1.0 - d / 3.0, 0.0, 1.0)
        koyu = np.maximum(koyu, 0.25 * np.clip(1.0 - np.abs(d - 2.0), 0.0, 1.0))
    etiket = (xx > 0.60) & (xx < 0.74) & (yy > 0.16) & (yy < 0.22)
    # boya: çok hafif bulut ve aşağı doğru kir izi (her sıranın altında)
    bulut = gurultu(n, 6, 11, 4) - 0.5
    iz = gurultu(n, 32, 12, 2, kazanc=0.6)
    sira_alt = np.clip(1.0 - ((yy * 2.0) % 1.0) / 0.18, 0.0, 1.0)
    L = 0.88 + 0.035 * bulut - 0.03 * sira_alt * iz - 0.30 * koyu
    L = np.where(etiket, 0.74, L)
    renk = np.stack([L * 0.985, L * 0.99, L * 1.0], axis=-1).astype(np.float32)
    return renk, normal_dizisi(h * 1.2, 1.0)


def folyo_dizisi(n=512):
    """Buruşuk MLI folyo: iki ölçekte rastgele eğik yüzeyler (Voronoi hücreleri) ve kırışık gölgeleri. Döndürür:
    normal (RGB), parlaklık çarpanı (n × n)"""
    rng = np.random.default_rng(31)
    nx = np.zeros((n, n), np.float32)
    ny = np.zeros((n, n), np.float32)
    golge = np.zeros((n, n), np.float32)
    for k, egim, ag in ((6, 0.12, 0.8), (16, 0.05, 0.45)):
        idx, f1, f2 = voronoi(n, k, int(rng.integers(1 << 30)))
        t = rng.normal(0.0, egim, (k * k, 2)).astype(np.float32)
        nx += t[idx, 0]
        ny += t[idx, 1]
        golge = np.maximum(golge, ag * np.clip(1.0 - (f2 - f1) / 2.5, 0.0, 1.0))
    L = np.sqrt(nx * nx + ny * ny + 1.0)
    nrm = np.stack([nx / L * 0.5 + 0.5, ny / L * 0.5 + 0.5, 1.0 / L * 0.5 + 0.5], axis=-1).astype(np.float32)
    parlak = (0.95 + 0.05 * gurultu(n, 8, 32, 3) - 0.07 * golge).astype(np.float32)
    return nrm, parlak


def uyari_dizisi(w=256, h=64):
    """Sarı–siyah 45° tehlike şeridi; u yönünde döşenir (karo 0,32 × 0,08 m), hafif aşınma"""
    yy, xx = np.meshgrid(np.arange(h) + 0.5, np.arange(w) + 0.5, indexing="ij")
    faz = ((xx + yy) / 64.0) % 1.0
    sari = (faz < 0.5).astype(np.float32)
    asinma = gurultu(h, 4, 41, 4, m=w)
    c1 = np.array([0.93, 0.72, 0.06], np.float32)
    c0 = np.array([0.05, 0.05, 0.05], np.float32)
    renk = sari[..., None] * c1 + (1.0 - sari[..., None]) * c0
    renk = renk * (0.86 + 0.14 * asinma[..., None])
    return renk.astype(np.float32)


def nozul_dizisi(w=64, h=512):
    """Motor çanı: v = 0 tepede (oda, bakır-tunç), boğazda ısı renkleri (saman → mor → mavi), çan boyunca koyu
    metal ve ince dikey izler. Satır 0 alt kenar (v = 0) olduğundan dizi v'ye göre kurulur"""
    v = (np.arange(h) + 0.5) / h
    duraklar = [(0.00, (0.55, 0.36, 0.24)), (0.22, (0.62, 0.40, 0.26)), (0.30, (0.72, 0.56, 0.30)),
                (0.36, (0.50, 0.30, 0.42)), (0.42, (0.26, 0.30, 0.52)), (0.50, (0.17, 0.19, 0.25)),
                (0.66, (0.12, 0.12, 0.13)), (1.00, (0.10, 0.10, 0.105))]
    vs = [d[0] for d in duraklar]
    renk = np.stack([np.interp(v, vs, [d[1][k] for d in duraklar]) for k in range(3)], axis=-1)
    renk = np.repeat(renk[:, None, :], w, axis=1).astype(np.float32)
    iz = gurultu(h, 2, 51, 3, m=w)
    cizgi = gurultu(h, 1, 52, 1, m=w * 4)[:, ::4]
    renk *= (0.90 + 0.10 * iz[..., None]) * (0.94 + 0.06 * cizgi[..., None])
    return renk.astype(np.float32)


def alev_dizisi(w=96, h=256):
    """Alev atlası (RGBA): u'da üç bölge: 0–1/3 çekirdek (parlak mavi-beyaz), 1/3–2/3 orta kabuk, 2/3–1 dış kabuk
    (soluk mavi); v = 0 çan çıkışında, v = 1 kabuğun ucunda; alfa uca doğru söner. İç içe üç yarı saydam kabuk
    üst üste binince ortası yoğun, kenarı yumuşak bir hacim izlenimi verir"""
    v = (np.arange(h) + 0.5) / h
    out = np.zeros((h, w, 4), np.float32)
    bolge = [
        ([0.0, 0.3, 0.7, 1.0], [(0.97, 0.98, 1.00), (0.80, 0.88, 1.00), (0.55, 0.70, 1.00), (0.45, 0.60, 1.00)],
         [0.0, 0.06, 0.45, 0.8, 1.0], [0.85, 0.95, 0.75, 0.25, 0.0]),
        ([0.0, 0.5, 1.0], [(0.70, 0.82, 1.00), (0.48, 0.62, 1.00), (0.40, 0.52, 0.95)],
         [0.0, 0.08, 0.55, 1.0], [0.30, 0.34, 0.16, 0.0]),
        ([0.0, 0.5, 1.0], [(0.50, 0.62, 1.00), (0.40, 0.50, 0.95), (0.36, 0.42, 0.90)],
         [0.0, 0.10, 0.55, 1.0], [0.05, 0.07, 0.03, 0.0]),
    ]
    for k, (vr, renk, va, alfa) in enumerate(bolge):
        c = np.stack([np.interp(v, vr, [r[j] for r in renk]) for j in range(3)] + [np.interp(v, va, alfa)], axis=-1)
        out[:, k * w // 3:(k + 1) * w // 3] = c[:, None, :]
    return out


def iz_dizisi(n=1024, boy=6.0):
    """Roketin bıraktığı iz (RGBA, boy × boy m): ortada motorun yaktığı ışınsal yanık, dört ayak tabanının çukuru
    (ayaklar (±1,697, ±1,697)); renk koyu, alfa yoğunluk"""
    yy, xx = np.meshgrid((np.arange(n) + 0.5) / n * boy - boy / 2, (np.arange(n) + 0.5) / n * boy - boy / 2,
                         indexing="ij")
    r = np.sqrt(xx * xx + yy * yy)
    th = np.arctan2(yy, xx)
    rng = np.random.default_rng(61)
    isin = np.zeros_like(r)
    for k in range(5):
        f = int(rng.integers(9, 31))
        isin += np.cos(th * f + rng.random() * 6.28) * (0.5 ** k)
    yanik = np.clip(1.0 - r / (1.25 + 0.30 * isin), 0.0, 1.0) ** 0.8
    yanik *= 0.55 + 0.45 * gurultu(n, 12, 62, 4)
    a = 0.75 * yanik
    for sx in (-1, 1):
        for sy in (-1, 1):
            d = np.sqrt((xx - sx * AYAK_S) ** 2 + (yy - sy * AYAK_S) ** 2)
            cukur = np.clip(1.0 - d / 0.30, 0.0, 1.0) ** 0.3
            kenar = np.exp(-((d - 0.32) / 0.04) ** 2)
            a = np.maximum(a, 0.55 * cukur + 0.35 * kenar)
    a = np.clip(a * np.clip((boy / 2 - np.maximum(np.abs(xx), np.abs(yy))) / 0.2, 0.0, 1.0), 0.0, 1.0)
    renk = np.zeros((n, n, 4), np.float32)
    renk[..., 0] = 0.05
    renk[..., 1] = 0.045
    renk[..., 2] = 0.04
    renk[..., 3] = a
    return renk


# ================================================================== ROKET
# Fizik (core/nnsim-physics/src/rocket.rs, RocketParams::lander) burada Blender ekseninde (z burun yönü, orijin
# ağırlık merkezi). Ayaklar 45°'lik köşegenlerde; tanklar ve RCS dörtlüleri ±X, ±Y'de (Godot ±X, ∓Z)
R_UST = 1.40                        # üst modülün yarıçapı (fizikte radius)
Z_MOTOR = -0.90                     # motor yuvası düzlemi (alt güvertenin alt yüzü); yalpa noktası burada
YALPA = (0.0, 0.0, Z_MOTOR)
NOZUL_BOY, NOZUL_R = 0.60, 0.45     # yalpa noktasından çan çıkışına; çıkış yarıçapı (iç 0,442, dış dudak 0,452)
KARIN_Z = Z_MOTOR - NOZUL_BOY       # −1,50: fizikte belly_drop
AYAK_R, AYAK_Z = 2.40, -2.10        # ayak tabanının eksene uzaklığı ve ağırlık merkezinin altındaki derinliği
AYAK_S = AYAK_R / math.sqrt(2.0)    # 1,697
YALPA_MAKS = 0.14                   # rad (gimbal_max ≈ 8°)
MOTOR_KOLU = 1.6                    # fizikte engine_offset (itkinin tork kolu)
BACAK_ACILARI = (45.0, 135.0, 225.0, 315.0)
YON_ACILARI = (0.0, 90.0, 180.0, 270.0)
TANK = dict(r=0.50, rc=0.80, z=-0.02)
KOLON = dict(r0=1.00, r1=1.24, w=0.26, z0=-0.84, z1=0.80)
ALT_G = dict(z0=-0.90, z1=-0.84, r=1.22, delik=0.50)
ORTA_G = dict(z0=0.80, z1=0.90, r=1.36)
UST = dict(z0=0.90, z_omuz=2.62, z_tepe=2.95, r_tepe=1.10)
SERIT = (1.02, 1.22)                # vurgu kuşağı (altında ve üstünde 2 cm'lik koyu çizgi)
PANEL_V0, PANEL_SIRA = 1.26, 0.68   # panel sıraları: 1,26 – 1,94 – 2,62
RCS = dict(z=2.30, r0=1.385, r1=1.60, w=0.13, h=0.13, meme_boy=0.065, meme_r=0.032)
LED = dict(z=2.47, w=0.18, h=0.045)
BACAK = dict(A=(1.32, 0.62), F=(2.40, -1.95), s_kol=0.58, dis_r=0.068, piston_r=0.045, yard_r=0.032,
             B=(1.17, 0.255, -0.78))
TABAN_R = 0.30                      # ayak tabanı yarıçapı (alt yüzü z = −2,10)
SENSOR = dict(x0=0.62, x1=1.08, x_alt=1.00, y=0.24, z1=-0.90, z0=-1.10)
KAPAK = dict(w=0.33, h=0.28, zc=1.60)
YAZI_Z, YAZI_BOY = 1.60, 0.20
TEMIZ = (0.25, 0.25)                # panel dokusunun düz boyalı noktası


def roket_malzemeleri(hi=True):
    m = dict(
        govde=mat("govde", lin(0.93, 0.93, 0.94), rough=0.42, coat=0.15),
        serit=mat("serit", lin(0.05, 0.42, 0.85), rough=0.38, coat=0.2),
        folyo=mat("folyo", lin(0.96, 0.70, 0.30), rough=0.40, metal=0.85),
        folyo_gumus=mat("folyo_gumus", lin(0.86, 0.87, 0.89), rough=0.42, metal=0.75),
        metal=mat("metal", lin(0.70, 0.71, 0.73), rough=0.30, metal=1.0),
        koyu=mat("koyu", lin(0.07, 0.07, 0.075), rough=0.55),
        uyari=mat("uyari", lin(0.93, 0.72, 0.06), rough=0.5),
        nozul=mat("nozul", lin(0.20, 0.20, 0.22), rough=0.38, metal=0.9),
        cam=mat("cam", lin(0.02, 0.025, 0.04), rough=0.05, coat=1.0),
        led=mat("led", lin(0.75, 1.0, 0.85), rough=0.4, emit=lin(0.35, 1.0, 0.55), strength=5.0),
    )
    if hi:
        if m["govde"].node_tree.nodes.get("Image Texture") is None:
            tex(m["govde"], image("govde_renk", PANEL[0]), "Base Color")
            tex(m["govde"], image("govde_normal", PANEL[1], True), "Normal", 1.0)
        if m["folyo"].node_tree.nodes.get("Image Texture") is None:
            nimg = image("folyo_normal", FOLYO[0], True)
            # doku sRGB yazılır: parlaklık çarpanı sRGB renge uygulanır
            ga = (np.array([0.96, 0.70, 0.30], np.float32)[None, None, :] * FOLYO[1][..., None])
            sa = (np.array([0.88, 0.89, 0.91], np.float32)[None, None, :] * FOLYO[1][..., None])
            tex(m["folyo"], image("folyo_renk", ga), "Base Color")
            tex(m["folyo"], nimg, "Normal", 1.0)
            tex(m["folyo_gumus"], image("folyo_gumus_renk", sa), "Base Color")
            tex(m["folyo_gumus"], nimg, "Normal", 1.0)
        if m["uyari"].node_tree.nodes.get("Image Texture") is None:
            tex(m["uyari"], image("uyari_renk", UYARI), "Base Color")
        if m["nozul"].node_tree.nodes.get("Image Texture") is None:
            tex(m["nozul"], image("nozul_renk", NOZUL_DOKU), "Base Color")
    return m


def uv_govde(r, z, a):
    """Üst modülün silindirik UV'si: çevrede 4 karo (8 panel, aralıklar 22,5° + k·45°), yükseklikte 1,36 m'de bir
    karo (2 sıra); omuzda yay uzunluğu"""
    u = (a + 1.0 / 16.0) * 4.0
    if z <= UST["z_omuz"] + 1e-6:
        v = (z - PANEL_V0) / (2 * PANEL_SIRA)
    else:
        t = math.atan2((z - UST["z_omuz"]) / 0.33, max(r - UST["r_tepe"], 1e-6) / 0.30)
        v = (UST["z_omuz"] - PANEL_V0) / (2 * PANEL_SIRA) + t * 0.315 / (2 * PANEL_SIRA)
    return (u, v)


def omuz_noktasi(t):
    """Omuz eğrisi (t: 0 silindir, 90° tepe): (r, z) ve dış normal (r, z)"""
    a = math.radians(t)
    r = UST["r_tepe"] + 0.30 * math.cos(a)
    z = UST["z_omuz"] + 0.33 * math.sin(a)
    n = Vector((math.cos(a) / 0.30, math.sin(a) / 0.33)).normalized()
    return r, z, n


def yama(x0, x1, y0, y1, nx=8, ny=1):
    """Düz ızgara yama (XY, +Z'ye bakar): silindire() ile yüzeye sarılacak parçalar için"""
    b = new_bm()
    V = [[b.verts.new((x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, 0.0)) for i in range(nx + 1)]
         for j in range(ny + 1)]
    for j in range(ny):
        for i in range(nx):
            b.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]))
    return b


def uv_duz(su, sv, ou=0.0, ov=0.0):
    """Düz parçanın XY'sinden UV (sarmadan önce çağrılır)"""
    def f(b, uvl):
        for fa in b.faces:
            for lp in fa.loops:
                lp[uvl].uv = (ou + lp.vert.co.x * su, ov + lp.vert.co.y * sv)
    return f


def sarili(md, b, m, R, th_d, zc, dis, uv=None, smooth=40):
    """Düz parçayı (UV'si önce verilir) silindire sarıp modele ekler"""
    uvl = b.loops.layers.uv.active
    if callable(uv):
        b.normal_update()
        uv(b, uvl)
    silindire(b, R, math.radians(th_d), zc, dis)
    md.add(b, m, None, smooth)


def ust_modul(md, M, hi):
    """Üst modül: silindir, kuşak, omuz ve tepe güvertesi (tek döndürme yüzeyi)"""
    seg = 96 if hi else 12
    GOV, SER, KOY, MET = 0, 1, 2, 3
    prof, bant = [], []

    def ekle(r, z, b=None):
        prof.append((r, z))
        if b is not None:
            bant.append(b)

    ekle(1.30, UST["z0"], GOV)
    ekle(1.385, UST["z0"] + 0.005, GOV)
    ekle(R_UST, UST["z0"] + 0.025, GOV)
    if hi:
        ekle(R_UST, SERIT[0] - 0.02, KOY)
        ekle(R_UST, SERIT[0], SER)
        ekle(R_UST, SERIT[1], KOY)
        ekle(R_UST, SERIT[1] + 0.02, GOV)
        ekle(R_UST, PANEL_V0 + PANEL_SIRA, GOV)
    else:
        ekle(R_UST, SERIT[0], SER)
        ekle(R_UST, SERIT[1], GOV)
    n_omuz = 10 if hi else 3
    for k in range(n_omuz + 1):
        r, z, _ = omuz_noktasi(90.0 * k / n_omuz)
        ekle(r, z, GOV)
    b = lathe(prof, seg, bant=bant[:-1], uv=uv_govde if hi else None)
    if not hi:
        uv_sabit(*TEMIZ)(b, b.loops.layers.uv.active)
    md.add(b, [M["govde"], M["serit"], M["koyu"], M["metal"]], None, 35)
    # tepe güvertesi: düz beyaz boya (panel dokusunun temiz noktası)
    zt = UST["z_tepe"]
    md.add(lathe([(UST["r_tepe"], zt), (0.55, zt), (0.0, zt)], seg // 2 if hi else 6), M["govde"], None, 30,
           uv_sabit(*TEMIZ))


def orta_guverte(md, M, hi):
    seg = 96 if hi else 12
    G = ORTA_G
    prof = [(0.0, G["z0"]), (G["r"] - 0.03, G["z0"]), (G["r"], G["z0"] + 0.01), (G["r"], G["z1"] - 0.01),
            (G["r"] - 0.01, G["z1"])]
    nu = round(2 * math.pi * G["r"] / 0.32)

    def uv(r, z, a):
        return (a * nu, (z - G["z0"] - 0.01) / (G["z1"] - G["z0"] - 0.02))
    md.add(lathe(prof, seg, bant=[1, 1, 0, 1], uv=uv if hi else None), [M["uyari"] if hi else M["koyu"], M["metal"]],
           None, 30, None if hi else uv_sabit(0.5, 0.5))


def alt_bolum(md, M, hi):
    """İtki bölümü: alt güverte, motor yuvası, kolonlar, tanklar, borular"""
    seg = 64 if hi else 8
    G = ALT_G
    # alt güverte: altı (içte koyu ısı kalkanı, dışta gümüş MLI), kenar, üstü, delik duvarı
    KOY, FG, MET = 0, 1, 2
    if hi:
        prof = [(G["delik"], G["z0"]), (0.76, G["z0"]), (G["r"] - 0.02, G["z0"]), (G["r"], G["z0"] + 0.01),
                (G["r"], G["z1"] - 0.01), (G["r"] - 0.02, G["z1"]), (G["delik"], G["z1"])]
        bant = [KOY, FG, MET, MET, MET, MET, KOY]
    else:
        prof = [(G["delik"], G["z0"]), (G["r"], G["z0"]), (G["r"], G["z1"]), (G["delik"], G["z1"])]
        bant = [FG, MET, MET, KOY]
    md.add(lathe(prof, seg, closed=True, bant=bant),
           [M["koyu"], M["folyo_gumus"], M["metal"]], None, 30, 1.5 if hi else uv_sabit(0.5, 0.5))
    # motor yuvası (içi koyu): tavan z = −0,46, duvar alt güvertenin deliğine iner
    md.add(lathe([(0.0, -0.46), (0.36, -0.46), (G["delik"], G["z0"])], seg // 2), M["koyu"], None, 30,
           uv_sabit(0.5, 0.5))
    if hi:
        # yalpa çatalı: tavandan yalpa noktasına inen iki kol, pim yatakları ±X'te
        for s in (1, -1):
            md.add(rbox((0.05, 0.10, 0.46), 0.008, 1), M["metal"], Tr(s * 0.275, 0.0, -0.69), 30)
            md.add(boru((s * 0.25, 0.0, Z_MOTOR), (s * 0.30, 0.0, Z_MOTOR), 0.042, seg=16), M["metal"], None, 30)
    # kolonlar (bacak hizasında, gümüş MLI; dış yüzlerinin altında tehlike şeridi) ve bacak yatakları
    K = KOLON
    for aci in BACAK_ACILARI:
        R = Rz(aci)
        if hi:
            md.add(rbox((K["r1"] - K["r0"], 2 * K["w"], K["z1"] - K["z0"]), 0.012, 1), M["folyo_gumus"],
                   R @ Tr((K["r0"] + K["r1"]) / 2, 0.0, (K["z0"] + K["z1"]) / 2), 30, 1.6)
            b = yama(-K["w"] + 0.02, K["w"] - 0.02, 0.0, 0.14, 4, 1)
            uv_duz(1.0 / 0.32, 1.0 / 0.14, 0.0, 0.0)(b, b.loops.layers.uv.active)
            md.add(b, M["uyari"], R @ Tr(K["r1"] + 0.002, 0.0, K["z0"] + 0.012) @ Rz(90) @ Rx(90), None)
        else:
            md.add(kutu(K["r0"], K["r1"], -K["w"], K["w"], K["z0"], K["z1"]), M["folyo_gumus"], R, None,
                   uv_sabit(0.5, 0.5))
    # tanklar: altın MLI küreler, kuşak halkası, taşıyıcılar, besleme ve basınç boruları
    T = TANK
    for aci in YON_ACILARI:
        u = kutupsal(1.0, aci)
        t = kutupsal(1.0, aci + 90.0)
        c = u * T["rc"] + Vector((0, 0, T["z"]))
        if hi:
            b = kure(T["r"], 32, 16)
            for v in b.verts:   # MLI battaniyesi tam küre değil: hafif dalga
                d = Vector(v.co).normalized()
                v.co = v.co * (1.0 + 0.012 * math.sin(7 * d.x + 3 * d.z + aci) * math.sin(5 * d.y - 4 * d.z))
            md.add(b, M["folyo"], Tr(*c), 50, 2.2)
            md.add(lathe([(T["r"] - 0.004, -0.03), (T["r"] + 0.012, -0.028), (T["r"] + 0.012, 0.028),
                          (T["r"] - 0.004, 0.03)], 32, closed=True), M["metal"], Tr(*c), 30, uv_sabit(0.5, 0.5))
            for s in (1, -1):
                kol = Rz(aci + s * 45.0)
                p_k = kol @ Vector((1.10, -s * K["w"], T["z"]))
                p_t = c + t * s * (T["r"] + 0.010)
                md.add(boru(p_t, p_k, 0.022, seg=10), M["metal"], None, 30, uv_sabit(0.5, 0.5))
            yol = yuvarla_yol([c + Vector((0, 0, -T["r"] + 0.01)), u * T["rc"] + Vector((0, 0, -0.64)),
                               u * 0.66 + Vector((0, 0, -0.70)), u * 0.43 + Vector((0, 0, -0.70))], 0.06, 4)
            md.add(sweep(yol, circle(0.032, 8)), M["metal"], None, 40, uv_sabit(0.5, 0.5))
            md.add(boru(c + Vector((0, 0, T["r"] - 0.01)), Vector((c.x, c.y, ORTA_G["z0"])), 0.020, seg=10),
                   M["metal"], None, 30, uv_sabit(0.5, 0.5))
            md.add(rbox((0.10, 0.08, 0.07), 0.01, 1), M["koyu"], Tr(c.x, c.y, ORTA_G["z0"] - 0.035), 30)
            # tank bölmesinin önünde üstte ve altta yatay çubuklar (kolondan kolona)
            for zz in (-0.62, 0.62):
                p1 = Rz(aci - 45.0) @ Vector((1.20, K["w"], zz))
                p2 = Rz(aci + 45.0) @ Vector((1.20, -K["w"], zz))
                md.add(boru(p1, p2, 0.022, seg=10), M["metal"], None, 30, uv_sabit(0.5, 0.5))
        else:
            md.add(kure(T["r"], 6, 4), M["folyo"], Tr(*c), 50, uv_sabit(0.5, 0.5))


def bacak(md, M, aci, hi):
    """İniş bacağı (aci: azimut, derece): amortisörlü ana dikme, iki yardımcı dikme, yataklar, ayak tabanı"""
    u = kutupsal(1.0, aci)
    t = kutupsal(1.0, aci + 90.0)
    z = Vector((0, 0, 1))
    A = u * BACAK["A"][0] + z * BACAK["A"][1]
    F = u * BACAK["F"][0] + z * BACAK["F"][1]
    D = F - A
    L = D.length
    d = D / L
    K = A + D * BACAK["s_kol"]
    temiz = uv_sabit(*TEMIZ)
    s16 = 16 if hi else 5
    if hi:
        # üst yatak: kolonun dış yüzünde iki kulak ve pim (eksen t)
        for s in (1, -1):
            md.add(rbox((0.13, 0.022, 0.20), 0.006, 1), M["metal"],
                   Matrix.Translation(u * 1.30 + t * s * 0.072 + z * BACAK["A"][1]) @ Rz(aci), 30)
        md.add(boru(A - t * 0.095, A + t * 0.095, 0.026, seg=12), M["metal"], None, 30, temiz)
        md.add(boru(A - t * 0.05, A + t * 0.05, 0.055, seg=16), M["govde"], None, 30, temiz)
        # dış silindir (beyaz), bilezik (koyu), körük, krom piston
        md.add(lathe([(0.0, 0.0), (0.050, 0.0), (BACAK["dis_r"], 0.05), (BACAK["dis_r"], BACAK["s_kol"] * L - 0.03),
                      (BACAK["dis_r"] + 0.012, BACAK["s_kol"] * L - 0.025),
                      (BACAK["dis_r"] + 0.012, BACAK["s_kol"] * L + 0.035), (0.055, BACAK["s_kol"] * L + 0.04),
                      (0.0, BACAK["s_kol"] * L + 0.04)], s16, bant=[0, 0, 0, 1, 1, 1, 1]),
               [M["govde"], M["koyu"]], eksene(A, F), 40, temiz)
        prof = []
        z0 = BACAK["s_kol"] * L + 0.04
        for k in range(7):
            prof.append((0.050 if k % 2 == 0 else 0.058, z0 + 0.022 * k))
        md.add(lathe(prof, 14), M["koyu"], eksene(A, F), 60, temiz)
        md.add(lathe([(BACAK["piston_r"], z0 + 0.13), (BACAK["piston_r"], L - 0.05), (0.0, L - 0.05)], s16),
               M["metal"], eksene(A, F), 40, temiz)
        md.add(kure(0.056, 12, 6), M["metal"], Tr(*F), 40, temiz)
        # yardımcı dikmeler: kolonun alt yanlarından bileziğe
        for s in (1, -1):
            B = u * BACAK["B"][0] + t * s * BACAK["B"][1] + z * BACAK["B"][2]
            md.add(rbox((0.07, 0.03, 0.09), 0.006, 1), M["metal"], Matrix.Translation(B - u * 0.02) @ Rz(aci), 30)
            md.add(boru(B, K, BACAK["yard_r"], seg=10, kapak=False), M["metal"], None, 30, temiz)
            md.add(boru(B, B + (K - B).normalized() * 0.10, BACAK["yard_r"] + 0.008, seg=12), M["koyu"], None, 30,
                   temiz)
            md.add(boru(K + (B - K).normalized() * 0.11, K + (B - K).normalized() * 0.06, BACAK["yard_r"] + 0.008,
                        seg=12), M["koyu"], None, 30, temiz)
        # ayak tabanı: düz alt yüz z = −2,10 (fizikteki ayak noktası), yuvarlak kenar, altın folyolu üst koni
        az = AYAK_Z
        prof = [(0.0, az), (TABAN_R - 0.045, az), (TABAN_R - 0.015, az + 0.007), (TABAN_R - 0.002, az + 0.025),
                (TABAN_R, az + 0.045), (TABAN_R - 0.012, az + 0.060), (0.21, az + 0.088), (0.12, az + 0.108),
                (0.080, az + 0.112), (0.078, az + 0.135), (0.0, az + 0.140)]
        md.add(lathe(prof, 28, bant=[0, 0, 0, 0, 0, 1, 1, 0, 0, 0]), [M["metal"], M["folyo"]],
               Matrix.Translation(Vector((F.x, F.y, 0.0))), 40, uv_sabit(0.5, 0.5))
    else:
        md.add(boru(A, A + D * BACAK["s_kol"], BACAK["dis_r"], seg=4, kapak=False), M["govde"], None, None, temiz)
        md.add(boru(A + D * BACAK["s_kol"], F, BACAK["piston_r"], seg=4, kapak=False), M["metal"], None, None, temiz)
        for s in (1, -1):
            B = u * BACAK["B"][0] + t * s * BACAK["B"][1] + z * BACAK["B"][2]
            md.add(boru(B, K, BACAK["yard_r"] + 0.005, seg=3, kapak=False), M["metal"], None, None, temiz)
        az = AYAK_Z
        md.add(lathe([(0.0, az), (TABAN_R, az), (TABAN_R, az + 0.05), (0.10, az + 0.11), (0.0, az + 0.13)], 8),
               M["metal"], Matrix.Translation(Vector((F.x, F.y, 0.0))), 40, uv_sabit(0.5, 0.5))


def rcs_dortlusu(md, M, aci, hi, kayit=None):
    """RCS dörtlüsü (aci: azimut): gövdeye oturan kutu, dört meme (yukarı, aşağı, iki yana)"""
    R = Rz(aci)
    c = RCS
    rm = (c["r0"] + c["r1"]) / 2
    if hi:
        # zemin: tehlike şeritli plaka (silindirin yüzünde)
        b = yama(-0.20, 0.20, -0.20, 0.20, 10, 1)
        uv_duz(1.0 / 0.32, 1.0 / 0.08)(b, b.loops.layers.uv.active)
        silindire(b, R_UST, math.radians(aci), c["z"], 0.0015)
        md.add(b, M["uyari"], None, 40)
        md.add(rbox((c["r1"] - c["r0"], 2 * c["w"], 2 * c["h"]), 0.022, 2), M["govde"],
               R @ Tr(rm, 0.0, c["z"]), 35, uv_sabit(*TEMIZ))
        md.add(rbox((0.004, 2 * c["w"] - 0.05, 2 * c["h"] - 0.05), 0.002, 1), M["koyu"],
               R @ Tr(c["r1"] + 0.001, 0.0, c["z"]), 30, uv_sabit(0.5, 0.5))
    else:
        md.add(kutu(c["r0"], c["r1"], -c["w"], c["w"], c["z"] - c["h"], c["z"] + c["h"]), M["govde"], R, None,
               uv_sabit(*TEMIZ))
    # memeler: yerel +Z yönünde çan
    yonler = [("yukari", Vector((0, 0, 1)), Vector((rm, 0.0, c["z"] + c["h"]))),
              ("asagi", Vector((0, 0, -1)), Vector((rm, 0.0, c["z"] - c["h"]))),
              ("sol", Vector((0, 1, 0)), Vector((rm, c["w"], c["z"]))),
              ("sag", Vector((0, -1, 0)), Vector((rm, -c["w"], c["z"])))]
    L, re = c["meme_boy"], c["meme_r"]
    if hi:
        prof = [(0.020, -0.004), (0.020, 0.012), (0.012, 0.018), (re * 0.62, L * 0.55),
                (re, L), (re - 0.004, L), (re * 0.55, L * 0.55), (0.0, 0.03)]
    for ad, yon, taban in yonler:
        T = R @ eksene(taban, taban + yon)
        if hi:
            md.add(lathe(prof, 12, bant=[1, 0, 0, 0, 0, 0, 0]), [M["nozul"], M["metal"]], T, 40,
                   lambda b, uvl: [setattr(lp[uvl], "uv", (0.5, 0.55 + 0.4 * max(0.0, lp.vert.co.z) / L))
                                   for f in b.faces for lp in f.loops])
        if kayit is not None:
            kayit.append({"dortlu": aci, "meme": ad, "cikis": R @ (taban + yon * L), "yon": (R.to_3x3() @ yon)})


def ust_ayrintilar(md, M):
    """Üst modülün yüzündeki ayrıntılar (yalnızca izlenen roket): kapak, tutamaklar, radyatör, yazılar, LED'ler,
    seyir kameraları, tepedeki donanım"""
    temiz = uv_sabit(*TEMIZ)
    Rr = R_UST
    # +X: yük kapağı (çerçeve, levha, menteşeler, kol) ve iki tutamak
    k = KAPAK
    yol = [(x, y, 0.0) for x, y in rrect(-k["w"], k["w"], -k["h"], k["h"], 0.05, 3)]
    b = sweep(yol, [(0.0, 0.006), (0.0, -0.006), (0.007, -0.006), (0.007, 0.006)], closed=True)
    sarili(md, b, M["metal"], Rr, 0.0, k["zc"], 0.0005, temiz, 30)
    sarili(md, yama(-k["w"] + 0.01, k["w"] - 0.01, -k["h"] + 0.01, k["h"] - 0.01, 12, 1), M["govde"], Rr, 0.0,
           k["zc"], 0.0025, temiz, 30)
    for yy in (-0.17, 0.17):
        b = boru((-k["w"] - 0.035, yy - 0.05, 0.012), (-k["w"] - 0.035, yy + 0.05, 0.012), 0.012, seg=10)
        sarili(md, b, M["metal"], Rr, 0.0, k["zc"], 0.0, temiz, 40)
    b = sweep([(k["w"] - 0.07, -0.06, 0.004), (k["w"] - 0.07, -0.06, 0.03), (k["w"] - 0.07, 0.06, 0.03),
               (k["w"] - 0.07, 0.06, 0.004)], circle(0.008, 8))
    sarili(md, b, M["koyu"], Rr, 0.0, k["zc"], 0.0, temiz, 40)
    for s in (1, -1):
        x = s * (k["w"] + 0.15)
        yol = yuvarla_yol([(x, -0.24, 0.0), (x, -0.24, 0.05), (x, 0.24, 0.05), (x, 0.24, 0.0)], 0.03, 3)
        sarili(md, sweep(yol, circle(0.011, 8)), M["serit"], Rr, 0.0, k["zc"], 0.0, temiz, 40)
    # −X: radyatör (açık gri levha, yatay kanatçıklar)
    sarili(md, yama(-0.36, 0.36, -0.28, 0.28, 14, 1), M["metal"], Rr, 180.0, k["zc"], 0.004, temiz, 30)
    for j in range(12):
        y = -0.25 + 0.5 * j / 11
        b = sweep([(-0.34 + 0.68 * i / 12, y, 0.0) for i in range(13)],
                  [(0.0, 0.004), (0.0, -0.004), (0.012, -0.004), (0.012, 0.004)])
        sarili(md, b, M["govde"], Rr, 180.0, k["zc"], 0.004, temiz, 30)
    yol = [(x, y, 0.0) for x, y in rrect(-0.37, 0.37, -0.29, 0.29, 0.02, 2)]
    sarili(md, sweep(yol, [(0.0, 0.008), (0.0, -0.008), (0.009, -0.008), (0.009, 0.008)], closed=True),
           M["koyu"], Rr, 180.0, k["zc"], 0.0005, temiz, 30)
    # ±Y: "NN-SIM" yazısı (koyu, 2 mm kabarık)
    for aci in (90.0, 270.0):
        b = yazi_bm("NN-SIM", YAZI_BOY, 3)
        # yazıyı çevre boyunca sıkça bölmek için kenarları ince parçalara ayır (sarınca yüzeyde kalsın)
        bmesh.ops.subdivide_edges(b, edges=[e for e in b.edges if e.calc_length() > 0.03], cuts=2, use_grid_fill=False)
        bmesh.ops.triangulate(b, faces=b.faces)
        sarili(md, b, M["koyu"], Rr, aci, YAZI_Z, 0.003, temiz, None)
    # LED şeritleri (bacakların üstünde) ve seyir kameraları
    for aci in BACAK_ACILARI:
        sarili(md, rbox((LED["w"] + 0.05, LED["h"] + 0.035, 0.008), 0.004, 1), M["koyu"], Rr, aci, LED["z"], 0.002,
               temiz, 30)
        sarili(md, rbox((LED["w"], LED["h"], 0.008), 0.003, 1), M["led"], Rr, aci, LED["z"], 0.005, temiz, 30)
        T = Rz(aci) @ Tr(Rr + 0.035, 0.0, 2.585)
        md.add(rbox((0.075, 0.10, 0.08), 0.012, 2), M["govde"], T, 35, temiz)
        Tl = T @ Tr(0.035, 0.0, -0.005) @ Ry(90 + 30)
        md.add(lathe([(0.026, -0.01), (0.026, 0.012), (0.020, 0.016), (0.0, 0.016)], 16), M["koyu"], Tl, 40, temiz)
        md.add(lathe([(0.016, 0.016), (0.010, 0.019), (0.0, 0.020)], 16), M["cam"], Tl, 40, temiz)
    # tepe: yük halkası, tepe ışığı, yönlü anten, çok yönlü antenler, yıldız izleyiciler
    zt = UST["z_tepe"]
    md.add(lathe([(0.50, zt), (0.58, zt), (0.58, zt + 0.08), (0.565, zt + 0.095), (0.515, zt + 0.095),
                  (0.50, zt + 0.08)], 48, closed=True), M["metal"], None, 35, temiz)
    for j in range(12):
        a = 30.0 * j
        md.add(lathe([(0.0, zt + 0.095), (0.012, zt + 0.095), (0.012, zt + 0.105), (0.0, zt + 0.107)], 8), M["koyu"],
               Rz(a) @ Tr(0.54, 0.0, 0.0), 40, temiz)
    md.add(lathe([(0.0, zt), (0.075, zt), (0.075, zt + 0.03), (0.055, zt + 0.032)], 24), M["koyu"], None, 30, temiz)
    md.add(lathe([(0.055, zt + 0.032), (0.052, zt + 0.055), (0.038, zt + 0.075), (0.0, zt + 0.085)], 24), M["led"],
           None, 50, temiz)
    hx, hy = -0.66, 0.40
    md.add(boru((hx, hy, zt), (hx, hy, zt + 0.16), 0.032, seg=14), M["metal"], None, 30, temiz)
    md.add(rbox((0.09, 0.09, 0.07), 0.01, 1), M["koyu"], Tr(hx, hy, zt + 0.19), 30, temiz)
    Tc = Tr(hx, hy, zt + 0.22) @ Rz(150) @ Ry(38)
    cprof = [(0.0, -0.012), (0.20, 0.045), (0.225, 0.060), (0.228, 0.068), (0.205, 0.066), (0.0, 0.0)]
    md.add(lathe(cprof, 40, closed=False), M["govde"], Tc @ Tr(0, 0, 0.03), 50, temiz)
    for j in range(3):
        a = math.radians(120 * j + 30)
        p = Vector((0.21 * math.cos(a), 0.21 * math.sin(a), 0.093))
        md.add(boru(p, Vector((0, 0, 0.205)), 0.005, seg=6), M["metal"], Tc, 30, temiz)
    md.add(lathe([(0.0, 0.18), (0.025, 0.18), (0.022, 0.215), (0.0, 0.22)], 12), M["koyu"], Tc, 40, temiz)
    for ox, oy in ((0.72, -0.40), (-0.30, -0.80)):
        md.add(lathe([(0.0, zt), (0.045, zt), (0.045, zt + 0.02), (0.016, zt + 0.025), (0.016, zt + 0.21),
                      (0.024, zt + 0.22), (0.0, zt + 0.235)], 12), M["koyu"], Tr(ox, oy, 0.0), 40, temiz)
    for (ox, oy), a in (((0.66, 0.50), 35.0), ((0.36, 0.78), 60.0)):
        T = Tr(ox, oy, zt + 0.045) @ Rz(a) @ Ry(28)
        md.add(rbox((0.10, 0.09, 0.09), 0.01, 1), M["koyu"], T, 30, temiz)
        md.add(lathe([(0.03, 0.045), (0.05, 0.11), (0.046, 0.11), (0.026, 0.05)], 16), M["koyu"], T, 40, temiz)
        md.add(lathe([(0.0, 0.05), (0.027, 0.05), (0.0, 0.052)], 16), M["cam"], T, 40, temiz)


def sensor_bolmesi(md, M, hi):
    """Alt güvertenin altında +X'te aşağı bakan sensör bölmesi: iki kamera, üç radar anteni, LIDAR"""
    S = SENSOR
    temiz = uv_sabit(*TEMIZ)
    cizgi = [(S["x0"], S["z1"]), (S["x1"], S["z1"]), (S["x_alt"], S["z0"]), (S["x0"] + 0.03, S["z0"])]
    b = prism([(x, z) for x, z in cizgi], -S["y"], S["y"])
    md.add(b, M["govde"], Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1))), 30, temiz)
    if not hi:
        return
    zb = S["z0"]
    # eğik dış yüzde tehlike şeridi
    eg = math.atan2(S["x1"] - S["x_alt"], S["z1"] - S["z0"])
    b = yama(-S["y"] + 0.03, S["y"] - 0.03, -0.035, 0.035, 4, 1)
    uv_duz(1.0 / 0.32, 1.0 / 0.07, 0.0, 0.5)(b, b.loops.layers.uv.active)
    xm, zm = (S["x1"] + S["x_alt"]) / 2, (S["z1"] + S["z0"]) / 2
    md.add(b, M["uyari"], Tr(xm + 0.003, 0.0, zm) @ Ry(90 + math.degrees(eg)) @ Rz(90), None)
    for yy in (-0.13, 0.13):
        T = Tr(0.74, yy, zb) @ Rx(180) @ Ry(15)
        md.add(lathe([(0.0, -0.005), (0.042, -0.005), (0.042, 0.020), (0.034, 0.026), (0.0, 0.026)], 20), M["koyu"],
               T, 40, temiz)
        md.add(lathe([(0.026, 0.026), (0.016, 0.031), (0.0, 0.033)], 20), M["cam"], T, 40, temiz)
    for j, (xx, yy) in enumerate(((0.93, 0.0), (0.83, -0.12), (0.83, 0.12))):
        T = Tr(xx, yy, zb - 0.004) @ Rz(math.degrees(math.atan2(yy, xx - 0.86))) @ Ry(18.0 if j == 0 else 14.0)
        md.add(rbox((0.10, 0.10, 0.014), 0.004, 1), M["metal"], T, 30, temiz)
        md.add(rbox((0.085, 0.085, 0.006), 0.002, 1), M["koyu"], T @ Tr(0, 0, -0.008), 30, temiz)
    md.add(lathe([(0.0, 0.0), (0.05, 0.0), (0.05, -0.02), (0.046, -0.022)], 20), M["koyu"], Tr(0.68, 0.0, zb), 30,
           temiz)
    md.add(lathe([(0.046, -0.022), (0.046, -0.045), (0.0, -0.047)], 20), M["cam"], Tr(0.68, 0.0, zb), 30, temiz)


def make_roket_govde():
    """İzlenen roketin gövdesi (motor çanı yok); orijin ağırlık merkezi"""
    M = roket_malzemeleri(True)
    md = Model("roket_govde_lod0")
    ust_modul(md, M, True)
    orta_guverte(md, M, True)
    alt_bolum(md, M, True)
    sensor_bolmesi(md, M, True)
    for aci in BACAK_ACILARI:
        bacak(md, M, aci, True)
    kayit = []
    for aci in YON_ACILARI:
        rcs_dortlusu(md, M, aci, True, kayit)
    BILGI["rcs"] = kayit
    ust_ayrintilar(md, M)
    return md.finish()


def nozul_profili():
    """Motorun kapalı döndürme profili (yalpa noktası orijinde): iç yüzde enjektör yüzü → oda → boğaz → çan →
    çıkış dudağı (z = −0,60), dış yüzde çanın dış yüzü, sertleştirme halkaları, oda dış duvarı, enjektör kubbesi.
    Döndürür: (profil, bantlar) (0 nozul, 1 metal)"""
    ic = [(0.0, 0.28), (0.15, 0.28), (0.15, 0.03)]
    ic += bezier((0.15, 0.03), (0.15, -0.035), (0.088, -0.055), (0.074, -0.095), 4)[1:]
    can = bezier((0.072, -0.10), (0.172, -0.2375), (0.407, -0.403), (NOZUL_R - 0.008, -NOZUL_BOY), 13)
    ic += can
    dis = [(NOZUL_R + 0.002, -NOZUL_BOY), (NOZUL_R + 0.012, -NOZUL_BOY + 0.002), (NOZUL_R + 0.014, -NOZUL_BOY + 0.015),
           (NOZUL_R + 0.010, -NOZUL_BOY + 0.026), (NOZUL_R - 0.001, -NOZUL_BOY + 0.029)]
    # çanın dış yüzü: iç eğrinin kalınlık kadar dışı (yukarı doğru); iki şapka halkası
    cz = np.array([p[1] for p in can][::-1])
    cr = np.array([p[0] for p in can][::-1])

    def r_ic(z):
        return float(np.interp(z, cz, cr))

    zs = sorted(set([round(p[1], 4) for p in can if p[1] > -NOZUL_BOY + 0.045] +
                    [zh + d for zh in (-0.30, -0.45) for d in (-0.016, -0.010, 0.010, 0.016)]))
    for z in zs:
        k = (z + 0.10) / (-NOZUL_BOY + 0.10)
        t = 0.006 + 0.022 * (1.0 - k) ** 2
        bump = 0.008 if any(abs(z - zh) <= 0.0105 for zh in (-0.30, -0.45)) else 0.0
        dis.append((r_ic(z) + t + bump, z))
    dis += [(0.105, -0.06), (0.150, -0.02), (0.165, 0.02), (0.165, 0.28), (0.155, 0.31), (0.12, 0.35), (0.07, 0.375),
            (0.0, 0.385)]
    prof = ic + dis
    bant = [0] * (len(prof) - 1)
    for k in range(len(prof) - 1):
        if prof[k][1] >= 0.30 and prof[k + 1][1] >= 0.30 and k > len(ic):
            bant[k] = 1
    return prof, bant


def make_motor():
    """Motor: orijin yalpa noktası; çan −Z'ye (Godot −Y) sarkar, çıkış düzlemi z = −0,60"""
    M = roket_malzemeleri(True)
    md = Model("roket_motor_lod0")
    prof, bant = nozul_profili()

    def uv(r, z, a):
        return (a * 3.0, (0.385 - z) / 0.985)
    md.add(lathe(prof, 44, bant=bant, uv=uv), [M["nozul"], M["metal"]], None, 32)
    # yalpa bileziği ve pimleri (±X), enjektör kubbesinde iki yakıt girişi (körüklü)
    temiz = uv_sabit(0.5, 0.5)
    md.add(lathe([(0.168, -0.035), (0.205, -0.035), (0.212, -0.02), (0.212, 0.02), (0.205, 0.035), (0.168, 0.035)],
                 40, closed=True), M["metal"], None, 30, temiz)
    for s in (1, -1):
        md.add(boru((s * 0.205, 0, 0), (s * 0.252, 0, 0), 0.028, seg=16), M["metal"], None, 30, temiz)
    for s in (1, -1):
        yol = yuvarla_yol([(s * 0.06, s * 0.05, 0.36), (s * 0.10, s * 0.08, 0.39), (s * 0.12, s * 0.10, 0.44)], 0.03, 3)
        md.add(sweep(yol, circle(0.024, 10)), M["metal"], None, 40, temiz)
        for k in range(3):
            p = Vector(yol[-1]) + Vector((0, 0, -0.012 - 0.012 * k))
            md.add(boru(p, p + Vector((0, 0, 0.006)), 0.030, seg=10), M["metal"], None, 30, temiz)
    # boğazın altında, çanın dışında yakıt soğutma halkası (manifold)
    md.add(lathe([(0.10, -0.115), (0.135, -0.12), (0.142, -0.105), (0.128, -0.09), (0.10, -0.09)], 32, closed=True),
           M["metal"], None, 30, temiz)
    return md.finish()


def make_roket_lod1():
    """Kalabalık roketi: motor çanı yerinde (yalpa 0); orijin ağırlık merkezi; ≤ 1 200 üçgen"""
    M = roket_malzemeleri(False)
    md = Model("roket_lod1")
    ust_modul(md, M, False)
    orta_guverte(md, M, False)
    alt_bolum(md, M, False)
    sensor_bolmesi(md, M, False)
    for aci in BACAK_ACILARI:
        bacak(md, M, aci, False)
    for aci in YON_ACILARI:
        rcs_dortlusu(md, M, aci, False)
        sarili(md, yama(-LED["w"] / 2, LED["w"] / 2, -LED["h"] / 2, LED["h"] / 2, 1, 1), M["led"], R_UST, aci + 45.0,
               LED["z"], 0.004, uv_sabit(0.5, 0.5), None)
    # motor: çan (iç ve dış yüz), oda
    zc = Z_MOTOR
    prof = [(0.0, zc - 0.05), (0.07, zc - 0.10), (0.26, zc - 0.33), (NOZUL_R - 0.01, zc - NOZUL_BOY),
            (NOZUL_R + 0.005, zc - NOZUL_BOY), (0.30, zc - 0.36), (0.09, zc - 0.10), (0.16, zc + 0.0),
            (0.16, zc + 0.28), (0.0, zc + 0.30)]
    md.add(lathe(prof, 8, uv=lambda r, z, a: (0.5, min(0.98, max(0.02, (zc + 0.385 - z) / 0.985)))), M["nozul"],
           None, 35)
    # tepe ışığı ve çanak
    zt = UST["z_tepe"]
    md.add(lathe([(0.06, zt), (0.06, zt + 0.06), (0.0, zt + 0.08)], 4), M["led"], None, None, uv_sabit(0.5, 0.5))
    md.add(lathe([(0.0, -0.01), (0.22, 0.06), (0.0, 0.0)], 6), M["govde"], Tr(-0.66, 0.40, zt + 0.25) @ Rz(150) @ Ry(38),
           None, uv_sabit(*TEMIZ))
    md.add(boru((-0.66, 0.40, zt), (-0.66, 0.40, zt + 0.24), 0.03, seg=3, kapak=False), M["metal"], None, None,
           uv_sabit(0.5, 0.5))
    return md.finish()


def make_alev():
    """Alev: orijin çan çıkışının ortası, −Z'ye (Godot −Y) 1,0 m; iç içe üç kabuk tek malzemede ("alev"), UV atlası.
    Çizim sırası dıştan içe (aynı yüzeyde: içteki kabuk dıştakinin üstüne çizilir)"""
    m = mat("alev", (0.5, 0.7, 1.0), rough=1.0, emit=(0.5, 0.7, 1.0), strength=1.0, two_sided=True, alpha=1.0)
    if m.node_tree.nodes.get("Image Texture") is None:
        tex(m, image("alev_doku", ALEV_DOKU), "Base Color", alpha="BLEND", emit_strength=6.0)
    md = Model("roket_alev")
    seg = 16
    kabuklar = [
        (5 / 6, 1.00, [(NOZUL_R - 0.012, 0.0), (0.47, -0.15), (0.50, -0.40), (0.50, -0.65), (0.42, -0.86), (0.30, -1.0)]),
        (1 / 2, 0.92, [(0.40, 0.0), (0.41, -0.15), (0.39, -0.40), (0.31, -0.65), (0.17, -0.86), (0.0, -0.92)]),
        (1 / 6, 0.78, [(0.30, 0.0), (0.28, -0.12), (0.22, -0.34), (0.13, -0.56), (0.05, -0.72), (0.0, -0.78)]),
    ]
    for uu, boy, prof in kabuklar:
        md.add(lathe(prof[::-1], seg, uv=lambda r, z, a, uu=uu, boy=boy: (uu, min(0.995, max(0.005, -z / boy)))),
               m, None, 60)
    return md.finish()


def make_iz():
    """İz çıkartması: 6 × 6 m, orijin iz merkezinde (motorun altı), y = +0,002; ayak izleri (±1,697, ±1,697)"""
    m = mat("iz", (0.05, 0.045, 0.04), rough=0.95, alpha=1.0)
    if m.node_tree.nodes.get("Image Texture") is None:
        tex(m, image("iz_doku", IZ_DOKU), "Base Color", alpha="BLEND")
    md = Model("roket_bacak_izi")
    b = yama(-3.0, 3.0, -3.0, 3.0, 1, 1)
    uv_duz(1.0 / 6.0, 1.0 / 6.0, 0.5, 0.5)(b, b.loops.layers.uv.active)
    md.add(b, m, Tr(0, 0, 0.002), None)
    return md.finish()


def roket_uret():
    for fname, builder in (("roket_govde_lod0.glb", make_roket_govde), ("roket_motor_lod0.glb", make_motor),
                           ("roket_lod1.glb", make_roket_lod1), ("roket_alev.glb", make_alev),
                           ("roket_bacak_izi.glb", make_iz)):
        reset()
        export(builder(), fname)
        if "ucgen_dokum" in BAYRAK:
            ad = fname[:-4]
            for k, v in sorted(DOKUM.get(ad, {}).items(), key=lambda kv: -kv[1]):
                print("  DÖKÜM %-24s %-28s %6d" % (ad, k, v))
    hero = UCGEN["roket_govde_lod0.glb"] + UCGEN["roket_motor_lod0.glb"]
    print("İZLENEN ROKET: %d üçgen (gövde %d + motor %d)" % (hero, UCGEN["roket_govde_lod0.glb"],
                                                           UCGEN["roket_motor_lod0.glb"]))
    if hero > ROKET_UCGEN_SINIRI:
        raise SystemExit("İZLENEN ROKET ÜÇGEN SINIRI AŞILDI: %d" % hero)
    roket_bilgi_yaz()


# ================================================================== GÜRÜLTÜ (sınırsız düzlemde ve kürede)
def _karma(*ix, tohum=0):
    """Tamsayı ızgara noktalarından 0–1 sözde rastgele değer (numpy int64, taşma sarar)"""
    h = np.full(np.shape(ix[0]), (tohum * 2654435761 + 97531) & 0xFFFFFFFF, np.int64)
    for k, a in zip((374761393, 668265263, 2246822519), ix):
        h = (h ^ ((a.astype(np.int64) * k) & 0xFFFFFFFF)) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float64) / float(0xFFFFFF)


def deger2(x, y, tohum=0):
    """Düzlemde değer gürültüsü (0–1); x, y numpy dizileri (ızgara birimi)"""
    x0, y0 = np.floor(x), np.floor(y)
    fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    x0, y0 = x0.astype(np.int64), y0.astype(np.int64)
    a = _karma(x0, y0, tohum=tohum) * (1 - fx) + _karma(x0 + 1, y0, tohum=tohum) * fx
    b = _karma(x0, y0 + 1, tohum=tohum) * (1 - fx) + _karma(x0 + 1, y0 + 1, tohum=tohum) * fx
    return a * (1 - fy) + b * fy


def fbm2(x, y, tohum=0, oktav=5, kazanc=0.5, sirt=False):
    """Kesirli Brown hareketi (−1…1 civarı); sirt=True: sırt gürültüsü (0–1, keskin tepeler)"""
    top, amp, s = 0.0, 1.0, 0.0
    for o in range(oktav):
        n = deger2(x * 2 ** o + 17.3 * o, y * 2 ** o - 9.1 * o, tohum + 31 * o)
        n = (1.0 - np.abs(2 * n - 1)) ** 2 if sirt else 2 * n - 1
        top += amp * n
        s += amp
        amp *= kazanc
    return top / s


def deger3(x, y, z, tohum=0):
    x0, y0, z0 = np.floor(x), np.floor(y), np.floor(z)
    fx, fy, fz = x - x0, y - y0, z - z0
    fx, fy, fz = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy), fz * fz * (3 - 2 * fz)
    x0, y0, z0 = x0.astype(np.int64), y0.astype(np.int64), z0.astype(np.int64)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (fx if dx else 1 - fx) * (fy if dy else 1 - fy) * (fz if dz else 1 - fz)
                out = out + w * _karma(x0 + dx, y0 + dy, z0 + dz, tohum=tohum)
    return out


def fbm3(x, y, z, tohum=0, oktav=5, kazanc=0.5):
    top, amp, s = 0.0, 1.0, 0.0
    for o in range(oktav):
        f = 2 ** o
        top = top + amp * (2 * deger3(x * f + 3.1 * o, y * f - 7.7 * o, z * f + 1.3 * o, tohum + 13 * o) - 1)
        s += amp
        amp *= kazanc
    return top / s


def yumusak(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ================================================================== ÜS DOKULARI
def pist_dizisi(n=2048, boy=20.0):
    """İniş pisti (boy × boy m, merkez ortada): sinterlenmiş regolit altıgen karolar (düz kenarlar arası 0,9 m),
    derzler, karo başına ton, yüzey gürültüsü, ortada eski inişlerin yanığı; boyalı halkalar (beyaz dış halka
    r 9,15–9,55, sarı hedef halkası r 4,6–5,0), orta işaret (r 1,0–1,15 halka ve dört kol), aşınma. Döndürür:
    renk, normal"""
    yy, xx = np.meshgrid((np.arange(n) + 0.5) / n * boy - boy / 2, (np.arange(n) + 0.5) / n * boy - boy / 2,
                         indexing="ij")
    # altıgen ızgara (eksenel koordinatlar), düz kenarlar arası a
    a = 0.90
    q = (2.0 / 3.0 * xx) / (a / math.sqrt(3.0))
    r_ = (-1.0 / 3.0 * xx + math.sqrt(3.0) / 3.0 * yy) / (a / math.sqrt(3.0))
    cx, cz = q, r_
    cy = -cx - cz
    rx, ry, rz = np.round(cx), np.round(cy), np.round(cz)
    dx, dy, dz = np.abs(rx - cx), np.abs(ry - cy), np.abs(rz - cz)
    m1 = (dx > dy) & (dx > dz)
    m2 = (~m1) & (dy > dz)
    rx = np.where(m1, -ry - rz, rx)
    ry = np.where(m2, -rx - rz, ry)
    rz = np.where(~m1 & ~m2, -rx - ry, rz)
    # karonun merkezine göre yerel konum → kenara uzaklık
    kx = rx * 1.5 * a / math.sqrt(3.0)
    ky = (rz + rx / 2.0) * a
    lx, ly = xx - kx, yy - ky
    d = np.zeros_like(xx)
    for k in range(6):
        t = math.radians(30 + 60 * k)
        d = np.maximum(d, lx * math.cos(t) + ly * math.sin(t))
    kenar = a / 2.0 - d                       # karonun kenarına uzaklık (m)
    derz = np.clip(1.0 - kenar / 0.012, 0.0, 1.0)
    ton = _karma(rx.astype(np.int64), rz.astype(np.int64), tohum=7)
    g1 = gurultu(n, 64, 71, 4) - 0.5
    g2 = gurultu(n, 8, 72, 4) - 0.5
    R = np.sqrt(xx * xx + yy * yy)
    yanik = np.exp(-(R / 3.2) ** 2) * (0.65 + 0.35 * gurultu(n, 16, 73, 3))
    L = 0.47 + 0.05 * (ton - 0.5) + 0.05 * g1 + 0.04 * g2
    L = L * (1.0 - 0.55 * yanik) * (1.0 - 0.45 * derz)
    renk = np.stack([L * 1.02, L * 1.0, L * 0.96], axis=-1)
    # boya
    asinma = np.clip((gurultu(n, 32, 74, 4) - 0.32) * 4.0, 0.0, 1.0) * (1.0 - 0.6 * yanik)
    asinma *= (1.0 - derz)

    def bant(r0, r1):
        return np.clip((R - r0) / 0.01, 0, 1) * np.clip((r1 - R) / 0.01, 0, 1)
    beyaz = np.maximum(bant(9.15, 9.55), bant(1.0, 1.15))
    for ang in (0.0, 90.0, 180.0, 270.0):
        t = math.radians(ang)
        u = xx * math.cos(t) + yy * math.sin(t)
        v = -xx * math.sin(t) + yy * math.cos(t)
        beyaz = np.maximum(beyaz, ((u > 1.45) & (u < 3.3) & (np.abs(v) < 0.14)).astype(np.float32))
    for k in range(24):   # dış halkanın içinde ölçü çentikleri
        t = math.radians(7.5 + 15 * k)
        u = xx * math.cos(t) + yy * math.sin(t)
        v = -xx * math.sin(t) + yy * math.cos(t)
        beyaz = np.maximum(beyaz, ((u > 8.55) & (u < 9.05) & (np.abs(v) < 0.06)).astype(np.float32))
    sari = bant(4.6, 5.0)
    bw = beyaz * asinma
    sw = sari * asinma
    renk = renk * (1 - bw[..., None]) + np.array([0.86, 0.86, 0.83]) * bw[..., None]
    renk = renk * (1 - sw[..., None]) + np.array([0.90, 0.62, 0.08]) * sw[..., None]
    renk = renk * (1.0 - 0.4 * yanik[..., None] * np.maximum(bw, sw)[..., None])
    h = -0.9 * derz + 0.25 * g1 + 0.12 * (gurultu(n, 256, 75, 2) - 0.5) + 0.15 * (bw + sw)
    return renk.astype(np.float32), normal_dizisi(h.astype(np.float32), 2.5)


def kumas_dizisi(n=256):
    """Yaşam modülünün MMOD örtüsü: 45° kapitone dikiş (karo 0,25 m), kabarık yastıklar, ince dokuma. Döndürür:
    normal, parlaklık"""
    yy, xx = np.meshgrid((np.arange(n) + 0.5) / n, (np.arange(n) + 0.5) / n, indexing="ij")
    u = (xx + yy) % 1.0
    v = (xx - yy) % 1.0
    yastik = np.sin(np.pi * u) * np.sin(np.pi * v)
    h = yastik ** 0.6 + 0.05 * (gurultu(n, 64, 81, 2) - 0.5)
    dikis = np.clip(1.0 - np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) * n / 3.0, 0.0, 1.0)
    return normal_dizisi(h.astype(np.float32), 3.0), (0.92 + 0.06 * yastik - 0.12 * dikis).astype(np.float32)


def hucre_dizisi(n=256):
    """Güneş paneli: 4 × 4 hücre (karo), koyu mavi hücreler, iki gümüş ana iletken, hücre aralarında beyaz alt
    tabaka, köşe kesikleri"""
    yy, xx = np.meshgrid((np.arange(n) + 0.5) / n * 4, (np.arange(n) + 0.5) / n * 4, indexing="ij")
    fu, fv = xx % 1.0, yy % 1.0
    aralik = (fu < 0.025) | (fu > 0.975) | (fv < 0.025) | (fv > 0.975)
    kose = (np.minimum(fu, 1 - fu) + np.minimum(fv, 1 - fv)) < 0.09
    iletken = (np.abs(fv - 0.33) < 0.012) | (np.abs(fv - 0.67) < 0.012)
    ince = (np.abs(((fu * 30) % 1.0) - 0.5) < 0.06)
    g = gurultu(n, 16, 91, 3)
    renk = np.zeros((n, n, 3), np.float32)
    renk[...] = np.array([0.06, 0.10, 0.24]) * (0.9 + 0.2 * g)[..., None]
    renk[ince] = np.array([0.18, 0.22, 0.34])
    renk[iletken] = np.array([0.72, 0.73, 0.75])
    renk[aralik | kose] = np.array([0.85, 0.86, 0.88])
    return renk


def iz_seritleri_dizisi(gezegen, w=512, h=1024):
    """Tekerlek ve ayak izleri atlası (RGBA): u 0–0,5 tekerlek izi şeridi (3,4 m genişlik, iki 0,40 m'lik tırtıl
    izi, aralarında 2,9 m), u 0,5–1 ayak izi şeridi (0,8 m, sol–sağ basışlar, adım 0,7 m); v'de 2,8 m'de bir döşenir"""
    yy, xx = np.meshgrid((np.arange(h) + 0.5) / h, (np.arange(w) + 0.5) / w, indexing="ij")
    out = np.zeros((h, w, 4), np.float32)
    if gezegen == "ay":
        koyu, acik = np.array([0.30, 0.29, 0.28]), np.array([0.52, 0.51, 0.49])
    else:
        koyu, acik = np.array([0.30, 0.17, 0.10]), np.array([0.55, 0.33, 0.20])
    # tekerlek izi: şerit genişliği 3,4 m (u 0–0,5), tırtıl merkezleri ±1,45 m
    sol = xx < 0.5
    yer = (xx / 0.5 - 0.5) * 3.4
    boy_v = yy * 2.8
    alfa = np.zeros_like(xx)
    for c in (-1.45, 1.45):
        d = np.abs(yer - c)
        ic = np.clip((0.20 - d) / 0.03, 0.0, 1.0)
        tirtil = (np.abs(((boy_v + 0.25 * np.abs(yer - c)) / 0.15) % 1.0 - 0.5) < 0.22).astype(np.float32)
        alfa = np.maximum(alfa, ic * (0.45 + 0.30 * tirtil))
        kenar = np.exp(-((d - 0.21) / 0.025) ** 2) * 0.35
        alfa = np.maximum(alfa, kenar)
    renk_t = koyu[None, None, :] * np.ones_like(xx)[..., None]
    # ayak izi: u 0,5–1 → −0,4…0,4 m; adım 0,7 m, sol ve sağ basışlar
    yer2 = ((xx - 0.5) / 0.5 - 0.5) * 0.8
    alfa2 = np.zeros_like(xx)
    for vc, cx in ((0.35, -0.11), (1.05, 0.11), (1.75, -0.11), (2.45, 0.11)):
        du = (yer2 - cx) / 0.06
        dv = (boy_v - vc) / 0.15
        e = du * du + dv * dv
        taban = np.clip((1.0 - e) * 4.0, 0.0, 1.0)
        cizgi = (np.abs(((boy_v - vc) / 0.03) % 1.0 - 0.5) < 0.25).astype(np.float32)
        alfa2 = np.maximum(alfa2, taban * (0.40 + 0.25 * cizgi))
    g = gurultu(h, 16, 95 if gezegen == "ay" else 96, 3, m=w)
    out[..., :3] = np.where(sol[..., None], renk_t, koyu * 0.9 + (acik - koyu) * 0.2)
    out[..., 3] = np.where(sol, alfa, alfa2) * (0.75 + 0.25 * g)
    # normal: tırtıl izinde sırtlar, ayak izinde çukur (u yönü 3,4 / 0,8 m, v yönü 2,8 m)
    yk = np.where(sol, -alfa * 0.6 + 0.4 * alfa * (np.abs(((boy_v + 0.25 * np.abs(yer - 1.45)) / 0.15) % 1.0 - 0.5) < 0.22),
                  -alfa2)
    nrm = normal_dizisi(yk.astype(np.float32), 6.0)
    return out, nrm


# ================================================================== İNİŞ PİSTİ VE ÜS EŞYALARI
PIST = dict(r=10.0, ust=0.01, isik_r=10.35, isik_sayisi=16)


def us_malz(ad):
    """Üs eşyalarının malzemeleri (ilk istekte üretilir; dokuları dosyaya gömülür)"""
    m = bpy.data.materials.get(ad)
    if m is not None:
        return m
    if ad == "boya":
        return mat("boya", lin(0.86, 0.86, 0.85), rough=0.55, coat=0.1)
    if ad == "kumas":
        m = mat("kumas", lin(0.86, 0.84, 0.78), rough=0.9)
        nrm, par = KUMAS
        tex(m, image("kumas_renk", np.array([0.86, 0.84, 0.78], np.float32) * par[..., None]), "Base Color")
        tex(m, image("kumas_normal", nrm, True), "Normal", 1.0)
        return m
    if ad == "metal":
        return mat("metal", lin(0.66, 0.67, 0.69), rough=0.35, metal=1.0)
    if ad == "koyu":
        return mat("koyu", lin(0.07, 0.07, 0.075), rough=0.6)
    if ad == "cam":
        return mat("cam", lin(0.12, 0.16, 0.20), rough=0.05, alpha=0.35, two_sided=True)
    if ad == "isik":
        return mat("isik", lin(1.0, 0.93, 0.78), rough=0.3, emit=lin(1.0, 0.88, 0.65), strength=8.0)
    if ad in ("folyo", "folyo_gumus"):
        m = mat(ad, lin(0.96, 0.70, 0.30) if ad == "folyo" else lin(0.88, 0.89, 0.91), rough=0.4, metal=0.85)
        renk = np.array([0.96, 0.70, 0.30] if ad == "folyo" else [0.88, 0.89, 0.91], np.float32)
        tex(m, image(ad + "_renk", renk * FOLYO[1][..., None]), "Base Color")
        tex(m, image(ad + "_normal", FOLYO[0], True), "Normal", 1.0)
        return m
    if ad == "uyari":
        m = mat("uyari", lin(0.93, 0.72, 0.06), rough=0.5)
        tex(m, image("uyari_renk", UYARI), "Base Color")
        return m
    if ad == "hucre":
        m = mat("hucre", lin(0.06, 0.10, 0.24), rough=0.15, coat=0.6)
        tex(m, image("hucre_renk", HUCRE), "Base Color")
        return m
    if ad == "lastik":
        return mat("lastik", lin(0.16, 0.16, 0.16), rough=0.85)
    if ad == "turuncu":
        return mat("turuncu", lin(0.92, 0.42, 0.08), rough=0.5, coat=0.1)
    if ad == "bitki":
        return mat("bitki", lin(0.16, 0.42, 0.12), rough=0.7)
    if ad == "isik_mor":
        return mat("isik_mor", lin(0.85, 0.35, 0.95), rough=0.4, emit=lin(0.9, 0.3, 1.0), strength=5.0)
    raise KeyError(ad)


def ortala(o, z0=0.0):
    """Nesnenin ayak izini (sınır kutusunun XY ortası) orijine, en alt noktasını z0'a getirir"""
    vs = [v.co for v in o.data.vertices]
    cx = (min(v.x for v in vs) + max(v.x for v in vs)) / 2
    cy = (min(v.y for v in vs) + max(v.y for v in vs)) / 2
    zmin = min(v.z for v in vs)
    for v in o.data.vertices:
        v.co = v.co - Vector((cx, cy, zmin - z0))
    o.data.update()
    return o


def make_pist():
    """20 m'lik iniş pisti: üst yüzü z = 0,01 (Godot y), kenarı z = 0'a pahlı; kenar ışıkları r = 10,35'te"""
    m = mat("pist", lin(0.47, 0.47, 0.45), rough=0.88)
    tex(m, image("pist_renk", PIST_DOKU[0]), "Base Color")
    tex(m, image("pist_normal", PIST_DOKU[1], True), "Normal", 1.0)
    md = Model("us_pist")
    R, u = PIST["r"], PIST["ust"]

    def uv(r, z, a):
        t = 2 * math.pi * a
        return (0.5 + r * math.cos(t) / 20.0, 0.5 + r * math.sin(t) / 20.0)
    prof = [(0.0, u)] + [(R * k / 6.0, u) for k in range(1, 6)] + [(R - 0.04, u), (R, 0.0)]
    md.add(lathe(prof[::-1], 128, uv=uv), m, None, 20)
    temiz = uv_sabit(0.5, 0.5)
    for k in range(PIST["isik_sayisi"]):
        a = 360.0 * (k + 0.5) / PIST["isik_sayisi"]
        T = Rz(a) @ Tr(PIST["isik_r"], 0.0, 0.0)
        md.add(lathe([(0.0, 0.0), (0.11, 0.0), (0.11, 0.035), (0.085, 0.05), (0.0, 0.05)], 16), us_malz("metal"), T,
               40, temiz)
        md.add(lathe([(0.065, 0.05), (0.06, 0.075), (0.035, 0.092), (0.0, 0.098)], 16), us_malz("isik"), T, 50, temiz)
        md.add(cubuk((PIST["isik_r"] - 0.30, 0, 0.004), (PIST["isik_r"] - 0.11, 0, 0.004), 0.03, 0.008),
               us_malz("koyu"), Rz(a), None, temiz)
    return md.finish()


def merdiven(md, p0, p1, gen, basamak, m_kup, m_ray=None, korkuluk=True):
    """p0 (alt) → p1 (üst) arasında basamaklı merdiven (genişlik ekseni yatay, yönüne dik); korkuluklu"""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    yat = Vector((d.x, d.y, 0.0))
    ileri = yat.normalized()
    yan = Vector((-ileri.y, ileri.x, 0.0))
    for s in (1, -1):
        md.add(cubuk(p0 + yan * s * gen / 2, p1 + yan * s * gen / 2, 0.05, 0.16, up=(0, 0, 1)), m_kup, None, None, 1.0)
    for k in range(basamak):
        t = (k + 0.5) / basamak
        c = p0 + d * t
        md.add(rbox((0.26, gen - 0.04, 0.04)), m_kup, Matrix.Translation(c) @ ileri.to_track_quat("X", "Z").to_matrix().to_4x4(),
               None, 1.0)
    if korkuluk:
        for s in (1, -1):
            a = p0 + yan * s * gen / 2 + Vector((0, 0, 0.9))
            b = p1 + yan * s * gen / 2 + Vector((0, 0, 0.9))
            md.add(boru(a, b, 0.022, seg=8), m_ray or m_kup, None, 40, 1.0)
            for t in (0.0, 0.5, 1.0):
                c = p0 + d * t + yan * s * gen / 2
                md.add(boru(c, c + Vector((0, 0, 0.9)), 0.018, seg=6), m_ray or m_kup, None, 40, 1.0)


def pencere(md, T, r, cam_m, cerceve_m):
    """Yuvarlak pencere: T yüzeye oturan dönüşüm (yerel +Z dışarı)"""
    md.add(lathe([(r + 0.06, -0.01), (r + 0.06, 0.03), (r + 0.03, 0.045), (r, 0.045), (r, 0.01)], 24), cerceve_m, T,
           40, uv_sabit(0.5, 0.5))
    md.add(lathe([(r, 0.01), (0.0, 0.012)], 24), cam_m, T, None, uv_sabit(0.5, 0.5))


def make_habitat():
    """Sert yaşam modülü: 4 m çaplı, 8 m'lik silindir (MMOD kumaş örtü, kayışlar), kubbeli uçlar, +X'te hava
    kilidi ve kapı, iniş merdiveni, iki A-ayak, lombozlar, üstte radyatörler, dış ışıklar"""
    md = Model("us_habitat")
    B, K, MT, KY, C, I = (us_malz(a) for a in ("boya", "kumas", "metal", "koyu", "cam", "isik"))
    zc, R, L = 3.0, 2.0, 8.0
    T = Tr(0, 0, zc) @ Ry(90)       # silindir ekseni X
    # gövde: kumaş silindir, boyalı kubbe uçlar
    md.add(lathe([(R, -L / 2), (R, L / 2)], 48, uv=lambda r, z, a: (a * round(2 * math.pi * R / 0.35), z / 0.35)), K, T,
           40)
    for s in (1, -1):
        prof = [(R * math.cos(math.radians(a)), L / 2 + 0.75 * math.sin(math.radians(a))) for a in range(0, 91, 15)]
        prof[-1] = (0.0, prof[-1][1])
        b = lathe(prof, 48)
        md.add(b, B, T @ (Matrix.Identity(4) if s > 0 else Sc(1, 1, -1)), 40, 1.0)
        md.add(lathe([(R + 0.03, L / 2 - 0.08), (R + 0.03, L / 2 + 0.02), (R - 0.02, L / 2 + 0.04)], 48), MT,
               T @ (Matrix.Identity(4) if s > 0 else Sc(1, 1, -1)), 40, 1.0)
    for x in (-2.0, 0.0, 2.0):     # kayışlar
        md.add(lathe([(R + 0.005, -0.06), (R + 0.03, -0.05), (R + 0.03, 0.05), (R + 0.005, 0.06)], 48), MT,
               Tr(x, 0, zc) @ Ry(90), 30, 1.0)
    # hava kilidi (+X ucunda) ve kapı
    xa0, xa1, ra = L / 2 + 0.5, L / 2 + 2.1, 1.05
    md.add(lathe([(0.0, xa0), (ra, xa0), (ra, xa1 - 0.1), (ra - 0.1, xa1), (0.0, xa1)], 32), B, Tr(0, 0, 2.7) @ Ry(90),
           40, 1.0)
    md.add(rbox((0.08, 1.0, 1.7), 0.03, 2), KY, Tr(xa1 + 0.02, 0, 2.6), 40, 1.0)
    md.add(rbox((0.05, 0.82, 1.52), 0.02, 2), B, Tr(xa1 + 0.06, 0, 2.6), 40, 1.0)
    pencere(md, Tr(xa1 + 0.08, 0, 3.0) @ Ry(90), 0.12, C, MT)
    md.add(rbox((0.06, 0.05, 0.30), 0.01, 1), MT, Tr(xa1 + 0.10, 0.30, 2.5), 40, 1.0)
    # kapı sahanlığı ve merdiven (zemine)
    md.add(kutu(xa1, xa1 + 1.2, -0.8, 0.8, 1.66, 1.74), MT, None, None, 1.0)
    for y in (-0.75, 0.75):
        for x in (xa1 + 0.1, xa1 + 1.1):
            md.add(boru((x, y, 0.0), (x, y, 1.66), 0.04, seg=8), MT, None, 40, 1.0)
    merdiven(md, (xa1 + 3.6, 0.0, 0.0), (xa1 + 1.2, 0.0, 1.70), 1.0, 7, MT)
    # A-ayaklar ve tabanlar
    for x in (-2.6, 2.6):
        for y in (-1, 1):
            md.add(boru((x, y * 1.05, zc - R * 0.85), (x, y * 2.1, 0.08), 0.08, seg=10), MT, None, 40, 1.0)
            md.add(lathe([(0.0, 0.0), (0.35, 0.0), (0.33, 0.08), (0.0, 0.10)], 16), MT, Tr(x, y * 2.1, 0), 40, 1.0)
        md.add(cubuk((x, -1.8, 0.55), (x, 1.8, 0.55), 0.10, 0.10), MT, None, None, 1.0)
        md.add(cubuk((x, -1.3, zc - R + 0.08), (x, 1.3, zc - R + 0.08), 0.14, 0.12), MT, None, None, 1.0)
    # lombozlar (−Y yanında üç, +Y'de iki)
    for x, s in ((-2.4, -1), (0.0, -1), (2.4, -1), (-1.2, 1), (1.2, 1)):
        p = Vector((x, s * R * math.cos(math.radians(10)), zc + R * math.sin(math.radians(10))))
        n = Vector((0, s * math.cos(math.radians(10)), math.sin(math.radians(10))))
        q = Vector((0, 0, 1)).rotation_difference(n)
        pencere(md, Matrix.Translation(p) @ q.to_matrix().to_4x4(), 0.20, C, MT)
    # üstte radyatörler (dikmeli) ve dış ışıklar
    for x in (-2.0, 2.0):
        md.add(rbox((2.6, 1.3, 0.05), 0.02, 1), B, Tr(x, 0, zc + R + 0.55), 30, 1.0)
        for j in range(9):
            md.add(rbox((2.5, 0.025, 0.035)), MT, Tr(x, -0.6 + 0.15 * j, zc + R + 0.59), None, 1.0)
        for dx in (-1.0, 1.0):
            for dy in (-0.45, 0.45):
                md.add(boru((x + dx, dy, zc + R - 0.05), (x + dx, dy, zc + R + 0.53), 0.03, seg=6), MT, None, 40, 1.0)
    for y in (-1, 1):
        T2 = Tr(L / 2 + 0.2, y * 1.2, zc + 1.45) @ Ry(60)
        md.add(rbox((0.16, 0.30, 0.12), 0.02, 1), KY, T2, 40, 1.0)
        md.add(rbox((0.02, 0.26, 0.09)), I, T2 @ Tr(0.075, 0, 0), None, 1.0)
    # serit: kapının iki yanında turuncu tutamaklar
    for y in (-0.62, 0.62):
        md.add(sweep(yuvarla_yol([(xa1 + 0.02, y, 2.0), (xa1 + 0.10, y, 2.0), (xa1 + 0.10, y, 3.1), (xa1 + 0.02, y, 3.1)],
                                 0.04, 3), circle(0.02, 8)), us_malz("turuncu"), None, 40, 1.0)
    return ortala(md.finish())


def make_kubbe():
    """Jeodezik sera kubbesi: 4 m yarıçap (cam paneller, metal çatkı), 0,6 m'lik taban duvarı, −X'te giriş tüneli ve
    kapı; içeride halka saksılar, bitkiler, mor yetiştirme ışıkları"""
    md = Model("us_kubbe")
    B, MT, KY, C = (us_malz(a) for a in ("boya", "metal", "koyu", "cam"))
    R, zt = 4.0, 0.6
    b = bmesh.new()
    bmesh.ops.create_icosphere(b, subdivisions=3, radius=R)
    b.verts.ensure_lookup_table()
    kenarlar = [(e.verts[0].co.copy(), e.verts[1].co.copy()) for e in b.edges]
    yuzler = [[v.co.copy() for v in f.verts] for f in b.faces]
    b.free()
    cb = new_bm()
    for f in yuzler:
        if min(v.z for v in f) < -0.01:
            continue
        cb.faces.new([cb.verts.new((v.x, v.y, v.z + zt)) for v in f])
    md.add(cb, C, None, None, uv_sabit(0.5, 0.5))
    for a, bb in kenarlar:
        if min(a.z, bb.z) < -0.01:
            continue
        p0 = a * 1.004 + Vector((0, 0, zt))
        p1 = bb * 1.004 + Vector((0, 0, zt))
        md.add(cubuk(p0, p1, 0.06, 0.07, up=tuple((a + bb).normalized())), MT, None, None, uv_sabit(0.5, 0.5))
    md.add(lathe([(R + 0.25, 0.0), (R + 0.25, zt + 0.05), (R - 0.2, zt + 0.05), (R - 0.2, 0.0)], 48, closed=True), B,
           None, 30, 1.0)
    md.add(lathe([(R + 0.08, zt), (R + 0.08, zt + 0.12), (R - 0.05, zt + 0.12)], 48), MT, None, 30, 1.0)
    # giriş tüneli (−X) ve kapı
    T = Tr(-R + 0.2, 0, 1.15) @ Ry(-90)
    md.add(lathe([(1.0, 0.0), (1.0, 1.9), (0.92, 2.0), (0.0, 2.0)], 32), B, T, 40, 1.0)
    md.add(rbox((0.06, 0.9, 1.6), 0.03, 2), KY, Tr(-R - 1.83, 0, 1.0), 40, 1.0)
    md.add(rbox((0.04, 0.74, 1.44), 0.02, 2), us_malz("turuncu"), Tr(-R - 1.87, 0, 1.0), 40, 1.0)
    for y in (-1, 1):
        md.add(cubuk((-R - 1.6, y * 0.9, 0.0), (-R - 1.6, y * 0.9, 0.5), 0.12, 0.12), MT, None, None, 1.0)
    # içerisi: üç halka saksı, bitki tümsekleri, ortada su tankı, mor yetiştirme ışıkları
    rng = np.random.default_rng(3)
    for rr, n in ((1.4, 10), (2.5, 16), (3.3, 20)):
        for k in range(n):
            a = 360.0 * (k + 0.5) / n
            T = Rz(a) @ Tr(rr, 0, zt)
            md.add(kutu(-0.30, 0.30, -0.36 * rr * 6.28 / n / 2 * 2, 0.36 * rr * 6.28 / n / 2 * 2, 0.0, 0.45), KY, T, None,
                   1.0)
            bk = kure(0.36, 7, 4, 1.0, rr * 6.28 / n / 0.8, 0.9 + 0.5 * rng.random())
            md.add(bk, us_malz("bitki"), T @ Tr(0, 0, 0.45), 60, 1.0)
    md.add(lathe([(0.0, zt), (0.55, zt), (0.55, zt + 1.6), (0.45, zt + 1.75), (0.0, zt + 1.8)], 20), B, None, 40, 1.0)
    for k in range(6):
        a = 60.0 * k + 30
        T = Rz(a) @ Tr(2.4, 0, zt + 2.55)
        md.add(rbox((1.6, 0.12, 0.05)), KY, T @ Rz(90), None, 1.0)
        md.add(rbox((1.5, 0.08, 0.01)), us_malz("isik_mor"), T @ Rz(90) @ Tr(0, 0, -0.03), None, 1.0)
    return ortala(md.finish())


def make_gunes_paneli():
    """Güneşi izleyen dikey güneş paneli dizisi: dört ayaklı taban, 8,6 m direk, iki kanat (her biri 2,3 × 6,0 m,
    ön yüz −Y: Godot +Z), çerçeveler, tepede yön motoru; tabanda akü kutusu"""
    md = Model("us_gunes_paneli")
    B, MT, KY, H = (us_malz(a) for a in ("boya", "metal", "koyu", "hucre"))
    for k in range(4):
        a = 45.0 + 90 * k
        p = kutupsal(1.6, a)
        md.add(boru((p.x * 0.15, p.y * 0.15, 1.1), (p.x, p.y, 0.06), 0.07, seg=8), MT, None, 40, 1.0)
        md.add(lathe([(0.0, 0.0), (0.28, 0.0), (0.26, 0.06), (0.0, 0.07)], 12), MT, Tr(p.x, p.y, 0), 40, 1.0)
    md.add(lathe([(0.0, 0.7), (0.32, 0.7), (0.32, 1.3), (0.2, 1.4), (0.0, 1.4)], 20), B, None, 40, 1.0)
    md.add(boru((0, 0, 1.3), (0, 0, 8.7), 0.12, seg=16), B, None, 40, 1.0)
    md.add(lathe([(0.0, 8.6), (0.22, 8.6), (0.22, 9.0), (0.0, 9.05)], 16), KY, None, 40, 1.0)
    z0, z1, gen = 2.6, 8.6, 2.3
    for s in (1, -1):
        x0, x1 = s * 0.25, s * (0.25 + gen)
        xa, xb = min(x0, x1), max(x0, x1)
        b = new_bm()
        uvl = b.loops.layers.uv.active
        q = [b.verts.new(v) for v in ((xa, -0.02, z0), (xb, -0.02, z0), (xb, -0.02, z1), (xa, -0.02, z1))]
        f = b.faces.new((q[0], q[3], q[2], q[1]))
        for lp in f.loops:
            lp[uvl].uv = ((lp.vert.co.x - xa) / gen * 2.0, (lp.vert.co.z - z0) / gen * 2.0)
        md.add(b, H, None, None)
        md.add(kutu(xa, xb, -0.01, 0.03, z0, z1), us_malz("koyu"), None, None, 1.0)
        for z in (z0, (z0 + z1) / 2, z1):
            md.add(kutu(xa - 0.03, xb + 0.03, -0.04, 0.06, z - 0.03, z + 0.03), MT, None, None, 1.0)
        for x in (xa, xb):
            md.add(kutu(x - 0.03, x + 0.03, -0.04, 0.06, z0, z1), MT, None, None, 1.0)
        md.add(cubuk((0, 0, z0 + 0.5), (s * 0.27, 0, z0 + 0.5), 0.08), MT, None, None, 1.0)
        md.add(cubuk((0, 0, z1 - 0.5), (s * 0.27, 0, z1 - 0.5), 0.08), MT, None, None, 1.0)
    md.add(rbox((0.9, 0.6, 0.7), 0.04, 2), B, Tr(1.3, 0.9, 0.35), 40, 1.0)
    md.add(rbox((0.92, 0.62, 0.06)), us_malz("uyari"), Tr(1.3, 0.9, 0.70), None, lambda b, uvl: uv_box(b, uvl, 3.0))
    return ortala(md.finish())


def make_anten():
    """Haberleşme çanağı: beton taban, cihaz dolabı, 4,5 m direk, yön yatağı, çatal, 3,2 m çaplı çanak (arkada
    kaburgalar), dört ayaklı besleyici, karşı ağırlık. Çanak −X'e (Godot −X) 30° yukarı bakar"""
    md = Model("us_anten")
    B, MT, KY = (us_malz(a) for a in ("boya", "metal", "koyu"))
    md.add(kutu(-1.3, 1.3, -1.3, 1.3, 0.0, 0.25), us_malz("koyu"), None, None, 1.0)
    md.add(rbox((1.0, 0.8, 1.3), 0.04, 2), B, Tr(0.9, 0.9, 0.9), 40, 1.0)
    md.add(rbox((0.02, 0.6, 1.0)), KY, Tr(1.41, 0.9, 0.9), None, 1.0)
    md.add(rbox((0.025, 0.06, 0.03)), us_malz("isik"), Tr(1.42, 0.7, 1.4), None, 1.0)
    md.add(lathe([(0.0, 0.25), (0.35, 0.25), (0.22, 0.6), (0.17, 0.6)], 16), B, None, 40, 1.0)
    md.add(boru((0, 0, 0.6), (0, 0, 4.5), 0.17, seg=16), B, None, 40, 1.0)
    md.add(lathe([(0.0, 4.4), (0.34, 4.4), (0.34, 4.9), (0.28, 4.95), (0.0, 4.95)], 20), B, None, 40, 1.0)
    zc = 5.6
    for y in (-1, 1):
        md.add(kutu(-0.25, 0.25, y * 0.42 - 0.06, y * 0.42 + 0.06, 4.95, zc + 0.15), MT, None, None, 1.0)
    T = Tr(0, 0, zc) @ Rz(180) @ Ry(60)
    Rd, d = 1.6, 0.40
    prof = [(Rd * k / 8, d * (k / 8) ** 2) for k in range(9)]
    on = [(r, z + 0.02) for r, z in prof][::-1]
    arka = [(0.0, -0.06)] + [(r + 0.01, z - 0.04) for r, z in prof[1:]]
    md.add(lathe(arka + [(Rd + 0.04, d + 0.02)] + on, 48), B, T @ Tr(0, 0, 0.35), 40, 1.0)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        pts = [(r * math.cos(a), r * math.sin(a), z + 0.33 - 0.06) for r, z in prof[1:]]
        md.add(sweep(pts, [(0.0, 0.025), (0.0, -0.025), (-0.08, -0.025), (-0.08, 0.025)]), MT, T, 30, 1.0)
    f = Rd * Rd / (4 * d)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p = Vector((Rd * 0.97 * math.cos(a), Rd * 0.97 * math.sin(a), 0.35 + d + 0.02))
        md.add(boru(p, Vector((0, 0, 0.35 + f - 0.1)), 0.025, seg=6), MT, T, 40, 1.0)
    md.add(lathe([(0.0, 0.35 + f - 0.2), (0.16, 0.35 + f - 0.12), (0.12, 0.35 + f + 0.05), (0.0, 0.35 + f + 0.08)], 16),
           KY, T, 40, 1.0)
    md.add(rbox((0.5, 0.6, 0.5), 0.03, 1), KY, T @ Tr(0, 0, -0.25), 40, 1.0)
    md.add(boru((-0.3, 0, 0), (0.3, 0, 0), 0.08, seg=12), MT, Tr(0, 0, zc) @ Rz(90), 40, 1.0)
    return ortala(md.finish())


def make_yakit_tanki():
    """Yakıt tankı çiftliği: iki yatay tank (2,6 m çap, 7 m; turuncu kimlik bantları, eyerler), gümüş MLI'lı küresel
    tank (2,8 m) ayaklar üstünde, üstte boru başlığı, vanalar, pompa kızağı ve tehlike levhaları"""
    md = Model("us_yakit_tanki")
    B, MT, KY, TU = (us_malz(a) for a in ("boya", "metal", "koyu", "turuncu"))
    R, L = 1.3, 7.0
    for y in (-1.6, 1.6):
        T = Tr(-1.5, y, 1.75) @ Ry(90)
        prof = [(0.0, -L / 2 - R * 0.6)] + [(R * math.sin(math.radians(a)), -L / 2 - R * 0.6 * math.cos(math.radians(a)))
                                            for a in range(15, 91, 15)]
        prof += [(R, L / 2)] + [(R * math.cos(math.radians(a)), L / 2 + R * 0.6 * math.sin(math.radians(a)))
                                for a in range(15, 76, 15)] + [(0.0, L / 2 + R * 0.6)]
        md.add(lathe(prof, 40), B, T, 40, 1.0)
        for z in (-2.2, 2.2):
            md.add(lathe([(R + 0.004, z - 0.15), (R + 0.012, z - 0.14), (R + 0.012, z + 0.14), (R + 0.004, z + 0.15)], 40),
                   TU, T, 30, 1.0)
        for x in (-4.0, -1.5, 1.0):
            md.add(prism([(-0.25, 0.0), (0.25, 0.0), (0.25, 0.75), (0.1, 0.9), (-0.1, 0.9), (-0.25, 0.75)],
                         y - 1.1, y + 1.1), us_malz("koyu"), Matrix(((1, 0, 0, x), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1))),
                   None, 1.0)
        md.add(boru((-1.5, y, 1.75 + R), (-1.5, y, 3.4), 0.08, seg=10), MT, None, 40, 1.0)
        md.add(rbox((0.25, 0.25, 0.2), 0.03, 1), KY, Tr(-1.5, y, 3.25), 40, 1.0)
    # küresel tank (gümüş MLI) ve ayakları
    cx, zs, Rs = 4.4, 2.4, 1.4
    md.add(kure(Rs, 32, 16), us_malz("folyo_gumus"), Tr(cx, 0, zs), 50, 1.2)
    md.add(lathe([(Rs + 0.02, -0.05), (Rs + 0.05, -0.04), (Rs + 0.05, 0.04), (Rs + 0.02, 0.05)], 32), MT,
           Tr(cx, 0, zs), 30, 1.0)
    for k in range(4):
        a = 45 + 90 * k
        p = kutupsal(Rs + 0.05, a, zs)
        f = kutupsal(Rs + 0.5, a, 0.0)
        md.add(boru((cx + f.x, f.y, 0.05), (cx + p.x, p.y, zs), 0.07, seg=8), MT, None, 40, 1.0)
        md.add(kutu(cx + f.x - 0.25, cx + f.x + 0.25, f.y - 0.25, f.y + 0.25, 0.0, 0.06), MT, None, None, 1.0)
    # boru başlığı: iki yatay tankın üstünden küresel tanka ve pompa kızağına
    md.add(boru((-1.5, -1.6, 3.4), (-1.5, 1.6, 3.4), 0.08, seg=10), MT, None, 40, 1.0)
    md.add(sweep(yuvarla_yol([(-1.5, 0.0, 3.4), (cx, 0.0, 3.4), (cx, 0.0, zs + Rs)], 0.3, 4), circle(0.08, 10)), MT,
           None, 40, 1.0)
    md.add(sweep(yuvarla_yol([(-1.5, 1.6, 3.4), (-1.5, 3.2, 3.4), (-1.5, 3.2, 0.6)], 0.3, 4), circle(0.07, 10)), MT,
           None, 40, 1.0)
    md.add(rbox((1.6, 1.2, 1.1), 0.05, 2), B, Tr(-1.5, 3.9, 0.55), 40, 1.0)
    md.add(rbox((1.62, 1.22, 0.10)), us_malz("uyari"), Tr(-1.5, 3.9, 1.0), None, lambda b, uvl: uv_box(b, uvl, 3.0))
    md.add(lathe([(0.0, 0.0), (0.18, 0.0), (0.18, 0.3), (0.0, 0.32)], 12), TU, Tr(-0.9, 3.9, 1.1), 40, 1.0)
    for y in (-1, 1):   # tehlike levhaları (tank uçlarında, ayaklı)
        md.add(boru((-6.3, y * 1.6, 0), (-6.3, y * 1.6, 1.2), 0.03, seg=6), MT, None, 40, 1.0)
        md.add(rbox((0.03, 0.6, 0.4)), us_malz("uyari"), Tr(-6.3, y * 1.6, 1.25), None,
               lambda b, uvl: uv_box(b, uvl, 3.0))
    return ortala(md.finish())


def teker(md, merkez, R, W, M):
    """Gezgin tekeri: ekseni Y; tırtıllı lastik ve metal jant"""
    prof = [(R * 0.55, -W / 2), (R - 0.03, -W / 2), (R, -W / 2 + 0.05), (R, W / 2 - 0.05), (R - 0.03, W / 2),
            (R * 0.55, W / 2)]
    T = Matrix.Translation(merkez) @ Rx(-90)
    md.add(lathe(prof, 32), M["lastik"], T, 30, 1.0)
    for k in range(16):    # tırtıl kabartmaları
        a = 360.0 * k / 16
        md.add(rbox((0.05, 0.09, W * 0.9)), M["lastik"], T @ Rz(a) @ Tr(R + 0.01, 0, 0) @ Rz(25), None, 1.0)
    md.add(lathe([(0.0, -W / 2 + 0.02), (R * 0.56, -W / 2 + 0.02), (R * 0.56, W / 2 - 0.02), (0.0, W / 2 - 0.02)], 16),
           M["metal"], T, 30, 1.0)
    md.add(lathe([(0.0, W / 2 - 0.02), (0.14, W / 2 - 0.02), (0.12, W / 2 + 0.06), (0.0, W / 2 + 0.07)], 12),
           M["koyu"], T, 40, 1.0)


def make_gezici():
    """Basınçlı gezgin: yuvarlatılmış kabin (önde geniş camlar), altı tekerlek ve askı kolları, arkada iki giysi
    kapısı, tavanda anten, ışık çubuğu ve radyatör, önde farlar ve tehlike şeritli tampon; ön +X"""
    md = Model("us_gezici")
    M = {a: us_malz(a) for a in ("boya", "metal", "koyu", "cam", "isik", "lastik", "turuncu", "uyari")}
    Lk, Wk, z0, z1 = 4.8, 2.6, 1.05, 3.15
    md.add(rbox((Lk, Wk, z1 - z0), 0.35, 4), M["boya"], Tr(0, 0, (z0 + z1) / 2), 35, 1.0)
    # ön cam (eğik) ve yan camlar
    on = Tr(Lk / 2 - 0.02, 0, 2.45) @ Ry(90 - 18)
    md.add(rbox((1.0, Wk - 0.7, 0.03), 0.08, 2), M["cam"], on, 30, 1.0)
    md.add(rbox((1.1, Wk - 0.6, 0.02), 0.08, 2), M["koyu"], on @ Tr(0, 0, -0.01), 30, 1.0)
    for y in (-1, 1):
        for x in (0.9, 1.7):
            md.add(rbox((0.55, 0.03, 0.42), 0.08, 2), M["cam"], Tr(x, y * (Wk / 2 + 0.005), 2.5), 30, 1.0)
        md.add(rbox((3.2, 0.02, 0.12)), M["turuncu"], Tr(-0.4, y * (Wk / 2 + 0.004), 1.62), None, 1.0)
    # şasi, tekerlekler ve askı kolları
    md.add(kutu(-2.3, 2.3, -0.9, 0.9, 0.80, 1.10), M["koyu"], None, None, 1.0)
    for x in (-1.7, 0.0, 1.7):
        for y in (-1, 1):
            c = Vector((x, y * 1.55, 0.58))
            teker(md, c, 0.58, 0.42, M)
            md.add(cubuk((x - 0.35, y * 0.85, 0.95), (x, y * 1.30, 0.62), 0.10, 0.08), M["metal"], None, None, 1.0)
            md.add(cubuk((x + 0.35, y * 0.85, 0.95), (x, y * 1.30, 0.62), 0.10, 0.08), M["metal"], None, None, 1.0)
            md.add(boru((x, y * 1.05, 1.15), (x, y * 1.30, 0.66), 0.05, seg=8), M["turuncu"], None, 40, 1.0)
    # arka: iki giysi kapısı
    for y in (-0.6, 0.6):
        T = Tr(-Lk / 2 - 0.01, y, 2.1) @ Ry(-90)
        md.add(lathe([(0.0, -0.02), (0.42, -0.02), (0.42, 0.06), (0.36, 0.09), (0.0, 0.09)], 24), M["metal"], T, 40, 1.0)
        md.add(lathe([(0.0, 0.09), (0.34, 0.09), (0.30, 0.12), (0.0, 0.13)], 24), M["boya"], T, 40, 1.0)
    # önde farlar ve tampon, tavanda anten, ışık çubuğu, radyatör, tutamaklar
    for y in (-0.85, 0.85):
        md.add(rbox((0.10, 0.36, 0.14), 0.03, 1), M["koyu"], Tr(Lk / 2 + 0.02, y, 1.45), 30, 1.0)
        md.add(rbox((0.02, 0.30, 0.09)), M["isik"], Tr(Lk / 2 + 0.075, y, 1.45), None, 1.0)
    md.add(rbox((0.16, 2.2, 0.16), 0.03, 1), M["uyari"], Tr(Lk / 2 + 0.1, 0, 0.95), 30, lambda b, uvl: uv_box(b, uvl, 3.0))
    md.add(rbox((0.2, 1.4, 0.10), 0.03, 1), M["koyu"], Tr(1.7, 0, z1 + 0.05), 30, 1.0)
    md.add(rbox((0.04, 1.3, 0.06)), M["isik"], Tr(1.81, 0, z1 + 0.05), None, 1.0)
    md.add(rbox((1.8, 1.6, 0.05), 0.02, 1), M["boya"], Tr(-1.0, 0, z1 + 0.25), 30, 1.0)
    for j in range(8):
        md.add(rbox((1.7, 0.02, 0.03)), M["metal"], Tr(-1.0, -0.7 + 0.2 * j, z1 + 0.29), None, 1.0)
    for x in (-1.8, -0.2):
        for y in (-0.7, 0.7):
            md.add(boru((x, y, z1 - 0.02), (x, y, z1 + 0.23), 0.025, seg=6), M["metal"], None, 40, 1.0)
    md.add(boru((0.6, 0.8, z1), (0.6, 0.8, z1 + 1.1), 0.025, seg=8), M["metal"], None, 40, 1.0)
    md.add(lathe([(0.0, -0.02), (0.30, 0.06), (0.0, 0.0)], 20), M["boya"], Tr(0.6, 0.8, z1 + 1.15) @ Ry(-50), 40, 1.0)
    for y in (-1, 1):
        md.add(sweep(yuvarla_yol([(-1.9, y * 1.30, z1 - 0.15), (-1.9, y * 1.38, z1 - 0.15), (0.4, y * 1.38, z1 - 0.15),
                                  (0.4, y * 1.30, z1 - 0.15)], 0.05, 3), circle(0.022, 8)), M["turuncu"], None, 40, 1.0)
    return ortala(md.finish())


def make_kule():
    """Küçük kontrol kulesi: dört ayaklı çelik kafes (çaprazlı), kafesli dikey merdiven, 8 m'de basınçlı sekizgen
    kabin (eğik cam bandı), çatıda antenler, kırmızı tepe ışığı ve iki projektör (+X'e, piste bakar)"""
    md = Model("us_kule")
    B, MT, KY, C, I = (us_malz(a) for a in ("boya", "metal", "koyu", "cam", "isik"))
    a0, a1, zk = 1.6, 1.1, 8.0
    kose = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for sx, sy in kose:
        md.add(cubuk((sx * a0, sy * a0, 0.0), (sx * a1, sy * a1, zk), 0.16, 0.16), MT, None, None, 1.0)
        md.add(kutu(sx * a0 - 0.3, sx * a0 + 0.3, sy * a0 - 0.3, sy * a0 + 0.3, 0.0, 0.08), KY, None, None, 1.0)
    for k in range(4):
        (ax, ay), (bx, by) = kose[k], kose[(k + 1) % 4]
        for j in range(4):
            z0_, z1_ = 2.0 * j, 2.0 * (j + 1)
            w0 = a0 + (a1 - a0) * z0_ / zk
            w1 = a0 + (a1 - a0) * z1_ / zk
            md.add(cubuk((ax * w1, ay * w1, z1_), (bx * w1, by * w1, z1_), 0.08, 0.08), MT, None, None, 1.0)
            md.add(cubuk((ax * w0, ay * w0, z0_), (bx * w1, by * w1, z1_), 0.05, 0.05), MT, None, None, 1.0)
            md.add(cubuk((bx * w0, by * w0, z0_), (ax * w1, ay * w1, z1_), 0.05, 0.05), MT, None, None, 1.0)
    # kafesli merdiven (−X yüzünde)
    for y in (-0.25, 0.25):
        md.add(cubuk((-a0 - 0.25, y, 0.0), (-a1 - 0.25, y, zk), 0.05, 0.05), us_malz("turuncu"), None, None, 1.0)
    for k in range(26):
        z = 0.3 * (k + 1)
        x = -(a0 + (a1 - a0) * z / zk) - 0.25
        md.add(cubuk((x, -0.25, z), (x, 0.25, z), 0.03, 0.03), us_malz("turuncu"), None, None, 1.0)
    # kabin: sekizgen, alt gövde boyalı, eğik cam bandı, çatı
    r0 = 2.0
    prof = [(0.0, zk), (r0, zk), (r0, zk + 1.0), (r0 + 0.25, zk + 2.2), (r0 + 0.1, zk + 2.3), (1.3, zk + 2.7),
            (0.0, zk + 2.75)]
    md.add(lathe(prof, 8, phase=math.radians(22.5), bant=[0, 0, 1, 0, 0, 0]), [B, C], None, None, 1.0)
    md.add(lathe([(r0 - 0.06, zk + 1.0), (r0 + 0.19, zk + 2.2)], 8, phase=math.radians(22.5)), KY, None, None, 1.0)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        p0 = Vector(((r0 + 0.01) * math.cos(a), (r0 + 0.01) * math.sin(a), zk + 1.0))
        p1 = Vector(((r0 + 0.26) * math.cos(a), (r0 + 0.26) * math.sin(a), zk + 2.2))
        md.add(cubuk(p0, p1, 0.08, 0.06), MT, None, None, 1.0)
    md.add(lathe([(0.0, zk - 0.25), (r0 + 0.3, zk - 0.25), (r0 + 0.3, zk), (0.0, zk)], 8, phase=math.radians(22.5)),
           KY, None, None, 1.0)
    md.add(boru((0.3, 0.3, zk + 2.7), (0.3, 0.3, zk + 4.0), 0.03, seg=6), MT, None, 40, 1.0)
    md.add(boru((-0.4, -0.2, zk + 2.7), (-0.4, -0.2, zk + 3.5), 0.025, seg=6), MT, None, 40, 1.0)
    md.add(kure(0.12, 12, 6), mat("isik_kirmizi", lin(1.0, 0.15, 0.1), rough=0.3, emit=lin(1.0, 0.1, 0.05), strength=8.0),
           Tr(0.3, 0.3, zk + 4.08), 40, 1.0)
    md.add(lathe([(0.0, -0.02), (0.45, 0.08), (0.0, 0.0)], 20), B, Tr(-0.4, -0.2, zk + 3.55) @ Ry(-60), 40, 1.0)
    for y in (-1.0, 1.0):   # projektörler (+X'e, 25° aşağı)
        T = Tr(r0 + 0.15, y, zk + 2.45) @ Ry(25)
        md.add(rbox((0.25, 0.45, 0.35), 0.03, 1), KY, T, 40, 1.0)
        md.add(rbox((0.02, 0.38, 0.28)), I, T @ Tr(0.13, 0, 0), None, 1.0)
    return ortala(md.finish())


def make_isik_diregi():
    """İniş ışığı direği: beton taban ve kutu, 9 m direk, tepede yatay kol ve dört projektör (+X'e, 30° aşağı;
    "isik"), en üstte küçük ışık; oyun direği piste çevirir"""
    md = Model("us_isik_diregi")
    B, MT, KY, I = (us_malz(a) for a in ("boya", "metal", "koyu", "isik"))
    md.add(kutu(-0.6, 0.6, -0.6, 0.6, 0.0, 0.25), KY, None, None, 1.0)
    md.add(rbox((0.5, 0.4, 0.8), 0.03, 1), B, Tr(0.0, 0.55, 0.65), 40, 1.0)
    md.add(lathe([(0.0, 0.25), (0.22, 0.25), (0.14, 0.6), (0.0, 0.6)], 12), MT, None, 40, 1.0)
    md.add(boru((0, 0, 0.5), (0, 0, 9.0), 0.11, 0.07, seg=12), us_malz("boya"), None, 40, 1.0)
    md.add(cubuk((0.0, -1.0, 8.9), (0.0, 1.0, 8.9), 0.10, 0.10), MT, None, None, 1.0)
    for y in (-0.75, -0.25, 0.25, 0.75):
        T = Tr(0.18, y, 8.75) @ Ry(30)
        md.add(rbox((0.22, 0.42, 0.32), 0.03, 1), KY, T, 40, 1.0)
        md.add(rbox((0.02, 0.36, 0.26)), I, T @ Tr(0.115, 0, 0), None, 1.0)
        md.add(cubuk((0.0, y, 8.9), (0.1, y, 8.8), 0.04, 0.04), MT, None, None, 1.0)
    md.add(kure(0.08, 10, 5), I, Tr(0, 0, 9.08), 40, 1.0)
    return ortala(md.finish())


def make_kargo():
    """Kargo konteynerleri: kızak üstünde iki 2,0 × 1,4 × 1,4 m konteyner, üstlerinde çapraz üçüncüsü ve iki küçük
    sandık; turuncu gövde, beyaz bantlar, köşe dökümleri, mandallar, tutamaklar, tehlike levhası"""
    md = Model("us_kargo")
    B, MT, KY, TU = (us_malz(a) for a in ("boya", "metal", "koyu", "turuncu"))
    md.add(kutu(-1.4, 1.4, -1.8, 1.8, 0.0, 0.15), KY, None, None, 1.0)
    for x in (-1.2, 0.0, 1.2):
        md.add(kutu(x - 0.08, x + 0.08, -1.8, 1.8, 0.15, 0.22), MT, None, None, 1.0)

    def konteyner(T, renk):
        md.add(rbox((2.0, 1.4, 1.4), 0.04, 1), renk, T @ Tr(0, 0, 0.7), 30, 1.0)
        for x in (-0.55, 0.55):
            md.add(rbox((0.16, 1.42, 1.42)), B, T @ Tr(x, 0, 0.7), None, 1.0)
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (0.08, 1.32):
                    md.add(rbox((0.14, 0.14, 0.14), 0.01, 1), MT, T @ Tr(sx * 0.93, sy * 0.63, sz), 30, 1.0)
        for sy in (-1, 1):
            md.add(boru((-0.25, sy * 0.72, 1.0), (0.25, sy * 0.72, 1.0), 0.02, seg=6), MT, T, 40, 1.0)
            for x in (-0.85, 0.85):
                md.add(rbox((0.06, 0.03, 0.14)), KY, T @ Tr(x, sy * 0.715, 0.7), None, 1.0)
        md.add(rbox((0.02, 0.34, 0.24)), us_malz("uyari"), T @ Tr(1.005, 0.25, 0.9), None,
               lambda b, uvl: uv_box(b, uvl, 3.0))
    konteyner(Tr(0, -0.82, 0.22), TU)
    konteyner(Tr(0, 0.82, 0.22), B)
    konteyner(Tr(0.1, 0.0, 1.64) @ Rz(90), TU)
    md.add(rbox((0.7, 0.6, 0.5), 0.03, 1), B, Tr(1.9, 1.0, 0.25), 30, 1.0)
    md.add(rbox((0.6, 0.6, 0.45), 0.03, 1), TU, Tr(1.85, -0.6, 0.225), 30, 1.0)
    return ortala(md.finish())


US_DOSYALARI = [("us_pist.glb", make_pist), ("us_habitat.glb", make_habitat), ("us_kubbe.glb", make_kubbe),
                ("us_gunes_paneli.glb", make_gunes_paneli), ("us_anten.glb", make_anten),
                ("us_yakit_tanki.glb", make_yakit_tanki), ("us_gezici.glb", make_gezici), ("us_kule.glb", make_kule),
                ("us_isik_diregi.glb", make_isik_diregi), ("us_kargo.glb", make_kargo)]


def us_uret():
    for fname, builder in US_DOSYALARI:
        reset()
        export(builder(), fname, jpeg=fname == "us_pist.glb")
        if "ucgen_dokum" in BAYRAK:
            ad = fname[:-4]
            for k, v in sorted(DOKUM.get(ad, {}).items(), key=lambda kv: -kv[1])[:12]:
                print("  DÖKÜM %-24s %-28s %6d" % (ad, k, v))


# ================================================================== ZEMİN, KAYALAR, DÜNYA, GÖKYÜZÜ
ZEMIN = dict(duz=90.0, dis=3000.0, seg=224, karo=16.0, iz_z=0.006)
# Üs kümesi −X yanında (Godot −X), pistten 58–100 m uzakta: (dosya, x, y (Blender), yaw derece)
YERLESIM = [("us_habitat.glb", -80.0, 6.0, 0.0), ("us_kubbe.glb", -72.0, -17.0, 150.0),
            ("us_gezici.glb", -61.0, -3.0, 25.0), ("us_kargo.glb", -67.0, 21.0, 10.0),
            ("us_yakit_tanki.glb", -91.0, 31.0, 70.0), ("us_anten.glb", -97.0, -9.0, 0.0),
            ("us_gunes_paneli.glb", -84.0, -38.0, None), ("us_gunes_paneli.glb", -92.0, -31.0, None),
            ("us_gunes_paneli.glb", -76.0, -45.0, None), ("us_kule.glb", -58.0, -31.0, None),
            ("us_isik_diregi.glb", -52.0, 29.0, None), ("us_isik_diregi.glb", -60.0, 0.0, None),
            ("us_isik_diregi.glb", -52.0, -29.0, None)]
# Gezgin izleri ve ayak izleri (Blender x, y); hepsi düz bölgede (r < 88 m), pistin üstüne girmez
TEKER_YOLLARI = [
    [(-57, -2), (-45, 2), (-32, 5), (-21, 9), (-14, 9), (-8, 13), (2, 14.5), (10, 11), (14, 3), (13.5, -6), (7, -12),
     (-3, -14), (-14, -10), (-24, -10), (-40, -8), (-55, -5)],
    [(-58, 1), (-60, 8), (-62, 15), (-63, 19)],
    [(-63, -7), (-66, -30), (-62, -52), (-50, -66), (-34, -76), (-14, -82), (6, -84)],
    [(-58, 4), (-46, 16), (-30, 30), (-12, 45), (6, 56), (28, 60), (48, 52)],
]
AYAK_YOLLARI = [
    [(-71.5, 6.0), (-67, 4), (-63, 1)],
    [(-71.5, 6.5), (-60, 7.5), (-45, 8), (-30, 6), (-18, 4), (-12.5, 2.5)],
    [(-70, 8), (-69, 13), (-68, 18)],
    [(-69, -3), (-70.5, -10), (-71, -12)],
]


def zemin_halkalari():
    """Zemin ağının halkaları: (yarıçap, köşe sayısı). İçte iki katına çıkan köşe sayısı, 90 m'den sonra 224 köşe
    ve yaklaşık kare hücreler (halka aralığı r · 2π / 224)"""
    h = [(0.0, 1), (3.0, 14), (6.0, 28), (10.0, 28), (15.0, 56), (21.0, 56), (28.0, 56), (36.0, 112), (45.0, 112),
         (55.0, 112), (66.0, 112), (78.0, 224), (ZEMIN["duz"], 224)]
    r = ZEMIN["duz"]
    while r < ZEMIN["dis"] - 1e-6:
        r = min(r * (1.0 + 2 * math.pi / ZEMIN["seg"]), ZEMIN["dis"])
        h.append((r, ZEMIN["seg"]))
    return h


def zemin_koseleri():
    xs, ys, halka = [], [], []
    for r, n in zemin_halkalari():
        a = np.arange(n) * 2 * math.pi / n
        xs.append(r * np.cos(a))
        ys.append(r * np.sin(a))
        halka.append(n)
    return np.concatenate(xs), np.concatenate(ys), halka


def zemin_yuzleri(halka):
    F = []
    bas = 0
    for k in range(len(halka) - 1):
        na, nb = halka[k], halka[k + 1]
        A = bas
        B = bas + na
        if na == 1:
            for j in range(nb):
                F.append((A, B + j, B + (j + 1) % nb))
        elif na == nb:
            for j in range(na):
                F.append((A + j, B + j, B + (j + 1) % nb, A + (j + 1) % na))
        else:
            for j in range(na):
                j1 = (j + 1) % na
                F.append((A + j, B + 2 * j, B + 2 * j + 1))
                F.append((A + j, B + 2 * j + 1, A + j1))
                F.append((A + j1, B + 2 * j + 1, B + (2 * j + 2) % nb))
        bas += na
    return F


def krater_listesi(tohum, n, r_min, r_max, alfa, buyukler=()):
    """(cx, cy, R, derinlik, kenar, tazelik): güç yasasıyla dağılmış yarıçaplar; düz bölgeye taşmaz"""
    rng = np.random.default_rng(tohum)
    out = list(buyukler)
    while len(out) < n:
        R = r_min * (1.0 - rng.random()) ** (-1.0 / (alfa - 1.0))
        if R > r_max:
            continue
        r0 = ZEMIN["duz"] + 25.0 + 1.6 * R
        r1 = ZEMIN["dis"] - 200.0
        if r0 >= r1:
            continue
        rr = math.sqrt(rng.random() * (r1 * r1 - r0 * r0) + r0 * r0)
        a = rng.random() * 2 * math.pi
        f = 0.35 + 0.65 * rng.random() ** 0.7
        out.append((rr * math.cos(a), rr * math.sin(a), R, 0.20 * 2 * R * f, 0.04 * 2 * R * f, f))
    return out


def krater_etkisi(x, y, kr, asinma=1.0):
    """Kraterlerin yükseklik ve renk etkisi: döndürür (yükseklik, renk farkı)"""
    h = np.zeros_like(x)
    c = np.zeros_like(x)
    for cx, cy, R, D, H, f in kr:
        dx, dy = x - cx, y - cy
        yak = (np.abs(dx) < 3.2 * R) & (np.abs(dy) < 3.2 * R)
        if not yak.any():
            continue
        d = np.sqrt(dx[yak] ** 2 + dy[yak] ** 2) / R
        D2, H2 = D * asinma, H * asinma
        ic = -D2 + (D2 + H2) * np.minimum(d, 1.0) ** 2
        dis = H2 * np.exp(-(np.maximum(d, 1.0) - 1.0) * 2.6)
        hh = np.where(d < 1.0, ic, dis)
        hh *= 1.0 - yumusak(2.6, 3.2, d)
        h[yak] += hh
        isin = f * (0.10 * np.exp(-((d - 1.0) / 0.25) ** 2) + 0.07 * np.exp(-np.maximum(d - 1.0, 0.0) / 0.8) * (d > 1.0))
        c[yak] += isin - 0.04 * (d < 0.85) * f
    return h, c


def acifark(a, b):
    return np.abs((a - b + np.pi) % (2 * np.pi) - np.pi)


AY_KRATERLERI = None
MARS_KRATERLERI = None
MESALAR = [(1250.0, 520.0, 260.0, 95.0), (-1500.0, 420.0, 320.0, 120.0), (1650.0, -900.0, 330.0, 110.0),
           (-1150.0, -820.0, 280.0, 95.0), (600.0, 1850.0, 220.0, 80.0), (-600.0, 1700.0, 300.0, 105.0)]


def ay_yukseklik(x, y):
    """Ay: düz bölge (r ≤ 90) tam 0; ötede hafif dalgalanma, kraterler (kenarlar, ışınlı püskürtü), uzakta dağlar
    (−X yönünde alçak: Dünya ufkun üstünde görünsün). Döndürür: yükseklik, renk çarpanı"""
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    m = yumusak(ZEMIN["duz"], ZEMIN["duz"] + 80.0, r)
    h = 2.5 * fbm2(x / 160.0, y / 160.0, 11, 4) * yumusak(90, 300, r)
    h += 14.0 * fbm2(x / 650.0, y / 650.0, 12, 4) * yumusak(200, 1000, r)
    hk, ck = krater_etkisi(x, y, AY_KRATERLERI)
    h += hk
    alcak = 0.30 + 0.70 * yumusak(0.0, 1.3, acifark(a, math.pi))       # −X'te alçak
    uzak = yumusak(1100.0, 2500.0, r) * (1.0 - 0.45 * yumusak(2750.0, 3000.0, r))
    sirt = fbm2(x / 1100.0, y / 1100.0, 13, 5, sirt=True)
    yuk = 285.0 * alcak * (0.30 + 0.70 * sirt) * (0.75 + 0.25 * fbm2(x / 400.0, y / 400.0, 14, 3))
    h += uzak * yuk
    for cx, cy, Rm, Hm in ((1900.0, 1200.0, 650.0, 200.0), (2100.0, -700.0, 520.0, 170.0), (-700.0, 2300.0, 600.0, 220.0),
                           (300.0, -2400.0, 700.0, 195.0)):
        d = np.hypot(x - cx, y - cy) / Rm
        h += Hm * np.exp(-d * d * 1.6) * (0.75 + 0.25 * fbm2(x / 300.0, y / 300.0, 15, 3))
    h *= m
    renk = 0.84 + 0.05 * fbm2(x / 260.0, y / 260.0, 16, 4) + 0.05 * fbm2(x / 30.0, y / 30.0, 17, 3) + \
        0.03 * fbm2(x / 9.0, y / 9.0, 18, 2)
    renk += ck * m + 0.07 * yumusak(800.0, 2500.0, r)
    renk += 0.06 * np.exp(-(r / 32.0) ** 2)                                   # pistin çevresinde parlak "üfleme" halkası
    renk -= 0.05 * np.exp(-(np.hypot(x + 75.0, y - 0.0) / 28.0) ** 2)        # üs çevresinde çiğnenmiş toprak
    return h, np.clip(renk, 0.55, 1.0)


def mars_yukseklik(x, y):
    """Mars: düz bölge (r ≤ 90) tam 0; ötede kumul alanı (kuzeydoğu), mesalar, aşınmış kraterler, ufukta dağlar.
    Döndürür: yükseklik, renk çarpanı (RGB)"""
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    m = yumusak(ZEMIN["duz"], ZEMIN["duz"] + 80.0, r)
    h = 2.0 * fbm2(x / 150.0, y / 150.0, 21, 4) * yumusak(90, 300, r)
    h += 22.0 * fbm2(x / 700.0, y / 700.0, 22, 4) * yumusak(200, 1200, r)
    # kumullar: 165° yönünde (üs kümesinin arkasında), r 180–1050 m; rüzgâr 20°'den; asimetrik profil
    sektor = np.exp(-(acifark(a, math.radians(165.0)) / math.radians(38.0)) ** 2) * yumusak(170.0, 280.0, r) * \
        (1.0 - yumusak(850.0, 1100.0, r))
    w = math.radians(20.0)
    sx = x * math.cos(w) + y * math.sin(w) + 30.0 * fbm2(x / 220.0, y / 220.0, 23, 3)
    faz = (sx / 46.0) % 1.0
    profil = np.where(faz < 0.78, (faz / 0.78) ** 1.6, (1.0 - (faz - 0.78) / 0.22) ** 1.3)
    kumul = (3.5 + 3.0 * (0.5 + 0.5 * fbm2(x / 300.0, y / 300.0, 24, 3))) * profil * sektor
    h += kumul
    # mesalar: düz tepe, dik yamaç, etek, katmanlar
    katman = np.zeros_like(x)
    for cx, cy, R, H in MESALAR:
        aa = np.arctan2(y - cy, x - cx)
        rn = R * (1.0 + 0.22 * fbm2(np.cos(aa) * 2.0 + cx * 0.01, np.sin(aa) * 2.0 + cy * 0.01, 25, 3))
        d = np.hypot(x - cx, y - cy) / rn
        ucurum = 1.0 - yumusak(0.90, 1.02, d)
        etek = 1.0 - yumusak(1.0, 1.7, d)
        hm = H * (0.80 * ucurum + 0.20 * etek)
        h += hm
        katman += (ucurum > 0.02) * (ucurum < 0.98) * 1.0
    hk, ck = krater_etkisi(x, y, MARS_KRATERLERI, 0.55)
    h += hk
    alcak = 0.35 + 0.65 * yumusak(0.0, 1.2, acifark(a, math.pi))
    uzak = yumusak(1300.0, 2550.0, r) * (1.0 - 0.45 * yumusak(2750.0, 3000.0, r))
    sirt = fbm2(x / 900.0, y / 900.0, 26, 5, sirt=True)
    h += uzak * 305.0 * alcak * (0.30 + 0.70 * sirt)
    h *= m
    # renk: pas turuncusu taban, koyu bazalt lekeleri, koyu kumullar, mesa katmanları, açık toz
    t = 0.88 + 0.06 * fbm2(x / 220.0, y / 220.0, 27, 4) + 0.05 * fbm2(x / 30.0, y / 30.0, 28, 3) + \
        0.03 * fbm2(x / 9.0, y / 9.0, 30, 2)
    leke = yumusak(0.15, 0.45, fbm2(x / 140.0 + 5, y / 140.0 - 3, 29, 4)) * (0.4 + 0.6 * m)
    renk = np.stack([t * 0.96, t, t * 1.05], axis=-1)
    bazalt = np.array([0.58, 0.62, 0.74])
    renk = renk * (1 - 0.65 * leke[..., None]) + renk * bazalt * (0.65 * leke[..., None])
    kum = np.clip(kumul / 6.0, 0.0, 1.0) * sektor * m
    renk = renk * (1 - kum[..., None] * 0.6) + np.array([0.50, 0.50, 0.58]) * (kum[..., None] * 0.6)
    bant = 0.5 + 0.5 * np.sin(h / 9.0)
    renk = renk * (1 - 0.25 * katman[..., None]) + renk * (0.75 + 0.35 * bant[..., None]) * (0.25 * katman[..., None])
    renk = renk + ck[..., None] * 0.6 * m[..., None]
    renk += 0.06 * np.exp(-(r / 30.0) ** 2)[..., None]
    return h, np.clip(renk, 0.35, 1.0)


def regolit_dizisi(gezegen, n=2048, boy=16.0):
    """Zeminin ince dokusu (boy × boy m, döşenir): yükseklik (gürültü, mikro kraterler, çakıllar; Mars'ta rüzgâr
    dalgacıkları) ve renk. Döndürür: renk (sRGB), normal"""
    rng = np.random.default_rng(301 if gezegen == "ay" else 302)
    px = boy / n
    h = 0.012 * (gurultu(n, 4, 311, 5) - 0.5) + 0.004 * (gurultu(n, 48, 312, 3) - 0.5) + \
        0.0015 * (gurultu(n, 256, 313, 2) - 0.5)
    L = np.zeros((n, n), np.float32)
    ay = gezegen == "ay"

    def pencere(cx, cy, w):
        ys = (np.arange(int(cy) - w, int(cy) + w + 1)) % n
        xs = (np.arange(int(cx) - w, int(cx) + w + 1)) % n
        yy, xx = np.meshgrid(np.arange(int(cy) - w, int(cy) + w + 1) + 0.5 - cy,
                             np.arange(int(cx) - w, int(cx) + w + 1) + 0.5 - cx, indexing="ij")
        return np.ix_(ys, xs), yy, xx
    # mikro kraterler
    nk = 750 if ay else 200
    for k in range(nk):
        R = 0.025 * (1.0 - rng.random()) ** (-1.0 / 1.8)
        if R > (0.32 if ay else 0.22):
            continue
        Rp = R / px
        cx, cy = rng.random() * n, rng.random() * n
        w = int(2.6 * Rp) + 2
        ix, yy, xx = pencere(cx, cy, w)
        d = np.sqrt(xx * xx + yy * yy) / Rp
        f = 0.3 + 0.7 * rng.random()
        D, H = 0.11 * 2 * R * f, 0.025 * 2 * R * f
        hh = np.where(d < 1.0, -D + (D + H) * d * d, H * np.exp(-(d - 1.0) * 3.0)) * (1 - yumusak(2.0, 2.6, d))
        h[ix] += hh
        L[ix] += f * (0.025 * np.exp(-((d - 1.0) / 0.2) ** 2) - 0.015 * (d < 0.8))
    # çakıllar
    nc = 5000 if ay else 9000
    renkli = np.zeros((n, n), np.float32)
    for k in range(nc):
        R = (0.006 if ay else 0.008) * (1.0 - rng.random()) ** (-1.0 / 2.2)
        if R > (0.06 if ay else 0.10):
            continue
        Rp = max(R / px, 0.8)
        cx, cy = rng.random() * n, rng.random() * n
        w = int(1.6 * Rp) + 1
        ix, yy, xx = pencere(cx, cy, w)
        t = rng.random() * math.pi
        e = 0.55 + 0.45 * rng.random()
        u = xx * math.cos(t) + yy * math.sin(t)
        v = (-xx * math.sin(t) + yy * math.cos(t)) / e
        d = np.sqrt(u * u + v * v) / Rp
        tepe = np.sqrt(np.clip(1.0 - d * d, 0.0, 1.0))
        h[ix] = np.maximum(h[ix], h[ix] * (d >= 1) + (tepe * R * 0.7 + 0.002) * (d < 1))
        ton = (rng.random() - 0.35) * (0.25 if ay else 0.5)
        renkli[ix] = np.where(d < 1.0, ton, renkli[ix])
    if not ay:   # rüzgâr dalgacıkları (yamalar halinde)
        yy, xx = np.meshgrid(np.arange(n) * px, np.arange(n) * px, indexing="ij")
        yama_ = yumusak(0.55, 0.75, gurultu(n, 3, 321, 3))
        faz = (xx * 0.94 + yy * 0.34) / 0.22 + 3.0 * gurultu(n, 6, 322, 2)
        dalga = (0.5 + 0.5 * np.sin(2 * np.pi * faz)) ** 2
        h += 0.012 * dalga * yama_
        L += 0.05 * dalga * yama_
    g = gurultu(n, 6, 331, 4) - 0.5
    g2 = gurultu(n, 96, 332, 2) - 0.5
    if ay:
        base = 0.62 + 0.05 * g + 0.04 * g2 + L
        base = base + renkli
        renk = np.stack([base * 1.0, base * 0.975, base * 0.94], axis=-1)
    else:
        base = 0.92 + 0.07 * g + 0.05 * g2 + L
        tas = np.clip(-renkli * 2.0, 0.0, 1.0)
        acik = np.clip(renkli * 2.0, 0.0, 1.0)
        renk = np.stack([0.67 * base, 0.43 * base, 0.29 * base], axis=-1)
        renk = renk * (1 - tas[..., None]) + np.array([0.24, 0.19, 0.16]) * tas[..., None]
        renk = renk * (1 - acik[..., None] * 0.6) + np.array([0.78, 0.56, 0.40]) * acik[..., None] * 0.6
    return np.clip(renk, 0.0, 1.0).astype(np.float32), normal_dizisi(h.astype(np.float32) / px, 0.9)


def zemin_malz(gezegen):
    ad = "ay_regolit" if gezegen == "ay" else "mars_toprak"
    m = mat(ad, (0.8, 0.8, 0.8), rough=0.95)
    renk, nrm = REGOLIT[gezegen]
    tex(m, image(ad + "_renk", renk), "Base Color")
    tex(m, image(ad + "_normal", nrm, True), "Normal", 1.0)
    return m


def serit_agi(yollar, gen, u0, u1, periyot, z, adim=1.5):
    """Yollar boyunca düz çıkartma şeritleri (Catmull-Rom ile yumuşatılmış); UV: u0–u1 enine, v boyuna / periyot"""
    b = new_bm()
    uvl = b.loops.layers.uv.active
    for yol in yollar:
        P = [Vector((x, y, 0.0)) for x, y in yol]
        P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
        pts = []
        for i in range(1, len(P) - 2):
            p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
            n = max(2, int((p2 - p1).length / adim))
            for k in range(n):
                t = k / n
                pts.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t +
                                  (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
        pts.append(P[-2])
        L = 0.0
        once = None
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            nrm = Vector((-t.y, t.x, 0.0))
            if i > 0:
                L += (p - pts[i - 1]).length
            a = b.verts.new((p.x + nrm.x * gen / 2, p.y + nrm.y * gen / 2, z))
            c = b.verts.new((p.x - nrm.x * gen / 2, p.y - nrm.y * gen / 2, z))
            if once is not None:
                f = b.faces.new((once[1], c, a, once[0]))
                for lp in f.loops:
                    if lp.vert in (a, once[0]):
                        uu = u0
                    else:
                        uu = u1
                    vv = (L if lp.vert in (a, c) else once[2]) / periyot
                    lp[uvl].uv = (uu, vv)
            once = (a, c, L)
    return b


def krater_cikartma_dizisi(gezegen, n=512):
    """Düz bölgedeki küçük kraterler için çıkartma atlası (u 0–0,5 taze, 0,5–1 eski krater): karo kenarı 2,6 R;
    renk (çanak koyu, kenar ve püskürtü açık), alfa (2,3 R'de söner), normal (çanak + kenar). Döndürür: renk, normal"""
    rng = np.random.default_rng(351 if gezegen == "ay" else 352)
    out = np.zeros((n, 2 * n, 4), np.float32)
    hh = np.zeros((n, 2 * n), np.float32)
    yy, xx = np.meshgrid((np.arange(n) + 0.5) / n * 2.6 - 1.3, (np.arange(n) + 0.5) / n * 2.6 - 1.3, indexing="ij")
    th = np.arctan2(yy, xx)
    for k, (D, H, isin) in enumerate(((0.36, 0.08, 1.0), (0.16, 0.035, 0.35))):
        bozuk = 1.0 + 0.06 * np.sin(3 * th + k) + 0.04 * np.sin(7 * th + 2 * k)
        d = np.sqrt(xx * xx + yy * yy) / bozuk
        h = np.where(d < 1.0, -D + (D + H) * d * d, H * np.exp(-(d - 1.0) * 3.2))
        h += 0.012 * (gurultu(n, 16, 360 + k, 3) - 0.5)
        a = 1.0 - yumusak(1.45, 1.95 if k == 0 else 1.75, d)
        a *= 0.85 if gezegen == "ay" else 0.75
        L = 0.62 - 0.08 * (d < 0.9) * (1 - d) + isin * (0.10 * np.exp(-((d - 1.0) / 0.12) ** 2) +
                                                      0.05 * np.exp(-np.maximum(d - 1.0, 0) / 0.35) * (d > 1))
        ray = 1.0 + isin * 0.25 * np.maximum(0, np.cos(th * 9 + 1.3)) ** 6 * (d > 1.0) * np.exp(-(d - 1.0) / 0.4)
        L = L * ray
        if gezegen == "ay":
            renk = np.stack([L, L * 0.975, L * 0.94], axis=-1)
        else:
            renk = np.stack([L * 1.05, L * 0.63, L * 0.40], axis=-1)
        out[:, k * n:(k + 1) * n, :3] = renk
        out[:, k * n:(k + 1) * n, 3] = a
        hh[:, k * n:(k + 1) * n] = h * n / 2.6
    return out, normal_dizisi(hh, 1.0)


def kucuk_krater_yerleri(gezegen):
    """Düz bölgede küçük krater çıkartmaları: (x, y, çap, dönüş, tür); pistten (r < 15) ve üs kümesinden uzak"""
    rng = np.random.default_rng(371 if gezegen == "ay" else 372)
    out = []
    while len(out) < (48 if gezegen == "ay" else 26):
        D = 1.4 * (1.0 - rng.random()) ** (-1.0 / 1.5)
        if D > 9.0:
            continue
        r = math.sqrt(rng.uniform(17.0 ** 2, (ZEMIN["duz"] - 2.0 - D) ** 2))
        a = rng.uniform(0, 2 * math.pi)
        x, y = r * math.cos(a), r * math.sin(a)
        if x < -44.0 and abs(y) < 56.0:
            continue
        if any(math.hypot(x - q[0], y - q[1]) < (D + q[2]) * 0.6 for q in out):
            continue
        out.append((x, y, D, rng.uniform(0, 360), 0 if rng.random() < 0.45 else 1))
    return out


def krater_cikartmalari(gezegen):
    m = mat("krater", (0.6, 0.6, 0.6), rough=0.95, alpha=1.0)
    renk, nrm = KRATER_CIK[gezegen]
    tex(m, image("krater_renk_" + gezegen, renk), "Base Color", alpha="BLEND")
    tex(m, image("krater_normal_" + gezegen, nrm, True), "Normal", 1.0)
    b = new_bm()
    uvl = b.loops.layers.uv.active
    for x, y, D, rot, tur in kucuk_krater_yerleri(gezegen):
        yari = 1.3 * D / 2.0
        T = Tr(x, y, ZEMIN["iz_z"] - 0.002) @ Rz(rot)
        q = [b.verts.new(T @ Vector((sx * yari, sy * yari, 0.0))) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = b.faces.new(q)
        for lp, (u, v) in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            lp[uvl].uv = (0.5 * tur + 0.5 * u * 0.998 + 0.001, v)
    me = bpy.data.meshes.new(gezegen + "_kucuk_kraterler")
    b.to_mesh(me)
    b.free()
    me.materials.append(m)
    o = bpy.data.objects.new(gezegen + "_kucuk_kraterler", me)
    bpy.context.collection.objects.link(o)
    return o


def make_zemin(gezegen):
    """Zemin ağı (köşe rengi COLOR_0) ve iz şeritleri; iki nesne"""
    x, y, halka = zemin_koseleri()
    h, renk = (ay_yukseklik if gezegen == "ay" else mars_yukseklik)(x, y)
    if renk.ndim == 1:
        renk = np.stack([renk, renk * 0.99, renk * 0.97], axis=-1)
    h = np.where(np.hypot(x, y) <= ZEMIN["duz"] + 1e-6, 0.0, h)
    V = np.stack([x, y, h], axis=-1)
    F = zemin_yuzleri(halka)
    ad = gezegen + "_zemin"
    me = bpy.data.meshes.new(ad)
    me.from_pydata(V.tolist(), [], F)
    me.update()
    uv = me.uv_layers.new(name="UVMap")
    lv = np.zeros(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", lv)
    k = ZEMIN["karo"]
    uvs = np.stack([x[lv] / k, y[lv] / k], axis=-1)
    uv.data.foreach_set("uv", uvs.ravel())
    ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.concatenate([renk, np.ones((len(x), 1))], axis=1).astype(np.float32).ravel())
    me.color_attributes.active_color = ca
    for poly in me.polygons:
        poly.use_smooth = True
    me.materials.append(zemin_malz(gezegen))
    o = bpy.data.objects.new(ad, me)
    bpy.context.collection.objects.link(o)
    r = np.hypot(x, y)
    uz = r > 400.0
    el = np.degrees(np.arctan2(h[uz], r[uz]))
    az = np.degrees(np.arctan2(y[uz], x[uz])) % 360.0
    ufuk = []
    for k in range(16):
        a0 = 22.5 * k
        sec = np.abs((az - a0 + 180.0) % 360.0 - 180.0) <= 11.25
        ufuk.append({"yon_godot": godot_yon(kutupsal(1.0, a0)), "en_yuksek_aci_derece": round(float(el[sec].max()), 2)})
    halka_90_150 = (r > ZEMIN["duz"]) & (r <= 150.0)
    BILGI[ad] = {"en_yuksek": float(h.max()), "en_alcak": float(h.min()), "kose": len(x), "halka": len(halka),
                 "ufuk": ufuk, "ufuk_en_yuksek": round(float(el.max()), 2),
                 "sapma_90_150": round(float(np.abs(h[halka_90_150]).max()), 3)}
    # izler
    m = mat("iz", (0.3, 0.3, 0.3), rough=0.95, alpha=1.0)
    tex(m, image("iz_renk_" + gezegen, IZ_SERIT[gezegen][0]), "Base Color", alpha="BLEND")
    tex(m, image("iz_normal_" + gezegen, IZ_SERIT[gezegen][1], True), "Normal", 1.0)
    b = serit_agi(TEKER_YOLLARI, 3.4, 0.0, 0.5, 2.8, ZEMIN["iz_z"])
    b2 = serit_agi(AYAK_YOLLARI, 0.8, 0.5, 1.0, 2.8, ZEMIN["iz_z"] + 0.001)
    me2 = bpy.data.meshes.new(gezegen + "_izler")
    b.to_mesh(me2)
    b.free()
    me3 = bpy.data.meshes.new("gecici")
    b2.to_mesh(me3)
    b2.free()
    bm = bmesh.new()
    bm.from_mesh(me2)
    bm.from_mesh(me3)
    bm.to_mesh(me2)
    bm.free()
    bpy.data.meshes.remove(me3)
    me2.materials.append(m)
    o2 = bpy.data.objects.new(gezegen + "_izler", me2)
    bpy.context.collection.objects.link(o2)
    return [o, o2, krater_cikartmalari(gezegen)]


def kaya_dizisi(gezegen, n=512):
    """Kaya dokusu (karo 1 m): Ay'da açık gri breş (koyu ve açık kırıntılar), Mars'ta koyu bazalt (gözenekler);
    döndürür renk, normal"""
    rng = np.random.default_rng(401 if gezegen == "ay" else 402)
    g = gurultu(n, 8, 411, 5) - 0.5
    g2 = gurultu(n, 64, 412, 3) - 0.5
    idx, f1, f2 = voronoi(n, 14, 413)
    ton = rng.random(14 * 14)[idx]
    kenar = np.clip(1.0 - (f2 - f1) / 2.0, 0.0, 1.0)
    h = 0.5 * g + 0.25 * g2 + 0.15 * ton - 0.3 * kenar
    if gezegen == "ay":
        L = 0.56 + 0.08 * g + 0.06 * g2 + 0.05 * (ton - 0.5)
        renk = np.stack([L, L * 0.985, L * 0.965], axis=-1)
    else:
        goz = np.zeros((n, n), np.float32)
        yy, xx = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
        for k in range(120):
            cx, cy, R = rng.random() * n, rng.random() * n, 1.0 + 3.0 * rng.random()
            d = np.sqrt(((xx - cx + n / 2) % n - n / 2) ** 2 + ((yy - cy + n / 2) % n - n / 2) ** 2)
            goz = np.maximum(goz, np.clip(1.0 - d / R, 0.0, 1.0))
        h -= 0.6 * goz
        L = 0.62 + 0.08 * g + 0.05 * g2 + 0.06 * (ton - 0.5) - 0.25 * goz
        renk = np.stack([L, L * 0.96, L * 0.93], axis=-1)
    return np.clip(renk, 0, 1).astype(np.float32), normal_dizisi(h.astype(np.float32), 3.0)


KAYALAR = [("01", 0.22, 0.30, 3), ("02", 0.35, 0.45, 3), ("03", 0.55, 0.80, 3), ("04", 0.80, 1.10, 3),
           ("05", 1.10, 1.40, 4), ("06", 1.70, 2.40, 4), ("07", 2.40, 3.20, 4), ("08", 3.80, 5.00, 4)]


def kaya_agi(gezegen, ad, boy, gen, alt, tohum):
    """Kaya: bozulmuş ikosfer, rastgele düzlemlerle kesilmiş yüzler (köşeli), düzleşmiş taban. Orijin zemin
    çizgisinde: kaya boyunun %12'si zeminin altında. Köşe rengi: üst yüzlerde toz"""
    import mathutils.noise as mn
    mn.seed_set(tohum)
    rng = np.random.default_rng(tohum)
    b = new_bm()
    bmesh.ops.create_icosphere(b, subdivisions=alt, radius=1.0)
    sx, sy, sz = 1.0, 0.65 + 0.35 * rng.random(), 0.45 + 0.35 * rng.random()
    if gezegen == "mars":
        sz *= 0.9
    duzlemler = []
    for k in range(int(rng.integers(8, 14))):
        nv = Vector(rng.normal(0, 1, 3))
        nv.z = abs(nv.z) * 0.9 - 0.15
        nv.normalize()
        duzlemler.append((nv, 0.50 + 0.35 * rng.random()))
    kose = 1.0 if gezegen == "mars" else 0.85
    for v in b.verts:
        p = v.co.normalized()
        r = 1.0 + 0.22 * mn.noise(p * 1.2) + 0.10 * mn.noise(p * 2.8 + Vector((5, 1, 2))) + \
            0.035 * mn.noise(p * 7.0 + Vector((2, 7, 3)))
        q = Vector((p.x * r * sx, p.y * r * sy, p.z * r * sz))
        for nv, d in duzlemler:
            t = q.dot(nv) - d
            if t > 0:
                q -= nv * t * kose
        if q.z < -0.35 * sz:
            q.z = -0.35 * sz + (q.z + 0.35 * sz) * 0.25
        v.co = q
    zs = [v.co.z for v in b.verts]
    z0, z1 = min(zs), max(zs)
    xs = [v.co.x for v in b.verts]
    olcek = boy / (z1 - z0)
    olcek_x = gen / (max(xs) - min(xs)) / olcek
    for v in b.verts:
        v.co = Vector((v.co.x * olcek * olcek_x, v.co.y * olcek * olcek_x, (v.co.z - z0) * olcek - 0.12 * boy))
    m = bpy.data.materials.get("kaya") or mat("kaya", (0.6, 0.6, 0.6), rough=0.9)
    if m.node_tree.nodes.get("Image Texture") is None:
        tex(m, image("kaya_renk", KAYA[gezegen][0]), "Base Color")
        tex(m, image("kaya_normal", KAYA[gezegen][1], True), "Normal", 1.0)
    b.normal_update()
    uv_box(b, b.loops.layers.uv.active, 1.0)
    shade(b, 38)
    me = bpy.data.meshes.new(ad)
    b.to_mesh(me)
    b.free()
    me.materials.append(m)
    nrm = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("normal", nrm)
    nrm = nrm.reshape(-1, 3)
    nz = nrm[:, 2]
    toz = np.clip((nz - 0.15) / 0.6, 0.0, 1.0)[:, None]
    # oyuk (komşu ortalamasına göre içeri çökmüş köşeler) koyulaşır
    co = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    ek = np.zeros(len(me.edges) * 2, np.int64)
    me.edges.foreach_get("vertices", ek)
    ek = ek.reshape(-1, 2)
    top = np.zeros_like(co)
    say = np.zeros(len(co))
    np.add.at(top, ek[:, 0], co[ek[:, 1]])
    np.add.at(top, ek[:, 1], co[ek[:, 0]])
    np.add.at(say, ek[:, 0], 1)
    np.add.at(say, ek[:, 1], 1)
    fark = top / np.maximum(say, 1)[:, None] - co
    boy_k = np.linalg.norm(co[ek[:, 0]] - co[ek[:, 1]], axis=1).mean()
    oyuk = np.clip((fark * nrm).sum(axis=1) / (boy_k * 0.35), 0.0, 1.0)[:, None]
    if gezegen == "ay":
        yan, ust = np.array([0.80, 0.80, 0.80]), np.array([1.0, 0.99, 0.97])
    else:
        yan, ust = np.array([0.50, 0.43, 0.39]), np.array([1.0, 0.66, 0.46])
    c = (yan * (1 - toz) + ust * toz) * (1.0 - 0.45 * oyuk)
    ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.concatenate([c, np.ones((len(c), 1))], axis=1).astype(np.float32).ravel())
    me.color_attributes.active_color = ca
    o = bpy.data.objects.new(ad, me)
    bpy.context.collection.objects.link(o)
    return o


def make_kayalar(gezegen):
    out = []
    x = 0.0
    for k, (no, boy, gen, alt) in enumerate(KAYALAR):
        o = kaya_agi(gezegen, "%s_kaya_%s" % (gezegen, no), boy, gen, alt, 500 + 17 * k + (0 if gezegen == "ay" else 7))
        o.location = (x + gen / 2, 0.0, 0.0)
        x += gen + 1.0
        out.append(o)
    return out


def buyut2(a):
    """Eşdikdörtgen diziyi iki kat büyütür (çift doğrusal; boylamda sarar)"""
    h, w = a.shape
    y = (np.arange(2 * h) + 0.5) / 2 - 0.5
    x = (np.arange(2 * w) + 0.5) / 2 - 0.5
    y0 = np.clip(np.floor(y).astype(int), 0, h - 1)
    y1 = np.clip(y0 + 1, 0, h - 1)
    fy = np.clip(y - y0, 0, 1)
    x0 = np.floor(x).astype(int)
    fx = x - x0
    x1 = (x0 + 1) % w
    x0 = x0 % w
    a0 = a[y0][:, x0] * (1 - fx) + a[y0][:, x1] * fx
    a1 = a[y1][:, x0] * (1 - fx) + a[y1][:, x1] * fx
    return a0 * (1 - fy)[:, None] + a1 * fy[:, None]


def dunya_dizisi(w=2048, h=1024):
    """Dünya dokusu (eşdikdörtgen): okyanuslar (kıyıda açık), kıtalar (enleme ve neme göre çöl, orman, bozkır,
    tundra, dağlar), kutup buzulları, bulut girdapları (alan bükmeli gürültü). Gürültü küre üstünde (dikişsiz);
    kıtalar tam çözünürlükte, nem ve bulutlar yarım çözünürlükte hesaplanıp büyütülür"""
    def kure_izgara(ww, hh):
        lon = (np.arange(ww) + 0.5) / ww * 2 * np.pi - np.pi
        lat = np.pi / 2 - (np.arange(hh) + 0.5) / hh * np.pi
        LAT, LON = np.meshgrid(lat, lon, indexing="ij")
        return LAT, np.cos(LAT) * np.cos(LON), np.cos(LAT) * np.sin(LON), np.sin(LAT)
    LAT2, X, Y, Z = kure_izgara(w, h)
    kita = fbm3(X * 1.4, Y * 1.4, Z * 1.4, 601, 8, 0.55) + 0.25 * fbm3(X * 0.6, Y * 0.6, Z * 0.6, 602, 2)
    _, X2, Y2, Z2 = kure_izgara(w // 2, h // 2)
    nem = buyut2(fbm3(X2 * 2.2 + 3, Y2 * 2.2, Z2 * 2.2, 603, 4))
    qx, qy, qz = (fbm3(X2 * 2, Y2 * 2, Z2 * 2, 604, 3), fbm3(X2 * 2 + 5, Y2 * 2, Z2 * 2, 605, 3),
                  fbm3(X2 * 2, Y2 * 2 + 5, Z2 * 2, 606, 3))
    bulut = buyut2(fbm3(X2 * 3 + 1.6 * qx, Y2 * 3 + 1.6 * qy, Z2 * 3 + 1.6 * qz, 607, 6, 0.55))
    ince = gurultu(h, 32, 608, 3, m=w) - 0.5
    al = np.abs(np.degrees(LAT2))
    esik = 0.12
    kara = yumusak(esik - 0.004, esik + 0.004, kita)
    kiyi = np.clip(1.0 - np.abs(kita - esik) / 0.06, 0.0, 1.0) * (1 - kara)
    okyanus = np.array([0.02, 0.07, 0.20]) * (1 - kiyi[..., None]) + np.array([0.05, 0.22, 0.36]) * kiyi[..., None]
    col_c = np.array([0.74, 0.62, 0.42])
    col_o = np.array([0.12, 0.27, 0.09])
    col_b = np.array([0.44, 0.45, 0.24])
    col_t = np.array([0.42, 0.40, 0.36])
    col_r = np.array([0.33, 0.29, 0.24])
    col_i = np.array([0.93, 0.95, 0.97])
    col = col_o * np.clip(nem + 0.5, 0, 1)[..., None] + col_b * np.clip(0.5 - nem, 0, 1)[..., None]
    col_d = (yumusak(10.0, 18.0, al) * (1 - yumusak(30.0, 40.0, al)) * yumusak(0.12, -0.08, nem))[..., None]
    col = col * (1 - col_d) + col_c * col_d
    col = col * (1 - yumusak(48.0, 60.0, al)[..., None]) + col_t * yumusak(48.0, 60.0, al)[..., None]
    dag = np.clip((kita - 0.45) * 3.0, 0, 1)[..., None]
    col = col * (1 - dag * 0.5) + col_r * dag * 0.5
    col = col * (0.85 + 0.3 * (ince[..., None] + 0.5))
    col = okyanus * (1 - kara[..., None]) + col * kara[..., None]
    buz = yumusak(64.0, 72.0, al + 24.0 * ince)
    col = col * (1 - buz[..., None]) + col_i * buz[..., None]
    bl = yumusak(0.05, 0.42, bulut + 0.12 * np.cos(np.radians(al) * 6.0) - 0.06) * 0.95
    col = col * (1 - bl[..., None]) + np.array([0.96, 0.96, 0.97]) * bl[..., None]
    return np.clip(col, 0, 1).astype(np.float32)


def make_dunya():
    """Dünya: yarıçapı 1 küre (eşdikdörtgen UV, kuzey kutbu +Z / Godot +Y) ve atmosfer halkası (Godot'da XY
    düzleminde, +Z'ye bakar: oyun kameraya çevirir)"""
    m = mat("dunya", (0.3, 0.4, 0.6), rough=0.65)
    tex(m, image("dunya_renk", DUNYA_DOKU), "Base Color")
    prof = [(math.sin(math.pi * k / 48), -math.cos(math.pi * k / 48)) for k in range(49)]
    prof[0], prof[-1] = (0.0, -1.0), (0.0, 1.0)
    b = lathe(prof, 96, uv=lambda r, z, a: (a, 0.5 + math.asin(max(-1.0, min(1.0, z))) / math.pi))
    md = Model("ay_dunya")
    md.add(b, m, None, 60)
    o = md.finish()
    ma = mat("atmosfer", (0.35, 0.55, 1.0), rough=1.0, emit=(0.35, 0.55, 1.0), strength=2.0, two_sided=True, alpha=1.0)
    a_ = np.zeros((4, 128, 4), np.float32)
    u = (np.arange(128) + 0.5) / 128
    a_[..., 0], a_[..., 1], a_[..., 2] = 0.45, 0.65, 1.0
    a_[..., 3] = np.interp(u, [0.0, 0.11, 0.22, 0.50, 1.0], [0.0, 0.38, 0.26, 0.07, 0.0])[None, :]
    tex(ma, image("atmosfer_doku", a_), "Base Color", alpha="BLEND", emit_strength=2.0)
    radii = [0.985, 1.0, 1.012, 1.035, 1.065, 1.10]
    b = new_bm()
    uvl = b.loops.layers.uv.active
    n = 128
    halkalar = [[b.verts.new((r * math.cos(2 * math.pi * j / n), 0.0, r * math.sin(2 * math.pi * j / n)))
                 for j in range(n)] for r in radii]
    for k in range(len(radii) - 1):
        for j in range(n):
            j1 = (j + 1) % n
            f = b.faces.new((halkalar[k][j], halkalar[k + 1][j], halkalar[k + 1][j1], halkalar[k][j1]))
            for lp in f.loops:
                rr = lp.vert.co.length
                lp[uvl].uv = ((rr - 0.985) / (1.10 - 0.985), 0.5)
    b.normal_update()
    for f in b.faces:
        if f.normal.y > 0:
            f.normal_flip()
    me = bpy.data.meshes.new("ay_dunya_atmosfer")
    b.to_mesh(me)
    b.free()
    me.materials.append(ma)
    o2 = bpy.data.objects.new("ay_dunya_atmosfer", me)
    bpy.context.collection.objects.link(o2)
    return [o, o2]


def yildiz_dokusu(yol, w=4096, h=2048):
    """Eşdikdörtgen yıldız alanı: güç yasası parlaklık, renk sıcaklığı, kutuplara doğru yatayda uzayan (küre
    üstünde yuvarlak) yıldızlar, birkaç parlak yıldızda hale; galaksi düzleminde (ekvatora 62° eğik) silik,
    düğümlü, toz şeritli Samanyolu ve yoğunlaşan yıldızlar. sRGB 8 bit PNG"""
    rng = np.random.default_rng(701)
    img = np.zeros((h, w, 3), np.float32)
    # galaksi düzlemi
    gk = Vector((math.cos(math.radians(62)) * math.cos(math.radians(30)), math.cos(math.radians(62)) * math.sin(math.radians(30)),
                 math.sin(math.radians(62)))).normalized()
    gm = Vector((1, 0, 0))
    gm = (gm - gk * gm.dot(gk)).normalized()
    hw, hh = w // 2, h // 2
    lon = (np.arange(hw) + 0.5) / hw * 2 * np.pi - np.pi
    lat = np.pi / 2 - (np.arange(hh) + 0.5) / hh * np.pi
    LAT, LON = np.meshgrid(lat, lon, indexing="ij")
    X, Y, Z = np.cos(LAT) * np.cos(LON), np.cos(LAT) * np.sin(LON), np.sin(LAT)
    gb = np.arcsin(np.clip(X * gk.x + Y * gk.y + Z * gk.z, -1, 1))
    merkez = np.arccos(np.clip(X * gm.x + Y * gm.y + Z * gm.z, -1, 1))
    dug = fbm3(X * 5, Y * 5, Z * 5, 702, 6, 0.62)
    toz = fbm3(X * 9 + 2, Y * 9, Z * 9, 703, 5, 0.6)
    kalinlik = np.radians(7.5) * (1.0 + 0.40 * dug)
    serit = np.exp(-(gb / kalinlik) ** 2) * (0.55 + 2.2 * np.exp(-(merkez / np.radians(24.0)) ** 2))
    serit *= np.clip(0.55 + 1.1 * (dug + 0.1), 0.05, 1.8) ** 1.3
    serit *= 1.0 - 0.85 * yumusak(0.0, 0.30, toz) * np.exp(-(gb / np.radians(3.0)) ** 2)
    parilti = np.repeat(np.repeat(serit, 2, axis=0), 2, axis=1)
    parilti = bulanik(parilti, 1)
    sicak = np.exp(-(np.repeat(np.repeat(merkez, 2, axis=0), 2, axis=1) / np.radians(35.0)) ** 2)[..., None]
    img += parilti[..., None] * (np.array([0.020, 0.021, 0.024]) * (1 - sicak) + np.array([0.030, 0.026, 0.020]) * sicak)
    # yıldızlar: kürede düzgün + galaksi düzleminde yoğunlaşan
    n1, n2 = 26000, 22000
    z = rng.uniform(-1, 1, n1)
    lo = rng.uniform(-np.pi, np.pi, n1)
    la = np.arcsin(z)
    # galaksi düzlemine yakın ek yıldızlar
    t = rng.uniform(0, 2 * np.pi, n2)
    b_ = rng.normal(0, np.radians(7.0), n2)
    e1 = gm
    e2 = gk.cross(gm)
    P = (np.outer(np.cos(t) * np.cos(b_), e1) + np.outer(np.sin(t) * np.cos(b_), e2) + np.outer(np.sin(b_), gk))
    la = np.concatenate([la, np.arcsin(np.clip(P[:, 2], -1, 1))])
    lo = np.concatenate([lo, np.arctan2(P[:, 1], P[:, 0])])
    n = len(la)
    parlak = 0.010 * (1.0 - rng.random(n)) ** (-1.0 / 1.25)
    parlak = np.minimum(parlak, 2.5)
    T = rng.choice([0, 1, 2, 3, 4], n, p=[0.10, 0.30, 0.30, 0.20, 0.10])
    renkler = np.array([[0.72, 0.82, 1.00], [0.92, 0.95, 1.00], [1.00, 0.97, 0.90], [1.00, 0.86, 0.68],
                        [1.00, 0.70, 0.52]])
    doy = np.clip(parlak * 2.0, 0.25, 1.0)[:, None]
    rgb = renkler[T] * doy + (1 - doy)
    px = (lo + np.pi) / (2 * np.pi) * w
    py = (np.pi / 2 - la) / np.pi * h
    sig = 0.45 + 0.35 * np.clip(np.log10(parlak / 0.01) / 2.5, 0, 1)
    for k in range(n):
        s_ = sig[k]
        sx = min(s_ / max(math.cos(la[k]), 0.02), 120.0)
        wx, wy = int(3 * sx) + 1, int(3 * s_) + 1
        cx, cy = px[k], py[k]
        xs = np.arange(int(cx) - wx, int(cx) + wx + 1)
        ys = np.arange(max(int(cy) - wy, 0), min(int(cy) + wy + 1, h))
        if len(ys) == 0:
            continue
        g = np.exp(-(((xs + 0.5 - cx) / sx) ** 2)[None, :] / 2 - (((ys + 0.5 - cy) / s_) ** 2)[:, None] / 2)
        g *= parlak[k] / (2 * math.pi * s_ * s_) * 2.2
        img[np.ix_(ys, xs % w)] += g[..., None] * rgb[k]
        if parlak[k] > 0.9:   # hale
            s2, sx2 = s_ * 2.5, sx * 2.5
            wx2, wy2 = int(3 * sx2) + 1, int(3 * s2) + 1
            xs = np.arange(int(cx) - wx2, int(cx) + wx2 + 1)
            ys = np.arange(max(int(cy) - wy2, 0), min(int(cy) + wy2 + 1, h))
            g = np.exp(-(((xs + 0.5 - cx) / sx2) ** 2)[None, :] / 2 - (((ys + 0.5 - cy) / s2) ** 2)[:, None] / 2)
            img[np.ix_(ys, xs % w)] += (g * 0.025 * parlak[k])[..., None] * rgb[k]
    # sRGB'ye çevir, silik parıltıda titreşim (8 bit bantlaşmasın)
    img = np.clip(img, 0, 1)
    srgb = np.where(img <= 0.0031308, img * 12.92, 1.055 * np.power(img, 1 / 2.4) - 0.055)
    dither = (rng.random((h, w, 1)) - 0.5) / 255.0 * (srgb.max(axis=2, keepdims=True) > 1.5 / 255.0)
    srgb = np.clip(srgb + dither, 0, 1)
    out = bpy.data.images.new("uzay_yildizlar", w, h, alpha=False)
    out.pixels.foreach_set(np.ascontiguousarray(np.concatenate([srgb[::-1], np.ones((h, w, 1))], axis=2),
                                                dtype=np.float32).ravel())
    os.makedirs(os.path.dirname(os.path.abspath(yol)), exist_ok=True)
    out.filepath_raw = os.path.abspath(yol)
    out.file_format = "PNG"
    out.save()
    bpy.data.images.remove(out)
    BILGI["yildiz_sayisi"] = int(n)
    print("YILDIZ DOKUSU:", os.path.abspath(yol), "%d yıldız" % n)


def zemin_uret_listeleri():
    global AY_KRATERLERI, MARS_KRATERLERI
    if AY_KRATERLERI is None:
        AY_KRATERLERI = krater_listesi(801, 700, 7.0, 230.0, 2.3, [(560.0, 420.0, 210.0, 70.0, 14.0, 1.0),
                                                                   (-260.0, -820.0, 300.0, 85.0, 16.0, 0.8),
                                                                   (420.0, -260.0, 95.0, 34.0, 7.0, 1.0)])
    if MARS_KRATERLERI is None:
        MARS_KRATERLERI = krater_listesi(802, 160, 10.0, 260.0, 2.2, [(-700.0, 620.0, 240.0, 60.0, 12.0, 0.7)])


def zemin_uret(gezegen):
    zemin_uret_listeleri()
    reset()
    export(make_zemin(gezegen), gezegen + "_zemin.glb", jpeg=True, renk=True)
    reset()
    export(make_kayalar(gezegen), gezegen + "_kayalar.glb", renk=True)


# ================================================================== BİLGİ DOSYALARI
def dosya_bilgisi(f, **ek):
    sb = SINIR[f]
    d = {"dosya": f, "ucgen": UCGEN[f], "bayt": BOYUT[f], "sinir_kutusu": sb, "malzemeler": MALZ[f],
         "boyut": [round(sb["max"][k] - sb["min"][k], 3) for k in range(3)]}
    if f in NESNE:
        d["nesneler"] = NESNE[f]
    d.update(ek)
    return d


def roket_bilgi_yaz():
    hero = UCGEN["roket_govde_lod0.glb"] + UCGEN["roket_motor_lod0.glb"]
    s = AYAK_S
    # fiziğin feet() sırası (gövde ekseni = Blender ekseni) → Godot
    ayaklar = [godot((s, s, AYAK_Z)), godot((-s, s, AYAK_Z)), godot((-s, -s, AYAK_Z)), godot((s, -s, AYAK_Z))]
    yon_ad = {0.0: "+X", 90.0: "-Z", 180.0: "-X", 270.0: "+Z"}
    rcs = []
    for r in BILGI["rcs"]:
        p, d = Vector(r["cikis"]), Vector(r["yon"]).normalized()
        tork = p.cross(-d)           # fizik gövde ekseninde, birim itki başına (N·m / N)
        rcs.append({"dortlu": yon_ad[r["dortlu"]], "meme": r["meme"], "cikis": godot(p), "yon": godot_yon(d),
                    "tork_fizik": [round(tork.x, 4) + 0.0, round(tork.y, 4) + 0.0, round(tork.z, 4) + 0.0]})
    led = [godot(kutupsal(R_UST + 0.009, a, LED["z"])) for a in BACAK_ACILARI]
    # yalpanın en uç hâlinde (iki eksen birden 0,14 rad) çan dudağının en alt noktası
    eg = math.atan(math.sqrt(2.0) * math.sin(YALPA_MAKS))
    dudak_y = Z_MOTOR - NOZUL_BOY * math.cos(eg) - (NOZUL_R + 0.014) * math.sin(eg)
    kam_konum = (0.74, 0.13, SENSOR["z0"] - 0.03)
    kam_yon = Vector((math.sin(math.radians(15)), 0.0, -math.cos(math.radians(15))))
    bilgi = {
        "aciklama": "Godot koordinatı (modelin yereli): +Y gövde ekseni (burun), X ve Z yanlar; metre. Oyun "
                    "(core/nnsim-godot/src/spaceport.rs) poz karesindeki 'gövdenin yan ekseni'ni modelin yerel X'ine, "
                    "'gövdenin ekseni'ni yerel Y'sine koyar, yerel Z = X × Y. Fiziğin gövde ekseni (x, y, z yukarı) "
                    "Godot'da (x, z, −y)'dir (uzay.rs g3). Bütün konumlar bu yerel eksende, orijin ağırlık merkezi "
                    "(fizik gövdesinin konumu). Üretici: tools/blender/uzay_varliklari.py",
        "fizik": {"kaynak": "core/nnsim-physics/src/rocket.rs (RocketParams::lander)", "yaricap": 1.4, "boy": 4.5,
                  "leg_spread": AYAK_R, "leg_drop": -AYAK_Z, "belly_drop": -KARIN_Z, "engine_offset": MOTOR_KOLU,
                  "gimbal_max_rad": YALPA_MAKS,
                  "not": "Fizikte motor itkisi ağırlık merkezinin 1,6 m altındaki bir noktaya uygulanır (engine_offset: "
                         "yalnızca tork kolu). Modelde görünen yalpa noktası 0,9 m aşağıda, motor yuvasının ortasındadır; "
                         "çan çıkışı fizikteki karın noktasıyla (belly_drop 1,5) aynı yükseklikte"},
        "dosyalar": {
            "govde_lod0": dosya_bilgisi("roket_govde_lod0.glb", orijin="ağırlık merkezi",
                                        not_="motor çanı ve alev ayrı dosyalarda; ayak tabanları en alt noktalar "
                                             "(y = −2,10); bacaklar dışında hiçbir parça y = −1,5'in altına inmez"),
            "motor_lod0": dosya_bilgisi("roket_motor_lod0.glb", orijin="yalpa noktası (pimlerin ekseni ±X'te)",
                                        govdede_konum=godot(YALPA),
                                        not_="çan −Y'ye sarkar; çıkış düzlemi y = −0,60; yalpa noktasının üstünde (gövdenin "
                                             "motor yuvası içinde) yanma odası, enjektör kubbesi ve yakıt girişleri"),
            "lod1": dosya_bilgisi("roket_lod1.glb", orijin="ağırlık merkezi",
                                  not_="kalabalık (MultiMesh) için; motor çanı yalpa 0'da gövdeyle birleşik; çan çıkışı "
                                       "y = −1,50; LED 4 küçük dörtgen"),
            "alev": dosya_bilgisi("roket_alev.glb", orijin="çan çıkışının ortası", boy=1.0, taban_capi=2 * NOZUL_R,
                                  not_="−Y'ye uzanır; iç içe üç kabuk (çekirdek 0,78 m, orta 0,92 m, dış 1,0 m), tek "
                                       "malzeme 'alev' (ışıyan, alfa BLEND, iki yüzlü, UV atlası). Oyun boyunu gazla "
                                       "ölçekler (scale.y); taban çapı çan çıkışıyla aynı kalır"),
            "bacak_izi": dosya_bilgisi("roket_bacak_izi.glb", orijin="izin ortası (motorun altı); çıkartma y = +0,002",
                                       not_="6 × 6 m; ortada yanık, (±1,697, ±1,697)'de dört ayak tabanı izi. Roketin "
                                            "indiği yere, yaw'ıyla döndürülerek konur; pistte y = 0,012'ye, regolitte "
                                            "y = 0,003'e. Malzeme 'iz' (alfa BLEND)"),
        },
        "yalpa_noktasi": godot(YALPA),
        "nozul_cikisi": {"govdede": godot((0, 0, KARIN_Z)), "motorda": [0.0, -NOZUL_BOY, 0.0],
                         "dis_cap": round(2 * NOZUL_R + 0.004, 3), "ic_cap": round(2 * (NOZUL_R - 0.008), 3),
                         "dudak_halkasi_dis_cap": round(2 * (NOZUL_R + 0.014), 3),
                         "en_uc_yalpada_dudagin_en_alt_y": round(dudak_y, 3),
                         "not": "yalpa 0'da çanın en alt noktası tam y = −1,50 (fizikteki belly_drop). İki eksen birden "
                                "0,14 rad yalpalıyken dudağın bir kenarı y ≈ %.2f'ye iner (fizik yalnızca eksendeki "
                                "noktayı denetler)" % dudak_y},
        "ayaklar": {"noktalar": ayaklar, "sira": "fiziğin RocketParams::feet() sırası: (+x, +y), (−x, +y), (−x, −y), "
                                                 "(+x, −y) fizik gövde ekseninde; RocketState.contact[i] ile aynı sıra",
                    "taban_yaricapi": TABAN_R, "taban_yuksekligi": 0.14,
                    "not": "ayak noktası, yuvarlak ayak tabanının düz alt yüzünün ortası; dört taban modelin en alt "
                           "noktalarıdır. Ayakta dururken ağırlık merkezi zeminden 2,10 m yukarıda (pistte 2,11)"},
        "rcs": {"memeler": rcs, "meme_cikis_capi": 2 * RCS["meme_r"],
                "kullanim": "rocket_state_json'daki 'rcs' (fizik gövde ekseninde tork komutu, −1…1): her meme için "
                            "puf = max(0, dot(normalize(tork_fizik), rcs)); 0,15'in üstündeyse memenin 'cikis' "
                            "noktasından 'yon' boyunca kısa gaz pufu (0,3–0,6 m, 0,1 s). Yukarı/aşağı memeler ±X "
                            "dörtlülerinde yunuslamayı, ±Z dörtlülerinde yatışı; yan memeler gövde ekseni çevresindeki "
                            "dönüşü verir"},
        "led": {"seritler": led, "tepe_isigi": godot((0, 0, UST["z_tepe"] + 0.07)), "malzeme": "led",
                "not": "dört LED şeridi bacakların üstünde (y = %.2f), tepede küçük ışık; hepsi 'led' malzemesi "
                       "(varsayılan yeşil, emission güç 5): oyun rengini değiştirir (ör. uçuşta beyaz, inince yeşil, "
                       "kazada kırmızı)" % LED["z"]},
        "kameralar": {
            "takip": {"konum_ofseti": [0.0, 6.5, 15.0], "bakis_ofseti": [0.0, -2.0, 0.0], "fov_dikey": 50,
                      "cerceve": "dünya ekseninde ağırlık merkezine göre (roketle dönmez); 0,3 s yumuşatma",
                      "alternatif": "pistin tersinden: konum = agirlik_merkezi + yatay(agirlik_merkezi − pist).normalized()"
                                    " × 14 + (0, 7, 0), bakış = agirlik_merkezi.lerp(pist, 0,35): roket ve hedef aynı "
                                    "kadrajda"},
            "pist_kamerasi": {"konum": [13.5, 1.2, 9.0], "bakis": "roketin ağırlık merkezi (izler)",
                              "fov_dikey": "clamp(2·atan(7 / uzaklık), 12°, 60°)", "cerceve": "dünya (pist orijinde)",
                              "not": "pistin kenarının 6 m dışında yerde; roket yükseldikçe yakınlaşır"},
            "inis_kamerasi": {"konum": godot(kam_konum), "ileri": godot_yon(kam_yon), "yukari": godot_yon((math.cos(math.radians(15)), 0, math.sin(math.radians(15)))),
                              "fov_dikey": 70, "yakin_kirpma": 0.05, "cerceve": "gövdenin tam dönüşüyle (gövdeye çocuk)",
                              "not": "sensör bölmesindeki (+X, altta) kameranın merceği; aşağı ve 15° dışa bakar: zemin, "
                                     "+X yanındaki iki ayak tabanı görünür, çan ve alev görüş alanının dışında"},
            "yan": {"konum": "(roket.x, max(roket.y × 0,55, 4), roket.z + 42)", "bakis": "(roket.x, roket.y × 0,5, roket.z)",
                    "fov_dikey": 40, "cerceve": "dünya; +Z yanından, roketi ve zemini birlikte gösterir"},
            "vitrin": {"konum": [6.0, 3.4, 9.5], "bakis_noktasi": [0.0, 2.3, 0.0], "fov_dikey": 35,
                       "cerceve": "dünya; roket pistte ayakları üstünde (ağırlık merkezi y = 2,11)"},
        },
        "montaj": {
            "izlenen": "Her karede: gövde.global_transform = Transform3D(Basis(yan, eksen, yan.cross(eksen)), agirlik_merkezi) "
                       "(poz karesindeki vektörler). Motor gövdenin çocuğu: konum (0, −0,9, 0), d = Vector3(sin(yalpa_x), 1, "
                       "−sin(yalpa_y)).normalized(), motor.basis = Basis(Quaternion(Vector3.UP, d)) (itki modelin +x ve −z "
                       "yönüne yaslanır; çanın ağzı ters yöne döner). Alev motorun çocuğu: konum (0, −0,6, 0), "
                       "scale = Vector3(1, boy, 1), boy ≈ 0,25 + 1,6 × itki; itki < 0,02 ise gizle.",
            "kalabalik": "roket_lod1.glb (MultiMesh, çan sabit); alevler ikinci bir MultiMesh'te: dönüşüm = roket dönüşümü × "
                         "Transform3D(Basis.from_scale(Vector3(1, boy, 1)), Vector3(0, −1,5, 0))",
            "renk": "'serit' her rokete ayrı renk (MultiMesh'te serit malzemesinde vertex_color_use_as_albedo + "
                    "set_instance_color; dosyalarda köşe rengi yok, beyaz sayılır); 'govde' renklendirilebilir (panel "
                    "dokusuyla çarpılır); 'led' emission rengi durum ışığı",
        },
        "ucgen": {k: v for k, v in UCGEN.items() if k.startswith("roket")},
        "ucgen_toplam": {"izlenen_roket": hero, "sinir": ROKET_UCGEN_SINIRI, "kalabalik_32_roket":
                         32 * UCGEN["roket_lod1.glb"]},
        "malzemeler": {
            "govde": "beyaz boya; üst modülde panel dokusu (1024 px renk + normal: aralıklar, perçinler, bakım kapağı); "
                     "küçük parçalar dokunun düz noktasını kullanır",
            "serit": "vurgu kuşağı (y 1,02–1,22) ve kapı tutamakları; oyun her rokete ayrı renk verir",
            "folyo": "altın MLI (tanklar, ayak tabanlarının üstü): buruşuk normal haritası, metalik",
            "folyo_gumus": "gümüş MLI (kolonlar, alt güvertenin altı)",
            "metal": "dikmeler, borular, yataklar, piston (krom), anten çubukları",
            "koyu": "ısı kalkanı, motor yuvası, 'NN-SIM' yazısı, ince çizgiler, anten ve kamera gövdeleri",
            "uyari": "sarı–siyah tehlike şeridi (orta güverte, kolon altları, RCS plakaları, sensör bölmesi)",
            "nozul": "çan ve RCS memeleri: tepede bakır-tunç, boğazda ısı renkleri, çanda koyu metal (dikey doku)",
            "cam": "kamera ve yıldız izleyici mercekleri (opak koyu cam)",
            "led": "ışıyan durum ışıkları",
            "alev": "alev dosyası; oyun kendi gölgelendiricisiyle değiştirebilir",
        },
    }
    for k in ("govde_lod0", "motor_lod0", "lod1", "alev", "bacak_izi"):
        bilgi["dosyalar"][k]["not"] = bilgi["dosyalar"][k].pop("not_")
    with open(os.path.join(OUT, "roket_bilgi.json"), "w") as f:
        json.dump(bilgi, f, ensure_ascii=False, indent=2)
    print("ROKET BİLGİSİ yazıldı")


def yerlesim_listesi(gezegen="ay"):
    gunes_az = 100.0 if gezegen == "ay" else 70.0
    out = []
    for f, x, y, yaw in YERLESIM:
        out.append({"dosya": f, "konum": godot((x, y, 0.0)),
                    "yaw_derece": round(yerlesim_yaw(f, x, y, yaw, gunes_az) % 360.0, 1)})
    return out


def uzay_bilgi_yaz():
    zemin_uret_listeleri()
    us = {f[3:-4]: f for f, _ in US_DOSYALARI if f != "us_pist.glb"}
    notlar = {
        "habitat": dict(on_yon=[1, 0, 0], notlar="4 m çaplı, 8 m'lik sert yaşam modülü (MMOD kumaş örtü 'kumas'), +X "
                        "ucunda hava kilidi, kapı sahanlığı ve zemine merdiven; lombozlar ve kapı penceresi 'cam' (alfa "
                        "BLEND); iki dış ışık 'isik'"),
        "kubbe": dict(on_yon=[-1, 0, 0], notlar="4 m yarıçaplı jeodezik sera: cam paneller 'cam' (alfa BLEND, iki "
                      "yüzlü), metal çatkı, içeride bitkiler ve mor yetiştirme ışıkları ('isik_mor'); giriş tüneli −X'te"),
        "gunes_paneli": dict(on_yon=[0, 0, 1], notlar="güneşi izleyen dikey dizi: iki kanat 2,3 × 6,0 m, hücreli ön "
                             "yüz yerel +Z'ye bakar; oyun güneşe çevirir: rotation.y = atan2(güneş.x, güneş.z)"),
        "anten": dict(on_yon=[-1, 0, 0], notlar="3,2 m çaplı haberleşme çanağı −X'e 30° yukarı bakar (Ay'da Dünya'ya "
                      "çevrilebilir); dolapta küçük 'isik'"),
        "yakit_tanki": dict(on_yon=[1, 0, 0], notlar="iki yatay tank (turuncu kimlik bantları), gümüş MLI'lı küre tank, "
                            "boru başlığı, pompa kızağı, tehlike levhaları"),
        "gezici": dict(on_yon=[1, 0, 0], notlar="basınçlı gezgin, ön +X: ön cam ve yan camlar 'cam', farlar ve tavan "
                       "ışığı 'isik', altı tekerlek 'lastik'"),
        "kule": dict(on_yon=[1, 0, 0], notlar="≈ 12 m kontrol kulesi: kabin cam bandı 'cam', iki projektör +X'e (piste "
                     "çevrilir) 'isik', tepede kırmızı 'isik_kirmizi'"),
        "isik_diregi": dict(on_yon=[1, 0, 0], notlar="9 m iniş ışığı direği: dört projektör +X'e 30° aşağı ('isik'); "
                            "oyun piste çevirir ve bir SpotLight3D ekleyebilir (ışıyan malzeme sahneyi aydınlatmaz)"),
        "kargo": dict(notlar="kızak üstünde üç konteyner ve iki sandık"),
    }
    zemin = {}
    for g in ("ay", "mars"):
        f = g + "_zemin.glb"
        if f not in UCGEN:
            continue
        zb = BILGI.get(g + "_zemin", {})
        zemin[g] = dosya_bilgisi(
            f, yaricap=ZEMIN["dis"], duz_bolge_yaricapi=ZEMIN["duz"], en_yuksek=round(zb.get("en_yuksek", 0.0), 1),
            en_alcak=round(zb.get("en_alcak", 0.0), 1), halka_sayisi=zb.get("halka"), kose_sayisi=zb.get("kose"),
            ince_doku={"karo_m": ZEMIN["karo"], "cozunurluk": 2048, "uv": "UV0 = (x, −z) / 16 (dünya ekseninde)",
                       "renk_carpani": "COLOR_0 (köşe rengi) büyük ölçekli renk değişimini taşır; Godot'nun glTF "
                                       "içe aktarıcısı vertex_color_use_as_albedo'yu kendisi açar, malzeme değiştirilirse "
                                       "açık tutulmalı"},
            nesneler_aciklama={g + "_zemin": "zemin ağı (r ≤ 90 m'de y = 0, ötesinde yükselir)",
                               g + "_izler": "tekerlek izi (3,4 m) ve ayak izi (0,8 m) şeritleri, y = 0,006, malzeme 'iz' "
                                             "(alfa BLEND + normal)",
                               g + "_kucuk_kraterler": "düz bölgede 1,4–9 m'lik küçük krater çıkartmaları (geometri "
                                                       "yerine normal haritalı alfa çıkartma), y = 0,004, malzeme 'krater'"},
            ufuk_acilari=zb.get("ufuk"), ufuk_en_yuksek_derece=zb.get("ufuk_en_yuksek"),
            sapma_90_150_m=zb.get("sapma_90_150"),
            sapma_notu="pistten 90–150 m arasında (roketin kaybolmadan inebileceği halka) zeminin y = 0'dan en büyük "
                       "sapması; fizikte yer düz olduğundan burada inen bir roketin ayakları bu kadar havada ya da gömülü "
                       "görünebilir",
            ufuk_notu="pistten bakınca uzak dağların yükseldiği en büyük açı (16 yönde, her biri ±11,25°); −X yönünde "
                      "(üs ve Dünya tarafı) alçak. Güneşin yükseltisi o yöndeki açıdan küçükse üs dağların gölgesinde "
                      "kalır: güneşi bu açının en az 1° üstünde tutun",
            ozellikler=("kraterler (en büyüğü r 300 m, (−260, 820)'de), kenarlar, ışınlı açık püskürtü, uzakta yuvarlak "
                        "dağlar; pistin çevresinde parlak üfleme halkası, üs çevresinde koyu çiğnenmiş toprak") if g == "ay"
            else ("kumul alanı üs kümesinin arkasında (−X yönü, r 180–1050 m), beş mesa (biri −X'te 1,5 km'de), aşınmış "
                  "kraterler, koyu bazalt lekeleri, ufukta dağlar"))
    kaya = {}
    for g in ("ay", "mars"):
        f = g + "_kayalar.glb"
        if f in UCGEN:
            kaya[g] = dosya_bilgisi(f, orijin="her nesnenin orijini kayanın zemin çizgisi: kaya boyunun %12'si y = 0'ın "
                                              "altında (gömülü görünsün); dosyada nesneler X boyunca yan yana dizili",
                                    sacma_onerisi="küçükler (_01–_03, 0,2–0,6 m) düz bölgede pistten (r > 16 m) ve üs "
                                                  "kümesinden uzakta, 100 m²'ye 1–2; büyükler (_04–_08) 95 m'nin ötesinde, "
                                                  "zemin yüksekliğine oturtularak; rastgele yaw ve 0,7–1,4 ölçek. Roketin "
                                                  "inebileceği düz bölgeye 0,6 m'den büyük kaya konmamalı")
    pist = dosya_bilgisi("us_pist.glb", yaricap=PIST["r"], ust_y=PIST["ust"],
                         isiklar={"sayi": PIST["isik_sayisi"], "yaricap": PIST["isik_r"], "y_ust": 0.098,
                                  "konumlar": [godot(kutupsal(PIST["isik_r"], 360.0 * (k + 0.5) / PIST["isik_sayisi"]))
                                               for k in range(PIST["isik_sayisi"])], "malzeme": "isik"},
                         isaretler={"dis_halka_beyaz": [9.15, 9.55], "hedef_halkasi_sari": [4.6, 5.0],
                                    "orta_halka": [1.0, 1.15], "orta_kollar": "dört kol r 1,45–3,3, 0,28 m geniş",
                                    "olcu_centikleri": "24 çentik r 8,55–9,05"},
                         doku="2048 px (1 cm/px) renk + normal (JPEG, dosyaya gömülü): sinterlenmiş regolit altıgen "
                              "karolar, derzler, ortada eski inişlerin yanığı, aşınmış boya",
                         not_="üst yüz y = 0,01 (zeminle z-fighting olmasın), kenarı y = 0'a 4 cm'de pahlı; ışıklar "
                              "pistin 0,35 m dışında zemine gömülü (y ≤ 0,1)")
    pist["not"] = pist.pop("not_")
    dunya = None
    if "ay_dunya.glb" in UCGEN:
        dunya = dosya_bilgisi("ay_dunya.glb", yaricap=1.0,
                              nesneler_aciklama={"ay_dunya": "küre (96 × 48), eşdikdörtgen doku 2048 × 1024, kuzey kutbu "
                                                             "+Y; malzeme 'dunya' (aydınlatılır: evresini güneş verir)",
                                                 "ay_dunya_atmosfer": "ince mavi halka (r 0,985–1,12) Godot'da XY düzleminde, "
                                                                      "+Z'ye bakar: atmosfer malzemesinde billboard_mode = "
                                                                      "BILLBOARD_ENABLED ya da düğüm kameraya çevrilir; alfa "
                                                                      "BLEND, ışıyan"},
                              yerlesim_onerisi={"yon_godot": godot_yon(kutupsal(math.cos(math.radians(8.0)), 176.0,
                                                                                  math.sin(math.radians(8.0)))),
                                                "azimut_yukselti": "−X yönünde (üs kümesinin arkası), 8° yukarıda",
                                                "uzaklik": 6000.0, "olcek_gercek": round(6000.0 * math.tan(math.radians(0.95)), 1),
                                                "olcek_onizleme": round(6000.0 * math.tan(math.radians(1.5)), 1),
                                                "not": "gerçek görünür çap 1,9° (ölçek ≈ 100); önizlemede 3° (ölçek ≈ 157). "
                                                       "Kameranın uzak kırpması 6,2 km'yi aşmalı ya da Dünya kameraya göre "
                                                       "konumlanmalı (gökyüzü nesnesi gibi)"})
    bilgi = {
        "aciklama": "Godot koordinatı: +Y yukarı, metre. İniş pistinin merkezi dünya orijininde; fizikte yer her yerde "
                    "düz (y = 0). Eşyaların orijini ayak izinin (sınır kutusunun XZ) ortası, zeminde (y = 0); yaw = "
                    "Y ekseni çevresinde (Godot rotation.y, derece). Üretici: tools/blender/uzay_varliklari.py",
        "duz_bolge": {"yaricap": ZEMIN["duz"], "gecis": [ZEMIN["duz"], ZEMIN["duz"] + 80.0],
                      "not": "zemin ağı r ≤ 90 m'de tam y = 0 (yalnızca ince doku, çıkartmalar ve küçük kayalar); 90–170 m "
                             "arasında yumuşakça yükselmeye başlar. Roketler 90–130 m yükseklikte, pistten en çok 40 m "
                             "yanda başlar, 150 m'nin ötesinde kaybolur"},
        "pist": pist,
        "zeminler": zemin,
        "kayalar": kaya,
        "dunya": dunya,
        "gokyuzu": {"dosya": "shell/assets/gokyuzu/uzay_yildizlar.png", "boyut": [4096, 2048],
                    "izdusum": "eşdikdörtgen (PanoramaSkyMaterial), üst kenar zenit", "yildiz_sayisi": BILGI.get("yildiz_sayisi"),
                    "not": "çoğu siyah; güç yasasıyla parlaklık, renk sıcaklığı, kutuplara doğru yatayda uzayan (kürede "
                           "yuvarlak) yıldızlar; ekvatora 62° eğik silik Samanyolu. Ay'da gökyüzü; Mars'ta söndürülür "
                           "(gündüz göğü butterscotch)"},
        "us_esyalari": {k: dosya_bilgisi(f, **notlar.get(k, {})) for k, f in us.items() if f in UCGEN},
        "yerlesim_onerisi": yerlesim_listesi("ay"),
        "yerlesim_notu": "üs kümesi pistin −X yanında, merkezden 58–100 m uzakta (inişleri engellemez, ana kameralarda "
                         "pistin arkasında görünür). Güneş panellerinin yaw'ı Ay önizlemesindeki güneşe göredir (güneşe "
                         "doğru yön Godot'da (−0,17, 0,17, −0,97)); oyun kendi güneşine göre hesaplamalı: ön yüz yerel +Z, "
                         "rotation.y = atan2(güneş.x, güneş.z) (güneş: güneşe doğru birim vektör). Kule ve ışık "
                         "direklerinin +X'i piste bakar: rotation.y = atan2(konum.z, −konum.x)",
        "teker_yollari": [[godot((x, y, 0.0)) for x, y in yol] for yol in TEKER_YOLLARI],
        "ayak_yollari": [[godot((x, y, 0.0)) for x, y in yol] for yol in AYAK_YOLLARI],
        "ucgen": {k: v for k, v in UCGEN.items() if not k.startswith("roket")},
        "ucgen_siniri_esya": ESYA_UCGEN_SINIRI,
    }
    toplam = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)
                 if f.endswith(".glb") and f.startswith(("roket_", "ay_", "mars_", "us_")))
    bilgi["toplam_bayt_tum_yeni_glb"] = toplam
    bilgi["toplam_bayt_aciklama"] = "klasördeki bütün roket_*, ay_*, mars_*, us_* glb dosyaları (sınır 30 MB)"
    with open(os.path.join(OUT, "uzay_bilgi.json"), "w") as f:
        json.dump(bilgi, f, ensure_ascii=False, indent=2)
    print("UZAY BİLGİSİ yazıldı; yeni glb dosyalarının toplamı %.2f MB" % (toplam / 1024 / 1024))
    if toplam > TOPLAM_BOYUT_SINIRI:
        raise SystemExit("TOPLAM BOYUT SINIRI AŞILDI: %d" % toplam)


# ================================================================== ÖNİZLEME YARDIMCILARI
def yukle(fname, gizle=True, hepsi=False):
    """glb'yi içe aktarır; tek ağ nesnesi (hepsi=True: bütün ağ nesneleri, adlarıyla sözlük) döndürür (gizli:
    yalnızca kopyaları görünür)"""
    once = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, fname))
    yeni = [o for o in bpy.data.objects if o not in once]
    agler = [o for o in yeni if o.type == "MESH"]
    for x in yeni:
        if x not in agler:
            bpy.data.objects.remove(x)
    for o in agler:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw if hepsi else Matrix.Identity(4)
        if gizle:
            o.hide_render = True
            o.hide_viewport = True
        koseleri_renklendir(o)
    if hepsi:
        return {o.name.split(".")[0]: o for o in agler}
    return agler[0]


def koseleri_renklendir(o):
    """İçe aktarılan ağda köşe rengi (COLOR_0) varsa önizlemede temel rengi onunla çarpar (oyunda Godot bunu
    vertex_color_use_as_albedo ile kendisi yapar)"""
    me = o.data
    if not me.color_attributes:
        return
    ad = me.color_attributes[0].name
    for m in me.materials:
        if m is None or m.get("_renkli"):
            continue
        m["_renkli"] = True
        nt = m.node_tree
        b = bsdf(m)
        at = nt.nodes.new("ShaderNodeAttribute")
        at.attribute_name = ad
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        kaynak = b.inputs["Base Color"].links[0].from_socket if b.inputs["Base Color"].links else None
        if kaynak is not None:
            nt.links.new(kaynak, mix.inputs["A"])
        else:
            mix.inputs["A"].default_value = b.inputs["Base Color"].default_value
        nt.links.new(at.outputs["Color"], mix.inputs["B"])
        nt.links.new(mix.outputs["Result"], b.inputs["Base Color"])


def koy(src, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), parent=None, matris=None):
    c = bpy.data.objects.new(src.name + "_k", src.data)
    bpy.context.scene.collection.objects.link(c)
    if matris is not None:
        c.matrix_world = matris
    else:
        c.location, c.rotation_euler, c.scale = loc, rot, scale
    c.parent = parent
    return c


def isik(ad, tur, konum, hedef=None, guc=100.0, boy=1.0, renk=(1.0, 1.0, 1.0)):
    L = bpy.data.lights.new(ad, tur)
    L.energy = guc
    L.color = renk
    if tur == "AREA":
        L.size = boy
    o = bpy.data.objects.new(ad, L)
    bpy.context.scene.collection.objects.link(o)
    o.location = konum
    if hedef is not None:
        o.rotation_euler = (Vector(hedef) - Vector(konum)).to_track_quat("-Z", "Y").to_euler()
    return o


def gunes(yukselti, azimut, guc, aci=0.53, renk=(1.0, 1.0, 1.0)):
    """Güneş ışığı: yükselti ve azimut (derece, Blender'da +X'ten saat yönünün tersine; ışığın GELDİĞİ yön)"""
    L = bpy.data.lights.new("gunes", "SUN")
    L.energy = guc
    L.angle = math.radians(aci)
    L.color = renk
    o = bpy.data.objects.new("gunes", L)
    bpy.context.scene.collection.objects.link(o)
    d = kutupsal(math.cos(math.radians(yukselti)), azimut, math.sin(math.radians(yukselti)))
    o.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    return o


def kamera(konum, hedef, lens=35.0, orto=None, kayma=(0.0, 0.0), yakin=0.05, uzak=8000.0):
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("kamera")
    cam.lens = lens
    cam.clip_start = yakin
    cam.clip_end = uzak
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


def ciz(yol, w=1600, h=900, ornek=64, pozlama=0.0, isin=True):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100
    sc.eevee.taa_render_samples = ornek
    try:
        sc.eevee.use_shadows = True
        sc.eevee.shadow_ray_count = 2
        sc.eevee.shadow_step_count = 8
        sc.eevee.shadow_pool_size = "1024"
    except Exception:
        pass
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


def duz_zemin(ad, boy, z, renk0, renk1, olcek=(40.0, 0.4), puruz=0.9):
    """Önizlemede basit gürültülü zemin düzlemi"""
    m = bpy.data.materials.new(ad)
    nt = m.node_tree
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*renk0, 1.0)
    ramp.color_ramp.elements[1].color = (*renk1, 1.0)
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
    me = bpy.data.meshes.new(ad)
    me.from_pydata([(-boy, -boy, z), (boy, -boy, z), (boy, boy, z), (-boy, boy, z)], [], [(0, 1, 2, 3)])
    o = bpy.data.objects.new(ad, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(m)
    return o


def roket_kur(govde, motor=None, alev=None, konum=(0, 0, 0), yaw=0.0, egim=(0.0, 0.0), yalpa=(0.0, 0.0), gaz=0.0):
    """Roketi oyunun yaptığı gibi kurar (Blender ekseninde): gövde ağırlık merkezinde; motor yalpa noktasında,
    itki yönü (sin gx, sin gy, 1) (fizik gövde ekseni = Blender gövde ekseni); alev çan çıkışında, boyu gaz ile.
    egim: gövdenin X ve Y çevresindeki eğimi (derece)"""
    kok = bpy.data.objects.new("roket", None)
    bpy.context.scene.collection.objects.link(kok)
    kok.matrix_world = Tr(*konum) @ Rz(yaw) @ Rx(egim[0]) @ Ry(egim[1])
    koy(govde, parent=kok)
    if motor is not None:
        gx, gy = yalpa
        d = Vector((math.sin(gx), math.sin(gy), 1.0)).normalized()
        q = Vector((0, 0, 1)).rotation_difference(d)
        Mm = Tr(*YALPA) @ q.to_matrix().to_4x4()
        koy(motor, parent=kok, matris=Mm)
        if alev is not None and gaz > 0.0:
            koy(alev, parent=kok, matris=Mm @ Tr(0, 0, -NOZUL_BOY) @ Sc(1.0, 1.0, max(gaz, 0.05)))
    return kok


def uzay_gogu(guc=1.0, ortam=0.0):
    """Dünya: yıldız dokusu (kameraya görünür) ve çok zayıf düzgün ortam ışığı"""
    sc = bpy.context.scene
    w = bpy.data.worlds.new("uzay")
    sc.world = w
    nt = w.node_tree
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    yol = os.path.join(GOKYUZU, "uzay_yildizlar.png")
    if os.path.exists(yol):
        env = nt.nodes.new("ShaderNodeTexEnvironment")
        env.image = bpy.data.images.load(yol)
        lp = nt.nodes.new("ShaderNodeLightPath")
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.inputs["A"].default_value = (ortam, ortam, ortam * 1.05, 1.0)
        nt.links.new(env.outputs["Color"], mix.inputs["B"])
        nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs["Factor"])
        nt.links.new(mix.outputs["Result"], bg.inputs["Color"])
    else:
        bg.inputs["Color"].default_value = (ortam, ortam, ortam, 1.0)
    bg.inputs["Strength"].default_value = guc
    return w


def fizik_isaretleri(yy=-3.2):
    """Yandan ortografik görünüş için fizik noktaları (y = yy düzleminin önünde, ışıyan): ağırlık merkezi (beyaz),
    yalpa noktası ve ayak noktaları (mavi), karın çizgisi z = −1,5 ve zemin z = −2,1 (turuncu), RCS çıkışları"""
    m_t = mat("fz_turuncu", (1.0, 0.45, 0.05), emit=(1.0, 0.45, 0.05), strength=8.0)
    m_m = mat("fz_mavi", (0.1, 0.6, 1.0), emit=(0.1, 0.6, 1.0), strength=8.0)
    m_b = mat("fz_beyaz", (1.0, 1.0, 1.0), emit=(1.0, 1.0, 1.0), strength=6.0)
    md = Model("fizik")
    for z, m in ((KARIN_Z, m_t), (AYAK_Z, m_t)):
        md.add(boru((-2.9, yy, z), (2.9, yy, z), 0.018, seg=6), m, None, None)
    md.add(kure(0.10, 12, 6), m_b, Tr(0, yy, 0), 30)
    md.add(boru((-0.25, yy, 0), (0.25, yy, 0), 0.02, seg=6), m_b, None, None)
    md.add(boru((0, yy, -0.25), (0, yy, 0.25), 0.02, seg=6), m_b, None, None)
    md.add(kure(0.09, 12, 6), m_m, Tr(0, yy, Z_MOTOR), 30)
    for sx in (1, -1):
        md.add(kure(0.09, 12, 6), m_m, Tr(sx * AYAK_S, yy, AYAK_Z), 30)
    for r in BILGI.get("rcs", []):
        p = r["cikis"]
        if p.y < 0.5:
            md.add(kure(0.05, 8, 4), m_m, Tr(p.x, yy, p.z), 30)
    return md.finish()


def roket_onizleme(yol):
    """Ana görüntü: pistte ayakları üstünde duran izlenen roket (alev kısık), Ay zemini, yıldızlı gök; ekler: bacak
    ve çan yakın planı (çan 8° yalpalı), yandan fizik noktaları, kalabalık sürümü (LOD1) uçuşta"""
    d = GECICI

    def sahne(zemin=True):
        reset()
        P = {k: yukle(f) for k, f in (("govde", "roket_govde_lod0.glb"), ("motor", "roket_motor_lod0.glb"),
                                       ("alev", "roket_alev.glb"), ("lod1", "roket_lod1.glb"))}
        if zemin and os.path.exists(os.path.join(OUT, "ay_zemin.glb")):
            yukle("ay_zemin.glb", gizle=False, hepsi=True)
        elif zemin:
            duz_zemin("zemin", 400, 0.0, (0.10, 0.10, 0.10), (0.22, 0.22, 0.21))
        if zemin and os.path.exists(os.path.join(OUT, "us_pist.glb")):
            koy(yukle("us_pist.glb"))
        return P

    h = -AYAK_Z + PIST["ust"]        # pist yüzeyi y = 0,01

    def isiklar():
        uzay_gogu(1.0, 0.006)
        gunes(20.0, -10.0, 5.5)
        gunes(-30.0, 170.0, 0.6)
    # 1) 3/4 görünüş
    P = sahne()
    roket_kur(P["govde"], P["motor"], P["alev"], (0, 0, h), 0.0, gaz=0.45)
    isiklar()
    kamera((4.9, -12.6, 2.9), (0.0, 0.0, 2.45), 35.0, kayma=(0.15, 0.0))
    ana_y = os.path.join(d, "_roket_ana.png")
    ciz(ana_y, 1600, 900, 64)
    # 2) yakın plan: bacak, ayak tabanı, yalpalı çan ve alev
    P = sahne()
    roket_kur(P["govde"], P["motor"], P["alev"], (0, 0, h), 0.0, yalpa=(-YALPA_MAKS, 0.0), gaz=0.6)
    isiklar()
    kamera((2.7, -3.5, 0.42), (0.1, -0.2, 0.85), 20.0)
    yakin = os.path.join(d, "_roket_yakin.png")
    ciz(yakin, 480, 270, 32)
    # 3) yandan ortografik: fizik noktaları
    P = sahne(False)
    roket_kur(P["govde"], P["motor"], None, (0, 0, 0), 0.0)
    fizik_isaretleri()
    dunya_ = bpy.data.worlds.new("gri")
    bpy.context.scene.world = dunya_
    next(n for n in dunya_.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.35, 0.37, 0.40, 1)
    gunes(35.0, -60.0, 4.0)
    kamera((0.0, -30.0, 0.62), (0.0, 0.0, 0.62), orto=10.6)
    yan = os.path.join(d, "_roket_yan.png")
    ciz(yan, 480, 270, 32)
    # 4) kalabalık: LOD1 roketler uçuşta
    P = sahne()
    rng = np.random.default_rng(5)
    for k in range(7):
        x, y, z = -6.0 + 4.5 * k + rng.uniform(-1, 1), rng.uniform(-8, 10), 6.0 + 5.0 * k + rng.uniform(0, 4)
        kok = roket_kur(P["lod1"], None, None, (x, y, z), rng.uniform(0, 90), (rng.uniform(-12, 12), rng.uniform(-12, 12)))
        koy(P["alev"], parent=kok, matris=Tr(0, 0, KARIN_Z) @ Sc(1, 1, rng.uniform(0.5, 1.0)))
    isiklar()
    kamera((26.0, -30.0, 12.0), (8.0, 0.0, 18.0), 32.0)
    l1 = os.path.join(d, "_roket_lod1.png")
    ciz(l1, 480, 270, 32)
    ana = png_oku(ana_y)
    for k, p in enumerate((yakin, yan, l1)):
        yerlestir(ana, png_oku(p), 1600 - 480 - 24, 24 + k * 288)
    png_yaz(ana, yol)
    for p in (ana_y, yakin, yan, l1):
        os.remove(p)
    print("ÖNİZLEME:", os.path.abspath(yol))


def mars_gogu(gunes_yon, guc=1.0):
    """Mars göğü: ufukta açık "butterscotch", tepede koyu kahve-pembe; güneş çevresinde açık hale"""
    sc = bpy.context.scene
    w = bpy.data.worlds.new("mars")
    sc.world = w
    nt = w.node_tree
    bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (*lin(0.84, 0.66, 0.47), 1.0)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = (*lin(0.50, 0.33, 0.24), 1.0)
    e = ramp.color_ramp.elements.new(0.18)
    e.color = (*lin(0.76, 0.55, 0.38), 1.0)
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    dot.inputs[1].default_value = tuple(gunes_yon)
    nt.links.new(tc.outputs["Generated"], dot.inputs[0])
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.use_clamp = True
    pw.inputs[1].default_value = 24.0
    nt.links.new(dot.outputs["Value"], pw.inputs[0])
    hale = nt.nodes.new("ShaderNodeMix")
    hale.data_type = "RGBA"
    hale.blend_type = "ADD"
    hale.inputs["B"].default_value = (0.55, 0.55, 0.60, 1.0)
    nt.links.new(pw.outputs[0], hale.inputs["Factor"])
    nt.links.new(ramp.outputs["Color"], hale.inputs["A"])
    nt.links.new(hale.outputs["Result"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = guc
    return w


def pus_ekle(m, renk, L):
    """Önizlemede uzak zemine pus: yüzey ile pus rengi (ışıyan) arasında kameraya uzaklıkla karışım"""
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    b = bsdf(m)
    cam = nt.nodes.new("ShaderNodeCameraData")
    bol = nt.nodes.new("ShaderNodeMath")
    bol.operation = "MULTIPLY"
    bol.inputs[1].default_value = -1.0 / L
    nt.links.new(cam.outputs["View Distance"], bol.inputs[0])
    ex = nt.nodes.new("ShaderNodeMath")
    ex.operation = "EXPONENT"
    nt.links.new(bol.outputs[0], ex.inputs[0])
    ters = nt.nodes.new("ShaderNodeMath")
    ters.operation = "SUBTRACT"
    ters.inputs[0].default_value = 1.0
    nt.links.new(ex.outputs[0], ters.inputs[1])
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*renk, 1.0)
    em.inputs["Strength"].default_value = 1.0
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(ters.outputs[0], mix.inputs["Fac"])
    nt.links.new(b.outputs["BSDF"], mix.inputs[1])
    nt.links.new(em.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])


def yerlesim_yaw(f, x, y, yaw, gunes_az):
    """Önerilen yerleşimde yaw (derece, Blender Z çevresinde): None ise eşyanın işlevine göre (güneş paneli güneşe,
    kule ve ışık direği piste, ön yüzü +X olanlar)"""
    if yaw is not None:
        return yaw
    if f == "us_gunes_paneli.glb":
        return gunes_az - 270.0          # panelin ön yüzü yerel −Y: güneşe döner
    return math.degrees(math.atan2(-y, -x))   # yerel +X piste bakar


def kaya_sac(gezegen, rng, n_kucuk=140, n_buyuk=90):
    """Önizleme için kaya saçılımı: küçükler (01–03) düz bölgede pistten ve üs kümesinden uzakta, büyükler (04–08)
    90 m'nin ötesinde. Döndürür: [(ad, x, y, yaw, ölçek)]"""
    out = []
    while len(out) < n_kucuk:
        r = math.sqrt(rng.uniform(16.0 ** 2, 88.0 ** 2))
        a = rng.uniform(0, 2 * math.pi)
        x, y = r * math.cos(a), r * math.sin(a)
        if x < -45 and abs(y) < 55:
            continue
        out.append(("%s_kaya_0%d" % (gezegen, rng.integers(1, 4)), x, y, rng.uniform(0, 360), rng.uniform(0.7, 1.3)))
    k = 0
    while k < n_buyuk:
        r = 95.0 + 420.0 * rng.random() ** 1.6
        a = rng.uniform(0, 2 * math.pi)
        out.append(("%s_kaya_0%d" % (gezegen, rng.integers(4, 9)), r * math.cos(a), r * math.sin(a), rng.uniform(0, 360),
                    rng.uniform(0.7, 1.4)))
        k += 1
    return out


def zemin_h(gezegen, x, y):
    h, _ = (ay_yukseklik if gezegen == "ay" else mars_yukseklik)(np.array([x], float), np.array([y], float))
    return float(h[0]) if math.hypot(x, y) > ZEMIN["duz"] else 0.0


def alan_sahnesi(gezegen, gunes_az, roketler=True):
    """Zemin, izler, pist, üs eşyaları (önerilen yerleşim), kayalar, roketler"""
    zemin_uret_listeleri()
    nesneler = yukle(gezegen + "_zemin.glb", gizle=False, hepsi=True)
    pist = yukle("us_pist.glb")
    koy(pist)
    E = {}
    for f, x, y, yaw in YERLESIM:
        if f not in E:
            E[f] = yukle(f)
        koy(E[f], (x, y, 0.0), (0, 0, math.radians(yerlesim_yaw(f, x, y, yaw, gunes_az))))
    kayalar = yukle(gezegen + "_kayalar.glb", hepsi=True)
    rng = np.random.default_rng(11 if gezegen == "ay" else 12)
    for ad, x, y, yaw, olc in kaya_sac(gezegen, rng):
        z = zemin_h(gezegen, x, y)
        koy(kayalar[ad], (x, y, z), (0, 0, math.radians(yaw)), (olc, olc, olc))
    P = None
    if roketler:
        P = {k: yukle(f) for k, f in (("govde", "roket_govde_lod0.glb"), ("motor", "roket_motor_lod0.glb"),
                                       ("alev", "roket_alev.glb"), ("lod1", "roket_lod1.glb"), ("iz", "roket_bacak_izi.glb"))}
    return nesneler, P


def dunya_koy(kam_konum, az, el, aci_cap, uzaklik=6000.0, egim=23.0):
    """Dünya'yı gökyüzüne koyar: yön (az, el derece), görünür çap aci_cap derece; atmosfer halkası kameraya döner"""
    D = yukle("ay_dunya.glb", hepsi=True)
    d = kutupsal(math.cos(math.radians(el)), az, math.sin(math.radians(el)))
    c = Vector(kam_konum) + d * uzaklik
    rho = uzaklik * math.tan(math.radians(aci_cap / 2))
    koy(D["ay_dunya"], matris=Tr(*c) @ Rx(egim) @ Rz(35.0) @ Sc(rho, rho, rho))
    q = (Vector(kam_konum) - c).to_track_quat("-Y", "Z")
    koy(D["ay_dunya_atmosfer"], matris=Tr(*c) @ q.to_matrix().to_4x4() @ Sc(rho, rho, rho))


def alan_onizleme(gezegen, yol):
    """Ana görüntü: pistten ≈ 40 m uzakta, 15 m yukarıdan piste ve arkasındaki üs kümesine bakış; ekler: yerden üs
    kümesi, 100 m yükseklikten roketin gördüğü alan, pist kenarından yukarı bakan kamera"""
    d = GECICI
    ay = gezegen == "ay"
    gunes_az, gunes_el = (100.0, 9.5) if ay else (70.0, 26.0)
    gunes_yon = kutupsal(math.cos(math.radians(gunes_el)), gunes_az, math.sin(math.radians(gunes_el)))

    def isiklar():
        if ay:
            uzay_gogu(1.0, 0.003)
            gunes(gunes_el, gunes_az, 6.0)
            gunes(-30.0, gunes_az + 180.0, 0.55)
        else:
            mars_gogu(gunes_yon, 1.5)
            gunes(gunes_el, gunes_az, 3.6, 0.6, (1.0, 0.94, 0.86))

    def hazirla():
        reset()
        nes, P = alan_sahnesi(gezegen, gunes_az)
        if not ay:
            m = nes["mars_zemin"].data.materials[0]
            pus_ekle(m, lin(0.80, 0.60, 0.43), 4200.0)
        isiklar()
        return P

    # 1) ana görüntü
    P = hazirla()
    kam = (40.0, -16.0, 15.0)
    roket_kur(P["govde"], P["motor"], P["alev"], (1.2, 0.8, -AYAK_Z + 2.6), 20.0, (1.5, -2.0), (0.03, -0.05), 0.75)
    for k, (x, y, z) in enumerate(((-30.0, 30.0, 24.0), (-4.0, 46.0, 31.0), (-48.0, -6.0, 36.0))):
        kok = roket_kur(P["lod1"], None, None, (x, y, z), 30.0 * k, (4.0 * k - 3, 5.0 - 3 * k))
        koy(P["alev"], parent=kok, matris=Tr(0, 0, KARIN_Z) @ Sc(1, 1, 0.9))
    koy(P["iz"], (-3.0, -4.5, 0.012), (0, 0, math.radians(20)))
    if ay:
        dunya_koy(kam, 176.0, 8.0, 3.0)
    kamera(kam, (-22.0, 3.0, 1.0), 26.0, kayma=(0.16, 0.02), uzak=9000.0)
    ana_y = os.path.join(d, "_%s_ana.png" % gezegen)
    ciz(ana_y, 1600, 900, 48)
    ekler = [os.path.join(d, "_%s_%d.png" % (gezegen, k)) for k in range(3)]
    # 2) yerden üs kümesi
    kamera((-36.0, -16.0, 1.7), (-78.0, 4.0, 3.5), 26.0, uzak=9000.0)
    ciz(ekler[0], 480, 270, 32)
    # 3) roketin 100 m'den gördüğü
    kamera((26.0, -44.0, 104.0), (-6.0, 4.0, 0.0), 24.0, uzak=9000.0)
    ciz(ekler[1], 480, 270, 32)
    # 4) pist kenarından yukarı
    kamera((12.0, -10.0, 1.0), (1.2, 0.8, 3.6), 26.0, uzak=9000.0)
    ciz(ekler[2], 480, 270, 32)
    ana = png_oku(ana_y)
    for k, p in enumerate(ekler):
        yerlestir(ana, png_oku(p), 1600 - 480 - 24, 24 + k * 288)
    png_yaz(ana, yol)
    for p in ekler + [ana_y]:
        os.remove(p)
    print("ÖNİZLEME:", os.path.abspath(yol))


def denetim_onizleme(yol):
    """Denetim için yakın planlar (2 × 3, her biri 520 × 390): tank bölmesi ve bacak yatakları, alttan motor ve
    sensör bölmesi, tepe güvertesi, ayak tabanı, Ay ve Mars kayaları, gezgin ve kubbe"""
    d = GECICI
    parcalar = []
    h = -AYAK_Z + PIST["ust"]

    def roket_sahnesi():
        reset()
        P = {k: yukle(f) for k, f in (("govde", "roket_govde_lod0.glb"), ("motor", "roket_motor_lod0.glb"),
                                       ("alev", "roket_alev.glb"))}
        koy(yukle("us_pist.glb"))
        roket_kur(P["govde"], P["motor"], None, (0, 0, h), 0.0)
        uzay_gogu(1.0, 0.02)
        gunes(28.0, -30.0, 5.0)
        gunes(-30.0, 150.0, 0.8)
    for k, (kam, hedef, lens) in enumerate((((3.2, -2.3, 2.6), (0.6, 0.2, 2.0), 26.0),
                                            ((1.9, -1.7, 0.35), (0.0, 0.0, 1.35), 18.0),
                                            ((2.2, -1.5, 6.6), (-0.1, 0.1, 5.0), 26.0),
                                            ((2.9, -0.4, 0.45), (1.7, 1.7, 0.1), 30.0))):
        roket_sahnesi()
        kamera(kam, hedef, lens)
        y = os.path.join(d, "_denetim_%d.png" % k)
        ciz(y, 520, 390, 24)
        parcalar.append(y)
    for g in ("ay", "mars"):
        reset()
        duz_zemin("zemin", 50, 0.0, (0.25, 0.25, 0.25) if g == "ay" else (0.35, 0.16, 0.08),
                  (0.35, 0.35, 0.34) if g == "ay" else (0.45, 0.22, 0.12))
        K = yukle(g + "_kayalar.glb", gizle=False, hepsi=True)
        x = 0.0
        for ad in sorted(K):
            o = K[ad]
            gen = max(v.co.x for v in o.data.vertices) - min(v.co.x for v in o.data.vertices)
            o.location = (x + gen / 2, 0.0, 0.0)
            x += gen + 0.4
        uzay_gogu(1.0, 0.03)
        gunes(30.0, -60.0, 5.0)
        kamera((x / 2, -9.5, 3.2), (x / 2, 0.0, 0.8), 40.0)
        y = os.path.join(d, "_denetim_%s.png" % g)
        ciz(y, 520, 390, 24)
        parcalar.append(y)
    ana = np.zeros((2 * 390 + 3 * 12, 3 * 520 + 4 * 12, 4), np.float32)
    ana[..., 3] = 1.0
    for k, p in enumerate(parcalar):
        yerlestir(ana, png_oku(p), 12 + (k % 3) * 532, 12 + (k // 3) * 402, 0)
        os.remove(p)
    png_yaz(ana, yol)
    print("DENETİM:", os.path.abspath(yol))


def katalog_onizleme(yol):
    """Üs eşyalarının, Dünya'nın ve kalabalık roketinin yakın planları (2 × 3, her biri 520 × 390): denetim için"""
    d = GECICI
    parcalar = []
    planlar = [
        ([("us_habitat.glb", (0, 0), 0)], (14.0, -9.0, 4.5), (1.5, 0.0, 2.6), 30.0),
        ([("us_kubbe.glb", (0, 0), 0), ("us_kargo.glb", (6.5, -5.5), 20)], (9.0, -11.0, 4.0), (1.0, -1.5, 2.0), 30.0),
        ([("us_gezici.glb", (0, 0), 0)], (7.5, -6.0, 2.6), (0.0, 0.0, 1.6), 30.0),
        ([("us_kule.glb", (0, 0), 0), ("us_isik_diregi.glb", (6.0, 3.0), 0)], (16.0, -12.0, 6.0), (2.0, 0.0, 5.5), 30.0),
        ([("us_anten.glb", (0, 0), 0), ("us_gunes_paneli.glb", (6.5, 2.0), 0), ("us_yakit_tanki.glb", (-2.0, 12.0), 90)],
         (17.0, -13.0, 5.0), (2.0, 4.0, 3.0), 26.0),
    ]
    for dizi, kam, hedef, lens in planlar:
        reset()
        duz_zemin("zemin", 200, 0.0, (0.16, 0.16, 0.16), (0.26, 0.26, 0.25))
        yuklu = {}
        for f, (x, y), yaw in dizi:
            if f not in yuklu:
                yuklu[f] = yukle(f)
            koy(yuklu[f], (x, y, 0), (0, 0, math.radians(yaw)))
        uzay_gogu(1.0, 0.03)
        gunes(30.0, -40.0, 5.0)
        gunes(-30.0, 140.0, 0.6)
        kamera(kam, hedef, lens)
        y = os.path.join(d, "_katalog_%d.png" % len(parcalar))
        ciz(y, 520, 390, 24)
        parcalar.append(y)
    # Dünya ve kalabalık roketi
    reset()
    D = yukle("ay_dunya.glb", hepsi=True)
    koy(D["ay_dunya"], matris=Rx(23.0) @ Rz(35.0))
    koy(D["ay_dunya_atmosfer"], matris=(Vector((6.0, -6.0, 1.5))).to_track_quat("-Y", "Z").to_matrix().to_4x4())
    uzay_gogu(1.0, 0.0)
    gunes(15.0, -60.0, 5.0)
    kamera((3.0, -3.6, 0.9), (0.0, 0.0, 0.0), 50.0)
    y = os.path.join(d, "_katalog_%d.png" % len(parcalar))
    ciz(y, 520, 390, 24)
    parcalar.append(y)
    ana = np.zeros((2 * 390 + 3 * 12, 3 * 520 + 4 * 12, 4), np.float32)
    ana[..., 3] = 1.0
    for k, p in enumerate(parcalar):
        yerlestir(ana, png_oku(p), 12 + (k % 3) * 532, 12 + (k // 3) * 402, 0)
        os.remove(p)
    png_yaz(ana, yol)
    print("KATALOG:", os.path.abspath(yol))


# ================================================================== DOĞRULAMA (temiz oturumda yeniden içe aktarma)
def agi_al(fname, nesne_bazli=False):
    """glb'yi içe aktarır; bütün ağları dünya ekseninde (Blender) köşe ve üçgen listelerine toplar. nesne_bazli:
    {ad: (köşeler, üçgenler)} de döndürür"""
    once = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, fname))
    yeni = [o for o in bpy.data.objects if o not in once]
    V, F, n, malz, nes = [], [], 0, [], {}
    for o in yeni:
        if o.type != "MESH":
            continue
        mw = o.matrix_world
        base = len(V)
        vs = [mw @ v.co for v in o.data.vertices]
        V += vs
        fs = []
        for pl in o.data.polygons:
            ks = list(pl.vertices)
            for k in range(1, len(ks) - 1):
                F.append((base + ks[0], base + ks[k], base + ks[k + 1]))
                fs.append((ks[0], ks[k], ks[k + 1]))
            n += len(ks) - 2
        nes[o.name.split(".")[0]] = (vs, fs)
        for m in o.data.materials:
            ad = m.name.rsplit(".", 1)[0] if m and len(m.name) > 4 and m.name[-4] == "." and m.name[-3:].isdigit() else m.name
            if ad not in malz:
                malz.append(ad)
    for o in yeni:
        bpy.data.objects.remove(o)
    if nesne_bazli:
        return V, F, n, malz, nes
    return V, F, n, malz


def dogrula():
    sonuc = {"hatalar": [], "dosyalar": {}, "roket": {}, "alan": {}}

    def hata(t):
        print("HATA:", t)
        sonuc["hatalar"].append(t)
    rb = json.load(open(os.path.join(OUT, "roket_bilgi.json")))
    ub = json.load(open(os.path.join(OUT, "uzay_bilgi.json")))
    beklenen = {d["dosya"]: d for d in rb["dosyalar"].values()}
    beklenen[ub["pist"]["dosya"]] = ub["pist"]
    for grup in ("zeminler", "kayalar"):
        for d in ub[grup].values():
            beklenen[d["dosya"]] = d
    if ub.get("dunya"):
        beklenen[ub["dunya"]["dosya"]] = ub["dunya"]
    for d in ub["us_esyalari"].values():
        beklenen[d["dosya"]] = d
    reset()
    toplam = 0
    agler = {}
    for f in sorted(beklenen):
        b = beklenen[f]
        V, F, n, malz, nes = agi_al(f, True)
        agler[f] = (V, F, nes)
        sb = sinir_v(V)
        fark = max(abs(sb[k][j] - b["sinir_kutusu"][k][j]) for k in ("min", "max") for j in range(3))
        boyut = os.path.getsize(os.path.join(OUT, f))
        toplam += boyut
        durum = "tamam"
        if n != b["ucgen"]:
            hata("%s: üçgen %d, bilgi dosyasında %d" % (f, n, b["ucgen"]))
            durum = "ÜÇGEN FARKLI"
        if fark > 1e-3:
            hata("%s: sınır kutusu bilgi dosyasından %.4f m farklı" % (f, fark))
            durum = "SINIR FARKLI"
        if set(malz) != set(b["malzemeler"]):
            hata("%s: malzemeler %s, bilgi dosyasında %s" % (f, malz, b["malzemeler"]))
        if f.startswith("us_") and f != "us_pist.glb":
            if n > ESYA_UCGEN_SINIRI:
                hata("%s: %d üçgen > %d" % (f, n, ESYA_UCGEN_SINIRI))
            if abs(sb["min"][1]) > 1e-4 or abs(sb["min"][0] + sb["max"][0]) > 0.02 or abs(sb["min"][2] + sb["max"][2]) > 0.02:
                hata("%s: orijin ayak izinin ortasında ve zeminde değil (%s)" % (f, sb))
        sonuc["dosyalar"][f] = {"ucgen": n, "bilgi_ucgen": b["ucgen"], "sinir_kutusu": sb, "sinir_farki": round(fark, 5),
                                "bayt": boyut, "malzemeler": malz}
        print("DOĞRULA %-26s %6d üçgen %8.1f KB  sınır farkı %.5f  %s" % (f, n, boyut / 1024, fark, durum))
    sonuc["toplam_bayt"] = toplam
    print("DOĞRULA toplam glb boyutu: %.2f MB (sınır 30 MB)" % (toplam / 1024 / 1024))
    if toplam > TOPLAM_BOYUT_SINIRI:
        hata("toplam boyut %d > %d" % (toplam, TOPLAM_BOYUT_SINIRI))
    sonuc["roket"] = roket_dogrula(rb, agler, hata)
    sonuc["alan"] = alan_dogrula(ub, agler, hata)
    yol = os.path.join(GOKYUZU, "uzay_yildizlar.png")
    if os.path.exists(yol):
        img = bpy.data.images.load(yol)
        sonuc["gokyuzu"] = {"dosya": yol, "boyut": list(img.size), "bayt": os.path.getsize(yol)}
        print("DOĞRULA gökyüzü %s: %d × %d, %.1f MB" % (yol, img.size[0], img.size[1], os.path.getsize(yol) / 1048576))
        if tuple(img.size) != (4096, 2048):
            hata("yıldız dokusu 4096 × 2048 değil")
        bpy.data.images.remove(img)
    else:
        hata("yıldız dokusu yok: %s" % yol)
    rapor = BAYRAK.get("rapor")
    if rapor:
        with open(rapor, "w") as fh:
            json.dump(sonuc, fh, ensure_ascii=False, indent=2)
    print("DOĞRULAMA BİTTİ: %d hata" % len(sonuc["hatalar"]))


def roket_dogrula(rb, agler, hata):
    """Ayak noktaları en alt noktalar mı, karın çizgisinin altında bacak dışı parça var mı, çan çıkışı, alev, yalpada çan
    gövdeye giriyor mu"""
    out = {}
    ayaklar = [g2b(p) for p in rb["ayaklar"]["noktalar"]]
    for f in ("roket_govde_lod0.glb", "roket_lod1.glb"):
        V = agler[f][0]
        zmin = min(v.z for v in V)
        alt = [v for v in V if v.z < zmin + 1e-4]
        uzak = [v for v in alt if min(math.hypot(v.x - a.x, v.y - a.y) for a in ayaklar) > TABAN_R + 0.002]
        her_ayak = [sum(1 for v in alt if math.hypot(v.x - a.x, v.y - a.y) <= TABAN_R + 0.002) for a in ayaklar]
        karin = [v for v in V if v.z < KARIN_Z - 1e-4 and math.hypot(v.x, v.y) < 1.9]
        eksen_alt = min((v.z for v in V if math.hypot(v.x, v.y) < 0.5), default=None)
        out[f] = {"en_alt_y": round(zmin, 5), "en_alt_kose_sayisi_ayak_basina": her_ayak,
                  "ayaklar_disinda_en_alt_kose": len(uzak), "karin_cizgisi_altinda_eksene_1_9_m_yakin_kose": len(karin),
                  "eksen_cevresinde_en_alt_y": round(eksen_alt, 4) if eksen_alt is not None else None,
                  "en_ust_y": round(max(v.z for v in V), 4)}
        print("ROKET %-22s en alt y = %.5f; ayak başına en alt köşe %s; ayak dışında %d; y < −1,5 ve r < 1,9 m: %d; "
              "eksen çevresinde (r < 0,5) en alt y = %s" % (f, zmin, her_ayak, len(uzak), len(karin),
                                                            "%.4f" % eksen_alt if eksen_alt is not None else "-"))
        if abs(zmin - AYAK_Z) > 1e-4:
            hata("%s: en alt nokta y = %.5f (beklenen −2,10)" % (f, zmin))
        if uzak or min(her_ayak) == 0:
            hata("%s: en alt noktalar ayak tabanlarında değil" % f)
        if karin:
            hata("%s: bacaklar dışında y = −1,5'in altına inen %d köşe" % (f, len(karin)))
    # motor: çıkış düzlemi y = −0,6, dış çap
    V = agler["roket_motor_lod0.glb"][0]
    zmin = min(v.z for v in V)
    halka = [math.hypot(v.x, v.y) for v in V if v.z < zmin + 1e-4]
    out["motor"] = {"cikis_y": round(zmin, 5), "cikis_dis_yaricap": round(max(halka), 4), "cikis_ic_yaricap": round(min(halka), 4),
                    "en_ust_y": round(max(v.z for v in V), 4)}
    print("ROKET motor: çıkış düzlemi y = %.5f, dudak yarıçapı %.4f–%.4f; en üst y = %.4f" %
          (zmin, min(halka), max(halka), max(v.z for v in V)))
    if abs(zmin + NOZUL_BOY) > 1e-3:
        hata("motor çıkış düzlemi y = %.4f (beklenen −0,60)" % zmin)
    if abs(max(halka) - NOZUL_R) > 0.01:
        hata("motor çıkış yarıçapı %.3f (beklenen ≈ 0,45)" % max(halka))
    # alev
    V = agler["roket_alev.glb"][0]
    out["alev"] = {"en_ust_y": round(max(v.z for v in V), 4), "en_alt_y": round(min(v.z for v in V), 4),
                   "taban_yaricapi": round(max(math.hypot(v.x, v.y) for v in V if v.z > -0.001), 4)}
    print("ROKET alev: y %.3f … %.3f, taban yarıçapı %.3f" % (out["alev"]["en_alt_y"], out["alev"]["en_ust_y"],
                                                                out["alev"]["taban_yaricapi"]))
    if abs(out["alev"]["en_alt_y"] + 1.0) > 0.01 or out["alev"]["en_ust_y"] > 1e-3:
        hata("alev boyu 1,0 m değil ya da orijin çıkışta değil")
    # yalpa: çanın (yalpa noktasının altındaki kısmı) gövdeyle kesişmesi, ±8° iki eksende
    Vg, Fg, _ = agler["roket_govde_lod0.glb"]
    Vm, Fm, _ = agler["roket_motor_lod0.glb"]
    G = BVHTree.FromPolygons(Vg, Fg)
    alt_ucgen = [t for t in Fm if max(Vm[k].z for k in t) < -0.04]
    tarama = []
    for gx in (-YALPA_MAKS, 0.0, YALPA_MAKS):
        for gy in (-YALPA_MAKS, 0.0, YALPA_MAKS):
            d = Vector((math.sin(gx), math.sin(gy), 1.0)).normalized()
            M = Tr(*g2b(rb["yalpa_noktasi"])) @ Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()
            vs = [M @ v for v in Vm]
            n = len(G.overlap(BVHTree.FromPolygons(vs, alt_ucgen)))
            tarama.append({"yalpa": [gx, gy], "kesisen_ucgen_ciftleri": n, "en_alt_y": round(min(v.z for v in vs), 4)})
    out["yalpa_taramasi"] = tarama
    kotu = [t for t in tarama if t["kesisen_ucgen_ciftleri"]]
    print("ROKET yalpa taraması: 9 açı çiftinin %d'inde çan gövdeye giriyor; en uçta çanın en alt noktası y = %.3f" %
          (len(kotu), min(t["en_alt_y"] for t in tarama)))
    if kotu:
        hata("yalpada çan gövdeye giriyor: %s" % kotu)
    # RCS memeleri gövdenin dışında mı (çıkış noktası üst modülün yüzeyinden dışarıda)
    for r in rb["rcs"]["memeler"]:
        p = g2b(r["cikis"])
        if math.hypot(p.x, p.y) < R_UST:
            hata("RCS memesi gövdenin içinde: %s" % r)
    return out


def alan_dogrula(ub, agler, hata):
    out = {}
    D = ub["duz_bolge"]["yaricap"]
    for g, d in ub["zeminler"].items():
        V, F, nes = agler[d["dosya"]]
        zv = nes[g + "_zemin"][0]
        ic = [v for v in zv if math.hypot(v.x, v.y) <= D + 1e-3]
        sapma = max(abs(v.z) for v in ic)
        dis = [v for v in zv if math.hypot(v.x, v.y) > 400.0]
        ufuk = max(math.degrees(math.atan2(v.z, math.hypot(v.x, v.y))) for v in dis)
        rmax = max(math.hypot(v.x, v.y) for v in zv)
        cik = {}
        for ad in (g + "_izler", g + "_kucuk_kraterler"):
            vs = nes[ad][0]
            cik[ad] = {"en_uzak_r": round(max(math.hypot(v.x, v.y) for v in vs), 2),
                       "y_araligi": [round(min(v.z for v in vs), 4), round(max(v.z for v in vs), 4)]}
            if max(math.hypot(v.x, v.y) for v in vs) > D or min(v.z for v in vs) < 0.002 or max(v.z for v in vs) > 0.01:
                hata("%s: çıkartmalar düz bölgede ve y 0,002–0,01 arasında değil" % ad)
        halka = [abs(v.z) for v in zv if D < math.hypot(v.x, v.y) <= 150.0]
        print("ALAN %-4s 90–150 m halkasında zeminin en büyük sapması %.3f m" % (g, max(halka)))
        out[g] = {"duz_bolgede_kose": len(ic), "duz_bolgede_en_buyuk_sapma": sapma, "yaricap": round(rmax, 1),
                  "halka_90_150_en_buyuk_sapma": round(max(halka), 3),
                  "ufkun_en_yuksek_acisi_derece": round(ufuk, 2), "en_yuksek": round(max(v.z for v in zv), 1),
                  "cikartmalar": cik}
        print("ALAN %-4s düz bölgede (r ≤ %.0f) %d köşe, en büyük sapma %.6f m; yarıçap %.0f m; ufuk en çok %.1f°; "
              "en yüksek %.0f m; çıkartmalar %s" % (g, D, len(ic), sapma, rmax, ufuk, max(v.z for v in zv), cik))
        if sapma > 1e-4:
            hata("%s zemini düz bölgede düz değil (%.5f)" % (g, sapma))
    V, F, nes = agler[ub["pist"]["dosya"]]
    slab = [v for v in V if math.hypot(v.x, v.y) < PIST["r"] - 0.05]
    ust = max(v.z for v in slab)
    out["pist"] = {"ust_y": round(ust, 5), "en_alt_y": round(min(v.z for v in V), 5), "en_ust_y": round(max(v.z for v in V), 4)}
    print("ALAN pist: üst yüz y = %.5f, en alt %.5f, ışıklar dahil en üst %.4f" % (ust, min(v.z for v in V), max(v.z for v in V)))
    if abs(ust - PIST["ust"]) > 1e-4 or abs(min(v.z for v in V)) > 1e-4:
        hata("pist üst yüzü y = 0,01 değil ya da altı zeminde değil")
    for g, d in ub["kayalar"].items():
        V, F, nes = agler[d["dosya"]]
        kr = {}
        for ad, (vs, fs) in nes.items():
            z0, z1 = min(v.z for v in vs), max(v.z for v in vs)
            ob = next((o for o in d["nesneler"] if o["ad"] == ad), None)
            kr[ad] = {"gomulu_oran": round(-z0 / (z1 - z0), 3), "boy": round(z1 - z0, 3)}
        out[g + "_kayalar"] = kr
        print("ALAN %s kayaları: %s" % (g, ", ".join("%s %.2f m (gömülü %.0f%%)" % (k, v["boy"], 100 * v["gomulu_oran"])
                                                    for k, v in sorted(kr.items()))))
    if ub.get("dunya"):
        V, F, nes = agler[ub["dunya"]["dosya"]]
        r = max(v.length for v in nes["ay_dunya"][0])
        out["dunya_yaricap"] = round(r, 4)
        print("ALAN Dünya küresi yarıçapı %.4f" % r)
        if abs(r - 1.0) > 1e-3:
            hata("Dünya küresinin yarıçapı 1 değil")
    for y in ub["yerlesim_onerisi"]:
        r = math.hypot(y["konum"][0], y["konum"][2])
        if r < 55.0 or r > 105.0:
            hata("yerleşim önerisi pistten 55–105 m dışında: %s" % y)
    return out


# ================================================================== üretim
if not DOGRULA:
    PANEL = panel_dizisi()
    FOLYO = folyo_dizisi()
    UYARI = uyari_dizisi()
    NOZUL_DOKU = nozul_dizisi()
    ALEV_DOKU = alev_dizisi()
    IZ_DOKU = iz_dizisi()
    PIST_DOKU = pist_dizisi()
    KUMAS = kumas_dizisi()
    HUCRE = hucre_dizisi()
REGOLIT, KAYA, IZ_SERIT, KRATER_CIK = {}, {}, {}, {}
DUNYA_DOKU = None
if DOGRULA:
    dogrula()
else:
    if not YALNIZ_ONIZLEME:
        for g in ("ay", "mars"):
            if SADECE in (None, g):
                REGOLIT[g] = regolit_dizisi(g)
                KAYA[g] = kaya_dizisi(g)
                IZ_SERIT[g] = iz_seritleri_dizisi(g)
                KRATER_CIK[g] = krater_cikartma_dizisi(g)
        if SADECE in (None, "ay"):
            DUNYA_DOKU = dunya_dizisi()
        if SADECE in (None, "roket"):
            roket_uret()
        if SADECE in (None, "us"):
            us_uret()
        for g in ("ay", "mars"):
            if SADECE in (None, g):
                zemin_uret(g)
                if g == "ay":
                    reset()
                    export(make_dunya(), "ay_dunya.glb", jpeg=True)
        if SADECE in (None, "gok"):
            reset()
            yildiz_dokusu(os.path.join(GOKYUZU, "uzay_yildizlar.png"))
        if SADECE is None:
            uzay_bilgi_yaz()
        else:
            print("UYARI: uzay_bilgi.json yalnızca tam üretimde (--sadece olmadan) yazılır")
    if ONIZLEME_ROKET:
        roket_onizleme(ONIZLEME_ROKET)
    if ONIZLEME_AY:
        alan_onizleme("ay", ONIZLEME_AY)
    if ONIZLEME_MARS:
        alan_onizleme("mars", ONIZLEME_MARS)
    if BAYRAK.get("katalog"):
        katalog_onizleme(BAYRAK["katalog"])
    if BAYRAK.get("denetim"):
        denetim_onizleme(BAYRAK["denetim"])
    print("MODELLER HAZIR:", OUT)
