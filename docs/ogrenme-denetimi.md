# Öğrenme ve zorluk denetimi: beş akademi, 32 seviye

**Tarih:** 21 Kasım 2026 · **Soru:** Seviyeler yeterince öğretiyor mu, zorluk nasıl, hemen bitiyor mu, keyif aldırıyor ve düşündürüyor mu? · **Kaynaklar:** seviye dosyaları (`content/levels`, `ucus`, `ucak`, `robot`, `uzay`), kalibrasyon tabloları (tasarım belgeleri), oyuncu botu, [oyun planı](oyun-plani.md) (Bölüm 3 çekirdek döngü, 8.3 öğretme ilkeleri, 10.4 video stüdyosu, 11 rekabet), [araştırma raporu](../reports/RL%20ajan%20eğitim%20oyunu%20araştırması.md)

## 1. Kısa cevap

Seviyeler **doğru kavramları öğretiyor ama oyuncuyu düşündürmüyor ve çabuk bitiyor.** Her seviye aynı kalıpta: başlangıç kurulumunda tek bir hata var, oyun bu hatayı oynamadan önce üç dört kez söylüyor (kavram başlığı, hikâye, tahmin sorusu, eğitimdeki anlatıcı), başarısız sınavdan sonra ipucu düzeltmeyi açıkça yazıyor ("Garajda ödülü 'İn ve dur' yap"), düzeltilen kurulum da üçüncü yıldızı kendiliğinden alıyor. Oyuncu teşhis etmiyor, seçmiyor, ayarlamıyor; söyleneni uyguluyor. Bot bunu kanıtlıyor: 32 seviyenin hepsinde ipucuna bir kez uyan bot ★★★ alıyor.

Keyif kaynakları sağlam: sürünün öğrenmesini izlemek, komik istismarlar (daire çizen araba, taksi yapan uçak, korkak pilot, asılı kalan ve zıplayan roket), sınavın gerilimi. Eksik olan **ustalık, keşif, yaratma ve tekrar oynama nedeni.**

## 2. Ölçümler

### 2a. Seviye kalıbı

| Akademi | Seviye | Başlangıçtaki hata (medyan) | Garajda değişebilen (seviye bayrağıyla açılan) | Hatayı önceden söyleyen metin | Çözümle ★★★ |
|---|---|---|---|---|---|
| Sürüş | 8 | 2 alan (çoğu serbest seçim) | LIDAR, beyin, popülasyon, kamera (6–8. seviye) | 8 seviyenin 8'inde hikâye ya da tahmin | çoğunlukla; 3. yıldızlar genelleme ve bütçe ister |
| Uçuş | 6 | 1 | ödül kartı 1–2, rüzgâr (4. seviye) | 6/6 | 4/4 (5. seviyede 2/4) |
| Uçak | 6 | 1 | ödül kartı 1–2, müfredat, çeşitlilik | 6/6 | 7–8/8 |
| Robot | 6 | 1 (mezuniyet 7) | ödül, düşünce bitir, sensörler, motor (seviyeye göre biri) | 6/6 | 7/8 |
| Uzay | 6 | 1 (mezuniyet 4) | ödül, hız ve yerçekimi sensörü, gezegen, ufuk (seviyeye göre biri) | 6/6 (mezuniyet hikâyesi dört hatayı sayıyor) | 46/48 |

- **Karar alanı çok dar.** Uzay'ın 3. seviyesinde garajda tek bir seçenek var (hız sensörü) ve hata o. Robot'un 5. seviyesinde tek seçenek motorlar. Oyuncunun "hangisi?" diye düşünmesine gerek kalmıyor.
- **İpuçları teşhisi ve çözümü birlikte veriyor.** Uzay seviyelerindeki 249 ipucunun 187'si düzeltmeyi açıkça söylüyor; öteki akademilerde de başlangıç kurulumunun bitişine düşen ipucu hep doğrudan çözüm.
- **Tahmin soruları iyi ama cevabı soruda.** "Beyin roketin yüksekliğini görüyor ama hızını görmüyor. Ne olur?": sorunun kendisi hatayı gösteriyor; açıklaması da oynamadan önce okunuyor.
- **Üçüncü yıldız çoğunlukla bedava.** Hatayı düzelten kurulum ★★★'ı da alıyor (uzayda 48 eğitimin 46'sı). İstisna Sürüş Akademisi: "en çok 8 nesilde", "en çok 5 LIDAR ışınıyla", "hiç görmediği üç dizilişte de", "gürültü iki katına çıkınca da" gibi yıldızlar gerçekten ustalık istiyor.
- **Ödül kodu salt okunur.** Bütün garajlarda kod paneli düzenlenemiyor (`editable = false`); planın "kullan → değiştir → seç → yarat" sırasının son iki basamağı yok. Kaydırıcıyla çözülen tek seviye Uçak 2 (kaza cezasının dozu).

