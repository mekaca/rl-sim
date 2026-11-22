# Robot Laboratuvarı: dördüncü ortam

**Sürüm:** v0.1 · **Tarih:** 21 Kasım 2026 · **Durum:** uygulandı; oynanmayı bekliyor · **Bağlı belgeler:** [Oyun planı](oyun-plani.md) (Bölüm 5.3 Bacaklı robotlar) · [Uçak tasarımı](ucak-tasarimi.md) · [Uçuş tasarımı](ucus-tasarimi.md) · [Teknik tasarım](teknik-tasarim.md) · [Ölçüm raporu](../reports/olcum-faz1.md)

## 1. Neden bu belge

Oyun planının bacaklı robotlar alanı (Robot Laboratuvarı) için ilk dikey dilim: dört bacaklı köpek robot. Robotun fiziği dördüncü kilometre taşından beri çekirdekteydi (Rapier; PPO medyan 32 saniyelik eğitimle yürüyordu). "Yapay zekâ yürümeyi öğreniyor" bu türün en çok izlenen içeriği.

Uçuş ve Uçak Akademisi gibi pekiştirmeli öğrenmeyle (PPO) öğretir: tek beyin, aynı anda yürüyen 64 robot onun deneme kopyaları. Bir tur, her robotun 128 adımlık (2,56 sn) denemesi ve bir PPO güncellemesidir. Turdan sonra beyin gürültüsüz bir deneme yürüyüşü yapar; sınava, **oyuncunun ödülüne göre** en iyi deneme yürüyüşünü yapan beyin girer (beyin ödülün istediğini yapar).

Dersler robota özgü: ödülün davranışı belirlemesi, denemenin ne zaman bittiği (erken bitirme), beyin büyüklüğü, sensörler (gövdenin eğimini ve bacaklarının hızını hissetmeyen robot yürüyemez) ve donanım (zayıf motorla en iyi beyin de yürüyemez); son seviye hepsini birlikte sınar.

## 2. Robot ve laboratuvar

- **Fizik** (`core/nnsim-envs/src/quadruped_env.rs`, Rapier): 8,2 kg; gövde 0,50 × 0,12 × 0,24 m kutu; her bacakta uyluk ve baldır (kapsül), kalça ve diz eklemleri yalnızca ileri geri döner (robot dönemez). Her eklemde PD konum motoru (40 Nm/rad, en çok 25 Nm). 50 Hz denetim, deneme 20 sn. Gövde 0,2 m'nin altına inerse ya da 72°'den çok devrilirse robot düştü sayılır.
- **Gözlem (26):** gövde yüksekliği, denge sensörü (IMU: gövdeye göre yerçekimi yönü ve dönüş hızı), gövde hızı, 8 eklemin açısı ve hızı. Denge sensörü ve eklem hızı sensörleri kapatılabilir (o girdiler 0 olur).
- **Eylem (8):** her eklemin hedef açısının varsayılan duruştan sapması.
- **Bu sürümde eklenenler** (hepsi varsayılanda kapalı; kapalıyken robot eskisiyle bit düzeyinde aynı, robot özeti `527d1f3642d6e7c1` değişmedi): düşünce denemeyi bitirmemek, sensörleri kapatmak, motor torku (zayıf 8, orta 15, güçlü 25 Nm), yolun üstüne dizilen tahtalar, itmeler (bir denetim adımı süren kuvvet), gövdeye yük, yükseklik tarayıcısı, motorların mekanik gücü (`power`), son biten denemenin yeri.
- **Ödül alanları:** `forward_velocity`, `lateral_velocity`, `torso_height`, `upright`, `action_sq_sum`, `power`, `foot_contacts`, `torso_contact`, `fallen`, `down`, `pushed`, `planks_crossed`, `progress`, `time_alive`, `dt`.

## 3. Seviyeler

