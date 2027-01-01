# Teknik Tasarım (Faz 1)

**Sürüm:** v0.1 · **Tarih:** 18 Kasım 2026 · **Bağlı belgeler:** [Oyun planı](oyun-plani.md) · [Prototip brifi](prototip-brifi.md)

Bu belge prototipte yazılacak kodun nasıl yapılandırılacağını tanımlar. Buradaki kararlar prototipteki ölçümlerle güncellenir.

## 1. Tasarım ilkeleri

1. **Çekirdek her şeydir.** Simülasyon, ödül, sinir ağı ve eğitim Rust çekirdeğinde çalışır; Godot yalnızca görüntü ve arayüzdür.
2. **Her şey toplu.** Her işlem tek bir ajan için değil, aynı anda N ajan için tasarlanır (diziler yapısı, SoA).
3. **Puanlama deterministik.** Puanlanan değerlendirme her makinede bit düzeyinde aynı sonucu verir.
4. **Görünen kod çalışan koddur.** Ödül kodu ekranda gördüğün metnin ta kendisidir. Algoritma kodu ise Rust uygulamasıyla davranışsal olarak eşdeğer olduğu test edilen bir Python referansıdır.
5. **İçerik veriyle gelir.** Yeni bir araç türü, pist ya da görev eklemek, yeni bir fizik modülü gerekmedikçe kod değil veri işidir.

## 2. Depo yapısı

```
nn-sim/
├─ docs/                  plan, brif, teknik tasarım
├─ reports/               araştırma ve ölçüm raporları
├─ core/                  Rust çalışma alanı (workspace)
│  ├─ nnsim-core/         ajan modeli, toplu ortam arayüzü, alan tablosu, tohumlar
│  ├─ nnsim-physics/      araç, rijit cisim, eklemli robot, aerodinamik modülleri
│  ├─ nnsim-envs/         araba, drone, uçak, dört bacaklı ortamları; pist ve görev yükleyicileri
│  ├─ nnsim-dsl/          ödül dili: ayrıştırıcı, tip denetimi, ara temsil, toplu yorumlayıcı
│  ├─ nnsim-nn/           tensör işlemleri, katmanlar, Adam, deterministik aktivasyonlar
│  ├─ nnsim-algos/        genetik algoritma, PPO (CMA-ES isteğe bağlı)
│  ├─ nnsim-trace/        Canlı Kod olayları ve tensör anlık görüntüleri
│  ├─ nnsim-bench/        ölçüm aracı (komut satırı)
│  └─ nnsim-godot/        Godot eklentisi (GDExtension)
├─ shell/                 Godot 4 projesi (sahneler, arayüz, paneller)
├─ content/               ajan tanımları, pistler, görevler (JSON)
└─ python/                Faz 1'de yalnızca referans algoritma kodu (ppo.py, ga.py)
```

## 3. Çekirdek arayüzü

### 3.1 Toplu ortam

```rust
pub trait BatchEnv {
    /// Gözlem ve eylem boyutları, alan tablosu, zaman adımı
    fn spec(&self) -> &EnvSpec;
    /// N ortamı verilen tohumlarla sıfırlar
    fn reset(&mut self, seeds: &[u64]);
    /// N eylem vektörünü uygular ve fiziği bir adım ilerletir
    fn step(&mut self, actions: &[f32]);
    /// Ödül dilinin okuyacağı adlandırılmış durum alanları (her biri N uzunluğunda)
    fn fields(&self) -> &FieldTable;
    /// Sinir ağına girecek gözlemler (N × gözlem boyutu)
    fn observations(&self, out: &mut [f32]);
    /// Bitiş bayrakları: başarısızlık ve süre dolumu
    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]);
    /// Seçilmiş ajanların pozları (görüntü için)
    fn render_state(&self, ids: &[u32], out: &mut RenderFrame);
    /// Determinizm testi için durum özeti
    fn state_hash(&self) -> u64;
}
```

Ödül ortamın içinde hesaplanmaz. Ortam yalnızca adlandırılmış **alanları** yayınlar (`forward_velocity`, `rays`, `wall_contact`, `checkpoint_progress`…); ödül dili bu alanları okuyarak ödülü hesaplar. Böylece aynı ortam için sınırsız sayıda ödül yazılabilir. Gizli niyet metriği de aynı alanlardan, görev tanımındaki sabit bir programla hesaplanır.

### 3.2 Eğitim döngüsü ve kabukla iletişim

Çekirdek eğitimi arka plan iş parçacıklarında yürütür (rayon). Godot kabuğu çekirdekle iki kanal üzerinden konuşur:

- **Komutlar (kabuk → çekirdek):** ajan yükle, ödül kodunu güncelle, parametre değiştir, eğitimi başlat, duraklat, tek adım ilerlet, nesil seç.
- **Çıktılar (çekirdek → kabuk):** çift tamponlu görüntü karesi (seçilmiş ajanların pozları, saniyede 30–60 kez), metrik örnekleri, Canlı Kod olayları (saniyede en fazla 10 kez, seyreltilmiş), tanılama mesajları.

Eğitim hiçbir zaman görüntüyü beklemez; eğitim hızı ekran tazeleme hızından bağımsızdır.

## 4. Ajan tanım biçimi

Her ajan bir JSON dosyasıdır. Workshop'ta paylaşılacak birim de budur.

```json
{
  "format": "nnsim.agent/0.1",
  "name": "Oval pist — ilk araba",
  "body": { "type": "car.bicycle",
            "params": { "mass": 900, "max_steer_deg": 30, "engine_force": 6000, "grip": 1.0 } },
  "sensors": [
    { "type": "rays", "count": 9, "fov_deg": 180, "range_m": 40 },
    { "type": "speed" },
    { "type": "checkpoint_direction" }
  ],
  "actuators": { "mode": "continuous", "channels": ["steer", "throttle"] },
  "brain": { "type": "mlp", "hidden": [16, 16], "activation": "tanh" },
  "trainer": { "type": "ga", "population": 200, "elite": 10, "mutation_std": 0.1 },
  "reward": { "source": "reward.py" },
  "task": { "env": "track/oval_01", "episode_s": 60,
            "official_metric": "lap_time", "intent_metric": "clean_progress" },
  "weights": "weights.safetensors"
}
```

- `body.type` hangi fizik modülünün kullanılacağını, `params` o modülün ayarlarını belirler. Araba ve uçak türleri (go-kart, GT, ralli; planör, eğitim uçağı…) yalnızca farklı `params` setleridir.
- Gözlem vektörü sensör listesinden, eylem vektörü `actuators` alanından otomatik türetilir. Arayüz her ikisinin boyutunu ve anlamını gösterir.
- `trainer` değiştirilerek aynı ajan farklı öğrenme motorlarıyla eğitilebilir.

## 5. Ödül dili

### 5.1 Tasarım kararı

Ödül dili **Python'un katı bir alt kümesidir.** Oyunda yazılan ödül kodu, `nnsim` Python paketiyle gerçek Python'da da aynen çalışır (dışa aktarılan dosyanın başına `from nnsim.reward import *` satırı eklenir). Böylece "ekranda gördüğün kod çalışan koddur" ilkesi korunur ve Python'a aktarma neredeyse bedavaya gelir.

```python
W_SPEED = param(1.0, min=0.0, max=5.0, label="İleri hız")
W_WALL  = param(5.0, min=0.0, max=20.0, label="Duvar cezası")

def reward(s):
    r = 0.0
    r += W_SPEED * s.forward_velocity / s.max_speed
    r -= W_WALL * s.wall_contact
    if s.checkpoint_passed:
        r += 1.0
    return r
```

