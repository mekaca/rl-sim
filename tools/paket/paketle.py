#!/usr/bin/env python3
"""NN-SIM'den indirilip açılacak paket yapar: Windows için .exe, Mac için .app, ikisi de zip içinde.

    python3 tools/paket/paketle.py                      bu bilgisayarın sistemi için
    python3 tools/paket/paketle.py --hedef windows --eklenti nnsim_godot.dll
                                                        DLL hazırsa başka sistemden de olur (denemesiz)

Gerekenler: Rust, Godot 4.7.2 ve onun dışa aktarma şablonları (Godot'ta Düzenleyici > Dışa Aktarma
Şablonlarını Yönet). Godot PATH'te değilse --godot ya da GODOT ortam değişkeniyle verin.

Sırası: Rust eklentisini dağıtım için derler, depodaki dosyaları geçici bir klasöre kopyalayıp oradan
dışa aktarır, OKUBENI.txt ile LISANSLAR.txt'yi ekler, zip'ler; sonra zip'i Türkçe harfli bir klasöre
açıp denetler (denetle.py) ve oyunu oradan beş akademide de çalıştırır. Geliştirme derlemesine
(core/target/release) ve shell/ klasörüne dokunmaz. Pakete yalnızca git'in izlediği dosyalar girer.
Sürüm numarası shell/project.godot'tadır (config/version).
"""

import argparse
import hashlib
import os
import platform
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from denetle import DEPO, UYGULAMA, denetle, depo_dosyalari  # noqa: E402
from lisanslar import yaz as lisanslari_yaz  # noqa: E402

HEDEFLER = {
    "windows": {"on_ayar": "Windows", "cikti": f"{UYGULAMA}.exe", "eklenti": "nnsim_godot.dll", "ucluler": ["x86_64-pc-windows-msvc"]},
    "macos": {"on_ayar": "macOS", "cikti": f"{UYGULAMA}.app", "eklenti": "libnnsim_godot.dylib", "ucluler": ["aarch64-apple-darwin", "x86_64-apple-darwin"]},
}
MIMARI_ADI = {"arm64": "Apple işlemcili Mac (M1 ve sonrası; macOS 13 ya da üstü)", "x86_64": "Intel işlemcili Mac (macOS 11 ya da üstü)"}
## Paketin içinden denenen seviyeler: her akademiden bir tane
SEVIYELER = ["akademi_06", "ucus_03", "ucak_02", "robot_01", "uzay_01"]


def adim(metin):
    print(f"\n== {metin}", flush=True)


def calistir(komut, **k):
    r = subprocess.run([str(p) for p in komut], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **k)
    r.metin = re.sub(r"\x1b\[[0-9;]*m", "", r.stdout.decode("utf-8", "replace"))
    return r


def oku(*komut, **k):
    """Komutun yazdığı; hata verirse durur (Windows'ta da UTF-8: kullanıcı adında Türkçe harf olabilir)"""
    return subprocess.run([str(p) for p in komut], check=True, stdout=subprocess.PIPE, **k).stdout.decode("utf-8").strip()


def surum():
    m = re.search(r'^config/version="([^"]+)"', (DEPO / "shell" / "project.godot").read_text(encoding="utf-8"), re.M)
    if not m:
        sys.exit("shell/project.godot içinde config/version yok")
    return m.group(1)


def cargo_evi():
    return Path(os.environ.get("CARGO_HOME") or Path.home() / ".cargo")


def eklenti_derle(hedef, klasor):
    """Dağıtılacak eklenti: içinde bu bilgisayarın yolları geçmez, Windows'ta Visual C++ paketi istemez"""
    # Aynı yola birkaçı uyarsa rustc sonuncusunu uygular: genelden özele
    bayraklar = [f"--remap-path-prefix={eski}={yeni}" for eski, yeni in ((Path.home(), "ev"), (cargo_evi(), "cargo"), (DEPO, "nn-sim"))]
    if hedef == "windows":
        bayraklar += ["-C", "target-feature=+crt-static"]
    kurulu = Path(oku("rustc", "--print", "sysroot", cwd=DEPO / "core")) / "lib" / "rustlib"
    ucluler = [u for u in HEDEFLER[hedef]["ucluler"] if (kurulu / u / "lib").is_dir()]
    if not ucluler:
        sys.exit(f"Rust'ta {hedef} hedefi kurulu değil (rustup target add {HEDEFLER[hedef]['ucluler'][0]})")
    ortam = {**os.environ, "CARGO_ENCODED_RUSTFLAGS": "\x1f".join(bayraklar), "CARGO_TARGET_DIR": str(DEPO / "core" / "target" / "paket")}
    ikililer = []
    for u in ucluler:
        subprocess.run(["cargo", "build", "--release", "--locked", "-p", "nnsim-godot", "--target", u], cwd=DEPO / "core", env=ortam, check=True)
        ikililer.append(DEPO / "core" / "target" / "paket" / u / "release" / HEDEFLER[hedef]["eklenti"])
    sonuc = klasor / HEDEFLER[hedef]["eklenti"]
    if hedef == "macos":
        subprocess.run(["lipo", "-create", "-output", sonuc, *ikililer], check=True)
        subprocess.run(["install_name_tool", "-id", f"@rpath/{sonuc.name}", sonuc], check=True, stderr=subprocess.DEVNULL)
    else:
        shutil.copy2(ikililer[0], sonuc)
    return sonuc


