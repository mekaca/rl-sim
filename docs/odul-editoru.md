# Ödül editörü: kullan → değiştir → yarat

[Öğrenme denetiminin](ogrenme-denetimi.md) 6. önerisi (adım 3). Planın "kullan → değiştir → seç → yarat" sırasının son iki basamağı eksikti: oyuncu ödül kartlarını seçip kaydırıcılarını ayarlayabiliyor, ama kodu yalnızca okuyabiliyordu.

## 1. Oyuncu ne yapabilir

- **Kodu düzenlemek.** Garajın "Kodu göster" paneli düzenlenebilir. Kod yazıldıkça derlenir; hata varsa satırı işaretlenir ve ödül dilinin Türkçe mesajı ("12. satır, 8. sütun: 's.landd' diye bir alan yok. Bunu mu demek istedin: s.landed?") altta görünür. Hatalı kodla eğitim başlamaz.
- **Kartın koduna dönmek.** Düzenlenen kodun kartında "(düzenlendi)" yazar; "Kartın koduna dön" düğmesi kartın dosyasındaki koda döndürür.
- **Kaydırıcılar koddan gelir.** `param(...)` satırları değişince kaydırıcılar da değişir (eklenen, silinen, yeni etiketli).
- **Alanların listesi.** Panelde ödülün okuyabileceği alanlar (`s.altitude`, `s.landed` …) ve her birinin kısa açıklaması; tıklanan alan imlecin yerine yazılır.
- **Kalıcılık.** Düzenlenen kod kurulumla birlikte saklanır (ilerleme dosyasında, seviye başına); oyun kapanıp açılınca garajda yine o kod vardır.

## 2. Kod düzeltme seviyeleri

Bazı seviyelerde ödülün hatası kodda ve düzeltilmiş hali başka bir kartta yok: oyuncu kodu düzeltmek zorunda. Bu seviyelerde kart listesi yalnızca hatalı programları içerir; seviyenin çözüm kurulumu kartın dosyası artı düzeltilmiş koddur (`solution.reward_code`). İpucunun üç kademesi korunur; çözüm kademesi değişecek satırı tam metniyle söyler ("Koddaki `A` satırını `B` yap").

- **Sürüş 3 · Meydanlı Pist** (kod paneli bu seviyede tanıtılıyor). Kartlar "Hız" ve "Hayatta kal"; "İlerleme" yok. Düzeltme: `r += HIZ * s.forward_velocity * s.dt` → `r += HIZ * s.checkpoint_progress`. Düzeltilmiş kod eski çözümle (İlerleme kartı) aynı hesabı yapar; 8 tohumda 8 × ★★.
- **Uzay 2 · Mühendisin Ödülü:** üç adımlı hata ayıklama. Kartlar "Hayatta kal" ve "Ayaklar yere değsin"; "İn ve dur" yok. Her adım tek satır:

| Adım | Belirti (ipucu durumu) | Düzeltme | Sonuç (8 tohum) |
|---|---|---|---|
| 1 | roket zıplıyor ("hop") | `if s.touchdown:` → `if s.landed:` | 8/8 iniyor (★), ama alanın 15–18 m dışına |
| 2 | alanın dışına iniyor ("off_pad") | `if s.landed:` → `if s.landed and s.on_pad:` | 8/8 alana iniyor, ama 1,6–2,3 m/s (★) |
| 3 | sert değiyor ("hard", "slow") | yumuşaklık çarpanında `s.touchdown_speed` → `s.max_impact` | ★★ 15/16 |
| Ustalık | merkeze 2 m'den yakın | `r += 40.0 * max(0.0, 1.0 - s.pad_distance / 10.0)` satırını eklemek | ★★★ 13/16 (eklemeden 2/16) |

  3. adımın dersi: bir olayı bildiren alan (`s.touchdown_speed`) yalnızca olayın adımında doludur; iniş onaylandığında sıfırdır. "Alanlar" listesi bunu söylüyor.