| # | Seviye | Kavram | Başlangıç kurulumu | Çözüm | Yıldızlar | Bütçe |
|---|---|---|---|---|---|---|
| 1 | İlk Adımlar | Ödül davranışı belirler | "Ayakta dur" ödülü: robot olduğu yerde dikilir | ödülü "Yürü" yap | 20 sn düşmeden dur · 8 m · ustalık: 20 saniyede 20 m | 200 tur |
| 2 | İkinci Adımlar | Deneme ne zaman biter? Erken bitirme de ödül tasarımıdır | düşen robotun denemesi bitmiyor, yerde de puan topluyor: yürümeyi öğrenemez | "Düşünce denemeyi bitir"i aç | dur · 8 m · ustalık: en çok 150 turluk eğitim | 200 tur |
| 3 | Misafir Robot | Beyin büyüklüğü | 1 katman × 8 nöron | 2 × 64 | dur · 8 m · ustalık: en çok 96 nöronlu beyin | 200 tur |
| 4 | Ucuz Robot | Hangi bilgi olmadan yürünmez? | denge sensörü (IMU) ve eklem hızı sensörleri kapalı | ikisini de aç | dur · 8 m · ustalık: yalnızca bir sensör | 200 tur |
| 5 | Kısık Bütçe | Donanım da önemli | zayıf motorlar (8 Nm) | güçlü ya da orta motorlar | dur · 8 m · ustalık: en çok orta güçte motor | 200 tur |
| 6 | Mezuniyet Koşusu | Her şey bir arada | beş hata birden (yanlış ödül, düşmek serbest, 8 nöronlu beyin, sensörler kapalı, zayıf motorlar) | hepsini düzelt | 20 sn düşmeden · 10 m · ustalık: orta motorla 15 m | 200 tur |

Bütün seviyelerde keşif "çok" (σ 1) ve öğrenme "yavaş" (3e-4) gelir: robot bu ayarlarla güvenilir öğreniyor (Bölüm 4b). Seviyeler `content/robot/robot_0N.json`, ödüller `content/rewards/robot_ayakta.py` ve `robot_yuru.py`.

**Sınav:** en iyi beyin 20 saniye gürültüsüz yürür; sınavda düşmek denemeyi her zaman bitirir. Yıldız ölçüleri: `survived`, `distance`, `mean_height`, `energy_per_m`, `speed`, `drift`. İpucu bitiş nedenine ve duruma ("still", "short", "crawl", "fallen", "drift", "slow", "third") ve kuruluma (ödül, deneme kuralı, IMU, motor) göre seçilir.

## 3b. Keşfettiren akış ve ustalık yıldızları (22 Kasım 2026)

