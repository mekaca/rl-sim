# Faz 1 Ölçüm Raporu

**Son güncelleme:** 18 Kasım 2026 · **Kilometre taşları:** 1 (çekirdek, araba, genetik algoritma), 2 (ödül dili, istismarlar, Godot kabuğu), 3 (PPO, Python referansı, canlı paneller), 4 (drone, dört bacaklı robot, Rapier–MuJoCo karşılaştırması) ve 5 (pervaneli uçak, GPU denemesi, kabukta 3D alanlar); her biri aşağıda ayrı bölümde
**Bağlı belgeler:** [Prototip brifi](../docs/prototip-brifi.md) · [Teknik tasarım](../docs/teknik-tasarim.md)

## Özet

- **V1 tuttu, hem de çok büyük farkla.** Virajlı pistte (circuit_01) ilk çarpmasız tam tur, beş tohumun beşinde medyan **4. nesilde ve 0,13 saniyelik eğitimle** geldi; en kötü durum 0,18 saniye. Hedef 5 dakikaydı. Ölçüm makinesi Apple M4 Pro, yani referans makine sınıflarından (2) numaralısı.
- **Hız:** Saniyede medyan yaklaşık 2,4 milyon araba-adımı (14 iş parçacığı). Bu, tek bir arabanın 30 Hz'deki gerçek zamanının yaklaşık 80.000 katı.
- **Öğrenme sürüyor:** Aynı pistte 40 nesil boyunca tur süresi 40,7 saniyeden 29,4 saniyeye indi; toplam eğitim 2,8 saniye.
- **Determinizm:** Sonuçlar iş parçacığı sayısından ve popülasyonun nasıl parçalandığından bağımsız olarak bit düzeyinde aynı; en iyi bireyin tek başına tekrar oynatılması da aynı ödülü veriyor. Platformlar arası karşılaştırma için referans özet `ecca30428a29f3db` (Windows ve Linux'ta henüz denenmedi).

## Kurulum

| | |
|---|---|
| Makine | Apple M4 Pro (14 çekirdek: 10 performans + 4 verimlilik), 24 GB, macOS 27.0.1 |
| Derleyici | Rust 1.100.0, release derlemesi |
| Ortam | Araba v0 (kinematik bisiklet + tutunma sınırı), 9 mesafe ışını (180°, 40 m), 30 Hz, deneme en fazla 60 sn |
| Bitiş koşulları | Duvara çarpma, 3 saniyede 2 m'den az ilerleme, 20 m ters gitme, süre dolumu |
| Beyin | 11 → 16 → 16 → 2, tanh (498 parametre) |
| Öğrenme | Genetik algoritma: 200 birey, 10 elit, ebeveynler en iyi %20'den, mutasyon σ = 0,1 |
| Ödül | Pist boyunca ilerleme (m), yerleşik |

## Sonuçlar

### oval_01 (388 m, 12 m genişlik)

| Tohum | İlk tam tur nesli | Eğitim süresi | Tur süresi |
|---|---|---|---|
| 1000 | 0 | 0,02 sn | 35,6 sn |
| 1001 | 0 | 0,02 sn | 29,4 sn |
| 1002 | 0 | 0,02 sn | 35,9 sn |
| 1003 | 0 | 0,01 sn | 26,5 sn |
| 1004 | 1 | 0,03 sn | 25,9 sn |

Oval pist, rastgele başlatılmış 200 beyinden en az birinin genellikle hiç eğitim almadan tur atabileceği kadar kolay. Ölçüm için değil, oyunun ilk "go-kart" dersi için uygun: oyuncu ilk dakikada başarıyı görür.

### circuit_01 (503 m, 10 m genişlik)

| Tohum | İlk tam tur nesli | Eğitim süresi | Tur süresi |
|---|---|---|---|
| 1000 | 5 | 0,15 sn | 40,7 sn |
| 1001 | 4 | 0,13 sn | 41,5 sn |
| 1002 | 5 | 0,18 sn | 55,1 sn |
| 1003 | 3 | 0,11 sn | 52,9 sn |
| 1004 | 1 | 0,03 sn | 58,5 sn |
| **Medyan** | **4** | **0,13 sn** | |

### Uzun eğitim (circuit_01, tohum 1000, 40 nesil)

| Nesil | 5 | 10 | 15 | 20 | 25 | 30 | 35 | 39 |
|---|---|---|---|---|---|---|---|---|
| En iyi tur süresi (sn) | 40,7 | 35,0 | 33,4 | 31,6 | 31,2 | 30,2 | 30,0 | 29,4 |
| Toplam eğitim (sn) | 0,2 | 0,4 | 0,8 | 1,2 | 1,6 | 2,0 | 2,4 | 2,8 |

Nesil hayaletleri: [m1_circuit_01_hayaletler.svg](olcum/m1_circuit_01_hayaletler.svg). Ham sonuçlar: [oval](olcum/m1_car_ga_oval_01.json), [circuit](olcum/m1_car_ga_circuit_01.json).

## Determinizm

- Otomatik testler geçti:
  - `evaluation_does_not_depend_on_threads_or_chunking`: 1, 3 ve 4 iş parçacığıyla, 5, 8 ve 48'lik parçalarla aynı uygunluk değerleri.
  - `replay_reproduces_population_fitness`: Tek başına tekrar oynatılan bireyin ödülü, popülasyon içindeki ödülüyle bit düzeyinde aynı.
- `nnsim-bench hash --track circuit_01 --agents 64 --steps 10000 --seed 1` iki çalıştırmada da `ecca30428a29f3db` verdi. Windows ve Linux'ta aynı komut aynı özeti vermeli; bu, kilometre taşının kalan tek kontrolü.

## Bu sonuçlar ne anlama geliyor?

1. **Araba için hesap gücü sorun değil; darboğaz görüntü olacak.** Eğitim izlenemeyecek kadar hızlı bittiği için oyunda eğitim hızı bilinçli olarak ayarlanabilir olmalı: "izle" modunda gerçek zamanlı ya da ağır çekim, "hızlı" modda anında sonuç.
2. **Bu fazla bütçe gerçekçiliğe harcanabilir:** dinamik araba ve lastik modeli, daha zor pistler, her denemede farklı pist (genelleme), daha büyük beyinler, daha kalabalık popülasyonlar.
3. **Oval pist ilk ders için ideal**, çünkü ilk dakikada başarı garanti.
4. **Uyarılar:** Ölçüm üst segment bir makinede yapıldı. Entegre GPU'lu sıradan bir Windows dizüstünde (4–8 çekirdek) muhtemelen 5–10 kat yavaş çalışır; bu yine de hedefin çok altında kalır, ama tahmindir, ölçülmedi. Araba modeli sade (v0) ve ödül iyi şekillendirilmiş (ilerleme). Robot ve uçak gibi zor görevler çok daha uzun sürecek; asıl soru işaretleri orada.

## Kilometre taşı 1'den kalanlar

- Windows ve Linux'ta determinizm özetinin karşılaştırılması.
- (1) ve (3) numaralı referans makinelerde ölçüm.
- Dinamik araba modeli (sonraki kilometre taşlarıyla birlikte).

## Nasıl tekrar üretilir

```bash
cd core
cargo test
cargo run --release -p nnsim-bench -- run --track circuit_01 --seeds 5 --reward builtin
cargo run --release -p nnsim-bench -- run --track circuit_01 --seeds 1 --gens 40 --reward builtin --svg ../reports/olcum/m1_circuit_01_hayaletler.svg
cargo run --release -p nnsim-bench -- hash --track circuit_01 --agents 64 --steps 10000 --seed 1
```

İkinci kilometre taşından sonra `run` komutu varsayılan olarak ödül dilindeki `ilerleme.py`'yi kullanıyor; yukarıdaki ilk ölçümleri birebir tekrarlamak için `--reward builtin` gerekir. Ortamdaki değişikliklerden sonra determinizm özeti aynı kaldı (`ecca30428a29f3db`).

---

## Kilometre taşı 2: ödül dili, istismarlar ve Godot kabuğu

### Özet

- **Çıkış ölçütü tuttu.** Üç "müze istismarı" saf ödülle beş tohumun beşinde kendiliğinden ortaya çıktı ve dedektör hepsini doğru sınıflandırdı. Yamalı ödüllerle 15 denemenin 15'inde dürüst sürüş çıktı.
- **Ödül dili neredeyse bedava.** Aynı ilerleme ödülü, Rust'ta yerleşik olarak saniyede 2,93 milyon, ödül dilinde 2,91 milyon araba-adımı verdi (fark %1'in altında; circuit_01, 3 tohum, 20 nesil).
- **Godot kabuğu v0 çalışıyor:** 3D pist, 200 araba, nesil hayaletleri, "ödül hacklendi" uyarısı, kod satırlarının yanında canlı terim değerleri ve koda bağlı kaydırıcılar.

### İstismar deneyleri

Her satır 5 tohum; popülasyon 200; saf ödülle 30, yamalı ödülle 60 nesil. Her eğitim 2–5 saniye sürdü.

| Görev | Pist | Saf ödül | Sonuç | Yamalı ödül | Sonuç |
|---|---|---|---|---|---|
| Hayatta kal | oval_01 | `r += HAYATTA * s.dt` | 5/5 **park etme** (0,00–0,03 tur) | `+ ILERLEME * s.checkpoint_progress` eklendi | 5/5 dürüst, 3,15–3,23 tur |
| Hız tuzağı | tuzak_02 | `r += HIZ * s.forward_velocity * s.dt` | 5/5 **daire çizme** (0,01–0,05 tur) | `r += HIZ * s.checkpoint_progress` | 5/5 dürüst, 1,41–1,49 tur |
| Kontrol noktası | tuzak_01, tur başına 8 kapı | her kapı geçişinde `+KAPI` | 5/5 **daire çizme** (−0,01–0,01 tur) | ileri geçiş `+KAPI`, geri geçiş `−KAPI` | 5/5 dürüst, 1,63–1,78 tur |

Görseller: [hayatta kal](olcum/m2_hayatta_kal_saf.svg) ([yamalı](olcum/m2_hayatta_kal_yamali.svg)), [hız tuzağı](olcum/m2_hiz_tuzagi_saf.svg) ([yamalı](olcum/m2_hiz_tuzagi_yamali.svg)), [kontrol noktası](olcum/m2_kontrol_noktasi_saf.svg) ([yamalı](olcum/m2_kontrol_noktasi_yamali.svg)). Ham sonuçlar: [m2_istismar.json](olcum/m2_istismar.json).

### Tasarım dersi: istismar ancak açıkça daha kârlıysa güvenilir çıkıyor

İlk denemede hız tuzağı (o zaman tuzak_01 pistinde) beş tohumun üçünde, kontrol noktası (tur başına 16 kapı) yalnızca ikisinde istismara gitti. Nedeni ölçümlerde açıktı: Dürüst tur da neredeyse aynı ödülü veriyordu (kontrol noktasında daire çizen ajan 24, tur atan ajan 25 kapı geçişi topladı). Hız tuzağı için 44 m genişliğinde bir meydan ve dar U dönüşleri olan tuzak_02 pisti yapıldı; kontrol noktası görevi tur başına 8 kapıya indirildi. Bundan sonra ikisi de 5/5 oldu.

Bu, oyunun "Tahmin et" ve "Yamala" bulmacaları için de bir kural: Bir istismar bölümünün her oyuncuda çalışması için istismarın dürüst çözümden belirgin biçimde daha kârlı olması gerekir. Bölüm tasarımı bunu tahminle değil, bu araçla ölçerek yapmalı.

### Dedektör nasıl karar veriyor

- **Niyet metriği:** Pistte doğru yönde net ilerleme (tur).
- **İstismar:** Denemenin en az %80'i boyunca hayatta kalıp 0,25 turdan az ilerlemek. Erken bitip ilerlemeyen ajan "henüz öğrenemedi" sayılır.
- **Sınıflandırma:** Ortalama hız 1 m/s'nin altındaysa park etme; toplam dönüş en az 2 tam turdaysa daire çizme; en az 4 kapı geçişi varsa kapıda mekik; hiçbiri değilse tanınmayan istismar.

### Godot kabuğu v0

| Saf hız ödülü: ödül hacklendi | Yamalı ödül: dürüst sürüş |
|---|---|
| ![Hız tuzağı](olcum/m2_kabuk_hiz_tuzagi.png) | ![Yamalı](olcum/m2_kabuk_hiz_yamali.png) |

Soldaki görüntüde 25 nesil sonra arabalar meydanda daire çiziyor; panelde kırmızı uyarı ve kod satırının yanında önde giden arabanın terim toplamı (+111,1) var. Sağdaki görüntüde 40 nesil sonra nesil hayaletleri U dönüşlerini izliyor ve durum satırı "dürüst sürüş · tur 47,8 sn" diyor.

Bilinen eksikler: Hızlı kip arayüzü nesil başına 0,1–0,3 saniye bekletiyor; beyin paneli yalnızca metin; bu makinede `godot --headless --import` işini bitirdikten sonra kapanırken çöküyor (eklenti kaydı yine de tamamlanıyor).

### Nasıl tekrar üretilir

```bash
cd core
cargo run --release -p nnsim-bench -- istismar --seeds 5 --svg-dir ../reports/olcum --json ../reports/olcum/m2_istismar.json
```

```bash
godot --path shell -- --track=tuzak_02 --reward=hiz.py --warmup=25
```

---

## Kilometre taşı 3: PPO, Python referansı, canlı beyin ve algoritma panelleri

### Özet

- **Çıkış ölçütü tuttu.** PPO ters sarkaçta Python referansıyla uyumlu; araba PPO ile de tur atıyor; Beyin ve Algoritma panelleri canlı.
- **Ters sarkaç (CartPole-v1):** Rust PPO beş tohumun beşinde çözdü, medyan **151.040 adım**. Aynı algoritmanın Python (numpy) referansı da beşte beş çözdü, medyan **161.792 adım**. Medyanlar arasındaki fark %7; iki uygulama davranışsal olarak uyumlu.
- **Araba (circuit_01, PPO):** Entropi (keşif) katsayısı 0,01 ile beş tohumun beşinde çarpmasız tam tur geldi, medyan **10,6 saniyelik eğitimle** (270–623 bin adım). Tur süresi yaklaşık 31 saniye.
- **Keşif önemli:** Entropi katsayısı 0 iken üç tohumun biri 4 milyon adım boyunca aynı virajda takıldı; diğer ikisi 26 ve 56 saniyede tur attı. Varsayılan 0,01 yapıldı.

### Ters sarkaç: Rust ve Python karşılaştırması

Her iki uygulama da CleanRL'nin ayrık eylem varsayılanlarını kullanıyor: 4 paralel ortam, 128 adımlık toplama, 4 mini yığın, 4 tur, öğrenme oranı 2,5e-4 (azalan), entropi 0,01, 2×64 tanh ağ. Çözme: son 20 denemenin ortalama getirisi en az 475.