### 2b. Süre (ipucuna uyan oyuncu: her seviyede iki eğitim, iki sınav)

| Akademi | Bir eğitim (Hızlı ileri) | Sınav (gerçek zaman) | Seviye başına | Akademi |
|---|---|---|---|---|
| Sürüş | ~1 dk | 25–90 sn | ~6 dk | ~45 dk |
| Uçuş | 3–11 sn | 6–10 sn | ~2 dk | ~15 dk |
| Uçak | 13–42 sn | 60–100 sn | ~5 dk | ~30 dk |
| Robot | 80–96 sn | 20 sn | ~5 dk | ~30 dk |
| Uzay | 35–100 sn | 30–40 sn | ~5 dk | ~30 dk |

Toplam **yaklaşık 2,5 saat**; brifingdeki cevabı doğrudan uygulayan oyuncu için 1,5 saat. Üç yıldızdan sonra seviyeye dönmek için bir neden yok.

## 3. Planla karşılaştırma

| Planın ilkesi | Bugün |
|---|---|
| Çekirdek döngü: tasarla → **tahmin et** → eğit ve izle → **teşhis et** → iyileştir → paylaş | Tahmin var. Teşhisi oyun yapıyor (anlatıcı nedeni söylüyor, ipucu çözümü). Paylaşma ve yarışma yok. |
| "Önce tahmin, sonra gösteri" | Tahminin açıklaması gösteriden önce okunuyor; oyuncu başlangıç kurulumunu hiç eğitmeden düzeltebiliyor, yani gösteriyi atlıyor. |
| Kullan → değiştir → seç → yarat | Yalnızca "seç" (kart ya da anahtar). Değiştir: tek seviye. Yarat: yok. |
| Ödül çubukları + niyet metriği + koç ("ödül hackleniyor olabilir") | Ödül terimleri ve deneme grafiği var; "ödül yükseliyor ama niyet metriği düşüyor" uyarısı yok. Koç (anlatıcı) belirtiyi değil nedeni söylüyor. |
| Zachtronics tarzı çok eksenli puan ve histogram | Yok (tek eksen: yıldız). |
| Meydan okumalar, günün pisti, aşırı uyumu sınayan görülmemiş görevler | Yalnızca Sürüş'ün genelleme yıldızları. |

## 4. Korunacaklar

- Kavram sırası ve kapsamı iyi: ödül tasarımı, ödül istismarı, seyrek ve yol gösteren ödül, öğrenme hızı, keşif, deneyim miktarı, ufuk, erken bitirme, gözlem tasarımı, beyin büyüklüğü, donanım, müfredat, eğitimde çeşitlilik, dağılım kayması.
- İstismar anları (oyunun kalbi) ve bunları gösteren sınavlar.
- Sonuç ekranındaki "Ne oldu?", deneme grafiği, yolun üstten haritası.
- Sürüş Akademisi'nin ustalık yıldızları (bütçe, ışın sayısı, genelleme, gürültü).

## 5. Öneriler (önem sırasıyla)

