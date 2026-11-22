# Uçuş Akademisi (Hangar): ikinci ortam

**Sürüm:** v0.1 · **Tarih:** 19 Kasım 2026 · **Durum:** uygulandı; oynanmayı bekliyor · **Bağlı belgeler:** [Oyun planı](oyun-plani.md) (Bölüm 5.2 Hava araçları, 15 Yol haritası) · [Yarış tasarımı](yaris-tasarimi.md) · [Teknik tasarım](teknik-tasarim.md) · [Ölçüm raporu](../reports/olcum-faz1.md)

## 1. Neden bu belge

Oyun planının ikinci dikey dilimi "Hangar": hava araçları. Sürüş Akademisi'nden sonraki ortam olarak drone seçildi: çekirdekte uçuş modeli vardı (dördüncü kilometre taşı: kapı parkurunu 3,7 saniyelik eğitimle öğreniyordu), görsel olarak etkileyici, ve oyuncuya yeni bir öğrenme yöntemi tanıtmak için uygun.

İki akademinin farkı yöntemde:

- **Sürüş Akademisi evrimle öğretir** (genetik algoritma): her arabanın kendi beyni var, iyi sürenler bir sonraki nesle kalır.
- **Uçuş Akademisi pekiştirmeli öğrenmeyle öğretir** (PPO): tek bir beyin var, aynı anda uçan 16–64 drone onun "deneme kopyaları". Her turda her drone 128 adım (2,56 sn) uçar; toplanan deneyimle beyin güncellenir. Ekrandaki "Tur" PPO'nun bir güncellemesidir.

Bu yüzden Uçuş Akademisi'nin dersleri yöntemin kendisine dair: ödülün şekli (seyrek ya da yol gösteren), öğrenme hızı (hiperparametre), deneyim miktarı (paralel drone sayısı), eğitimde çeşitlilik (rüzgâr) ve enerji ile hız dengesi.

## 2. Drone ve dünya

- **Fizik:** 0,8 kg, itki/ağırlık 3, CTBR denetimi (toplam itki ve üç eksende dönüş hızı; içteki hız denetleyicisi motorları ayarlar), 50 Hz denetim, doğrusal hava sürtünmesi. Kaynak: `core/nnsim-physics/src/drone.rs`.
- **Rüzgâr:** ortalama rüzgâr ve esinti. Esinti, her denemede rastgele evreyle başlayan, yönü yavaşça dönen iki dalganın toplamı; tohumla belirli (aynı tohum aynı rüzgâr). Sürtünme drone'un havaya göre hızına etki eder.
- **Pil:** itkinin gücü itki oranının karesiyle, hava direncinin gücü hızın küpüyle artar (0,06 W/(m/s)³). Pil bitince motorlar durur. Bu yüzden hem tam gaz uçmak hem de çok yavaş uçmak (havada asılı kalmanın gücü 40 W) pili bitirir; en verimli hız yaklaşık 8 m/s.
- **Kapılar:** kare (açıklık 2,0–2,5 m) ve çerçeveli: çerçeveye çarpmak kaza. Kapıdan geçiş, kapının düzlemini açıklığın içinden doğru yönde kesmektir.
- **Engeller:** dikey silindir (ağaç, direk; orman seviyesinde çamlar taç yarıçapıyla, 2,4 m); çarpışma yarıçapı drone'un 0,25 m'lik gövdesiyle birlikte. Bir engelin her denemede yer değiştirmesi seçilebilir (`jitter_m`).
- **Gözlem (18):** sıradaki ve ondan sonraki kapının (asılı kalmada hedef noktanın) gövde eksenindeki konumu, sıradaki kapının yönü, gövde eksenindeki hız, "yukarı" yönü, açısal hız (pusula ve uçuş bilgisayarı). İsteğe bağlı **mesafe sensörü**: drone'un önünde 120°'lik yelpaze hâlinde yatay ışınlar ve yere bakan yükseklik ölçer.
- **Bitiş nedenleri:** yere çarptı, ağaca çarptı, kapı çerçevesine çarptı, parkurdan uzaklaştı (sıradaki hedeften 40 m), pili bitti, süre doldu, parkuru bitirdi.
- **Ödül alanları** (ödül dilinde `s.` ile): `gate_progress`, `gate_passed`, `gates_passed`, `finished`, `laps`, `crashed`, `hit_obstacle`, `hit_frame`, `target_dist`, `inside`, `obstacle_dist`, `speed`, `height`, `tilt`, `angular_rate_sq`, `thrust`, `energy`, `battery`, `wind_speed`, `lap_time`, `time_alive`, `dt`.