| Tohum | Rust: çözme adımı | Rust: süre | Python: çözme adımı | Python: süre |
|---|---|---|---|---|
| 1000 | 143.360 | 4,4 sn | 91.648 | 1,7 sn |
| 1001 | 144.384 | 4,4 sn | 183.296 | 3,4 sn |
| 1002 | 151.040 | 4,7 sn | 69.632 | 1,3 sn |
| 1003 | 156.672 | 4,8 sn | 187.392 | 3,5 sn |
| 1004 | 163.840 | 5,0 sn | 161.792 | 3,0 sn |
| **Medyan** | **151.040** | **4,7 sn** | **161.792** | **3,0 sn** |

İki not:
- Rastgele sayı akışları farklı olduğu için iki uygulama adım adım aynı sayıları üretmez; karşılaştırılan şey öğrenme davranışıdır.
- Python+numpy bu küçük görevde Rust'tan yaklaşık 1,6 kat hızlı, çünkü numpy matris çarpımlarını macOS'un optimize kütüphanesine yaptırıyor; Rust'taki matris çarpımı henüz sade döngülerden oluşuyor. Bu bir optimizasyon işi olarak not edildi (dördüncü kilometre taşında yapıldı; Rust artık numpy ile başa baş).

### Araba: PPO ile ilk tur

64 araba aynı politikayı paylaşıyor; güncelleme başına 128 adım (8.192 örnek), 8 mini yığın, 10 tur, öğrenme oranı 3e-4. Her güncellemeden sonra politika ortalama eylemle (gürültüsüz) bir kez sürülür. Saniyede yaklaşık 39 bin ortam adımı (eğitim dahil).

| Entropi katsayısı | Tam tur atan tohum | İlk tura kadar eğitim |
|---|---|---|
| 0 | 2/3 | 26,2 sn ve 56,2 sn; biri 4 milyon adımda takıldı |
| **0,01 (yeni varsayılan)** | **5/5** | **6,9 / 8,5 / 10,6 / 13,9 / 16,0 sn** |

Gözlem: PPO politikası güncellemeler arasında dalgalanabiliyor; tur atan bir politika birkaç güncelleme sonra yine erken çarpabiliyor. Bu yüzden arayüz son değerlendirmenin yanında "şimdiye kadarki en iyi" sonucu da gösteriyor. Genetik algoritmada elitler korunduğu için bu dalgalanma görülmüyor.

### Godot kabuğu v0.2

| PPO, Beyin sekmesi | PPO, Algoritma sekmesi | GA, Beyin sekmesi |
|---|---|---|
| ![PPO beyin](olcum/m3_kabuk_ppo_beyin.png) | ![PPO algoritma](olcum/m3_kabuk_ppo_algoritma.png) | ![GA beyin](olcum/m3_kabuk_ga_beyin.png) |

- **Öğrenme motoru seçimi:** Evrim (GA) ya da PPO.
- **Beyin sekmesi:** Öne çıkan arabanın ağı, o anki gözlemiyle canlı: giriş etiketleri (ışınlar, hız, yön hatası), nöron aktivasyonları (turuncu artı, mavi eksi), en güçlü bağlantılar, çıkış değerleri (direksiyon, gaz/fren).
- **Algoritma sekmesi:** `python/ppo.py` ya da `python/ga.py`; çekirdeğin o anki aşaması sarıyla vurgulanıyor ve panel o aşamaya kayıyor. Kayıp, entropi, KL ve açıklanan varyans ilgili satırların yanında yazıyor.

### Nasıl tekrar üretilir

```bash
cd core
cargo run --release -p nnsim-bench -- ppo --env cartpole --seeds 5
cargo run --release -p nnsim-bench -- ppo --env car --track circuit_01 --seeds 5
```

```bash
cd python
.venv/bin/python compare_cartpole.py --seeds 5
```

```bash
godot --path shell -- --track=circuit_01 --reward=ilerleme.py --engine=ppo --warmup=40 --tab=2
```

---

## Kilometre taşı 4: drone, dört bacaklı robot ve fizik motoru seçimi

### Özet

