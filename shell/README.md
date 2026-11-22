# NN-SIM Godot kabuğu (Sürüş, Uçuş ve Uçak Akademisi, Robot Laboratuvarı)

Rust çekirdeğini bir GDExtension olarak yükleyen Godot 4.7 projesi. Açılış ekranı **Sürüş Akademisi** (`academy/`): sekiz seviye, brifing, garaj, gerçek zamanlı eğitim, sınav ve sonuç; çekirdek tarafı `NnsimAcademy` sınıfı. Eski prototip kabuğu ("Serbest sürüş": araba, drone, robot, uçak; `NnsimSession` ve `NnsimArena`) akademi haritasından açılıyor. Tasarım: [Yarış dikey dilimi](../docs/yaris-tasarimi.md).

Akademinin komut satırı kısayolları: `--screen=map|briefing|garage|training|exam|result|manual`, `--level=akademi_06`, `--setup=solution`, `--warmup=N`, `--unlock-all`, `--speed-index=0..4`, `--cam=0..3` (takip, genel, üstten, yandan), `--size=1280x720`, `--screenshot=dosya.png --shot-delay=4`, `--no-save` (ilerlemeyi ne okur ne yazar; denetim koşuları için), `--bot=akademi_06|hepsi --bot-shots=klasör` (oyuncu botu: düğmelere basarak oynar, ekran görüntüsü alır; `academy/bot.gd`). Oyuncunun ilerlemesi `user://akademi_ilerleme.json` dosyasında (macOS: `~/Library/Application Support/Godot/app_userdata/NN-SIM/`; Windows: `%APPDATA%\Godot\app_userdata\NN-SIM\`).

**Uçuş Akademisi** (haritanın üstündeki seçiciden): altı drone seviyesi, pekiştirmeli öğrenme (PPO; bütçe "tur" olarak), çekirdek tarafı `NnsimHangar` sınıfı. Ekranları `academy/ucus_*.gd`: brifing, garaj (pusula, uçuş bilgisayarı, varsa mesafe sensörü; beyin, öğrenme hızı, paralel drone sayısı, eğitimde rüzgâr, ödül), eğitim (gerçek zamanlı: 1× = saniyede 50 ortam adımı; turun sonundaki beyin güncellemesi arka planda), sınav ve sonuç; 3D görünüm `ucus_view.gd` (kameralar: takip, genel, FPV, yandan). Seviye adları `ucus_01`…`ucus_06`; aynı kısayollar çalışır (`--level=ucus_03`), ayrıca `--academy=ucus` (haritayı Uçuş Akademisi'yle açar), `--bot=ucus_03|ucus-hepsi` ve `--fps` (eğitim ekranında kare hızını yazar).

**Uçak Akademisi** (seçicinin üçüncüsü): altı pervaneli eğitim uçağı seviyesi (rota: pistten kalk, rota noktalarına uç; iniş: son yaklaşmadan piste in, pistte dur), pekiştirmeli öğrenme (PPO; bir tur her uçak için 128 adım, 5,1 sn), çekirdek tarafı `NnsimAirfield` sınıfı. Ekranları `academy/ucak_*.gd`: brifing (rota haritası ve yan kesit, kurallar), garaj (pusula ve uçuş göstergeleri, inişte ILS; beyin, öğrenme hızı, seviye izin veriyorsa keşif, paralel uçak sayısı, müfredat, çeşitli yaklaşmalar, eğitimde rüzgâr; ödül ve kaydırıcıları), eğitim (gerçek zamanlı: 1× = saniyede 25 ortam adımı, 2×, 4×, 8×; Hızlı ileri 10 tur, arka planda, bu sırada izlenen uçak en yeni deneme uçuşunu kayıttan tekrar uçar; turun sonundaki beyin güncellemesi arka planda; biten denemeler çekirdeğin bitiş kodlarından (`last_ends`: kazada enkaz, bitiren ve duran uçak bir an yeşil); uçağın göstergeleri: yapay ufuk, hız, irtifa, dikey hız, pusula, motor, inişte süzülüş yolu ve eksen sapması; beynin kararı, keşif gürültüsü σ, ödül terimleri, anlatıcı), sınav ve sonuç (kalkış, varılan nokta, bitirme süresi; ya da teker koyma hızı, nişan noktasına ve eksene göre yeri, durduğu yer). 3D görünüm `ucak_view.gd`: havaalanı (işaretli pist, kenar ışıkları, iniş seviyelerinde PAPI ve yaklaşma ışıkları, taksi yolu, apron, hangarlar, kule, rüzgâr tulumu, çit), tarlalar ve ağaçlar (`sahne.gd`'deki `build_airfield`), rota halkaları, 64 uçak (kalabalık sade modelle, izlenen uçak kumanda yüzeyleri ve pervanesi dönen ayrıntılı modelle); kameralar: takip, pilot gözü, kule, yandan, genel. Seviye adları `ucak_01`…`ucak_06`; aynı kısayollar çalışır (`--level=ucak_02`, `--academy=ucak`), ayrıca `--bot=ucak_03|ucak-hepsi|ucak-hepsi-hazir` (çözüm ya da başlangıç kurulumuyla oynar, sınav ölçülerini yazar), `--cam=0..4` ve `--kamera-turu=klasör` (ısınmadan sonra her kameradan bir ekran görüntüsü alıp kapanır; `--tur-bekle=6`).

**Robot Laboratuvarı** (seçicinin dördüncüsü; haritanın üstünde kısa adlar: Sürüş, Uçuş, Uçak, Robot Laboratuvarı): altı dört bacaklı robot köpek seviyesi (ödül, deneme kuralı, beyin büyüklüğü, denge sensörü, motor gücü ve hepsi bir arada mezuniyet), pekiştirmeli öğrenme (PPO; bir tur her robot için 128 adım, 2,56 sn), çekirdek tarafı `NnsimRobotLab` sınıfı. Ekranları `academy/robot_*.gd`: brifing (hikâye, yeni özellik, robotun yandan şeması ve ne hissettiği, tahmin sorusu, laboratuvarın üstten haritası ve yol hedefleri, kurallar, bütçe), garaj (dönen robot vitrini `robot_vitrin.gd`: denge sensörü açıksa sırtında IMU modülü; her zaman açık sensörler; seviye izin veriyorsa denge sensörü (IMU) ve eklem hızı sensörleri, motorlar zayıf 8 / orta 15 / güçlü 25 Nm, "Düşünce denemeyi bitir"; girdileri gruplarıyla gösteren beyin şeması ve `cost_json`'dan giriş sayısı, katman, nöron, öğrenme hızı, paralel robot sayısı; ödül kartları, kaydırıcılar, kod; çekirdekte olup henüz hiçbir seviyenin açmadığı keşif, ufuk, yükseklik tarayıcısı, eğitimde engel, itme ve yük seçenekleri de seviye açarsa görünür), eğitim (gerçek zamanlı: 1× = saniyede 50 ortam adımı, 2×, 4×, 8×; adımlar ana iş parçacığında, bir karede en çok ~9 ms, bilgisayar yetişemezse üst çubuk gerçek hızı yazar; turun sonundaki beyin güncellemesi arka planda; Hızlı ileri 20 tur, arka planda, bu sırada izlenen robot en yeni deneme yürüyüşünü `replay()` kaydından bütün eklemleriyle tekrar yürür, kalabalık gizlenir; düşen robot bir an yerde yatar; itme olursa (çekirdekte var, şimdilik hiçbir seviye kullanmıyor) izlenen robota karşıdan bir top çarpar, itmenin yönünde ok ve parlama, kalabalıkta küçük parlama; robotun göstergeleri: ileri hız, gövde yüksekliği ve düşme sınırı, diklik göstergesi, motor gücü, dört ayağın teması; beynin kararı: sekiz eklemin hedef açısı ve canlı ağ, keşif gürültüsü σ, ödül terimleri, anlatıcı ve sürünün bitişleri), sınav ve sonuç (yıldızlar, yol, hız, gövde yüksekliği, bitiş, enerji, yana kayma, ipucu, deneme yürüyüşleri grafiği, kavram). 3D görünüm `robot_view.gd`: kapalı robotik salonu (`lab_salon.glb`, tavandaki ışıyan paneller, tepeden gölgeli ana ışık, test alanının üstünde spotlar, yansıma yoklaması), zemin işaretleri (başlangıç çizgisi, metre çizgileri ve sayıları), hedeflerin yol eşikleri (sarı çizgi, koniler, yıldızlı tabelalar), duvar boyunca eşyalar (test alanının dışında), 64 robot (kalabalık üç MultiMesh'le: gövde, uyluk, baldır; her robotun şeridi kendi renginde, LED yürürken yeşil, düşünce kırmızı; izlenen robot ayrıntılı modelle, IMU açıksa sırtında modülü), son deneme yürüyüşünün yolu yerde; kameralar: takip, yandan, robot gözü, genel, başlangıç çizgisi. Model dosyaları yoksa basit kutular ve kapsüller çizilir. Seviye adları `robot_01`…`robot_06`; aynı kısayollar çalışır (`--level=robot_01`, `--academy=robot`, `--setup=solution`, `--warmup=N`, `--cam=0..4`, `--fps`, `--kamera-turu=klasör --tur-bekle=6`; `--tur-hizli` turun sonunda Hızlı ileriye basıp kayıttan tekrarın görüntüsünü de alır, `--sinav-goruntusu=dosya.png` kapanmak yerine sınava geçip sınav yürüyüşünün görüntüsünü alır, `--sonuc-goruntusu=dosya.png` sonuç ekranının görüntüsünü alıp kapanır; `--screen=result` ile sınav izlenmeden hesaplanır), ayrıca `--bot=robot_03|robot-hepsi|robot-hepsi-hazir` (çözüm ya da başlangıç kurulumunu garajda düğmelere basarak kurar, eğitir, sınava sokar, yıldızları ve sınav ölçülerini yazar).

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
- `assets/modeller/robot_*`, `lab_*`: Robot Laboratuvarı'nın robot köpeği (gövde, uyluk ve baldır ayrı; her parçanın orijini fizikteki gövdenin merkezi, ayrıntılı ve sade sürüm; IMU modülü ve yük) ve laboratuvarı (salon, zemin işaretleri, eşyalar); ölçüler `robot_bilgi.json` ve `lab_bilgi.json`'da. Kaynak: `tools/blender/robot_varliklari.py`.
- `assets/modeller/ucak_*`, `havaalani_*`: Uçak Akademisi'nin eğitim uçağı (ayrıntılı ve sade model, ayrı kumanda yüzeyleri ve pervane) ve havaalanı (hangar, kule, rüzgâr tulumu, pist lambası, PAPI, tabelalar, çit, yakıt kamyonu); bu projede üretildi, ölçüler ve menteşe eksenleri `ucak_bilgi.json` ve `havaalani_bilgi.json`'da. Kaynak: `tools/blender/ucak_varliklari.py`.
- `assets/dokular`, `assets/gokyuzu`: Poly Haven'ın CC0 dokuları ve on HDRI'si (her seviyenin kendi gökyüzü; `assets/LISANS.md`).
- Poly Haven'ın ham dosyaları depoya girmez (`tools/blender/kaynak/polyhaven/`, yaklaşık 1 GB); indirme komutları `tools/blender/kaynak/polyhaven_bitki.md` ve `polyhaven_sehir.md` içinde.

## Grafik kalitesi

Akademi haritasındaki **Ayarlar** ekranı: Düşük, Orta, Yüksek (ilk açılış), Ultra. Seçim `user://ayarlar.json`'da; o açılış için komut satırından `--quality=dusuk|orta|yuksek|ultra`. Yüksek'te hacimsel sis, yansıma, dolaylı ışık, yoğun çimen ve yağmur açık; Ultra'da ek olarak dinamik küresel aydınlatma (SDFGI), yumuşak gölgeler ve alan derinliği. Ölçüm (Apple M4 Pro, 1600 × 900): Yüksek 87–120, Ultra 39–79 kare/sn. Uçak Akademisi'nde (64 uçak, Yüksek, 1600 × 900, `--disable-vsync` ile) kameraya göre 190–265 kare/sn. Robot Laboratuvarı'nda (64 robot, salon ve 79 eşya, Yüksek, 1600 × 900, `--disable-vsync`, 1× canlı eğitim; makinede aynı anda 13 çekirdek kullanan bir kalibrasyon koşarken) kameraya göre 171–255 kare/sn; 8×'te gerçekleşen hız 8× ve 100–190 kare/sn. Çevre kodu `academy/sahne.gd`, hava `academy/atmosfer.gd`, ayar `academy/ayarlar.gd`.
- Varlıklar oyun açılırken doğrudan dosyadan okunur. `assets/.gdignore` yüzünden Godot düzenleyicisi bu klasörü içe aktarmaz; böylece gereksiz `.import` dosyaları ve modellerden çıkarılmış doku kopyaları oluşmaz. Bedeli: dışa aktarılan oyuna bu klasör kendiliğinden girmez; dışa aktarma kurulurken ayrıca ele alınmalı.

