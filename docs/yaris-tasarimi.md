# Yarış dikey dilimi: Sürüş Akademisi

**Sürüm:** v0.6 · **Tarih:** 19 Kasım 2026 · **Durum:** uygulandı; oynanmayı bekliyor · **Bağlı belgeler:** [Oyun planı](oyun-plani.md) · [Prototip brifi](prototip-brifi.md) · [Teknik tasarım](teknik-tasarim.md) · [Ölçüm raporu](../reports/olcum-faz1.md)

**Ekran tasarımları:** beş ekran (Akademi haritası, Brifing, Garaj, Eğitim, Sınav sonucu); ekran görüntüleri `reports/ekran/` klasöründe. Godot'daki uygulama bu tasarımları izliyor.

**v0.5'ten v0.6'ya (oyuncu kararı: "daha da gerçekçi ortam, yapabildiğinin hepsini göster"):** Ortam baştan kuruldu: Poly Haven'ın CC0 ağaçları, çalıları, çimeni, binaları ve sokak öğeleri; her seviyeye kendi saati ve gökyüzü; güneş gökyüzündeki yerinden; hacimsel sis, yansıma, dolaylı ışık; yağmurlu gece; yol izleri ve trafik levhaları; arabada gövde hareketi, stop lambaları, lastik izi, duman ve kıvılcım; grafik kalitesi ayarı (Bölüm 7c).

**v0.4'ten v0.5'e (oyuncu kararı):** Araba artık açık kaynaklı, gerçekçi bir model: Khronos'un "Car Concept" modeli (CC BY 4.0), logoları çıkarılıp oyuna uyarlandı (Bölüm 7b). Bot sekiz seviyenin hepsini pencerede baştan sona oynadı.

**v0.2'den v0.3'e (oyuncu kararı):** Tam temas: deneme yalnızca gerçek temasla biter, "yayanın yakınından hızlı geçti" kuralı kalktı. Yayalar artık arabanın önüne çıkacak anda yola adım atıyor (gruplar, koşan ve kaldırımda bekleyen çocuklar). 5–8. seviyeler bu kurala göre yeniden ayarlandı; 5. seviyenin dersi "fren mesafesi" oldu (Bölüm 2 ve 8).

**v0.1'den v0.2'ye:** Tasarım onaylandı ("Onaylıyorum, başla") ve uygulandı. Kalibrasyonda 4, 6, 7 ve 8. seviyeler değişti (Bölüm 2). Kameranın beyne verdiği değerler ve LIDAR'ın engelleri görme biçimi değişti (Bölüm 3). Yaya güvenliği kuralı, nesil başına birkaç dünya ve en iyi sürücünün deneme sürüşleriyle seçilmesi eklendi (Bölüm 4). Kalibrasyon sonuçları Bölüm 8'de.

## 1. Neden bu belge

Godot kabuğunu deneyince gelen geri bildirim (19 Kasım 2026):

| Geri bildirim | Cevabı |
|---|---|
| Oyun testi için erken | Oyun testi ertelendi. Önce yarış tarafı oynanabilir bir dikey dilim oldu; diğer alanlara (drone, robot, uçak) sonra dönülecek |
| Ekranlar beğenilmedi; pencere büyütülünce bozuluyor | Beş ekranlık yeni akış (Bölüm 6) ve pencereyle birlikte ölçeklenen arayüz (Bölüm 7) |
| Çok hızlı, hiçbir şey anlaşılmıyor; 1× bile hızlı | 1× artık gerçek zaman (eskiden 1× aslında 4× gerçek zamandı); yavaş çekim, nesil sonu özetleri ve anlatıcı (Bölüm 5) |
| Zorluklara bölünsün; öğrenirken zorluk olsun, "gir eğit" olmasın; kimse hemen başaramasın | Sekiz seviyelik Sürüş Akademisi: her seviye bir yeni zorluk ve bir RL kavramı; hazır kurulum bilerek eksik, oyuncu öğrenerek geçer (Bölüm 2) |
| Yaya ve engel eklensin | Koniler, variller, bariyerler, park etmiş araçlar; yaya geçitlerinde karşıya geçen yayalar (Bölüm 4) |
| Arabalar parkuru bilmesin; görüntü işleme ve LIDAR ile etraflarını görsünler | "Yön hatası" gözlemden çıktı; araba yalnızca LIDAR, kamera (görüntü işlemeyle) ve kendi hızıyla görüyor (Bölüm 3) |

## 2. Sürüş Akademisi: seviyeler

Her seviye tek bir yeni zorluk getirir ve tek bir kavram öğretir. **Garajdaki hazır kurulum bilerek o seviyenin kavramıyla ilgili bir yerde eksiktir;** oyuncu eksiği bulup düzelterek geçer. Bir yıldız sonraki seviyeyi açar; üç yıldız ustalık ister. Brifingde her seviyenin bir "Tahmin et" sorusu var (eğitimin başında ne olacak?).