1. **Söyleme, keşfettir (içerik; ucuz).** Hikâye ve kavram başlığı hatayı adlandırmasın: kavram kartı seviye geçilince açılsın ("Öğrendiğin kavram"). Tahmin sorusu dursun ama açıklaması ilk eğitimden sonra gelsin. Mezuniyet hikâyeleri hataları saymasın.
2. **İlk eğitim olduğu gibi.** Her seviyede ilk eğitim başlangıç kurulumuyla yapılır (garaj ilk sınavdan sonra açılır): oyuncu istismarı kendi gözüyle görür, tahmini sınanır.
3. **Kademeli ipucu.** Birinci başarısızlık: yalnızca gözlem ve bakılacak yer ("Roket 60 sn havada kaldı. Ödül terimlerine bak: puanın %95'i nereden geliyor?"). İkinci: yönlendiren soru ("Bu ödülle inmek roketin işine yarar mı?"). Üçüncü (ya da "İpucunu göster" düğmesi): açık çözüm. Anlatıcı eğitim sırasında nedeni değil davranışı söylesin; "ödül yükseliyor, iniş sayısı düşüyor: ödül hackleniyor olabilir" uyarısı eklensin.
4. **Ustalık yıldızı.** Üçüncü yıldız hatayı düzeltmekle değil, düşünerek ayarlamakla gelsin: daha az yakıt, daha küçük beyin, daha az sensör, daha kısa bütçe ("erken sınava gir"), görülmemiş başlangıçlarda da başarı, ödülün kaydırıcılarıyla bir ölçüyü iyileştirmek. Hedef: düz çözüm 8 tohumun 2–3'ünde ★★★. Sonuç ekranında kalibrasyon eğitimlerinden çıkan dağılımın histogramı: "Senin inişin %93 yakıtla; eğitimlerin %80'i %88–92 arasında".
5. **Daha geniş garaj, yanıltıcı seçenekler.** Akademide açılan her seçenek sonraki seviyelerde garajda kalsın; her seviyede 2–4 makul düğme olsun, oyuncu hangisinin sorun olduğunu teşhis etsin.
6. **Değiştir ve yarat.** Ödül kodu düzenlenebilsin (ödül dili zaten derleniyor, hatalar satır satır gösterilebilir). Bazı seviyelerde çözüm bir satırı değiştirmek olsun (ör. Mühendisin Ödülü: `if s.touchdown:` yerine `if s.landed:`). Her akademinin sonunda isteğe bağlı bir "Ödülü sen yaz" seviyesi.
7. **Meydan okumalar.** Akademiyi bitirene karışık seviyeler: "Arızalı roket" (öğrenilen kavramlardan gizli bir hata), görülmemiş başlangıçlar, günün görevi, yerel en iyi sonuçlar.

Beklenen etki: seviye başına 2 yerine 3–5 eğitim, ustalık için isteğe bağlı tekrarlar; toplam süre yaklaşık iki katı. Asıl fark sürede değil: oyuncu her eğitimden önce bir karar verip sonucunu yorumlayacak.

## 6. Uygulama durumu (21–22 Kasım 2026)

- **Bütün akademiler:** ipuçlarında üç katman (`observe` gözlem, `question` soru, `text` çözüm; çekirdek raporlarında `hint_observe`, `hint_question`, Sürüş'te `hints_observe`, `hints_question`); arayüzde kavram seviye geçilince açılıyor, tahminin açıklaması ilk sınavdan sonra geliyor, ilk eğitim hazır kurulumla yapılıyor, ipucu deneme sayısına göre kademeleniyor, anlatıcı nedeni değil davranışı söylüyor ve "ödül artıyor ama hedef ilerlemiyor" uyarısı veriyor. Dört akademinin metinleri hatayı söylemeyecek biçimde yeniden yazıldı.
- **Uzay Üssü (pilot):** birikimli garaj, ustalık yıldızları, sonuç ekranında dağılım, 5. seviyede ikinci sınav ([uzay tasarımı 3b](uzay-tasarimi.md)).
- **22 Kasım 2026, öteki akademiler (adım 2):**
  - **Birikimli garaj:** seçenekler açıldıkları seviyeden sonra garajda kalıyor. Seçeneği açıldığı seviyede cevabı veren yedi seviyede seçenek bir seviye öne alındı ya da bir yanıltıcı seçenekle birlikte açılıyor:
    - Sürüş: kamera 5. seviyede.
    - Uçuş: eğitimde rüzgâr 3. seviyeden.
    - Uçak: müfredat keşifle birlikte 3. seviyede; çeşitli yaklaşmalar 5. seviyede.
    - Robot: "Düşünce bitir" 1. seviyede, sensörler 3. seviyede, motorlar 4. seviyede.
  - **Ustalık yıldızları:** Uçuş, Uçak ve Robot'un on sekiz seviyesinde üçüncü yıldız düşünerek bir şeyi değiştirmeyi istiyor. Hedefler şunlar: en çok N tur, en küçük yeten beyin, ödülün bir kaydırıcısıyla bir ölçüyü iyileştirmek, ucuz donanım. Ustalık ayarıyla 8'de 6–8; tek istisna Uçuş'un gürültülü 4. seviyesi (24'te 11). Sonuç ekranında dağılım var; çekirdekte ustalık ipucu ("third") genel ipuçlarından önce geliyor.
  - **Sürüş:** üçüncü yıldızlar zaten ustalık türündeydi, değişmedi.
  - Ayrıntılar akademilerin tasarım belgelerinde: [Uçuş 3b](ucus-tasarimi.md), [Uçak 3b](ucak-tasarimi.md), [Robot 3b](robot-tasarimi.md), [Sürüş 8b](yaris-tasarimi.md).