- **Her `param(...)` bildirimi bir kaydırıcıdır.** Kaydırıcı oynatılınca koddaki varsayılan değer güncellenir; kod değişince kaydırıcı güncellenir.
- **Her `r += …` ve `r -= …` satırı bir terimdir.** Çekirdek her terimin katkısını ayrı kaydeder; ödül çubukları ve satır içi canlı değerler buradan gelir.
- **Bölümü bitirmek:** `end_episode()` çağrısı (örneğin robot düştüğünde).

### 5.2 İzin verilenler ve yasaklar

**İzinli:**

- 32 bit kayan noktalı sayılar ve mantıksal değerler; `s.<alan>` ile durum alanları; sensör dizilerinde sabit indeks (`s.rays[0]`) ile `min`, `max`, `sum`, `mean`.
- Aritmetik, karşılaştırma, `and`, `or`, `not`, `if` / `elif` / `else`, yerel değişkenler.
- Beyaz listedeki fonksiyonlar: `abs`, `min`, `max`, `clamp`, `sqrt`, `exp`, `log`, `tanh`, `sin`, `cos`, `sign`.
- Sınırı derleme anında bilinen döngüler: `for i in range(8):`.

**Yasak:** `import`, dosya ve ağ erişimi, sınırsız döngüler, özyineleme, sınıflar, metin değerleri (yalnızca `param` etiketlerinde), global durumun değiştirilmesi. Böylece her ödül programının çalışma süresi derleme anında sınırlıdır.

### 5.3 Çalıştırma: toplu yorumlayıcı

Kaynak → ayrıştırıcı (satır ve sütun bilgili, Türkçe ve İngilizce hata mesajları) → tip denetimi → ara temsil (IR) → **toplu yorumlayıcı**.

Yorumlayıcı her IR komutunu tek bir ajan için değil, N ajanın tamamı için bir dizi işlemi olarak çalıştırır: `t3 = mul(W_SPEED, s.forward_velocity)` N elemanlı bir SIMD döngüsüne dönüşür. `if` blokları maskelerle hesaplanır. Yorumlama maliyeti komut başına bir kez ödendiği için ajan sayısı arttıkça ek yük yok denecek kadar azalır; JIT gerekmez.

Hedef: 1.000 ajan ve 20 satırlık bir ödül için adım başına 50 µs'den kısa (ölçülecek; tutmazsa IR'den Rust'a ön derleme denenecek).

### 5.4 Kaynak haritası

Her IR komutu kaynak satırına bağlıdır. Canlı Kod paneli bu harita sayesinde terim değerlerini ilgili satırın yanına yazar ve hata mesajlarını doğru satırda gösterir.

## 6. Fizik modülleri (Faz 1)

| Modül | Model | Eylemler | Ödül diline açılan başlıca alanlar | Not |
|---|---|---|---|---|
| `car.bicycle` | v0 (uygulandı): kinematik bisiklet modeli + tutunma sınırı, 30 Hz. Dinamik bisiklet ve lastik modeli sonraki adım. Düzlemsel dinamik, 3D görüntü. Işınlar yalnızca arabanın çevresindeki duvar parçalarına karşı denenir | Direksiyon, gaz/fren | `forward_velocity`, `lateral_velocity`, `rays[]`, `wall_contact`, `checkpoint_progress`, `checkpoint_passed`, `lap_completed` | Kendi kodumuz; en hızlı ve en deterministik yol |
| `drone.quad` | v0 (uygulandı): 6 serbestlik dereceli rijit cisim, toplam itki + gövde açısal hız hedefleri (birinci derece hız takibi), doğrusal sürükleme; 50 Hz denetim, 2 alt adım. Parkur JSON dosyasından (kapı merkezi, yönü, yarıçapı) | Toplam itki + üç gövde açısal hızı (karar verildi: dört motorlu kip ileride "uzman" seçeneği olabilir) | `gate_progress`, `gate_passed`, `gates_passed`, `speed`, `height`, `tilt`, `angular_rate_sq`, `crashed`, `lap_time` | Kendi kodumuz |
| `plane.fixed_wing` | v0 (uygulandı): 6 serbestlik dereceli rijit cisim; dört taşıyıcı yüzey (sol ve sağ kanat yarısı, yatay ve dikey kuyruk), her yüzeyde kendi hava hızından hücum açısı, stall'da düz levhaya geçen kaldırma ve sürükleme (Beard–McLain karışımı); sönüm ayrıca eklenmiyor, açısal hızdan kendiliğinden doğuyor; hızla azalan pervane itkisi; üç tekerlekli iniş takımı (yay-sönümleyici, burun tekerleği dümenle döner), kuyruk pabucu. 25 Hz denetim, 4 fizik alt adımı (10 ms). Rota JSON dosyasından (pist, rota noktaları, yarıçap) | İrtifa dümeni, kanatçık, istikamet dümeni, gaz | `airspeed`, `angle_of_attack`, `sideslip`, `altitude`, `vertical_speed`, `pitch`, `roll`, `throttle`, `on_ground`, `on_runway`, `stalled`, `tail_strike`, `crashed`, `waypoint_rel_pos[3]`, `waypoint_distance`, `waypoint_progress`, `waypoint_reached`, `waypoints_reached`, `angular_rate_sq` | Kendi kodumuz; uçak türleri yalnızca `PlaneParams` farkı. Kaza nedeni kaydediliyor (burun, kanat ucu, sert iniş, rotadan uzaklaşma) |
| `legged.quadruped` | v0 (uygulandı): 8 eklemli dört bacaklı gövde (bacak başına kalça + diz, düzlemsel bacaklar); Rapier çok gövdeli eklemleri, PD konum motorları (kp 40, kd 2, en çok 25 Nm); 50 Hz denetim, 2 fizik alt adımı; her robot kendi fizik dünyasında, paralel. 12 eklemli (yana açılan kalçalı) model sonraki adım | 8 hedef eklem açısı (varsayılan duruştan sapma) | `forward_velocity`, `lateral_velocity`, `torso_height`, `upright`, `action_sq_sum`, `foot_contacts[4]`, `torso_contact`, `fallen`, `progress` | Rapier seçildi (dördüncü kilometre taşı ölçümü, Bölüm 13); MuJoCo modeli karşılaştırma için `python/` altında |

Tüm modüller sabit zaman adımıyla (öneri: 1/60 sn, gerekirse alt adımlarla) ve yalnızca 32 bit kayan noktayla çalışır.

## 7. Sinir ağı ve algoritmalar

### 7.1 Sinir ağı kütüphanesi

- Yalnızca gerekenler: tam bağlantılı katman, tanh, ReLU, softmax; Gauss ve kategorik politika başları; değer başı; Adam; ortogonal başlatma.
- Toplu ileri ve geri geçiş: N satırlı matrisler üzerinde SIMD'li matris çarpımı, rayon ile paralel.
- **Deterministik çıkarım yolu:** Puanlanan değerlendirmelerde kendi `tanh` ve `exp` uygulamalarımız (libm tabanlı), sabit toplama sırası, FMA kapalı.
- Ağırlıklar `safetensors` biçiminde saklanır.

### 7.2 Genetik algoritma (varsayılan motor)

Popülasyondaki her birey bir ağırlık vektörüdür. Her nesilde tüm popülasyon toplu olarak bir deneme yapar ve toplam ödüle göre sıralanır. En iyi `elite` birey aynen korunur; kalanlar, en iyi yarıdan seçilen ebeveynlerin Gauss gürültüsüyle değiştirilmiş kopyaları olur. Sıralamaya dayalı seçim, oyuncu ödülü nasıl ölçeklerse ölçeklesin aynı sonucu verir.

### 7.3 PPO

