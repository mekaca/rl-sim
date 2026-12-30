# NN-SIM — Oyun Planı

**Sürüm:** v1.0 · **Tarih:** 18 Kasım 2026 · **Durum:** Onaylandı (açık kalanlar: oyunun adı, bütçe)
**Dayanak:** [Araştırma raporu](<../reports/RL ajan eğitim oyunu araştırması.md>) · **Faz 1 belgeleri:** [Prototip brifi](prototip-brifi.md), [Teknik tasarım](teknik-tasarim.md) · Çalışma adı geçicidir (bkz. Bölüm 19).

---

## 0. Tek sayfada plan

NN-SIM, oyuncunun aklına gelebilecek her makineye — arabalardan uçaklara, yürüyüp koşan robotlardan roketlere, kendi tasarladığı yaratıklara kadar — kendi yapay zekâsını kurup binlerce denemede öğrenmesini izlediği bir simülasyon oyunu. Oyuncu ödülü, sensörleri, beyni (sinir ağını) ve öğrenme yöntemini kaydırıcılarla, düğümlerle ya da doğrudan kodla belirler. Arkadaki gerçek RL ve sinir ağı kodu her an ekranda canlı olarak görünür. Öğrenmek isteyen için oyun bir akademiye, sadece oynamak isteyen için bir optimizasyon ve yarış oyununa dönüşür.

- **Kapsam:** Kara, hava, bacaklı robotlar, robot kolları, su, uzay, çok ajanlı dünyalar, klasik mini oyunlar ve yaratıklar; üstüne oyuncunun parça parça kendi makinesini kurduğu **Atölye**. "Her şey" tek bir ortak ajan modeliyle mümkün olur: her yeni makine yeni bir oyun değil, yeni içeriktir.
- **Farkımız:** (1) çok alanlılık, (2) **Canlı Kod**: her ayarın gerçek kodu ve eğitim sırasında çalışan algoritmanın canlı izi, (3) projeyi gerçek Python'a aktarma, (4) ödül hacklemenin ana mekanik olması, (5) doğrulanmış, adil ligler.
- **Gerçekçi teknik çerçeve:** Eğitim oyuncunun bilgisayarında yapılır. Ajanlar **hesap sınıflarına** ayrılır: Hafif dakikalar içinde öğrenir, Orta yaklaşık 15 dakikada, Ağır ise arka planda ve GPU desteğiyle. Araba sınıfı araştırmada desteklendi; robot ve uçak süreleri prototipte ölçülecek.
- **Platform:** Önce PC (Steam), 3D. Tarayıcıda çalışan "lite" sürüm ve okul sürümü sonra.
- **Süreç:** Plan (şimdi) → Prototip ve teknik denemeler (~3 ay) → Dikey dilim, Steam sayfası ve demo → Erken Erişim → 1.0.

## 1. Vizyon ve tasarım sütunları

> **Bir makine seç ya da kendin yap. Ona ne istediğini anlat. Binlerce denemede öğrenmesini izle. İstersen beyninin içini satır satır gör.**

| Sütun | Anlamı | Tasarıma etkisi |
|---|---|---|
| **Her şey eğitilebilir** | Araba, uçak, robot, roket, tekne, yaratık… | Ortak ajan modeli, parça tabanlı Atölye, modlanabilir içerik |
| **Öğrenme bir gösteridir** | İlk beceriksiz denemeden ustalığa geçişi izlemek en keyifli an | Nesil hayaletleri, zaman atlamalı özetler, "ilk adım" anlarının otomatik yakalanması, video stüdyosu |
| **Şeffaf beyin** | Hiçbir şey kara kutu değil | Her kaydırıcının kod karşılığı, her kod satırının canlı değeri, ağın içini görme |
| **Niyet ≠ ödül** | Makineye ne istediğini doğru anlatmak oyunun asıl becerisi | Gizli niyet metriği, İstismar Kodeksi, ödül hackleme bulmacaları |
| **Katmanlı derinlik** | Herkes kendi seviyesinde oynar | Hazır ayar → kaydırıcı → düğüm → kod → Python'a aktarma |
| **Adil ve yerel** | Eğitim oyuncunun makinesinde, rekabet doğrulanmış | Ligde sunucu tarafında yeniden simülasyon, kazanmak için öde yok |

## 2. Kimler oynayacak?

