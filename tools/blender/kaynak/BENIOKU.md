# Kaynak dosyalar (oyuna ve depoya eklenmez)

| Dosya | Kaynak | Lisans |
|---|---|---|
| `CarConcept.glb` | <https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb> (11 778 688 bayt, 19 Kasım 2026) | CC BY 4.0: Eric Chadwick, © 2024 Darmstadt Graphics Group GmbH. Lisans Khronos logolarını ve markalarını **kapsamaz**. |

Bu özgün dosya Khronos ve 3D Commerce logolarını içerir; bu yüzden oyunla dağıtılmaz ve depoya da
eklenmez (`.gitignore`). Oyun bu dosyaya ihtiyaç duymaz; yalnızca arabayı yeniden üretmek için
gerekir. Önce bu klasöre indirin:

```bash
curl -L -o tools/blender/kaynak/CarConcept.glb https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb
```

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb -OutFile tools\blender\kaynak\CarConcept.glb
```

Oyunun kullandığı, logoları çıkarılmış dosyalar şu komutla yeniden üretilir (Blender 5.x; Windows'ta
`Blender` yerine Blender'ın kurulduğu klasördeki `blender.exe`):

```
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
    --python tools/blender/carconcept.py -- tools/blender/kaynak/CarConcept.glb shell/assets/modeller
```

Atıf ve değişikliklerin listesi: `shell/assets/LISANS.md`.
