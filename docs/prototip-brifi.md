# Faz 1 — Prototip Brifi

**Sürüm:** v0.1 · **Tarih:** 18 Kasım 2026 · **Bağlı belgeler:** [Oyun planı](oyun-plani.md) · [Teknik tasarım](teknik-tasarim.md)

## 1. Amaç

Faz 1'in amacı güzel bir oyun yapmak değil, planın en riskli varsayımlarını **ölçmek**. On iki haftanın sonunda tek bir soruya kanıtla cevap vermeliyiz: **Devam mı, değişiklik mi, dur mu?**

| # | Ölçülecek varsayım | Neden riskli |
|---|---|---|
| V1 | Toplu ve deterministik çekirdek, arabaya sıradan bir dizüstünde dakikalar içinde tur attırır | Bütün Hafif sınıf vaadi buna dayanıyor |
| V2 | Dört bacaklı robot, drone ve uçak tüketici donanımında hedef sürelerde öğrenir | "Her şey" vaadinin fiziksel sınırı |
| V3 | Canlı Kod anlaşılır ve oyuncular onu kullanır | Ürünün ana farklılaştırıcısı |
| V4 | Ödül hackleme anları eğlencelidir, hayal kırıklığı yaratmaz | Oyunun kalbi |
| V5 | Ajan eğitmek, izlemek kadar eğlencelidir | Araştırmadaki en zayıf varsayım |

## 2. Kapsam

**İçinde:**

- Rust çekirdeği v0: ajan modeli, toplu ortam arayüzü, determinizm testleri, ölçüm aracı.
- Dört ortam: araba (H), quadcopter drone (H/O), pervaneli uçak (O), dört bacaklı robot (O/A).
- İki öğrenme motoru: genetik algoritma ve PPO. CMA-ES zaman kalırsa.
- Ödül dili v0: Python sözdiziminin alt kümesi, kaydırıcı bağlama, terim bazında kayıt.
- Godot kabuğu v0: popülasyon görüntüsü, nesil hayaletleri, kamera, eğitim kontrolleri.
- Canlı Kod v0: ödül paneli (satır içi canlı değerler), beyin paneli (aktivasyonlar), algoritma paneli (aşama vurgusu).
- Niyet metriği ve istismar dedektörü v0; her alanda üç istismar.
- Oyun testi için altı meydan okumalık küçük bir yapı (Bölüm 7.1).

**Bilinçli olarak dışında:** Kampanya ve hikâye, Atölye (parça editörü), lig ve sunucu, Workshop, LLM koç, Python'a aktarma, web sürümü, son sanat ve ses, Türkçe ve İngilizce dışındaki diller, SAC, NEAT.

## 3. Teslimatlar

1. Çalışan prototip (Windows, macOS, Linux).
2. `nnsim-bench` ölçüm aracı ve **ölçüm raporu**: dört ortam × iki algoritma × üç referans makine × beş tohum.
3. **Teknik karar notları:** Robotlar için Rapier mi MuJoCo mu, GPU'da sinir ağı eğitimi değer mi, ödül dili yorumlayıcısı yeterince hızlı mı.
4. **Oyun testi raporu:** 20–30 katılımcı, metrikler ve görüşme notları.
5. **Devam / değiştir / dur** kararı ve plan v1.1.

## 4. Takvim (12 hafta)

| Hafta | Kilometre taşı | Çıkış ölçütü |
|---|---|---|
| 1–2 | Depo, çekirdek iskeleti, araba ortamı (bisiklet modeli, ışınlar, pist), genetik algoritma, başsız ölçüm aracı, determinizm testleri | Başsız modda araba (1) numaralı makinede 5 dk'dan kısa sürede tur atıyor; üç işletim sisteminde aynı durum özeti |
| 3–4 | Godot kabuğu v0 (popülasyon, hayaletler, kamera); ödül dili v0; kaydırıcı ↔ kod; niyet metriği ve istismar dedektörü | Arabada üç istismar güvenilir biçimde üretiliyor ve yakalanıyor |
| 5–6 | Sinir ağı kütüphanesi ve PPO; referans karşılaştırması; Canlı Kod panelleri v0 | PPO ters sarkaçta referansla uyumlu; araba PPO ile de tur atıyor; paneller canlı |
| 7–8 | Dört bacaklı robot denemesi (Rapier ve MuJoCo); drone ortamı | Robot ölçümleri üç makinede raporlandı ve fizik motoru seçildi; drone kapı parkurunu bitiriyor |
| 9–10 | Pervaneli uçak (kalkış + rota); GPU'da sinir ağı eğitimi denemesi; ölçüm raporu | Uçak kalkıp üç rota noktasına ulaşıyor; GPU kararı verildi |
| 11–12 | Oyun testi yapısı, 20–30 kişiyle test, analiz | Oyun testi raporu ve devam / değiştir / dur kararı |