## 3. Seviyeler

| # | Seviye | Kavram | Başlangıç kurulumu (kalır ya da ★) | İpucu → çözüm | Yıldızlar | Bütçe |
|---|---|---|---|---|---|---|
| 1 | Havada Kal | Ödül davranışı belirler | "Havada kal" ödülü: drone havada kalır ama hedeften metrelerce uzakta (★) | ödülü "Hedefte asılı kal" yap | 15 sn düşmeden · hedefin içinde ≥ 8 sn · ustalık: en çok 16 nöronlu beyin | 40 tur |
| 2 | İlk Kapılar | Seyrek ödül, yol gösteren ödül | "Yalnızca kapı" ödülü: drone ilk kapıyı bulamaz (0 ★) | ödülü "Kapıya yaklaş" yap | 1 kapı · 3 kapı · ustalık: ≤ 3 sn | 60 tur |
| 3 | Halka Turu | Öğrenme hızı (hiperparametre) | öğrenme hızı "Yavaş": bütçe bitmeden turu kapatamaz (0 ★) | öğrenme hızını "Hızlı" yap | turu bitir · ≤ 9 sn · ustalık: en çok 45 turluk eğitim | 60 tur |
| 4 | Rüzgârlı Tepe | Çeşitlilikle eğitmek (dayanıklılık) | sakin havada eğitim, sınav esintili (yarı yarıya kalır) | "Eğitimde rüzgâr"ı aç | rüzgârda bitir · ≤ 16 sn · ustalık: en çok 60 turluk eğitim | 80 tur |
| 5 | Orman Slalomu | Deneyim miktarı: paralel drone sayısı | 16 drone: beyin yeterince deneyim toplayamaz (0 ★) | drone sayısını 64 yap | bitir · ≤ 14 sn · ustalık: ≤ 5,5 sn | 100 tur |
| 6 | Pil Yarışı | Verimlilik: hız ile enerji dengesi | büyük zaman cezası: tam gaz, pil ikinci turda biter (★) | ödülü "Verimli yarış" yap, öğrenme hızını "Hızlı", enerji cezasını 0,010 | 1 tur · 2 tur · ustalık: 2 tur ve pilin ≥ %35'i | 70 tur |

Her seviyenin hikâyesi, yeni özelliği, tahmin sorusu, ipuçları ve ödül seçenekleri `content/ucus/ucus_0N.json` dosyasında; parkurlar `content/courses/ucus_*.json`, ödüller `content/rewards/ucus_*.py`.

**Sınav:** eğitim boyunca her turdan sonraki deneme uçuşlarının en iyisini yapan beyin, sınav parkurunda (sınav rüzgârıyla, gürültüsüz) bir kez uçar. Yıldız koşulları sınav ölçülerine bakar (`survived`, `gates`, `laps`, `lap_time`, `finish_time`, `hover_inside`, `hover_err`, `battery_left`, `rays`, `drones`, `neurons`, `rounds`: sınava girilene kadar eğitilen tur). İpucu önce bitiş nedenine, sonra duruma ("drift", "few_gates", "third", "slow") ve kuruluma (rüzgâr açık mı, mesafe sensörü var mı) göre seçilir.

## 3b. Keşfettiren akış ve ustalık yıldızları (22 Kasım 2026)

