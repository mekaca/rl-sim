# Poly Haven bitki kaynakları (CC0)

`tools/blender/bitki.py` bu dosyalardan ağaç, çalı ve çimen modellerini üretir. Hepsi
[Poly Haven](https://polyhaven.com)'dan, **CC0** (kamu malı, atıf gerekmez). 19 Kasım 2026'da
`dl.polyhaven.org` adresinden indirildi; her dosya Poly Haven API'sinin verdiği MD5 ile doğrulandı.
Ham dosyalar `tools/blender/kaynak/polyhaven/<varlık>/` altında durur (~1 GB, depoya girmez;
`.gitignore`). Oyun bu dosyalara ihtiyaç duymaz, yalnızca modelleri yeniden üretmek için gerekir.

| Varlık | glTF çözünürlüğü | Oyundaki ad |
|---|---|---|
| [tree_small_02](https://polyhaven.com/a/tree_small_02) | 2k | agac_ince |
| [jacaranda_tree](https://polyhaven.com/a/jacaranda_tree) | 2k | agac_genis |
| [island_tree_02](https://polyhaven.com/a/island_tree_02) | 2k | agac_zeytin |
| [fir_tree_01](https://polyhaven.com/a/fir_tree_01) (`.bin` 478 MB) | 2k | agac_cam ("a" ağacı) |
| [shrub_02](https://polyhaven.com/a/shrub_02) | 1k | cali_1 ("a" çalısı) |
| [shrub_04](https://polyhaven.com/a/shrub_04) | 1k | cali_2 |
| [searsia_lucida](https://polyhaven.com/a/searsia_lucida) | 1k | cali_3 ("c" çeşidi) |
| [grass_medium_01](https://polyhaven.com/a/grass_medium_01) | 1k | cimen_kart, cimen_kart_kuru |

## 1. glTF ve eklediği dosyalar

`https://api.polyhaven.com/files/<varlık>` yanıtında `gltf → <çözünürlük> → gltf` altında `.gltf`
adresi ve `include` (göreli yol → adres) listesi var; hepsi göreli yolları korunarak indirilir.
JSON yalnızca `python3 -I` ile okunur (indirilen klasörden hiçbir şey çalıştırılmaz):

```bash
cd tools/blender/kaynak/polyhaven
for a in tree_small_02:2k jacaranda_tree:2k island_tree_02:2k fir_tree_01:2k \
         shrub_02:1k shrub_04:1k searsia_lucida:1k grass_medium_01:1k; do
  id=${a%%:*}; r=${a##*:}; mkdir -p "$id"
  curl -s -A "nnsim-asset-fetch" "https://api.polyhaven.com/files/$id" | python3 -I -c '
import json, sys
g = json.load(sys.stdin)["gltf"][sys.argv[1]]["gltf"]
print(g["url"].rsplit("/", 1)[1], g["url"], g["md5"])
for yol, v in g["include"].items():
    print(yol, v["url"], v["md5"])' "$r" |
  while read -r yol url md5; do
    mkdir -p "$id/$(dirname "$yol")"
    curl -s -f -L -A "nnsim-asset-fetch" -o "$id/$yol" "$url"
    [ "$(md5 -q "$id/$yol")" = "$md5" ] || echo "MD5 HATASI: $id/$yol"
  done
done
```

## 2. Ayrıca indirilen haritalar

Poly Haven'ın glTF dosyalarında yaprak dokuları JPG'dir, saydamlık (alfa) taşımaz. Alfa haritaları
ve kuru çimen rengi ayrı indirilip aynı `textures/` klasörüne konur (API'de `leaves_alpha`,
`twig_alpha`, `Alpha`, `dry_diff` anahtarları):

```bash
cd tools/blender/kaynak/polyhaven
al() { curl -s -f -L -A "nnsim-asset-fetch" -o "$1/textures/$(basename "$2")" "$2"; }
al tree_small_02   https://dl.polyhaven.org/file/ph-assets/Models/png/2k/tree_small_02/tree_small_02_leaves_alpha_2k.png
al jacaranda_tree  https://dl.polyhaven.org/file/ph-assets/Models/png/2k/jacaranda_tree/jacaranda_tree_leaves_alpha_2k.png
al island_tree_02  https://dl.polyhaven.org/file/ph-assets/Models/png/2k/island_tree_02/island_tree_02_leaves_alpha_2k.png
al fir_tree_01     https://dl.polyhaven.org/file/ph-assets/Models/png/2k/fir_tree_01/fir_tree_01_twig_alpha_2k.png
al shrub_02        https://dl.polyhaven.org/file/ph-assets/Models/png/1k/shrub_02/shrub_02_alpha_1k.png
al shrub_04        https://dl.polyhaven.org/file/ph-assets/Models/png/1k/shrub_04/shrub_04_alpha_1k.png
al searsia_lucida  https://dl.polyhaven.org/file/ph-assets/Models/png/1k/searsia_lucida/searsia_lucida_alpha_1k.png
al grass_medium_01 https://dl.polyhaven.org/file/ph-assets/Models/png/1k/grass_medium_01/grass_medium_01_alpha_1k.png
al grass_medium_01 https://dl.polyhaven.org/file/ph-assets/Models/jpg/1k/grass_medium_01/grass_medium_01_dry_diff_1k.jpg
```

## 3. Modelleri üretmek

```
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
    --python tools/blender/bitki.py -- tools/blender/kaynak/polyhaven shell/assets/modeller \
    reports/ekran/bitki_onizleme.png
```