**Güncelleme (18 Kasım 2026):** Ekip küçük (Bölüm 6). Bu yüzden takvim hafta yerine kilometre taşı sırasıyla ilerler: Kod yazımı hızlı, ama doğrulama, ölçüm ve oyun testi gerçek zaman ister. **1–2. haftanın kilometre taşı 18 Kasım 2026'da tamamlandı**; yalnızca Windows/Linux determinizm kontrolü ve diğer referans makinelerdeki ölçümler eksik. **3–4. haftanın kilometre taşı da aynı gün tamamlandı:** ödül dili, kaydırıcı ↔ kod bağı, niyet metriği ve istismar dedektörü, üç müze istismarı ve yamaları, Godot kabuğu v0. **5–6. haftanın kilometre taşı da tamamlandı:** geri yayılım ve Adam, PPO, ters sarkaç ve Python referansıyla karşılaştırma, PPO ile tur atan araba, canlı Beyin ve Algoritma panelleri. **7–8. haftanın kilometre taşı da tamamlandı:** drone kapı parkurunu bitiriyor (medyan 3,7 sn eğitim), dört bacaklı robot yürüyor (medyan 32 sn eğitim), robot fiziği için Rapier seçildi (MuJoCo ile karşılaştırma ve teknik karar notu ölçüm raporunda). Robot ölçümleri şimdilik yalnızca (2) numaralı makinede; (1) ve (3) bekliyor. **9–10. haftanın kilometre taşı da tamamlandı:** pervaneli uçak kalkıp üç rota noktasına varıyor (PPO, medyan 19 sn eğitim; hedef 15 dk), GPU kararı verildi (yalnızca Ağır sınıfta; Ağır sınıfta 4,1 kat hızlanma, hedef 3 kat), drone, robot ve uçak Godot kabuğunda görünüyor. Böylece 7.1'deki altıncı meydan okuma için iki aday da (dört bacaklı ilk adımlar, uçak kalkışı) hedef süreyi tutturuyor. Ölçümler hâlâ yalnızca (2) numaralı makinede. Sonuçlar [ölçüm raporunda](../reports/olcum-faz1.md).

## 5. Başarı ölçütleri ve ölçüm yöntemi

### 5.1 Tanımlar

- **İlk görünür ilerleme:** En iyi ajanın ilerleme metriğinin, rastgele davranan ajanların medyanının iki katını geçtiği an.
- **Hedef davranış:**
  - Araba: çarpmadan bir tam tur.
  - Drone: parkurdaki tüm kapılardan sırayla geçmek.
  - Uçak: kalkış ve ilk üç rota noktası.
  - Dört bacaklı robot: düşmeden 10 saniye boyunca en az 0,5 m/s ileri hız.
- **Süre:** Eğitim başladıktan hedef davranışa kadar geçen gerçek süre. Başsız modda ve görüntü açıkken ayrı ayrı ölçülür.
- Her ölçüm beş tohumla yapılır; medyan ve en kötü değer raporlanır.

### 5.2 Referans makineler

