# Dış kaynaklı varlıklar

## Dokular ve gökyüzü (CC0)

Bu klasördeki dokular ve gökyüzü görüntüleri [Poly Haven](https://polyhaven.com) kaynaklıdır ve
**CC0** (kamu malı) lisanslıdır: ticari kullanım dahil serbest, atıf gerekmez. 19 Kasım 2026'da
`dl.polyhaven.org` adresinden indirildi; her dosya Poly Haven API'sinin verdiği MD5 ile doğrulandı.

| Klasör | Varlık | Çözünürlük | Kullanım |
|---|---|---|---|
| dokular/asphalt_02 | Asphalt 02 | 2K | yol |
| dokular/concrete_pavement | Concrete Pavement | 2K | kaldırım |
| dokular/concrete_floor_02 | Concrete Floor 02 | 1K | bordür |
| dokular/leafy_grass | Leafy Grass | 1K | çim |
| dokular/painted_plaster_wall | Painted Plaster Wall | 1K | sıvalı cephe |
| dokular/red_brick_03 | Red Brick 03 | 1K | tuğla cephe |
| dokular/aerial_asphalt_01 | Aerial Asphalt 01 | 2K | şehirde eskimiş asfalt |
| dokular/patterned_brick_floor | Patterned Brick Floor | 2K | şehir kaldırımı (beton parke) |
| dokular/grass_ground | Grass Ground | 2K | kırsal zemin (çimen ve toprak) |
| dokular/gravel_ground_01 | Gravel Ground 01 | 2K | pist kenarı çakıl, şehir arsaları |
| gokyuzu/kloofendal_48d_partly_cloudy_puresky_2k.hdr | Kloofendal 48d Partly Cloudy (Pure Sky) | 2K | yedek gündüz gökyüzü |
| gokyuzu/kloppenheim_02_puresky_2k.hdr | Kloppenheim 02 (Pure Sky) | 2K | yedek gece gökyüzü |
| gokyuzu/rural_asphalt_road_2k.hdr | Rural Asphalt Road | 2K | 1. seviye (öğle) |
| gokyuzu/meadow_2_2k.hdr | Meadow 2 | 2K | 2. seviye (sabah), uçuş |
| gokyuzu/golden_gate_hills_2k.hdr | Golden Gate Hills | 2K | 3. seviye, rüzgârlı tepe |
| gokyuzu/lilienstein_2k.hdr | Lilienstein | 2K | 4. seviye (gün batımı), pil yarışı |
| gokyuzu/urban_street_01_2k.hdr | Urban Street 01 | 2K | 5. seviye (bulutlu şehir) |
| gokyuzu/wide_street_02_2k.hdr | Wide Street 02 | 2K | 6. seviye (güneşli şehir) |
| gokyuzu/hansaplatz_2k.hdr | Hansaplatz | 2K | 7. seviye (yağmurlu gece) |
| gokyuzu/potsdamer_platz_2k.hdr | Potsdamer Platz | 2K | 8. seviye (şehir merkezi) |

Her dokuda üç harita var: `diff` (renk), `nor_gl` (normal, OpenGL düzeni), `arm` (ortam
gölgelemesi, pürüzlülük, metallik).

## Bitki ve şehir modelleri (Poly Haven, CC0)

Aşağıdaki modeller [Poly Haven](https://polyhaven.com)'ın **CC0** (kamu malı) modellerinden bu
projede oyuna uyarlandı (ayrıntı düzeyleri, uzak görünüm kartları, birleştirilmiş binalar). CC0:
atıf gerekmez; yine de kaynakları burada listeliyoruz. 19 Kasım 2026'da indirildi. Ham dosyalar
depoya girmez; indirme komutları `tools/blender/kaynak/polyhaven_bitki.md` ve
`polyhaven_sehir.md` içinde, dönüştürme betikleri `tools/blender/bitki.py` ve `sehir.py`.

| Oyundaki dosyalar | Poly Haven kaynağı |
|---|---|
| modeller/agac_ince_* | tree_small_02 |
| modeller/agac_genis_* | jacaranda_tree |
| modeller/agac_zeytin_* | island_tree_02 |
| modeller/agac_cam_* | fir_tree_01 |
| modeller/cali_1_*, cali_2_*, cali_3_* | shrub_02, shrub_04, searsia_lucida |
| modeller/cimen_kart*.glb | grass_medium_01 |
| modeller/bina_1 … bina_3 | modular_urban_apartments_facade, rollershutter_door |
| modeller/bina_4, bina_5 | modular_factory_facade |
| modeller/cop_kutusu, bank, yangin_musluk, elektrik_kutusu | metal_trash_can, modular_street_seating, fire_hydrant, utility_box_01 |
| modeller/beton_bariyer, klima, kepenk | concrete_road_barrier_02, exterior_aircon_unit, rollershutter_door |
| modeller/ortulu_araba_* | covered_car |

## Araba modeli: Car Concept (CC BY 4.0)

`modeller/carconcept_*` dosyaları Khronos Group'un glTF örnek varlıklarındaki **Car Concept**
modelinden türetilmiştir:

- **Eser:** Car Concept (model ve dokular)
- **Yaratıcı:** Eric Chadwick; telif hakkı © 2024 Darmstadt Graphics Group GmbH
- **Kaynak:** <https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept>
  (`glTF-Binary/CarConcept.glb`, 11 778 688 bayt; 19 Kasım 2026'da indirildi)
- **Lisans:** [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/)
  (CC BY 4.0). Lisans, Khronos logolarını ve markalarını kapsamaz.
- **Kökeni:** Unity Fan'in kamu malı (CC0) "Free Concept Car 004" modelinden geliştirilmiştir
  (<https://sketchfab.com/3d-models/free-concept-car-004-public-domain-cc0-4cba124633eb494eadc3bb0c4660ad7e>).
- **Değişiklikler (NN-SIM):** `tools/blender/carconcept.py` ile
  - logolar çıkarıldı (plaka, direksiyon amblemi, jant göbeği, fren kaliperi ve aynadaki logo
    dokusu; lastik yanaklarındaki KHRONOS ve 3D Commerce yazıları);
  - görünmeyen ya da ağır parçalar silindi (silecekler, motor bölmesi, aks, pedallar, paspaslar,
    fren kaliperleri);
  - araba oyunun çarpışma ölçüsüne getirildi: boy ve yükseklik %1 büyütüldü, genişlik %15
    daraltıldı (4,4 × 1,9 m);
  - tekerler ayrıldı ve jant iki yüzlü yapıldı, fren diski düz metal oldu;
  - kalabalık ve park etmiş araçlar için sadeleştirilmiş, dokusuz ayrıntı düzeyleri üretildi;
  - malzemeler yeniden adlandırıldı; oyun boyayı ve camı kendi malzemesiyle değiştirir.

Atıf oyunda da gösterilir (Ayarlar, "Hakkında ve emeği geçenler"). Değiştirilmiş model aynı CC BY 4.0
lisansıyla dağıtılır. Özgün dosya yalnızca yeniden üretim için `tools/blender/kaynak/` içinde
durur; oyuna eklenmez.

## Yazı tipleri (SIL Open Font License 1.1)

`yazitipi/` klasöründeki yazı tipleri SIL Open Font License 1.1 ile dağıtılır: oyunla birlikte
dağıtmak ve gömmek serbest; yazı tipleri tek başına satılamaz. Lisans metni aynı klasörde.
22 Kasım 2026'da Google Fonts deposundan (<https://github.com/google/fonts>) indirildi, değiştirilmedi.

| Dosya | Yazı tipi | Telif | Kullanım |
|---|---|---|---|
| `Barlow-*.ttf` | Barlow | © 2017 The Barlow Project Authors (<https://github.com/jpt/barlow>) | gövde metni, düğmeler |
| `BarlowCondensed-*.ttf` | Barlow Condensed | © 2017 The Barlow Project Authors | başlıklar, sayılar |

Lisans metni: `yazitipi/OFL-Barlow.txt`. Barlow'da olmayan birkaç işaret (★ → ✓) işletim sisteminin yazı tipinden gelir.

## Arayüz sesleri

Arayüz sesleri (tıklama, yıldız, kilit açma…) oyunun içinde kodla üretilir (`academy/ses.gd`); ses
dosyası yoktur.

## Oyunun simgesi

`simge/` klasöründeki simge bu projede çizildi (`simge.svg`): küçük bir ağın düğümlerinden N harfi. `simge.png` ondan
Godot'un SVG çizicisiyle, `simge.ico` (Windows; kenar boşluğu yok) ImageMagick ile üretilir.

## Projede üretilen modeller

Sokak lambası, yedek ağaç, yedek yaya ve yedek sedan modelleri bu projede Blender ile üretilir
(`tools/blender/oyun_varliklari.py`); gerçekçi çocuk ve yetişkin yayalar da öyle
(`tools/blender/insanlar.py`, `modeller/insan_*`). Bunlar dış kaynaklı değildir; bu bölümdeki bütün modeller ve
dokular kod gibi MIT lisanslıdır (depo kökündeki `LICENSE`). Car Concept dosyaları yoksa oyun bu
sedana döner. Uçuş Akademisi'nin drone'u, pervaneleri, yarış kapıları, kalkış pisti, güvenlik ağı ve
bayrağı da projede üretilir (`tools/blender/drone_varliklari.py`). Trafik levhaları oyunun içinde
SVG'den çizilir; yoldaki çatlak, yama, yağ lekesi, rögar ve su birikintisi izleri gürültüden üretilir.

Uçak Akademisi'nin eğitim uçağı (`modeller/ucak_*`: iki ayrıntı düzeyi, kanatçıklar, irtifa ve istikamet
dümenleri, pervane ve pervane diski) ile havaalanı eşyaları (`modeller/havaalani_*`: hangar, kontrol kulesi,
rüzgâr tulumu ve direği, pist kenar lambası, PAPI, pist ve yol tabelaları, çit, yakıt kamyonu) da projede
üretilir (`tools/blender/ucak_varliklari.py`); dokuları (kabin atlası ve kadranlar, oluklu sac, tulum bantları,
örgü tel) betikte hesaplanır, dış kaynaklı hiçbir dosya kullanılmaz. Uçağın kuyruğundaki "TC-NNS" kodu
uydurmadır; gerçek tescil, logo ya da marka yoktur.

Robot Laboratuvarı'nın dört bacaklı robotu (`modeller/robot_*`: gövde, uyluk ve baldır, her biri iki ayrıntı
düzeyinde; IMU modülü ve sırt yükü) ile laboratuvar salonu, zemin işaretleri ve eşyaları (`modeller/lab_*`: tezgâh,
bilgisayar masası, raf, sunucu kabini, şarj istasyonu, bariyer, koni, büyük ekran, kablo kanalı, yangın söndürücü)
da projede üretilir (`tools/blender/robot_varliklari.py`); dokuları (cilalı beton zemin, panel ve trapez sac normal
haritaları, tehlike şeridi, ahşap, delikli pano, koli, ekranlardaki gösterge paneli) betikte hesaplanır, dış
kaynaklı hiçbir dosya kullanılmaz. Robot özgün bir tasarımdır; gerçek bir ürünü, markayı ya da logoyu taklit etmez.

Uzay Üssü'nün iniş roketi (`modeller/roket_*`: gövde, yalpalı motor, kalabalık sürümü, alev, iniş izi), Ay ve Mars iniş
alanları (`modeller/ay_*`, `modeller/mars_*`: zeminler, iz ve krater çıkartmaları, kayalar, Ay göğündeki Dünya), iniş pisti
ve üs eşyaları (`modeller/us_*`: yaşam modülü, sera kubbesi, güneş paneli dizisi, haberleşme çanağı, yakıt tankları,
basınçlı gezgin, kontrol kulesi, iniş ışığı direği, kargo konteynerleri) ile yıldızlı gökyüzü dokusu
(`gokyuzu/uzay_yildizlar.png`) da projede üretilir (`tools/blender/uzay_varliklari.py`); dokuları (panel boyası, buruşuk MLI
folyo, motor çanının ısı renkleri, regolit ve Mars toprağı, pist karoları, tekerlek ve ayak izleri, kayalar, güneş
hücreleri, kapitone örtü, Dünya, yıldız alanı) betikte gürültüden hesaplanır, dış kaynaklı hiçbir dosya kullanılmaz. Roket
ve üs özgün tasarımlardır; gerçek bir aracı, kurumu, markayı, logoyu ya da ulusal bayrağı taklit etmez; roketin üstündeki
"NN-SIM" yazısı oyunun adıdır.
