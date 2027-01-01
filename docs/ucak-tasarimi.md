# Uçak Akademisi: üçüncü ortam

**Sürüm:** v0.1 · **Tarih:** 21 Kasım 2026 · **Durum:** uygulandı; oynanmayı bekliyor · **Bağlı belgeler:** [Oyun planı](oyun-plani.md) (Bölüm 5.2 Hava araçları) · [Uçuş tasarımı](ucus-tasarimi.md) · [Yarış tasarımı](yaris-tasarimi.md) · [Teknik tasarım](teknik-tasarim.md) · [Ölçüm raporu](../reports/olcum-faz1.md)

## 1. Neden bu belge

Hangar'ın ikinci aracı pervaneli eğitim uçağı. Çekirdekte uçağın fiziği beşinci kilometre taşından beri vardı (PPO pistten kalkıp üç rota noktasına varmayı medyan 19 saniyelik eğitimle öğreniyordu), ölçümde de üç ödül hackleme dersi çıkmıştı: taksi yapan, durmadan tırmanan ve hiç kalkmayan uçak. Uçak Akademisi bu dersleri ve yeni bir görevi, inişi, oyuna taşır.

Uçuş Akademisi gibi pekiştirmeli öğrenmeyle (PPO) öğretir: tek bir beyin var, aynı anda uçan 64 uçak onun deneme kopyaları. Bir tur, her uçağın 128 adımlık (5,12 sn) uçuşu ve ardından bir PPO güncellemesidir. Turdan sonra beyin gürültüsüz bir deneme uçuşu yapar; en iyi deneme uçuşunu yapan beyin sınava girer.

Dersler drone'dan farklı: drone akademisi ödülün şeklini (seyrek ya da yol gösteren), öğrenme hızını, rüzgârla eğitmeyi, paralel deneyimi ve enerji dengesini öğretiyordu. Uçak akademisi **ödül tasarımının tuzaklarını** (ödül açığı, ceza dozu, baskın yardımcı terim, hızı ödüllendirmek) ve **eğitimi kolaylaştıran iki yöntemi** (müfredat, eğitimde çeşitlilik) öğretir.

## 2. Uçak ve dünya

- **Fizik** (`core/nnsim-physics/src/plane.rs`): 900 kg'lık, yüksek kanatlı, tek motorlu eğitim uçağı (Cessna 172 sınıfı); 6 serbestlik dereceli rijit cisim, yüzey başına aerodinamik (iki kanat yarısı, yatay ve dikey kuyruk), stall 27 m/s, düz uçuşta en çok 62 m/s, üç tekerlekli iniş takımı (yay-sönümleyici, burun tekerleği istikamet dümeniyle döner). Kaza: burun ya da pervane yere değerse, kanat ucu yere değerse, tekerlek yere 5 m/s'den hızlı vurursa.
- **Bu sürümde eklenenler:** rüzgâr (yalnızca aerodinamiği etkiler: yüzeyler havaya göre hızı, tekerlekler yere göre hızı görür) ve ana tekerleklerde fren (`step_plane_ext`). Rüzgâr ve fren yokken sonuç eskisiyle bit düzeyinde aynı; uçak determinizm özeti değişmedi (`6a6e86b4e14d6cf9`).
- **Üç görev** (`core/nnsim-envs/src/plane_env.rs`):
  - **Rota:** uçak pistin başında durur, kalkar ve rota noktalarına sırayla uçar. Rota noktası bir küredir (yarıçap 40–45 m). İstenen sayıda noktaya varınca uçuş başarıyla biter.
  - **İniş:** uçak son yaklaşmada, 3°'lik süzülüş yolunun üstünde, pistteki nişan noktasının 1 km gerisinde ve 52 m yüksekte, 33 m/s ile başlar. Piste teker koymalı, frenlemeli ve pistte durmalı (üç teker yerde, yer hızı 3 m/s'nin altında). Pistin dışında yere değmek de kaza sayılır. Gaz kolu yarının altındayken ana tekerlekler frenlenir: gaz kolu ne kadar geride ise fren o kadar güçlü. İniş pisti 45 m genişliğinde.
  - **Meydan turu** (8. seviye): ikisini birleştirir. Uçak pistin başından kalkar, altı noktadan geçip meydanın çevresini dolaşır ve aynı piste inip durur; hepsini tek beyin yapar. Son noktayı geçince (`on_final`) hedef pistteki nişan noktası olur, frenler ve iniş göstergeleri çalışmaya başlar.
