# NN-SIM

**Kendi yapay zekânızı tasarlayın, eğitin, sınava sokun.** Araba, drone, uçak, robot köpek ve iniş roketi: onları süren beyni siz yetiştirirsiniz.

[Oyunu indirin](#oyunu-indirin) · [In English](#in-english) · [Kaynak koddan çalıştırma](#gerekenler) · [Lisans: MIT](#lisans)

![Robot Laboratuvarı'nın eğitim ekranı: solda yürümeyi öğrenen robot ve öğrenme eğrisi, sağda sensörlerden beyne, motorlara ve ödüle giden canlı şema](reports/ekran/tanitim_egitim.jpg)

*Eğitim ekranı: 64 robot aynı anda yürümeyi deniyor. Sağdaki canlı şema, izlenen robotun o anda ne hissettiğini, beyninin ne karar verdiğini ve kaç puan aldığını gösteriyor.*

## Oyunu indirin

Windows ve Mac için hazır zip'ler [Releases sayfasında](https://github.com/mekaca/rl-sim/releases). Rust ya da Godot kurmanız gerekmez.

- **Windows 10 ya da 11:** zip'e sağ tıklayıp "Tümünü Ayıkla" deyin, çıkan klasördeki `NN-SIM.exe` dosyasını açın. Mavi uyarı penceresinde "Ek bilgi"ye, sonra "Yine de çalıştır"a basın.
- **Mac (Apple ya da Intel işlemci):** NN-SIM'i Uygulamalar klasörüne sürükleyip açın. macOS engelleyince Sistem Ayarları > Gizlilik ve Güvenlik sayfasında "Yine de Aç"a basın.

Uyarıların nedeni, oyunun ücretli geliştirici imzasının olmaması. Windows 11'de "Akıllı Uygulama Denetimi" açıksa oyun hiç açılmaz.

## Nasıl oynanır?

Her seviye beş adımdan oluşur:

1. **Brifing:** görevi ve yeni kavramı okur, ne olacağını tahmin edersiniz.
2. **Garaj:** sensörleri, beynin (sinir ağı) büyüklüğünü, eğitim ayarlarını ve ödülü seçersiniz. Ödül bir koddur; hazır kartlardan birini alabilir ya da kendiniz yazabilirsiniz.
3. **Eğitim:** araçlar aynı anda dener, hata yapar ve öğrenir. İzler ya da hızlı ileri sararsınız.
4. **Sınav:** öğrenme durur; en iyi beyin, hakemin önünde tek başına denenir.
5. **Sonuç:** yıldızlarınızı ve neyin neden öyle olduğunu görürsünüz.

İşin püf noktası ödülde: ajan, kastettiğinizi değil yazdığınızı yapar. Yanlış ödül, inmek yerine havada asılı kalan roketler ve kalkmak yerine pistte gezinen uçaklar yetiştirir.

## Beş akademi

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="reports/ekran/tanitim_surus.jpg"><img src="reports/ekran/tanitim_surus.jpg" alt="Yaya geçidinde bekleyen sarı araba ve LIDAR ışınları"></a><br>
      <b>Sürüş Akademisi</b><br>
      <i>8 seviye · evrim</i><br>
      Boş pistten yaya geçidine, yağmurlu gece sürüşüne ve şehir turuna. Arabalar pisti bilmez; LIDAR ışınları ve kamerayla görür.
    </td>
    <td width="50%" valign="top">
      <a href="reports/ekran/tanitim_ucus.jpg"><img src="reports/ekran/tanitim_ucus.jpg" alt="Ormanda numaralı bir yarış kapısına uçan drone"></a><br>
      <b>Uçuş Akademisi</b><br>
      <i>7 seviye · PPO</i><br>
      Yarış drone'ları havada kalmayı, kapılardan geçmeyi, rüzgârda uçmayı ve pili idareli kullanmayı öğrenir. Son seviyede sınav, hiç görmedikleri 20 ormanda.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="reports/ekran/tanitim_ucak.jpg"><img src="reports/ekran/tanitim_ucak.jpg" alt="Kalkıştan hemen sonra tırmanan pervaneli uçak ve yerdeki gölgesi"></a><br>
      <b>Uçak Akademisi</b><br>
      <i>7 seviye · PPO</i><br>
      Pervaneli eğitim uçağı pistten kalkmayı, rota uçmayı ve piste inmeyi, sonunda üçünü tek bir meydan turunda yapmayı öğrenir. Dersleri ödül tasarımının tuzakları ve müfredat.
    </td>
    <td width="50%" valign="top">
      <a href="reports/ekran/tanitim_robot.jpg"><img src="reports/ekran/tanitim_robot.jpg" alt="Laboratuvarda birlikte yürümeyi deneyen dört bacaklı robotlar"></a><br>
      <b>Robot Laboratuvarı</b><br>
      <i>7 seviye · PPO</i><br>
      Dört bacaklı robot önce yürümeyi, sonra yoldaki tahtaları aşmayı öğrenir. Beyin büyüklüğü, robotun duyuları, motor gücü ve sizin yazdığınız ders planı birer ders.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="reports/ekran/tanitim_uzay.jpg"><img src="reports/ekran/tanitim_uzay.jpg" alt="Mars'taki iniş alanına alçalan iniş roketi"></a><br>
      <b>Uzay Üssü</b><br>
      <i>6 seviye · PPO</i><br>
      İniş roketi Ay'a ve Mars'a yumuşakça inmeyi öğrenir. Ay'da eğitilen beyin Mars'ta ne yapar?
    </td>
    <td width="50%" valign="top">
      <a href="reports/ekran/tanitim_odul_kodu.png"><img src="reports/ekran/tanitim_odul_kodu.png" alt="Garaj ekranı: ajan şeması ve boş ödül kodu"></a><br>
      <b>Ödülü Sen Yaz</b><br>
      <i>Her akademide 1 seviye, isteğe bağlı</i><br>
      Bu seviyede ödül kodunu boş sayfadan siz yazarsınız. Dil, Python'un küçük bir alt kümesi.
    </td>
  </tr>
</table>

**Evrim:** her nesilde en çok puan toplayanlar seçilir, sonraki nesil onların biraz değiştirilmiş kopyalarıdır. **PPO:** pekiştirmeli öğrenme; beyin, beklenenden iyi sonuç veren kararları sıklaştırır.

**Durum:** oyun geliştirme aşamasında; beş akademi de oynanıyor. Arayüz ve belgeler şimdilik yalnızca Türkçe. [Hazır paketler](#oyunu-indirin) şimdilik ön sürüm: Windows paketinin görüntüsüne gerçek bir bilgisayarda henüz bakılmadı.

## In English

NN-SIM is an open-source game about designing and training AI agents. You pick an agent's sensors, the size of its neural network and its training settings, choose or write its reward function, and watch up to 200 copies learn by trial and error in a 3D world. Then comes an exam that shows what they actually learned, which is not always what you meant.

There are five academies with 40 levels in total:

- **Driving:** cars that see only through LIDAR rays and a camera, from an empty track to pedestrian crossings, night driving and a city tour. They learn by evolution (a genetic algorithm).
- **Flight:** racing drones that learn to hover, fly through gates, handle wind and save battery, then dodge trees in forests they have never seen (PPO).
- **Airplane:** a light propeller plane that learns to take off, fly a route and land, and finally to do all three in one circuit (PPO).
- **Robot lab:** a four-legged robot that learns to walk, then to cross planks with a lesson plan you design (PPO).
- **Space base:** a lander that learns to touch down on the Moon and on Mars (PPO).

Each academy also has an optional level that gives you a blank reward function to write from scratch.

The neural networks, the genetic algorithm and PPO are written from scratch in Rust. Training runs on your own CPU, with no cloud and no internet connection. The 3D front end is built with Godot 4.7.

**Language:** the game and most of the docs are in Turkish only for now.

**Download:** prebuilt packages for Windows and macOS (Apple silicon and Intel) are on the [Releases](https://github.com/mekaca/rl-sim/releases) page, as a pre-release for now. They are not code-signed. On Windows, choose "More info", then "Run anyway". On macOS, open the app once, then click "Open Anyway" under System Settings > Privacy & Security.

**Building from source:** you need stable [Rust](https://rustup.rs) and [Godot 4.7.2](https://godotengine.org/download) (the standard build, not .NET). On macOS, with `godot` on your PATH:

```bash
git clone https://github.com/mekaca/rl-sim.git && cd rl-sim
cd core && cargo build --release -p nnsim-godot && cd ..
godot --headless --path shell --import
godot --path shell
```

On Windows, use the PowerShell commands under [Windows'ta çalıştırma](#windowsta-çalıştırma). Linux has not been tried yet.

**License:** [MIT](LICENSE). Bundled third-party assets keep their own licenses, listed under [Lisans](#lisans).

## Teknik yapı

- **Çekirdek (Rust, `core/`):** simülasyon, fizik, sinir ağı, genetik algoritma, PPO, ödül dili. Eğitim oyuncunun kendi bilgisayarında, işlemcide yapılır; internet bağlantısı gerekmez.
- **Kabuk (Godot 4.7, `shell/`):** arayüz ve 3B görüntü; çekirdeği bir GDExtension olarak yükler.
- **Görünüm:** Poly Haven'ın CC0 ağaçları, binaları ve gökyüzleri, Blender'da üretilen araba, drone, uçak, havaalanı, robot, laboratuvar, roket, Ay ve Mars modelleri, seviyeye göre saat ve hava. Grafik kalitesi, yazı boyutu, kare hızı ve ses Ayarlar ekranından seçilir.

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

Bunlar oyunu kaynak koddan çalıştırmak ve geliştirmek içindir. Yalnızca oynamak için [hazır paketi indirin](#oyunu-indirin).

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

Komutlar Godot'un `godot` adıyla PATH'te olduğunu varsayar. Linux'ta henüz denenmedi.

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

Mac'te ilk 3B sahne bir dakikaya yakın bekletebilir, çünkü Godot kullanılmayacak gölgelendiricileri de derletir. İlk açılışta şu komut bekleme süresini yaklaşık dörtte bire indirir (hazır pakette bu ayar açıktır):

```bash
GODOT_MTL_SHADER_LOAD_STRATEGY=lazy godot --path shell
```

Komut satırı seçenekleri (seviyeye doğrudan gitme, oyuncu botu, ekran görüntüsü): [shell/README.md](shell/README.md).

## Birlikte geliştirme

- Önerilen akış: her iş için ayrı bir dal açın, `main`e Pull Request ile birleştirin. Depoya yazma izniniz yoksa önce kendi hesabınıza fork'layın.
- Her Pull Request'te ve `main`e her gönderimde GitHub Actions ([.github/workflows/windows.yml](.github/workflows/windows.yml)) Windows'ta eklentiyi derler, oyunu Godot'ta başsız açıp kısa bir eğitim yapar, çekirdek testlerini çalıştırır ve determinizm özetlerini Mac'teki değerlerle karşılaştırır. Yalnızca `core/`, `shell/` ya da `content/` değiştiğinde çalışır.
- Determinizm: aynı tohum her makinede aynı sonucu vermeli. `cargo run --release -p nnsim-bench -- hash --track circuit_01` komutunun son satırı her yerde `ecca30428a29f3db` olmalı (diğer özetler: [core/README.md](core/README.md)).
- Satır sonları: `.gitattributes` metin dosyalarını Windows'ta da LF tutar.
- Yeni bir betik ya da shader eklediğinizde Godot'un yanına ürettiği `.uid` dosyasını da depoya ekleyin; CI bunu denetler. `shell/assets/` klasörünü Godot içe aktarmaz (`.gdignore`); oyun oradaki modelleri ve dokuları kendisi okur.
- Depoya girmeyenler: `core/target/`, `shell/.godot/`, `python/.venv/` ve logolu özgün `tools/blender/kaynak/CarConcept.glb` (indirme bağlantısı: [tools/blender/kaynak/BENIOKU.md](tools/blender/kaynak/BENIOKU.md)).

## Hazır paket

Rust ve Godot kurmadan açılan Windows ve Mac paketlerini [tools/paket/paketle.py](tools/paket/paketle.py) yapar. Betik oyunu dışa aktarır, zip'ler, zip'i ayrı bir klasöre açıp içindekileri depoyla karşılaştırır ve beş akademiyi oradan çalıştırır; bir sorun bulursa zip'i bırakmaz.

- **GitHub'da:** [Paket iş akışı](.github/workflows/paket.yml) her paketi kendi sisteminde yapar. Paketlemeyi değiştiren Pull Request'lerde kendiliğinden, öteki zamanlarda Actions > Paket > Run workflow ile çalışır. Zip'ler koşunun "Artifacts" bölümünde 30 gün durur.
- **Kendi bilgisayarınızda:** Godot 4.7.2'nin dışa aktarma şablonları da gerekir (Godot'ta Düzenleyici > Dışa Aktarma Şablonlarını Yönet). Zip `paket/` klasörüne yazılır:

```bash
python3 tools/paket/paketle.py
```

Yeni sürüm yayımlamak için:

1. [shell/project.godot](shell/project.godot) içindeki `config/version`ı artırıp `main`e alın.
2. Paket iş akışını `main`de çalıştırın; Windows ve Mac işlerinin ikisi de yeşil olmalı.
3. İki zip'i indirip [Releases](https://github.com/mekaca/rl-sim/releases) sayfasında `v` ve sürüm numarasıyla (ör. `v0.1.0`) yayımlayın.

Paketlerde ücretli geliştirici imzası yok; Windows ve macOS ilk açılışta uyarır. Oyuncuya ne yapacağını paketteki `OKUBENI.txt` anlatır.

## Lisans

Kod ve belgeler [MIT lisansıyla](LICENSE) dağıtılır: kullanabilir, değiştirebilir ve dağıtabilirsiniz; lisans metnini ve telif satırını koruyun. Bu projede üretilen modeller ve dokular da MIT'tir.

Üçüncü taraf varlıklar kendi lisanslarıyla gelir ([shell/assets/LISANS.md](shell/assets/LISANS.md)):

- **Poly Haven** dokuları, modelleri ve gökyüzü: CC0.
- **Car Concept** araba modeli (Khronos): CC BY 4.0. Atıf satırı oyunda Ayarlar ekranının "Hakkında ve emeği geçenler" kartında görünür ve kaldırılmamalı.
- **Barlow** yazı tipi: SIL Open Font License 1.1.

Derlenen eklenti [godot-rust](https://github.com/godot-rust/gdext) kitaplığını (MPL-2.0) içerir; kaynağı o adrestedir.
