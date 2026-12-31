"""Hazır paketin denetimi: içindekiler tam mı, başka bir bilgisayarda çalışır mı, kişisel iz var mı?

Paketteki oyun eksik bir model ya da dokuyla karşılaşınca durmaz, sade görünüme döner; eksik böyle
fark edilmez. Bu yüzden .pck dosyasının dizini okunur ve varlıkların hepsi depodakiyle karşılaştırılır.
paketle.py çağırır; elle: python3 tools/paket/denetle.py <çıkarılmış paket klasörü> windows|macos
"""

import hashlib
import plistlib
import struct
import subprocess
import sys
from pathlib import Path

DEPO = Path(__file__).resolve().parents[2]
UYGULAMA = "NN-SIM"


def depo_dosyalari(*klasorler, gizli=False):
    """Git'in izlediği dosyalar; adı noktayla başlayanlar yalnızca gizli=True ise"""
    ham = subprocess.run(["git", "ls-files", "-z", "--", *klasorler], cwd=DEPO, check=True, capture_output=True).stdout
    adlar = [a for a in ham.decode("utf-8").split("\0") if a]
    return [a for a in adlar if gizli or not any(p.startswith(".") for p in a.split("/"))]


def pck_dizini(yol):
    """Godot paketinin (.pck, biçim 2–4) dizini: {adres: (boyut, md5)}"""
    with open(yol, "rb") as f:
        sihir, bicim, _, _, _, _, _ = struct.unpack("<4s5IQ", f.read(32))
        if sihir != b"GDPC" or bicim not in (2, 3, 4):
            raise ValueError(f"{yol.name}: tanınmayan paket biçimi {sihir!r} {bicim}")
        if bicim >= 3:
            f.seek(struct.unpack("<Q", f.read(8))[0])
        else:
            f.seek(96)
        dizin = {}
        for _ in range(struct.unpack("<I", f.read(4))[0]):
            uzunluk = struct.unpack("<I", f.read(4))[0]
            adres = f.read(uzunluk).rstrip(b"\0").decode("utf-8")
            _, boyut, md5, _ = struct.unpack("<QQ16sI", f.read(36))
            dizin[adres.removeprefix("res://")] = (boyut, md5.hex())
        return dizin


def pe_bagimliliklari(yol):
    """Windows ikilisinin (.exe/.dll) istediği başka DLL'ler (gecikmeli yüklenenler hariç)"""
    v = yol.read_bytes()
    pe = struct.unpack_from("<I", v, 0x3C)[0]
    if v[pe : pe + 4] != b"PE\0\0":
        raise ValueError(f"{yol.name}: Windows ikilisi değil")
    bolum_sayisi, secmeli = struct.unpack_from("<H", v, pe + 6)[0], struct.unpack_from("<H", v, pe + 20)[0]
    bas = pe + 24
    if struct.unpack_from("<H", v, bas)[0] != 0x20B:
        raise ValueError(f"{yol.name}: 64 bit değil")
    bolumler = []
    for i in range(bolum_sayisi):
        b = bas + secmeli + 40 * i
        sanal_boyut, sanal, ham_boyut, ham = struct.unpack_from("<4I", v, b + 8)
        bolumler.append((sanal, max(sanal_boyut, ham_boyut), ham))

    def yer(rva):
        for sanal, boyut, ham in bolumler:
            if sanal <= rva < sanal + boyut:
                return rva - sanal + ham
        raise ValueError(f"{yol.name}: bozuk adres {rva:#x}")

    tablo = struct.unpack_from("<I", v, bas + 112 + 8)[0]
    adlar = []
    while tablo:
        ad = struct.unpack_from("<I", v, yer(tablo) + 12)[0]
        if ad == 0:
            break
        a = yer(ad)
        adlar.append(v[a : v.index(b"\0", a)].decode("ascii"))
        tablo += 20
    return adlar


def kisisel_iz(yol, izler):
    """Dosyada geçen iz (paketi yapan bilgisayarın kullanıcı klasörü, deponun yeri…); yoksa None"""
    v = yol.read_bytes()
    for iz in izler:
        for bicim in {iz, iz.replace("\\", "/"), iz.replace("\\", "\\\\")}:
            if bicim.encode("utf-8") in v or bicim.encode("utf-16-le") in v:
                return iz
    return None