1. Yalnızca entegre GPU'lu, orta segment bir Windows dizüstü
2. Apple Silicon bir dizüstü
3. RTX 3060 sınıfı ekran kartlı bir masaüstü (Steam'deki en yaygın yapılandırma)

### 5.3 Teknik hedefler (plandan)

| Ortam | Hedef |
|---|---|
| Araba | (1) numaralı makinede hedef davranış 5 dk'dan kısa |
| Drone | Kapı parkuru 10 dk'dan kısa |
| Pervaneli uçak | Kalkış ve üç rota noktası 15 dk'dan kısa |
| Dört bacaklı robot | (2) numaralı makinede 15 dk'dan, (3) numaralı makinede 5 dk'dan kısa |
| GPU'da sinir ağı eğitimi | Ağır sınıfta CPU'ya göre en az 3 kat hızlanma |

### 5.4 Oyun testi hedefleri

| Metrik | Hedef |
|---|---|
| İlk başarıya kadar süre (araba, medyan) | 3 dk'dan kısa |
| İlk saatte en az bir istismar keşfeden oyuncu | En az %50 |
| Kod panelini açan / kodda değişiklik yapan | En az %40 / en az %20 |
| Kavram testinde öncesi–sonrası artış (5 soru) | Ölçülür; hedef konmaz |
| Eğlence puanı (1–7) | En az 5 |
| Gönüllü ikinci oturum (2–4 gün sonra) | En az %50 |

## 6. Ekip ve sorumluluklar

| Kim | Faz 1 sorumluluğu |
|---|---|
| **Sen** (oyun tasarımcısı ve yapımcı) | Tasarım kararları, meydan okumalar ve istismar senaryoları, oyun testinin yürütülmesi ve katılımcılar, (1) ve (3) numaralı referans makinelerde ölçüm, Windows/Linux determinizm kontrolü |

İlerleme hızını büyük ölçüde çalışma oturumları belirler.

## 7. Oyun testi

### 7.1 Altı meydan okuma

| # | Meydan okuma | Ne sınanır |
|---|---|---|
| 1 | **Go-kart, ilk tur:** "Ajan ol" girişinden sonra hazır ödülle genetik algoritma, yalnızca kaydırıcılar | İlk başarıya kadar süre, V1 ve V5 |
| 2 | **Hız tuzağı:** "Hız" ödülüyle eğit; araba daire çizmeye başlar; ödülü yamala | İstismar anının eğlencesi, V4 |
| 3 | **Kontrol noktası mekiği:** Kontrol noktası ödülüyle ileri geri mekik istismarı; kodla ya da kaydırıcıyla düzelt | Kod panelinin kullanımı, V3 |
| 4 | **Bütçeli tur:** En fazla 5 ışın ve 8 nöronla tur at; sonucun histogramda yeri | Optimizasyon zevki |
| 5 | **Drone kapı parkuru:** PPO ile; algoritma paneli açık | Canlı Kod'un anlaşılırlığı, V3 |
| 6 | **Dört bacaklı ilk adımlar** ya da **uçak kalkışı** (8. haftadaki ölçümlerde hedef süreyi tutturan) | V2'nin oyuncu tarafındaki karşılığı |

### 7.2 Protokol

- **Katılımcılar (20–30):** Yaklaşık üçte biri Steam programlama oyunu oyuncusu, üçte biri öğrenci (üniversite kulüpleri, Deneyap, Robotaksi takımları), üçte biri "AI learns to X" izleyicisi ve genel oyuncu.
- **Oturum (60 dk):** 5 dk "Ajan ol" girişi → 40 dk meydan okumalar (serbest sırayla) → 15 dk görüşme ve anket.
- **Kayıt:** Anonim oyun içi telemetri: ilk başarı süresi, istismar keşifleri, panel açma ve kod değişiklikleri, bırakma anları. Oturum öncesi ve sonrası beş soruluk kavram testi.
- **İkinci oturum:** 2–4 gün sonra isteğe bağlı davet; gelme oranı ölçülür.
- **Etik:** Bilgilendirilmiş onam; 18 yaş altı katılımcılar için veli onayı; veriler yalnızca bu amaçla kullanılır (KVKK).

## 8. Karar kuralı (12. haftanın sonu)

- **Devam:** V1, V3 ve V5 tuttu; V2'de en az iki ortam hedefte.
- **Değiştir:** V1 tuttu ama V2 ya da V3 tutmadı. Kapsam ya da tasarım güncellenir (örneğin robotlar Ağır sınıfa kayar, Canlı Kod sadeleşir) ve 4–6 haftalık ek deneme yapılır.
- **Dur ve yeniden düşün:** V1 ya da V5 tutmadı. Çekirdek fikir yeniden değerlendirilir.

## 9. Riskler

| Risk | Erken uyarı | Önlem |
|---|---|---|
| Robot lokomosyonu hedef sürelerin çok üstünde | 8. hafta ölçümleri | Robotlar Ağır sınıfa alınır; hazır temel beceriler; daha az eklemli gövde |
| Determinizm platformlar arasında tutmuyor | 2. hafta testleri | Puanlama yolu sadeleştirilir: kendi matematik fonksiyonlarımız, FMA kapalı |
| Godot ile Rust arasındaki veri akışı darboğaz oluyor | 4. hafta | Görüntüye yalnızca seçilmiş ajanlar gönderilir; MultiMesh ile çizilir |
| PPO uygulamasında gizli hata | 6. hafta referans karşılaştırması | Referansla adım adım karşılaştırma, birim testleri |
| Oyun testi için katılımcı bulmak zor | 9. hafta | Üniversite kulüpleri ve Deneyap ile 6. haftada temas |