| # | Seviye | Pist | Yeni zorluk | Öğrettiği kavram | Hazır kurulumdaki eksik | ★ / ★★ / ★★★ | Bütçe |
|---|---|---|---|---|---|---|---|
| 1 | İlk Tur | Geniş oval | Boş pist | Ödül, deneme-yanılma, nesil | Üç ödül kartından "Hayatta kal" seçili: araba park etmeyi öğrenir | Çarpmadan 1 tur / 25 sn / en çok 8 nesilde | 20 nesil |
| 2 | Virajlar | Ataş biçimli, iğne gibi dönüşler | Keskin virajlar | Sensör menzili ve açısı | LIDAR menzili 10 m: viraj geç görünür | 1 tur / 25 sn / en çok 5 ışınla | 25 |
| 3 | Meydanlı Pist | Geniş meydanlı kıvrımlı pist | Hazır ödül yalnızca hızı ödüllendiriyor | Ödül hackleme | Araba tur atmak yerine meydanda daire çizer | Daire çizmeden 1 tur / 40 sn / en çok 12 nesilde | 25 |
| 4 | Yol Çalışması | Virajlı pist | Şeridi kapatan bariyerler ve park etmiş araçlar; yerleri her denemede değişir | Genelleme: ezber yetmez | 4 ışın (tam önüne bakan ışın yok), küçük beyin: engelleri kaba ve geç görür, temkinli ve yavaş gider (★ alır, ★★ alamaz) | Engellere çarpmadan 1 tur / 35 sn / hiç görmediği üç dizilişte de | 30 |
| 5 | Yaya Geçidi | Cadde | Okul çıkışı: araba geçide yaklaşınca 3–4 çocuk peş peşe tam önüne çıkar | Fren mesafesi: yayayı zamanında görmek | LIDAR menzili 10 m: çocukları görünce duramaz | Çocuklara çarpmadan 1 tur / 55 sn / hiç görmediği iki okul çıkışında da | 30 |
| 6 | Okul Caddesi | Cadde | Okul çıkışı, üç geçit: her geçitte kaldırımda ikişer üçer bekleyen çocuklar araba yaklaşınca peş peşe koşarak karşıya geçer | Kamera, görüntü işleme, sensör birleştirme | Kamera yok: LIDAR kaldırım kenarının arkasındaki çocukları göremez, ancak yola çıkınca fark eder. Kamera beyne 12 girdi ekler; güvenilir öğrenmek için popülasyon 200 gerekir (kamerayı ekleyip yine çarpan oyuncuya ipucu bunu söyler) | Çocuklara çarpmadan 1 tur / 70 sn / hiç görmediği bir okul bölgesinde de | 30 |
| 7 | Gece Sürüşü | Okul bölgesi | Gece: kamera 15 m görür, LIDAR ±0,6 m titrer; kaldırımda bekleyen çocuklar | Görüş mesafesi ve hız (fren mesafesi) | Gündüzün kurulumu: hız sınırı yok, çocuğu gördüğünde duramaz | Yayaya çarpmadan 1 tur / 85 sn / gürültü iki katına çıkınca da | 30 |
| 8 | Şehir Turu | Şehir merkezi | Yayalar (araba yaklaşınca yola çıkanlar dahil), park etmiş araçlar, bariyer bir arada | Hepsini birleştirmek; genelleme | Başlangıç kurulumu: kamera, hız sınırı ve güvenlik cezaları yok | Kazasız 1 tur / 90 sn / hiç görmediği bir şehirde de | 40 |

Seviye sonunda **sınav** var: Eğitilen araba eğitimde görmediği bir dünyada (yayaların zamanlaması, engellerin yeri) sürülür; bazı seviyelerde üçüncü yıldız için hiç görmediği bir pistte ya da iki kat gürültüde de. Araba pisti bilmediği için iyi bir sürücü yeni pistte de sürebilir; ezberleyen sürücü kalır.

## 3. Sensörler: araba pisti bilmiyor

**Kural:** Ajanın gözlemi yalnızca sensörlerden ve kendi hızından oluşur. Pistin yönü, sıradaki viraj, kapı konumu gözleme girmez.

**Hakem pisti bilir, sürücü bilmez:** Ödül (hakem) pist boyunca ilerlemeyi, çarpmaları ve yayalara yakınlığı ölçebilir; bunlar ödül alanlarıdır, gözlem değildir. Brifing bunu oyuncuya söyler.

| Sensör | Ne ölçer | Neyi bilmez | Ayarlar | Sensör puanı |
|---|---|---|---|---|
| LIDAR | Her ışın boyunca en yakın şeyin uzaklığı. Kenarlar ışının tam doğrultusunda; engeller ve yayalar ışının açı diliminin içine girdiği anda görünür (ince ışınların arasından küçük bir koni kaçmasın diye) | Çarptığı şeyin ne olduğu | Işın 1–32 (seviye sınırı var), görüş açısı 30–360°, menzil 5–60 m; 7. seviyede gürültü | Işın başına 0,5 |
| Kamera ve görüntü işleme | Önündeki dünyanın düşük çözünürlüklü görüntüsü; görüntü işleme her pikseli sınıflandırır: yol, kenar, engel, yaya. **Beyne en yakın 3 nesnenin uzaklığı, yönü ve türü gider (12 giriş).** Görüntüde en az yarım piksel kaplamayan nesne tespit edilmez | Uzaktaki küçük nesneleri seçemez; gece menzili kısa | Çözünürlük 16 × 6, 24 × 8 ya da 32 × 12; görüş açısı 70°; menzil seviyenin koşulu (25 m, gece 15 m) | 3 / 4 / 5 |
| Kendi durumu | Hız | | Her zaman açık | 0 |

v0.1'de kamera beyne her sütunun en yakın nesnesini (sütun başına 2 değer, 48 giriş) veriyordu. Bu kadar girdiyle evrim bütçe içinde kamerayı kullanmayı öğrenemedi; nesne listesiyle (12 giriş) öğreniyor. Ekrandaki "Arabanın gözü" yine piksel piksel görüntüyü ve tespit edilen nesneleri kutularla gösteriyor.

## 4. Yayalar, engeller ve kurallar