- **22 Kasım 2026, ödül editörü (adım 3):** ödül kodu beş garajda düzenlenebilir. Kod canlı derleniyor, hatalı satır işaretleniyor ve hatalı kodla eğitim başlamıyor. Garajda alanların açıklamalı listesi ve "Kartın koduna dön" düğmesi var. İki kod düzeltme seviyesi var: Sürüş 3, Uzay 2 (üç adımlı hata ayıklama). Her akademinin sonunda isteğe bağlı bir "Ödülü Sen Yaz" seviyesi var. Ayrıntı: [ödül editörü](odul-editoru.md).

- **31 Aralık 2026, eğitimin düzeni:** iki yeni 8. seviye. Robot'ta "Engelli Koşu" (oyuncu ders planını yazar), Uçak'ta "Meydan Turu" (oyuncu eğitim uçuşlarının başlangıç yerlerini seçer). İkisi de aynı kurallara uyuyor: hikâye yanılgıyı laboratuvarın ya da okulun kuralı olarak söylüyor ("antrenman zor olsun", "eğitim sınavın aynısı olsun"), ilk eğitim hazır kurulumla ve kilitli garajla, ipuçları üç katmanlı, üçüncü yıldız ustalık. Neyin ters gittiği eğitim ekranındaki yeni grafikte görülüyor: robotlar ilk derste birikiyor, uçaklar inişe ancak 200. tur dolaylarında varıyor.

- **1 Ocak 2027, genelleme:** Uçuş'un 8. seviyesi "Sık Orman". Uçuş'un önceki seviyelerinde sınav eğitimdeki parkurda yapılıyordu; burada sınav, drone'un hiç görmediği 20 ormanda. Hikâye yanılgıyı eğitmenin planı olarak söylüyor ("tek bir ormanda, orayı kusursuz geçene kadar"); ilk eğitim hazır kurulumla ve kilitli garajla, ipuçları üç katmanlı. Ters giden şey eğitim grafiğinde görülüyor: eğitim ormanındaki başarı %100'e çıkarken görülmemiş ormanlardaki geriliyor. Üçüncü yıldız ustalık: 20 yeni ormanın en az 19'u. Düz çözümle 16 eğitimin 4'ü yetişiyor, 128 drone ile 14'ü.

## 7. Önerilen sıra

| Adım | İş | Kapsam |
|---|---|---|
| 1 | Öneri 1 ve 3 bütün akademilerde (metinler, ipucu katmanları, anlatıcı); öneri 2 | İçerik ve küçük kod; 1–2 oturum (yapıldı, 21 Kasım) |
| 2 | Öneri 4 ve 5, önce Uzay Üssü'nde (eğitim hızlı, kalibrasyonu yeni), sonra öteki akademiler | Seviye tasarımı ve kalibrasyon; her akademi için yarım oturum (yapıldı, 21–22 Kasım) |
| 3 | Öneri 6 (düzenlenebilir ödül, satır değiştirme seviyeleri, "Ödülü sen yaz") | Arayüz ve içerik; 1–2 oturum (yapıldı, 22 Kasım) |
| 4 | Öneri 7 (meydan okumalar), sonra video stüdyosu ve lig | Ayrı iş |