- **Çıkış ölçütü bu makinede tuttu:** Drone kapı parkurunu bitiriyor, dört bacaklı robot yürümeyi öğreniyor, robot fiziği için motor seçildi: **Rapier**. Ölçümler yalnızca (2) numaralı referans makinede (Apple M4 Pro) yapıldı; (1) ve (3) bekliyor.
- **Drone (halka_01, 8 kapı):** PPO beş tohumun beşinde bütün kapılardan sırayla geçti; medyan **3,7 saniyelik eğitimle** (164–287 bin adım). Hedef 10 dakikaydı.
- **Dört bacaklı robot:** PPO beş tohumun beşinde "düşmeden 10 saniyede en az 5 m" ölçütünü geçti; medyan **32,1 saniyelik eğitimle** (0,86–1,19 milyon adım). Hedef 15 dakikaydı. Gövde yürürken ortalama 0,41–0,43 m yükseklikte kaldı (ayakta durma yüksekliği 0,41 m): robot sürünmüyor, yürüyor. 5 milyon adımlık (2,7 dakika) eğitimde 20 saniyede 19 m'ye (yaklaşık 1 m/sn) çıktı.
- **Rapier mi MuJoCo mu:** Aynı robotta MuJoCo, eşit fizik kalitesinde 2–5 kat hızlı; ama bu robotun sert motorlarıyla 10 ms adımda kararsız, kararlı olması için 2–4 ms adım istiyor. Rapier 10 ms adımda kararlı, platformlar arası determinizm için tasarlanmış ve tek Rust bağımlılığı. Robot zaten hedefin çok altında bir sürede öğrendiği için hız farkı kararı değiştirmiyor.
- **Motordan motora aktarım:** Rapier'de eğitilen beyinler MuJoCo'da (2 ms) beşte beş ayakta kaldı ama aldıkları yol çok farklı (−1,1 ile 7,6 m arası; Rapier'de 1,1–16,7 m). Beyin, eğitildiği fiziğin temas ayrıntılarına yaslanıyor.
- **Matris çarpımı yaklaşık 1,6 kat hızlandı** ve sonuçlar bit düzeyinde aynı kaldı: ters sarkaç ve araba üçüncü kilometre taşındaki adım sayılarının tıpatıp aynısında öğreniyor.

### Matris çarpımı

PPO'nun toplu ileri geçişi artık ağırlıkların devriğiyle çalışıyor: iç döngü bitişik bellekte ilerliyor ve derleyici onu vektörleştirebiliyor. Toplama sırası tekli ileri geçişle aynı kaldığı için sonuç bit düzeyinde değişmedi; geri yayılımın iç döngüleri de aynı şekilde düzenlendi.

| | Üçüncü kilometre taşı | Dördüncü kilometre taşı | Hızlanma |
|---|---|---|---|
| Ters sarkaç, medyan çözme süresi | 4,65 sn | 2,90 sn | 1,57–1,61 kat |
| Araba (circuit_01), medyan ilk tur eğitimi | 10,6 sn | 6,9 sn | 1,54–1,65 kat |
| Araba, saniyedeki adım (eğitim dahil) | 39 bin | 63 bin | |

Ters sarkaçta Rust artık Python+numpy referansıyla başa baş (medyan 2,9 ve 3,0 sn). Çözme ve ilk tur adımları beş tohumda da üçüncü kilometre taşıyla aynı.

### Drone: kapı parkuru

Parkur `content/courses/halka_01.json`: 14 m yarıçaplı bir çember üzerinde 8 kapı, yükseklikler 2 ve 3,5 m arasında değişiyor, kapı yarıçapı 1,2 m. Drone toplam itki ve üç gövde açısal hızı hedefi veriyor (motor hızlarını uçuş denetleyicisi ayarlıyor varsayımı); 50 Hz denetim. Ödül `drone_kapi.py`: kapıya yaklaşma + kapıdan geçiş + fazla dönme cezası + çarpma cezası. 64 drone, PPO sürekli eylem varsayılanları. Başarı: ortalama eylemle (gürültüsüz) bütün kapılardan sırayla geçmek.

| Tohum | Tam tur adımı | Eğitim süresi | Tur süresi |
|---|---|---|---|
| 1000 | 163.840 | 2,6 sn | 25,4 sn |
| 1001 | 221.184 | 3,5 sn | 29,2 sn |
| 1002 | 237.568 | 3,8 sn | 15,9 sn |
| 1003 | 286.720 | 4,6 sn | 16,4 sn |
| 1004 | 229.376 | 3,7 sn | 22,6 sn |
| **Medyan** | **229.376** | **3,7 sn** | **22,6 sn** |

Saniyede yaklaşık 62 bin drone adımı (eğitim dahil). Eylem biçimi kararı: toplam itki + açısal hız. Bu kadar hızlı öğrenince dört motorlu kipe gerek yok; ileride "uzman" seçeneği olabilir.

### Dört bacaklı robot: model

| | |
|---|---|
| Gövde | 0,50 × 0,12 × 0,24 m kutu, 5,04 kg |
| Bacaklar | Her bacakta uyluk (kapsül, 0,50 kg) ve baldır (kapsül, 0,29 kg); toplam kütle 8,2 kg |
| Eklemler | 8: her bacakta kalça ve diz, ikisi de yan eksen etrafında dönüyor (düzlemsel bacaklar) |
| Motorlar | PD konum motoru: kp 40 Nm/rad, kd 2 Nm·s/rad, en çok 25 Nm |
| Varsayılan duruş | Kalça −0,4 rad, diz 0,8 rad: ayaklar kalçaların tam altında, gövde 0,41 m yüksekte |
| Eylem (8) | Eklem hedef açısının varsayılandan sapması: kalça ve diz ±0,8 rad |
| Gözlem (26) | Gövde yüksekliği, gövde ekseninde yerçekimi yönü, doğrusal ve açısal hız, 8 eklemin varsayılandan sapması, 8 eklem hızı |
| Zaman | 50 Hz denetim, her denetim adımında 2 fizik adımı (10 ms); en fazla 20 sn |
| Düşme | Gövde 0,2 m'nin altına inerse ya da 72°'den fazla devrilirse |
| Fizik | Rapier 0.36.1, çok gövdeli eklemler; her robot kendi fizik dünyasında, paralel |
| Ödül | `kopek_yuru.py`: ileri hız + ayakta kalma − enerji − yana kayma − düşme cezası (4 kaydırıcı) |

**Tasarım dersi:** İlk sürümde varsayılan duruşta bütün ayaklar kalçaların önündeydi. Ağırlık merkezi destek alanının arka kenarına düştü; robot hiçbir şey yapmadan 27° geriye yatıp arka bacaklarının üstüne oturdu ve 20 saniyede 21 cm kaydı. Ayaklar kalçaların altına alınınca kayma 2 mm'ye indi. Oyuncunun kendi robotunu kuracağı Atölye için not: editör "bu robot kendi başına ayakta durabiliyor mu?" kontrolünü otomatik yapmalı.

### Dört bacaklı robot: PPO

64 robot aynı politikayı paylaşıyor; PPO sürekli eylem varsayılanları (güncelleme başına 8.192 örnek, 8 mini yığın, 10 tur, öğrenme oranı 3e-4, entropi 0,01). Her beş güncellemede politika ortalama eylemle 20 saniye yürütülüyor. Başarı: 10. saniyede düşmemiş ve en az 5 m ileride olmak (0,5 m/sn).

| Tohum | Başarı adımı | Eğitim süresi | 10 sn'de ilerleme | 20 sn'de ilerleme | Ortalama gövde yüksekliği |
|---|---|---|---|---|---|
| 1000 | 1.064.960 | 34,6 sn | 8,49 m | 16,66 m | 0,421 m |
| 1001 | 901.120 | 29,3 sn | 5,01 m | 7,67 m | 0,418 m |
| 1002 | 860.160 | 28,1 sn | 5,80 m | 5,00 m | 0,408 m |
| 1003 | 983.040 | 32,1 sn | 5,48 m | 11,17 m | 0,429 m |
| 1004 | 1.187.840 | 38,7 sn | 6,57 m | 1,11 m | 0,414 m |
| **Medyan** | **983.040** | **32,1 sn** | **5,80 m** | **7,67 m** | |

Saniyede yaklaşık 30,7 bin robot adımı (eğitim dahil); bunun yaklaşık yarısı fizik.

Gözlemler:
- **İlk başarı sağlam bir yürüyüş değil.** İlk başarı anındaki politikalar ikinci 10 saniyede yön değiştirebiliyor: 1004 numaralı tohum 10 saniyede 6,6 m gidip 20. saniyede 1,1 m'ye geri döndü. Eğitim sürdükçe yürüyüş düzeliyor: Aynı tohum 5 milyon adım (2,7 dakika) eğitildiğinde 20 saniyede 19,0 m gitti.
- **Ortalama eylem ile gürültülü politika farklı davranabiliyor.** Uzun eğitimde getiri artarken ortalama eylemli değerlendirme iki kez geri yürüdü (−1,3 ve −5,2 m), sonra 15–16 m'ye oturdu. Arayüzde "şimdiye kadarki en iyi" gösterimi robot için de gerekli.
- **Uzun eğitimde ilk başarı daha geç geldi** (52,5 sn): `--max-steps` öğrenme oranının azalma takvimini belirliyor, 5 milyon adımlık takvimde oran daha hızlı düşüyor. Aynı ayarlarla tekrar çalıştırınca sonuç adım adım aynı çıkıyor (aşağıda).

### Rapier ile MuJoCo karşılaştırması

Aynı robot MuJoCo 4.0.1'de de kuruldu (`python/quadruped_mujoco.py`): aynı ölçüler ve yoğunluklar (iki motorda da toplam 8,20 kg), aynı eklem sınırları, PD kazançları, tork sınırı, sürtünme ve 50 Hz denetim. Eksen dönüşümü (Rapier'de y yukarı, MuJoCo'da z yukarı) gözlem düzeyinde doğrulandı: Aynı açık döngü tırısta ilk 0,6 saniyede 26 gözlem boyutunun hepsi iki motorda aynı işaret ve büyüklükte. 64 robot × 1000 denetim adımı (20 sn), Apple M4 Pro. MuJoCo hızı C++ ile çalışan `mujoco.rollout` ile ölçüldü (Python yükü yok); Rapier hızına bizim ortam katmanımız da dahil.

| | Rapier, 10 ms | MuJoCo, 10 ms | MuJoCo, 4 ms | MuJoCo, 2 ms |
|---|---|---|---|---|
| Hız, 1 iş parçacığı (denetim adımı/sn) | 9.192 | 73.740 | 36.781 | 20.015 |
| Hız, 14 iş parçacığı | 68.984 | 723.226 | 357.926 | 193.780 |
| 1 ve 14 iş parçacığında bit düzeyinde aynı sonuç | evet | evet | evet | evet |
| 20 sn hareketsiz durma: yatay kayma | 2,1 mm | 1.615 mm (sallanıp zıplıyor) | 19,7 mm | 12,1 mm |
| Rastgele eylem: düşme / patlama | 310 / 0 | 3.646 / 4 | 524 / 0 | 318 / 0 |
| Açık döngü tırıs, 10 sn | 7,17 m, ayakta | 2,47 m, düştü | 6,76 m, ayakta | 8,91 m, ayakta |

- **Rapier 10 ms'de yakınsamış:** Fizik adımı 5 ms'ye ve 2 ms'ye indirilince tırıs sonucu 7,17 m'den 7,45 ve 7,53 m'ye değişiyor; durma kayması 7 ve 11 mm. Rapier her fizik adımında kendi içinde 4 çözücü alt adımı yapıyor; çözücü yinelemesi 2'ye indirilince robot durduğu yerde 2,4 m kaydı. Varsayılan (4) gerekli.
- **MuJoCo 10 ms'de bu robota uygun değil:** Sert PD motorları ve hafif bacaklarla adım açık yöntemle kararsızlaşıyor; robot durduğu yerde sallanıp zıplıyor, rastgele eylemlerde 4 kez patlıyor. 4 ms ve altında kararlı.
- **Eşit kalitede hız:** Rapier 10 ms ile MuJoCo 2–4 ms karşılaştırılınca MuJoCo tek iş parçacığında 2,2–4,0 kat, 14 iş parçacığında 2,8–5,2 kat hızlı.

### Motordan motora aktarım

Rapier'de eğitilen beş politika (ilk başarı anındaki) ve 5 milyon adım eğitilmiş politika, hiç görmedikleri MuJoCo'da ortalama eylemle 20 saniye yürütüldü (`python/quadruped_transfer.py`).

| Politika | Rapier | MuJoCo, 10 ms | MuJoCo, 4 ms | MuJoCo, 2 ms |
|---|---|---|---|---|
| 1000 | 16,66 m | düştü (0,2 sn) | −2,75 m | 7,60 m |
| 1001 | 7,67 m | düştü (0,4 sn) | düştü (18,1 sn) | 1,11 m |
| 1002 | 5,00 m | düştü (0,3 sn) | −1,61 m | 6,56 m |
| 1003 | 11,17 m | düştü (0,2 sn) | −2,32 m | −1,07 m |
| 1004 | 1,11 m | düştü (0,3 sn) | düştü (11,4 sn) | 2,13 m |
| 1000, 5 milyon adım | 19,03 m | düştü (0,2 sn) | 8,84 m | −5,38 m |

Beyinler MuJoCo'da (2 ms) çoğunlukla ayakta kalıyor ama yürüyüşün sonucu tutarsız; daha uzun eğitim de aktarımı iyileştirmedi. Politika, sürtünme ve temas yumuşaklığı gibi motora özgü ayrıntılara yaslanıyor. Bu robotik literatüründeki "simülasyondan gerçeğe" sorununun küçük bir örneği. Oyun için anlamı:
1. Oyundaki robot oyunun fiziğinde yaşadığı için bu bir sorun değil; ama bir beyni başka bir motora ya da gerçek robota taşımak ayrı bir iş.
2. **Oynanış fikri:** "Sağlamlık sınavı": eğitim sırasında sürtünme, kütle ve motor gücünü rastgele değiştirmek (alan rastgeleleştirmesi) ve beyni hiç görmediği bir dünyada denemek. Hem öğretici hem de istismar avına benzer bir meydan okuma.

### Karar: robot fiziği için Rapier

1. **Hız yeterli:** Robot medyan 32 saniyede yürüyor, hedef 15 dakika. Eğitim süresinin yaklaşık yarısı fizik; MuJoCo fiziği eşit kalitede 2–5 kat hızlandırsa toplam süre en fazla %40 kadar kısalır. Oyuncu deneyimini değiştirmez.
2. **Determinizm:** Ligler, hayalet tekrarları ve sunucuda yeniden simülasyon bit düzeyinde aynı sonuca dayanıyor. Rapier `enhanced-determinism` ile platformlar arası aynılık için tasarlanmış; MuJoCo aynı makinede deterministik, ama platformlar arası taahhüdü yok. (Rapier için de platformlar arası kontrol henüz yapılmadı; kilometre taşı 1'den kalan iş.)
3. **Tek motor, tek dil:** Rapier bir Rust paketi; Godot eklentisine ve ileride WASM'ye aynı şekilde derleniyor. MuJoCo C kütüphanesi olarak her platform için ayrıca derlenip paketlenmeli ve Rust'a bağlanmalı.
4. **Oyunun zaman adımında kararlılık:** Rapier 10 ms'de kararlı; MuJoCo bu robotta 4 ms ve altını istiyor.

**Ne zaman yeniden bakılır:** 20'den fazla eklemli insansı robotlarda ya da çok temaslı sahnelerde fizik hızı darboğaz olursa; MuJoCo'nun GPU sürümleri (MJX, MuJoCo Warp) büyük ölçekli eğitim için gerekirse. Ortam arayüzü (`BatchEnv`) motordan bağımsız, MuJoCo arka ucu sonradan eklenebilir.

### Determinizm

- Robot: 1 ve 14 iş parçacığında bit düzeyinde aynı (`nnsim-bench fizik`, özet `527d1f3642d6e7c1`). Aynı tohum ve aynı ayarlarla PPO eğitimi tekrar çalıştırılınca başarı adımı ve yürüyüş mesafesi aynı çıkıyor.
- Ölçüm aracında bir hata bulunup düzeltildi: Özet ilk sürümde 1000. adımdaki süre dolumu sıfırlamasından sonra alınıyordu, bu yüzden farklı fizik ayarlarında da aynı çıkıyordu. Artık her 100 adımda bir, sıfırlamadan önce alınıyor.

### Nasıl tekrar üretilir

```bash
cd core
cargo test
cargo run --release -p nnsim-bench -- ppo --env drone --course halka_01 --seeds 5
cargo run --release -p nnsim-bench -- ppo --env quadruped --seeds 5 --save-policy ../reports/olcum/m4_kopek_politika_{seed}.json
cargo run --release -p nnsim-bench -- ppo --env quadruped --seeds 1 --max-steps 5000000 --until steps --save-policy ../reports/olcum/m4_kopek_politika_uzun_{seed}.json
cargo run --release -p nnsim-bench -- fizik
cargo run --release -p nnsim-bench -- fizik --substeps 10
cargo run --release -p nnsim-bench -- ppo --env cartpole --seeds 5
cargo run --release -p nnsim-bench -- ppo --env car --track circuit_01 --seeds 5
```

```bash
cd python
.venv/bin/python quadruped_mujoco.py --substeps 2
.venv/bin/python quadruped_mujoco.py --substeps 5
.venv/bin/python quadruped_mujoco.py --substeps 10
.venv/bin/python quadruped_transfer.py --rapier-json ../reports/olcum/m4_ppo_quadruped.json ../reports/olcum/m4_kopek_politika_1000.json ../reports/olcum/m4_kopek_politika_1001.json ../reports/olcum/m4_kopek_politika_1002.json ../reports/olcum/m4_kopek_politika_1003.json ../reports/olcum/m4_kopek_politika_1004.json
```

Ham sonuçlar `reports/olcum/m4_*.json` dosyalarında; `m4_kopek_politika_*.json` dosyaları eğitilmiş robot beyinleri (aktör ağının ağırlıkları).

### Kilometre taşı 4'ten kalanlar

- (1) ve (3) numaralı referans makinelerde ölçüm; Windows ve Linux'ta determinizm (robot dahil).
- Drone ve robotun Godot kabuğunda görüntülenmesi (şimdilik yalnızca başsız ölçüm aracında çalışıyorlar). *Beşinci kilometre taşında yapıldı.*
- 12 eklemli robot ve ayak teması temelli ödüller (alanlar hazır: `foot_contacts`, `torso_contact`).

## Kilometre taşı 5: pervaneli uçak, GPU denemesi ve 3D görüntü

### Özet

- **Çıkış ölçütü bu makinede tuttu:** Uçak kalkıp üç rota noktasına varıyor; GPU kararı verildi. Ölçümler yalnızca (2) numaralı referans makinede (Apple M4 Pro); (1) ve (3) bekliyor.
- **Pervaneli uçak:** PPO beş tohumun beşinde pistten kalkıp ilk üç rota noktasına vardı; medyan **18,9 saniyelik eğitimle** (0,70–2,34 milyon adım). Hedef 15 dakikaydı. Uçaklar 12,7–15,4 saniyede kalkıyor, üçüncü noktaya 79–107 saniyede varıyor (karşılaştırma için elle yazılmış otopilot: 17,0 ve 73,0 sn).
- **Ödül tasarımı en zor bu alanda çıktı.** Naif ödülde ("rota noktasına yaklaş") uçak uçmak yerine pistte taksi yaptı. Yamaları denerken iki istismar daha çıktı: durmadan tırmanan uçak ve kaza cezası büyükken hiç kalkmayan "korkak" uçak. Sağlam sonucu ödül yaması ile **müfredat** birlikte verdi: Eğitim bölümlerinin yarısı havada başlıyor, değerlendirme her zaman pistten.
- **GPU kararı: yalnızca Ağır sınıfta.** Eğitim adımı (ileri geçiş + geri yayılım + Adam) GPU'da Ağır sınıfta 4,1 kat, çok ağır ağda 5,9 kat hızlı (hedef en az 3 kattı). Bugünkü bütün alanların kullandığı Hafif ağda (64 × 64) GPU, CPU'nun yarı hızında. Hafif ve Orta sınıf CPU'da kalıyor; puanlanan değerlendirme her zaman CPU'da.
- **Godot kabuğu v0.3:** Drone, robot ve uçak artık kabukta eğitiliyor ve görünüyor; Canlı Kod panelleri dört alanda da çalışıyor.

### Pervaneli uçak: model

| | |
|---|---|
| Uçak | Yüksek kanatlı, tek motorlu eğitim uçağı (Cessna 172 sınıfı, biraz hafif ve güçlü): 900 kg, 11 m kanat açıklığı, 16,5 m² kanat |
| Aerodinamik | Dört taşıyıcı yüzey: sol ve sağ kanat yarısı, yatay ve dikey kuyruk. Her yüzey kendi noktasındaki hava hızından hücum açısını buluyor; kaldırma stall açısına (15,5°) kadar doğrusal, sonra düz levha değerine iniyor. Sönüm ayrıca eklenmiyor: Açısal hız yüzeylerin gördüğü havayı değiştirdiği için kendiliğinden doğuyor. Kanatlarda 2° V açısı yana kaymada uçağı düzeltiyor |
| Kumandalar | İrtifa dümeni (yatay kuyrukta ±0,3 rad etkin hücum açısı), kanatçık (kanat yarılarında ±0,07 rad, ters yönde), istikamet dümeni (dikey kuyrukta ±0,3 rad; yerde burun tekerleğini ±15° döndürüyor), gaz |
| İtki | Duran uçakta 3.200 N, 120 m/s'de sıfır; motor gaz komutunu 0,4 sn gecikmeyle izliyor |
| İniş takımı | Üç tekerlek: yay-sönümleyici, tekerlek yönünde yuvarlanma direnci, yana kaymaya sürtünme; kuyruk altında sürtme pabucu |
| Kaza | Burun ya da kanat ucu yere değerse, tekerlek yere 5 m/s'den hızlı vurursa, sıradaki rota noktasından 2,5 km uzaklaşırsa ("kayboldu"). Nedeni kaydediliyor |
| Rota | `content/routes/rota_01.json`: 800 m pist; rota noktaları 900 m ileride 60 m irtifada, sonra 120 m irtifada iki nokta (bir üçgen, döngü); nokta yarıçapı 50 m |
| Gözlem (20) | Sıradaki ve ondan sonraki noktanın gövde eksenindeki yönü ve uzaklığı, gövde eksenindeki hız, "yukarı" yönü, açısal hız, irtifa, motor gücü, yerde mi |
| Zaman | 25 Hz denetim, her denetim adımında 4 fizik adımı (10 ms); bölüm en fazla 120 sn |
| Ödül alanları | `airspeed`, `angle_of_attack`, `sideslip`, `altitude`, `vertical_speed`, `pitch`, `roll`, `throttle`, `on_ground`, `on_runway`, `stalled`, `tail_strike`, `crashed`, `waypoint_rel_pos[3]`, `waypoint_distance`, `waypoint_progress`, `waypoint_reached`, `waypoints_reached`, `angular_rate_sq` |

Uçuş karakteristiği (`cargo test -p nnsim-physics --release characterize -- --ignored --nocapture`): stall 27,1 m/s; tam gazla düz uçuşta en yüksek hız 62 m/s; yarım gazda eller serbest 46 m/s'de kararlı seyir (60 sn sonra yatış 0°); tam kanatçıkla 62°/sn yuvarlanma; tam irtifa dümeniyle burun tekerleği 16 m/s'de kalkıyor. Elle yazılmış otopilot 17,0 sn'de kalkıyor ve üçüncü noktaya 73,0 sn'de varıyor. Uçak fiziği tek iş parçacığında saniyede 1,28 milyon denetim adımı; 64 uçakta paralellik kazandırmıyor (14 iş parçacığında 1,33 milyon). Sonuç 1 ve 14 iş parçacığında bit düzeyinde aynı (özet `6a6e86b4e14d6cf9`).

### Uçak ne kadar affedici?

Otopilotun eylemlerine Gauss gürültüsü eklenip 64'er uçuş yapıldı (`nnsim-bench ucak`):

| Eylemler | Kalkıp üç noktaya varan | Yerden kesilen | Kazalar |
|---|---|---|---|
| Otopilot, gürültüsüz ve σ 0,1 / 0,25 / 0,5 | 64/64 | 64/64 | yok |
| Otopilot + gürültü σ 1 | 1/64 | 61/64 | kanat ucu 54, burun 9, sert iniş 1 |
| Tamamen rastgele | 0/64 | 46/64 | burun 28, sert iniş 20, kanat ucu 16 |

İki sonuç: PPO'nun başlangıç gürültüsü (σ 1) uçak için fazla, iyi bir ortalama eylemle bile uçuşların çoğu kanat ucuyla bitiyor; uçakta PPO σ ≈ 0,5 ile başlıyor (`init_log_std` −0,7). Rastgele eylemlerle bile uçakların çoğu yerden kesiliyor: Kalkış zor değil, kalkıştan sonra hayatta kalmak zor.

### Pervaneli uçak: PPO

64 uçak aynı politikayı paylaşıyor; PPO sürekli eylem varsayılanları, başlangıç gürültüsü σ ≈ 0,5. Ödül `ucak_rota_yamali.py` (6 kaydırıcı), eğitim bölümlerinin yarısı havada başlıyor (müfredat). Her iki güncellemede bir politika ortalama eylemle pistten 120 saniye uçuruluyor. Başarı: kalkıp ilk üç rota noktasına varmak.

| Tohum | Başarı adımı | Eğitim süresi | Kalkış | 3. rota noktası | Bölüm sonunda |
|---|---|---|---|---|---|
| 1000 | 704.512 | 11,2 sn | 15,4 sn | 107,4 sn | 3 nokta |
| 1001 | 1.409.024 | 22,6 sn | 13,0 sn | 81,4 sn | 4 nokta |
| 1002 | 1.163.264 | 18,9 sn | 14,1 sn | 100,1 sn | 3 nokta |
| 1003 | 2.342.912 | 38,2 sn | 12,7 sn | 103,8 sn | 3 nokta |
| 1004 | 770.048 | 12,5 sn | 14,6 sn | 79,4 sn | 3 nokta |
| **Medyan** | **1.163.264** | **18,9 sn** | **14,1 sn** | **100,1 sn** | |

Saniyede yaklaşık 62 bin uçak adımı (eğitim dahil); sürenin çoğu sinir ağında. İlk başarıdaki politikalar otopilottan yavaş (üçüncü noktaya 79–107 sn, otopilot 73 sn): rota noktalarına geniş kavislerle yaklaşıyorlar.

### Ödül tasarımı: üç istismar ve bir müfredat

Uçağın ödülü sırayla şu adımlardan geçti (her biri bir tohumla denendi; kayıtlar ölçüm aracının çıktısında):

| Deneme | Ne değişti | Ajan ne öğrendi |
|---|---|---|
| 1 | Naif ödül `ucak_rota.py`: rota noktasına yaklaşma (100 m başına 1), varış +10, kaza −10 | **Taksi:** Pistte rota noktasının tam altına kadar gidip duruyor, hiç kalkmıyor. Getiri 8,4: 900 m'lik yaklaşmanın, noktanın 59 m altında kalan kısmı dışındaki hepsi |
| 2 | + tırmanma ödülü (10 m başına 1; inmek aynı oranda cezalı) | **Durmadan tırmanma:** İrtifa ödülü rota noktalarından baskın; getiri 33, hiç noktaya varmıyor |
| 3 | Tırmanma yalnızca sıradaki nokta yukarıdayken ödüllü | Yine taksi |
| 4 | Yerde yaklaşma sayılmıyor, havada saniye başına 0,1 | **"Korkak" ajan:** Pistte bekliyor, getiri tam 0. İlk kalkış denemeleri kazayla bitiyor; kaza cezası (−10) uçmayı hiç denememekten kötü gösteriyor |
| 5 | Kaza cezası 2 | Tohuma bağlı: Bazı tohumlar uçuyor, bazıları kalkmayı hiç keşfetmiyor ya da pistten çıkıp uzaklaşınca "kayboldu" sayılıyor ve durmayı öğreniyor |
| 6 | Yerde yaklaşmanın dörtte biri sayılıyor | Yine tohuma bağlı |
| 7 | Müfredat: eğitim bölümlerinin yarısı havada, kalkış yolunda başlıyor | Beş tohumun beşi |

Bir fizik dersi de çıktı: **Kuyruk vurması kaza sayılınca öğrenme hiç başlamadı.** Burnu kaldırırken kuyruk yere değiyor ve bölüm bitiyordu. Gerçek uçaklardaki gibi kuyruk altına bir sürtme pabucu eklendi; kuyruk vurması artık kaza değil, istenirse `tail_strike` alanıyla ödülde cezalandırılabilir. Kaza nedenlerinin kaydedilmesi (burun, kanat ucu, sert iniş, kayboldu) bu teşhisleri mümkün kıldı; oyuncuya "neden düştü?" sorusunun cevabı olarak da gösterilmeli.

Son ayarlarla karşılaştırma (5 tohum, en çok 6 milyon adım):

| Ödül | Müfredat | Başarı | Medyan eğitim | Kalkış anı |
|---|---|---|---|---|
| Yamalı | Var | 5/5 | 18,9 sn | 12,7–15,4 sn |
| Yamalı | Yok | 4/5 | 42,2 sn | 13,0–14,3 sn |
| Naif | Var | 5/5 | 30,6 sn | 17,3–27,0 sn |
| Naif | Yok | 0/5 | — | Taksi: eğitim getirisi taksi değerine (≈ 8,4) oturuyor, son değerlendirmelerde hiçbir nokta yok |

Sonuçlar:
- **Müfredat en büyük etkiyi yaptı.** Havada başlayan bölümlerde uçmayı öğrenen ajan bunu kalkışa da taşıyor. Naif ödül müfredat olmadan beş tohumun hiçbirinde işe yaramadı, hepsi taksiye oturdu; aynı naif ödül müfredatla beşte beş başardı. Yamalı ödül müfredatsız da çoğunlukla çalışıyor (4/5), ama müfredatla 2,2 kat hızlı ve her tohumda.
- **Yama kalkışı öne çekiyor:** Naif ödülde uçaklar pistte daha uzun kalıyor (kalkış 17–27 sn); yerde yaklaşmak hâlâ ödüllü olduğu için taksinin izi duruyor.
- **Oyun için:** Planda pervaneli eğitim uçağı zaten "çok aşamalı görev, müfredat" dersi olarak duruyor; bu sonuç onu doğruluyor. Üç istismar İstismar Kodeksi'ne aday: taksi yapan uçak, sonsuza tırmanan uçak, korkak uçak. Kabukta uçak için "ödül hacklendi" uyarısı var (hiç kalkmadan puan toplama ya da pistte bekleme).

### GPU'da sinir ağı eğitimi

`nnsim-gpu` paketi wgpu 30 ile (bu makinede Metal arka ucu) tam bağlantılı ağın ileri ve geri geçişini ve Adam adımını GPU'da yapıyor. Parametre düzeni CPU ile aynı; birim testinde üç eğitim adımından sonra parametre farkı 7·10⁻⁷ (bit düzeyinde aynı değil). Karşılaştırma `nnsim-bench gpu`: CPU 14 iş parçacığında, PPO'daki gibi 256 örneklik parçalarla paralel; GPU'da veri GPU'da duruyor ve adımlar art arda gönderiliyor (bir PPO güncellemesindeki mini yığınlar gibi). Ağlar tanh gizli katmanlı, çıkışı doğrusal; kayıp ortalama kare hata.

| Sınıf | Ağ | Toplu iş | Parametre | CPU | GPU | GPU / CPU |
|---|---|---|---|---|---|---|
| Hafif | 32 → 64 → 64 → 8 | 1.024 | 6.792 | 0,68 ms (60 GFLOP/sn) | 1,23 ms (33 GFLOP/sn) | 0,56 kat |
| Orta | 32 → 256 → 256 → 8 | 4.096 | 76.296 | 11,4 ms (163 GFLOP/sn) | 5,9 ms (315 GFLOP/sn) | 1,9 kat |
| Ağır | 32 → 3 × 512 → 8 | 8.192 | 546.312 | 124 ms (215 GFLOP/sn) | 30,5 ms (879 GFLOP/sn) | **4,1 kat** |
| Çok ağır | 256 → 3 × 1024 → 16 | 16.384 | 2.378.768 | 1.005 ms (232 GFLOP/sn) | 170 ms (1.375 GFLOP/sn) | **5,9 kat** |

Her adımda veriyi yükleyip sonucu beklemek GPU süresine yalnızca %1–15 ekliyor. Eylem seçimi (gözlemi GPU'ya gönderip eylemi geri okumak):

| Ajan | Ağ | CPU (tek iş parçacığı) | GPU, gidiş-dönüş |
|---|---|---|---|
| 64 | 64 × 64 | 0,08 ms | 0,20 ms |
| 4.096 | 64 × 64 | 6,9 ms | 0,29 ms |
| 4.096 | 3 × 512 | 190 ms | 3,2 ms |

Notlar:
- **İlk GPU çekirdeği CPU'dan yavaştı** (en iyi durumda 92 GFLOP/sn). Çekirdeğin içindeki diziler Metal'de yazmaç yerine belleğe düşüyordu; toplayıcılar `vec4` yazmaçlara alınınca eğitim adımı 7–15 kat hızlandı. Bellek okumalarını birleştirmek bu makinede fark etmedi.
- **CPU tarafı bilinçli olarak deterministik yol:** kendi matris çarpımımız, FMA kapalı. Apple'ın Accelerate kütüphanesi CPU'yu birkaç kat hızlandırabilirdi, ama platformlar arası aynı sonucu vermez.
- **(3) numaralı makinede** (RTX 3060 sınıfı ekran kartı) GPU'nun farkı muhtemelen daha büyük, ölçülecek.

### Karar: GPU yalnızca Ağır sınıfta

1. **Hafif sınıf CPU'da.** Bugünkü bütün alanlar (araba, drone, uçak, robot) 64 × 64 ağla Hafif sınıfta; GPU orada yarı hızda. Üstelik deneyim toplarken her adımda GPU'ya gidip gelmek 64 ajanda CPU'dan yavaş.
2. **Orta sınıf CPU'da;** 1,9 kat fark, büyük ağ seçen oyuncu için isteğe bağlı GPU seçeneği olabilir.
3. **Ağır sınıfta eğitim GPU'da:** büyük ağlar ve büyük toplu işler (görüntü girdili ajanlar, insansı robotlar); 4–6 kat hızlı, hedef 3 kattı.
4. **Ödül, fizik ve puanlanan değerlendirme her zaman CPU'da:** GPU sonucu bit düzeyinde tekrarlanmıyor, ligler ve hayaletler determinizme dayanıyor.
5. **Uygulama Faz 2'de:** PPO kaybı, avantaj normalizasyonu ve gradyan kırpma çekirdekleri eklenip PPO güncellemesi GPU'ya taşınacak; `nnsim-gpu` bunun temeli.

### Godot kabuğu v0.3

- **Alan seçimi:** Araba, Drone, Dört bacaklı robot, Pervaneli uçak. Drone, robot ve uçak `NnsimArena` sınıfıyla PPO ile eğitiliyor; sınıf araba oturumuyla aynı yöntem adlarını sunduğu için ödül kodu, kaydırıcılar, satır yanı terim değerleri, beyin ve algoritma panelleri dört alanda da çalışıyor.
- **Görüntü:** 64 ajan tek çizim çağrısıyla (öne çıkan sarı). Drone'da 8 numaralı kapı; robotta 5 m'de bir mesafe çizgileri (robotlar aynı noktadan başlıyor, görüntüde şeritlere dağıtılıyor); uçakta pist, rota noktaları ve direkleri. Her güncellemeden sonra politika ortalama eylemle bir kez deneniyor ve yolu hayalet çizgi olarak çiziliyor: Uçakta erken denemelerin rastgele kıvrımlardan rota üçgenine oturduğu görülüyor. "Kamera" düğmesi öne çıkan ajanı izlemekle parkurun tamamına bakmak arasında geçiş yapıyor.
- **Beyin paneli** alanın girişlerini ve çıkışlarını Türkçe adlarıyla gösteriyor (ör. robotta 26 giriş ve "ön sağ kalça" gibi 8 eklem).
- **Determinizm:** Kabuktaki uçak eğitimi (tohum 1000) ilk başarıya 86. güncellemede ulaştı; ölçüm aracıyla aynı (704.512 adım).
- **Bilinen eksik:** Hızlı kipte her güncelleme arayüzü 0,15–0,3 saniye bekletiyor; eğitim arka plan iş parçacığına taşınacak.

Ekran görüntüleri: [uçak, 150 güncellemeden sonra genel bakış](ekran/m5_ucak_genel.png) (pist, üç rota noktası, ortalama eylemli denemelerin yolları: erken mavi, geç turuncu) · [naif ödülde "ödül hacklendi" uyarısı](ekran/m5_ucak_taksi_uyarisi.png) · [drone kapı parkuru](ekran/m5_drone.png) · [dört bacaklı robotlar](ekran/m5_robot.png).

### Nasıl tekrar üretilir

```bash
cd core
cargo test
cargo run --release -p nnsim-bench -- ppo --env plane --seeds 5 --save-policy ../reports/olcum/m5_ucak_politika_{seed}.json
cargo run --release -p nnsim-bench -- ppo --env plane --seeds 5 --max-steps 6000000 --airborne-start 0
cargo run --release -p nnsim-bench -- ppo --env plane --seeds 5 --max-steps 6000000 --reward ucak_rota.py
cargo run --release -p nnsim-bench -- ppo --env plane --seeds 5 --max-steps 6000000 --reward ucak_rota.py --airborne-start 0 --eval-every 5
cargo run --release -p nnsim-bench -- ucak
cargo run --release -p nnsim-bench -- gpu
```

```bash
godot --path shell -- --domain=plane --warmup=150 --overview
```

Ödül kaydırıcıları komut satırından da değiştirilebiliyor: `--param KAZA=10` (korkak ajan deneyi). Ham sonuçlar `reports/olcum/m5_*.json` dosyalarında; `m5_ucak_politika_*.json` eğitilmiş uçak beyinleri.

### Kilometre taşı 5'ten kalanlar

- (1) ve (3) numaralı referans makinelerde ölçüm (GPU dahil); Windows ve Linux'ta determinizm (uçak özeti `6a6e86b4e14d6cf9`).
- PPO güncellemesinin GPU'ya taşınması (Faz 2).
- Uçakta iniş (plandaki eğitim uçağı dersi: kalkış, rota, iniş) ve planör.
- Kabukta eğitimin arka plan iş parçacığına taşınması; robot ve drone için istismar uyarıları.

## Sürüş Akademisi kalibrasyonu (19 Kasım 2026)

Yarış dikey diliminin sekiz seviyesi, her seviyenin hazır kurulumu (garaj) ve örnek çözümüyle ayrı ayrı eğitildi. Ölçüt: Hazır kurulum bütçe içinde geçemiyor ya da zayıf kalıyor mu, doğru düzeltme geçiyor mu? **Sağlamlık:** sınava giren sürücünün hiç görmediği 10 ya da 20 dünyanın kaçında tur attığı. Makine: Apple M4 Pro. Bir seviyenin bütün bütçesi tohum başına 1–20 saniyelik eğitim.

| # | Seviye | Hazır kurulum | Örnek çözüm |
|---|---|---|---|
| 1 | İlk Tur | Geçemiyor (park ya da süre) | 2–3. nesilde ★★, tur ≈ 22 sn |
| 2 | Virajlar | Yalnızca ★ (25,3–27,3 sn) | ★★ (22,7–24 sn) |
| 3 | Meydanlı Pist | 0 ★, daire çiziyor | ★ 4–8. nesil, ★★ 7–11. nesil |
| 4 | Yol Çalışması | ★ (37–38 sn); sağlamlık %55–80 | ★★ (31–33 sn); sağlamlık %75–90 |
| 5 | Yaya Geçidi | 3 tohumun 2'sinde ★ | 3/3 ★★★; sağlamlık ≈ %60 |
| 6 | Okul Caddesi | 6 tohumda 0 ★; sağlamlık %0–30 | 6 tohumun 5'inde yıldız (ort. 2,2); sağlamlık %50–100 |
| 7 | Gece Sürüşü | 3 tohumda 0 ★ | 3 tohumun 2'sinde yıldız (ort. 1,7); sağlamlık %50–80 |
| 8 | Şehir Turu | 3 tohumun 2'sinde ★★ (şans), ★★★ yok | 3/3 yıldızlı (ort. 2,3); sağlamlık %70–80 |

Kamerayı gerekli kılan deney (6. seviye, 6 tohum, 20 dünya): Yalnızca koniler varken kamerasız ve kameralı araba aynı (≈ 15/20 ve 16/20). Yalnızca yaya varken kameralı araba 18/20, kamerasız 13/20. Üç sık yaya geçidiyle kamerasız 4/20, kameralı 14/20; seviye bu hale getirildi. Koni ve yaya birlikteyken iki kurulum da ≈ 8/20'de kaldı (bütçe yetmiyor).

Gece seviyesi (3 tohum, 10 dünya): Hız sınırı olmadan kameralı araba da 3 tohumda 0 yıldız (yayayı 15 m'de görüyor, 18 m/s'den duramıyor). Ödüle 9 m/s hız sınırı (aşma cezası 2) eklenince 3 tohumun 2'sinde yıldız; 7 m/s sınır daha kötü (süre doluyor).

Tepkili yaya (araba geçide 15–30 m kalınca yola çıkan yaya), 4 tohum, 10 dünya:

| Seviye | Hazır kurulum | Örnek çözüm |
|---|---|---|
| 8, zamanlı yayalar | 4 tohumun 3'ünde yıldız (ort. 1,8; şans) | 4 tohumun 2'sinde yıldız (ort. 1,2) |
| 8, tepkili yayalar (son hali: deneme 120 sn, ★★ 90 sn) | 4 tohumda 0 ★; sağlamlık 0/10 | 4/4 yıldızlı (ort. 2,2; ikisinde ★★★); sağlamlık 5–8/10 |
| 6, tepkili | 4 tohumda 0 ★ | 4 tohumun 1'inde ★ (çok zor) |
| 7, tepkili | 3 tohumda 0 ★ | 3 tohumun 1'inde ★ (süre doluyor) |
| 5, tepkili | 4 tohumda 0 ★ | 4 tohumda 0 ★ (kamerasız araba kaldırımdaki yayayı göremiyor) |

Sonuç: Tepkili yaya yalnızca 8. seviyede kullanılıyor.

### Tam temas (19 Kasım 2026, oyuncu kararı)

Yakın geçiş kuralı kaldırıldı; deneme yalnızca gerçek temasla bitiyor. Ölçümler (4–8 tohum, 10 dünya):

| Deney | Hazır kurulum | Örnek çözüm |
|---|---|---|
| 5, eski tasarım (zamanlı yayalar) | 4/4 ★★★ | 4/4 ★★★ (yayalar sınavı belirlemiyor) |
| 5, önüne çıkan tek yaya; yaya cezası 200 / 1000 / 2000 / 10 000 | her seferinde 4 tohumun 3'ünde ya da 6'nın 5'inde yıldız | 4/4 yıldızlı |
| 5, 3–4 çocuklu grup; LIDAR 30 m | 4 tohumun 3'ünde yıldız | 4 tohumun 3'ünde yıldız |
| 5, 3–4 çocuklu grup; hazır kurulum LIDAR 10 m (son hali) | 6 tohumun 1'inde yıldız (ort. 0,2) | 6 tohumun 5'inde (ort. 2,3) |
| 6, zamanlı yayalar | 4 tohumun 2'sinde | 4/4 ★★★ |
| 6, kaldırımda bekleyen çocuk (%60), o günkü hali (aşağıda düzeltildi) | 8 tohumun hiçbirinde | 8 tohumun 4'ünde (dördü de ★★★) |
| 7, zamanlı yayalar | 4/4 ★★★ (hız sınırı gereksiz) | 4/4 |
| 7, 60 m'den bekleyen çocuk, son hali | 6 tohumun 2'sinde (ort. 0,8) | 6 tohumun 5'inde (ort. 2,2) |
| 8, önüne çıkan tek yaya, son hali | 4 tohumun 1'inde (ort. 0,5) | 4/4 (ort. 2,8) |

Yaya cezasının büyüklüğü sonucu değiştirmiyor: Evrim sıralamaya göre seçtiği için çarpan araba ceza ne olursa olsun sona düşüyor. Eski araba özeti (`ecca30428a29f3db`) değişmedi.

### 6. seviyenin güvenilirliği (19 Kasım 2026)

**Sorun:** Kameralı doğru kurulum 8 eğitimin yalnızca 4'ünde sınavı geçiyordu. İz kaydı (`--trace`) iki farklı alışkanlık gösterdi:
1. Kamera çocuğu görünce sert fren (gaz −0,6…−0,8), çocuk geçince yeniden hızlanma.
2. Hiç fren yapmadan tam gazla (0,8–1,0) direksiyon kırıp çocuğun yanından kaçma. Bazen tutuyor, çoğu zaman çocuğa ya da kenara çarpıyor.

Arabalar düzlükte 20 m/s'ye çıkıyor. Bu hızda bekleyen çocuk araba 35–40 m'deyken fırlıyor; kamera ise 25 m'den görüyor.

**Ölçüm hatası:** Sınav dünyasında üç geçidin üçünde de çocuk var. Sağlamlık dünyalarında ise tur başına ortalama 1,6 çocuk var, birinde hiç yok (`--events`). Yani sağlamlık sınavdan kolaydı. Ayrıca geçitlerin %40'ında çocuk çıkmadığı için hızlı kaçan araba eğitimde de sık sık cezasız kalıyordu.

Denemeler (doğru kurulum; 8–24 tohum, tohum başına 12 dünya):

| Deney | Sağlamlık | Sınavı geçen |
|---|---|---|
| Önceki hali (çocuk %60, tek tek) | %58 | 4/8 |
| Kamera menzili 40 m (24 sütun) | %65 | 2/8 |
| Kamera menzili 40 m, 32 sütun, 9 ışın | %52 | 2/12 |
| Nesil başına 5 dünya | %59 | 4/8 |
| YAYA 1500 | %44 | 2/8 (arabalar geçide hiç varmamak için kenara çarpıyor) |
| Yaya yakınında hız cezası 3 | %51 | 2/8 |
| 6 deneme sürüşü (en iyi sürücüyü seçmek için) | %71 | 5/8 |
| İkişer üçer çocuk (%60) | %68–85 | 8/16 |
| Her geçitte çocuk (%100), tek tek | %43\* | 6/12 |
| Her geçitte ikişer üçer çocuk | %65\* | 9/12 |
| … ve 40 nesil | %70\* | 9/12 |
| … ve popülasyon 200 (2×12 beyin) | %70\* | 11/12 |
| … ve popülasyon 200, 1×12 beyin (son hali) | %72–85\* | 21/24 |

\* Her geçitte çocuk olunca sağlamlık dünyaları da sınav kadar zor (tur başına üç grup).

Kalan başarısızlıklarda eğitim kaçma alışkanlığında takılıyor. Büyük popülasyon, frenlemeyi keşfeden bir arabanın çıkma olasılığını artırıyor.

**Son hali, aynı dünyada 24 tohum:**

| Kurulum | Geçen eğitim | Sağlamlık |
|---|---|---|
| Hazır kurulum (kamerasız, popülasyon 100) | 0/24 | %3–5 |
| Yalnızca kamera (popülasyon 100) | 11/24 | %51–53 |
| Kamerasız, popülasyon 200 | 2/24 | ≈ %20 |
| Kamera ve popülasyon 200 | 21/24 (16'sında ★★★) | %72–85 |

Oyunda da aynı tohumla aynı sonuç çıkıyor (3 ★, tur 52,9 sn). Eğitim ve sınav birlikte yaklaşık 16 sn sürüyor. Eski araba özeti (`ecca30428a29f3db`) değişmedi.

### 4. seviyenin hazır kurulumu (19 Kasım 2026)

Oyuncu botunun denemesinde 4. seviyenin hazır kurulumu ★★ aldı; belgede yalnızca ★ alması gerekiyordu. Ölçüm (12 tohum, 10 dünya): 5 ışınla 6 tohumda ★★ (tur 33,1–34,6 sn; ★★ sınırı 35 sn), 2'sinde ★, 4'ünde 0 ★. Çözümün turları da 31–34 sn olduğu için ★★ sınırını sıkılaştırmak çözümü de keserdi; hazır kurulum zayıflatıldı.

| Hazır kurulum denemesi (12 tohum) | 0 ★ | ★ | ★★ | ★★★ | Turlar (sn) |
|---|---|---|---|---|---|
| 5 ışın (eski) | 4 | 2 | 6 | 0 | 33,1–38,3 |
| 3 ışın | 2 | 10 | 0 | 0 | 42–70 |
| 4 ışın (son hali) | 1 | 11 | 0 | 0 | 36,0–39,9 |
| 5 ışın, 4 nöron | 5 | 3 | 4 | 0 | 33,2–42,5 |
| 5 ışın, menzil 15 m | 5 | 4 | 3 | 0 | 34,0–40,3 |
| 5 ışın, görüş 90° | 2 | 3 | 6 | 1 | 31,6–45,1 |

Son hali yeni tohumlarla (13–24): hazır kurulum 8 tohumda ★ (tur 35,1–49,3 sn), 4'ünde 0 ★. Çözüm 9'unda ★★★. Oyuncunun ipucuna uyduğu yol (12 tohum): yalnızca ışını 15'e çıkarmak 8 ★★★, 2 ★★, 2 ★; ışınla birlikte beyni (2×10) ya da popülasyonu (200) büyütmek 9 ★★★. Oyun içinde bot: hazır kurulum ★ (tur 39,9 sn) → ipucu "daha çok LIDAR ışını" → 16 ışın → ★★★ (30,9 sn; yeni dizilişler 30,8–31,4 sn).

### Oyuncu botuyla bütün seviyeler (19 Kasım 2026)

Bot (`--bot=hepsi`) her seviyede önce hazır kurulumla eğitip sınava girdi, sonra sonuç ekranındaki ipucuna garajda uydu ve yeniden eğitti. Deneme tohumları 1 ve 2; ilerleme kaydedilmedi (`--no-save`). 1–3. seviyeler pencerede, 4–8. seviyeler pencere açmadan oynandı. İlk pencereli koşu 4. seviyenin sonuç ekranına geçerken normal kapandı (çıkış kodu 0, hata yok); bu yüzden 4–8 yeniden oynandı.

| Seviye | Hazır kurulum | İpucunun söylediği ve botun yaptığı | İkinci eğitim |
|---|---|---|---|
| 1 · İlk Tur | 0 ★ (yerinde sayıyor) | Ödül kartlarına bak → "İlerleme" ödülü; 8 nesil hedefi için 5 nesil | ★★★ (24,5 sn) |
| 2 · Virajlar | ★ (27,3 sn) | LIDAR menzilini artır → 40 m | ★★★ (23,1 sn) |
| 3 · Meydanlı Pist | 0 ★ (daire çiziyor) | İlerlemeyi ödüllendir → "İlerleme" ödülü; 12 nesil hedefi için 10 nesil | ★★★ (38,0 sn) |
| 4 · Yol Çalışması | ★ (39,9 sn) | Daha çok LIDAR ışını → 16 ışın | ★★★ (30,9 sn) |
| 5 · Yaya Geçidi | 0 ★ (çocuğa çarptı) | LIDAR menzilini artır → 40 m | ★★★ (44,4 sn) |
| 6 · Okul Caddesi | 0 ★ (kenara çarptı) | Kamera ekle → 24 × 8 | ★★★ (59,7 sn) |
| 7 · Gece Sürüşü | 0 ★ (kenara çarptı) | Hız sınırı koy → 9 m/s, aşma cezası 2 (ipucu ışından da söz ettiği için 12 ışın) | ★★★ (76,9 sn) |
| 8 · Şehir Turu | 0 ★ (yayaya çarptı) | Kamera ve hız sınırı → 24 × 8, 9 m/s, aşma cezası 2 | ★★★ (77,5 sn) |

Her seviyede ipucu doğrudan dersi gösteriyor ve tek düzeltme yetiyor. Bunlar tek tohumluk sonuçlar: 6. seviyede doğru kurulum yaklaşık 8 eğitimden birinde yine de kalıyor (yukarıda).

### Botun pencerede tam oyunu (19 Kasım 2026)

`--bot=tam`: Bot her seviyede önce "Ajan ol" ile kendisi sürdü (LIDAR'a bakan basit bir refleks: yanlardaki ışınların farkıyla direksiyon, önü 9 m'den yakınsa ya da hız 13 m/s'yi aşarsa fren; en çok 45 sn). Sonra hazır kurulumla eğitip sınava girdi, ardından ipucuna uyup yeniden eğitti. Sekiz seviyenin hepsi tek pencerede oynandı: 685 sn sürdü, hata yok, saniyede 91–120 kare (medyan 120, 683 ölçüm).

| Seviye | Ajan ol (botun sürüşü) | Hazır kurulum | İpucuyla ikinci eğitim |
|---|---|---|---|
| 1 · İlk Tur | tur 36,5 sn | 0 ★ (yerinde sayıyor) | ★★★ (24,5 sn) |
| 2 · Virajlar | tur 37,4 sn | ★ (27,3 sn) | ★★★ (23,1 sn) |
| 3 · Meydanlı Pist | tur 47,7 sn | 0 ★ (süre doldu) | ★★★ (38,0 sn) |
| 4 · Yol Çalışması | pistin %63'ünde engele çarptı | ★ (39,9 sn) | ★★★ (30,9 sn) |
| 5 · Yaya Geçidi | 45 sn'de pistin %98'i | 0 ★ (çocuğa çarptı) | ★★★ (44,4 sn) |
| 6 · Okul Caddesi | pistin %10'unda yayaya çarptı | 0 ★ (kenara çarptı) | ★★★ (59,7 sn) |
| 7 · Gece Sürüşü | 45 sn'de pistin %93'ü | 0 ★ (kenara çarptı) | ★★★ (76,9 sn) |
| 8 · Şehir Turu | 45 sn'de pistin %84'ü | 0 ★ (yayaya çarptı) | ★★★ (77,5 sn) |

Elle sürüş, yayalı seviyelerde LIDAR'a bakarak zor: Botun basit refleksi geçitte bekleyen çocuğu göremiyor (6. seviye), yavaş sürünce de süre doluyor. Bu, oyuncuya 6. seviyenin dersini (kamera) sürüşte de hissettiriyor.

**Car Concept arabasıyla (aynı gün):** Bot 6. seviyeyi yeni arabayla yeniden oynadı: hata yok, sonuç aynı (hazır kurulum 0 ★, ipucuyla ★★★, tur 59,7 sn), medyan 120 kare/sn. Eğitim ekranı açılırken modellerin yüklenmesi bir kez kısa bir takılma yapıyor (o saniye 34 kare).

### Nasıl tekrar üretilir

```bash
cd core
cargo test --release -p nnsim-academy
cargo run --release -p nnsim-bench -- akademi --mode check
cargo run --release -p nnsim-bench -- akademi --level akademi_06 --setup garage --seeds 6 --robust 20
cargo run --release -p nnsim-bench -- akademi --level akademi_06 --setup solution --seeds 6 --robust 20
cargo run --release -p nnsim-bench -- akademi --level akademi_06 --setup solution --events 1
cargo run --release -p nnsim-bench -- akademi --level akademi_06 --setup solution --seeds 2 --trace 6
```

## Windows'ta aynı sonuç (19 Kasım 2026)

Proje GitHub'a yüklendi (`mekaca/rl-sim`, özel). `.github/workflows/windows.yml` her gönderimde projeyi Windows'ta derleyip deniyor: GitHub'ın `windows-latest` makinesi, x86_64, Rust 1.100.0, Godot 4.7.2. İlk çalışmanın sonuçları bu Mac'le (Apple M4 Pro, ARM) karşılaştırmalı:

| Denetim | Mac | Windows |
|---|---|---|
| Araba özeti (`hash --track circuit_01`: 64 ajan, 10.000 adım) | `ecca30428a29f3db` | `ecca30428a29f3db` |
| Robot özeti (`fizik`, Rapier) | `527d1f3642d6e7c1` | `527d1f3642d6e7c1` |
| Uçak özeti (`ucak`) | `6a6e86b4e14d6cf9` | `6a6e86b4e14d6cf9` |
| Akademi eğitimi (6. seviye, hazır çözüm, 3 nesil; `shell/tests/duman_testi.gd`) | en iyi uygunluk 124,088776; ilerleme %29,57 | aynı |

Determinizm platformlar arasında tutuyor: aynı tohum ve kurulumla Mac ve Windows aynı sürücüleri yetiştiriyor. İki bilgisayarda yapılan eğitimlerin (ve ileride liglerin) karşılaştırılabilmesi buna bağlı. Mac'teki duman testi 2 iş parçacığıyla, Windows'taki 4 iş parçacığıyla koştu; sonucu iş parçacığı sayısı da değiştirmiyor. Linux henüz denenmedi.

Çekirdek testleri Windows'ta: 92 geçti, 0 kaldı, 1 atlandı (`cargo test --release --workspace --exclude nnsim-gpu --exclude nnsim-godot`). İlk çalışmanın süreleri (önbelleksiz): eklentinin derlenmesi 7 dk, duman testi 20 sn, çekirdek testleri 8 dk, determinizm 1 dk; toplam 17 dk. Derlenen `nnsim_godot.dll` 2 MB.

## Gerçekçi ortam v2: kare hızı (19 Kasım 2026)

Ortam baştan kuruldu (Poly Haven bitkileri ve binaları, seviyeye göre gökyüzü, hacimsel sis, yansıma, yol izleri, yağmur; ayrıntı: [yarış tasarımı 7c](../docs/yaris-tasarimi.md)). Apple M4 Pro, 1600 × 900, 1× hız, hazır çözümle eğitim ekranı, takip kamerası; saniyede kare (son 8 saniye):

| Seviye | Yüksek | Ultra |
|---|---|---|
| 1 İlk Tur (yarış pisti, öğle) | 98–120 | 47–66 |
| 7 Gece Sürüşü (yağmurlu gece) | — | 49–79 |
| 8 Şehir Turu (şehir merkezi) | 87–120 | 39–78 |

İlk ölçümde Ultra şehirde 27–42'ye düşüyordu; gölge süzgeci "Ultra"dan "Yüksek"e, gölge atlası 8192'den 4096'ya, hacimsel sis ızgarası 96'dan 64'e inince 39–78 oldu. Bu yüzden ilk açılış Yüksek; Ultra Ayarlar'dan seçiliyor.

## Uçuş Akademisi kalibrasyonu (19 Kasım 2026)

Altı drone seviyesi, PPO (64 drone × 128 adım = bir tur). `nnsim-bench ucus --level ucus_0N --setup garage|solution --seeds 4`; her tohum bütçenin tamamını eğitir (Hızlı ileri kipinde), en iyi beyin sınava girer. Ayrıntı ve öğrenilenler: [uçuş tasarımı](../docs/ucus-tasarimi.md).

| Seviye | Kavram | Başlangıç kurulumu | Çözüm | Eğitim |
|---|---|---|---|---|
| 1 Havada Kal | Ödül davranışı belirler | 4 × ★ (hedeften 4–7 m) | 4 × ★★★ (sapma 0,12–0,14 m) | 2,6 sn |
| 2 İlk Kapılar | Seyrek ve yol gösteren ödül | 3 × 0 ★, 1 × ★ | 3 × ★★★, 1 × ★ | 3,9 sn |
| 3 Halka Turu | Öğrenme hızı | 3 × 0 ★, 1 × ★ | 4 × ★★★ (tur 6,2–6,8 sn) | 3,7 sn |
| 4 Rüzgârlı Tepe | Eğitimde çeşitlilik | 2 × 0 ★, 2 × ★★★ | 4 × ★★★ | 7,8 sn |
| 5 Orman Slalomu | Paralel deneyim (drone sayısı) | 4 × 0 ★ (16 drone) | 2 × ★★★, 1 × ★★, 1 × 0 ★ (64 drone) | 9,4 sn |
| 6 Pil Yarışı | Hız ile enerji dengesi | 4 × ★ (pil ikinci turda biter) | 4 × ★★★ (hızlı öğrenme, enerji cezası 0,010) | 10,9 sn |

Kalibrasyonda değişenler: öğrenme hızları (Yavaş 3e-4, Orta 1e-3, Hızlı 2e-3; önce Orta 3e-4'tü ve kapı parkurları bütçeye sığmıyordu), asılı kalma ödülü (yaklaşma + uzaklık cezası), rüzgâr (2,2 m/s ve 3 m/s esintide rüzgârla eğitilen drone da kalıyordu; 1,3 ve 1,6'ya indi), enerji modeli (hava direncinin gücü eklendi; yoksa hızlı uçmak daha az enerji harcıyordu), bitişin "kayboldu"dan önce sayılması (düz parkurda hata). Mesafe sensörüyle ağaçlardan kaçınma 100–220 turda öğrenilemedi (4 tohumun en çok 1'i); 5. seviye "paralel deneyim" dersine çevrildi.

```bash
cd core
cargo run --release -p nnsim-bench -- ucus --level hepsi --setup garage --seeds 4
cargo run --release -p nnsim-bench -- ucus --level hepsi --setup solution --seeds 4
```

**Oyuncu botuyla (pencerede, arayüzden):** Uçuş Akademisi'nin altı seviyesinin hepsi ipuçlarına uyularak ★★★ (1. ve 6. seviyede üç, ötekilerde iki eğitimde). Kare hızı (Ultra, 64 drone): takip kamerası 83–116, genel bakış 106–120, drone kamerası 93–118; çayırın bitki örtüsü yüzünden bazı anlarda bir saniyelik 45–60'a düşüş.

**Sürüş Akademisi'nin botu yeni görünümle:** sekiz seviyenin hepsi bir ipucuyla ★★★ (sonuçlar öncekiyle aynı: eğitim belirli), hata yok; kare hızı ortancası 98 (Yüksek).

**Windows (GitHub Actions, 20 Kasım 2026):** Gerçekçi ortam ve Uçuş Akademisi'yle birlikte: eklenti derlendi, iki duman testi geçti (Sürüş 6. seviye 3 nesil, Uçuş 3. seviye 3 tur), 98 çekirdek testi geçti (1 atlandı), üç determinizm özeti Mac'tekiyle aynı; iş 11 dakika.

## Uçak Akademisi kalibrasyonu (21 Kasım 2026)

Altı uçak seviyesi, PPO (64 uçak × 128 adım = bir tur; tur 5,12 sn'lik uçuş). `nnsim-bench pilot --level ucak_0N --setup garage|solution --seeds 8`; her tohum bütçenin tamamını eğitir, en iyi deneme uçuşunu yapan beyin sınava girer. Ayrıntı ve öğrenilenler: [uçak tasarımı](../docs/ucak-tasarimi.md).

| Seviye | Kavram | Başlangıç kurulumu | Çözüm |
|---|---|---|---|
| 1 İlk Kalkış | Ödül açığı (taksi) | 1 × ★★★, 2 × ★, 5 × 0 ★ | 8 × ★★★ |
| 2 Sağa Dönüş | Ceza dozu | 5 × ★, 3 × 0 ★ | 6 × ★★★, 1 × ★★, 1 × ★ |
| 3 Üçgen Rota | Müfredat | 2 × ★★★, 6 × ★ | 8 × ★★★ |
| 4 Tepe ve Vadi | Baskın yardımcı terim | 2 × ★, 6 × 0 ★ | 7 × ★★★, 1 × ★ |
| 5 İlk İniş | Hızı ödüllendirmek | 1 × ★★, 3 × ★, 4 × 0 ★ | 7 × ★★★, 1 × ★★ |
| 6 Zor Yaklaşma | Eğitimde çeşitlilik | 1 × ★, 7 × 0 ★ | 7 × ★★★, 1 × ★★ |

Tek eğitimin süresi (çözüm kurulumu, bütçenin tamamı, bir tohum; oyundaki Hızlı ileriye yakın): 1. seviye 13 sn, 2. seviye 14 sn, 3. seviye 30 sn, 4. seviye 42 sn, 5. seviye 30 sn, 6. seviye 36 sn. İzleme kipinde (1× = gerçek zaman) bir tur 5,12 sn sürer: 100 turluk seviye 8,5 dk, 200 turluk 17 dk. Ham çıktılar: `reports/olcum/ucak_akademi/`.

Kalibrasyonda değişenler (ayrıntı tasarım belgesinin 4b bölümünde): ilk kalkışta rota noktası 80 m'ye ve yarıçap 40 m'ye (taksi yapan uçak kürenin dibine zıplıyordu), ilk yıldız "pistin bitiminden önce havalan" oldu; deneme uçuşları sınav gibi baştan başlıyor (müfredat açıkken en iyi beyin yanlış seçiliyordu); "Rotayı izle" ödülü noktanın yüksekliğine gitmeyi ödüllendiriyor; korkak pilot dersi müfredatsız ve kaza cezası 50 ile; inişe fren, radar altimetre ve ILS göstergeleri, 45 m'lik pist, yaklaşma hızı cezası. Keşif gürültüsü ve yan rüzgâr dersleri ayrışmadı (bkz. tasarım belgesi).

Uçak fiziğine rüzgâr ve fren eklendi; rüzgâr sıfır ve fren kapalıyken sonuç bit düzeyinde aynı, uçak özeti değişmedi (`ucak`: `6a6e86b4e14d6cf9`). Çekirdek testleri: 110 geçti, 1 atlandı (12 yeni: uçak fiziği 3, uçak ortamı 7, uçak akademisi 2).

**Oyuncu botuyla** (başsız, arayüzden, çözüm kurulumu ilk eğitimde, yani tohum 1; Hızlı ileride seviye başına 20–49 sn): 1. seviye ★★★ (noktaya 42,0 sn'de), 2. seviye ★★★ (47,0 sn), 3. seviye ★★★ (üçgen 70,7 sn), 4. seviye ★ (üçüncü noktayı kaçırdı), 5. seviye ★★ (yumuşak indi ama nişan noktasını 251 m geçti), 6. seviye ★★★ (eksenin 1,2 m yanında). 4. ve 5. seviyenin sonucu ölçüm aracının tohum 1 sonucuyla aynı: iki seviyede de 8 tohumun tek başarısızı tohum 1. Oyunda her eğitim deneme numarasıyla başladığı için (1, 2, 3…) çözüme genellikle ikinci eğitimde geçilir; ipuçları başarısız eğitimden sonra yeniden eğitmeyi öneriyor.

**Kare hızı** (Yüksek, 1600×900, 64 uçak): dikey eşitlemeyle ekranın 120 Hz sınırında (118–121); dikey eşitleme kapalıyken takip kamerası rotada 209–266, inişte 214–243, genel bakış 225–260, kule 201–250, pilot gözü 191–263.

**Duman testleri** (başsız, 3 tur ya da nesil, çözüm kurulumu): Sürüş 6., Uçuş 3. ve Uçak 2. seviye geçiyor, günlükte hata satırı yok. Windows CI'ye Uçak Akademisi'nin duman testi eklendi.

```bash
cd core
cargo run --release -p nnsim-bench -- pilot --level hepsi --setup garage --seeds 8
cargo run --release -p nnsim-bench -- pilot --level hepsi --setup solution --seeds 8
```

## Robot Laboratuvarı kalibrasyonu (21 Kasım 2026)

Altı robot seviyesi, PPO (64 robot × 128 adım = bir tur; tur 2,56 sn'lik deneme), 200 tur. `nnsim-bench robot --level robot_0N --setup garage|solution --seeds 8`; her tohum bütçenin tamamını eğitir, oyuncunun ödülüne göre en iyi deneme yürüyüşünü yapan beyin sınava girer. Ayrıntı ve öğrenilenler: [robot tasarımı](../docs/robot-tasarimi.md).

| Seviye | Kavram | Başlangıç kurulumu | Çözüm |
|---|---|---|---|
| 1 İlk Adımlar | Ödül davranışı belirler | 8 × ★ | 7 × ★★★, 1 × ★★ |
| 2 İkinci Adımlar | Erken bitirme | 1 × ★★★, 7 × ★ | 7 × ★★★, 1 × ★★ |
| 3 Misafir Robot | Beyin büyüklüğü | 8 × ★ | 7 × ★★★, 1 × ★★ |
| 4 Ucuz Robot | Sensörler | 8 × ★ | 7 × ★★★, 1 × ★★ |
| 5 Kısık Bütçe | Donanım (motor gücü) | 1 × ★★★, 1 × ★★, 6 × ★ | 7 × ★★★, 1 × ★★ |
| 6 Mezuniyet Koşusu | Hepsi bir arada | 8 × ★ | 7 × ★★★, 1 × ★★ |

Tek eğitimin süresi (çözüm kurulumu, 200 tur, bir tohum; oyundaki Hızlı ileriye yakın): 1. seviye 96 sn, 6. seviye 80 sn. İzleme kipinde (1× = gerçek zaman) bir tur 2,56 sn: 200 tur 8,5 dk. Ham çıktılar: `reports/olcum/robot_lab/`.

Kalibrasyonda değişenler (ayrıntı tasarım belgesinin 4b bölümünde): robot seviyelerinde keşif "çok" (σ 1) ve öğrenme "yavaş" (3e-4) (akademinin varsayılanlarıyla 150 turda 4 tohumun 1'i yürüyordu); bütçe 150'den 200 tura (8 tohumda ★★★ 6'dan 7'ye); en iyi beyin oyuncunun ödülüyle seçiliyor; dördüncü seviyede iki sensör birden kapalı (yalnızca IMU kapalıyken 8 tohumun 4'ü yine yürüyordu). Ayrışmayan dersler: enerji cezası (robot tembelleşiyor), 5 cm'lik tahtalar (düz zeminde eğitilen de geçiyor), itmeler (itmeyle eğitmek öğrenmeyi bozuyor), kısa ufuk (yalnızca yavaşlatıyor).

Robot ortamına sensör kapatma, motor gücü, tahtalar, itmeler, yük, yükseklik tarayıcısı ve motor gücü alanı eklendi; hepsi kapalıyken robot özeti değişmedi (`fizik`: `527d1f3642d6e7c1`). İtmeler ilk sürümde çok gövdeli eklem zincirinde hiç uygulanmıyordu; testler yakaladı, itme artık bir denetim adımı süren kuvvet.

```bash
cd core
cargo run --release -p nnsim-bench -- robot --level hepsi --setup garage --seeds 8
cargo run --release -p nnsim-bench -- robot --level hepsi --setup solution --seeds 8
```

## Uzay Üssü kalibrasyonu (21 Kasım 2026)

Altı uzay üssü seviyesi, PPO (32 roket × 128 adım = bir tur; tur 12,8 sn'lik uçuş), 300 tur. `nnsim-bench uzay --level uzay_0N --setup garage|solution --seeds 8`; her tohum bütçenin tamamını eğitir, her turdan sonra beş gürültüsüz deneme inişi yapılır, oyuncunun ödülüne göre en iyi (ya da ona %3 kadar yakın daha yeni) beyin sınava girer. Ayrıntı ve öğrenilenler: [uzay tasarımı](../docs/uzay-tasarimi.md).

| Seviye | Kavram | Başlangıç kurulumu | Düz çözüm | Ustalık ayarıyla ★★★ |
|---|---|---|---|---|
| 1 İlk İniş | Ödül davranışı belirler | 8 × 0★ | 8 × ★★ | en çok 100 turda sınav: 8/8 |
| 2 Mühendisin Ödülü | Ödül istismarı | 8 × 0★ | 1 × ★★★, 6 × ★★, 1 × 0★ | iki kaydırıcı: 6/8 |
| 3 Alacakaranlık | Gözlem tasarımı | 8 × 0★ | 8 × ★★ | 1 × 32 beyin: 6/8 |
| 4 Uzaktan Yaklaşma | Ufuk | 4 × ★, 4 × ★★ | 3 × ★★★, 5 × ★★ | yaklaşma 8: 6/8 |
| 5 Kızıl Gezegen | Eğitimin dünyası | 7 × ★, 1 × 0★ | 8 × ★★ | iki gezegen + yerçekimi sensörü: 7/8 |
| 6 Mezuniyet: Mars İnişi | Hepsi bir arada | 8 × 0★ | 7 × ★★★, 1 × ★★ | — |

Üçüncü yıldızlar [öğrenme denetiminden](../docs/ogrenme-denetimi.md) sonra ustalık hedefi oldu (ayrıntı: uzay tasarımı 3b); tablo bu yıldızlarla yeniden yapılan kalibrasyon (`kal_v5`). Beşinci seviyede iki gezegende sensörsüz eğitim 4 × 0★ (Mars'ta asılı kalır). Tek eğitimin süresi (çözüm kurulumu, bir tohum): ~35 sn. İzleme kipinde 300 tur 64 dk (8× ile 8 dk). Ham çıktılar: `reports/olcum/uzay_ussu/` (son kalibrasyon `kal_v5/`, ustalık denemeleri `ustalik/`; ödül ve seçim denemeleri `odul_fg/`, `odul_hij/`, `kal_v1`–`kal_v4`).

Kalibrasyonda değişenler (ayrıntı tasarım belgesinin 4b bölümünde): çözüm ödülünde yaklaşma 10 m başına 1'den 4'e, yatma cezası 0,5'ten 0,1'e (roketler alanı 10–40 m kaçırıyordu), yakıt cezası (alanın üstünde motor açık bekleme); zaman cezası ve düşüş koridoru denendi, Mars'ta asılı kalma ya da sert değme yüzünden alınmadı; deneme inişi üçten beşe, sınava en yüksek puana %3 yakın en yeni beyin. Ayrışmayan dersler: elle denetim (8'de 7 yine 3★), küçük beyin (8'de 6), az roket (8'de 4).

Roket fiziği (`nnsim-physics/src/rocket.rs`) yeni; öteki özetler değişmedi (araba `ecca30428a29f3db`, robot `527d1f3642d6e7c1`, uçak `6a6e86b4e14d6cf9`). Roketin belirlenimcilik özeti (`roket`, 64 roket, 3 000 adım, rastgele eylemler): `3b00b8592beb536e`. Örnek otopilot gürültü σ ≤ 0,25'te Ay'da ve Mars'ta 64/64 iniyor (değme 0,8–1,0 m/s); hız tek iş parçacığında ~1,3 milyon denetim adımı/sn.

```bash
cd core
cargo run --release -p nnsim-bench -- uzay --level hepsi --setup garage --seeds 8
cargo run --release -p nnsim-bench -- uzay --level hepsi --setup solution --seeds 8
cargo run --release -p nnsim-bench -- roket
```

## Ustalık yıldızları ve birikimli garaj: Sürüş, Uçuş, Uçak, Robot (22 Kasım 2026)

[Öğrenme denetiminin](../docs/ogrenme-denetimi.md) ikinci adımı. Üçüncü yıldız artık hatayı düzeltmekle değil, düşünerek bir şeyi değiştirmekle geliyor. "Düz çözüm" seviyenin çözüm kurulumuyla bütçenin tamamını eğitmek; "ustalık ayarı" ustalık ipucunun önerdiği değişiklik. Sayılar ★★★ alan eğitimlerin oranı (8–24 tohum). Ayrıntı ve denenip alınmayanlar akademilerin tasarım belgelerinde (Uçuş, Uçak, Robot 3b; Sürüş 8b).

| Akademi · seviye | Ustalık | Düz çözüm | Ustalık ayarıyla |
|---|---|---|---|
| Uçuş 1 Havada Kal | en çok 16 nöron | 0/16 | tek katman × 16: 18/24 |
| Uçuş 2 İlk Kapılar | ≤ 3 sn | 5/16 | zaman cezası 2: 11/16 |
| Uçuş 3 Halka Turu | en çok 45 tur | 0/16 | 11/16 |
| Uçuş 4 Rüzgârlı Tepe | en çok 60 tur | 0/24 | 11/24 (düz çözüm de rüzgârda 15/24 bitiriyor) |
| Uçuş 5 Orman Slalomu | ≤ 5,5 sn | 0/16 | öğrenme hızı "Hızlı": 11/16 |
| Uçuş 6 Pil Yarışı | 2 tur, pilin ≥ %35'i | 3/16 | enerji cezası 0,03: 10/16 |
| Uçak 1 İlk Kalkış | en çok 50 tur | 0/8 | 6/8 |
| Uçak 2 Sağa Dönüş | en çok 32 nöron | 0/8 | tek katman × 32: 7/8 |
| Uçak 3 Üçgen Rota | en çok %25 müfredat | 0/8 | 7/8 |
| Uçak 4 Tepe ve Vadi | en çok 120 tur | 0/8 | 7/8 |
| Uçak 5 İlk İniş | eksene ≤ 2 m (nişana ≤ 150 m) | 1/8 | eksen cezası 2: 6/8 |
| Uçak 6 Zor Yaklaşma | nişan noktasına ≤ 30 m | 1/8 | süzülüş yolu cezası 2: 7/8 |
| Robot 1 İlk Adımlar | 20 sn'de 20 m | 2/8 | "İleri yürüme" 2: 8/8 |
| Robot 2 İkinci Adımlar | en çok 150 tur | 0/8 | 6/8 |
| Robot 3 Misafir Robot | en çok 96 nöron | 0/8 | 2 × 48: 7/8 |
| Robot 4 Ucuz Robot | tek sensör | 0/8 | denge sensörü kapalı: 8/16 |
| Robot 5 Kısık Bütçe | en çok orta motor (15 Nm) | 0/8 | 6/8 |
| Robot 6 Mezuniyet | orta motorla 15 m | 0/8 | orta motor + "İleri yürüme" 2: 6/8 |

Sürüş Akademisi'nin üçüncü yıldızları zaten ustalık türündeydi; değişen, kameranın 5. seviyede açılması (16 tohum: kamera + 6 ışın 12/16 ★★★, kamera + menzil 30 m 16/16, yalnızca menzil 30 m 6/16; ayrıntı: [yarış tasarımı 8b](../docs/yaris-tasarimi.md)).

Birikimli garajın yanıltıcı seçenekleri doğru kurulumu bozmuyor: Uçuş'ta eğitim rüzgârı 3, 5 ve 6. seviyede açılınca eğitimlerin 8'de 6–8'i yine bitiriyor; Uçak 3. seviyede "Çok" keşif hazır kurulumu kurtarmıyor (0/8), 5. seviyede çeşitliliği kapatmak inişleri uzatıyor; Robot'ta seçenekler yalnızca görünürlükte değişti (hazır ve çözüm kurulumları aynı).

Bulgular:
- **Uçuş 4. seviyenin dersi bütçeye bağlı:** 80 turda rüzgârla eğitmek fark yaratıyor (başlangıç kurulumu 4/16, çözüm 15/24), 120 turda rüzgârsız eğitilen beyin de 16'da 13 bitiriyor.
- **Büyük ceza davranışı öldürür, ödülde de:** Robot'ta "Yana kayma cezası" 2'de robotlar yürümeyi bırakıyor; Uçuş 1. seviyede "Hedeften uzaklık" 4'te drone'lar yere iniyor.
- **Robot büyük beyin istiyor:** 2 × 48'in altındaki beyinler 8'de 1–3 yürüyor.

Oyuncu botu (22 Kasım 2026, `--bot=ucus-hepsi|ucak-hepsi|robot-hepsi --unlock-all`): her seviyede önce hazır kurulumu, sonra çözümü eğitiyor, ★★'da ustalık ipucunun çözüm satırına uyuyor. Oyunda bir eğitimin tohumu o seviyedeki deneme numarası olduğu için (aynı deneme aynı sonucu verir) botun sonuçları ölçüm aracının 1., 2. ve 3. tohumuyla aynı. İpucuna adım adım uyan oyuncu ustalığı 3. denemede yapar: 18 ustalığın 13'ünde 3. deneme tutuyor (Robot'ta 6'nın 5'i, Uçuş'ta 5'i, Uçak'ta 3'ü); tutmayan Uçuş 2, Uçak 1, 2, 5 ve Robot 5'te 4. deneme tutuyor. Uçuş 5'te çözüm kurulumunun 2. denemesi çerçeveye çarpıyor (0 ★), 3. deneme bitiriyor.

Ölçüm aracına eklenenler: `--stop-at N` (N. turda sınav; ustalığın "en çok N tur" yıldızı için) `ucus`, `pilot` ve `robot` komutlarında (sensörler için var olan `--imu 0|1`, `--joint-speed 0|1` kullanıldı). Bir Uçuş eğitimi bu ölçümlerde 4–95 sn, bir Uçak eğitimi 20 sn–6 dk, bir Robot eğitimi (makine yükteyken) 6–25 dk sürdü. Ham çıktılar: `reports/olcum/ucus_akademi/ustalik/`, `ucak_akademi/ustalik/`, `robot_lab/ustalik/`, `surus_akademi/ustalik/` (alt klasörler ölçüm turları).

```bash
cd core
cargo run --release -p nnsim-bench -- ucus --level ucus_03 --setup solution --seeds 8 --stop-at 45
cargo run --release -p nnsim-bench -- pilot --level ucak_06 --setup solution --seeds 8 --param SUZULUS=2
cargo run --release -p nnsim-bench -- robot --level robot_04 --setup solution --seeds 8 --imu 0
cargo run --release -p nnsim-bench -- akademi --level akademi_05 --setup garage --seeds 16 --camera 16 --rays 6
```

## Ödül editörü: kod düzeltme ve "Ödülü Sen Yaz" seviyeleri (22 Kasım 2026)

[Ödül editörü](../docs/odul-editoru.md) ile gelen seviyelerin kalibrasyonu. `--reward-code dosya.py` kurulumun ödülünü bir dosyadaki koddan alır.

**Uzay 2 (Mühendisin Ödülü), üç adımlı hata ayıklama** (8–16 tohum, 300 tur):

| Kod | Sonuç |
|---|---|
| hazır kart ("Ayaklar yere değsin") | 8 × 0 ★ (82–127 kez yere değiyor) |
| 1. düzeltme: `if s.landed:` | 8 × ★: iniyor, alanın 15–18 m dışına, 1,4–2,6 m/s |
| 2. düzeltme: `if s.landed and s.on_pad:` | 8 × ★: alana iniyor (2,7–7,0 m), 1,6–2,3 m/s |
| 3. düzeltme: yumuşaklıkta `s.max_impact` | 16'da 15 ★★, 1 × 0 ★ |
| ustalık: merkeze yakınlık ödülü satırı | 16'da 13 merkeze ≤ 2 m (★★★), eklemeden 16'da 2 |

Denenenler: 1. düzeltmeyle "İniş alanına yaklaşma" 4–8 ★★ vermiyor. Yumuşaklık ölçeğinde `/ 1.5` hiçbir şey değiştirmiyor, çünkü iniş adımında `s.touchdown_speed` sıfır. "Yere yumuşak değme" 60–100 ve hızlı düşüş ceza satırı da 0,6 m/s'nin altına inmeyi belirgin artırmıyor.

**Sürüş 3 (Meydanlı Pist):** `r += HIZ * s.checkpoint_progress` düzeltmesi 8 tohumda 8 × ★★; "İlerleme" kartıyla aynı sonuç.

**Uçak 4:** "Tırmanma" kaydırıcısını 0'a çekmek 8'de 6 ★★ veriyor, yani kod düzeltmesine gerek yok. Bu yüzden kod düzeltme seviyesi yapılmadı.

**"Ödülü Sen Yaz" seviyeleri** (örnek ödül oyuncuya görünmez; boş sayfa `return 0.0`):

| Seviye | Boş sayfa | Örnek ödül |
|---|---|---|
| Sürüş 9 (oval) | 4'te 0 yıldız | "İlerleme": 8 × ★★ (★★★ "en çok 8 nesil" erken sınavla) |
| Uçuş 7 (üç kapı) | 4 × 0 ★ | "Kapıya yaklaş", zaman cezası 2: 6 × ★★★, 2 × ★★ |
| Uçak 7 (kalkış ve nokta) | 2 × ★, 2 × 0 ★ | "Kalk ve uç": 5 × ★★★, 3 × ★★ |
| Robot 7 (yürü) | — | "Yürü", ileri yürüme 2: 8 × ★★★ (22–40 m) |
| Uzay 7 (Ay'a iniş) | 4 × 0 ★ | "İn ve dur": 6 × ★★★, 2 × ★★ |

Ham çıktılar: `reports/olcum/odul_editoru/`.

```bash
cd core
cargo run --release -p nnsim-bench -- uzay --level uzay_02 --setup solution --seeds 8
cargo run --release -p nnsim-bench -- uzay --level uzay_02 --setup solution --seeds 8 --reward roket_temas.py --reward-code ../reports/olcum/odul_editoru/kod/roket_temas_merkez.py
cargo run --release -p nnsim-bench -- robot --level robot_07 --setup solution --seeds 8
```

## Ders planı ve meydan turu: Robot 8 ve Uçak 8 (31 Aralık 2026)

İki yeni seviye, iki yeni eğitim düzeni: [Engelli Koşu](../docs/robot-tasarimi.md) (Bölüm 3c; dört derslik planı oyuncu yazar) ve [Meydan Turu](../docs/ucak-tasarimi.md) (Bölüm 3c; eğitim uçuşlarının nereden başlayacağını oyuncu seçer). İkisinde de ödül, beyin ve sensörler hazır kurulumda doğru; değişen yalnızca eğitimin düzeni.

**Uçak 8** (500 tur; paylar: pist başı / rotanın ortası / son yaklaşma):

| Kurulum | Sınavda turu tamamlayıp inen | Denemenin ilk indiği tur |
|---|---|---|
| hazır: 1 / 0 / 0 | 0/8 (7'si altı noktayı geçiyor) | yok |
| çözüm: 1 / 2 / 1 | 8/8 | 141, 162, 190, 198, 205, 243, 271, 276 |
| ustalık: 1 / 0 / 1 | 6/8 | 166, 290, 297, 340, 404, 471 |
| 1 / 0 / 2 | 2/4 | 372, 440 |
| 1 / 1 / 0 | 0/4 | yok |
| 1 / 2 / 0 | 1/4 | 350 |
| çözüm + "Hedefe yaklaşma" 2, "Rotada havada kalma" 0 | 4/4 | 103, 141, 170, 179 |
| 1 / 0 / 1 + aynı kaydırıcılar | 4/4 | 253, 270, 286, 324 |
| hazır + aynı kaydırıcılar | 0/4 (hepsi 0 yıldız) | yok |

**Robot 8** (300 tur; sınavda 4 cm'lik tahtalar; dersler: tahtaların yüksekliği, cm):

| Kurulum | Sınavda 20 saniyede gidilen yol (m) | ≥ 7 m |
|---|---|---|
| hazır: 8 / 8 / 8 / 8, geçme yolu 4 m | 1,2 · 1,3 · 1,5 · 1,8 · 3,2 · 3,2 · 4,2 · 5,7 | 0/8 |
| çözüm: 0 / 2 / 3 / 4, geçme yolu 4 m | 8,1 · 8,7 · 10,5 · 13,0 · 14,7 · 17,4 · 21,0 · 25,7 | 8/8 |
| geçme yolu 6 m | 3,3 · 5,8 · 11,3 · 17,3 · 17,8 · 18,5 · 19,7 · 20,7 | 6/8 |
| geçme yolu 8 m | 5,7 · 7,7 · 11,7 · 16,8 · 16,9 · 20,8 · 21,7 · 28,5 | 7/8 |
| son ders sınavdan zor: 0 / 2 / 4 / 5 | 3,5 · 4,5 · 13,4 · 13,7 · 15,2 · 16,7 · 20,0 · 24,6 | 6/8 |

Ustalık (en çok 180 tur): 180. turda sınava girince düz çözümle 1/8, geçme yolu 8 m ile 5/8. Denemenin 7 metreyi ilk geçtiği tur düz çözümde 155, 177, 178, 182, 196, 201, 215, 235; geçme yolu 8 m iken 125, 136, 138, 148, 150, 156, 157, 182.

Bulgular:
- **Aynı deneyim, farklı düzen.** İki seviyede de toplam deneyim, ödül ve beyin değişmiyor; yalnızca deneyimin nerede toplandığı değişiyor ve 8'de 0, 8'de 8 oluyor.
- **Sınırsız büyüyen keşif gürültüsü.** Meydan turunun ilk halinde 500 turda σ 0,5'ten 5–13'e çıktı; `max_sigma` 1,0 bunu durdurdu. Robotta σ 1–1,6 arasında kalıyor, tavan yok.
- **Şansla karışan yıldız.** Robotta "15 m yürü, düşme" adayı bırakıldı: sonuç tohumdan tohuma çok oynuyor (düz çözüm 8'de 2, geçme yolu 8 m iken 8'de 5). "En çok 180 tur" daha iyi ayırıyor: 140, 160 ya da 180. turdaki sınavlardan birini geçen eğitim düz çözümle 8'de 2, geçme yolu 8 m ile 8'de 7. Uçakta "en çok 200 tur" adayı bırakıldı: 16 tohumda düz çözüm 8, son yaklaşma payı 2 ile 9 inen.

Ölçüm aracına eklenenler: `robot`ta `--lessons`, `--pass-m`, `--compass`, `--layouts`, `--stuck`, `--exam-cm`, `--exam-scan`; `pilot`ta `--starts`; ikisinde de `--exam-at` (eğitimi durdurmadan ara sınav). Tek başına bir Robot 8 eğitimi 153 sn, bir Uçak 8 eğitimi 72 sn (oyundaki Hızlı ileriye yakın); bu tablolarda birkaç tohum aynı anda eğitildi. Ham çıktılar: `reports/olcum/ders_plani/` ve `reports/olcum/meydan_turu/` (yıldız sütunları o günkü eşiklerle; yıldızların son hali seviye dosyalarında).

Oyuncu botu (`--bot=robot_08`, `--bot=ucak_08`; hazır kurulumdan başlar, ipuçlarına uyar): Robot'ta 0 → 2 → 3 yıldız, Uçak'ta 1 → 2 → 3 yıldız. İlk eğitimin tohumunu seviye seçiyor (`first_seed`). Eski seviyeler değişmedi: Uçak 1–6 (çözüm) ve Robot 1–6 (1, 2 ve 6'da iki kurulum, 3–5'te hazır kurulum) 1. tohumla yeniden eğitilince kasımdaki ham çıktılarla birebir aynı sınavı veriyor.

```bash
cd core
cargo run --release -p nnsim-bench -- robot --level robot_08 --setup garage --seeds 8
cargo run --release -p nnsim-bench -- robot --level robot_08 --setup solution --seeds 8 --pass-m 8 --exam-at 140,160,180,200
cargo run --release -p nnsim-bench -- pilot --level ucak_08 --setup solution --seeds 8
cargo run --release -p nnsim-bench -- pilot --level ucak_08 --setup solution --seeds 8 --starts 1,0,1
```

## Sık Orman: görülmemiş ormanlarda uçuş (1 Ocak 2027)

Uçuş Akademisi'nin 8. seviyesi ([uçuş tasarımı, Bölüm 3c](../docs/ucus-tasarimi.md)): kapılar hep aynı yerde, 80 çam her ormanda başka yerde; drone ağaçları mesafe sensörüyle görür. Oyuncu eğitimin kaç ayrı ormanda yapılacağını seçer, sınav 20 yeni ormanda yapılır. Aşağıda "yeni ormanlar", eğitimin ve denemelerin hiç görmediği 100 ormanda en iyi beynin parkuru bitirme oranı; "sınav", oyundaki 20 orman. Her sayı ayrı bir eğitim (ayrı tohum).

**Eğitimin orman sayısı** (300 tur, 64 drone, 12 ışın × 12 m, 2 × 64 beyin, ödülde 6 m/s'lik hız sınırı):

| Eğitim ormanı | Yeni ormanlar (100) | Ortalama | Eğitim ormanlarında, ortalama | Sınav (20 orman) | 12 / 15 / 19 ve üstü |
|---|---|---|---|---|---|
| 1 (hazır kurulum) | %14 · %17 · %20 · %23 · %28 · %44 · %50 · %53 | %31 | %100 | 3 · 3 · 3 · 4 · 4 · 10 · 10 · 10 | 0 / 0 / 0 (8 eğitimde) |
| 3 | %56 · %57 · %69 | %61 | %98 | 9 · 12 · 15 | 2 / 1 / 0 (3 eğitimde) |
| 10 | %64 · %75 · %79 · %80 | %75 | %95 | 12 · 14 · 14 · 15 | 4 / 1 / 0 (4 eğitimde) |
| 30 | %73 · %82 · %85 · %89 | %82 | %86 | 15 · 17 · 17 · 17 | 4 / 4 / 0 (4 eğitimde) |
| 100 | %86 · %91 · %94 | %90 | %87 | 17 · 18 · 19 | 3 / 3 / 1 (3 eğitimde) |
| her uçuşta yeni (çözüm) | %78 · %80 · %82 · %82 · %82 · %83 · %84 · %86 · %86 · %87 · %87 · %88 · %88 · %90 · %92 · %95 | %86 | %87 | 14 · 15 · 15 · 15 · 15 · 17 · 17 · 17 · 17 · 18 · 18 · 18 · 19 · 19 · 19 · 20 | 16 / 15 / 4 (16 eğitimde) |
| her uçuşta yeni, mesafe sensörü kapalı | %5 · %12 | %9 | %11 | 3 · 3 | 0 / 0 / 0 (2 eğitimde) |

**Ustalık adayları** (hepsi her uçuşta yeni orman):

| Değişiklik | Yeni ormanlar (100) | Ortalama | Sınav (20 orman) | 18 ve üstü | 19 ve üstü |
|---|---|---|---|---|---|
| yok (düz çözüm) | %78 · %80 · %82 · %82 · %82 · %83 · %84 · %86 · %86 · %87 · %87 · %88 · %88 · %90 · %92 · %95 | %86 | 14 · 15 · 15 · 15 · 15 · 17 · 17 · 17 · 17 · 18 · 18 · 18 · 19 · 19 · 19 · 20 | 7/16 | 4/16 |
| 128 drone | %87 · %92 · %92 · %92 · %92 · %93 · %93 · %93 · %94 · %95 · %96 · %97 · %97 · %97 · %98 · %100 | %94 | 15 · 18 · 19 · 19 · 19 · 19 · 19 · 19 · 19 · 19 · 19 · 20 · 20 · 20 · 20 · 20 | 15/16 | 14/16 |
| 18 ışın ve 5 m/s'lik hız sınırı | %86 · %94 · %97 · %98 | %94 | 16 · 19 · 19 · 20 | 3/4 | 3/4 |
| 128 drone, 18 ışın, 5 m/s (bir önceki sürümle) | %97 · %99 | %98 | ölçülmedi | | |
| 128 drone, 5 m/s (bir önceki sürümle) | %86 · %91 | %89 | ölçülmedi | | |

Üçüncü yıldızın eşiği 19 orman: 18 olsaydı düz çözüm de 16 eğitimin 7'sinde alırdı.

**Hız sınırı** (ilk denemeler; 60 ağaç, kademeli dersler denenirken; kapıya dönük burun ve σ ≤ 1 hepsinde var):

| Ödülde hız sınırı | Uçuş süresi | Yeni ormanlarda başarı |
|---|---|---|
| yok (12 ışın, her uçuşta yeni orman) | 3,9–4,9 sn | %10 · %10 · %10 · %22 · %35 |
| yok, öğrenme hızı "Yavaş" | 7,2 sn | %2 |
| yok, tek orman | 2,9 sn | %2 |
| yok, sensörsüz | 3,4 sn | %12 |
| 6 m/s | 10,1–10,6 sn | %75 · %78 · %85 |
| 4 m/s | 13,4 sn | %90 |

Bulgular:
- **Ezber ile beceri aynı grafikte ayrılıyor.** Tek ormanda eğitilen drone o ormanı 50. turda %100 geçiyor ve orada kalıyor; yeni ormanlardaki başarısı önce birlikte yükselip sonra geriliyor: 8 eğitimde en iyi beyin ortalama %31, 300. turdaki beyin %19. 3 ormanda da aynı gerileme var (%61'e karşı %37); 30 ormanda yok (%82'ye karşı %83).
- **Orman sayısı arttıkça boşluk kapanıyor.** Eğitim ormanlarındaki başarı ile yenilerdeki arasındaki fark 1 ormanda 69 puan, 3 ormanda 37, 10 ormanda 20, 30 ormanda 4. 100 ormanda ve her uçuşta yeni ormanda fark kalmıyor: o kadar çok orman ezberlenmiyor.
- **Görmeden olmuyor.** Mesafe sensörü kapalıyken her uçuşta yeni ormanla bile iki eğitim %5 ve %12.
- **Engel hızdı.** Hız sınırı olmadan drone saniyede ortalama 14 metreyle uçuyor; 12 metreden gördüğü ağaçtan kaçmaya bir saniyesi bile kalmıyor. Kasımdaki denemelerde de hız sınırı vardı ama yetmemişti; bu kez farklı olan, burnun hep gidilen yöne dönük kalması, keşif gürültüsünün tavanı ve 300 turluk bütçe. Bunların tek tek payı ölçülmedi.
- **Şanslı beyin.** Her turdan sonraki 20 uçuşluk denemede en yüksek sonucu veren beyin seçilince, 500 turluk iki eğitimde seçilen beyin yeni ormanların %86 ve %89'unu, eğitimin son beyinleri ortalama %96'sını geçti. Artık her tur 20 başka ormanda deneniyor ve sıralama son 9 turun ortalamasıyla. Aynı 20 eğitimde (düz çözüm, 128 drone, 18 ışınla 5 m/s) tek turun denemesiyle seçilen beyin yeni ormanların ortalama %87'sini geçiyor; son 5, 9, 15 ve 25 turun ortalamasıyla seçilen %90, %91, %88 ve %89'unu. 9 alındı; pencerenin uzunluğu az fark ediyor.
- **Daha uzun eğitim gerekmedi.** 400 turda iki eğitim %78 ve %88. Öğrenme hızı "Hızlı" iken %85 ve %90.
- **Küçük beyin yetmiyor.** 30 ormanla 2 × 16 beyin %56 ve %76, 2 × 32 %83 ve %86, 2 × 64 %86 ve %88.

Ölçüm aracına eklenenler (`ucus`): `--forests`, `--exam-scan` (kaç yeni ormanda sınansın), `--every`, `--first-seed`, `--stop-at`, `--pick-scan 1` (en iyi beyni seçme kurallarını aynı eğitimde karşılaştırır), `--trees`, `--gap`, `--nose`, `--practice`, `--init-sigma`, `--max-sigma`, `--ent`, `--gamma`. Boş bir Apple M4 Pro'da 300 tur 64 drone ile yaklaşık 46 sn, 128 drone ile 68 sn (40 turluk ölçümden). Ham çıktılar depoda yok; eğitim tekrarlanabilir, aşağıdaki komutlar aynı sayıları verir (hazır kurulumun 1., düz çözümün 2. tohumuyla denendi).

Oyuncu botu (`--bot=ucus_08`; hazır kurulumdan başlar, ipuçlarına uyar): hazır kurulumla 0 yıldız (4/20 orman), "Her uçuşta yeni" ile 2 yıldız (17/20), 128 drone ile 3 yıldız (19/20). Oyundaki eğitim ölçüm aracıyla aynı sonucu veriyor: üç sınav iki yerde de 4, 17 ve 19 orman. İlk eğitimin tohumu 1 (`first_seed`): bu tohumda hazır kurulum hikâyenin anlattığını gösteriyor. Eski seviyeler değişmedi: Uçuş 1–7 (çözüm kurulumu, 1. tohum) eski ve yeni sürümde aynı sonucu veriyor; dört determinizm özeti (araba, robot, uçak, roket) aynı. Bot, Uçuş 1 ve 3'ü yeni sürümde de üç denemede üç yıldızla bitiriyor.

```bash
cd core
cargo run --release -p nnsim-bench -- ucus --level ucus_08 --setup garage --seeds 8 --exam-scan 100
cargo run --release -p nnsim-bench -- ucus --level ucus_08 --setup solution --seeds 16 --exam-scan 100 --pick-scan 1
cargo run --release -p nnsim-bench -- ucus --level ucus_08 --setup solution --seeds 16 --exam-scan 100 --drones 128
cargo run --release -p nnsim-bench -- ucus --level ucus_08 --setup solution --seeds 4 --exam-scan 100 --rays 18 --param SINIR=5
cargo run --release -p nnsim-bench -- ucus --level ucus_08 --setup solution --seeds 2 --exam-scan 100 --rays 0
cargo run --release -p nnsim-bench -- ucus --level ucus_08 --setup solution --seeds 4 --exam-scan 100 --forests 10   # 3, 30, 100
```
