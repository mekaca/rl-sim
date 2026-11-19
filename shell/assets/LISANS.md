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
| gokyuzu/kloofendal_48d_partly_cloudy_puresky_2k.hdr | Kloofendal 48d Partly Cloudy (Pure Sky) | 2K | gündüz gökyüzü |
| gokyuzu/kloppenheim_02_puresky_2k.hdr | Kloppenheim 02 (Pure Sky) | 2K | gece gökyüzü |

Her dokuda üç harita var: `diff` (renk), `nor_gl` (normal, OpenGL düzeni), `arm` (ortam
gölgelemesi, pürüzlülük, metallik).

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

Atıf oyunda da gösterilir (Akademi haritasının altı). Değiştirilmiş model aynı CC BY 4.0
lisansıyla dağıtılır. Özgün dosya yalnızca yeniden üretim için `tools/blender/kaynak/` içinde
durur; oyuna eklenmez.

## Projede üretilen modeller

Yaya, ağaç, sokak lambası ve yedek sedan modelleri bu projede Blender ile üretilir
(`tools/blender/oyun_varliklari.py`); dış kaynaklı değildir. Car Concept dosyaları yoksa oyun bu
sedana döner.