- **Uçak 4 · Tepe ve Vadi** kod düzeltme seviyesi olmadı: "Tırmanma" kaydırıcısını 0'a çekmek de çözüyor (8'de 6); kod düzeltmesi (tırmanma satırına `sign(s.waypoint_rel_pos[2]) *`) kaydırıcıdan iyi değil.

Denenip alınmayanlar (Uzay 2): yalnızca 1. adım ★★ vermiyor; "Yere yumuşak değme" kaydırıcısını büyütmek (60–100) ve yere yaklaşırken hızlı düşmeye ceza satırı eklemek yumuşaklığı belirgin artırmıyor (0,6 m/s'nin altı 16'da 5 civarı); "İniş alanına yaklaşma" 4–8 bazı eğitimleri bozuyor.

## 3. "Ödülü sen yaz" seviyeleri

Her akademinin sonunda isteğe bağlı bir seviye (`free_garage`: ilk eğitim kilidi ve tahmin sorusu yok, garaj ve kod paneli baştan açık): tek kart "Boş sayfa" (`bos_*.py`: yalnızca `def reward(s): return 0.0`, sözdizimi örnekleri yorum satırında). Haritada "isteğe bağlı" yazıyor; akademinin yıldız toplamına girmiyor. Kalibrasyon için çözüm kurulumu bilinen iyi bir ödülün kodu (oyuncu görmez, oyuncu botu kullanır).

| Seviye | Görev | Yıldızlar | Boş sayfa | Örnek ödül (★★★) |
|---|---|---|---|---|
| Sürüş 9 | oval pistte tur | tur · ≤ 25 sn · en çok 8 nesil | 0/4 | "İlerleme": 8/8 ★★ (★★★ için erken sınav) |
| Uçuş 7 | üç kapı | 1 kapı · 3 kapı · ≤ 3 sn | 0/4 | "Kapıya yaklaş", zaman cezası 2: 6/8 |
| Uçak 7 | kalkış ve nokta | havalan · noktaya var · ≤ 45 sn | 2/4 ★, 0 ★★ | "Kalk ve uç": 5/8 |
| Robot 7 | yürü | 20 sn dur · 8 m · 20 m | — | "Yürü", ileri yürüme 2: 8/8 |
| Uzay 7 | Ay'a iniş | in · alana ≤ 1,5 m/s · merkeze ≤ 3 m, ≤ 1 m/s | 0/4 | "İn ve dur": 6/8 |

## 4. Teknik

- **Çekirdek:** her akademinin kurulumuna `reward_code` (isteğe bağlı kaynak). Ödül yükleyiciler (`load_*_reward`) `reward_code` varsa onu derler, yoksa kartın dosyasını okur. Eğitim, hızlı ileri, deneme uçuşları, sınav ve ölçüm aracı aynı yoldan geçer.
- **Godot sınıfları:** `compile_reward_json(kaynak)` → `{ok, params, terms}` ya da `{ok: false, line, col, message}`; `reward_fields_json()` → ortamın alanları (ad, genişlik) ve `content/rewards/alanlar.json`'dan açıklamaları.
- **Güvenlik:** ödül dili kum havuzunda çalışır (dosya, ağ, döngü sınırı: en çok 256 tekrar, 20 000 komut); derlenemeyen kod eğitime gitmez.
- **Ölçüm aracı:** `--reward-code dosya.py` (seviyenin kartı yerine bir dosyadaki kodu kurulumun kodu yapar); `ucus`, `pilot`, `robot`, `uzay` ve `akademi` komutlarında.
- **Kabuk:** ortak editör `shell/academy/odul_editoru.gd` (beş garaj); eğitim ekranlarının ödül paneli düzenlenmiş kodu ve kaydırıcılarını gösterir ("· DÜZENLENMİŞ KOD"); oyuncu botu "Koddaki `A` satırını `B` yap" ve "Koddaki `A` satırından sonra `B` satırını ekle" ipuçlarını uygular, çözüm kurulumunun kodunu editöre yazar.
- **Alan açıklamaları:** `content/rewards/alanlar.json` (beş akademinin 109 alanı; birimi ve ne zaman dolduğu).
