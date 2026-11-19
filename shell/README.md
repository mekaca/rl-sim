# NN-SIM Godot kabuğu (Sürüş Akademisi)

Rust çekirdeğini bir GDExtension olarak yükleyen Godot 4.7 projesi. Açılış ekranı **Sürüş Akademisi** (`academy/`): sekiz seviye, brifing, garaj, gerçek zamanlı eğitim, sınav ve sonuç; çekirdek tarafı `NnsimAcademy` sınıfı. Eski prototip kabuğu ("Serbest sürüş": araba, drone, robot, uçak; `NnsimSession` ve `NnsimArena`) akademi haritasından açılıyor. Tasarım: [Yarış dikey dilimi](../docs/yaris-tasarimi.md).

Akademinin komut satırı kısayolları: `--screen=map|briefing|garage|training|exam|result|manual`, `--level=akademi_06`, `--setup=solution`, `--warmup=N`, `--unlock-all`, `--speed-index=0..4`, `--cam=0..3` (takip, genel, üstten, yandan), `--size=1280x720`, `--screenshot=dosya.png --shot-delay=4`, `--no-save` (ilerlemeyi ne okur ne yazar; denetim koşuları için), `--bot=akademi_06|hepsi --bot-shots=klasör` (oyuncu botu: düğmelere basarak oynar, ekran görüntüsü alır; `academy/bot.gd`). Oyuncunun ilerlemesi `user://akademi_ilerleme.json` dosyasında (macOS: `~/Library/Application Support/Godot/app_userdata/NN-SIM/`; Windows: `%APPDATA%\Godot\app_userdata\NN-SIM\`).

## Çalıştırma

```bash
cd core && cargo build --release -p nnsim-godot
```

```bash
godot --headless --path shell --import
```

```bash
godot --path shell
```

İlk komut eklentiyi derler. İkincisi yalnızca ilk seferde gerekir; eklentiyi projeye kaydeder. Üçüncüsü oyunu açar (Godot düzenleyicisinde `shell/project.godot` da açılabilir). Windows'taki komutlar ve notlar: [kök README](../README.md).

Eski kabuğu doğrudan açmak için `godot --path shell res://main.tscn`. Eski kabuğun başlangıç seçenekleri:

```bash
godot --path shell res://main.tscn -- --track=circuit_01 --reward=ilerleme.py --engine=ppo --warmup=40 --tab=2 --screenshot=resim.png
```

```bash
godot --path shell res://main.tscn -- --domain=plane --warmup=150 --overview
```

`--domain` alanı (car, drone, robot ya da plane), `--engine` arabanın öğrenme motorunu (ga ya da ppo; diğer alanlar PPO ile eğitilir), `--warmup=N` açılışta hızlı kipte yapılacak nesil ya da güncelleme sayısını, `--tab` açılacak sekmeyi (0 ödül kodu, 1 beyin, 2 algoritma) seçer; `--overview` kamerayı genel bakışla açar; `--screenshot` birkaç saniye sonra ekran görüntüsünü kaydedip kapanır.

## Ekranda neler var

- **Sol (araba):** 3D pist; 200 araba (turuncu: yarışta, sarı: önde giden, gri: elendi); nesil hayaletleri (erken nesiller soluk mavi, geç nesiller turuncu).
- **Sol (drone, robot, uçak):** 64 ajan aynı politikayla (sarı: öne çıkan). Drone'da numaralı 8 kapı; robotta 5 m'de bir mesafe çizgileri (robotlar aynı noktadan başlar, görüntüde şeritlere dağıtılır); uçakta pist, 3 rota noktası (sarı küreler) ve direkleri. Her güncellemeden sonra politika ortalama eylemle bir kez denenir; bu denemelerin yolları hayalet çizgiler olarak çizilir. "Kamera" düğmesi öne çıkan ajanı izlemekle parkurun tamamına bakmak arasında geçiş yapar. Uçakta eğitim bölümlerinin yarısı havada başlar (müfredat); değerlendirme her zaman pistten.
- **Sağ, üst:** alan seçimi; pist (yalnızca araba) ve ödül seçimi; öğrenme motoru (araba: Evrim ya da PPO); Eğit/Duraklat; hız (İzle 1×, 4×, 16× ya da Hızlı); "ödül hacklendi" uyarısı (arabada niyet metriğiyle, uçakta "hiç kalkmadan puan toplama" ile); durum satırı (son sonuç ve şimdiye kadarki en iyi).
- **Sağ, sekmeler:** *Ödül kodu* (düzenlenebilir kod, satır yanında canlı terim toplamları, `param(...)` satırlarına bağlı kaydırıcılar); *Beyin* (öne çıkan arabanın ağı, canlı aktivasyonlar ve en güçlü bağlantılar); *Algoritma* (`python/ga.py` ya da `python/ppo.py`, o anki aşama vurgulu, metrikler satır yanında).

## Bilinen eksikler (v0)

- Hızlı kip arayüzü nesil başına 0,1–0,3 saniye bekletiyor; eğitim arka plan iş parçacığına taşınacak.
- PPO kipinde her güncelleme arayüzü kısa süre bekletiyor (drone ve uçakta yaklaşık 0,15 sn, robotta 0,3 sn).
- Dinamik araba modeli henüz yok. Drone, robot ve uçak yalnızca PPO ile eğitiliyor.
- Geliştirme Mac'inde (macOS) `godot --headless --import` komutu işini bitirdikten sonra kapanırken çöküyor (sinyal 11). Eklenti kaydı yine de tamamlanıyor ve oyun sorunsuz çalışıyor.

## Varlıklar (gerçekçi görünüm)

- `assets/modeller/carconcept_*`: oyundaki araba. Khronos'un "Car Concept" modeli (Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH, CC BY 4.0) logoları çıkarılmış ve oyuna uyarlanmış hâliyle. Üç ayrıntı düzeyi var: izlenen araba tüm ayrıntısı ve iç mekânıyla (118 bin üçgen), park etmiş araçlar orta düzeyde (25 bin), yarışan kalabalık ve elenenler en hafif düzeyde (4 bin gövde + 4 × 660 teker). Tekerler ayrıdır ve döner; teker konumları `carconcept_bilgi.json` dosyasında. Atıf hem oyunda (haritanın altında) hem `assets/LISANS.md`'de. Özgün dosya `tools/blender/kaynak/CarConcept.glb`. Yeniden üretmek için:

```bash
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/blender/carconcept.py -- tools/blender/kaynak/CarConcept.glb shell/assets/modeller
```

- `assets/modeller/*.glb` (diğerleri): çocuk (gövde, bacak ve kol ayrı; yürür), ağaç, sokak lambası ve yedek sedan (Car Concept dosyaları yoksa kullanılır). Kaynak: `tools/blender/oyun_varliklari.py` (Blender 5.x, internetten bir şey indirmez). Yeniden üretmek için:

```bash
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/blender/oyun_varliklari.py -- shell/assets/modeller
```

- `assets/dokular`, `assets/gokyuzu`: Poly Haven'ın CC0 dokuları ve HDRI'leri (`assets/LISANS.md`).
- Varlıklar oyun açılırken doğrudan dosyadan okunur. `assets/.gdignore` yüzünden Godot düzenleyicisi bu klasörü içe aktarmaz; böylece gereksiz `.import` dosyaları ve modellerden çıkarılmış doku kopyaları oluşmaz. Bedeli: dışa aktarılan oyuna bu klasör kendiliğinden girmez; dışa aktarma kurulurken ayrıca ele alınmalı.

