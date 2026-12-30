# NN-SIM: Sürüş, Uçuş ve Uçak Akademisi, Robot Laboratuvarı, Uzay Üssü

Oyuncunun kendi yapay zekâ sürücüsünü, pilotunu, robotunu ve roketini tasarlayıp eğittiği bir oyun. Oyuncu aracın sensörlerini, beynini (sinir ağı), ödül kodunu ve eğitim ayarlarını seçer; araçlar aynı anda dener ve öğrenir. Beş akademi var:

- **Sürüş Akademisi** (evrimle öğrenme): sekiz seviye; boş pistten yaya geçidine, yağmurlu gece sürüşüne ve şehir turuna. Arabalar pisti bilmez, LIDAR ışınları ve kamerayla görür.
- **Uçuş Akademisi** (pekiştirmeli öğrenme, PPO): altı seviye; yarış drone'ları havada asılı kalmayı, kapılardan geçmeyi, rüzgârda ve pili idareli kullanarak uçmayı öğrenir.
- **Uçak Akademisi** (PPO): altı seviye; pervaneli eğitim uçağı pistten kalkmayı, rota uçmayı ve süzülüş yolundan piste inmeyi öğrenir. Dersleri ödül tasarımının tuzakları (taksi yapan, korkak, durmadan tırmanan, acele eden uçak), müfredat ve eğitimde çeşitlilik.
- **Robot Laboratuvarı** (PPO): altı seviye; dört bacaklı köpek robot yürümeyi öğrenir. Dersleri ödülün davranışı belirlemesi, erken bitirme, beyin büyüklüğü, robotun duyuları (denge ve eklem hızı sensörleri) ve motor gücü; son seviye hepsini birlikte sınar.
- **Uzay Üssü** (PPO): altı seviye; dikey iniş roketi Ay'da ve Mars'ta iniş alanına yumuşakça inmeyi öğrenir. Dersleri ödülün davranışı belirlemesi (havada asılı kalan roket), ödül istismarı (zıplayan roket), hız sensörü, ufuk ve eğitimin dünyası (Ay'da eğitilen beyin Mars'ta); son seviye hepsini birlikte sınar.

Görünüm gerçekçi: Poly Haven'ın CC0 ağaçları, binaları ve gökyüzleri, Blender'da üretilen araba, drone, uçak, havaalanı, robot, laboratuvar, roket, Ay ve Mars modelleri, seviyeye göre saat ve hava; grafik kalitesi, yazı boyutu, kare hızı ve ses Ayarlar ekranından seçilir.

- **Çekirdek (Rust, `core/`):** simülasyon, fizik, sinir ağı, genetik algoritma, PPO, ödül dili.
- **Kabuk (Godot 4.7, `shell/`):** arayüz ve 3B görüntü; çekirdeği bir GDExtension olarak yükler.

## Klasörler

| Klasör | İçerik |
|---|---|
| `core/` | Rust çalışma alanı (10 paket). Ayrıntı: [core/README.md](core/README.md) |
| `shell/` | Godot projesi: akademi ekranları (`academy/`), eski prototip kabuğu, modeller, dokular ve gökyüzü (`assets/`). Ayrıntı: [shell/README.md](shell/README.md) |
| `content/` | Sürüş seviyeleri (`levels/`), uçuş seviyeleri (`ucus/`), uçak seviyeleri (`ucak/`), robot seviyeleri (`robot/`), uzay üssü seviyeleri (`uzay/`), pistler, parkurlar ve uçak rotaları, görevler, ödül programları (`rewards/*.py`) |
| `docs/` | [Oyun planı](docs/oyun-plani.md), [yarış tasarımı](docs/yaris-tasarimi.md), [uçuş tasarımı](docs/ucus-tasarimi.md), [uçak tasarımı](docs/ucak-tasarimi.md), [robot tasarımı](docs/robot-tasarimi.md), [uzay tasarımı](docs/uzay-tasarimi.md), [teknik tasarım](docs/teknik-tasarim.md), [prototip brifi](docs/prototip-brifi.md) |
| `reports/` | Ölçümler ([olcum-faz1.md](reports/olcum-faz1.md)) ve ekran görüntüleri |
| `research_notes/` | Benzer oyunlar, öğrenme bilimi ve teknik araştırma notları (İngilizce) |
| `python/` | İlk Python denemeleri (cartpole, PPO, MuJoCo ile dört bacaklı robot) |
| `tools/blender/` | Araba, drone, uçak, havaalanı, robot, laboratuvar, roket, Ay ve Mars sahası, bitki, bina ve sokak modellerini üreten Blender betikleri |

## Gerekenler

- **Rust**, kararlı sürüm: <https://rustup.rs>. Windows'ta rustup, Visual Studio Build Tools'un "C++ ile masaüstü geliştirme" bileşenini ister; kurulumun önerdiği gibi kurun.
- **Godot 4.7.2**, standart sürüm (.NET değil): <https://godotengine.org/download>.
- **Git**; Windows'ta "Git for Windows".

## Windows'ta çalıştırma