def disa_aktar(godot, hedef, eklenti, ara, klasor):
    """Depodaki dosyaların geçici kopyasını Godot ile dışa aktarır"""
    for ad in depo_dosyalari("shell", "content", gizli=True):
        yer = ara / ad
        yer.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(DEPO / ad, yer)
    kitaplik = ara / "core" / "target" / "release" / HEDEFLER[hedef]["eklenti"]
    kitaplik.parent.mkdir(parents=True)
    shutil.copyfile(eklenti, kitaplik)
    if calistir_sistemi() != hedef:
        # Godot düzenleyicisi eklentinin sınıflarını tanımadan betikleri derleyemez: çalıştığı sistemin derlemesi de gerekir
        yerli = HEDEFLER[calistir_sistemi()]["eklenti"]
        shutil.copyfile(DEPO / "core" / "target" / "release" / yerli, kitaplik.with_name(yerli))
    # İlk açılış eklentiyi kaydeder. Godot bu adımın sonunda kapanırken çökebiliyor; kayıt yine de tamamlanır.
    r = calistir([godot, "--headless", "--path", ara / "shell", "--import"], timeout=600)
    if not (ara / "shell" / ".godot" / "extension_list.cfg").is_file():
        sys.exit(f"Godot projeyi açamadı:\n{r.metin[-3000:]}")
    cikti = klasor / HEDEFLER[hedef]["cikti"]
    r = calistir([godot, "--headless", "--path", ara / "shell", "--export-release", HEDEFLER[hedef]["on_ayar"], cikti], timeout=900)
    # Godot bazı kopyalama hatalarında da 0 döndürür; günlüğe ayrıca bakılır
    hatalar = [s for s in r.metin.splitlines() if "ERROR" in s]
    if r.returncode != 0 or hatalar or not cikti.exists():
        sys.exit(f"Dışa aktarma başarısız (çıkış {r.returncode}):\n" + ("\n".join(hatalar) or r.metin[-3000:]))
    print("\n".join(s for s in r.metin.splitlines() if s.startswith("paket:")))


def calistir_sistemi():
    return {"Darwin": "macos", "Windows": "windows"}.get(platform.system(), "")


def mimariler(ikili):
    return oku("lipo", "-archs", ikili).split()


def metinleri_yaz(hedef, klasor, eklenti, godot):
    satir_sonu = "\r\n" if hedef == "windows" else "\n"
    metin = (Path(__file__).with_name(f"OKUBENI-{hedef}.txt")).read_text(encoding="utf-8").replace("{SURUM}", surum())
    if hedef == "macos":
        metin = metin.replace("{MIMARI}", " ya da\n".join(MIMARI_ADI[m] for m in sorted(mimariler(eklenti))) + ".")
    with open(klasor / "OKUBENI.txt", "w", encoding="utf-8-sig" if hedef == "windows" else "utf-8", newline=satir_sonu) as f:
        f.write(metin)
    lisanslari_yaz(klasor / "LISANSLAR.txt", godot, HEDEFLER[hedef]["ucluler"], satir_sonu)