- **Engeller:** koni (küçük), varil, bariyer (şeridi kapatır), park etmiş araç. Seviye dosyasında pist boyunca konum ve yanal konumla tanımlanır; çoğu her denemede bir bölge içinde yer değiştirir ve yarı yarıya yolun öbür yanına geçer. Çarpan araba o denemeyi bitirir.
- **Yaya geçitleri:** Yayalar rastgele zamanlarda kaldırımdan çıkıp 1,0–1,6 m/s hızla karşıya geçer.
- **Tepkili yaya:** Araba bir geçide yaklaşırken bekleyen yaya, arabanın o anki hızı ve ivmesiyle hesaplanan anda yola adım atar: Araba hızını ve şeridini korursa yaya (ya da grup) tam önüne gelir; fren yapan ya da kaçan araba çarpmaz. Her yaklaşmada bir kez. Bir nesildeki bütün arabalar aynı olayları görür (aynı yandan, aynı hızla, aynı büyüklükte grup), ama yaya her arabaya kendi yaklaşmasında çıkar. Böylece hiçbir araba geçitten boşluğa denk gelerek geçemez. Çeşitleri: grup (5. seviyede 3–4 çocuk peş peşe), koşan çocuk (daha hızlı) ve kaldırımın kenarında belirip bekleyen, araba yaklaşınca fırlayan çocuk (6. seviyede her geçitte ikişer üçer). LIDAR kaldırım kenarının arkasını görmez; bekleyen çocuğu yalnızca kamera görür. Eğitim ekranı izlenen arabanın yayalarını gösterir.
- **Tam temas (19 Kasım 2026, oyuncu kararı):** Deneme yalnızca arabanın gövdesi bir yayaya, engele ya da kenara gerçekten değince biter; yakından geçmek serbest. Eskiden yoldaki bir yayanın 2,5 m yakınından 2 m/s'den hızlı geçmek denemeyi bitiriyordu ("yayanın yakınından hızlı geçti"); oynarken haksız hissettirdiği için kaldırıldı. Ekrandaki yaya, varil ve park etmiş araç boyutları çekirdekteki çarpışma boyutlarıyla aynı (yaya yarıçapı 0,35 m), yani ekranda değmeden "çarptı" denmez.
- **Rastgelelik ve adalet:** Bir nesildeki bütün arabalar aynı dünyaları görür (aynı engel dizilişi, aynı yaya zamanlaması); karşılaştırma adil, sonuç tekrarlanabilir. Değişen dünyalı seviyelerde her araba her nesilde 3 dünyada dener ve uygunluğu üçünün toplamıdır: şanslı tek bir deneme seçilmesin.
- **En iyi sürücüyü saklama:** Her nesilden sonra şampiyon, eğitimde de sınavda da kullanılmayan 3 dünyada deneme sürüşüne çıkar; en iyi deneme sonucunu alan saklanır ve sınava o girer (makine öğrenmesindeki doğrulamayla en iyiyi saklamanın karşılığı).
- **Arabalar birbirine çarpmaz:** Popülasyondaki arabalar aynı dünyanın hayaletleridir.
- **Ödül alanları (hakemin gördükleri):** `pedestrian_hit`, `obstacle_hit`, `nearest_pedestrian_m`, `pedestrian_ahead`, `speed_near_pedestrian`, `stopped_time`; `checkpoint_progress`, `forward_velocity`, `wall_contact` vb. sürüyor. "Güvenli sürüş" ödülünde kaydırıcılar: ilerleme, çarpma, yaya, yaya yakınında hız, uzun bekleme, hız sınırı ve sınırı aşma.

## 5. Tempo: izlenebilir ve keyifli

- **1× = gerçek zaman:** Araba saniyede 30 adım çalışır; 1× ekranda saniyede 30 adımdır. Kareler arasında arabalar ara konumla çizilir (yavaş çekimde de akıcı).
- **Hız seçenekleri:** Duraklat, 0,5×, 1×, 2×, 4×. **Hızlı ileri: 5 nesil** görüntüsüz ve arka planda eğitir (arayüz donmaz); her nesil için anlatıcıya bir satır ve grafiğe bir nokta gelir; seviyenin nesil bütçesinden düşer.
- **Her nesil sonunda özet:** Görünümün altında bir bant: "7. nesil bitti: 100 arabadan 46'sı kenara çarptı, 12'si yayanın yakınından hızla geçti… En iyi %20 seçildi: yeni nesil onların biraz değiştirilmiş kopyaları." 1×'te 2,6 sn bekler, sonra yeni nesil başlar.
- **Popülasyon varsayılanı 100 araba;** elenen arabalar yerde soluk birer enkaz olarak kalır, yarışanlar turuncu, izlenen araba sarı.

## 6. Ekran akışı

Akademi haritası → Seviye brifingi → Garaj → Eğitim → Sınav → Sınav sonucu → (garaja dön / akademiye dön / sonraki seviye). Haritadan, brifingden ve garajdan "Önce sen sür: Ajan ol".

Tablo ilk tasarımı anlatır; ekranların bugünkü düzeni (Atölye) için: [shell/README.md, Arayüz](../shell/README.md).

| Ekran | İçerik |
|---|---|
| Akademi haritası | Kıvrılan yol üstünde 8 seviye, yıldızlar, kilitler, "Sıradaki"; seçili seviyenin kartı (hikâye, yeni özellik, hedefler, bütçe); öğrenilen kavramlar; toplam yıldız; "Serbest sürüş" eski kabuğu açar |
| Brifing | Hikâye; LIDAR ve kamera ne görür (kameranın olmadığı seviyede "Hakem ne görür?"); "Araban pisti bilmiyor"; tahmin sorusu; parkur haritası (yaya geçitleri, yeri değişen engellerin bölgeleri); hedefler; kurallar; bütçe |
| Garaj | Sensörler (araba üstten, ışınlar ve kamera alanı canlı; LIDAR kaydırıcıları; kamera çözünürlüğü); beyin (ağın şeması, katman, nöron, popülasyon; PPO "yakında"); ödül (program kartları, kaydırıcılar, "Kodu göster"); sensör puanı ve nöron göstergeleri; bütçeye uymayan kurulumla eğitim başlamaz |
| Eğitim | 3D görünüm (takip, genel ve üstten kamera; izlenen arabanın LIDAR ışınları ve kamera alanı; öndekini izle ya da arabalar arasında gez); arabanın gözü (kamera pikselleri, tespit edilen nesneler, LIDAR); beynin kararı (direksiyon, gaz/fren, canlı ağ, kararı en çok etkileyen girdi); ödül dökümü; anlatıcı; nesil grafiği |
| Sınav | Sınava giren sürücünün gerçek zamanlı sürüşü; hızlandırılabilir; "Sonucu göster" |
| Sınav sonucu | Yıldızlar; eğitim pisti ve ek sınav(lar)ın haritada yolu, süresi ve sonucu; "Sürüşü izle"; "Ne oldu?" ve denenebilecekler (ipucu kurulumda kamera olup olmamasına göre değişebilir); hedeflerin durumu; kullanılan nesil, en iyi nesil, sensör puanı; öğrenilen kavram |
| Ajan ol | Oyuncu klavyeyle sürer (↑ gaz, ↓ fren, ← → direksiyon); "Yalnızca sensörlerle sür" 3D görünümü kapatıp arabanın gözünü büyütür |