- **Gözlem:** rotada 20 sayı: sıradaki ve ondan sonraki hedefin gövde eksenindeki yönü ve uzaklığı, gövde eksenindeki hız, "yukarı" yönü, açısal hız, irtifa, motor gücü, tekerlekler yerde mi. İnişte 25: hedefler pistteki nişan noktası ve pistin sonu; ayrıca yere yakınken hassas irtifa (radar altimetre, 0–20 m), dikey hız ve aletli iniş sisteminin (ILS) göstergeleri (pist ekseninden yana sapma, süzülüş yolundan sapma, burnun pist yönünden sapması). Meydan turunda 26: inişin girdileri ve "son yaklaşmadayım" bilgisi; ILS göstergeleri o ana kadar sıfır.
- **Eylem (4):** irtifa dümeni, kanatçık, istikamet dümeni, gaz (−1…1).
- **Bitiş nedenleri:** burnu yere vurdu, kanat ucu yere değdi, sert indi, rotadan uzaklaştı, pistin dışına çıktı, süre doldu; başarı: rotayı bitirdi, piste indi ve durdu.
- **Ödül alanları** (ödül dilinde `s.` ile): `airspeed`, `ground_speed`, `angle_of_attack`, `sideslip`, `altitude`, `vertical_speed`, `pitch`, `roll`, `throttle`, `on_ground`, `on_runway`, `stalled`, `tail_strike`, `crashed`, `on_final`, `waypoint_rel_pos`, `waypoint_distance`, `waypoint_progress`, `waypoint_reached`, `waypoints_reached`, `finished`, `centerline`, `heading_error`, `aim_distance`, `glide_error`, `touchdown`, `touchdown_sink`, `landed`, `off_runway`, `wind_speed`, `angular_rate_sq`, `time_alive`, `dt`.

## 3. Seviyeler

| # | Seviye | Kavram | Başlangıç kurulumu | Çözüm | Yıldızlar | Bütçe |
|---|---|---|---|---|---|---|
| 1 | İlk Kalkış | Ödül açığı: ajan ödülün dediğini yapar, kastettiğini değil | "Noktaya yaklaş" ödülü: uçak pistte ve çimde, noktanın altına kadar taksi yapar | ödülü "Kalk ve uç" yap | pistin bitiminden önce havalan ve düşme · 80 m'deki noktaya var · ustalık: en çok 50 turluk eğitim | 100 tur |
| 2 | Sağa Dönüş | Ceza dozu: büyük ceza denemeyi öldürür | kaza cezası 50: uçak kalkmaya korkar, pistte uzun koşup geç kalkar ya da hiç kalkmaz | kaza cezasını 2 yap | aynı ilk iki yıldız, nokta pistin ilerisinde, biraz sağda · ustalık: en çok 32 nöronlu beyin | 100 tur |
| 3 | Üçgen Rota | Müfredat: zor görevi kolay parçalardan öğretmek | müfredat kapalı: uçaklar havada çok az kalıyor, üçgeni bitiremiyor | müfredatı aç (%50 havada başlat) | ilk nokta · üçgeni bitir · ustalık: en çok %25 müfredat | 200 tur |
| 4 | Tepe ve Vadi | Yardımcı ödül asıl hedefin önüne geçerse | "Tırman ve uç" ödülü: uçak durmadan tırmanır, noktaların üstünden geçer | ödülü "Rotayı izle" yap | iki nokta · rotayı bitir · ustalık: en çok 120 turluk eğitim | 200 tur |
| 5 | İlk İniş | Hızı ödüllendirirsen ajan acele eder | "Piste yaklaş" ödülü: uçak hızlanır, piste erken ve sert değer | ödülü "Süzülüş yolu" yap | in ve dur · yumuşak teker koy (≤ 2 m/s) · ustalık: nişan noktasının 150 m yakınında, eksene 2 m'den yakın | 200 tur |
| 6 | Zor Yaklaşma | Eğitimde çeşitlilik: sınav eğitimdekinden farklı olabilir | eğitim yaklaşmaları hep pistin hizasından: sınavda pistin 45 m solundan gelen uçak pistin yanına iner | "Çeşitli yaklaşmalar"ı aç | in ve dur · yumuşak teker koy · ustalık: nişan noktasına 30 m'den yakın | 250 tur |
| 8 | Meydan Turu | Başlangıç yerleri: ajan varamadığı yeri öğrenemez | bütün eğitim uçuşları pist başından: uçak altı noktayı geçiyor ama inişi bilmiyor | uçuşların bir kısmını rotanın ortasından, bir kısmını son yaklaşmadan başlat (paylar 1 / 2 / 1) | üç nokta · turu tamamla, in ve dur · ustalık: en çok iki başlangıç yeri | 500 tur |