def zip_yap(klasor, zip_yolu):
    zip_yolu.parent.mkdir(parents=True, exist_ok=True)
    zip_yolu.unlink(missing_ok=True)
    with zipfile.ZipFile(zip_yolu, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for d in sorted(klasor.rglob("*")):
            z.write(d, d.relative_to(klasor.parent))


def dene(zip_yolu, hedef, izler, calistirilsin):
    """Zip'i kullanıcının açacağı gibi açar, denetler ve oyunu oradan çalıştırır; sorunları döner"""
    with tempfile.TemporaryDirectory(prefix="nnsim-dene-") as t:
        yer = Path(t).resolve() / "Masaüstü ğüşıöç"
        yer.mkdir()
        if hedef == "macos":
            subprocess.run(["ditto", "-x", "-k", zip_yolu, yer], check=True)
        else:
            zipfile.ZipFile(zip_yolu).extractall(yer)
        klasor = yer / UYGULAMA
        sorunlar, ozet = denetle(klasor, hedef, izler)
        print("\n".join(ozet))
        if not calistirilsin or sorunlar:
            return sorunlar
        oyun = klasor / f"{UYGULAMA}.app" / "Contents" / "MacOS" / UYGULAMA if hedef == "macos" else klasor / f"{UYGULAMA}.exe"
        # Ayrı kullanıcı klasörü: bu bilgisayardaki oyunun kaydına ve günlüklerine dokunulmaz
        ev = Path(t).resolve() / "ev"
        ev.mkdir()
        ortam = {**os.environ, "HOME": str(ev), "APPDATA": str(ev), "LOCALAPPDATA": str(ev)}
        onekler = [("", [])]
        if hedef == "macos":
            onekler = [(m, ["arch", f"-{m}"]) for m in mimariler(klasor / f"{UYGULAMA}.app" / "Contents" / "Frameworks" / "libnnsim_godot.dylib")]
        for ad, onek in onekler:
            for seviye in SEVIYELER:
                gunluk = ev / f"{ad}{seviye}.log"
                komut = [*onek, oyun, "--headless", "--log-file", gunluk, "--", "--no-save", "--screen=training", f"--level={seviye}", "--setup=solution", "--warmup=3", "--duman"]
                try:
                    r = calistir(komut, cwd=t, env=ortam, timeout=360)
                    kod, metin = r.returncode, r.metin
                except subprocess.TimeoutExpired:
                    kod, metin = "süre doldu", ""
                metin += gunluk.read_text(encoding="utf-8", errors="replace") if gunluk.is_file() else ""
                tamam = re.search(r"duman testi tamam: ([^;]*)", metin)
                hatalar = [s for s in metin.splitlines() if re.search(r"ERROR|Parse Error|Failed to|Cannot |Can't ", s)]
                if kod == 0 and tamam and not hatalar:
                    print(f"çalıştı{' (' + ad + ')' if ad else ''}: {tamam.group(1)}", flush=True)
                else:
                    sorunlar.append(f"{seviye} {ad} açılmadı (çıkış {kod}): " + (" | ".join(hatalar[:5]) or metin[-1500:]))
        return sorunlar


def main():
    for akis in (sys.stdout, sys.stderr):
        akis.reconfigure(encoding="utf-8")
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--hedef", choices=sorted(HEDEFLER), default=calistir_sistemi() or None)
    a.add_argument("--godot", default=os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot")
    a.add_argument("--eklenti", type=Path, help="derlemek yerine bu hazır eklentiyi kullan")
    a.add_argument("--cikti", type=Path, default=DEPO / "paket", help="zip'in konacağı klasör (varsayılan: paket/)")
    a.add_argument("--denemesiz", action="store_true", help="paketi denetle ama oyunu çalıştırma")
    s = a.parse_args()
    if not s.hedef:
        a.error("--hedef verin: windows ya da macos")
    s.godot = Path(s.godot).resolve()
    if not s.godot.is_file():
        a.error(f"Godot bulunamadı: {s.godot} (--godot ile verin)")
    izlenmeyen = oku("git", "ls-files", "--others", "--exclude-standard", "--", "shell", "content", cwd=DEPO)
    if izlenmeyen:
        print("Not: git'e eklenmemiş şu dosyalar pakete girmez:\n" + izlenmeyen)

    with tempfile.TemporaryDirectory(prefix="nnsim-paket-") as t:
        gecici = Path(t).resolve()
        klasor = gecici / "cikti" / UYGULAMA
        klasor.mkdir(parents=True)
        adim("Rust eklentisi")
        eklenti = s.eklenti.resolve() if s.eklenti else eklenti_derle(s.hedef, gecici)
        adim(f"Dışa aktarma: {s.hedef}, sürüm {surum()}")
        disa_aktar(s.godot, s.hedef, eklenti, gecici / "ara", klasor)
        metinleri_yaz(s.hedef, klasor, eklenti, s.godot)
        mimari = "x64" if s.hedef == "windows" else "evrensel" if len(mimariler(eklenti)) > 1 else mimariler(eklenti)[0]
        zip_yolu = s.cikti.resolve() / f"{UYGULAMA}-{surum()}-{s.hedef}-{mimari}.zip"
        zip_yap(klasor, zip_yolu)
        adim(f"Denetim ve deneme: {zip_yolu.name}")
        sorunlar = dene(zip_yolu, s.hedef, [str(Path.home()), str(DEPO), str(gecici)], s.hedef == calistir_sistemi() and not s.denemesiz)
    if sorunlar:
        zip_yolu.unlink()
        sys.exit("\nPAKET HAZIR DEĞİL:\n" + "\n".join(f"- {x}" for x in sorunlar))
    ozet = hashlib.sha256(zip_yolu.read_bytes()).hexdigest()
    print(f"\nHazır: {zip_yolu}\n{zip_yolu.stat().st_size / 1e6:.0f} MB · sha256 {ozet}")


if __name__ == "__main__":
    main()
