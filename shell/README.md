# NN-SIM Godot kabuğu (Sürüş Akademisi)

Rust çekirdeğini bir GDExtension olarak yükleyen Godot 4.7 projesi. Açılış ekranı **Sürüş Akademisi** (`academy/`): sekiz seviye, brifing, garaj, gerçek zamanlı eğitim, sınav ve sonuç; çekirdek tarafı `NnsimAcademy` sınıfı. Eski prototip kabuğu ("Serbest sürüş": araba, drone, robot, uçak; `NnsimSession` ve `NnsimArena`) akademi haritasından açılıyor. Tasarım: [Yarış dikey dilimi](../docs/yaris-tasarimi.md).

Akademinin komut satırı kısayolları: `--screen=map|briefing|garage|training|exam|result|manual`, `--level=akademi_06`, `--setup=solution`, `--warmup=N`, `--unlock-all`, `--speed-index=0..4`, `--cam=0..3` (takip, genel, üstten, yandan), `--size=1280x720`, `--screenshot=dosya.png --shot-delay=4`, `--no-save` (ilerlemeyi ne okur ne yazar; denetim koşuları için), `--bot=akademi_06|hepsi --bot-shots=klasör` (oyuncu botu: düğmelere basarak oynar, ekran görüntüsü alır; `academy/bot.gd`). Oyuncunun ilerlemesi `user://akademi_ilerleme.json` dosyasında (macOS: `~/Library/Application Support/Godot/app_userdata/NN-SIM/`; Windows: `%APPDATA%\Godot\app_userdata\NN-SIM\`).

**Uçuş Akademisi** (haritanın üstündeki seçiciden): altı drone seviyesi, pekiştirmeli öğrenme (PPO; bütçe "tur" olarak), çekirdek tarafı `NnsimHangar` sınıfı. Ekranları `academy/ucus_*.gd`: brifing, garaj (pusula, uçuş bilgisayarı, varsa mesafe sensörü; beyin, öğrenme hızı, paralel drone sayısı, eğitimde rüzgâr, ödül), eğitim (gerçek zamanlı: 1× = saniyede 50 ortam adımı; turun sonundaki beyin güncellemesi arka planda), sınav ve sonuç; 3D görünüm `ucus_view.gd` (kameralar: takip, genel, FPV, yandan). Seviye adları `ucus_01`…`ucus_06`; aynı kısayollar çalışır (`--level=ucus_03`), ayrıca `--academy=ucus` (haritayı Uçuş Akademisi'yle açar), `--bot=ucus_03|ucus-hepsi` ve `--fps` (eğitim ekranında kare hızını yazar).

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

- `assets/modeller/agac_*`, `cali_*`, `cimen_kart*`: Poly Haven'ın CC0 ağaçları (ince yapraklı, geniş taçlı, zeytin, çam; her biri yakın 25 bin, orta 5 bin üçgen ve uzak kart), çalıları ve çimen kartları. Boyları ve taç yarıçapları `bitki_bilgi.json`'da. Kaynak: `tools/blender/bitki.py`.
- `assets/modeller/bina_*`, `cop_kutusu`, `bank`, `yangin_musluk`, `elektrik_kutusu`, `beton_bariyer`, `klima`, `kepenk`, `ortulu_araba_*`: Poly Haven'ın CC0 modüler cephelerinden birleştirilmiş beş bina (yakın ve uzak görünüm) ve sokak öğeleri; ölçüler `sehir_bilgi.json`'da. Kaynak: `tools/blender/sehir.py`.
- `assets/modeller/insan_cocuk_*`, `insan_yetiskin_*`: gerçekçi yayalar (gövde, bacak ve kol ayrı; eski çocuk modeliyle aynı eklem düzeni, `insan_bilgi.json`). Kaynak: `tools/blender/insanlar.py`; yoksa eski `cocuk_*` kullanılır.
- `assets/modeller/drone_*`, `pervane_*`, `kapi_*`, `kalkis_pisti`, `ag_parcasi`, `bayrak`: Uçuş Akademisi'nin drone'u, pervaneleri, yarış kapısı ve sahası (bu projede üretildi; `drone_bilgi.json`, `kapi_bilgi.json`). Kaynak: `tools/blender/drone_varliklari.py`.
- `assets/dokular`, `assets/gokyuzu`: Poly Haven'ın CC0 dokuları ve on HDRI'si (her seviyenin kendi gökyüzü; `assets/LISANS.md`).
- Poly Haven'ın ham dosyaları depoya girmez (`tools/blender/kaynak/polyhaven/`, yaklaşık 1 GB); indirme komutları `tools/blender/kaynak/polyhaven_bitki.md` ve `polyhaven_sehir.md` içinde.

## Grafik kalitesi

Akademi haritasındaki **Ayarlar** ekranı: Düşük, Orta, Yüksek (ilk açılış), Ultra. Seçim `user://ayarlar.json`'da; o açılış için komut satırından `--quality=dusuk|orta|yuksek|ultra`. Yüksek'te hacimsel sis, yansıma, dolaylı ışık, yoğun çimen ve yağmur açık; Ultra'da ek olarak dinamik küresel aydınlatma (SDFGI), yumuşak gölgeler ve alan derinliği. Ölçüm (Apple M4 Pro, 1600 × 900): Yüksek 87–120, Ultra 39–79 kare/sn. Çevre kodu `academy/sahne.gd`, hava `academy/atmosfer.gd`, ayar `academy/ayarlar.gd`.
- Varlıklar oyun açılırken doğrudan dosyadan okunur. `assets/.gdignore` yüzünden Godot düzenleyicisi bu klasörü içe aktarmaz; böylece gereksiz `.import` dosyaları ve modellerden çıkarılmış doku kopyaları oluşmaz. Bedeli: dışa aktarılan oyuna bu klasör kendiliğinden girmez; dışa aktarma kurulurken ayrıca ele alınmalı.
- 3D görünümler ekranın gerçek piksel çözünürlüğünde çizilir (arayüz 1600 × 900 tabanından ölçeklenir; eskiden 3D de bu mantıksal boyutta çizilip büyütülüyordu ve büyük ekranda bulanıktı). Düşük'te 0,7, Orta'da 0,85 çarpanıyla; hiçbir zaman mantıksal boyutun altına inmez (`Ayarlar.render_scale`, `world_view.gd` ve `ucus_view.gd`'de `_fit_pixels`).

Ayarlar ekranının diğer seçenekleri (hepsi aynı dosyada; o açılış için komut satırından da verilir, o zaman kaydedilmez):

- **Kare hızı sınırı:** 60, 144 (ilk açılış), ekran hızı (dikey eşitleme), sınırsız; `--fps-limit=60|144|ekran|sinirsiz`. Sınırsızken ekran kartı tam güçte çalışır (300 Hz ekranlı RTX 5070 Ti'de eğitim ekranında %80 yük, 185 W); 144'te %55 ve 136 W, görüntü aynı. Pencere arka plandayken saniyede 30 kare. Eğitimin hızı kare hızından bağımsızdır.
- **Ekran:** pencere ya da tam ekran; F11 her ekranda değiştirir. Ekran görüntüsü, bot ve `--size` koşuları pencerede kalır.
- **Ses:** ana ses düzeyi (%0–100); `--volume=0..100`.

## Arayüz ve görsel dil (22 Kasım 2026)

Hedef: hazır bir web panosu gibi değil, bir oyun gibi görünmek; oyuncuyu az yazıyla yönlendirmek. Ortak parçalar `academy/ui.gd`'de; ekranlar yalnızca bunları kullanır.

- **Yazı:** Barlow (gövde) ve Barlow Condensed (başlıklar, sayılar, ana düğmeler); oyunla gelir (`assets/yazitipi`, OFL), her makinede aynı görünür. Bulunamazsa sistem yazı tipine düşer. Barlow'da olmayan birkaç işaret (★ → ✓) sistemin yazı tipinden gelir. Bilerek yedek yazı tipi eklenmedi: Godot satır yüksekliğini yedeklerin en büyüğüne göre hesaplıyor (Noto Sans Symbols 2 ile bütün satırlar 1,7 kat açılmıştı).
- **Renk:** akademiye göre vurgu rengi: Sürüş turuncu, Uçuş camgöbeği (`UI.set_academy`; ana düğme, seçili seçenek, kaydırıcı, bölüm çizgileri). Paneller kenarlıksız, üstte ince ışık çizgisi ve yumuşak gölge; 3D görünümün üstündekiler yarı saydam ("Glass").
- **Düğmeler:** ana düğme eğik (yarış oyunu dili), parlayan; düğmeler fare üstüne gelince hafifçe büyür, basınca küçülür ve ses çıkarır. Seçili seçenek düğmelerinin dolgusu opaktır (3D'nin üstünde de okunur).
- **Simgeler:** `academy/ikon.gd`, projede çizilmiş SVG'ler; çalışırken istenen boyut ve renkte dokuya çevrilir (yıldız, kilit, hava durumu, araba, drone, beyin, sensör…).
- **Sesler:** `academy/ses.gd`; dosya yok, kısa sentez sesleri kodla üretilir: üzerine gelme, tıklama, seçim, onay, geri, hata, nesil (tur) sonu, yıldız (perdesi yükselir), başarı arpeji.
- **Geçişler:** ekranlar yumuşakça belirir; bot ve ekran görüntüsü koşularında belirmeden açılır (görüntüler yarı saydam çıkmasın).
- **Klavye:** F11 tam ekran, Esc geri (ekranın "←" düğmesi).

Ekranlar:

- **Akademi haritası** (`screen_map.gd`): arkada seçili seviyenin canlı 3D dünyası (`vitrin.gd`): sürüşte başlangıç çizgisinin gerisinde dizilmiş arabalar (öndeki sarı), uçuşta kalkış pistinin yanında süzülen drone'lar; kamera yavaşça dolaşır, sürüşte hep yolun üstünde kalır (kaldırımdaki lambalar, ağaçlar, binalar kameraya giremez); gece seviyesinde arkadan bakar (farlar kameraya dönükse hacimsel sis ışığı saçıp sahneyi pusa boğuyordu). Seviye değişince kısa bir kararmayla yeni dünya kurulur. Solda seviye paneli (ortam, ad, yıldızlar, kavram, hikâye, yeni özellik, hedefler; kazanılan hedefte onay), tek ana düğme "Brifinge geç" ve yanında "Ajan ol". Altta seviye şeridi (`seviye_seridi.gd`: numara, ad, ortam simgesi, yıldızlar, kilit, nabız gibi atan "SIRADAKİ"; geçilen seviyelerde ilerleme yolu renklenir). Üstte akademi sekmeleri, toplam yıldız, **Kavramlar** (öğrenilen kavramlar koleksiyonu; geçilmemiş seviyeninki kilitli), Serbest sürüş, Ayarlar. Bütçe ve kurallar haritadan kalktı (brifingde). Kullanılmayan "Ajanlarım" ve "Akademi" düğmeleri kalktı. `--screen=map --level=akademi_07` haritayı o seviye seçili açar.
- **Sonuç** (`kutlama.gd`, iki akademide ortak): yıldızlar sırayla büyüyerek yerine oturur, çan sesinin perdesi her yıldızda yükselir, sonra altın konfeti; üç yıldızda başarı arpeji. Hedefler onay ya da çarpı rozetiyle, göstergeler simgeli şeritte.
- **Eğitim:** nesil (tur) sonu bandı ve hızlı ileri paneli cam görünümde; nesil bitince yumuşak bir ses.