[Öğrenme denetiminin](ogrenme-denetimi.md) ikinci adımı, [Uzay Üssü'nün pilotundan](uzay-tasarimi.md) sonra:

- **İlk eğitim olduğu gibi, ipuçları kademeli, metinler cevabı söylemiyor** (bütün akademilerde; ayrıntı denetim belgesinde).
- **Birikimli garaj.** "Eğitimde rüzgâr" anahtarı 3. seviyeden itibaren garajda kalıyor; 4. seviyede artık yeni değil. 3, 5 ve 6. seviyelerde yalnızca eğitim rüzgârı var, sınav sakin: anahtar bir bedel (daha zor eğitim) ile fayda (rüzgâra alışkın beyin) arasında seçim. Açılınca eğitimler yine bitiriyor: 3. seviyede 8'de 7, 5. ve 6. seviyede 8'de 6.
- **Ustalık yıldızı.** Üçüncü yıldız hatayı düzeltmekle değil, düşünerek bir şeyi değiştirmekle geliyor. "Düz çözüm" seviyenin çözüm kurulumu; sayılar bütçenin tamamını eğiten eğitimlerden (8–24 tohum):

| Seviye | Ustalık (★★★) | Düz çözüm | Ustalık ayarıyla ★★★ |
|---|---|---|---|
| 1 Havada Kal | aynısını en çok 16 nöronlu beyinle (başlangıç beyni artık 2 × 32) | 0/16 | tek katman × 16: 18/24 (2 × 8: 6/8) |
| 2 İlk Kapılar | parkuru 3 sn'den kısa bitir | 5/16 | "Geçen her saniyenin cezası" 2: 11/16 (0,5: 10/16; 1: 9/16) |
| 3 Halka Turu | aynısını en çok 45 turluk eğitimle | 0/16 (60 tur) | 45. turda "Sınava geç": 11/16 (40: 5/8; 50: 6/8) |
| 4 Rüzgârlı Tepe | aynısını en çok 60 turluk eğitimle | 0/24 (80 tur) | 60. turda: 11/24; düz çözüm de rüzgârda ancak 15/24 bitiriyor |
| 5 Orman Slalomu | parkuru 5,5 sn'den kısa bitir | 0/16 | öğrenme hızı "Hızlı": 11/16 (3. seviyenin dersi ormanda) |
| 6 Pil Yarışı | 2 tur ve pilin en az %35'i | 3/16 | enerji cezası 0,03: 10/16 (0,02: 7/16; 0,04: 9/16) |

  Sonuç ekranı 2–6. seviyelerde ustalık ölçüsünün düz çözümle yapılan eğitimlerdeki dağılımını (`goals.histogram`) oyuncunun sonucuyla gösteriyor. Ustalık ipucu ("third") iki yıldızda bitiş nedeninden sonra, "yavaş" ve "hedefte değil" ipuçlarından önce geliyor.

  Denenip alınmayanlar: 1. seviyede hassasiyet (ortalama sapma; "Hedeften uzaklık" kaydırıcısı 2'de ayırmadı, 4'te drone'lar yere iniyor: puanı yere inerek kurtarmak bir ödül istismarı); 2. seviyede erken sınav (20 turda 2/8); 3. seviyede zaman cezasıyla hız (ayırmadı); 4. seviyede küçük beyin (2 × 16: 0/8), zaman cezası 2–3 (öğrenmeyi bozdu), "Hızlı" öğrenmeyle hız (≤ 6 sn: 11/24, düz çözüm 4/24) ve 40–50 turda sınav (0–2/8); 5. seviyede erken sınav (50–60 turda 1/8), 32 drone (4/8), 2 × 64 beyin (≤ 5,5 sn: 4/8); 6. seviyede zaman cezası (ödülde yok).

## 4. Kalibrasyon

Ölçüm aracı: `nnsim-bench ucus --level ucus_0N --setup garage|solution --seeds 4` (her tohumda eğitir, sınava sokar). Sonuçlar Bölüm 4a'da ve ölçüm raporunda.

### 4a. Sonuçlar (Apple M4 Pro)

İlk kalibrasyon (19 Kasım 2026, eski üçüncü yıldızlarla; ustalık kalibrasyonu Bölüm 3b'de). Her satır dört tohum; eğitim süresi bütçenin tamamı, Hızlı ileri kipinde (64 drone).

| Seviye | Başlangıç kurulumu | Çözüm | Eğitim |
|---|---|---|---|
| 1 Havada Kal | 4 × ★ (havada kalıyor, hedeften 4–7 m sapma) | 4 × ★★★ (sapma 0,12–0,14 m) | 2,6 sn |
| 2 İlk Kapılar | 3 × 0 ★, 1 × ★ | 3 × ★★★ (2,4–6,5 sn), 1 × ★ (çerçeve) | 3,9 sn |
| 3 Halka Turu | 3 × 0 ★ (çerçeveye çarpıyor), 1 × ★ | 4 × ★★★ (tur 6,2–6,8 sn) | 3,7 sn |
| 4 Rüzgârlı Tepe | 2 × 0 ★, 2 × ★★★ | 4 × ★★★ (5,2–6,7 sn) | 7,8 sn |
| 5 Orman Slalomu | 4 × 0 ★ | 2 × ★★★ (6,9–8,6 sn), 1 × ★★, 1 × 0 ★ (çerçeve) | 9,4 sn |
| 6 Pil Yarışı | 4 × ★ (pil ikinci turda bitiyor) | 4 × ★★★ (pilin %17–27'si kaldı) | 10,9 sn |

İzleme kipinde (1× = gerçek zaman) bir tur 2,56 sn sürer: 1. seviyenin 40 turu 1,7 dk, 5. seviyenin 100 turu 4,3 dk. Hızlı ileri bunu saniyelere indirir.

### 4b. Kalibrasyondan öğrenilenler

- **Yol gösteren ödül şart.** Asılı kalmada "yakınlığa göre küçük puan" yetmedi (hedefe 2–5 m sapma); "yaklaşma (m başına) + uzaklık cezası + içindeyken ek puan" ile dört tohumun dördü 0,12–0,14 m sapmayla üç yıldız aldı.
- **Öğrenme hızı 1e-3** (Orta) bu görevlerde 3e-4'ten çok daha iyi; 3e-4 (Yavaş) halka parkurunu bütçede çoğu kez bitiremiyor. 2e-3 (Hızlı) halkada dört tohumun dördünde 6,2–6,8 sn'lik tur.
- **Rüzgâr:** ortalama 2,2 m/s ve 3 m/s esintide rüzgârla eğitilen drone da kaldı; 1,3 m/s ve 1,6 m/s esintide rüzgârla eğitilen dört tohumun dördü geçiyor, sakin havada eğitilenlerin yarısı kalıyor.
- **Pil:** ilk enerji modelinde (yalnızca itki) hızlı uçmak daha az enerji harcıyordu (havada kalmanın gücü süreyle birikiyor), yani "yavaş uçarak pil biriktir" dersi işlemezdi. Hava direncinin gücü (hızın küpü) eklenince en verimli hız 8 m/s civarına indi. Enerji cezası 0,15'ken drone "hiç uçmamak en ucuzu" diyerek kendini yere bıraktı (ödül hackleme); ceza 0,008'e inip çarpma cezası 30'a çıkınca dengelendi.
- **Mesafe sensörü dersi şimdilik yok.** Orman seviyesi ilk olarak "kapıların arasındaki ağaçları görmek için sensör" dersiydi. Ağaçlar sabitken de, her denemede yer değiştirirken de, sensörle de sensörsüz de PPO 100–220 turda ağaçlardan sakınmayı güvenilir biçimde öğrenemedi (dört tohumun en çok biri). Işınları drone'un önüne yelpaze gibi toplamak, ağaca yakınlık cezası ve hız sınırı da yetmedi; sensörsüz drone bazen daha iyi bile yaptı. Seviye "paralel deneyim" dersine çevrildi (16 drone dört tohumun dördünde kalıyor, 64 drone dördünde üç yıldız). Bütçe 200 tura çıkınca (1× hızda 8,5 dk) fark görünmeye başlıyor: 8 ışınlı drone üç tohumun ikisinde, sensörsüz drone birinde parkuru bitirdi. Ders için yeterince güvenilir değil. Mesafe sensörü çekirdekte ve garajda duruyor; engelden kaçınma dersi müfredatla (önce ağaçsız, sonra seyrek, sonra sık orman) ya da daha yavaş bir drone'la ileride.
- **Bitiş "kayboldu"dan önce sayılır:** düz parkurda son kapıdan sonra sıradaki hedef (ilk kapı) 40 m'den uzakta kalıyordu ve parkuru bitiren drone "parkurdan uzaklaştı" diye bitiyordu.

## 5. Görünüm

- **Saha:** pistsiz geniş çayır (Sürüş Akademisi'nin arazi gölgelendiricisi ve uzak ormanlık tepeleri), ağaç kümeleri, çalılar ve rüzgârda salınan çimen; seviyenin saatine göre HDRI gökyüzü (sabah çayırı, öğle, tepe, gün batımı).
- **Kapılar:** yarış kapısı çerçevesi ve iki ayak, LED şeritleri (sıradaki kapı yeşil), güvenlik ağları, bayraklar, kalkış pisti. Orman seviyesinde ağaçlar çam modeliyle çizilir.
- **Drone:** 7 inçlik yarış drone'u (Blender'da üretildi, `tools/blender/drone_varliklari.py`): izlenen drone ayrıntılı (10,7 bin üçgen) ve dört pervanesi dönüyor (hızlıyken bulanık disk); kalabalık sade modelle (984 üçgen).
- **Kameralar:** takip, genel bakış, drone'un kamerası (FPV, 25° yukarı eğik), yandan.
- **Ekranlar:** harita (Sürüş / Uçuş Akademisi seçimi), brifing, garaj (mesafe sensörü yalnızca seviye izin veriyorsa; yoksa "drone'un gözü" önizlemesi), eğitim (drone'un gözü: yapay ufuk, pusula, yükseklik, pil; beynin kararı: itki, yatış, yunuslama, sapma; ödül terimleri; turlara göre deneme uçuşları; anlatıcı), sınav ve sonuç. Turun sonundaki PPO güncellemesi arka planda yapılır: görüntü donmaz. Kod: `shell/academy/ucus_*.gd`.
- **Ekran görüntüleri:** `reports/ekran/ucus_harita.png`, `ucus_fpv.png`, `ucus_genel.png`, `ucus_yandan.png`, `ucus_sonuc.png`, `drone_onizleme.png`.

## 6. Bilinen eksikler

- Mesafe sensörünün dersi yok (Bölüm 4b).
- **4. seviye (Rüzgârlı Tepe) gürültülü:** doğru kurulum (eğitimde rüzgâr) rüzgârlı sınavı 24 eğitimin 15'inde geçiyor, başlangıç kurulumu 16'nın 4'ünde; ustalık (en çok 60 tur) 24'te 11. Ders yalnızca 80 turluk bütçede görünüyor: bütçe 120 tur olunca rüzgârsız eğitilen başlangıç kurulumu da 16'da 13 bitiriyor (rüzgârla eğitilen 16'da 11). Daha sert bir sınav rüzgârı ya da rüzgâr yönünün değiştiği bir sınav dersi sağlamlaştırabilir; denenmedi.
- Orman seviyesinde çayırın bitki örtüsü yüzünden takip ve FPV kamerasında zaman zaman bir saniyelik kare düşüşü (Ultra'da 45–60).
- Hangar'ın ikinci aracı, pervaneli uçak, artık kendi akademisinde: [Uçak Akademisi](ucak-tasarimi.md) (21 Kasım 2026).