[Öğrenme denetiminin](ogrenme-denetimi.md) ikinci adımı, [Uzay Üssü'nün pilotundan](uzay-tasarimi.md) sonra:

- **Birikimli garaj.** Seçenekler bir seviye önce açılıyor ve sonra garajda kalıyor: "Düşünce denemeyi bitir" 1. seviyede (kart robotla birlikte anlatıyor), sensörler 3. seviyede, motorlar 4. seviyede. Böylece 2., 4. ve 5. seviyede yeni açılan tek seçenek artık cevap değil; 3. seviyede sensörler, 4. seviyede motorlar yanıltıcı seçenek. Başlangıç ve çözüm kurulumları değişmedi.
- **Yıldızlar:** ★ 20 sn düşmeden dur, ★★ hikâyedeki hedef (8 m; mezuniyette 10 m), ★★★ ustalık. 1–5. seviyelerin çözüm kurulumu aynı (2 × 64 beyin, "Yürü", düşünce biter, iki sensör, güçlü motor), bu yüzden düz çözüm hepsinde aynı yürür: 8 eğitimin 7'si 8 m'yi geçiyor (6,5–31,7 m).

| Seviye | Ustalık (★★★) | Düz çözüm | Ustalık ayarıyla ★★★ |
|---|---|---|---|
| 1 İlk Adımlar | 20 saniyede 20 m | 2/8 | "İleri yürüme" 2: 8/8 (22–40 m) |
| 2 İkinci Adımlar | aynısını en çok 150 turluk eğitimle | 0/8 (200 tur) | 150. turda "Sınava geç": 6/8 (170: 7/8) |
| 3 Misafir Robot | aynısını en çok 96 nöronlu beyinle | 0/8 (128) | 2 × 48: 7/8 (2 × 32: 3/8; 1 × 64: 1/8; 1 × 32 ve 2 × 16: 1/8) |
| 4 Ucuz Robot | aynısını yalnızca bir sensörle | 0/8 | denge sensörü kapalı: 8/16 (eklem hızı kapalı: 1/8; denge kapalı + "İleri yürüme" 2: 4/8) |
| 5 Kısık Bütçe | aynısını en çok orta güçte (15 Nm) motorla | 0/8 (25 Nm) | orta motor: 6/8 |
| 6 Mezuniyet Koşusu | orta motorla 15 m | 0/8 | orta motor + "İleri yürüme" 2: 6/8 (yalnızca orta motor: 5/8) |

  Sonuç ekranı 1., 2. ve 6. seviyede ustalık ölçüsünün düz çözümle yapılan eğitimlerdeki dağılımını gösteriyor. Ustalık ipucu ("third") düşme ve sürünme ipuçlarından sonra, enerji, yana kayma ve "yavaş" ipuçlarından önce geliyor.

  Denenip alınmayanlar: "Yana kayma cezası"nı büyütmek (1,5'te robotların yarısı yürüyemiyor, 2'de hiçbiri yürümüyor: büyük ceza davranışı öldürüyor; yana kayma ipucu artık bunu önermiyor), küçük beyinler (bkz. 3. seviye). Erken sınav yalnızca 2. seviyede: robotların en iyi beyni çoğunlukla 150. turdan sonra bulunuyor (8'in 6'sında 159–187. tur), daha erken sınav denenmedi.

## 4. Kalibrasyon

Ölçüm aracı: `nnsim-bench robot --level robot_0N --setup garage|solution --seeds 8`.

### 4a. Sonuçlar (Apple M4 Pro, 8 tohum)

İlk kalibrasyon (21 Kasım 2026, eski yıldızlarla: ★★ 4 m, ★★★ 8 m; ustalık kalibrasyonu Bölüm 3b'de).

| Seviye | Kavram | Başlangıç kurulumu | Çözüm |
|---|---|---|---|
| 1 İlk Adımlar | Ödül davranışı belirler | 8 × ★ | 7 × ★★★, 1 × ★★ |
| 2 İkinci Adımlar | Erken bitirme | 1 × ★★★, 7 × ★ | 7 × ★★★, 1 × ★★ |
| 3 Misafir Robot | Beyin büyüklüğü | 8 × ★ | 7 × ★★★, 1 × ★★ |
| 4 Ucuz Robot | Sensörler | 8 × ★ | 7 × ★★★, 1 × ★★ |
| 5 Kısık Bütçe | Donanım (motor gücü) | 1 × ★★★, 1 × ★★, 6 × ★ | 7 × ★★★, 1 × ★★ |
| 6 Mezuniyet Koşusu | Hepsi bir arada | 8 × ★ | 7 × ★★★, 1 × ★★ |

Tek eğitimin süresi (çözüm kurulumu, 200 tur, bir tohum; oyundaki Hızlı ileriye yakın): 1. seviye 96 sn, 6. seviye 80 sn. İzleme kipinde (1× = gerçek zaman) bir tur 2,56 sn: 200 tur 8,5 dk. Ham çıktılar: `reports/olcum/robot_lab/`.

### 4b. Kalibrasyondan öğrenilenler

- **Keşif ve öğrenme hızı robotta kritik.** Akademi varsayılanlarıyla (σ 0,5, öğrenme 1e-3) 150 turda 4 tohumun 1'i 8 m yürüdü; σ 1 ve 3e-4 ile (dördüncü kilometre taşının ayarları) 8'in 6'sı, 200 turda 7'si.
- **En iyi beyin oyuncunun ödülüyle seçilir.** İlk sürümde deneme yürüyüşleri seviyenin hedeflerine göre puanlanıyordu: "Ayakta dur" ödülüyle eğitilen beyinlerden şans eseri yürüyen biri seçilip ★★ alabiliyordu. Artık beyin ödülün istediğini yapar.
- **Enerji dersi yok.** Motor gücünü cezalandıran ödül (100 J başına 0,05–0,3) robotu tembelleştirdi: bacaklarını oynatmayı denemeyen robot yürümeyi hiç bulamıyor (8 tohumun çoğu yerinde kaldı).
- **Tahta engel dersi yok.** 5 cm'lik tahtaları düz zeminde eğitilen robot da geçiyor; tahtalarla eğitmek ise öğrenmeyi bozuyor (4 tohumun hiçbiri yürümedi). Müfredat gerekir (önce düz, sonra alçak tahtalar).
- **Ufuk dersi zayıf.** Kısa ufuk (γ 0,9) robotu çoğu kez yavaşlatıyor ama yürümesini engellemiyor (4 tohumun 1'i yine 8 m'yi geçti).
- **İtme dersi yok.** İtmeler ilk sürümde hiç uygulanmıyordu: çok gövdeli eklem zincirinde gövdenin hızına doğrudan eklenen anlık itiş fizik adımında kayboluyordu (testler yakaladı; itme artık bir denetim adımı süren kuvvet). Düzeltmeden sonra da ders ayrışmadı: 20 N·s'lik itmede itmeyle eğitilen robotlar da ilk itmede düştü (8'de 8); 10 N·s'lik ileri geri itmede itmesiz eğitilenlerin 3'ü sınavı geçti, itmeyle eğitilenler ise yürümeyi bile zor öğrendi (hiç ★★★ yok). Eğitimde çeşitlilik bu bütçede öğrenmeyi yavaşlatıyor; uçaktaki yan rüzgârda da böyleydi.
- **İki sensör de gerekli.** Yalnızca denge sensörü kapalıyken robotların yarısı 200 turda yine yürümeyi öğrendi (8'de 4); yalnızca eklem hızı sensörleri kapalıyken 8'de 1. İkisi birden kapalıyken 8'de 0. Dördüncü seviye bu yüzden iki sensörle.

## 5. Görünüm

- **Laboratuvar** (`shell/academy/robot_view.gd`): kapalı robotik salonu (`lab_salon.glb`), zemin işaretleri (`lab_zemin_isaretleri.glb`: başlangıç çizgisi, metre çizgileri, 5 m'de bir sayılar; aradaki metrelerin sayıları zemine yazılır), hedeflerin yol eşikleri (sarı kesik çizgi, iki ucunda koni ve yıldızlı tabela: "★★ 4 m", "★★★ 8 m"), test alanının dışında duvar boyunca eşyalar (`lab_bilgi.json`'daki yerleşim önerisinden). Işık: tavandaki ışıyan armatürler ve pencereler (parlama), tepeden gölgeli ana ışık (son seviyede alçak ve sıcak: gün batımı), test alanının üstündeki armatürlerin altında gölgesiz spotlar, Yüksek'te yansıma yoklaması, ekran uzayı yansıma ve dolaylı ışık; salonun kabuğu gölge düşürmez (çatı ana ışığı kesmesin), gölgeyi robotlar ve eşyalar düşürür.
- **Robotlar:** 64 robot üç MultiMesh'le (gövde, uyluk, baldır; sade model): her robotun şeridi kendi renginde, gövdedeki LED yürürken yeşil, yerdeyken kırmızı (kalabalıkta örnek başına özel veriyle); eğitimde düşen robot iki saniye kadar son pozunda yerde yatar. İzlenen robot ayrıntılı modelle, turuncu şeritli; denge sensörü açıksa sırtında IMU modülü, yük varsa yükü; üstünde gittiği yol (m), altında sarı halka (genel ve başlangıç kamerasında), ayağı yere basınca küçük toz. Pozlar fizikten olduğu gibi gelir (aynı eksenler, her parçanın orijini fizik gövdesinin merkezi). Bütün robotlar aynı yerden başladığı için izlenen robotun çevresindeki (takip, yan ve göz kamerasında 1,5 m, diğerlerinde 0,9 m) ve kamerayla arasındaki kopyalar çizilmez. Son deneme yürüyüşünün yolu yerde mavi çizgi, sınavda turuncu.
- **Kameralar:** takip (arkadan ve yukarıdan, gövdenin yalnızca yaw dönüşüyle), yandan, robot gözü (ön kameralardan, gövdeyle birlikte döner), genel, başlangıç çizgisi (sabit sehpa; robotu izler, uzaklaştıkça yakınlaşır).
- **Eğitim ekranı:** 1× = gerçek zaman (saniyede 50 adım), 2×, 4×, 8×; adımlar ana iş parçacığında, bir karede en çok ~9 ms (bilgisayar yetişemezse üst çubuk gerçek hızı yazar); turun sonundaki güncelleme arka planda. Hızlı ileri (20 tur) arka planda; bu sırada izlenen robot en yeni deneme yürüyüşünü kayıttan (`replay()`: 0,04 sn'de bir dokuz gövdenin pozu) bütün eklemleriyle tekrar yürür, kalabalık gizlenir, göstergeler kayıttan hesaplanır. Robotun göstergeleri: ileri hız, gövde yüksekliği (düşme sınırı ve ayakta duruş çizgisiyle), diklik göstergesi (yapay ufuk gibi), motor gücü (W), dört ayağın teması; beynin kararı: dört bacağın kalça ve diz hedef açısı ve canlı ağ, keşif gürültüsü σ; ödül terimleri; anlatıcı (deneme yürüyüşleri, sürünün bitişleri, gözlemler: olduğu yerde dikilen robotlar, yerde puan toplayan düşmüş robotlar, küçük beynin uyumsuz bacakları, IMU'suz robotun dengesizliği, zayıf motorlar, ilk adımlar).
- **Garaj vitrini:** robot döner bir tablanın üstünde sergilenir (`robot_vitrin.gd`, varsayılan duruşta); denge sensörü açılıp kapandıkça sırtındaki IMU modülü görünür ya da kaybolur.
- **Ekranlar** (`shell/academy/robot_*.gd`): harita (dört akademi: Sürüş, Uçuş, Uçak, Robot Laboratuvarı), brifing (hikâye, yeni özellik, robotun yandan şeması ve ne hissettiği, tahmin sorusu, laboratuvarın üstten haritası ve yol hedefleri, kurallar, bütçe), garaj (seviye izin veriyorsa denge sensörü ve eklem hızı sensörleri, motorlar, "Düşünce denemeyi bitir"; girdileri gruplarıyla gösteren beyin şeması, kapalı sensörün girdileri soluk; katman, nöron, öğrenme hızı, paralel robot; ödül kartları, kaydırıcılar, kod), eğitim, sınav ve sonuç (yıldızlar, yolun üstten haritası, yol, hız, gövde yüksekliği, bitiş, enerji, yana kayma, "Ne oldu?", ipucu, deneme yürüyüşleri grafiği, kavram).
- **Ekran görüntüleri:** `reports/ekran/robot_*.png`.

## 6. Bilinen eksikler

- Enerji, engel (müfredatsız), itme ve ufuk dersleri yok (Bölüm 4b); seçenekleri çekirdekte ve kurulumda duruyor.
- Robot dönemez (bacaklar düzlemsel); yürürken yönü yavaşça kayar.