Komutlar PowerShell içindir ve Godot'un `C:\Godot` klasörüne açıldığını varsayar. Depoyu kısa bir yola klonlayın (ör. `C:\dev`); Windows'un 260 karakterlik yol sınırı derlemeyi bozabilir.

1. Depoyu indirin.

   ```powershell
   git clone https://github.com/mekaca/rl-sim.git
   ```

2. Rust eklentisini derleyin. İlk derleme birkaç dakika sürer ve `core\target\release\nnsim_godot.dll` dosyasını üretir.

   ```powershell
   cd rl-sim\core
   cargo build --release -p nnsim-godot
   cd ..
   ```

3. Eklentiyi Godot'a kaydedin (yalnızca ilk seferde). Bunun yerine Godot'un proje yöneticisinde `shell\project.godot` dosyasını içe aktarmak da olur.

   ```powershell
   C:\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --path shell --import
   ```

4. Oyunu açın (ya da düzenleyicide F5).

   ```powershell
   C:\Godot\Godot_v4.7.2-stable_win64.exe --path shell
   ```

Notlar:

- Godot açıkken Windows DLL'i kilitler. Rust kodunu değiştirdikten sonra `cargo build`'den önce oyunu ve düzenleyiciyi kapatın.
- Rust kurmadan denemek için: GitHub'a giriş yapın, **Actions → Windows** altındaki son başarılı çalıştırmanın `nnsim_godot-windows` dosyasını indirin (14 gün saklanır), içindeki DLL'i `core\target\release\` klasörüne koyun, sonra 3. ve 4. adımları yapın.
- Kurulumun çalıştığını hızlıca görmek için duman testi (yarım dakika sürer, sonunda `duman testi tamam` yazmalı):

  ```powershell
  C:\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --path shell --script res://tests/duman_testi.gd -- --no-save --screen=training --level=akademi_06 --setup=solution --warmup=3
  ```

- Oyuncunun ilerlemesi `%APPDATA%\Godot\app_userdata\NN-SIM\akademi_ilerleme.json` dosyasında. Deneme koşularında `--no-save` ilerlemeye dokunmaz: `... --path shell -- --no-save`.

## macOS'ta (ve Linux'ta) çalıştırma

Komutlar Godot'un `godot` adıyla PATH'te olduğunu varsayar.

```bash
git clone https://github.com/mekaca/rl-sim.git && cd rl-sim
```

```bash
cd core && cargo build --release -p nnsim-godot && cd ..
```

```bash
godot --headless --path shell --import
```

```bash
godot --path shell
```

Komut satırı seçenekleri (seviyeye doğrudan gitme, oyuncu botu, ekran görüntüsü): [shell/README.md](shell/README.md).

## Birlikte geliştirme

- Önerilen akış: her iş için ayrı bir dal açın, `main`e Pull Request ile birleştirin. Depoya yazma izniniz yoksa önce kendi hesabınıza fork'layın.
- Her Pull Request'te ve `main`e her gönderimde GitHub Actions ([.github/workflows/windows.yml](.github/workflows/windows.yml)) Windows'ta eklentiyi derler, oyunu Godot'ta başsız açıp kısa bir eğitim yapar, çekirdek testlerini çalıştırır ve determinizm özetlerini Mac'teki değerlerle karşılaştırır. Yalnızca `core/`, `shell/` ya da `content/` değiştiğinde çalışır.
- Determinizm: aynı tohum her makinede aynı sonucu vermeli. `cargo run --release -p nnsim-bench -- hash --track circuit_01` komutunun son satırı her yerde `ecca30428a29f3db` olmalı (diğer özetler: [core/README.md](core/README.md)).
- Satır sonları: `.gitattributes` metin dosyalarını Windows'ta da LF tutar.
- Yeni bir betik ya da shader eklediğinizde Godot'un yanına ürettiği `.uid` dosyasını da depoya ekleyin; CI bunu denetler. `shell/assets/` klasörünü Godot içe aktarmaz (`.gdignore`); oyun oradaki modelleri ve dokuları kendisi okur.
- Depoya girmeyenler: `core/target/`, `shell/.godot/`, `python/.venv/` ve logolu özgün `tools/blender/kaynak/CarConcept.glb` (indirme bağlantısı: [tools/blender/kaynak/BENIOKU.md](tools/blender/kaynak/BENIOKU.md)).

## Lisans

Kod ve belgeler [MIT lisansıyla](LICENSE) dağıtılır: kullanabilir, değiştirebilir ve dağıtabilirsiniz; lisans metnini ve telif satırını koruyun. Bu projede üretilen modeller ve dokular da MIT'tir.

Üçüncü taraf varlıklar kendi lisanslarıyla gelir ([shell/assets/LISANS.md](shell/assets/LISANS.md)):

- **Poly Haven** dokuları, modelleri ve gökyüzü: CC0.
- **Car Concept** araba modeli (Khronos): CC BY 4.0. Atıf satırı oyunda Ayarlar ekranının "Hakkında ve emeği geçenler" kartında görünür ve kaldırılmamalı.
- **Barlow** yazı tipi: SIL Open Font License 1.1.

Derlenen eklenti [godot-rust](https://github.com/godot-rust/gdext) kitaplığını (MPL-2.0) içerir; kaynağı o adrestedir.