def denetle(klasor, hedef, izler=()):
    """Çıkarılmış paketi denetler; (sorunlar, özet satırları) döner"""
    sorun, ozet = [], []
    if hedef == "macos":
        kok = klasor / f"{UYGULAMA}.app" / "Contents"
        oyun, pck = kok / "MacOS" / UYGULAMA, kok / "Resources" / f"{UYGULAMA}.pck"
        icerik, eklenti = kok / "Resources" / "content", kok / "Frameworks" / "libnnsim_godot.dylib"
    else:
        oyun, pck = klasor / f"{UYGULAMA}.exe", klasor / f"{UYGULAMA}.pck"
        icerik, eklenti = klasor / "content", klasor / "nnsim_godot.dll"
    for d in (oyun, pck, eklenti, klasor / "OKUBENI.txt", klasor / "LISANSLAR.txt"):
        if not d.is_file() or d.stat().st_size == 0:
            sorun.append(f"dosya yok: {d.relative_to(klasor)}")
    if sorun:
        return sorun, ozet

    # Varlıklar: hepsi .pck içinde ve depodakiyle aynı
    dizin = pck_dizini(pck)
    varliklar = depo_dosyalari("shell/assets")
    for ad in varliklar:
        v = (DEPO / ad).read_bytes()
        beklenen = (len(v), hashlib.md5(v).hexdigest())
        if dizin.get(ad.removeprefix("shell/")) != beklenen:
            sorun.append(f"varlık pakette yok ya da farklı: {ad}")
    if "academy/academy.gdc" not in dizin:
        sorun.append("oyunun betikleri pakette yok")
    fazla = [a for a in dizin if a.startswith(("addons/", "tests/"))]
    if fazla:
        sorun.append(f"pakette olmaması gereken dosyalar: {fazla[:3]}")
    # Seviyeler: oyunun yanında, depodakiyle aynı
    icerikler = depo_dosyalari("content")
    for ad in icerikler:
        d = icerik / ad.removeprefix("content/")
        if not d.is_file() or d.read_bytes() != (DEPO / ad).read_bytes():
            sorun.append(f"içerik dosyası pakette yok ya da farklı: {ad}")
    ozet.append(f"{len(varliklar)} varlık ve {len(icerikler)} içerik dosyası depodakiyle karşılaştırıldı")

    # Başka bir bilgisayarda çalışır mı?
    if hedef == "windows":
        # Windows'ta hazır gelmeyen çalışma zamanı DLL'leri (Visual C++) istenmemeli
        for ikili in (oyun, eklenti):
            istenen = pe_bagimliliklari(ikili)
            for ad in istenen:
                if ad.lower().startswith(("vcruntime", "msvcp", "msvcr1", "libgcc", "libstdc++", "libwinpthread", "libc++")):
                    sorun.append(f"{ikili.name} her Windows'ta olmayan {ad} dosyasını istiyor")
            ozet.append(f"{ikili.name}: istediği DLL'ler {', '.join(sorted(istenen, key=str.lower))}")
    else:
        r = subprocess.run(["codesign", "--verify", "--deep", "--strict", str(klasor / f"{UYGULAMA}.app")], capture_output=True, text=True)
        if r.returncode != 0:
            sorun.append(f"uygulamanın imzası bozuk: {r.stderr.strip()}")
        # Bu ayar olmadan Godot kullanılmayan gölgelendiricileri de derletir; ilk 3B sahne 4 kat uzun bekletir
        bilgi = plistlib.loads((kok / "Info.plist").read_bytes())
        if bilgi.get("LSEnvironment", {}).get("GODOT_MTL_SHADER_LOAD_STRATEGY") != "lazy":
            sorun.append("Info.plist içinde GODOT_MTL_SHADER_LOAD_STRATEGY=lazy yok")
        for ikili in (oyun, eklenti):
            mimari = subprocess.run(["lipo", "-archs", str(ikili)], check=True, stdout=subprocess.PIPE, text=True).stdout.split()
            baglar = subprocess.run(["otool", "-L", str(ikili)], check=True, stdout=subprocess.PIPE, text=True).stdout.splitlines()
            for b in (s.split(" (")[0].strip() for s in baglar if s.startswith("\t")):
                if not b.startswith(("/usr/lib/", "/System/", "@rpath/")):
                    sorun.append(f"{ikili.name} başka Mac'lerde olmayan {b} dosyasını istiyor")
            ozet.append(f"{ikili.name}: {' ve '.join(mimari)}")

    # Paketi yapan bilgisayarın yolları dışarı çıkmamalı. Oyunun programına bakılmaz: Godot'un resmî
    # şablonudur, içinde onu derleyen GitHub makinesinin yolu (/Users/runner) hazır gelir.
    for d in sorted(klasor.rglob("*")):
        if d.is_file() and d != oyun:
            iz = kisisel_iz(d, izler)
            if iz:
                sorun.append(f"{d.relative_to(klasor)} içinde bu bilgisayarın yolu geçiyor: {iz}")
    return sorun, ozet


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[2] not in ("windows", "macos"):
        sys.exit(__doc__)
    sorunlar, satirlar = denetle(Path(sys.argv[1]).resolve(), sys.argv[2], [str(Path.home()), str(DEPO)])
    print("\n".join(satirlar + [f"SORUN: {s}" for s in sorunlar]))
    sys.exit(1 if sorunlar else 0)
