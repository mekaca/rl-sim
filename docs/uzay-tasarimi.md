# Uzay Üssü: beşinci ortam

**Sürüm:** v0.1 · **Tarih:** 21 Kasım 2026 · **Durum:** uygulandı; oynanmayı bekliyor · **Bağlı belgeler:** [Oyun planı](oyun-plani.md) (Bölüm 5.5 Su ve uzay) · [Robot tasarımı](robot-tasarimi.md) · [Uçak tasarımı](ucak-tasarimi.md) · [Teknik tasarım](teknik-tasarim.md) · [Ölçüm raporu](../reports/olcum-faz1.md)

## 1. Neden bu belge

Oyun planının uzay alanı (Uzay Üssü) için ilk dikey dilim: Ay'a ve Mars'a inen küçük bir dikey iniş roketi. Planda dikey dilimin aracı olarak zaten vardı ("İniş roketi (Ay, Mars): yumuşak iniş, yakıt verimliliği"; Bölüm 5.5) ve ödül istismarı tablosunda "yere temas" örneğiyle anılıyordu. "Yapay zekâ roket indirmeyi öğreniyor", Lunar Lander'ın 3B ve gerçek fizikli karşılığı: herkesin tanıdığı, izlemesi heyecanlı bir görev.

Öteki akademiler gibi pekiştirmeli öğrenmeyle (PPO) öğretir: tek beyin, aynı anda inen 32 roket onun deneme kopyaları. Bir tur, her roketin 128 adımlık (12,8 sn) uçuşu ve bir PPO güncellemesidir. Turdan sonra beyin gürültüsüz beş deneme inişi yapar (eğitim koşullarında, sabit tohumlarla); sınava, deneme inişlerinde **oyuncunun ödülünden** en çok puan toplayan beyin (ya da ona %3 kadar yakın daha yeni bir beyin) girer.

Dersler rokete özgü: ödülün davranışı belirlemesi (hayatta kalmayı ödüllendirilen roket inmez), ödül istismarı (yere her değişi ödüllendirilen roket zıplar), gözlem tasarımı (hızını bilmeyen roket frenleyemez), ufuk (kısa görüşlü beyin iniş alanını kaçırır), eğitim ile sınav dünyasının farkı (Ay'da eğitilen beyin Mars'ta sert iner); son seviye hepsini birlikte sınar.

## 2. Roket ve iniş sahası