| Oyuncu tipi | Ne istiyor | Ana mod | Başarı anı |
|---|---|---|---|
| **Meraklı izleyici** ("AI learns to X" videolarının kitlesi) | Videolarda gördüğünü kendisi yaşamak | Kampanya, Serbest mod | "Robotum ilk adımını attı!" |
| **Optimizasyoncu** (Zachtronics, Factorio, The Farmer Was Replaced oyuncusu) | Verimlilik, bütçe, sıralama | Meydan okumalar, Lig | "Histogramda ilk %5'teyim." |
| **Öğrenen** (öğrenci, yazılımcı, ML'e geçmek isteyen) | Kavramları gerçekten anlamak, gerçek koda geçmek | Akademi, Laboratuvar | "PPO'nun her satırını anladım, projemi Python'a aktardım." |
| **İçerik üreticisi** | Video malzemesi, komik istismarlar, sinematik çekim | Serbest mod, Video stüdyosu | "Bu klip bir milyon izlendi." |
| **Öğretmen ve kurum** | Ders planı, ölçülebilir ilerleme | Sınıf modu | "Sınıf ödül tasarımı ödevini bitirdi." |

Ana hedef ilk üç tiptir. Öğretici katman isteğe bağlıdır ama ikinci sınıf bir özellik değildir; her ekranda bir tık uzaktadır.

## 3. Çekirdek döngü

```
   1. TASARLA ──────► 2. TAHMİN ET ─────► 3. EĞİT VE İZLE ─────► 4. TEŞHİS ET
   gövde, sensör,      "İlk turu kaçıncı     nesiller, hayaletler,    ödül çubukları,
   beyin, ödül         nesilde atar?"        canlı kod                niyet metriği, koç
        ▲                                                                   │
        └──────── 6. PAYLAŞ VE YARIŞ ◄────────── 5. İYİLEŞTİR ◄─────────────┘
```

**Örnek bir 15 dakika (Hangar, planör görevi):**

1. Oyuncu bir planör seçer. Görev: termiklerde (yükselen sıcak hava akımlarında) olabildiğince uzun kalmak.
2. Hazır ödül "her irtifa kazancına puan". Kod panelinde bu ödül tek satır Python olarak görünür.
3. Tahmin sorusu: "Planörler ne öğrenecek?" Oyuncu "termik arayacaklar" der.
4. Eğitim başlar, 200 planör aynı anda uçar. Üçüncü dakikada planörler termik aramak yerine dalıp burun kaldırmayı tekrarlamaya başlar, çünkü ödül sadece kazançları sayıyor, kayıpları saymıyor. Ödül yükselir, gizli niyet metriği (havada kalma süresi) düşer. Ekranda **"Ödül hacklendi!"** yazar ve klip İstismar Kodeksi'ne eklenir.
5. Teşhis: Ödül çubuklarında "irtifa kazancı" terimi toplamın %95'ini oluşturuyor. Koç ipucu verir: "Ödülün yalnızca yükselişi sayıyor."
6. Oyuncu kodda `max(0, dh)` yerine `dh` yazar ya da kaydırıcı görünümünde "kayıpları da say" anahtarını açar.
7. Yeni eğitim: Planörler termikleri bulmayı öğrenir. Oyuncu ajanını haftalık "Termik Kupası"na gönderir ve 20 saniyelik zaman atlamalı klibi paylaşır.

## 4. Ortak ajan modeli: "her şey"in anahtarı

Her ajan yedi bileşenden oluşur. Bileşenler birbirinden bağımsızdır ve takılıp çıkarılabilir: aynı ödül evrimle de PPO ile de denenebilir, aynı beyin farklı arabalara takılabilir. Yeni bir makine eklemek yeni bir oyun yazmak değil; yeni bir gövde tanımı, sensör ve motor listesi ve gerekirse küçük bir fizik modülü eklemek demektir.

| Bileşen | Ne işe yarar | Seçenekler | Oyuncu nasıl değiştirir |
|---|---|---|---|
| **Gövde** | Makinenin fiziği | Tekerlekli şasi, palet, kanat, pervane, itici, bacak ve eklemler, kütle, yay | Hazır modeller ya da Atölye'de parça parça |
| **Sensörler** | Ajanın dünyayı nasıl gördüğü | Mesafe ışınları, hız ve ivme (IMU), konum, eklem açıları, temas, rüzgâr, düşük çözünürlüklü kamera, lidar | Sensör yuvaları, sensör bütçesi |
| **Eyleyiciler** | Ajanın yapabildikleri | Gaz, fren, direksiyon; kanatçık, irtifa dümeni, itki; eklem motorları | Ayrık ya da sürekli eylem, sınırlar |
| **Beyin** | Gözlemden eyleme giden sinir ağı | Çok katmanlı ağ (MLP), evrişimli ağ (CNN), hafızalı ağ (LSTM/GRU), NEAT topolojisi; ileride transformer | Katman ve nöron sayısı, aktivasyon; düğüm ya da kod görünümü |
| **Öğrenme motoru** | Beynin nasıl öğrendiği | Evrim (GA, NEAT, CMA-ES), PPO, SAC, DQN, gösterimden öğrenme, öz-oyun | Motor seçimi, hiperparametreler |
| **Ödül** | Ne istendiğinin tarifi | Ağırlıklı terimler, kurallar, serbest kod; gizli niyet metriği ayrı tutulur | Kaydırıcı, kural/düğüm, kod, doğal dil (koç) |
| **Görev ve ortam** | Nerede ve neyi başarmalı | Pist, hava sahası, arazi, engel, rüzgâr, rakip; başarı ve bitiş koşulları | Ortam editörü, rastgeleleştirme |

## 5. İçerik evreni

"Aklımıza gelebilecek her şey" üç katmanda gerçekleşir: (a) bizim hazırladığımız alanlar ve görevler, (b) oyuncunun Atölye'de kurduğu makineler, (c) topluluğun ve mod geliştiricilerinin eklediği içerik.

Tablolardaki kısaltmalar: **Sınıf** = hesap sınıfı (H Hafif, O Orta, A Ağır, D Deneysel; bkz. Bölüm 6). **Faz** = ilk geleceği aşama (P Prototip, DD Dikey dilim, EA Erken Erişim, 1.0, S Sonrası).

### 5.1 Kara araçları (Garaj)

| Araç | Öğreneceği beceriler | Öne çıkan RL dersi | Sınıf | Faz |
|---|---|---|---|---|
| Go-kart | İlk tur, viraj | Ödül nedir? | H | P |
| Yarış arabası (sokak, GT) | Tur süresi, yarış çizgisi, sollama | Ödül şekillendirme, genelleme | H | P |
| Açık tekerlekli formül arabası | Yüksek hız, aerodinamik tutunma | Hız ile güvenlik arasındaki denge | H/O | DD |
| Ralli arabası | Toprak ve kar zeminde kayma kontrolü | Zemin rastgeleleştirmesi | O | EA |
| Drift arabası | Kontrollü kayma, stil puanı | "Stil" gibi öznel hedefleri ödüle çevirmek | O | EA |
| Kamyon ve römork | Geri geri park | Seyrek ödül, müfredat | O | EA |
| Motosiklet | Denge ile sürüşü birlikte öğrenme | Kararsız sistemler | O | EA |
| Paletli araç | Yerinde dönüş, engebeli arazi | Farklı eylem uzayları | H | EA |
| Canavar kamyon | Engel aşma, takla atmadan inme | Uzun ufuklu görevler | O | 1.0 |
| Otonom taksi | Şerit, trafik ışığı, yaya | Kısıtlar, güvenlik, çok ajanlı trafik | O/A | EA |

### 5.2 Hava araçları (Hangar)

| Araç | Öğreneceği beceriler | Öne çıkan RL dersi | Sınıf | Faz |
|---|---|---|---|---|
| Quadcopter drone | Havada asılı kalma, kapı yarışı, paket teslimatı | Sürekli kontrol, kararlılık | H/O | P |
| Planör | Termik bulma, süzülme | Şekillendirme hataları | O | DD |
| Pervaneli eğitim uçağı | Kalkış, rota takibi, iniş | Çok aşamalı görev, müfredat | O | P |
| Akrobasi jeti | Looping, tonoz, kol uçuşu | Stil ödülü, gösterimden öğrenme | A | EA |
| Kargo uçağı | Yan rüzgârda iniş | Sağlamlık, rastgeleleştirme | O | EA |
| Helikopter | Hassas asılı kalma, askıda yük taşıma | Kararsız dinamik | A | EA |
| Dikey kalkışlı uçak (VTOL) | Dikey kalkıştan düz uçuşa geçiş | Mod değişimi | A | 1.0 |
| Sıcak hava balonu | Rüzgâr katmanlarıyla yön bulma | Dolaylı kontrol, planlama | H | EA |
| Kâğıt uçak | En uzak atış | Tasarım ile atışın birlikte evrimi | H | EA |

### 5.3 Bacaklı robotlar (Robot Laboratuvarı)

| Robot | Öğreneceği beceriler | Öne çıkan RL dersi | Sınıf | Faz |
|---|---|---|---|---|
| Tek bacaklı zıplayıcı | Denge, zıplama | İlk lokomosyon dersi | O | DD |
| Dört bacaklı (köpek robot) | Yürüme, koşma, dönme, merdiven | Enerji cezası, doğal yürüyüş | O/A | P |
| İki bacaklı | Ayakta durma, yürüme, koşma, düşünce kalkma | Müfredat, düşme cezaları | A | EA |
| İnsansı | Yürüme, koşma, zıplama, parkur, top sürme | Hareket kaydından taklit, transfer | A | EA/1.0 |
| Altı bacaklı | Engebeli arazide yürüme | Ritim ve koordinasyon | O | EA |
| Yılan robot | Dalgalanarak ilerleme | Periyodik hareket | O | 1.0 |
| Atölye yaratığı | Oyuncunun tasarladığı her şey | Gövde ve beynin birlikte evrimi | O/A | EA |

### 5.4 Robot kolları ve makineler (Atölye)

| Makine | Öğreneceği beceriler | Öne çıkan RL dersi | Sınıf | Faz |
|---|---|---|---|---|
| Top dengeleyen tabla | Topu ortada tutma | Klasik kontrol | H | DD (Akademi) |
| Robot kol | Uzan, tut, bırak; istifleme; fırlatma | Seyrek ödül, hedefe koşullu öğrenme | O/A | EA |
| Forklift ve depo robotu | Sürüş ile taşımayı birleştirme | Çok aşamalı görev | O | 1.0 |

### 5.5 Su ve uzay (Liman, Uzay Üssü)

| Araç | Öğreneceği beceriler | Öne çıkan RL dersi | Sınıf | Faz |
|---|---|---|---|---|
| Yarış teknesi | Parkur yarışı | Ünlü "dönüp puan toplama" istismarı | H | EA |
| Yelkenli | Rüzgâra karşı zikzak (orsa seyri) | Dolaylı kontrol | O | EA |
| Denizaltı | Derinlik ve kaldırma kuvveti kontrolü | Gecikmeli tepki | O | 1.0 |
| İniş roketi (Ay, Mars) | Yumuşak iniş, yakıt verimliliği | Klasik kontrol, ödül dengesi | H/O | DD (Akademi) |
| Uzay aracı | Kenetlenme, sürtünmesiz ortamda 6 eksenli manevra | Sürekli kontrol | O | 1.0 |
| Gezegen gezgini | Engebeli arazi, enerji yönetimi | Uzun ufuk | O | 1.0 |

### 5.6 Çok ajanlı dünyalar (Arena)

| Dünya | Öğreneceği beceriler | Öne çıkan RL dersi | Sınıf | Faz |
|---|---|---|---|---|
| Robot futbolu (1'e 1'den 3'e 3'e) | Top sürme, pas, savunma | Öz-oyun, takım çalışması | A | EA/1.0 |
| Ebelemece ve saklambaç | Kaçma, kovalama, saklanma | Ortaya çıkan stratejiler | A | 1.0 |
| Drone sürüsü | Formasyon, çarpışmasız uçuş | Ortak ödül | O/A | 1.0 |
| Trafik kavşağı | Birden fazla otonom aracın koordinasyonu | Çok ajanlı güvenlik | O/A | 1.0 |
| İşbirliği görevi | İki robotun bir kutuyu birlikte taşıması | Ortak başarıda pay dağıtımı | A | 1.0 |
| Av-avcı ekosistemi | Evrimsel silahlanma yarışı | Açık uçlu evrim | D | S |

### 5.7 Klasik mini oyunlar (Akademi'nin bel kemiği)

Ters sarkaç (CartPole), yılan, kanat çırpan kuş, pong, tuğla kırma, labirent ve düşen bloklar oyunu. Bu ortamlar saniyeler içinde öğrenir ve kavramları tek tek öğretmek için idealdir. Düşen bloklar oyunu, kaybetmemek için oyunu sonsuza dek duraklatmayı öğrenen ünlü ajanın sahnesidir. Sınıf H, faz P/DD.

### 5.8 Atölye: kendi makineni yap

- **Parça kataloğu:** Şasi, tekerlek, palet, motor, menteşe ve eklem, kanat yüzeyi, kanatçık, pervane, itici, yüzdürücü, yay ve amortisör, kütle bloğu, sensörler (ışın, IMU, kamera, temas).
- **Otomatik bağlantı:** Oyun, kurulan makineden gözlem ve eylem uzayını kendisi çıkarır: her motor bir eylem, her sensör bir gözlem olur.
- **Tasarım bir mekaniktir:** Daha fazla motor daha fazla yetenek demektir ama eğitimi uzatır. Tasarım ekranında "tahmini eğitim süresi" ve "eğitilebilirlik puanı" görünür.
- **Sınırlar:** Gövde değişimlerini belirli bir aralıkta tutmak tasarımları gerçekçi tutuyor (araştırmadaki örnekte ±%75). Bu sınırlar meydan okumalarda bütçeye dönüşür.

### 5.9 Bunların da ötesi

- **Ortam ve görev betikleri:** Oyuncu kendi gözlem, ödül ve bitiş kurallarını kodla yazar, tamamen yeni görevler yaratır.
- **Mod SDK'sı:** Yeni parçalar, fizik modülleri ve görev türleri Workshop üzerinden paylaşılır.
- **Ekosistemler:** Yüzlerce ajanın aynı dünyada birlikte evrildiği açık dünyalar.
- **Kamera girişli ve hafızalı beyinler:** Yalnızca piksellerden öğrenen ajanlar, hafızası olan ağlar.
- **Ajanın rüyası:** Dünya modeli kuran ajanlarda, ajanın kafasında canlandırdığı dünyanın görselleştirilmesi.
- **Simülasyondan gerçeğe:** Eğitilen politikayı dışa aktarıp hobi robotlarına, drone'lara ve okul kitlerine yüklemek. Uzun vadeli bir hedef; TEKNOFEST ve Deneyap için güçlü bir kanca.

## 6. Hesap sınıfları: "her şey" ile "dakikalar" nasıl birleşir?

Araştırma, ışın sensörlü bir arabanın sıradan bir dizüstünde dakikalar içinde tur atmayı öğrenebileceğini gösterdi. Yürüyen ve koşan robotlar ise çok daha pahalı: Hazır kütüphanelerle 2D iki bacaklı yürüme görevi (BipedalWalker) yarım milyon ile beş milyon deneme adımı istiyor, zor sürümü yüz milyonu aşıyor. Öte yandan binlerce robotu tek bir güçlü GPU'da paralel simüle eden bir çalışma, dört bacaklı bir robota düz zeminde dakikalar içinde, engebeli arazide yaklaşık 20 dakikada yürümeyi öğretti (Rudin vd., 2021, "Learning to Walk in Minutes"). Yani mümkün, ama ancak doğru mimariyle ve doğru beklentiyle.

Çözüm: Her ajan bir **hesap sınıfıyla** etiketlenir ve oyun beklentiyi baştan söyler.

| Sınıf | Hedef: ilk görünür ilerleme / hedef davranış | Referans makine | Örnekler | Dereceli lig |
|---|---|---|---|---|
| **H — Hafif** | 30 sn'den az / 3 dk'dan az | Entegre GPU'lu sıradan dizüstü (yalnızca CPU) | Arabalar (düz pist), mini oyunlar, drone'un asılı kalması, iniş roketi | Var |
| **O — Orta** | 1 dk'dan az / 15 dk'dan az | 6–8 çekirdekli modern CPU (GPU varsa hızlanır) | Ralli ve drift, planör, pervaneli uçak, dört bacaklı yürüme, robot kol | Var |
| **A — Ağır** | 2 dk'dan az / 15–60 dk, arka planda | Ayrı GPU önerilir (RTX 3060 sınıfı) | İnsansı koşu, parkur, akrobasi, robot futbolu | Var (bütçe sınıflı) |
| **D — Deneysel** | Sınırsız | Herhangi | Kamera girişli ajanlar, transformer beyinler, ekosistemler | Yok (sergi) |

Bu süreler **hedeftir, ölçüm değil**. H sınıfı araştırmayla destekleniyor; O ve A sınıfları prototipte üç referans makinede ölçülecek (Bölüm 15.1).

**Ağır ajanları eğlenceli tutmanın yolları:**

1. **Arka plan eğitimi:** Garajda birden fazla eğitim yuvası olur. Oyuncu bir ajanı eğitirken başka bir şey tasarlar; eğitim bitince bildirim gelir.
2. **Hazır temel beceriler:** "Dengede durmayı bilen insansı"dan başlanır, koşmayı oyuncu öğretir. Bu aynı zamanda bir transfer öğrenmesi dersidir.
3. **Otomatik müfredat:** Önce düz zemin, sonra eğim, sonra engeller.
4. **Gösterimden öğrenme:** Oyuncu arabayı kendisi sürer, uçağı kendisi uçurur ya da "kukla modunda" robotun adımlarını poz poz gösterir; ajan buradan başlar.
5. **Tasarım maliyettir:** Atölye'de az motorlu, iyi dengelenmiş bir gövde daha hızlı öğrenir; bu maliyet tasarım ekranında görünür.
6. **Bekleme gösteriye döner:** En iyi denemelerin derlemesi, nesil hayaletleri ve "ilk adım" gibi dönüm noktaları otomatik yakalanır.
7. **Donanıma göre ölçekleme:** GPU varsa sinir ağı eğitimi GPU'ya taşınır; yoksa aynı içerik daha uzun sürer ama yine çalışır.

## 7. Canlı Kod: şeffaf beyin

Hedef: Oyuncu hangi arayüzü kullanırsa kullansın, arkadaki gerçek RL ve sinir ağı kodu her an görünür. Bir kaydırıcı oynatıldığında ya da sensör eklendiğinde kod o anda yazılıyormuş gibi değişir ve değişen kısım vurgulanır. Eğitim başladığında kod "canlanır": satırların yanında o anki değerler akar.

### 7.1 Dört kod paneli

| Panel | Ne gösterir | Eğitim sırasında canlı olarak |
|---|---|---|
| **Ödül** | Ödül fonksiyonu | Her satırın o anki katkısı ve deneme boyunca toplamı; niyet metriğiyle karşılaştırma |
| **Gözlem ve eylem** | Sensörlerden gelen giriş vektörü, eylem uzayı | Giriş değerleri; hangi sensörün kararı ne kadar etkilediği |
| **Beyin** | Sinir ağı mimarisi | Katman aktivasyonları, ağırlık ısı haritası; nöronun üzerine gelince "bu nöron neye tepki veriyor?" |
| **Öğrenme motoru** | PPO, SAC, NEAT gibi algoritmaların okunabilir kodu | O an çalışan aşama vurgulanır; kayıp, entropi gibi değerler ilgili satırın yanında |

Örnek görünüm (değerler temsilîdir):

```python
# Ödül: dört bacaklı robot — "ileri koş, düşme"
def reward(s):                                # her adımda çağrılır
    r  = 1.0  * s.forward_velocity            # +2.31   ileri hız
    r -= 0.5  * abs(s.lateral_velocity)       # −0.12   yana kayma
    r -= 0.01 * s.joint_torque_sq_sum         # −0.40   enerji
    if s.torso_touches_ground:                # düştü mü?
        return -10.0, DONE
    return r                                  # = +1.79
```

```python
brain = Sequential(
    Linear(48, 128), Tanh(),    # 48 giriş: eklem açıları, hızlar, IMU, temas
    Linear(128, 128), Tanh(),
    Linear(128, 12),            # 12 çıkış: eklem motorları
)
```

```python
for update in range(n_updates):
    batch = collect_rollouts(envs, brain, steps=2048)   # ◀ ŞU AN: 1536 / 2048
    adv = compute_gae(batch, gamma=0.99, lam=0.95)
    for epoch in range(10):
        loss = ppo_loss(brain, batch, adv, clip=0.2)    # kayıp: 0.043
        optimizer.step(loss)
```

### 7.2 Görsel ve kod: tek kaynak, çift yön

- Tüm görünümler (kaydırıcı, kural/düğüm, kod) aynı iç temsilden üretilir. Araştırmadaki kanıtlanmış örnek Microsoft MakeCode: Bloklar da Python da tek bir ortak dile çevriliyor.
- Kaydırıcı oynatılınca koddaki sabit anında değişir ve vurgulanır; koddaki sabit değiştirilince kaydırıcı kayar.
- Koda `ağırlık * özellik` biçiminde yeni bir terim eklenince kaydırıcı görünümünde yeni bir kaydırıcı belirir.
- Görsele dönüşemeyen kod bozulmaz; kaydırıcı görünümünde gri, salt okunur bir "özel kod" kartı olarak durur.
- Kod görünümü başta salt okunurdur. Düzenleme, Akademi'de ilgili dersten sonra ya da ayarlardan açılır.

### 7.3 Adım adım hata ayıklayıcı

Eğitim duraklatılıp tek bir güncelleme adım adım yürütülebilir: Bir deneme seçilir, ağın ileri geçişi katman katman izlenir, avantajın nasıl hesaplandığı görülür, gradyanın hangi ağırlıkları ne kadar değiştirdiği gösterilir. **Zaman makinesi** ile eski bir nesle dönülür ve aynı deneme o beyinle yeniden oynatılır.

### 7.4 Python'a aktar

- **Projeyi dışa aktar:** Ödül, gözlem, beyin ve algoritma kodu çalışır bir Python projesi (PyTorch + Gymnasium arayüzü) ve Jupyter defteri olarak dışa aktarılır.
- **Aynı simülatör Python'da:** Oyunun simülatörü bir Python paketi olarak da yayımlanır (çalışma adı `nnsim`). Böylece dışa aktarılan proje oyundaki ortamla birebir çalışır ve oyuncu Stable-Baselines3, CleanRL gibi gerçek kütüphanelere geçebilir.
- **Ters yön (ileri faz):** Python'da eğitilen bir model oyuna geri yüklenebilir; bu ajanlar yalnızca ligin "Açık" sınıfında yarışır.

### 7.5 Kod dili

Ekranda görünen kod Python sözdizimindedir, çünkü makine öğrenmesi dünyasının dili Python. Oyun içinde bu kod güvenli bir alt dile (DSL) derlenip hızlı çalıştırılır (araştırmanın önerisi). Tanımlayıcılar gerçek dünyayla birebir uyum için İngilizce, yorumlar ve açıklama balonları oyuncunun dilindedir.

### 7.6 Koç ve doğal dilden ödül

Oyuncu istediği davranışı kendi cümleleriyle yazar: "Hızlı sür ama duvara sürtünme, bitirmek her şeyden önemli." Koç (bir dil modeli) bunu her terimi bir kaydırıcıya bağlı, kısa bir ödül koduna çevirir. Oyuncu değişikliği fark olarak görür, kabul eder ya da reddeder. Eğitimden sonra koç terim bazında sade bir özet verir: "Duvar cezası hiç tetiklenmedi, hız terimi toplam ödülün %92'si." Koçun ilk rolü yazar değil eleştirmendir; her şeyi koç yaparsa oyuncu öğrenmez. Bu yüzden ipucu jetonları ve eğitim öncesi tahmin zorunluluğu vardır. Koçun ürettiği kod da oyuncu kodu gibi DSL'den geçer, asla doğrudan çalıştırılmaz.

## 8. Öğretici katman (isteyene)

Öğretici katman zorunlu değildir ama her ekranda bir tık uzaktadır. Varsayılan "Oyna" modunda metin azdır; her kavramın yanında bir **"Neden?"** düğmesi bulunur.

### 8.1 Dört mod

| Mod | Kimin için | Ne sunar |
|---|---|---|
| **Oyna** | Herkes | Kampanya, meydan okumalar, lig. Metin az; kod panelleri kapalı ama tek tıkla açılır |
| **Akademi** | Öğrenmek isteyen | Sıralı üniteler. Her ünitede bir mini ortam, bir tahmin sorusu ve bir deney var; ilerleme ve rozetler |
| **Laboratuvar** | İleri oyuncu | Her şey açık: tüm kod düzenlenebilir, tüm algoritmalar, Atölye, betik arayüzü |
| **Sınıf** | Öğretmen ve öğrenciler | Ödev atama, ilerleme panosu, sınıf içi lig, hazır ders planları (ileri faz, eğitim lisansı) |

### 8.2 Akademi müfredatı (taslak)

| Ünite | Kavram | Ortam | Ünite sonunda oyuncu… |
|---|---|---|---|
| 1. Ödül nedir? | Ajan, ortam, ödül, deneme | "Ajan ol" egzersizi, go-kart | İlk ödülünü yazar |
| 2. Evrim | Popülasyon, mutasyon, seçilim | Yarış arabası | Arabasına ilk turu attırır |
| 3. Sinir ağı | Nöron, katman, aktivasyon, ağırlık | Arabanın canlı beyni | Ağı küçültüp büyütmenin etkisini görür |
| 4. Ödül şekillendirme ve hackleme | Seyrek ve yoğun ödül, istismar | Planör, tekne | Kodeks'e ilk istismarını kaydeder |
| 5. Gradyanla öğrenme | Kayıp, gradyan, öğrenme oranı | Ters sarkaç | Bir güncellemeyi adım adım yürütür |
| 6. Politika gradyanı ve PPO | Avantaj, kırpma, entropi | Drone | PPO kodunu satır satır açıklar |
| 7. Keşif ve sömürü | Keşif oranı, entropi | Labirent | Keşif ayarının etkisini ölçer |
| 8. Sürekli kontrol ve lokomosyon | Sürekli eylem, SAC | Dört bacaklı robot | Robotuna ilk adımlarını attırır |
| 9. Genelleme | Aşırı uyum, rastgeleleştirme | Görülmemiş pistler, farklı arabalar | Her arabada çalışan tek bir beyin eğitir |
| 10. Taklit ve transfer | Gösterimden öğrenme, ince ayar | İnsansı robot | Temel beceriden koşuya geçer |
| 11. Çok ajanlı öğrenme | Öz-oyun, işbirliği | Robot futbolu | Ortaya çıkan bir strateji gözlemler |
| 12. Gerçeğe geçiş | Python'a aktarma, simülasyondan gerçeğe | Dışa aktarılan proje | Kendi bilgisayarında PyTorch ile eğitim yapar |

### 8.3 Öğretme ilkeleri (araştırmadan)

- **Önce tahmin, sonra gösteri:** Her deneyden önce kısa bir tahmin sorusu sorulur. Tahminini yazan öğrenciler gösteriyi sadece izleyenlerden anlamlı biçimde daha iyi öğrendi (Crouch vd.).
- **Ajan ol:** İlk dakikada oyuncu kuralları bilmeden yalnızca bir ödül çubuğuyla oynar. Bu egzersizi yapan ortaokul öğrencileri sonra en etkili ödül sistemini %83 doğrulukla seçti.
- **Yerel ve küresel açıklama birlikte:** Dikkat haritası ile ödül ayrıştırma çubukları birlikte kullanıldığında uzman olmayanların zihinsel modeli anlamlı biçimde gelişti (124 katılımcılı deney).
- **Her şeyi birden gösterme:** İç adımlar kademeli açılır; çok fazla ayrıntı özellikle çocukların kafasını karıştırıyor.
- **Sade dil:** Her terim için bir sözlük kartı. Türkçe ve İngilizce ilk günden.
- **Sessiz başarısızlık yok:** Koç teknik sinyalleri sade dile çevirir: Entropi çöküşü "araba bir alışkanlığa kilitlendi", gerçek metrik sabitken yükselen ödül "ödül hackleniyor olabilir" olur.

## 9. Ödül hackleme: oyunun kalbi

Her görevde iki ölçü vardır: Oyuncunun yazdığı **ödül** (görünür) ve görev sahibinin gerçekten istediğini ölçen **gizli niyet metriği**. Ödül yükselirken niyet metriği düşüyorsa oyun bunu yakalar: Ekranda **"Ödül hacklendi!"** yazar, otomatik bir klip kaydeder ve olayı koleksiyonluk **İstismar Kodeksi**'ne ekler.

- **Üç bulmaca fiili:** *Yamala* (istismarı kapatacak şekilde ödülü düzelt), *Tahmin et* (eğitimden önce ajanın hangi açığı bulacağını bil), *Kışkırt* (hedef puana bilerek yanlış bir davranışla ulaştır).
- **İki mod:** *Serbest* modda her istismar "yaratıcı çözüm" rozeti kazandırır. *Sözleşme* modunda müşterinin gizli niyetini tutturmak zorundasın.
- **Böcek avı:** Fizik hatası kullanan istismarlar raporlanır, düzeltilir ve Kodeks'e "efsane" olarak girer. Oyuncular farkında olmadan kalite kontrolüne katılır.

| Alan | Verilen ödül | Ajanın bulduğu yol |
|---|---|---|
| Tekne | Hedef başına puan | Yarışı bitirmek yerine aynı hedeflerin etrafında döner (CoastRunners) |
| Yarış arabası | Hız | Pistte daire çizer |
| Yarış arabası | Kontrol noktası | Noktanın üzerinde ileri geri mekik dokur |
| Planör | İrtifa kazancı | Dalıp burun kaldırarak sadece kazançları toplar |
| Drone | Kapıya yakınlık | Kapının önünde titreyerek bekler, içinden geçmez |
| Dört bacaklı robot | İleri hız | Yürümek yerine sırt üstü kayar ya da dirsekleriyle sürünür |
| İnsansı robot | Ayakta kalma | Hiç yürümeden donup kalır |
| İniş roketi | Yere temas | Yan yatarak "iner" |
| Düşen bloklar | Kaybetmemek | Oyunu sonsuza dek duraklatır |
| Robot futbolu | Topa dokunma | Topu ayağında titretir, gol atmaz |

## 10. Oyun modları ve ilerleme

### 10.1 Kampanya: üsler ve sözleşmeler

Her alan bir üstür: **Garaj** (kara), **Hangar** (hava), **Robot Laboratuvarı** (bacaklı robotlar), **Atölye** (kollar ve makineler), **Liman** (su), **Uzay Üssü** ve **Arena** (çok ajanlı). Hikâye çerçevesi önerisi: Oyuncu, makinelere ne istediğini anlatma konusunda uzmanlaşan bir **ödül mühendisidir**. Şehir yönetimi, kargo şirketi, uzay ajansı, film stüdyosu gibi müşteriler sözleşme getirir; her sözleşmenin gizli niyet metriği müşterinin gerçek isteğidir. Görevler "kullan → değiştir → seç → yarat" sırasıyla ilerler: Hazır bir ajanı izle, ağırlıklarını değiştir, sensörlerini seç, sonunda ödülü sıfırdan yaz.

### 10.2 Meydan okumalar

Bütçeli bulmacalar: En fazla N nöron, N ışın, N eğitim adımı ya da yasaklı sensörler. Çözümler birkaç eksende puanlanır (performans, eğitim adımı, beyin boyutu, sensör sayısı, "istismarsız" bayrağı) ve Zachtronics tarzı histogramlarla arkadaşların sonuçlarıyla karşılaştırılır.

### 10.3 Serbest mod

Kısıt yok: her gövde, her ortam, her algoritma.

### 10.4 Video stüdyosu

Sinematik kamera, otomatik "nesil 1 → nesil 1000" montajı, zaman atlamalı video ve kısa video platformları için dikey dışa aktarma. İstenirse Canlı Kod paneli videoya katman olarak eklenir. Bir "AI learns to X" videosunun hazırlığını aylardan dakikalara indirir. İçerik üreticilerinin her video için altyapıyı sıfırdan kurduğu düşünülürse bu, oyunun en güçlü pazarlama motoru olabilir.

### 10.5 İlerleme sistemi

- Yeni alanlar, parçalar ve sensörler görevlerle açılır.
- Kozmetikler: Boyalar, çıkartmalar, hayalet izi renkleri.
- Kodeks koleksiyonu ve Akademi rozetleri.
- **Hiçbir ilerleme eğitim hızı ya da ligde avantaj satın almaz.**

## 11. Rekabet ve topluluk

- **Asenkron lig:** Oyuncu dondurulmuş ajanını gönderir. Sunucu aynı simülatörde birkaç sabit başlangıçla yeniden oynatır ve resmî metrikle (tur süresi, iniş puanı, mesafe) puanlar. Sunucu oyuncunun ödül kodunu hiç çalıştırmaz.
- **Sınıflar:** Beyin boyutu, sensör sayısı ve eğitim adımı bütçesine göre; ayrıca dış araçlarla eğitilmiş ajanlara açık bir "Açık" sınıf.
- **Takvim:** Haftalık görev, aylık sezon, sezon sonunda canlı yayınlanan final.
- **Doğrudan karşılaşmalar:** Gerçek rakiplerle yarışlar, robot futbolu, silahsız ajan düelloları (sumo, ebelemece).
- **Workshop:** Gövdeler, ortamlar, görevler, ödül tarifleri ve eğitilmiş ajanlar paylaşılır. Bir görev yüklemek için yükleyenin ajanı o görevi çözmüş olmalıdır.
- **Çatalla ve geliştir:** Başkasının ajanını indirip kendi ödülünle ince ayar yap; ajanın kimin ajanından türetildiği görünür kalır.

## 12. Görsel ve ses yönü

- **Stil:** Temiz, stilize, düşük poligonlu bir "oyuncak laboratuvar" estetiği. Yüzlerce ajan aynı anda okunabilir olmalı; bu stil sanat maliyetini de düşürür.
- **Öğrenmenin görsel dili:** Nesil hayaletleri renk geçişiyle (eski nesiller soluk, yeniler parlak), kaza ve başarı ısı haritaları, ödül çubukları, beyin aktivasyonları.
- **Kamera:** Genel bakış (tüm popülasyon), takip (en iyi ajan), sinematik (video stüdyosu).
- **Ses:** Nesiller ilerledikçe katman katman zenginleşen müzik, "ilk başarı" anları için tatmin edici bir ses imzası, istismar anlarında komik bir efekt.
- **Erişilebilirlik:** Renk körlüğü paletleri, yazı boyutu ayarı, yavaşlatma ve hızlandırma, tüm görselleştirmelerin sayısal karşılığı.

## 13. Teknik mimari

### 13.1 Temel ilke

Simülasyon ve eğitim, çizimden (render) tamamen ayrı, başsız, toplu ve deterministik bir **çekirdekte** çalışır. Ekranda görünen, çekirdeğin ürettiği seçilmiş denemelerin görselleştirmesidir. Araştırmanın en net teknik dersi buydu: Simülasyon oyun motorunun çizim döngüsünden geçtiğinde hız büyüklük mertebeleriyle düşüyor.

### 13.2 Bileşenler

```
SUNUM KABUĞU (Godot 4)
  3D görüntü · arayüz · Atölye · ortam editörü · Canlı Kod panelleri
        ▲  seçilmiş denemeler, metrikler, kod olayları
        ▼  ayarlar, kod, komutlar
SİMÜLASYON + EĞİTİM ÇEKİRDEĞİ (Rust · başsız · toplu · deterministik)
  ├─ Ajan modeli ve toplu ortamlar (binlerce kopya aynı anda)
  ├─ Fizik modülleri: araç · rijit cisim · eklemli robot · aerodinamik · su
  ├─ Ödül DSL derleyicisi
  ├─ Sinir ağı ve algoritmalar: GA/NEAT/CMA-ES · PPO · SAC · DQN · taklit
  ├─ Yürütme: çok çekirdekli CPU (SIMD) · GPU hesaplama (wgpu)
  └─ Canlı Kod izleyici: aşama olayları, tensör anlık görüntüleri
        │
        ├──► Doğrulama sunucusu   (aynı çekirdek, WASM · lig için yeniden simülasyon)
        ├──► nnsim Python paketi  (Python'a aktarım, gerçek kütüphanelerle eğitim)
        └──► Web "lite" sürümü    (aynı çekirdek, WASM · ileri faz)
```

### 13.3 Önerilen teknoloji seçimleri

| Konu | Önerim | Alternatif | Gerekçe |
|---|---|---|---|
| Çekirdek dili | Rust | C++ | Bellek güvenliği; WASM'ye ve Python'a kolay bağlanma. Araştırmadaki "tek Rust çekirdeği" mimarisi |
| Sunum | Godot 4 + Rust eklentisi (GDExtension) | Unity, Bevy, Unreal | Açık kaynak ve telifsiz; 3D ve editör araçları yeterli. Unity lisans geçmişi nedeniyle risk taşıyor, Bevy'nin editör araçları henüz olgun değil, Unreal bu iş için ağır |
| Araç ve rijit cisim fiziği | Rapier (deterministik modda) | Jolt | Rust'a özgü, WASM'de kanıtlanmış, platformlar arası determinizm desteği var |
| Eklemli robot fiziği | **Rapier** (dördüncü kilometre taşında MuJoCo ile karşılaştırılıp seçildi) | MuJoCo | Aynı robotta MuJoCo eşit kalitede 2–5 kat hızlı, ama robot Rapier'de de 32 saniyede yürümeyi öğreniyor (hedef 15 dk). Rapier 10 ms adımda kararlı, platformlar arası determinizm için tasarlanmış ve tek motorla kalmayı sağlıyor. Ayrıntılar [ölçüm raporunda](../reports/olcum-faz1.md) |
| Uçuş ve su | Kendi kuvvet modelimiz (yüzey başına kaldırma ve sürükleme, kaldırma kuvveti) | Hazır uçuş dinamiği kütüphaneleri | Oyun için ayarlanabilir, hızlı, deterministik; uçak çeşitleri yalnızca parametre farkı olur |
| Sinir ağı ve algoritmalar | Kendi küçük tensör kütüphanemiz ve algoritma kodumuz; CleanRL ve Stable-Baselines3 ile referans karşılaştırması | Burn (Rust) | Küçük ağlarda CPU kazanıyor; 0.x sürümlü kütüphanelerin API çalkantısından kaçınılır |
| GPU hızlandırma | Önce sinir ağı eğitimi GPU'da (wgpu ile tüm GPU markaları); fizik çok çekirdekli CPU'da. GPU'da fizik uzun vadeli Ar-Ge | CUDA tabanlı çözümler | CUDA yalnızca NVIDIA'da çalışır; tüketici donanımında taşınabilirlik şart |
| Oyuncu kodu | Python sözdizimli DSL → ara temsil → derlenmiş çalıştırma | Gömülü gerçek Python | Ödül fonksiyonu saniyede yüz binlerce kez çağrılıyor; hız ve güvenlik |
| Canlı Kod altyapısı | Çekirdek eğitim aşamalarını ve seçilmiş tensörleri olay olarak yayınlar; arayüz bunları gösterilen Python kodunun satırlarıyla eşler | — | Gösterilen kod ile çalışan kodun birebir aynı mantığı izlemesi |
| Ajan dosyaları | Ajan tanımı (JSON) + ağırlıklar (safetensors); ONNX dışa aktarımı ayrıca | — | Çalıştırılabilir içerik taşımaz; küçüktür (genellikle 1 MB'ın altında) |
| Lig doğrulama | Çekirdeğin WASM derlemesiyle sunucuda yeniden simülasyon | Tekrar dosyalarına güvenmek | Her makinede bit düzeyinde aynı sonuç |
| LLM koç | Bulut API, sunucu vekili üzerinden, isteğe bağlı | Cihaz üstü küçük model | İstek başına maliyet çok düşük; cihaz üstü model GPU'yu eğitimle paylaşır |

### 13.4 Platformlar

- **Önce:** Windows, macOS (Apple Silicon), Linux; Steam Deck uyumluluğu hedeflenir.
- **Sonra:** Tarayıcıda çalışan "lite" sürüm (H sınıfı içerik ve Akademi'nin ilk üniteleri; okullar ve Chromebook'lar için), aynı çekirdeğin WASM derlemesiyle.
- **Mobil:** Tam oyun değil; ileride ajan izleme ve paylaşma uygulaması.

### 13.5 Determinizm, güvenlik ve veri

- Puanlanan değerlendirmeler yalnızca deterministik yoldan geçer: sabit zaman adımı, kendi trigonometri fonksiyonlarımız, deterministik aktivasyonlar, CPU'da çıkarım. Eğitimin makineler arasında aynı olması gerekmez; adalet değerlendirmeden gelir.
- Oyuncu kodu ve paylaşılan kodlar yalnızca DSL'de çalışır: Dosya ve ağ erişimi yoktur, sonsuz döngülere karşı adım bütçesi vardır.
- Telemetri isteğe bağlı ve anonimdir. Sınıf modunda çocuklar için veri en aza indirilir; KVKK ve GDPR uyumu baştan tasarlanır.

## 14. İş modeli

- **Ana gelir:** Steam'de premium oyun. Önerim Erken Erişim'de 14,99–19,99 $, 1.0'da 19,99–24,99 $. Araştırmada türün tipik bandı 7–20 $ çıktı; çok alanlı 3D kapsam üst bandı destekliyor.
- **İçerik:** Yeni alanlar ücretsiz büyük güncellemelerle gelir. 1.0 sonrasında isteğe bağlı genişleme paketleri değerlendirilebilir. Workshop içeriği ücretsizdir.
- **Kozmetik:** Oynanışa etkisi olmayan destekçi paketleri.
- **Eğitim:** Devlet okullarına ücretsiz ya da çok ucuz lisans; kurumlara ücretli Sınıf modu (öğretmen panosu, öğrenme yönetim sistemi entegrasyonu); şirketlere yapay zekâ okuryazarlığı paketleri (AB Yapay Zekâ Yasası'nın 4. maddesi bu talebi doğuruyor).
- **Kırmızı çizgiler:** Kazanmak için öde yok, ligde avantaj sağlayan işlem gücü satışı yok, NFT ve kripto yok.
- **Ortaklıklar:** TEKNOFEST'e simülasyon tabanlı bir RL ajan yarışı kategorisi önerisi, Deneyap ve MEB için Türkçe modül, üniversite kulüpleri; içerik üreticisi programı (anahtar dağıtımı ve video stüdyosu).
- **Finansman (çıkarım):** Faz 1–2 için TÜBİTAK ve KOSGEB destekleri; dikey dilimden sonra yayıncılar ve oyun fonları.

## 15. Yol haritası

| Faz | Süre (4–6 kişilik ekip) | Amaç | Teslimatlar | Geçiş kapısı |
|---|---|---|---|---|
| **0 — Plan** | 1–2 hafta (şimdi) | Vizyonu ve kararları kilitlemek | Bu planın v1.0'ı, açık kararların cevapları, prototip brifi, teknik tasarım belgesi | Planın onayı |
| **1 — Prototip ve teknik denemeler** | ~12 hafta | En riskli varsayımları ölçmek | Çekirdek v0; araba, dört bacaklı robot, drone ve uçak denemeleri; Canlı Kod v0; ödül hackleme v0; 20–30 kişilik oyun testi | Bölüm 15.1'deki ölçütler |
| **2 — Dikey dilim** | 4–6 ay | Ürün kalitesini üç alanda göstermek | Garaj, Hangar ve Robot Laboratuvarı'nın ilk görevleri; Akademi 1–4; Atölye v1; lig v1; video stüdyosu v1; Steam sayfası ve demo | Demo metrikleri, istek listesi hızı |
| **3 — Erken Erişim** | Lansman + 9–12 ay | Gerçek oyuncularla büyümek | Su, uzay, robot kolları, çok ajanlı başlangıç; Workshop; Sınıf modu beta; 5+ dil; Python paketi | Yorumlar, elde tutma |
| **4 — 1.0** | EA'dan 9–12 ay sonra | Tam ürün | Tüm alanlar, turnuvalar, Akademi'nin tamamı, eğitim lisansları | — |
| **5 — Canlı hizmet** | Sürekli | Topluluk ve eğitim | Sezonlar, yeni alan paketleri, web lite, mod SDK'sı, simülasyondan gerçeğe | — |

Süreler kaba tahmindir; tek kişiyle iki üç katına çıkar.

### 15.1 Prototipin kapsamı ve başarı ölçütleri

Referans makineler: (1) yalnızca entegre GPU'lu orta segment bir Windows dizüstü, (2) Apple Silicon bir dizüstü, (3) RTX 3060 sınıfı bir masaüstü (Steam'deki en yaygın yapılandırma).

| Deneme | Cevaplayacağı soru | Başarı ölçütü |
|---|---|---|
| Çekirdek + araba | Toplu ve deterministik çekirdek hedef hıza ulaşıyor mu? | (1) numaralı makinede ilk tam tur 5 dk'dan kısa; üç işletim sisteminde aynı durum özeti |
| Dört bacaklı robot | Lokomosyon tüketici donanımında kaç dakikada öğreniliyor? Rapier mi, MuJoCo mu? | Düz zeminde yürüme (2) numaralı makinede 15 dk'dan, (3) numaralı makinede 5 dk'dan kısa (hedef); ölçümler raporlanır |
| Drone ve pervaneli uçak | Uçuş modeli hem eğlenceli hem öğrenilebilir mi? | Drone kapı yarışı 10 dk'dan, uçak kalkış ve rota 15 dk'dan kısa |
| GPU'da sinir ağı eğitimi | wgpu ile GPU eğitimi CPU'ya göre kazanç sağlıyor mu? | Ağır sınıfta en az 3 kat hızlanma (hedef) |
| Canlı Kod v0 | Oyuncular kodu anlıyor ve kullanıyor mu? | Kaydırıcı ile kod eşlemesi çalışıyor; testte oyuncuların en az %40'ı kod panelini açıyor |
| Ödül hackleme v0 | İstismar anları eğlenceli mi? | Her alanda 3 istismar güvenilir biçimde üretiliyor; oyuncuların en az yarısı ilk saatte bir istismar keşfediyor |
| Oyun testi | Ajan eğitmek, izlemek kadar eğlenceli mi? | Gönüllü ikinci oturum oranı en az %50 |

### 15.2 Şimdilik bilerek dışarıda bırakılanlar

Canlı çok oyunculu oturumlar (1.0 sonrası), tam mobil sürüm, silahlı ya da askerî içerik, kripto ve NFT, dereceli ligde bulut eğitimi satışı.

## 16. Ekip

| Rol | Sorumluluk | Faz 1'de |
|---|---|---|
| Simülasyon ve ML mühendisi | Çekirdek, fizik modülleri, toplu ortamlar, algoritmalar, determinizm | Şart |
| Oyun ve araç geliştiricisi (Godot) | Sunum, Atölye, editörler, Canlı Kod arayüzü | Şart |
| Oyun tasarımcısı ve yapımcı | Görevler, ödül hackleme içeriği, Akademi akışı, oyun testleri | Şart |
| 3D sanatçı / teknik sanatçı | Stilize araçlar ve robotlar, görselleştirme dili | Yarı zamanlı |
| Eğitim tasarımcısı / ML danışmanı | Akademi müfredatı, teknik doğruluk | Yarı zamanlı |
| Ses, topluluk, pazarlama | — | Faz 2'den itibaren |

Faz 1'i şu an sen yürütüyorsun. Faz 2'den itibaren sanat, ses ve topluluk için ek kişiler gerekecek.

## 17. Başarı metrikleri

- **İlk başarıya kadar süre** (H sınıfı): medyan 3 dk'dan kısa.
- **İlk saatte istismar keşfi:** oyuncuların en az %50'si.
- **Canlı Kod kullanımı:** Kod panelini açan en az %40, kodda değişiklik yapan en az %20.
- **Akademi:** Akademi'ye girenlerin en az %60'ı ilk üç üniteyi bitiriyor.
- **Geri dönüş:** Testte gönüllü ikinci oturum en az %50; Steam elde tutma hedefleri Faz 2'de belirlenir.
- **İstek listesi:** Lansmanda 67–100 bin (araştırmadaki dönüşüm oranlarıyla ilk haftada yaklaşık 10 bin satış için).
- **Lig:** Ayda en az bir ajan gönderen aktif oyuncu oranı.
- **Eğitim:** Faz 3 sonunda en az üç kurumsal pilot.

## 18. Riskler ve önlemler

| Risk | Etkisi | Önlem |
|---|---|---|
| "Her şey" kapsamı ekibi boğar | Gecikme, düşük kalite | Ortak ajan modeli; yeni makine = veri + küçük modül; her fazda en fazla üç yeni alan |
| Ağır ajanlar çok yavaş öğrenir | Hayal kırıklığı | Hesap sınıfları, hazır temel beceriler, arka plan eğitimi, GPU yolu; Faz 1'de ölçüm |
| Karmaşıklık yeni oyuncuyu kaçırır | Erken bırakma | Kademeli açılım, Oyna ve Akademi ayrımı, iyi varsayılanlar, koç |
| Rakipler: AI Learns To Drive, Hidden Layer, Botlands | Pencere daralır | Çok alan, Canlı Kod, Python'a aktarma, ödül hackleme; erken demo |
| Birden fazla fizik motorunda determinizm | Lig adaleti | Puanlama yalnızca WASM çekirdeğinde; motor sayısı sınırlı tutulur |
| 3D içerik maliyeti | Bütçe | Stilize düşük poligon, modüler parça kiti, topluluk içeriği |
| GPU eğitimi beklenenden zor | Ağır sınıf gecikir | Ağır sınıf Erken Erişim'e bırakılır; önce çok çekirdekli CPU |
| Hassas temalar | İtibar, yaş sınırı | Silah ve askerî içerik yok; yarış, spor, teslimat, kurtarma, keşif temaları |
| Marka ve lisans | Hukuki | Gerçek marka ve araç tasarımları kullanılmaz; tüm araçlar özgün |
| LLM koçun öğrenmeyi gölgelemesi, maliyet | Pedagojik ve mali | Eleştirmen rolü, ipucu jetonları, kota, isteğe bağlılık |
| Finansman ve ekip | Duraklama | Faz kapıları, erken demo, kamu destekleri |

## 19. Kararlar

**1–8 numaralı kararlar 18 Kasım 2026'da onaylandı; 10'un ekip kısmı da aynı gün netleşti.** Oyunun adı ve bütçe açık.

| # | Konu | Karar | Neden |
|---|---|---|---|
| 1 | Boyut | 3D; ilk dersler düzlemsel fizikle hafif tutulur | Uçaklar ve koşan robotlar 3D'de anlam kazanıyor; görsel çekicilik |
| 2 | Platform | Önce PC ve Steam; web lite ve okul sürümü sonra | Ağır sınıf için donanım; Steam kitlesi |
| 3 | Motor | Godot 4 + Rust çekirdek | Telifsiz, açık kaynak; çekirdek motordan bağımsız kalır |
| 4 | Prototipteki alanlar | Araba + dört bacaklı robot + drone ve uçak | Üç hesap sınıfını ve üç fizik türünü birden sınar |
| 5 | Sanat yönü | Stilize düşük poligon "oyuncak laboratuvar" | Okunabilirlik ve maliyet |
| 6 | Dil | Türkçe + İngilizce ilk günden; kod tanımlayıcıları İngilizce | Küresel satış ve yerel kanal birlikte |
| 7 | İş modeli | Premium + eğitim lisansı; kazanmak için öde yok | Türün kazananları böyle çalışıyor |
| 8 | Askerî temalar | Yok; jetler akrobasi ve yarış için | Yaş sınırı, okul kullanımı, ortaklıklar |
| 9 | Oyunun adı | **Açık.** Şimdilik çalışma adı NN-SIM. Adaylar: *Bin Deneme / Thousand Tries*, *Ödül Atölyesi / Reward Workshop*, *Ajan Garajı / Agent Garage*. Steam sayfasından (Faz 2) önce seçilir | Marka ve Steam taraması gerekir |
| 10 | Ekip ve bütçe | **Ekip: sen.** Tasarım, oyun testleri ve kararlar sende. **Bütçe açık** | Prototip hafta yerine kilometre taşı sırasıyla ilerler |

## 20. Sonraki adım

1. **Tamamlandı:** Kararlar işlendi, plan v1.0 oldu (18 Kasım 2026).
2. **Tamamlandı:** Faz 1 belgeleri yazıldı: [Prototip brifi](prototip-brifi.md) (ne, neden, ne zaman, nasıl ölçülecek) ve [Teknik tasarım](teknik-tasarim.md) (çekirdek arayüzü, ajan tanım biçimi, ödül dili, Canlı Kod altyapısı, determinizm).
3. **Tamamlandı:** Prototip başladı; ilk kilometre taşı (Rust çekirdeği, araba ortamı, genetik algoritma, ölçüm aracı) bitti. Araba virajlı pistte medyan 0,13 saniyelik eğitimle ilk turunu attı. Ayrıntılar: [ölçüm raporu](../reports/olcum-faz1.md).
4. **Tamamlandı:** İkinci kilometre taşı: Python sözdizimli ödül dili, kaydırıcı ↔ kod bağı, niyet metriği ve istismar dedektörü, üç "müze istismarı" (park etme, hız için daire çizme, kontrol noktasında daire) ve yamaları, Godot kabuğu v0.
5. **Tamamlandı:** Üçüncü kilometre taşı: geri yayılım ve Adam, PPO, ters sarkaçta Python referansıyla karşılaştırma, PPO ile tur atan araba, Canlı Kod'un Beyin ve Algoritma panelleri.
6. **Tamamlandı:** Dördüncü kilometre taşı: drone ve kapı parkuru (PPO medyan 3,7 saniyelik eğitimle tam tur), dört bacaklı robot (PPO medyan 32 saniyelik eğitimle düşmeden yürüyor), Rapier ile MuJoCo karşılaştırması (**Rapier seçildi**), yaklaşık 1,6 kat hızlı matris çarpımı.
7. **Tamamlandı:** Beşinci kilometre taşı: pervaneli uçak (PPO beş tohumun beşinde medyan 19 saniyelik eğitimle kalkıp üç rota noktasına varıyor; yolda üç ödül hackleme dersi: taksi yapan, durmadan tırmanan ve pistte bekleyen uçak), uçakta müfredat (bölümlerin yarısı havada başlıyor), GPU denemesi (**karar: GPU yalnızca Ağır sınıfta**; orada 4–6 kat hızlı, Hafif sınıfta CPU daha hızlı), Godot kabuğunda drone, robot ve uçak görüntüsü.
8. **Yön değişikliği (19 Kasım 2026):** Godot kabuğunu denedikten sonra oyun testi ertelendi. Ekranlar beğenilmedi, tempo çok hızlıydı, öğrenmede zorluk yoktu. **Önce yarış tarafı oynanabilir bir dikey dilim olacak:** sekiz seviyelik Sürüş Akademisi, yayalar ve engeller, pisti bilmeyen ve LIDAR ile kamerayla gören arabalar, gerçek zamanlı tempo, yeni ekranlar. Tasarım taslağı: [Yarış dikey dilimi](yaris-tasarimi.md).
9. **Tamamlandı:** Yarış dikey dilimi uygulandı (19 Kasım 2026): sekiz seviyelik Sürüş Akademisi; pisti bilmeyen, LIDAR ve kamerayla (görüntü işlemeyle) gören arabalar; engeller ve yayalar; seviye kalibrasyonu; Godot'da pencereyle ölçeklenen beş ekran, gerçek zamanlı tempo, arka planda Hızlı ileri, gerçek zamanlı sınav ve "Ajan ol". Ayrıntılar: [Yarış dikey dilimi](yaris-tasarimi.md) v0.2.
10. **Tamamlandı:** Tepkili yaya: araba yaklaşınca yola çıkan yaya; 8. seviyede hazır kurulumun şansla geçmesi bitti (19 Kasım 2026).
11. **Tamamlandı:** Tam temas (deneme yalnızca gerçek temasla biter), arabanın önüne çıkan yayalar (gruplar, koşan ve kaldırımda bekleyen çocuklar), 5–8. seviyelerin yeniden ayarlanması; 5. seviyenin dersi "fren mesafesi" oldu.
12. **Tamamlandı:** 6. seviyede doğru kurulum güvenilir hale geldi (24 eğitimin 21'i geçiyor, eskiden 8'in 4'ü): her geçitte ikişer üçer çocuk, çözümde popülasyon 200; kameralı arabaya ayrı ipucu (19 Kasım 2026).
12b. **Tamamlandı:** Oyuncu botu (`--bot`): oyunu düğmelere basarak oynar, ipuçlarına uyar, ekran görüntüsü alır. Botun denemesiyle: 4. seviyenin hazır kurulumu yeniden yalnızca ★ (4 ışın), 7. seviyenin kenar ipucu hız sınırına yönlendiriyor, üç arayüz hatası düzeltildi (19 Kasım 2026).
12c. **Tamamlandı:** Gerçekçi görünüm: Blender'da üretilen araba, yaya, ağaç ve lamba modelleri; Poly Haven'ın CC0 dokuları ve gökyüzü HDRI'leri; pist boyunca binalar, ağaçlar, lambalar; gece ışıkları (19 Kasım 2026).
12d. **Tamamlandı:** Açık kaynaklı gerçekçi araba: Khronos'un "Car Concept" modeli (CC BY 4.0), logoları çıkarılıp oyunun çarpışma ölçüsüne uyarlandı; üç ayrıntı düzeyi, dönen tekerler, oyunda atıf. Bot sekiz seviyenin hepsini pencerede baştan sona oynadı (19 Kasım 2026).
12e. **Tamamlandı:** Proje GitHub'da: `mekaca/rl-sim` (özel depo). Windows'ta derleme ve çalıştırma talimatı (kök `README.md`); her gönderimde Windows'ta eklentiyi derleyen, oyunu Godot'ta başsız açan, testleri ve Mac ile determinizm özetlerini denetleyen GitHub Actions (19 Kasım 2026).
12f. **Tamamlandı:** Gerçekçi ortam v2: Poly Haven'ın CC0 ağaçları, çalıları, çimeni, binaları ve sokak öğeleri; her seviyeye kendi saati ve gökyüzü (güneş gökyüzündeki yerinden), hacimsel sis, yansıma, dolaylı ışık, yağmurlu gece, yol izleri, trafik levhaları; arabada gövde hareketi, stop lambaları, lastik izi; grafik kalitesi ayarı ([yarış tasarımı 7c](yaris-tasarimi.md)) (19 Kasım 2026).
12g. **Tamamlandı:** İkinci ortam, Hangar'ın ilk aracı: **Uçuş Akademisi** (drone, pekiştirmeli öğrenme/PPO). Altı seviye: ödülün belirlediği davranış, seyrek ve yol gösteren ödül, öğrenme hızı, eğitimde çeşitlilik (rüzgâr), paralel deneyim (drone sayısı), hız ile enerji dengesi (pil). Gerçekçi uçuş sahası, Blender'da üretilen yarış drone'u ve kapıları ([uçuş tasarımı](ucus-tasarimi.md)) (19 Kasım 2026).
12h. **Tamamlandı:** Üçüncü ortam, Hangar'ın ikinci aracı: **Uçak Akademisi** (pervaneli eğitim uçağı, PPO). Altı seviye: ödül açığı (taksi yapan uçak), ceza dozu (korkak pilot), müfredat (havada başlat), baskın yardımcı terim (durmadan tırmanan uçak), hızı ödüllendirmek (inişte acele eden uçak), eğitimde çeşitlilik (yandan başlayan yaklaşma). Yeni görev: iniş (süzülüş yolu, ILS göstergeleri, fren); uçak fiziğine rüzgâr ve fren. Blender'da üretilen eğitim uçağı (kumanda yüzeyleri oynar) ve havaalanı ([uçak tasarımı](ucak-tasarimi.md)) (21 Kasım 2026).
12i. **Tamamlandı:** Dördüncü ortam, bacaklı robotların ilk aracı: **Robot Laboratuvarı** (dört bacaklı köpek robot, PPO). Altı seviye: ödül davranışı belirler (ayakta dur ya da yürü), erken bitirme (düşünce deneme bitmezse robot yürümeyi öğrenemez), beyin büyüklüğü, robotun duyuları (denge ve eklem hızı sensörleri), motor gücü (donanım), mezuniyet (hepsi bir arada). Robot ortamına sensör kapatma, motor gücü, tahtalar, itmeler ve yük; Blender'da üretilen robot ve laboratuvar salonu ([robot tasarımı](robot-tasarimi.md)) (21 Kasım 2026).
12j. **Tamamlandı:** Beşinci ortam, uzay alanının ilk aracı: **Uzay Üssü** (dikey iniş roketi, PPO). Altı seviye: ödül davranışı belirler (hayatta kalmayı ödüllendirilen roket havada asılı kalır), ödül istismarı (yere her değişi ödüllendirilen roket zıplar), gözlem tasarımı (hız sensörü), ufuk (kısa görüşlü beyin iniş alanını kaçırır), eğitimin dünyası (Ay'da eğitilen beyin Mars'ta sert iner; iki gezegende eğitime yerçekimi sensörü gerekir), mezuniyet (Mars'ta hepsi bir arada). Yalpalı motorlu, yakıtı yanan, dört ayaklı roket fiziği; Blender'da üretilen roket, Ay ve Mars sahaları ([uzay tasarımı](uzay-tasarimi.md)) (21 Kasım 2026).
12k. **Tamamlandı:** Yeni arayüz (**Atölye**): mavi kâğıt zemin, garajda ve eğitimde aynı ajan şeması (sensörler, beyin, motorlar, hakem ve "puan" oku), ortak üst çubuk ve adım çizgisi; sınavda hakem kaydı, sonuçta ölçülen değerleriyle hedefler; yazı boyutu, izleme hızı ve anlatıcı ayarları. Beş akademinin ekranları ortak çerçevelerden kuruluyor ([kabuk, Arayüz](../shell/README.md)) (30 Aralık 2026).
13. **Sıradaki:** Senin oynaman (beş akademi; önce her birinin ilk üç seviyesi), geri bildirime göre düzeltmeler. Uçakta tam tur (trafik paterni), robotta müfredatla engelli zemin, drone'da mesafe sensörüyle engelden kaçınma. Oyun testi bundan sonra.