- Sürekli eylemler için Gauss politika (duruma bağlı olmayan log standart sapma), ayrık eylemler için kategorik politika.
- GAE (γ = 0,99, λ = 0,95), kırpma 0,2, entropi katsayısı, değer kaybı; gözlem ve ödül normalizasyonu (kayan ortalama ve standart sapma), avantaj normalizasyonu.
- Varsayılanlar araştırmadaki sertleştirilmiş değerlerden gelir; oyuncu Laboratuvar'da değiştirebilir.
- **Doğrulama:** Aynı ortamda (ters sarkaç) Rust PPO ile Python referansı (`python/ppo.py`) beş tohumla karşılaştırılır; öğrenme eğrileri istatistiksel olarak uyumlu olmalıdır.

### 7.4 Aşama olayları

Algoritma çalışırken çekirdek aşama olayları yayınlar: `collect_rollouts(ilerleme)`, `compute_advantages`, `update(epoch, minibatch)`, `evaluate`, `next_generation`. Python referans kodundaki her bölüm `# @phase collect_rollouts` gibi bir işaretle etiketlidir; algoritma paneli olayları bu işaretlerle eşleyip ilgili satırları vurgular.

## 8. Canlı Kod altyapısı

| Panel | Veri kaynağı | Güncelleme sıklığı |
|---|---|---|
| Ödül | Terim kayıtları (seçili ajan için adım adım, popülasyon için deneme ortalaması) ve kaynak haritası | Saniyede ~10 |
| Gözlem ve eylem | Seçili ajanın gözlem ve eylem vektörleri | Saniyede ~10 |
| Beyin | Seçili ajanın katman aktivasyonları; ağırlık matrislerinin anlık görüntüsü | Aktivasyonlar saniyede ~10, ağırlıklar her güncellemede |
| Öğrenme motoru | Aşama olayları ve metrikler (kayıp, entropi, KL, açıklanan varyans) | Olay geldikçe |

Seyreltme çekirdekte yapılır; panel kapalıysa veri hiç üretilmez. Böylece Canlı Kod eğitimi yavaşlatmaz.

Ağ kodu (`Sequential(...)` görünümü) ajan tanımındaki `brain` alanından üretilir. Aynı metin, Faz 3'teki Python'a aktarmada gerçek PyTorch koduna dönüşür.

## 9. Godot kabuğu