- **Fizik** (`core/nnsim-physics/src/rocket.rs`, kendi rijit cisim çözücümüz): 1 200 kg kuru kütle ve en çok 600 kg yakıt (yakıt yandıkça kütle ve eylemsizlik azalır); tek ana motor (18 kN, özgül itki 300 sn, gaz gecikmesi 0,15 sn) ağırlık merkezinin 1,6 m altındaki yalpa noktasında ±8° eğilir; tepki iticileri (RCS) eksen başına 2 kN·m. Dört ayak, her biri yay-sönümleyici ve sürtünmeli temas (ayak tabanları ağırlık merkezinin 2,1 m altında, eksenden 2,4 m dışarıda). Ayak yere 3,5 m/s'den hızlı değerse kırılır; gövdenin altı yere değerse ya da roket yerdeyken 40°'den çok yatarsa kaza. Ay: g 1,62 m/s², hava yok; Mars: g 3,71 m/s², ince hava (sürükleme çok küçük). Sabit adımlı, `libm` ile belirlenimci; 0,1 sn denetim adımı, 8 fizik alt adımı.
- **İki denetim kipi:** "Uçuş bilgisayarı" (varsayılan): beynin iki yanal komutu istenen eğimdir (itkinin dünyada x ve y yönüne yaslanması, en çok ~29°); uçuş bilgisayarı yalpayı ve RCS'yi kullanarak gövdeyi o eğime getirir (gerçek iniş araçlarında güdüm ile denetim böyle ayrılır). "Elle": komutlar doğrudan yalpa açısıdır, gövdeyi beynin kendisi dengeler.
- **Ortam** (`core/nnsim-envs/src/rocket_env.rs`): her deneme iniş alanının (merkez orijinde, yarıçap 10 m) üstünde 90–130 m yükseklikte, alana en çok 40 m uzakta, 5–10 m/s düşerek, en çok 4 m/s yatay hızla ve 5°'ye kadar yatık başlar; sınavda başlangıç sabittir. Bitişler: indi (en az üç ayak yerde, roket dik ve kıpırtısız, 1 sn), ayak kırıldı, gövde yere vurdu, devrildi, kayboldu (alandan 150 m uzaklaştı ya da başladığı yerin 100 m üstüne çıktı), süre doldu (60 sn).
- **Gözlem (19):** iniş alanına göre konum (yatay ve ayakların yüksekliği), hız (hız sensörü kapalıysa 0), gövdenin yukarı ve yan ekseni, açısal hız, kalan yakıt, yere değen ayaklar, motorun itkisi, yerçekimi (yerçekimi sensörü kapalıysa 0). **Eylem (3):** gaz ve iki yanal komut.
- **Ödül alanları:** `altitude`, `vertical_speed`, `descent_speed`, `horizontal_speed`, `speed`, `pad_distance`, `pad_progress` (bu adımda alana yaklaşma), `descent` (bu adımda alçalma), `tilt`, `angular_rate_sq`, `fuel`, `fuel_burn` (bu adımda yanan kg), `throttle`, `legs_down`, `airborne`, `touchdown` (havadan yere değiş), `touchdown_speed`, `max_impact`, `landed`, `on_pad`, `crashed`, `lost`, `time_alive`, `dt`, `gravity`.
- **Ödüller** (`content/rewards/`): `roket_hayatta.py` ("Hayatta kal": kazasız her saniye puan), `roket_temas.py` ("Ayaklar yere değsin": yaklaşma, alçalma, her yere değişte yumuşaklığa göre büyük ödül), `roket_inis.py` ("İn ve dur": alana yaklaşma ve alçalma puanı, güvenli düşüş hızını — 1 m/s + yüksekliğin %15'i — aşma, yatma ve yakıt cezası; inip durunca büyük ödül, alanın merkezine yakınlık ve yumuşak değme ek ödülü; kaza cezası).

## 3. Seviyeler

| # | Seviye | Kavram | Başlangıç kurulumu | Çözüm | Yıldızlar | Bütçe |
|---|---|---|---|---|---|---|
| 1 | İlk İniş | Ödül davranışı belirler | "Hayatta kal" ödülü: roket havada bekler ya da uzaklaşır | ödülü "İn ve dur" yap | inmek · alana 1,5 m/s'den yavaş · ustalık: en çok 100 turluk eğitimle | 300 tur |
| 2 | Mühendisin Ödülü | Ödül istismarı: sonucu ödüllendir | "Ayaklar yere değsin" ödülü: roket alanda durmadan zıplar | ödülü "İn ve dur" yap | inmek · alana 1,5 m/s'den yavaş · ustalık: 0,6 m/s'den yavaş değ | 300 tur |
| 3 | Alacakaranlık | Gözlem tasarımı | hız sensörü kapalı | hız sensörünü aç | inmek · alana 1,5 m/s'den yavaş · ustalık: en çok 32 nöronlu beyin | 300 tur |
| 4 | Uzaktan Yaklaşma | Ufuk (γ) | kısa ufuk (γ 0,9, ~1 sn) | uzun ufuk (γ 0,99, ~10 sn) | inmek · alana 1,5 m/s'den yavaş · ustalık: merkeze 1 m | 300 tur |
| 5 | Kızıl Gezegen | Eğitim ve sınavın dünyası (dağılım kayması) | Ay'da eğitim, sınav Mars'ta | Mars'ta eğit | Mars'a inmek · alana 1,5 m/s'den yavaş · ustalık: aynı beyin Ay'da da insin | 300 tur |
| 6 | Mezuniyet: Mars İnişi | Hepsi bir arada | dört hata: "Hayatta kal" ödülü, hız sensörü kapalı, kısa ufuk, Ay'da eğitim | hepsini düzelt | Mars'a inmek · alana 2 m/s'den yavaş · merkezin 3 m içine 1 m/s'den yavaş | 300 tur |

Bütün seviyelerde beyin 2 × 64, 32 paralel roket, öğrenme "orta" (1e-3), keşif "orta" (σ 0,5), uçuş bilgisayarı gelir. Seviyeler `content/uzay/uzay_0N.json`.

**Sınav:** en iyi beyin sınavın gezegeninde, seviyenin sabit başlangıcından gürültüsüz iner (5. seviyede ardından Ay'da da). Yıldız ölçüleri: `landed`, `on_pad`, `pad_distance`, `touchdown_speed` (ilk yere değişin dikey hızı), `fuel_left`, `fuel_used`, `time`, `touchdowns`, `hover`, `rounds` (sınava girilene kadar eğitilen tur), `neurons`, `also_landed`, `also_on_pad`, `also_touchdown_speed`. İpucu bitiş nedenine ve duruma ("hover", "hop", "crash", "fuel_out", "off_pad", "hard", "also", "third", "slow") ve kuruluma (ödül, denetim, sensörler, gezegen, ufuk) göre seçilir.

## 3b. Keşfettiren akış ve ustalık yıldızları (21 Kasım 2026, [öğrenme denetimi](ogrenme-denetimi.md) sonrası)

Uzay Üssü, denetimin önerilerini deneyen pilot akademi:

- **Metinler hatayı söylemiyor.** Hikâyeler ve seviye adları durumu ve hedefi anlatıyor; kavram başlığı seviye geçilince açılıyor; tahmin sorusu sensör ve ufuk seviyelerinde "bu kurulumla eğitilen roket ne yapar?" diye soruyor, açıklaması ilk eğitimden sonra geliyor. Mezuniyet hikâyesi hataları saymıyor. Ödül dosyalarının başlıkları yalnızca neyin puanlandığını anlatıyor.
- **Garaj birikimli.** Önceki seviyelerde açılan seçenekler sonrakilerde kalıyor: 3. seviyede üç ödül kartı, hız ve yerçekimi sensörü; 4. seviyede ayrıca ufuk; 5. ve 6. seviyede ayrıca eğitimin gezegeni. Oyuncu hangi düğmenin sorun olduğunu kendisi bulmalı.
- **Kademeli ipucu.** Her ipucunun üç katmanı var: gözlem (`observe`: ne oldu, nereye bakmalı), yönlendiren soru (`question`), açık çözüm (`text`). Kabuk sınavın kaçıncı başarısız denemesi olduğuna göre birini gösterir; "İpucunun devamını göster" bir sonrakini açar.
- **Ustalık yıldızı.** Üçüncü yıldız hatayı düzeltmekle değil, düşünerek bir şeyi değiştirmekle geliyor (8 tohum; "düz çözüm" seviyenin çözüm kurulumu):

| Seviye | Ustalık (★★★) | Düz çözüm | Ne işe yarıyor |
|---|---|---|---|
| 1 İlk İniş | aynısını en çok 100 turluk eğitimle | 0/8 (300 tur eğitirse) | 100. turdan önce "Sınava geç": 8/8. Deneme grafiğini okumak, gerektiğinden fazla eğitmemek |
| 2 Mühendisin Ödülü | ilk değiş ≤ 0,6 m/s | 1/8 | "Yumuşak değme" 100 + "Güvenli düşüş hızını aşma" 5: 6/8 (yalnızca biri: 2–4/8) |
| 3 Alacakaranlık | en çok 32 nöronlu beyin | 0/8 (128 nöron) | 1 × 32: 6/8 (eğitim 60 sn yerine 13 sn); 2 × 16: 5/8; 1 × 16: 4/8 |
| 4 Uzaktan Yaklaşma | merkeze ≤ 1 m | 3/8 | "İniş alanına yaklaşma" 8: 6/8 (6: 5/8; "İniş alanının merkezine yakınlık" 80: 3/8) |
| 5 Kızıl Gezegen | aynı beyin Ay'da da insin (ikinci sınav) | 0/8 (Mars'ta eğitilen beyin Ay'da asılı kalıyor) | İki gezegen + yerçekimi sensörü: 7/8 |
| 6 Mezuniyet | merkeze ≤ 3 m, ≤ 1 m/s | 7/8 | mezuniyetin ustalığı dört hatayı bulmak |

  Denenip alınmayanlar: yakıt verimliliği (yakıt cezasını 0,1'den 0,3'e çıkarmak kalan yakıtı değiştirmiyor, %91–96; 0,5'te 8 eğitimin 2'si bozuluyor). Sonuç ekranı ustalık ölçüsünün başka eğitimlerdeki dağılımını (`goals.histogram`) oyuncunun sonucuyla gösteriyor.
- **İkinci sınav** (`also`): 5. seviyede sınavdan sonra aynı beyin Ay'da da iniyor; ölçüler `also_landed`, `also_on_pad`, `also_touchdown_speed`; ipucu durumu "also".
- **Kullanılan tur** (`rounds`): sınava girilene kadar eğitilen tur; ölçüm aracında `--stop-at N`.

## 4. Kalibrasyon

Ölçüm aracı: `nnsim-bench uzay --level uzay_0N --setup garage|solution --seeds 8` (kurulumu değiştiren seçenekler: `--reward`, `--learning`, `--explore`, `--horizon`, `--control elle|bilgisayar`, `--velocity 0|1`, `--gravity 0|1`, `--planets ay|mars|ikisi`, `--also ay|mars`, `--rockets`, `--neurons`, `--layers`, `--param K=V,…`, `--rounds`, `--stop-at N`, `--every N`, `--trace 1`).

### 4a. Sonuçlar (Apple M4 Pro, 8 tohum)

| Seviye | Kavram | Başlangıç kurulumu | Düz çözüm | Ustalık ayarıyla ★★★ |
|---|---|---|---|---|
| 1 İlk İniş | Ödül davranışı belirler | 8 × 0★ (havada bekler ya da uzaklaşır) | 8 × ★★ (300 tur eğitir) | 100. turdan önce sınava: 8/8 |
| 2 Mühendisin Ödülü | Ödül istismarı | 8 × 0★ (alanda 80–130 kez zıplar, süre dolar) | 1 × ★★★, 6 × ★★, 1 × 0★ | "Yumuşak değme" 100 + "Güvenli düşüş" 5: 6/8 |
| 3 Alacakaranlık | Gözlem tasarımı | 8 × 0★ (motoru fazla yakıp yükselir, kaybolur) | 8 × ★★ (128 nöron) | 1 × 32 beyin: 6/8 |
| 4 Uzaktan Yaklaşma | Ufuk | 4 × ★, 4 × ★★ (iner ama merkezi 3–21 m kaçırır) | 3 × ★★★, 5 × ★★ | "İniş alanına yaklaşma" 8: 6/8 |
| 5 Kızıl Gezegen | Eğitimin dünyası | 7 × ★ (Mars'a 2,1–3,5 m/s'yle sert iner), 1 × 0★ | 8 × ★★ (Mars'ta eğitilen beyin Ay'da inemez) | İki gezegen + yerçekimi sensörü: 7/8 |
| 6 Mezuniyet: Mars İnişi | Hepsi bir arada | 8 × 0★ | 7 × ★★★, 1 × ★★ | — |

Kalibrasyon ustalık yıldızlarından sonra yeniden yapıldı (`kal_v5`); ustalık ayarlarının ölçümleri `ustalik/`. Beşinci seviyede iki gezegende sensörsüz eğitim 4 × 0★ verir (Mars'ta iniş alanının üstünde asılı kalır).

Tek eğitimin süresi (çözüm kurulumu, 300 tur, bir tohum; oyundaki Hızlı ileriye yakın): ~35 sn. İzleme kipinde (1× = gerçek zaman) bir tur 12,8 sn: 300 tur 64 dk (8× ile 8 dk). Ham çıktılar: `reports/olcum/uzay_ussu/` (son kalibrasyon `kal_v5/`, ustalık deneyleri `ustalik/`).

### 4b. Kalibrasyondan öğrenilenler

- **İsabet için güçlü bir yaklaşma ödülü ve yatmaya izin gerekir.** İlk ödülde (alana yaklaşma 10 m başına 1, yatma cezası 0,5) roketler iniyor ama alana 10–40 m uzağa: alanın üstünden 25 m yükseklikte geçip yatay hızını kesmek için yalnızca 6° yatıyordu. Yaklaşma 10 m başına 4, yatma cezası 0,1 ve alanın merkezine yakınlık ödülü (20 m'de sıfır) ile roketler merkeze 0–2 m iniyor.
- **Hafif bir yakıt maliyeti asılı beklemeyi bitirir.** İsabet düzelince bazı roketler alanın üstünde, motor açık, süre dolana kadar bekledi (iniş onayı hiç gelmedi). Yakılan kilogram başına 0,1 ceza bunu çözdü (8 tohumda 2 hatadan 0'a).
- **Zaman cezası Mars'ta zararlı.** Havada geçen saniyeye 0,3 ceza Ay'da hızlı ve yumuşak inişler verdi, ama Mars'ta 8 beynin 3–4'ü eğitim boyunca alanın ~12 m üstünde asılı kalıp hiç inmeyi bulamadı (Mars'ın yüksek yerçekiminde ilk alçalma denemeleri kazayla bitiyor, beyin yerden korkuyor). Çok yavaş düşmeyi cezalandıran bir "düşüş koridoru" asılı kalmayı önledi ama değmeleri sertleştirdi (1,5–1,9 m/s). Son ödülde ikisi de yok.
- **Sınava girecek beynin seçimi.** Üç deneme inişiyle bir beyin (40 sınavda bir) sınavın başlangıcında düşüş hızını yükseklikle orantılı azaltıp yere hiç değmeden süreyi doldurdu ("bitmeyen yaklaşma"). Deneme inişleri beşe çıktı; en yüksek deneme puanına %3 kadar yakın olan en yeni beyin sınava girer. İkinci seviyede bir tohum (48 çözüm eğitiminin biri) yine de bu yüzden 0★ alıyor: seçilen beyin eğitimin başından, sonrakiler gerçekten daha düşük puanlı (daha sert değiyorlar). Yeniden eğitmek düzeltiyor; ipucu da bunu söylüyor.
- **Ayrışmayan dersler.** Elle denetim (beyin yalpa açısını kendisi verir): 8 tohumun 7'si yine 3★; roketi dengelemek bu bütçede kolay öğreniliyor. Küçük beyin (1 × 8): 8'in 6'sı 3★; iniş neredeyse doğrusal bir denetim. Az roket (4): 8'in 4'ü 3★; yavaşlatıyor ama durdurmuyor.
- **Beşinci seviyenin iki doğru çözümü ve bir tuzağı var.** Ay'da eğitilen beyin Mars'ta iner ama sert (yerçekimi 2,3 kat); yalnızca Mars'ta eğitmek ya da iki gezegende eğitip yerçekimi sensörünü açmak düzeltir. İki gezegende sensörsüz eğitmek (her denemede biri) beyni hangi dünyada olduğunu bilmeden ikisine de uyan bir yol aramaya zorluyor: Mars'ta asılı kalıyor. Eğitimde çeşitlilik (önceki akademilerde ayrışmayan ders) burada bağlam bilgisiyle birlikte anlam kazanıyor.
- **Ufuk dersi rokette güçlü.** Robotta kısa ufuk yalnızca yavaşlatıyordu; rokette alanın ödülü inişin sonunda saniyeler sonra geldiği için kısa ufuklu beyin alanın merkezini planlayamıyor (alan merkezine 3–21 m).

## 5. Görünüm

- **İniş sahası** (`shell/academy/uzay_view.gd`): Ay'da kara gökyüzü, yıldız panoraması (`uzay_yildizlar.png`) ve ufkun üstünde Dünya (atmosfer halkası kameraya döner); alçak, sert güneş, uzun keskin gölgeler, çok az ortam ışığı ve karşıdan hafif bir dolgu ışığı. Mars'ta karamela rengi gökyüzü, güneşin çevresinde mavimsi hale, pus ve kızıl ortam ışığı. Seviyenin görünümü (`look`): "ay", "ay_alacakaranlik" (güneş 3,5°), "mars", "mars_aksam" (güneş 7°, soluk mavi-gri ışık); güneş her zaman o yöndeki dağ ufkunun üstünde tutulur (`uzay_bilgi.json`'daki ufuk tablosu). Zemin modelleri (iniş alanının 90 m çevresi düz, ötesinde kraterler, mesalar, uzak dağlar), 20 m'lik pist (kenar ışıkları; Mars'ta hafif kızıl tonlu), üs eşyaları (yaşam modülü, sera kubbesi, güneş panelleri güneşe döner, haberleşme çanağı, yakıt tankları, gezgin, kule, piste bakan gerçek ışıklı direkler, kargo) iniş alanının bir yanında, kayalar iniş bölgesinin dışında.
- **Roketler:** 32 roket tek MultiMesh'le (sade model, roket başına renk), alevleri ikinci bir MultiMesh'te. İzlenen roket ayrıntılı modelle: yalpalı motor çanı, itkiyle boyu değişen titrek alev ve ışığı, RCS fışkırmaları (manifestteki lüle yerleri ve torkları), 15 m'nin altında motorun kaldırdığı yer tozu, LED (uçuşta beyaz, yerde yeşil, kazada kırmızı). Biten denemeler (`last_ends`): inen roket bir an yerinde durur, altında yeşil halka söner ve iniş izi kalır; kazada parlama, enkaz, toz bulutu ve yanık izi. Son deneme inişinin yolu ince çizgi. İzlenen roketin çevresindeki kopyalar (7 m ve üstündeki/altındaki sütun) ve kamerayla arasındakiler çizilmez.
- **Kameralar:** takip, iniş alanı (yerde, yukarı bakar), yandan, iniş kamerası (gövdeye bağlı, aşağıya, iniş alanına bakar), genel.
- **Eğitim ekranı:** 1× = gerçek zaman (saniyede 10 adım), 2×, 4×, 8×. Hızlı ileri (30 tur) arka planda; bu sırada izlenen roket en yeni deneme inişini kayıttan (`replay()`: 0,1 sn'de bir kare, kalan yakıt dahil) tekrar iner, kalabalık gizlenir. "İkisi" eğitiminde görünüm tek gezegeni gösterir; "Gezegen" düğmesiyle değişir. Göstergeler: yükseklik, dikey hız (güvenli düşüş hızına göre renkli), yatay hız, iniş alanına uzaklık, eğim ve yalpa göstergesi, dört ayağın teması, yakıt (% ve kg), gaz (asılı kalma gazı işaretli), gezegen ve yerçekimi; beynin kararı (gaz, iki yanal komut) ve canlı ağ, keşif gürültüsü σ; ödül terimleri; anlatıcı (deneme inişleri, sürünün bitişleri, gözlemler: havada asılı kalan roketler, zıplayan roketler, hız sensörsüz kaybolan ya da çarpan roketler, kısa ufukta alanı kaçırmak, yerçekimi sensörsüz iki gezegen, Ay'da eğitilip Mars'ta sınav, ilk yumuşak iniş, azalan yakıt).
- **Ekranlar** (`shell/academy/uzay_*.gd`): harita (beş akademi: Sürüş, Uçuş, Uçak, Robot, Uzay Üssü), brifing (hikâye, yeni özellik, roketin ne hissettiği, tahmin sorusu, hedefler, eğitimin ve sınavın gezegeni, bütçe), garaj (döner vitrinde roket; seviye izin veriyorsa denetim kipi, hız sensörü, yerçekimi sensörü, eğitimin gezegeni, ufuk, keşif; girdileri gruplarıyla gösteren beyin şeması; katman, nöron, öğrenme hızı, paralel roket; ödül kartları, kaydırıcılar, kod), eğitim, sınav ve sonuç (yıldızlar, sınav inişinin üstten yolu ve yükseklik grafiği, bitiş, değme hızı, iniş alanına uzaklık, kalan yakıt, yere değiş sayısı, "Ne oldu?", ipucu, deneme inişleri grafiği, kavram).
- **Oyuncu botu:** `--bot=uzay_0N|uzay-hepsi|uzay-hepsi-hazir`; çözüm kurulumunu garajda düğmelerle kurar. Son içerikle altı seviyenin altısında da ★★★ (değme 0,3–1,2 m/s, merkeze 0,6–1,6 m).
- **Kare hızı** (Yüksek, 1600 × 900, 32 roket, gerçek modeller): makine boşken Ay 251–332, Mars 231–321 kare/sn.
- **Ekran görüntüleri:** `reports/ekran/uzay_*.png`; varlık önizlemeleri `roket_onizleme.png`, `ay_onizleme.png`, `mars_onizleme.png`.

## 6. Bilinen eksikler

- "Elle" denetim kipi çekirdekte ve kurulumda var ama ders olarak ayrışmadı (Bölüm 4b); hiçbir seviye garajda göstermiyor.
- İkinci seviyenin çözümünde 48 eğitimin biri sınavda "bitmeyen yaklaşma"yla 0★ alıyor (Bölüm 4b); yeniden eğitmek düzeltiyor.
- Zemin düz; kayalar, krater kenarları ve eğimli zemin yalnızca görünümde (iniş alanının ~90 m çevresi düz).
- Rüzgâr yok: Mars'ın havası bir rokete anlamlı bir yan kuvvet uygulayamayacak kadar ince.
