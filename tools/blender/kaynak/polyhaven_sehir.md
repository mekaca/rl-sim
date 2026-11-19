# Poly Haven şehir varlıkları (CC0)

Bütün dosyalar [Poly Haven](https://polyhaven.com) kaynaklıdır ve **CC0** (kamu malı) lisanslıdır.
19 Kasım 2026'da indirildi; her dosyanın boyutu ve MD5'i Poly Haven API'sinin verdiğiyle
doğrulandı. Bir varlığın dosya listesi (adresler, boyutlar, MD5) API'den alınır:

```bash
curl -s -A "nnsim-asset-fetch" https://api.polyhaven.com/files/<varlık>
```

## Modeller → `tools/blender/kaynak/polyhaven/<varlık>/` (depoya ve oyuna girmez)

| Varlık | Doku | Oyundaki çıktı |
|---|---|---|
| metal_trash_can | 1K | cop_kutusu |
| modular_street_seating | 1K | bank |
| fire_hydrant | 1K | yangin_musluk |
| utility_box_01 | 1K | elektrik_kutusu |
| concrete_road_barrier_02 | 1K | beton_bariyer |
| covered_car | 1K | ortulu_araba_lod0/lod1 |
| exterior_aircon_unit | 1K | klima |
| rollershutter_door | 1K | kepenk (binalarda da) |
| modular_urban_apartments_facade | 2K | bina_1, bina_2, bina_3 |
| modular_factory_facade | 2K | bina_4, bina_5 |

API'deki `gltf → <çözünürlük> → gltf` kaydının `.gltf` dosyası ile `include` altındaki her dosya
(`.bin` ve `textures/*.jpg`) göreli yoluyla indirilir. Adres örnekleri:
`https://dl.polyhaven.org/file/ph-assets/Models/gltf/1k/fire_hydrant/fire_hydrant_1k.gltf`,
`…/Models/gltf/8k/fire_hydrant/fire_hydrant.bin`, `…/Models/jpg/1k/fire_hydrant/fire_hydrant_diff_1k.jpg`.

```bash
cd tools/blender/kaynak/polyhaven
for v in metal_trash_can:1k modular_street_seating:1k fire_hydrant:1k utility_box_01:1k \
         concrete_road_barrier_02:1k covered_car:1k exterior_aircon_unit:1k rollershutter_door:1k \
         modular_urban_apartments_facade:2k modular_factory_facade:2k; do
  id=${v%:*}; r=${v#*:}
  curl -s -A "nnsim-asset-fetch" https://api.polyhaven.com/files/$id |
    python3 -I -c 'import json, sys; g = json.load(sys.stdin)["gltf"][sys.argv[1]]["gltf"]
print(g["url"], "%s_%s.gltf" % (sys.argv[2], sys.argv[1]))
for yol, d in g["include"].items(): print(d["url"], yol)' $r $id |
    while read url yol; do mkdir -p "$id/$(dirname "$yol")"; curl -s -A "nnsim-asset-fetch" -o "$id/$yol" "$url"; done
done
```

## Gökyüzü (HDRI, 2K) → `shell/assets/gokyuzu/<varlık>_2k.hdr`

rural_asphalt_road, meadow_2, golden_gate_hills, lilienstein, urban_street_01, wide_street_02,
potsdamer_platz, hansaplatz. Adres: `https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/<varlık>_2k.hdr`

```bash
for id in rural_asphalt_road meadow_2 golden_gate_hills lilienstein urban_street_01 wide_street_02 \
          potsdamer_platz hansaplatz; do
  curl -s -A "nnsim-asset-fetch" -o shell/assets/gokyuzu/${id}_2k.hdr \
    https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/${id}_2k.hdr
done
```

## Zemin dokuları (2K JPG) → `shell/assets/dokular/<varlık>/`

| Varlık | Kullanım | Neden |
|---|---|---|
| patterned_brick_floor | kaldırım | iki tonlu gri beton kilit taşı; Türkiye ve Avrupa kaldırımlarının tipik döşemesi (doku 1,8 m) |
| aerial_asphalt_01 | yıpranmış, yamalı asfalt | zift dolgulu çatlaklar ve lastik izleri olan eski yol (doku 30 m) |
| grass_ground | kırsal zemin | yer yer toprak görünen yıpranmış çimen (doku 2,5 m) |
| gravel_ground_01 | yol kenarı (banket) | sıkışmış çakıl ve kumlu toprak (doku 3 m) |

Her dokuda `diff` (renk), `nor_gl` (normal, OpenGL düzeni), `arm` (ortam gölgesi, pürüzlülük,
metallik) vardır. Adres: `https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/<varlık>/<varlık>_<harita>_2k.jpg`

```bash
for id in patterned_brick_floor aerial_asphalt_01 grass_ground gravel_ground_01; do
  mkdir -p shell/assets/dokular/$id
  for h in diff nor_gl arm; do
    curl -s -A "nnsim-asset-fetch" -o shell/assets/dokular/$id/${id}_${h}_2k.jpg \
      https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/$id/${id}_${h}_2k.jpg
  done
done
```

## Oyun dosyalarının üretimi

```
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
    --python tools/blender/sehir.py -- tools/blender/kaynak/polyhaven shell/assets/modeller \
    reports/ekran/sehir_onizleme.png
```