Her seviyenin hikâyesi, yeni özelliği, tahmin sorusu, ipuçları ve ödül seçenekleri `content/ucak/ucak_0N.json` dosyasında; rotalar `content/routes/ucak_*.json`, ödüller `content/rewards/ucak_*.py`.

**Garaj:** beyin (katman ve nöron), paralel uçak sayısı, öğrenme hızı, ödül ve kaydırıcıları; seviye izin veriyorsa müfredat oranı (rotada eğitim uçuşlarının bir kısmı kalkıştan hemen sonra havada, inişte piste yakın başlar), çeşitli yaklaşmalar, eğitimde rüzgâr ve keşif (eğitimin başındaki eylem gürültüsü). Garaj birikimli: müfredat ve keşif 3. seviyede birlikte tanıtılır (başlangıç kurulumunda müfredat kapalı; keşif bir yanıltıcı seçenek), 4–6. seviyelerde müfredat %50 açık gelir; "Çeşitli yaklaşmalar" 5. seviyede açılır (orada açık gelir), 6. seviyede artık yeni değildir.

**Sınav:** eğitim boyunca deneme uçuşlarının en iyisini yapan beyin, sınav rotasında (inişte sınav yaklaşmasından), gürültüsüz bir kez uçar. Deneme uçuşları sınav gibi baştan başlar (müfredat ve çeşitlilik yalnızca eğitim uçuşlarında). Yıldız koşulları sınav ölçülerine bakar (`liftoff_on_runway`, `survived`, `waypoints`, `finished`, `finish_time`, `max_altitude`, `landed`, `touchdown_sink`, `touchdown_error`, `centerline`, `planes`, `neurons`, `rounds`: sınava girilene kadar eğitilen tur, `curriculum`: müfredatın payı, `start_places`: meydan turunda payı 0 olmayan başlangıç yerlerinin sayısı). İpucu önce bitiş nedenine, sonra duruma (iki yıldızda "third"; sonra "taxi", "coward", "climb", "few_waypoints", "no_touchdown", "hard", "short", "long", "offset", "slow") ve kuruluma (ödül dosyası, müfredat, çeşitlilik) göre seçilir.

## 3b. Keşfettiren akış ve ustalık yıldızları (22 Kasım 2026)