İlerleme (yıldızlar, en iyi tur, deneme sayısı, son garaj kurulumu) `user://akademi_ilerleme.json` dosyasında saklanır. Her eğitim denemesi farklı bir tohumla başlar; aynı deneme numarası aynı sonucu verir.

## 7. Pencereyle ölçeklenen arayüz

- Esnetme kipi `canvas_items`, en-boy `expand`, temel çözünürlük 1600 × 900: Pencere büyüdükçe yazılar ve paneller orantılı büyür; geniş pencerede paneller yana doğru genişler.
- Yerleşim yalnızca kapsayıcılarla (satır, sütun, ızgara, kaydırma); 3D görüntü kendi alanında ve pencerenin gerçek piksel çözünürlüğünde (`gorunum.gd`).
- 1280 × 720, 1600 × 900, 2200 × 900 ve Retina ekranda büyütülmüş pencerede denendi.

## 7b. Gerçekçi görünüm (19 Kasım 2026)

Oyuncunun isteğiyle 3D görünüm gerçekçi hale getirildi. Önce Blender'da indirmesiz bir taslak gösterildi (`reports/ekran/taslak_gercekci_*.png`); oyuncu fotoğraf taramalı CC0 dokularla devam etmeyi seçti.

- **Araba: Car Concept (CC BY 4.0).** Oyuncu internetten daha gerçekçi, açık kaynaklı araçlar aranmasını istedi; seçilen Khronos glTF örnek varlıklarındaki "Car Concept" oldu (Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH; Unity Fan'in kamu malı modelinden). `tools/blender/carconcept.py` modeli oyuna hazırlar:
  - Lisans logoları kapsamadığı için Khronos ve 3D Commerce logoları çıkarılır (plaka düz beyaz, lastik yanakları düz kauçuk, jant göbeği, kaliper ve direksiyon amblemi logosuz).
  - Görünmeyen ya da ağır parçalar atılır: silecekler (tek başına 24 bin üçgen), motor bölmesi, aks, pedallar, paspaslar, fren kaliperleri.
  - Konsept araba çok geniş (4,36 × 2,24 m). Orantılı küçültmede 3,7 m'ye inip çarpışma kutusunda küçük kalacaktı. Bu yüzden boy ve yükseklik %1 büyütüldü, genişlik %15 daraltıldı: 4,4 × 1,9 × 1,16 m. Tekerler yuvarlak kalır.
  - Farlar gündüz farı gibi hafifçe yanar (özgün modelde ışıma gücü 10 idi, oyunun parlama efektiyle göz alıyordu; 4'e indi).
  - Tekerler ayrılır. Jantın dış yarısı iç yüze aynalanır: tek teker modeli dört köşede de dışa doğru jantlı görünür. Fren diski düz metal (delikli dokusu oyunda titreşiyordu).

  | Dosya (`carconcept_…`) | Üçgen | Kullanım |
  |---|---|---|
  | `govde_lod0` + 4 × `teker_lod0` | 117 827 + 4 × 11 166 | izlenen araba: tüm dış ve iç parçalar, özgün dokular, içi füme camdan görünür |
  | `tam_orta` | 24 816 | park etmiş araçlar (beş renk) |
  | `govde_lod1` + 4 × `teker_lod1` | 3 972 + 4 × 659 | yarışan kalabalık (dokusuz, opak koyu cam) |
  | `tam_lod1` | 6 608 | elenen arabalar |
  | `bilgi.json` | | teker merkezleri, yarıçap (0,388 m), dingil mesafesi (2,83 m) |

  Atıf oyunda Akademi haritasının altında ve `shell/assets/LISANS.md`'de. Car Concept dosyaları yoksa oyun projenin kendi sedanına döner.
- **Diğer modeller (Blender, bu projede üretilir):** `tools/blender/oyun_varliklari.py` yayaları, ağaçları, lambaları ve yedek sedanı üretir (`shell/assets/modeller/`):

  | Model | Üçgen | Kullanım |
  |---|---|---|
  | `sedan_lod0` | 5 724 | yedek: izlenen araba ve park etmiş araçlar |
  | `sedan_lod1` | 1 224 | yedek: popülasyon |
  | `cocuk` | 536 | yayalar |
  | `agac` | 1 696 | ağaçlar |
  | `lamba` | 300 | sokak lambaları |
  | `sedan_lod0_govde`, `sedan_lod1_govde` | 4 492 / 872 | yedek: izlenen araba ve popülasyon (tekersiz gövde) |
  | `teker_lod0`, `teker_lod1` | 828 / 404 | yedek sedanın dönen tekerleri |
  | `cocuk_govde`, `cocuk_bacak`, `cocuk_kol` | 340 / 64 / 56 | yürüyen yayalar |

  Malzeme adları ("boya", "tisort" …) oyunun renk değiştirdiği yüzeyleri gösterir. Yarışanlar turuncu, izlenen sarı, elenenler koyu (yere basık), park etmiş araçlar beş soluk renkten biri. Yayaların yan genişliği çarpışma çapına (0,7 m) eşittir; çocuk 1,3 m, şehirde yetişkin 1,75 m.
- **Dokular ve gökyüzü (Poly Haven, CC0, `shell/assets/LISANS.md`):**
  - asfalt, kaldırım, bordür, çim, sıvalı ve tuğla cephe;
  - gündüz ve gece için gökyüzü HDRI'leri.

  Yüzeyler dünya koordinatında üç yönlü yansıtmayla kaplanır (UV gerekmez). Bina cepheleri `shell/academy/cephe.gdshader` ile çizilir: duvar dokusu üzerine metre ölçekli pencere ızgarası ve zemin katta vitrin; gece pencerelerin üçte biri kadarı yanar.
- **Çevre pist geometrisine göre kendiliğinden kurulur:**
  - Şehir seviyelerinde (yaya geçidi olan) yolun iki yanında sıra sıra 2–7 katlı binalar, kaldırım ağaçları (geçitlerin yakını boş) ve 30 m'de bir sokak lambası; gece lambalar yanar.
  - Yarış pistlerinde çevreye dağılmış ağaçlar ve kırmızı-beyaz bordür.
- **Işık:** HDRI gökyüzünden ortam ışığı ve yansıma, AgX ton eşleme, SSAO, hafif parlama ve sis, güneş gölgeleri.
- **Yükleme:** Varlıklar oyun açılırken doğrudan dosyadan okunur (`Image.load_from_file`, `GLTFDocument`); editörde içe aktarma gerekmez. glTF dokularına açılışta mipmap eklenir (yoksa desenli dokular uzaktan titreşir). Bir varlık okunamazsa bir öncekine düşülür (Car Concept → sedan → düz renkli kutu). Car Concept açılışı 0,18 sn uzatır (1,27 → 1,45 sn). Dışa aktarılmış bir oyun paketinde `assets/*` dosyalarının "kaynak olmayan dosyalar" süzgecine eklenmesi gerekir.
- **Dönen tekerler:**
  - Teker dönüşü arabanın o karede kat ettiği yoldan hesaplanır; hız ayarı ve duraklatmada da doğru çalışır.
  - Ön tekerler direksiyonla döner: açı, yön değişiminin eğriliği ile dingil mesafesinden (Car Concept'te 2,83 m) bulunur.
  - Popülasyonun tekerleri tek çizimde (en çok 800 teker); izlenen arabanın dört tekeri ayrı. Elenen ve park etmiş arabalarda tekerler durağandır.
- **Yürüyen yayalar:**
  - Bacaklar kalçadan, kollar omuzdan, ters yönde sallanır; adım sıklığı yayanın o karede aldığı yoldan gelir.
  - Koşan yayada (2 m/s üstü) salınım büyür ve gövde öne eğilir.
  - Kaldırımda bekleyen çocuk hareketsiz durur. Çekirdek bunun için her yayanın anlık hızını da verir: `walkers()` → [x, y, yön_x, yön_y, hız].
- **Yandan kamera:** Dördüncü kamera arabanın sağından bakar; tekerler ve önündeki yaya geçidi görünür.
- **Ölçüm (Apple M4 Pro, 1600 × 900):** Sedanla 200 araba ve 800 dönen tekerle saniyede 110–121 kare. Car Concept'le saniyede 107–120 kare (cadde, gece, yarış pisti, park etmiş araçlı şehir); 4× hızda, sokak elenen arabalarla doluyken 100.

## 7c. Gerçekçi ortam v2 (19 Kasım 2026)

Oyuncu "daha da gerçekçi ortam, yapabildiğinin hepsini göster" dedi. Çevre kodu `shell/academy/sahne.gd`, hava `atmosfer.gd`, grafik kalitesi `ayarlar.gd` dosyalarına ayrıldı; `world_view.gd` arabaları, yayaları ve yolu çizer.

- **Varlıklar (Poly Haven, CC0; lisans listesi `shell/assets/LISANS.md`):**
  - Dört ağaç türü (ince yapraklı ağaç, geniş taçlı ağaç, zeytin, çam), üç çalı, iki çimen kartı (yeşil ve kuru). Her ağacın üç ayrıntı düzeyi var: yakın (25 bin üçgen), orta (5 bin) ve uzak kart (6 üçgen). Yapraklar rüzgârda salınır (`bitki.gdshader`: evre her ağacın konumundan, güneş yaprakların arkasından geçer).
  - Beş bina (üç apartman, bir tuğla fabrika, bir kule): zemin katta kepenkli dükkânlar; yakın görünüm 23–37 bin üçgen, uzak görünüm cepheleri dokuya işlenmiş kutu (10 üçgen). Gece camlarda rastgele pencereler yanar (`pencere.gdshader`).
  - Sokak öğeleri: bank, çöp kutusu, yangın musluğu, elektrik kutusu, beton bariyer (yol çalışmasındaki bariyerler), brandayla örtülü araba (park etmiş araçların dörtte biri).
  - Dört zemin dokusu (eskimiş asfalt, beton parke kaldırım, çimenli toprak, çakıl) ve sekiz gökyüzü HDRI'si.
  - Üretim betikleri: `tools/blender/bitki.py`, `tools/blender/sehir.py` (ham dosyalar depoya girmez; indirme komutları `tools/blender/kaynak/polyhaven_*.md`).
- **Her seviyenin havası:**

  | Seviye | Gökyüzü | Saat ve hava |
  |---|---|---|
  | 1 İlk Tur | Rural Asphalt Road | öğle, açık |
  | 2 Virajlar | Meadow 2 | sabah |
  | 3 Meydanlı Pist | Golden Gate Hills | öğle, tepeler |
  | 4 Yol Çalışması | Lilienstein | gün batımı |
  | 5 Yaya Geçidi | Urban Street 01 | bulutlu şehir |
  | 6 Okul Caddesi | Wide Street 02 | güneşli şehir |
  | 7 Gece Sürüşü | Hansaplatz | yağmurlu gece |
  | 8 Şehir Turu | Potsdamer Platz | bulutlu şehir merkezi |

  Güneş HDRI'den bulunur: görüntüdeki en parlak bölgenin yönü güneşin yönü, rengi güneşin rengi olur; gölgeler gökyüzündeki güneşle aynı yöne düşer. Bulutlu gökyüzünde güneş zayıflar, gölgeler yumuşar. Gökyüzlerinin parlaklığı yumuşakça eşitlenir.
- **Arazi:** pistin çevresi düz; dışında 2,6 km'ye uzanan, ormanlık tepeler (gürültüyle yükselen halka, uzak ağaç kartlarıyla orman lekeleri). Zemin gölgelendiricisi (`zemin.gdshader`) çimen ve toprağı geniş ölçekli gürültüyle karıştırır, doku tekrarını ikinci bir döndürülmüş örnekle kırar, yamaçlarda toprak çıkarır.
- **Yarış pistleri:** bordürün dışında çakıl şerit, pistten 6,5 m uzakta çelik "W" bariyer (iç virajlarda pist kendine yaklaşıyorsa atlanır), başlangıç düzlüğünde tribün (yer varsa pistin dışında), başlangıç çizgisinin üstünde ışıklı kapı, ağaç kümeleri, yol kenarında binlerce çimen kümesi.
- **Şehir:** cadde boyunca gerçek binalar, arkada ikinci sıra, uzakta yüksek blok silueti; beton parke kaldırım, kaldırım çukurunda sokak ağaçları, 30 m'de bir lamba, bank, çöp kutusu, yangın musluğu, elektrik kutusu; yaya geçitlerinde babalar, dur çizgileri ve levhalar (yaya geçidi; okul seviyelerinde okul geçidi ve 30 km/sa levhası; levhalar SVG'den çizilir).
- **Yol:** aşınmış yol boyası (`boya.gdshader`), çatlaklar, asfalt yamaları, yağ lekeleri, şehirde rögar kapakları (Godot "decal"leri; gürültüden üretilir, yalnızca yola düşer). Yağmurda su birikintileri, ıslak (parlak) asfalt.
- **Işık ve efektler:** hacimsel sis (gün batımında ve lambaların çevresinde ışık huzmeleri), ekran uzayı yansıma ve dolaylı ışık, derinlik sisi (yakın sahne keskin, tepeler gökyüzüne karışır), AgX ton eşleme, hafif renk ayarı, zamansal kenar yumuşatma; Ultra'da dinamik küresel aydınlatma (SDFGI), yumuşak gölgeler ve takip kamerasında uzak bulanıklığı. Gece: lambalar, iki far ve hacimsel sisteki huzmeleri, yağmur.
- **Yayalar:** gerçekçi çocuk (1,3 m; mont, sırt çantası) ve yetişkin (1,75 m; ceket) modelleri, yüz ve saç ayrıntısıyla (`tools/blender/insanlar.py`). Bacak ve kollar eski modelle aynı eklemlerden sallanır; yan genişlik yine çarpışma çapına (0,7 m) eşit.
- **Araba:** frende burun iner, gazda kalkar, virajda gövde dışa yatar (ivmeler arabanın o karede aldığı yoldan); tekerler yerde kalır. Frenleyen her arabanın stop lambaları yanar (kalabalıkta da). İzlenen araba sert frende ya da kayarken asfaltta lastik izi bırakır ve duman çıkarır; yakındaki kazada kıvılcım.
- **Ekran görüntüleri:** `reports/ekran/v2_pist_ogle.png`, `v2_gun_batimi.png`, `v2_okul_caddesi.png`, `v2_sehir_merkezi.png`, `v2_gece_yagmur.png`, `v2_ayarlar.png`; varlıkların önizlemeleri `bitki_onizleme.png`, `sehir_onizleme.png`, `insan_onizleme.png`.
- **Grafik kalitesi** (Akademi'deki Ayarlar ekranı; `--quality=dusuk|orta|yuksek|ultra`): ilk açılış Yüksek. Ölçüm (Apple M4 Pro, 1600 × 900, 1× hız): Yüksek'te yarış pistinde 98–120, şehirde 87–120 kare/sn; Ultra'da yarış pistinde 47–66, şehirde 39–78, yağmurlu gecede 49–79.

## 8. Kalibrasyon sonuçları

Ölçüm: `nnsim-bench akademi`, seviyenin hazır kurulumu ("garaj") ve örnek çözüm ayrı ayrı, 3–24 tohum. **Sağlamlık:** sınava giren sürücünün hiç görmediği 10, 12 ya da 20 dünyanın kaçında tur attığı.

| # | Hazır kurulum | Örnek çözüm |
|---|---|---|
| 1 | Geçemiyor (park ediyor ya da süre doluyor) | 2. ya da 3. nesilde ★★, tur yaklaşık 22 sn |
| 2 | Yalnızca ★ (tur 25,3–27,3 sn) | ★★ (22,7–24 sn); 5 ışın / 120° / 40 m ile ★★★ |
| 3 | 0 ★ (meydanda daire çiziyor) | ★ 4–8. nesilde, ★★ 7–11. nesilde, tur yaklaşık 36 sn |
| 4 | 24 tohumun 19'unda ★ (tur 35,1–49,3 sn; ★★ sınırı 35 sn), 5'inde 0 ★; hiçbirinde ★★ yok. Sağlamlık %63–64 | 24 tohumun 18'inde ★★★, 2'sinde ★★; turlar 31–34 sn; sağlamlık %80–87. Hazır kurulumdan yalnızca ışını 15'e çıkarmak: 12 tohumun hepsinde yıldız, 8'inde ★★★ |
| 5 | 6 tohumun 1'inde yıldız (ort. 0,2); sağlamlık %10–60, çoğunlukla çocuklara çarpıyor | 6 tohumun 5'inde yıldız (ort. 2,3; dördünde ★★★); sağlamlık %80–100 |
| 6 | 24 tohumun hiçbirinde yıldız yok; sağlamlık %3–5 (çocukları ancak yola çıkınca görüyor) | 24 tohumun 21'inde yıldız (16'sında ★★★); sağlamlık %72–85. Ara adımlar: yalnızca kamera (popülasyon 100) 24'ün 11'i, kamerasız popülasyon 200 24'ün 2'si |
| 7 | 6 tohumun 2'sinde yıldız (ort. 0,8) | 6 tohumun 5'inde yıldız (ort. 2,2; dördünde ★★★) |
| 8 | 4 tohumun 1'inde yıldız (ort. 0,5) | 4 tohumun 4'ünde yıldız (ort. 2,8) |

5–8. seviyeler tam temas kuralıyla (v0.3) ölçüldü; 1–4. seviyelerde yaya yok, değişmediler.

Oyuncu botu (19 Kasım 2026): 8 seviyenin hepsinde hazır kurulum kaldı ya da yalnızca ★ aldı. Bot sonuç ekranındaki ipucuna uyup tek bir değişiklikle yeniden eğitince her seviyede ★★★ aldı (ayrıntılar ölçüm raporunda).

Kalibrasyonda öğrenilenler:
- **Tam temas kuralında evrim yayalardan kaçmayı kendiliğinden öğrenir:** Çarpan arabanın denemesi bittiği için yaya cezasının büyüklüğü (200 ya da 10 000) öğrenilen davranışı değiştirmedi. Evrim arabaları puan sırasına göre seçiyor; çarpan araba ceza ne olursa olsun sona düşüyor. Bu yüzden 5. seviyenin eski dersi ("ceza çok büyük, araba hiç kalkmaz") evrimle gösterilemiyor; yeni ders fren mesafesi. Ceza dengesi dersi ödülün büyüklüğüne duyarlı yöntemlerle (PPO) ileride anlatılabilir.
- Tek bir yayanın etrafından 10 m genişliğindeki yolda kolayca dolaşılıyor; yayaların seviyeyi zorlaştırması için arabanın önüne çıkmaları (hızına ve ivmesine göre hesaplanan anda), grup hâlinde ya da kaldırımda bekleyip fırlamaları gerekti.
- Koniler ve yayalar aynı seviyede birlikte olunca bütçe içinde ne kamerasız ne kameralı araba sağlam sürebildi (sağlamlık %30–50). Yalnızca yaya varken kamera açık ara fark yarattı (%20'ye karşı %72). Bu yüzden 6. seviye "kalabalık okul caddesi" oldu.
- Gece seviyesinde kamera ne kadar iyi olursa olsun hızlı araba yayayı gördüğünde duramıyordu; ödüle eklenen hız sınırı kaydırıcısı seviyeyi geçilebilir yaptı ve gerçek bir ders verdi (görüş mesafesi ile fren mesafesi).
- 8. seviyede hazır kurulum, yayalar yalnızca belli zamanlarda geçerken bazen şansla ★★ alıyordu (4 tohumun 2'sinde). Tepkili yaya eklenince hiç yıldız alamıyor; çözüm 4 tohumun 4'ünde yıldız alıyor. Çözüm geçitlerde yaya beklediği için tur 77–104 sn sürüyor; bu yüzden deneme süresi 120 sn'ye, ★★ sınırı 90 sn'ye çıktı.
- **6. seviyede kameralı araba iki alışkanlıktan birini öğreniyordu:** çocuğu görünce sert fren (sağlam) ya da tam gazla direksiyon kırıp kaçmak (çoğu zaman çarpıyor ya da kenara savruluyor). Eğitimlerin yarısı kaçmayı öğreniyordu. Geçitlerin %40'ında çocuk çıkmadığı için hızlı araba eğitimde sık sık cezasız kalıyordu; sınav dünyasında ise üç geçidin üçünde de çocuk vardı (sağlamlık dünyalarında tur başına ortalama 1,6). Çocukların her geçitte ve ikişer üçer çıkması kaçmayı işe yaramaz yaptı; popülasyonun 200 olması frenlemeyi keşfeden arabanın çıkma olasılığını artırdı. İşe yaramayanlar: kamera menzili 40 m (32 sütunla), nesil başına 5 dünya, YAYA 1500 (arabalar geçide hiç varmamak için kenara çarpmayı öğrendi), yaya yakınında hız cezası, 40 nesil, 6 deneme sürüşü.
- **4. seviyede hazır kurulum zamanla güçlenmişti:** 5 ışınla eğitimlerin yarısında ★★ alıyordu (tur 33–35 sn); ders yalnızca üçüncü yıldızda görünüyordu. LIDAR açı dilimleriyle engeller ışınların arasından kaçmadığı için 5 ışın yetiyordu. 4 ışınla (tam önüne bakan ışın yok) hazır kurulum yeniden temkinli ve yavaş: ★ alıyor, ★★ alamıyor. Denenenler (12 tohum): 3 ışın her zaman ★ ama turlar 42–70 sn (gereğinden zayıf); 4 nöron, 15 m menzil ve 90° görüş karışık sonuç verdi (0, ★ ve ★★ bir arada).
- Tepkili yaya 5, 6 ve 7. seviyelerde de denendi. 6 ve 7'de çözümü de geçilmez yaptı (4 tohumun 1'i, 3 tohumun 1'i); 5'te kamerasız çözüm hiç geçemedi (yayayı kaldırımdaki duvardan ayıramıyor, bu 6. seviyenin dersi). Bu seviyelerde hazır kurulum zaten tutarlı biçimde kalıyordu; tepkili yaya yalnızca 8. seviyede.

## 8b. Keşif akışı ve birikimli garaj (22 Kasım 2026)

[Öğrenme denetiminden](ogrenme-denetimi.md) sonra: ilk eğitim hazır kurulumla, ipuçları üç kademeli, metinler cevabı söylemiyor (bütün akademilerde). Sürüş Akademisi'nin üçüncü yıldızları zaten ustalık türündeydi (en çok 8 ya da 12 nesil, en çok 5 ışın, hiç görmediği dünyalar, iki kat gürültü); değişmediler. Değişen:

- **Kamera 5. seviyede açılıyor** (önce 6. seviyede yeni açılan tek seçenekti ve dersin cevabıydı). 5. seviyenin kartı çocukları ve kamerayı birlikte tanıtıyor; 6. seviyenin kartı artık kaldırımda bekleyen çocukları anlatıyor. 5. seviyede kamera ikinci bir doğru yol: ışınları 6'ya indirip 16 sütunluk kamera eklemek de "zamanında görmek" demek. Kamerayı kullanan oyuncu için 5. seviyede ayrı bir yaya ipucu var; LIDAR'la ★★ alan oyuncunun ustalık ipucu kamerayı öneriyor.
- **Yeniden ölçüm** (16 tohum, bütçenin tamamı):

| Seviye | Kurulum | Sonuç |
|---|---|---|
| 1–3 | örnek çözüm | 16'da 16 ★★ (2. seviyede 15 ★★, 1 ★); ★★★ için erken sınav ya da en çok 5 ışın gerekiyor |
| 4 Yol Çalışması | hazır kurulum | 13 × ★, 3 × 0 ★ |
| | yalnızca ışını 15'e çıkarmak | 11 × ★★★, 2 × ★★, 3 × ★ |
| | örnek çözüm | 11 × ★★★, 2 × ★★, 1 × ★, 2 × 0 ★ |
| 5 Yaya Geçidi | hazır kurulum | 1 × ★, 15 × 0 ★ |
| | menzil 30 m (örnek çözüm) | 6 × ★★★, 4 × ★★, 6 × 0 ★ |
| | 6 ışın + 16 sütunluk kamera (menzil 10 m) | 12 × ★★★, 2 × ★★, 2 × 0 ★ |
| | 4 ışın + 24 sütunluk kamera | 8 × ★★★, 2 × ★★, 1 × ★, 5 × 0 ★ |
| | 6 ışın + 16 sütunluk kamera + menzil 30 m | 16 × ★★★ |
| 6 Okul Caddesi | hazır kurulum | 16 × 0 ★ |
| | yalnızca kamera (popülasyon 100) | 5 × ★★★, 2 × ★★, 9 × 0 ★ |
| | örnek çözüm (kamera + popülasyon 200) | 10 × ★★★, 4 × ★★, 2 × 0 ★ |
| 7 Gece Sürüşü | hazır kurulum | 3 × ★★★, 3 × ★★, 10 × 0 ★ |
| | örnek çözüm | 10 × ★★★, 2 × ★★, 1 × ★, 3 × 0 ★ |
| 8 Şehir Turu | hazır kurulum | 2 × ★★★, 4 × ★★, 10 × 0 ★ |
| | örnek çözüm | 8 × ★★★, 7 × ★★, 1 × 0 ★ |

  Ham çıktılar: `reports/olcum/surus_akademi/ustalik/`.
- **Bilinen:** 4–8. seviyelerde hatayı düzelten kurulum üçüncü yıldızı da çoğu zaman alıyor (16'da 8–11); bu seviyelerin ustalığı hiç görmediği dünyalarda da sürmek, bunu düz çözüm de çoğunlukla başarıyor. 5. seviyede menzil tek başına güvenilir değil (16'da 10 ★ ve üstü); kamera ile menzil birlikte 16'da 16.

## 9. Bilinen eksikler ve sıradakiler

- **6. seviyede doğru kurulumla da yaklaşık 8 eğitimden biri kalıyor** (24'te 3): Araba frenlemek yerine kaçmayı öğreniyor. Kameralı araba için ipucu ayrı ("popülasyonu büyüt, yeniden eğit"), ama oyuncu bazen ikinci kez eğitmek zorunda kalabilir.
- "Yaya cezası ve ödül dengesi" dersi evrimle gösterilemiyor (Bölüm 8); PPO garaja gelince yeniden düşünülecek.
- Park etmiş aracın arkasından çıkan çocuk (geçit dışında tepkili yaya) henüz yok.
- Arabanın çarpışma biçimi iki daire (ön ve arka); görünen kutunun köşeleri dairelerin biraz dışında kalıyor. Yayanın görünen boyutu çarpışma boyutuyla aynı, ama köşeden sıyıran bir temas sayılmayabilir.
- Gerçekçi görünümde eksikler: dokular sıkıştırılmadan yükleniyor (görüntü belleği yüksek); yayaların yürüyüşü basit (diz bükülmüyor); Car Concept bir konsept spor araba (şehirde gerçek bir sedan daha inandırıcı olurdu; brandalı araba park etmiş araçlara karıştı).
- Garajda PPO, haritada "Ajanlarım" ve "Ayarlar" henüz yok.
- Eski kabuk ("Serbest sürüş") hâlâ eski arayüzle; akademiye dönüş düğmesi var.
- Oyuncu denemesi: önce ilk üç seviye, sonra kalanlar; tempo, metinler ve zorluk buna göre ayarlanacak.

## 10. Nasıl çalıştırılır

```bash
cd core && cargo build --release -p nnsim-godot
```

```bash
godot --path shell
```

Ölçüm (seviye kalibrasyonu):

```bash
cd core && cargo run --release -p nnsim-bench -- akademi --level akademi_06 --setup solution --seeds 6 --robust 20
```

Ölçüm aracının inceleme seçenekleri: `--trace N` (sınav sürücüsünün tur atamadığı dünyalarda son 6 saniye: hız, gaz, kameranın gördüğü yaya, en yakın yaya), `--trace-ok 1` (başarılı sürüşlerde de, yalnızca yaya yakınken), `--trace-exam 1` (sınav dünyası), `--events 1` (sınav, deneme ve sağlamlık dünyalarının ilk turundaki tepkili yaya olayları).

Komut satırı kısayolları (test için): `godot --path shell -- --screen=training --level=akademi_06 --setup=solution --warmup=4 --unlock-all`. Ekranlar: `map`, `briefing`, `garage`, `training`, `exam`, `result`, `manual`. Diğer seçenekler: `--speed-index=0..4`, `--cam=0..3` (takip, genel, üstten, yandan), `--size=1280x720`, `--screenshot=dosya.png --shot-delay=4`, `--no-save` (oyuncunun ilerlemesini ne okur ne yazar; denetim koşuları için).

Oyuncu botu (oyun denemesi): `godot --path shell -- --no-save --unlock-all --bot=akademi_06 --bot-shots=/klasör`. Bot düğmelere gerçek fare tıklamasıyla basar (üstünü bir panel kapatıyorsa tıklama o panele gider, devre dışı düğmeye basamaz), kaydırıcıları sürükler, her adımda ekran görüntüsü alır ve ekrandaki yazıları standart çıktıya döker. Senaryo: haritada seviyeyi seç, brifing ve tahmin, garaj, hazır kurulumla eğitim (5 sn gerçek zamanlı, sonra Hızlı ileri), sınav, sonuç; üç yıldız alana dek (en çok 4 eğitim) sonuç ekranındaki ipucuna uyar: kamera ekler, ışını bütçeye sığdığı kadar artırır, menzili uzatır, popülasyonu en yükseğe çıkarır, nöron ekler, hız sınırı koyar ya da yalnızca yeniden eğitir. `--bot=hepsi` her seviyenin yalnızca hazır kurulumunu dener ve sonuç ile ipucu özetini yazar (`shell/academy/bot.gd`).
