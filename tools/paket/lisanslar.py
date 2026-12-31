"""Pakete giren LISANSLAR.txt: oyunun, varlıkların, Godot'un ve Rust kitaplıklarının lisansları.

Kitaplık listesi elle tutulmaz: oyuna bağlanan sürümler cargo'dan, metinler her kitaplığın kendi kaynak
klasöründen, Godot'unkiler Godot'un kendisinden okunur. Tanınmayan bir lisans çıkarsa paketleme durur;
önce o lisansın dağıtım koşuluna bakılmalı.
"""

import json
import re
import subprocess
import tempfile
from pathlib import Path

DEPO = Path(__file__).resolve().parents[2]
TANINAN = {"MIT", "Apache-2.0", "MPL-2.0", "Zlib", "Unicode-3.0", "Unlicense", "BSD-2-Clause", "BSD-3-Clause", "ISC", "CC0-1.0", "0BSD"}
CIZGI = "=" * 100


def kitapliklar(ucluler):
    """nnsim-godot'ya bağlanan dış kitaplıklar (derlemede kullanılıp oyuna girmeyenler hariç)"""
    bulunan = {}
    for uclu in ucluler:
        m = json.loads(subprocess.run(
            ["cargo", "metadata", "--locked", "--format-version", "1", "--filter-platform", uclu],
            cwd=DEPO / "core", check=True, stdout=subprocess.PIPE).stdout)
        paket = {p["id"]: p for p in m["packages"]}
        dugum = {n["id"]: n for n in m["resolve"]["nodes"]}
        sira, gorulen = [next(i for i, p in paket.items() if p["name"] == "nnsim-godot")], set()
        while sira:
            i = sira.pop()
            if i in gorulen:
                continue
            gorulen.add(i)
            sira += [d["pkg"] for d in dugum[i]["deps"] if any(k["kind"] is None for k in d["dep_kinds"])]
        bulunan.update({(paket[i]["name"], paket[i]["version"]): paket[i] for i in gorulen if paket[i]["source"]})
    return [bulunan[k] for k in sorted(bulunan)]


def rust_bolumu(ucluler):
    liste, metinler, taninmayan = [], {}, []
    for p in kitapliklar(ucluler):
        lisans = p["license"] or "?"
        if not set(re.split(r"\s+(?:OR|AND)\s+|/", lisans.replace("(", "").replace(")", "").strip())) <= TANINAN:
            taninmayan.append(f"{p['name']} {p['version']}: {lisans}")
        ad = f"{p['name']} {p['version']}"
        liste.append(f"- {ad} · {lisans} · {p['repository'] or 'https://crates.io/crates/' + p['name']}")
        for d in sorted(Path(p["manifest_path"]).parent.iterdir()):
            if d.is_file() and d.name.upper().startswith(("LICEN", "COPYING", "NOTICE", "UNLICENSE")):
                metin = d.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n").strip()
                metinler.setdefault(metin, []).append(ad)
    if taninmayan:
        raise SystemExit("Lisansı tanınmayan kitaplık (lisanslar.py, TANINAN): " + "; ".join(taninmayan))
    s = [
        "Oyunun çekirdeği (nnsim_godot) Rust standart kitaplığını (Rust Projesi katkıcıları, MIT ya da Apache-2.0)",
        "ve aşağıdaki kitaplıkları içerir. Lisansı MPL-2.0 olanların (godot-rust) kaynak kodu değiştirilmeden kullanıldı;",
        "kaynak kod satırdaki adreste ve https://crates.io'da, lisans metni https://www.mozilla.org/MPL/2.0/ adresindedir.",
        "",
        *liste,
    ]
    for metin, adlar in metinler.items():
        s += ["", "---- " + ", ".join(adlar) + " ----", "", metin]
    return "\n".join(s)


def godot_bolumu(godot):
    with tempfile.TemporaryDirectory() as t:
        cikti = Path(t) / "godot.txt"
        subprocess.run([godot, "--headless", "--path", t, "--script", str(Path(__file__).with_name("godot_lisans.gd")), "--", str(cikti)],
                       check=True, stdout=subprocess.PIPE, timeout=120)
        return cikti.read_text(encoding="utf-8").strip()


def yaz(hedef_dosya, godot, ucluler, satir_sonu="\n"):
    varlik = DEPO / "shell" / "assets"
    bolumler = [
        ("NN-SIM", "Oyunun kodu, seviyeleri ve projede üretilen modelleri MIT lisanslıdır.\n\n" + (DEPO / "LICENSE").read_text(encoding="utf-8").strip()),
        ("VARLIKLAR (modeller, dokular, gökyüzü, yazı tipleri)", (varlik / "LISANS.md").read_text(encoding="utf-8").strip()),
        ("YAZI TİPLERİ: Barlow ve Barlow Condensed", (varlik / "yazitipi" / "OFL-Barlow.txt").read_text(encoding="utf-8").strip()),
        ("GODOT ENGINE", "Bu oyun Godot Engine ile yapıldı: https://godotengine.org/license\n\n" + godot_bolumu(godot)),
        ("RUST KİTAPLIKLARI", rust_bolumu(ucluler)),
    ]
    metin = "NN-SIM ve içindeki yazılımların, modellerin ve yazı tiplerinin lisansları\n"
    for ad, govde in bolumler:
        metin += f"\n{CIZGI}\n{ad}\n{CIZGI}\n\n{govde}\n"
    with open(hedef_dosya, "w", encoding="utf-8-sig" if satir_sonu == "\r\n" else "utf-8", newline=satir_sonu) as f:
        f.write(metin)