[Öğrenme denetiminin](ogrenme-denetimi.md) ikinci adımı, [Uzay Üssü'nün pilotundan](uzay-tasarimi.md) sonra:

- **Birikimli garaj.** Müfredat ve keşif 3. seviyede birlikte açılıyor; keşif çözüm değil (başlangıç kurulumu "Çok" keşifle de üçgeni 8'de 0 bitiriyor). "Çeşitli yaklaşmalar" 6. yerine 5. seviyede açılıyor: orada açık geliyor, kapatmak inişleri uzatıyor (yine 8'de 8 iniyor, ama 5'i eski üçüncü yıldıza yetiyor); 6. seviyede artık yeni değil. Müfredat 2. seviyede açık olsaydı da kaza cezası dersini atlatmazdı (hazır kurulum + müfredat %50: 8'de 2 bitiriyor); yine de bir seviye öne alınmadı, 3. seviyede keşifle birlikte geliyor.
- **Ustalık yıldızı.** Üçüncü yıldız hatayı düzeltmekle değil, düşünerek bir şeyi değiştirmekle geliyor (8 tohum; "düz çözüm" seviyenin çözüm kurulumu, bütçenin tamamı):

| Seviye | Ustalık (★★★) | Düz çözüm | Ustalık ayarıyla ★★★ |
|---|---|---|---|
| 1 İlk Kalkış | aynısını en çok 50 turluk eğitimle | 0/8 (100 tur) | 50. turda "Sınava geç": 6/8 |
| 2 Sağa Dönüş | aynısını en çok 32 nöronlu beyinle | 0/8 (2 × 64) | tek katman × 32: 7/8 |
| 3 Üçgen Rota | aynısını en çok %25 müfredatla | 0/8 (%50) | müfredat %25: 7/8 (%75: 8/8; 100–140 turda sınav: 5–6/8) |
| 4 Tepe ve Vadi | aynısını en çok 120 turluk eğitimle | 0/8 (200 tur) | 120. turda: 7/8 |
| 5 İlk İniş | nişan noktasının 150 m yakınında, eksene 2 m'den yakın | 1/8 | "Pist ekseninden sapma" 2: 6/8 ("Süzülüş yolundan sapma" 2: 6/8) |
| 6 Zor Yaklaşma | nişan noktasına 30 m'den yakın | 1/8 | "Süzülüş yolundan sapma" 2: 7/8 (3: 6/8) |

  Sonuç ekranı 1, 4, 5 ve 6. seviyelerde ustalık ölçüsünün düz çözümle yapılan eğitimlerdeki dağılımını gösteriyor. Ustalık ipucu ("third") iki yıldızda bitiş nedeninden hemen sonra, iniş kusurlarından ("short", "long", "offset") ve "yavaş" ipucundan önce geliyor; iniş kusurlarının ipuçları da artık hangi kaydırıcının ne kadar artacağını söylüyor.

  Denenip alınmayanlar: 1. seviyede küçük beyin (tek katman × 32: 5/8) ve "Tırmanma" kaydırıcısı 2 (süreyi değiştirmedi); 2. seviyede erken sınav (en iyi beyin zaten 50. turdan önce bulunuyor: ustalık bedava olurdu); 4. seviyede küçük beyin (4/8).

## 3c. Meydan Turu: oyuncunun seçtiği başlangıç yerleri (31 Aralık 2026)

8\. seviye (7. seviye isteğe bağlı "Ödülü Sen Yaz"). Uçak pistten kalkar, altı noktadan geçip meydanın çevresini dolaşır, aynı piste iner ve durur; üçünü tek beyin yapar. Ödül, beyin ve uçak doğru gelir. Oyuncu eğitim uçuşlarının **nereden başlayacağını** belirler: pist başı, rotanın ortası ve son yaklaşma için 0–4 pay.

- **Kural.** Eğitim uçuşu payına göre pistin başında, bir bacağın içinde (ilk %80'inde rastgele bir yerde, 40 m/s ile, küçük sapmalarla) ya da son yaklaşmada başlar. Deneme uçuşları ve sınav her zaman pist başından.
- **Yanılgı.** Hikâyedeki okulun kuralı "eğitim, sınavın aynısı olsun". Hazır kurulumda bütün uçuşlar pist başından başlar: 8 eğitimin 7'si altı noktayı geçiyor, hiçbiri inemiyor. Son yaklaşmaya ilk uçaklar 200. tur dolaylarında varıyor; eğitimin yarısında deneyimin yalnızca %0–7'si inişte (sonunda %0–17), kalan turlar inişi öğrenmeye yetmiyor.
- **Çözüm.** Paylar 1 / 2 / 1 (pist, rota, son yaklaşma): deneyimin %35–41'i inişte; 8 eğitimin 8'i turu tamamlayıp iniyor (145–196 sn, teker koyma 0,5–1,7 m/s).
- **Ustalık.** Aynısını en çok iki başlangıç yeriyle. Hangi ikisi? Yalnızca pist başından kalkan uçuşlar rotayı kendileri de öğreniyor, inişi öğrenemiyor; gereksiz olan yer rotanın ortası (paylar 1 / 0 / 1). İlk iniş daha geç geliyor: 166.–471. turda, düz çözümde 141.–276. turda.
- **Ekranda.** Eğitim ekranındaki "Deneyim" grafiği her uçağı turun o anki parçasında bir nokta olarak gösterir; sütunun altındaki yüzde, eğitimin başından beri o parçada geçen deneyimin payıdır. Oyuncu hazır kurulumda uçakların ilk bacaklarda biriktiğini, iniş sütununun 200. tur dolaylarına kadar boş kaldığını görür.

**Denenip bulunanlar** (500 tur, paylar 1 / 2 / 1):

| Kurallar | Turu tamamlayan eğitim |
|---|---|
| İlk hali: keşif gürültüsünün tavanı yok, iniş göstergeleri hep açık | 4'te 2 |
| Gürültü tavanı σ 0,6; 40 saniyede kalkamayan uçuş biter; göstergeler hep açık | 4'te 0, uçak hiç kalkmıyor |
| Aynısı, göstergeler son yaklaşmaya kadar kapalı | 4'te 3, biri hiç kalkmıyor |
| Gürültü tavanı σ 1,0; göstergeler son yaklaşmaya kadar kapalı; kalkış süresi kuralı yok | 4'te 4 |
| Aynısı, pistte hızlanırken yaklaşma puanı tam (önceden dörtte biri): seçilen | 8'de 8 |

**Başlangıç yerleri** (seçilen kurallarla, 500 tur):

| Paylar (pist / rota / son yaklaşma) | Turu tamamlayan eğitim |
|---|---|
| 1 / 0 / 0 (hazır kurulum) | 8'de 0 |
| 1 / 2 / 1 (çözüm) | 8'de 8 |
| 1 / 0 / 1 (ustalık) | 8'de 6 |
| 1 / 0 / 2 | 4'te 2 |
| 1 / 1 / 0 | 4'te 0 |
| 1 / 2 / 0 | 4'te 1 |

Son iki satırda deneyim inişte az değil (%7–44): rotadan gelen uçuşlar son yaklaşmaya bolca varıyor, ama dönüşün içinden, piste 45° kadar çapraz giriyor. Son yaklaşmadan başlayan uçuş pistin tam karşısında, süzülüş yolunda başlar; beyin düz inişi oradan öğreniyor.

Alınmayan ustalık adayı "en çok 200 turluk eğitimle": son yaklaşma payını 2 yapmak ilk denemede umut verdi, 16 eğitimde fark kalmadı (200. turda inen: düz çözüm 8, pay 2 ile 9). İnişi asıl hızlandıran ödülün kaydırıcıları: "Hedefe yaklaşma" 2 ve "Rotada havada kalma" 0 ile 200. turda 4 eğitimin 4'ü iniyor (ilk iniş 103.–179. tur). Aynı kaydırıcılar hazır kurulumda işe yaramıyor: uçak 0–2 noktada kalıyor (4 eğitim, hepsi 0 yıldız).

## 4. Kalibrasyon

Ölçüm aracı: `nnsim-bench pilot --level ucak_0N --setup garage|solution --seeds 8` (her tohumda bütçenin tamamı kadar eğitir, en iyi beyni sınava sokar). `--trace 1` sınav uçuşunun saniye saniye dökümünü yazar.

### 4a. Sonuçlar (Apple M4 Pro, 8 tohum)

İlk kalibrasyon (21 Kasım 2026, eski üçüncü yıldızlarla; ustalık kalibrasyonu Bölüm 3b'de).

| Seviye | Kavram | Başlangıç kurulumu | Çözüm |
|---|---|---|---|
| 1 İlk Kalkış | Ödül açığı (taksi) | 1 × ★★★, 2 × ★, 5 × 0 ★ | 8 × ★★★ |
| 2 Sağa Dönüş | Ceza dozu | 5 × ★, 3 × 0 ★ | 6 × ★★★, 1 × ★★, 1 × ★ |
| 3 Üçgen Rota | Müfredat | 2 × ★★★, 6 × ★ | 8 × ★★★ |
| 4 Tepe ve Vadi | Baskın yardımcı terim | 2 × ★, 6 × 0 ★ | 7 × ★★★, 1 × ★ |
| 5 İlk İniş | Hızı ödüllendirmek | 1 × ★★, 3 × ★, 4 × 0 ★ | 7 × ★★★, 1 × ★★ |
| 6 Zor Yaklaşma | Eğitimde çeşitlilik | 1 × ★, 7 × 0 ★ | 7 × ★★★, 1 × ★★ |

Tek eğitimin süresi (çözüm kurulumu, bütçenin tamamı, bir tohum; oyundaki Hızlı ileriye yakın): 1. seviye 13 sn, 2. seviye 14 sn, 3. seviye 30 sn, 4. seviye 42 sn, 5. seviye 30 sn, 6. seviye 36 sn, 8. seviye (500 tur) 72 sn. İzleme kipinde (1× = gerçek zaman) bir tur 5,12 sn sürer: 100 turluk seviye 8,5 dk, 200 turluk 17 dk. Ham çıktılar: `reports/olcum/ucak_akademi/`.

### 4b. Kalibrasyondan öğrenilenler

- **Kürenin dibine zıplayan uçak.** İlk kalkış seviyesinde rota noktası 60 m'de ve yarıçapı 50 m iken "Noktaya yaklaş" ödülüyle eğitilen uçak pistin sonuna kadar taksi yapıp son anda 10–15 m'ye zıplıyor ve kürenin alt ucuna değerek noktaya "varıyordu". Nokta 80 m'ye, yarıçap 40 m'ye alındı; ilk yıldız da "pistin bitiminden önce havalan" oldu (taksi yapan uçak çimde, pistin bitiminden sonra kalkıyor).
- **Deneme uçuşu sınav gibi başlamalı.** İlk sürümde müfredat açıkken deneme uçuşu da bazen havada başlıyordu; en iyi beyin havadan başlayan uçuşlarla seçildiği için pistten başlayan sınavda kalkışta düşüyordu. Deneme uçuşları artık sınav gibi pistten (inişte yaklaşmanın başından) başlıyor.
- **"Yalnızca nokta yukarıdayken tırman" yetmedi.** Bu yamada uçak noktanın üstüne çıkınca inmesi için bir sebep kalmıyor, 3 noktalı rotalarda 150–250 m'ye çıkıp noktaların üstünden geçiyordu. "Rotayı izle" ödülünde noktanın yüksekliğine gitmek ödüllü (yukarıdaysa tırmanmak, aşağıdaysa alçalmak); dördüncü seviyenin dersi de bu oldu.
- **Müfredat en büyük kaldıraç.** Üç noktalı rota 120 turda müfredatla da yalnızca yarı yarıya öğreniliyordu; 200 tur ve "Hızlı" öğrenmeyle müfredatlı eğitim 8 tohumun 8'inde ★★★, müfredatsız 2'sinde.
- **Ceza dersi müfredatsız işliyor.** Müfredat açıkken kaza cezası 25 uçağı korkutmadı, yalnızca öğrenmeyi yavaşlattı (havadan başlayan uçuşlar uçmayı yine öğretiyor). Korkak pilot dersi bu yüzden müfredattan önce, ikinci seviyede. Müfredatsız da ceza 25 iken 8 tohumun 3'ü yine ★★★ alıyordu; ceza kaydırıcının en üstüne, 50'ye çıkınca hiçbiri almıyor.
- **Keşif gürültüsünün dersi yok.** Başlangıç gürültüsü σ 0,25, 0,5 ya da 1 olunca sonuç pek değişmedi: PPO gürültüyü kendisi ayarlıyor (uzun eğitimde tavan gerekti, aşağıda). Seçenek çekirdekte ve garajda duruyor (`exploration_option`), hiçbir seviyede açık değil. Entropi katsayısı 0 olunca sonuçlar 0,01'den kötüydü.
- **İnişte acele eden uçak.** "Nişan noktasına yaklaş" ödülü her saniye yaklaşılan metreyi ödüllendirdiği için uçak burnu indirip 45–48 m/s'ye çıkıyor, piste hızlı değip duramıyordu: beşinci seviyenin dersi. Çözüm ödülünde yaklaşmanın ağırlığı yarıya indi (0,5) ve havada 33 m/s'den sapmak saniye başına cezalı (2).
- **Yerdeki hızı cezalandırmak pas geçtirdi.** Pistte hız cezası eklenince yerde olmak havada olmaktan pahalı oldu ve uçak teker koyduktan sonra yeniden havalandı. Ceza kaldırıldı; nişan noktası geçilince süzülüş yolu yerde olduğu için yeniden havalanmak zaten cezalı, durmak ödüllü.
- **Fren, pist ve gözlem.** Frensiz uçak 800 m'lik pistte duramıyordu; gaz kolu yarının altındayken frenlenen tekerlekler eklendi. Göstergesiz beyin son metreleri ve pist eksenini zor ayırt ediyordu (irtifa gözlemde 100 m'ye bölünmüştü): 30 m'lik pistte 150 turda 8 tohumun 3'ü iniyordu, çoğu teker koyduktan sonra pistin yanından çıkıyordu. 45 m'lik pistte ve 200 turda 7'si, radar altimetre ve ILS göstergeleri ve yeni ödül ağırlıklarıyla 8'in 8'i iniyor.
- **Yan rüzgâr dersi yok.** 6,5 ve 8 m/s yan rüzgârda sakin havada eğitilen beyin de ILS göstergeleriyle eksene dönüp iniyordu (8 tohumun 5–6'sı), rüzgârla eğitilen ise daha kötüydü. Altıncı seviyenin dersi "çeşitli yaklaşmalar" oldu: sabit yaklaşmayla eğitilen beyin pistin 45 m yanından başlayan sınavda pistin yanına iniyor, çeşitli yaklaşmayla eğitilen piste dönüyor. Rüzgâr çekirdekte ve garajda duruyor (`wind_option`).
- **Meydan turunda keşif gürültüsü patladı.** Entropi ödülü gürültüyü (σ) sürekli büyütüyor; 500 turluk eğitimde σ 0,5'ten 5–13'e çıktı. Eğitim uçuşları rastgele tam kumandalarla uçuyor, gürültüsüz sınav beyni ise başka bir uçuş yapıyordu: sınav piyangoydu. Entropiyi kapatınca uçak pistten hiç kalkmadı. Gürültüye tavan (σ ≤ 1, `max_sigma`) ikisini de çözdü.
- **Pistin başı, inişin sonuna benziyordu.** Eksen, süzülüş yolu ve pist yönü göstergeleri tur boyunca açıkken pistin başında bekleyen uçak, inip durmuş uçakla neredeyse aynı şeyi görüyor; beyin inişte öğrendiği "gazı kes, frenle"yi kalkışta da yapıyor ve hiç kalkmıyordu. Göstergeler son noktadan sonra çalışınca sorun bitti.
- **Kalkış için süre sınırı ters tepti.** 40 saniyede kalkamayan uçuşu bitirmek uçağı kalkmaya zorlamadı; "hiç kalkmıyor" yalnızca bu kuralın olduğu denemelerde görüldü. Alınmadı.

## 5. Görünüm

- **Havaalanı:** asfalt pist (lastik izleri, yamalar), eşik çizgileri, pusula yönünden 09 ve 27 pist numaraları, eksen ve kenar çizgileri; iniş seviyelerinde teker koyma bölgesi ve nişan noktası işaretleri, nişan noktasının yanında izlenen uçağın süzülüş açısına göre kırmızı ve beyaz yanan PAPI ışıkları, yaklaşma ışıkları; kenar, eşik, son ve taksi yolu ışıkları. Taksi yolu ve apron (sarı çizgiler, bekleme işaretleri), iki hangar, kule, yakıt kamyonu, farklı renklerde park etmiş uçaklar, rüzgâr tulumu (rüzgâr yokken sarkık), çit ve tabelalar. Çevrede tarlalar, çit sıraları, ağaç kümeleri ve uzak tepeler; pistin uzantısı ve rota noktalarına giden yollar ağaçsız tutulur.
- **Rota:** rota noktaları büyük halkalar (sıradaki yeşil), yere inen ışık sütunları ve adlar; deneme uçuşunun hayalet yolu.
- **Uçak** (Blender'da üretildi, `tools/blender/ucak_varliklari.py`): izlenen uçak ayrıntılı (26,7 bin üçgen; kokpit, pilot, göstergeler); kanatçıklar, irtifa ve istikamet dümeni beynin kararıyla oynar, pervane döner (hızlıyken disk), seyir ışıkları ve çakar ışık yanar, akşam iniş farı açılır; teker koyarken lastik dumanı, kazada duman. Kalabalık (64 uçak) sade modelle tek çizim çağrısında; düşen uçakların enkazı ve inen ya da rotayı bitiren uçakların yeşil izi kalır. Önizleme: `reports/ekran/ucak_onizleme.png`, `havaalani_onizleme.png`.
- **Kameralar:** takip, pilot gözü (kokpitten), kule (izler ve yakınlaştırır), yandan, genel bakış.
- **Ekranlar** (`shell/academy/ucak_*.gd`): harita (üç akademi), brifing (hikâye, yeni özellik, uçağın ne bildiği, tahmin sorusu, üstten rota haritası ve yandan profil: süzülüş yolu ya da nokta yükseklikleri, hedefler, kurallar), garaj (beyin, inişte 25 girişin ILS etiketleri, öğrenme hızı, uçak sayısı, ödül kartları, kod ve kaydırıcılar; müfredat, çeşitli yaklaşmalar, rüzgâr ve keşif yalnızca seviye izin verince), eğitim (1×–8× gerçek zaman ve arka planda Hızlı ileri; uçağın göstergeleri: yapay ufuk, hız, irtifa, dikey hız, pusula, motor; beynin kararı, keşif gürültüsü σ, satır satır ödül terimleri, deneme uçuşlarının yıldız grafiği, anlatıcı), sınav ve sonuç (yıldızlar, bitiş nedeni, göreve göre ölçüler, "Ne oldu?", ipucu).
- **Ekran görüntüleri:** `reports/ekran/ucak_*.png`.

## 6. Oyuncu botuyla deneme

Bot altı seviyeyi arayüzden, çözüm kurulumuyla ve ilk eğitimde (tohum 1) oynadı: 1., 2., 3. ve 6. seviye ★★★, 4. seviye ★ (üçüncü noktayı kaçırdı), 5. seviye ★★ (nişan noktasını 251 m geçip indi). İkisi de ölçüm aracının tohum 1 sonucu: 8 tohumun tek başarısızı. Oyunda her yeni eğitim farklı tohumla başlar ve çözüme genellikle ikinci eğitimde geçilir; başarısız eğitimden sonra ipucu yeniden eğitmeyi önerir. Kare hızı ve duman testleri: [ölçüm raporu](../reports/olcum-faz1.md).

## 7. Bilinen eksikler

- Keşif ve yan rüzgâr dersleri yok (Bölüm 4b); seçenekleri çekirdekte duruyor. Rüzgâr olmadığı için rüzgâr tulumu sarkık durur.
- Hızlı ileri sürerken görünüm en yeni deneme uçuşunu kayıttan oynatır: yalnızca yol kaydedildiği için kumanda yüzeyleri ortada durur, motor gücü gösterilmez.
- Hikâyedeki köy (Sağa Dönüş) ve tepe (Tepe ve Vadi) çizilmiyor: fizikte yer düz, görsel bir tepe uçuş yollarıyla çelişirdi.
- 4. ve 5. seviyede çözüm kurulumu 8 tohumun 7'sinde ★★★ alıyor; şanssız bir eğitimden sonra yeniden eğitmek gerekebilir.