- **Eklenti:** `nnsim-godot` (Rust GDExtension, `godot` crate'i) bir `NnsimSession` düğümü sunar: `load_agent`, `set_reward_source` (tanılama döndürür), `set_param`, `start`, `pause`, `step_once`, `select_agent`, `poll_frame`, `poll_events`.
- **Görüntü:** Popülasyon `MultiMeshInstance3D` ile tek çizim çağrısında; seçili ajan tam modelle. Nesil hayaletleri her neslin en iyi denemesinin yörüngesi olarak, renk geçişli çizgilerle çizilir.
- **Paneller:** Godot'nun `CodeEdit` bileşeni üzerine sözdizimi vurgulama, satır içi değerler (özel çizimle) ve hata işaretleri; grafikler için hafif bir çizim bileşeni.

## 10. Determinizm

- Sabit zaman adımı ve 32 bit kayan nokta; puanlama yolu FMA kapalı derlenir.
- Trigonometri ve üstel fonksiyonlar için kendi deterministik uygulamalarımız (libm tabanlı); platformun matematik kütüphanesi kullanılmaz. Vektör matematiğinde puanlama yolu için SIMD'siz yapılandırma.
- Rapier, `enhanced-determinism` özelliğiyle derlenir (Rapier'in kendi `libm` zorlaması dahil). Dört bacaklı robotta sonuç 1 ve 14 iş parçacığında bit düzeyinde aynı. MuJoCo da aynı makinede iş parçacığı sayısından bağımsız aynı sonucu veriyor, ama platformlar arası bit düzeyinde aynılık taahhüdü yok; robot fiziği için Rapier'in seçilmesinin bir nedeni bu.
- Puanlama yolunda paralel indirgeme yoktur; işlem sırası sabittir.
- **Test:** Her ortam için sabit tohumla 10.000 adımdan sonra `state_hash` değerleri Windows, macOS ve Linux'ta (x86 ve ARM) aynı olmalıdır. Bu test sürekli entegrasyonda her değişiklikte çalışır.
- Eğitimin makineler arasında aynı olması gerekmez; yalnızca puanlanan değerlendirme deterministiktir.

## 11. Ölçüm aracı (`nnsim-bench`)

```
nnsim-bench run --scenario car_ga --seeds 5 --machine-tag ref1
nnsim-bench run --scenario quadruped_ppo_rapier --seeds 5 --machine-tag ref3
nnsim-bench report --out reports/olcum-faz1.md
```

- **Senaryolar:** `car_ga`, `car_ppo`, `drone_ppo`, `plane_ppo`, `quadruped_ppo_rapier`, `quadruped_ppo_mujoco`, `cartpole_ppo_reference`.
- **Kaydedilenler:** saniyedeki ortam adımı, ilk görünür ilerleme süresi, hedef davranış süresi, son metrikler, donanım bilgisi.
- **Çıktı:** JSON ve Markdown tablo; sonuçlar depoda saklanır ve makineler arasında karşılaştırılır.

## 12. Test ve kalite

- **Birim testleri:** ödül dili ayrıştırıcısı ve yorumlayıcısı, fizik modülleri, sinir ağı gradyanları (sonlu farklarla kontrol).
- **Davranış testleri:** PPO referans karşılaştırması; genetik algoritmanın küçük bir popülasyonla arabaya kısa sürede tur attırması.
- **Determinizm testleri** (Bölüm 10).
- **Sürekli entegrasyon:** Üç işletim sistemi; her değişiklikte birim ve determinizm testleri, her gece kısa ölçümler.

## 13. Faz 1'de verilecek teknik kararlar

| Soru | Nasıl karar verilecek | Hafta |
|---|---|---|
| Ödül dili yorumlayıcısı yeterince hızlı mı? | Adım başına süre ölçümü; gerekirse IR'den Rust'a ön derleme | 3–4 |
| Godot'ya veri aktarımı ekran hızını düşürüyor mu? | Popülasyon büyüklüğüne göre kare süresi ölçümü | 3–4 |
| Robotlar için Rapier mi MuJoCo mu? | Aynı dört bacaklı model ve PPO ayarlarıyla hız, kararlılık, determinizm ve öğrenme süresi. **Karar: Rapier** (gerekçe ve ölçümler [ölçüm raporunda](../reports/olcum-faz1.md)) | 7–8 |
| Drone için eylem biçimi | Dört motor mu, toplam itki + açısal hız mı: öğrenme süresi ve oynanış. **Karar: toplam itki + açısal hız**; PPO beş tohumun beşinde parkuru medyan 3,7 saniyelik eğitimle bitirdi | 7–8 |
| GPU'da sinir ağı eğitimi değer mi? | wgpu denemesi; büyük ağ ve büyük toplu işte CPU'ya göre hızlanma. **Karar: yalnızca Ağır sınıfta.** Eğitim adımında GPU, Ağır sınıfta (3 × 512 gizli, toplu 8.192) 4,1 kat, çok ağır ağda 5,9 kat hızlı; Hafif sınıfta (PPO'nun bugünkü 64 × 64 ağı) CPU'nun yarı hızında, Orta sınıfta 1,9 kat. Hafif ve Orta CPU'da kalır; puanlanan değerlendirme her zaman CPU'da (GPU sonucu bit düzeyinde tekrarlanmaz). Ölçümler [ölçüm raporunda](../reports/olcum-faz1.md) | 9–10 |

## 14. Bağımlılıklar (öneri)

| Alan | Kütüphane | Lisans |
|---|---|---|
| Fizik | rapier3d (robotlar dahil seçildi); MuJoCo yalnızca karşılaştırma ve referans için, Python tarafında | Apache-2.0; Apache-2.0 |
| Paralellik | rayon | MIT / Apache-2.0 |
| Matematik | glam; libm (deterministik fonksiyonlar) | MIT / Apache-2.0 |
| Serileştirme | serde, serde_json; safetensors | MIT / Apache-2.0; Apache-2.0 |
| Godot bağlantısı | godot (gdext) | MPL-2.0 |
| GPU denemesi | wgpu 30 (`nnsim-gpu`); pollster; bytemuck | MIT / Apache-2.0; MIT / Apache-2.0; Zlib / Apache-2.0 / MIT |
| Komut satırı | clap | MIT / Apache-2.0 |

Hepsi ticari kullanıma izin veren lisanslardır; her bağımlılığın lisansı eklenirken yeniden doğrulanır.

## 15. Uygulama durumu (18 Kasım 2026, beşinci kilometre taşından sonra)

| Paket | Durum |
|---|---|
| `nnsim-core` | Hazır: toplu ortam arayüzü, alan tablosu, ödül arayüzü, `libm` tabanlı deterministik matematik, xoshiro256** rastgele sayı üreteci, durum özeti |
| `nnsim-physics` | Araba v0, drone v0 (toplam itki + açısal hız, birinci derece hız takibi) ve pervaneli uçak v0 (yüzey başına aerodinamik, iniş takımı, kaza türleri) hazır; ortak 3B vektör ve dördey `math3d` modülünde. Dört bacaklı robot Rapier ile kurulduğu için `nnsim-envs` içinde |
| `nnsim-envs` | Hazır: araba ortamı ve pist yükleyicisi (stadyum ve spline), ters sarkaç, drone ortamı ve parkur yükleyicisi (JSON), pervaneli uçak ortamı ve rota yükleyicisi (JSON; müfredat için bölümlerin bir kısmını havada başlatma seçeneği, kalkış ve rota için basit otopilot), dört bacaklı robot (Rapier çok gövdeli eklemleri, robot başına ayrı fizik dünyası, paralel), niyet metriği ve istismar sınıflandırması |
| `nnsim-nn` | Hazır: ileri geçiş, toplu ileri geçiş, geri yayılım (sonlu farklarla doğrulandı), Adam, gradyan kırpma, katman izleme, PyTorch benzeri görünüm. Toplu ileri geçiş devrik ağırlıklarla bitişik bellekte çalışıyor; tekli ileri geçişle bit düzeyinde aynı sonucu veriyor |
| `nnsim-gpu` | Deneme (beşinci kilometre taşı): wgpu ile tam bağlantılı ağın ileri ve geri geçişi ve Adam adımı (64 × 64'lük karelerle matris çarpımı, iş parçacığı başına 4 × 4 çıkış); CPU ile aynı parametre düzeni, CPU sonucuyla 10⁻⁶ düzeyinde uyumlu. PPO'ya bağlı değil |
| `nnsim-algos` | Hazır: genetik algoritma, paralel ve deterministik popülasyon değerlendirme, tek ajan tekrar oynatma, PPO (CleanRL ile aynı adımlar; aşama ve metrik bilgisi; sonuç iş parçacığı sayısından bağımsız) |
| `nnsim-bench` | Hazır: `run` (GA ile eğitim süresi ve hız), `hash` (determinizm), `istismar` (müze istismarları), `ppo` (ters sarkaç, araba, drone, uçak, dört bacaklı robot; politikayı JSON'a kaydetme; `--param` ile ödül kaydırıcıları), `fizik` (robotun fizik hızı, determinizmi ve kararlılığı), `ucak` (uçağın otopilotla görevi, gürültüye dayanıklılığı, hızı ve determinizmi), `gpu` (CPU–GPU eğitim adımı ve eylem seçimi karşılaştırması); SVG nesil hayaletleri, JSON çıktı |
| `nnsim-dsl` | Hazır (ikinci kilometre taşı): sözcük çözümleyici, ayrıştırıcı, derleyici, maskeli toplu yorumlayıcı; `param()` → kaydırıcı, `r += …` → terim, `end_episode()`; Türkçe hata mesajları ve yazım önerileri |
| `nnsim-godot` | v0.2 hazır (üçüncü kilometre taşı): `NnsimSession` sınıfı; GA ve PPO motorları, İzle ve Hızlı kipleri, pist geometrisi, arabalar, nesil hayaletleri, terim değerleri, davranış sınıflandırması, beyin aktivasyonları ve en güçlü bağlantılar, algoritma aşaması ve Python kaynağı |
| `nnsim-godot` (v0.3) | Beşinci kilometre taşında `NnsimArena` sınıfı eklendi: drone, dört bacaklı robot ve uçak PPO ile; araba oturumuyla aynı yöntem adları (Canlı Kod panelleri ikisiyle de çalışıyor), 3D gövde pozları, parkur geometrisi, her güncellemeden sonraki ortalama eylemli denemenin yolu, uçakta "hiç kalkmadan puan toplama" istismar uyarısı |
| `nnsim-trace` | Ayrı bir paket gerekmedi: aşama bilgisi doğrudan `Ppo::phase` ve istatistiklerden okunuyor |
| `python/` | Algoritma panelinde görünen referans kodlar (`ppo.py`, `ga.py`, `mlp.py`), ters sarkaç ortamı ve karşılaştırma betiği; robotun MuJoCo karşılığı (`quadruped_mujoco.py`) ve Rapier'de eğitilen politikayı MuJoCo'da çalıştıran aktarım testi (`quadruped_transfer.py`); numpy ve mujoco ile (proje içi `.venv`) |

Beşinci kilometre taşında eklenenler: pervaneli uçak fiziği ve ortamı (`content/routes/rota_01.json`; ödüller `ucak_rota.py` (naif, taksi istismarı) ve `ucak_rota_yamali.py`), uçak eğitiminde müfredat (`PlaneEnvConfig::airborne_start`, varsayılan ölçümde 0,5), kaza nedenleri, `nnsim-gpu` paketi ve `nnsim-bench gpu`, `nnsim-bench ucak`, `--param`; Godot kabuğu v0.3 (`NnsimArena`, alan seçimi, 3D görüntü).

Dördüncü kilometre taşında eklenenler: drone fiziği ve ortamı (`content/courses/halka_01.json`, ödül `drone_kapi.py`), dört bacaklı robot ortamı (ödül `kopek_yuru.py`; alanlar Bölüm 6'da), `QuadrupedConfig` ile ayarlanabilir motor kazançları, alt adım ve çözücü yinelemesi, `nnsim-bench fizik` ve `ppo --env drone|quadruped` komutları, robot politikasının JSON'a kaydedilmesi, PPO'nun sürekli eylem varsayılanında entropi katsayısı 0,01.

Üçüncü kilometre taşında eklenenler: `EnvSpec.discrete_actions` (ayrık eylemler), `BatchEnv::reset_agents` (PPO'nun kesintisiz deneyim toplaması için ajan bazında sıfırlama), Gymnasium'daki `CartPole-v1` ile aynı ters sarkaç ortamı, `nnsim-bench ppo` komutu.

İkinci kilometre taşında eklenenler: araba ortamına kapı geçişleri (`gate_crossed`, `gate_forward`, `gate_crossings`), `yaw_rate`, `time_alive`, `dt` alanları; ayarlanabilir kurallar ("takıldı", "ters yön", kapı sayısı); değişken genişlikli pistler; `nnsim_envs::behavior` modülünde niyet metriği ve istismar sınıflandırması; `nnsim-bench istismar` komutu.

Bu belgeden sapmalar:
- GA değerlendirmesi, ajanlar birbirini etkilemediği için popülasyonu parçalara bölüp her parçayı kendi iş parçacığında baştan sona koşturuyor (adım başına eşitleme yok); sonuç yine de iş parçacığı sayısından bağımsız.
- Araba fiziği 1/60 yerine 1/30 saniyelik adımla çalışıyor. Drone ve robot 50 Hz denetimle, denetim adımı başına iki fizik alt adımıyla (10 ms) çalışıyor. Uçak 25 Hz denetimle ve 4 fizik alt adımıyla (10 ms) çalışıyor.
- Dört bacaklı robot prototipte 12 yerine 8 eklemli (yana açılan kalça yok); `up_vector` yerine tek sayılık `upright` (gövde dikliği), `joint_torque_sq_sum` yerine `action_sq_sum` (eylem büyüklüğü) alanı var. Gerçek motor torkları Rapier'in çok gövdeli motorlarından kolayca okunamıyor.
- `nnsim-bench` senaryo adlarıyla değil alt komutlarla çalışıyor (`run`, `hash`, `istismar`, `ppo`, `fizik`, `ucak`, `gpu`); Markdown rapor elle yazılıyor.
- Uçakta kuyruğun yere değmesi kaza değil: kuyruk altında bir sürtme pabucu var (kuyruk vurması kaza sayıldığında ajan kalkışı öğrenemiyordu). Gözlemde rota noktalarının konumu yerine gövde eksenindeki yönü ve uzaklığı var; alanlara `sideslip`, `vertical_speed`, `throttle`, `on_ground`, `on_runway`, `tail_strike`, `waypoint_distance` ve ilerleme alanları eklendi.
- Godot ile çekirdek arasında olay kanalı yerine doğrudan çağrılar var: karmaşık veriler JSON metni, sayı dizileri paketli dizi olarak gidiyor. Hızlı kip şimdilik ana iş parçacığında çalışıyor ve arayüzü kısa süre bekletiyor.

## 16. Sürüş Akademisi (19 Kasım 2026)

Yarış dikey diliminin ([Yarış dikey dilimi](yaris-tasarimi.md)) teknik parçaları:

- **`nnsim-envs::world`:** Engeller (koni, varil, bariyer, park etmiş araç) ve yaya geçitleri pist koordinatında (pist boyunca konum `s`, yanal konum `d`) tanımlanır; `World::instance(track, seed, episode_s)` her deneme için somut dizilişi ve yaya zamanlamasını üretir (tohum: `world_seed · 0x9E3779B97F4A7C15 ^ seed`).
- **Araba ortamı (`CarEnv`):** `CarEnvConfig` yeni alanları: `heading_obs` (eski ölçümler için `true`; akademide `false`: gözlemde pist bilgisi yok), `ray_noise_m`, `camera: Option<CameraConfig>`, `world_seed`, `pedestrian_safety`. LIDAR kenarları ışının doğrultusunda, engelleri ve yayaları açı diliminde görür. Kamera her sütun için uzaklık ve sınıf (görüntü için) ve en yakın 3 nesnenin listesini (beyne giden, nesne başına 4 değer) üretir. Yeni bitiş nedenleri: `HitObstacle`, `HitPedestrian`, `PedestrianDanger`. Eski araba ölçümünün özeti (`ecca30428a29f3db`) değişmedi.
- **Tepkili yaya ve tam temas:** `CrosswalkDef.react_m` (pencere: [en az, en çok] uzaklık), `react_p`, `react_lead_s`, `react_group`, `react_spacing_m`, `react_speed`, `react_wait_m`. Yaya arabanın şu anki hızı ve ivmesiyle hesaplanan varış zamanına göre, arabanın önüne `lead_s` saniye önce varacak anda yola çıkar; grupta grubun ortası hedeflenir. `react_wait_m` verilirse yaya araba o kadar yaklaşınca kaldırımın kenarında belirip bekler (`Walker.wait`), sonra aynı hesapla fırlar; LIDAR kenarın arkasını göremez, kameranın nesne listesi görür (görüntüde de kenarın 1 m arkasına kadar yaya pikseli gösterilir). Olaylar arabanın dünya tohumundan türer (`World::react_event`): Bir nesildeki bütün arabalar aynı olayları görür. Seviyeler artık `pedestrian_safety` kullanmıyor (yakın geçiş kuralı çekirdekte duruyor ama hiçbir seviyede açık değil): deneme yalnızca temasla biter. Eski araba özeti (`ecca30428a29f3db`) aynı.
- **`nnsim-academy` paketi:** seviye dosyası (`content/levels/*.json`: pist, dünya, kurallar, bütçe, hazır kurulum, örnek çözüm, hedefler, ek sınavlar, ipuçları, tahmin sorusu, gece), garaj kurulumu (`Setup`) ve bütçe denetimi, `Trainer` (nesil başına birkaç dünya, deneme sürüşleriyle en iyi sürücünün saklanması; `run_generation` paralel, `LiveGen` adım adım, ikisi aynı sonucu verir), `exam_run` ve `full_exam` (yıldızlar ve ipuçları; bir ipucu `camera: true|false` ile yalnızca kurulumda kamera varken ya da yokken gösterilebilir, `Hint::applies`). Testleri: `nnsim-academy/tests/akademi.rs`.
- **`NnsimAcademy` (Godot sınıfı, `nnsim-godot/src/academy.rs`):** seviye listesi ve yükleme, garaj kurulumu ve bütçe, ödülün kaydırıcıları ve kaynağı, canlı nesil (`live_begin`, `live_step`), **arka plan iş parçacığında Hızlı ileri** (`fast_forward`, `ff_poll`; eğitici iş parçacığına taşınır, bitince geri alınır), tek arabalı sürüş (sınav ve "Ajan ol": `exam_begin`, `manual_begin`, `solo_step`; sınav görüntüsü `exam_run` ile adım adım aynıdır), yayalar (`walkers`: [x, y, yön_x, yön_y, anlık hız], bekleyen yayada hız 0; yürüme animasyonu için), sensör görüntüsü (`lidar`, `camera_columns`, `camera_objects`), beynin aktivasyonları ve kararı en çok etkileyen girdi (`top_influence`: her girdi tek tek "boş" değere çekilir), ödül terimleri.
- **Godot arayüzü (`shell/academy/`):** `academy.gd` ekranlar arası geçiş ve `user://akademi_ilerleme.json`; `screen_map`, `screen_briefing`, `screen_garage`, `screen_training` (eğitim, sınav ve Ajan ol kipleri), `screen_result`; `world_view.gd` 3D sahne (yarışan ve elenen arabalar iki ayrı katmanda, pist, kaldırım, yaya geçidi, engeller, yayalar, ışınlar, takip kamerası, gece farı); `car_eye.gd`, `track_map.gd`, `charts.gd` (nesil grafiği, beyin, akademi haritası); `ui.gd` tema ve yapı taşları; `brifing.gd`, `garaj.gd`, `egitim.gd`, `sonuc.gd` ve `ust_cubuk.gd` beş akademinin ortak ekran çerçeveleri ([shell/README.md, Arayüz](../shell/README.md)). Esnetme kipi `canvas_items`, en-boy `expand`, temel 1600 × 900.
- **Araba modeli (`world_view.gd`, `tools/blender/carconcept.py`):** Oyun açılışta `shell/assets/modeller/carconcept_*` dosyalarını okur: izlenen araba `govde_lod0` (+4 × `teker_lod0`, ayrı düğümler), yarışan kalabalık `govde_lod1` ve `teker_lod1` (iki MultiMesh; tekerler arabanın dönüşümü × tekerin yerel dönüşümü), elenenler `tam_lod1`, park etmiş araçlar `tam_orta`. Teker merkezleri, yarıçap ve dingil mesafesi `carconcept_bilgi.json`'dan gelir (`wheels`, `wheel_r`, `wheelbase`). `_variant(mesh, {"boya": …, "cam": …})` boyayı ve camı oyunun malzemeleriyle değiştirir: izlenen arabada içi görünen füme cam, ötekilerde opak koyu cam. Bir dosya eksikse proje sedanına (`sedan_*`, `teker_*`) düşülür. Özgün model CC BY 4.0; atıf `shell/assets/LISANS.md` ve Ayarlar ekranında.
- **Ölçüm:** `nnsim-bench akademi --level … --setup garage|solution --seeds N --robust M` (sağlamlık: sınav sürücüsünün hiç görmediği M dünyanın kaçında tur attığı, bitiş nedenleriyle); `--mode check` bütün seviyeleri doğrular. İnceleme: `--trace N`, `--trace-ok 1`, `--trace-exam 1` (sınav sürücüsünün son saniyeleri: hız, gaz, kameranın gördüğü yaya, en yakın yaya) ve `--events 1` (sınav, deneme ve sağlamlık dünyalarının tepkili yaya olayları).

## 17. Gerçekçi ortam v2 ve Uçuş Akademisi (19 Kasım 2026)

- **Kabukta çevre ve hava ayrı dosyalarda:** `shell/academy/sahne.gd` (arazi ve tepeler, bitki örtüsü, pist çevresi, şehir blokları, sokak öğeleri, levhalar, yol izleri, gece lambaları; `build` pistli seviye, `build_field` pistsiz uçuş sahası, `trees_at` engel ağaçları), `atmosfer.gd` (seviyeye göre HDRI, güneşin HDRI'deki en parlak noktadan bulunması, sis, hacimsel sis, SSR, SSIL, Ultra'da SDFGI, renk), `ayarlar.gd` (kalite düzeyi), `screen_settings.gd` (Ayarlar ekranı). Gölgelendiriciler: `zemin.gdshader` (arazi), `bitki.gdshader` (rüzgârlı yaprak ve çimen), `boya.gdshader` (aşınmış yol boyası), `pencere.gdshader` (gece yanan pencereler). Çok sayıdaki nesne 40 m'lik hücrelerde MultiMesh olarak çizilir; her hücre ayrıntı düzeyini görünürlük aralığıyla (`visibility_range_*`, solarak geçiş) değiştirir.
- **Drone ortamı (`nnsim-envs/src/drone_env.rs`):** kare kapı ve çerçeve çarpışması, asılı kalma hedefi, dikey silindir engeller (denemeden denemeye yer değiştirebilir), rüzgâr ve esinti (tohumla belirli), pil (itki oranının karesi + hızın küpü), 120°'lik ileri mesafe sensörü, bitiş nedenleri, yeni ödül alanları. Fizik adımı `step_drone_wind` rüzgârsız ve sınırsız itkide `step_drone` ile birebir aynı sonucu verir.
- **Uçuş Akademisi (`nnsim-academy/src/ucus.rs`):** seviye biçimi `nnsim.ucus/0.1` (`content/ucus/*.json`), kurulum (ışın sayısı ve menzil, beyin, drone sayısı, öğrenme hızı, eğitimde rüzgâr, ödül ve kaydırıcılar), PPO eğitimi (tur = 64 drone × 128 adım = bir güncelleme), her turdan sonra gürültüsüz deneme uçuşu ve en iyi beynin saklanması, sınav, yıldız koşulları ve ipuçları. Eğitim tohumla belirli (test: `training_is_deterministic`).
- **Godot sınıfı `NnsimHangar` (`nnsim-godot/src/hangar.rs`):** `NnsimAcademy` ile aynı akış ve benzer yöntem adları (izleme kipi `live_step`, arka plan iş parçacığında Hızlı ileri, tek drone'lu sınav); pozlar, parkur, engeller, hayalet yol Godot ekseninde.
- **Ölçüm aracı:** `nnsim-bench ucus --level ucus_0N|hepsi --setup garage|solution --seeds N` (ayrıca `--rounds`, `--rays`, `--range`, `--wind`, `--reward`, `--param`, `--learning`, `--drones`, `--neurons`, `--layers`).

## 18. Uçak Akademisi (21 Kasım 2026)

- **Uçak fiziği (`nnsim-physics/src/plane.rs`):** `step_plane_ext` rüzgâr (yalnızca aerodinamik: yüzeyler havaya göre hızı görür) ve ana tekerlek freni (`brake_mu`) ekler; rüzgâr sıfır ve fren 0 iken `step_plane` ile bit düzeyinde aynı (test: `calm_ext_matches_step_plane_bit_for_bit`; uçak özeti `6a6e86b4e14d6cf9` değişmedi).
- **Uçak ortamı (`nnsim-envs/src/plane_env.rs`):** iki görev. Rota görevi eskisi gibi (müfredat: `airborne_start`), ayrıca `finish_waypoints` ile başarıyla bitiş. İniş görevi (`LandingConfig`): süzülüş yolu, nişan noktası, yaklaşmanın başı, eğitimde rastgele sapmalar (`jitter`), piste yakın başlatan müfredat (`near_start`), "durdu" ölçütü; gaz yarının altındayken fren. Bitiş nedeni `PlaneEnd` (burun, kanat ucu, sert iniş, kayboldu, pistten çıktı, süre, bitirdi, indi); sonlanma: süre dolması kesme, gerisi son. İnişte gözlem 25 (radar altimetre, dikey hız, ILS göstergeleri). Yeni ödül alanları: `ground_speed`, `wind_speed`, `centerline`, `heading_error`, `aim_distance`, `glide_error`, `touchdown`, `touchdown_sink`, `landed`, `off_runway`, `finished`. Rüzgâr modeli drone'unkiyle aynı (`Wind::at`).
- **Uçak Akademisi (`nnsim-academy/src/ucak.rs`):** seviye biçimi `nnsim.ucak/0.1` (`content/ucak/*.json`); kurulum (beyin, uçak sayısı, öğrenme hızı, keşif, müfredat oranı, eğitimde rüzgâr, çeşitli yaklaşmalar, ödül ve kaydırıcılar); PPO eğitimi (tur = 64 uçak × 128 adım; entropi katsayısı 0,01, başlangıç gürültüsü σ 0,5); her turdan sonra deneme uçuşu (`Flight::Practice`: eğitim rotası ve rüzgârı, ama sınav gibi baştan), en iyi beyin, sınav (`Flight::Exam`), yıldızlar ve ipuçları. Eğitim tohumla belirli (test: `plane_training_is_deterministic`).
- **Godot sınıfı `NnsimAirfield` (`nnsim-godot/src/airfield.rs`):** `NnsimHangar` ile aynı akış ve yöntem adları; uçağa özgü `route_json` (pist, rota noktaları, nişan noktası, süzülüş yolu), `poses` (uçak başına 16 sayı: konum, yönler, motor, kumanda yüzeyleri, yerde mi), `plane_state_json` (göstergeler), `exploration` (şimdiki keşif gürültüsü).
- **Ölçüm aracı:** `nnsim-bench pilot --level ucak_0N|hepsi --setup garage|solution --seeds N` (kurulumu değiştiren seçenekler, `--every`, `--trace`; tohumlar paralel).

## 19. Robot Laboratuvarı (21 Kasım 2026)

- **Robot ortamı (`nnsim-envs/src/quadruped_env.rs`):** isteğe bağlı seçenekler (hepsi varsayılanda kapalı; kapalıyken robot özeti `527d1f3642d6e7c1` aynı): `end_on_fall` (düşünce deneme biter mi; kapalıyken her düşüş bir `fallen` olayı), `imu` ve `joint_speed_sensors` (kapalıysa o gözlemler 0), `max_torque` (motor gücü), `terrain` (yolun enine tahtalar; tohumdan; zeminle aynı çarpışma grubu, ayak teması tahtada da sayılır), `pushes` (tohumdan itme takvimi; çok gövdeli eklem zincirinde anlık hız değişimi işlenmediği için bir denetim adımı süren kuvvet), `payload_kg` (gövdeye ek kütle), `scanner` (gözleme önündeki zeminin yüksekliği: 31 girdi). Yeni alanlar: `power` (PD torku × eklem hızı), `down`, `pushed`, `planks_crossed`. Robotlar artık tohumla kurulur (yalnızca rastgele seçenekler kullanır); son biten denemenin yeri görünüm için saklanır.
- **Robot Laboratuvarı (`nnsim-academy/src/robot.rs`):** seviye biçimi `nnsim.robot/0.1` (`content/robot/*.json`); kurulum (beyin, robot sayısı, öğrenme hızı, keşif, ufuk γ, düşünce bitir, sensörler, motor gücü, eğitimde tahta/itme/yük, tarayıcı, ödül ve kaydırıcılar); PPO (tur = 64 robot × 128 adım); deneme yürüyüşü ve sınava girecek beynin **oyuncunun ödülüyle** seçilmesi (`practice_reward`); yürüyüş ölçüleri (`WalkTrack`: yol, gövde yüksekliği, enerji, kayma) ve görüntü kaydı (deneme yürüyüşünün bütün pozları, her 2 adımda bir); sınav (düşmek her zaman denemeyi bitirir), yıldızlar ve ipuçları. Eğitim tohumla belirli (test: `robot_training_is_deterministic`).
- **Godot sınıfı `NnsimRobotLab` (`nnsim-godot/src/robotlab.rs`):** `NnsimAirfield` ile aynı akış; robota özgü `poses` (robot başına 9 gövde × 7), `robot_states`, `robot_state_json`, `planks`, `lab_json`, `replay` ve `replay_dt` (Hızlı ileri sürerken en yeni deneme yürüyüşünün kaydı). Robotun fiziği Godot ile aynı eksenleri kullanır (x ileri, y yukarı, z sağ).
- **Ölçüm aracı:** `nnsim-bench robot --level robot_0N|hepsi --setup garage|solution --seeds N` (kurulumu değiştiren seçenekler, `--every`; tohumlar paralel).

## 20. Uzay Üssü (21 Kasım 2026)

- **Roket fiziği (`nnsim-physics/src/rocket.rs`):** kendi rijit cisim çözücümüz (yarı örtük Euler, dördeyle dönme; Rapier gerekmedi). Yalpalı ana motor (itki gövde ekseninde, yalpa noktası ağırlık merkezinin altında: eğik itki gövdeyi döndürür), birinci dereceden gaz gecikmesi, yakıt akışı itki / (Isp · g₀), yakıtla azalan kütle ve eylemsizlik (dolu silindir), RCS, ince atmosferde sürükleme. İki denetim kipi: `Raw` (eylemler yalpa açısı) ve `Attitude` (eylemler istenen eğim; içteki PD denetleyici önce yalpayı, kalan torku RCS'yi kullanır; gövde ekseni etrafındaki dönüş her kipte söndürülür). Dört ayak: yay-sönümleyici dik kuvvet, sürtünme bir alt adımda ayağı durduracak kadarla sınırlı (yüksek dik kuvvette açık Euler'in kararsızlığını önler). Kazalar: ayak kırılması (ilk değişte dikey hız > 3,5 m/s), gövdenin altının yere değmesi, yerdeyken 40°'den çok yatma. Görünüm için son yalpa açıları ve RCS kullanımı durumda saklanır.
- **İniş ortamı (`nnsim-envs/src/rocket_env.rs`):** 0,1 sn denetim, 8 alt adım; gezegen her denemede listeden tohumla seçilir (Ay, Mars); başlangıç aralıklardan ya da sabit (`FixedStart`, sınav). İniş onayı: en az üç ayak yerde, hız < 0,5 m/s, eğim < 0,3 rad, açısal hız < 0,3 rad/s, 1 sn boyunca. Gözlem 19 (hız ve yerçekimi sensörleri kapalıysa o girdiler 0), eylem 3. Deneme ölçüleri (`RocketLog`: yere değişler, ilk ve en sert değme hızı, yakıt, asılı kalma süresi) ve son biten denemenin yeri (`RocketLastEnd`) görünüm ve sınav için. Örnek otopilot (`landing_autopilot`) testlerde ve ölçüm aracında.
- **Uzay Üssü (`nnsim-academy/src/uzay.rs`):** seviye biçimi `nnsim.uzay/0.1` (`content/uzay/*.json`); kurulum (beyin, roket sayısı, öğrenme hızı, keşif, ufuk γ, denetim kipi, hız ve yerçekimi sensörleri, eğitimin gezegeni, ödül ve kaydırıcılar); PPO (tur = 32 roket × 128 adım); her turdan sonra beş deneme inişi ve sınava girecek beynin oyuncunun ödülüyle (beş inişin ortalaması; en yüksek ortalamaya %3 kadar yakın en yeni beyin) seçilmesi; iniş ölçüleri (`DescentTrack`) ve görüntü kaydı (her adımda 15 sayılık kare, Godot ekseninde; kalan yakıt dahil); sınav, yıldızlar ve ipuçları. Eğitim tohumla belirli (test: `space_training_is_deterministic`).
- **Godot sınıfı `NnsimSpaceport` (`nnsim-godot/src/spaceport.rs`):** `NnsimRobotLab` ile aynı akış; rokete özgü `site_json`, `poses` (roket başına 15 sayı), `rocket_states`, `rocket_state_json`, `last_ends`. Fizik x, y yatay, z yukarı kullanır; sınıftan çıkan her şey Godot ekseninde (x, y yukarı, −z).
- **Ölçüm aracı:** `nnsim-bench uzay --level uzay_0N|hepsi --setup garage|solution --seeds N` (kurulumu değiştiren seçenekler, `--every`, `--trace 1`); `nnsim-bench roket` (otopilotla Ay ve Mars inişleri, gürültüye dayanıklılık, hız; özet `3b00b8592beb536e` her makinede aynı olmalı).

## 21. Ders planı ve meydan turu (31 Aralık 2026)

İki akademinin 8. seviyeleri için iki yeni eğitim düzeni. İkisi de varsayılanda kapalı; kapalıyken eski seviyeler ve determinizm özetleri aynı.

- **Ders planı (`quadruped_env.rs`, `LessonPlan`):** her robot kendi dersinin zemininde yürür (`lessons`: ders başına tahtalar ya da düz). Deneme bitince gidilen yola bakılır: `pass_m` ve üstü bir üst ders, `fail_m`'den azı bir alt ders, arası aynı ders; geçme yolunu yürüyüp sonra düşen robot da dersini geçmiştir. `stuck_s` saniyedir 0,3 m ilerleyemeyen robotun denemesi biter ve son sayılır (kesme değil): tahtanın önünde beklemek beyne kazanç getirmez. Pusula (`compass`) gözleme gövdenin yola göre yönünü ekler (2 sayı; 28 girdi). Tahtalar salonu boydan boya keser, yana kayan robot dolaşamaz. `last_ends`: düştü, dersini geçti, yerinde saydı.
- **Akademide ders planı (`robot.rs`, `LessonPlanDef`):** ders sayısı, en yüksek tahta, geçme yolunun aralığı, tahtaların dizilişi; kurulumda `lessons` (cm), `pass_m`, `compass`. Deneme yürüyüşü son dersin zemininde `practice_layouts` ayrı dizilişte yapılır; sınava ortalama puanı en yüksek beyin girer (tek dizilişte seçilen beyin çoğu kez şanslı beyindi). İpuçları plana da bakabilir (`first_min_cm`, `last_max_cm`, `last_min_cm`, `pass_min_m`, `pass_max_m`, `compass`).
- **Meydan turu (`plane_env.rs`, `CircuitConfig`):** `landing` ile birlikte verilir. Uçak pistten kalkar, rota noktalarını sırayla geçer; son noktadan sonra `on_final` olur: hedef nişan noktasıdır, gaz geri çekilince tekerlekler frenlenir, durunca uçuş biter. Eğitim uçuşu pist başından, bir bacağın içinden (`leg_state`: `leg_speed`, `spread`, sapmalar `jitter`) ya da son yaklaşmadan başlar; paylar `starts`. Rotadan `stray_m` kadar uzaklaşan uçak kaybolmuş sayılır. Gözlem 26 (inişin 25 girdisi ve `on_final`); eksen, süzülüş yolu ve pist yönü göstergeleri `on_final` olana kadar 0. Ödül dilinde yeni alan `on_final`.
- **Akademide meydan turu (`ucak.rs`, `CircuitDef`):** görev `circuit`; kurulumda `starts` (pist başı, rota, son yaklaşma payları; `starts_option` ile garajda). Deneme uçuşu ve sınav her zaman pist başından. İndirim çarpanı ve keşif gürültüsünün tavanı seviyede (`gamma`, `max_sigma`). `PlaneRound::legs` eğitimin başından beri her bacakta kaç adım geçtiğini sayar ("Deneyim" grafiği). İpuçları eksik başlangıç yerine göre seçilebilir (`from_runway`, `from_route`, `from_final`); yıldız ölçüsü `start_places`, payı 0 olmayan yerlerin sayısıdır.
- **Keşif gürültüsüne tavan (`ppo.rs`, `PpoConfig::max_log_std`):** eylem gürültüsü σ öğrenilen bir parametredir; entropi ödülü (0,01) onu sürekli büyütür, uzun eğitimde frenleyen bir şey yoksa patlar. Meydan turunda 500 turda 0,5'ten 5–13'e çıktı: eğitim uçuşları rastgele tam kumandalarla uçuyordu, gürültüsüz sınav beyni ise başka bir uçuş yapıyordu. Tavan her güncellemeden sonra uygulanır; varsayılan `None`, eski seviyeler değişmedi.
- **İlk eğitimin tohumu (`first_seed`):** eğitimin tohumu oyuncunun deneme numarasıdır; bu iki seviyede ilk denemeninkini seviye seçer (sonrakiler birer artar). İlk eğitim hazır kurulumla yapıldığı için seviyenin anlattığı davranışı göstermeli: uçağın 1. tohumu 8 tohum içinde kalkamayan tek tohumdu, oysa hikâye uçağın turu dönüp inemediğini anlatıyor.
- **Godot sınıfları:** `NnsimRobotLab`'a `lessons`, `lesson_planks`, `practice_planks`; `NnsimAirfield`'ın `route_json`'unda `circuit`, `history_json`'unda `legs`, `plane_state_json`'unda `on_final`.
- **Ölçüm aracı:** `robot`ta `--lessons`, `--pass-m`, `--compass`, `--layouts`, `--stuck`, `--exam-cm`, `--exam-scan`; `pilot`ta `--starts`; ikisinde de `--exam-at` (eğitimi durdurmadan ara sınav: "en çok N tur" yıldızı tek koşuyla ölçülür).

## 22. Sık orman: görülmemiş yerde sınav (1 Ocak 2027)

Uçuş Akademisi'nin 8. seviyesi için: her uçuşta başka bir orman ve üç ayrı orman kümesi. Hepsi varsayılanda kapalı; kapalıyken eski seviyeler ve determinizm özetleri aynı.

- **Orman (`drone_env.rs`, `ForestConfig`, `make_forest`):** parkurun çevresindeki dikdörtgene tohumdan gövdeler serpilir; gövdelerin merkezleri arasında en az `gap` (geçilecek aralık hep kalır), kapıların ve kalkışın çevresinde `clear` kadar boşluk. `layouts` eğitimin kaç ayrı ormanda yapılacağıdır (0 = her uçuşta yenisi). Taçlar `crown_z`'den başlar: drone ağaçların üstünden geçemez. Işınlar yalnızca menzile giren gövdeleri hesaba katar.
- **Burnu uçuş bilgisayarı çevirir (`nose_gain`):** dönüş komutu beyinden alınmaz, burun sıradaki kapıya döner. Işınlar burnun önündeki 120°'ye baktığı için drone hep gittiği yöne bakar.
- **Üç orman kümesi (`ucus.rs`, `ForestDef`, `ForestRun`):** eğitim ormanları (kurulumda `forests`), deneme ormanları ve sınav ormanları ayrı tohumlardan gelir; makine öğrenmesindeki eğitim, doğrulama ve test kümesi. Her turdan sonra aynı beyin 20 deneme ormanında ve 20 eğitim ormanında uçar: `FlightEval`'deki `forests`/`forests_passed` ve `seen`/`seen_passed`.
- **En iyi beynin seçimi (`trailing_score`, `practice_range`):** tek turun 20 uçuşluk denemesi şansa çok bağlı; yüzlerce tur arasından en yükseği seçilince şanslı beyin seçiliyordu (500 turluk iki eğitimde seçilen beyin yeni ormanların %86 ve %89'unu geçti, eğitimin son beyinleri ortalama %96'sını). Artık her turun deneme ormanları yeni ve sıralama son 9 turun ortalamasıyla: 180 ayrı orman. Başka seviyelerde seçim değişmedi.
- **Orman sınavı (`forest_exam`, `forest_whens`):** aynı beyin 20 sınav ormanında birer kez uçar; ilk üçü ekranda, kalanı görüntüsüz. Yıldız ölçüsü `forests_passed`; ayrıca `forest_time` (geçilen ormanlarda ortalama süre) ve `train_forests`. İpucunun nedeni sırayla: sensör kapalı ("blind"), eğitim ormanlarındaki başarı yenilerdekinden en az 25 puan yüksek ("memorised"), yoksa kalan ormanlardaki en sık bitiş nedeni. İpuçları `max_forests` ile orman sayısına da bakabilir.
- **Godot sınıfı `NnsimHangar`:** `forest_preview(k)` (garajdaki kurulumun k. eğitim ormanı), `forest_sample(k)` (brifingin örnekleri), `same_forest(i)` (izlenen drone'la aynı ormanda uçanlar; ötekiler çizilmez), `forest_exam_json`, `exam_next`; `exam_report_json`'da `flights` (orman başına ağaçlar, yol, bitiş).
- **Görünüm (`shell/academy/orman.gd`):** ormanın çamları üç ayrıntı düzeyinde birer MultiMesh; yeni uçuş yeni dönüşümler demektir, düğüm kurulmaz. Kamerayla drone'un arasına ve kameranın yanına giren gövde çizilmez. Genel kamera ağaçların yalnızca alt gövdesini gösterir.
- **İzlenen drone (`ucus_training.gd`, bütün Uçuş Akademisi):** en öndeki drone'a geçmek, herkes parkuru bitirmeye başlayınca hep bitmek üzere olan uçuşa geçmek demekti: görüntü Sık Orman'da saniyede 3–6, Halka Turu'nda 4 kez atlıyordu. Artık bitiren drone'un yeni uçuşu baştan izlenir; düşünce kamera 0,8 sn enkazda kalır, sonra parkurun ilk yarısındaki en öndeki drone'a geçilir. Kamera 12 metreden uzağa süzülmez, atlar; izlenen drone görüntünün ortasından 19°'den fazla uzaklaşmaz. Başsız ölçümde (yedi seviye, 15–20'şer saniye) izlenen drone karelerin %100'ünde görünüyor; önce Sık Orman'ın 120. turunda %66'sında, öteki ölçümlerde %85–100'ünde görünüyordu.
- **Ölçüm aracı:** `ucus`ta `--forests`, `--exam-scan` (kaç yeni ormanda sınansın), `--every` (ara satır), `--first-seed`, `--stop-at`, `--pick-scan 1` (seçme kurallarını karşılaştırır), `--trees`, `--gap`, `--nose`, `--practice`, `--init-sigma`, `--max-sigma`, `--ent`, `--gamma`.
