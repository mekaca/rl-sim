# NN-SIM çekirdeği (Rust)

Simülasyon, ödül, sinir ağı ve eğitim burada çalışır; görüntü ve arayüz Godot kabuğunda (`../shell`). Tasarım: [../docs/teknik-tasarim.md](../docs/teknik-tasarim.md).

## Paketler

| Paket | İçerik |
|---|---|
| `nnsim-core` | Toplu ortam arayüzü (`BatchEnv`), alan tablosu, ödül arayüzü, deterministik matematik, rastgele sayı üreteci, durum özeti |
| `nnsim-physics` | Fizik modülleri: araba v0, drone v0 (rüzgârlı), pervaneli uçak v0 (rüzgâr ve tekerlek freni); ortak 3B vektör ve dördey |
| `nnsim-envs` | Araba, ters sarkaç, drone, pervaneli uçak (kalkış ve rota ya da iniş) ve dört bacaklı robot (Rapier; isteğe bağlı sensör kapatma, motor gücü, tahtalar, itmeler, yük) ortamları; pist, parkur ve rota yükleyicileri (`../content/tracks`, `courses`, `routes`); yerleşik ödüller |
| `nnsim-academy` | Akademiler: Sürüş (evrim, `../content/levels`), Uçuş (drone, PPO, `../content/ucus`), Uçak (pervaneli uçak, PPO, `../content/ucak`) ve Robot Laboratuvarı (dört bacaklı robot, PPO, `../content/robot`) seviyeleri, garaj kurulumu, eğitim, sınav, yıldızlar ve ipuçları |
| `nnsim-nn` | Tam bağlantılı sinir ağı: ileri geçiş, geri yayılım, Adam |
| `nnsim-algos` | Genetik algoritma, PPO, paralel ve deterministik değerlendirme |
| `nnsim-dsl` | Ödül dili: Python'un katı alt kümesi, `param()` kaydırıcıları, terimler, toplu yorumlayıcı |
| `nnsim-bench` | Ölçüm aracı: eğitim süresi, hız, determinizm, nesil hayaletleri, istismar deneyleri, robot ve uçak fiziği, CPU–GPU karşılaştırması |
| `nnsim-gpu` | GPU denemesi (wgpu): tam bağlantılı ağın ileri ve geri geçişi ve Adam adımı |
| `nnsim-godot` | Godot kabuğu için eklenti (`NnsimAcademy`: Sürüş Akademisi; `NnsimHangar`: Uçuş Akademisi; `NnsimAirfield`: Uçak Akademisi; `NnsimRobotLab`: Robot Laboratuvarı; eski prototip için `NnsimSession` ve `NnsimArena`); bkz. [../shell/README.md](../shell/README.md) |

## Komutlar

```bash
cargo test
cargo run --release -p nnsim-bench -- run --track circuit_01 --seeds 5
cargo run --release -p nnsim-bench -- run --track circuit_01 --reward ilerleme.py --seeds 1 --gens 40 --svg ../reports/olcum/hayaletler.svg
cargo run --release -p nnsim-bench -- istismar --seeds 5
cargo run --release -p nnsim-bench -- ppo --env cartpole --seeds 5
cargo run --release -p nnsim-bench -- ppo --env car --track circuit_01 --seeds 5
cargo run --release -p nnsim-bench -- ppo --env drone --seeds 5
cargo run --release -p nnsim-bench -- ppo --env plane --seeds 5
cargo run --release -p nnsim-bench -- ppo --env quadruped --seeds 5
cargo run --release -p nnsim-bench -- fizik
cargo run --release -p nnsim-bench -- ucak
cargo run --release -p nnsim-bench -- gpu
cargo run --release -p nnsim-bench -- hash --track circuit_01
cargo run --release -p nnsim-bench -- akademi --level akademi_06 --setup solution
cargo run --release -p nnsim-bench -- ucus --level ucus_03 --setup solution --seeds 4
cargo run --release -p nnsim-bench -- pilot --level ucak_05 --setup garage --seeds 8
cargo run --release -p nnsim-bench -- pilot --level ucak_05 --setup solution --seeds 1 --trace 1
cargo run --release -p nnsim-bench -- robot --level robot_04 --setup garage --seeds 8
```

`akademi`, `ucus`, `pilot` ve `robot` komutları akademi seviyelerini ölçer: her tohumda başlangıç (`--setup garage`) ya da çözüm (`--setup solution`) kurulumuyla bütçenin tamamı kadar eğitir, en iyi beyni sınava sokar, yıldızları ve ipucunu yazar. `pilot` (Uçak Akademisi) kurulumu komut satırından değiştirmeye izin verir (`--reward`, `--learning`, `--explore`, `--curriculum 0.5`, `--variety 1`, `--wind 1`, `--planes`, `--neurons`, `--layers`, `--param K=V,…`, `--rounds`); `--every N` her N turda deneme uçuşunu, `--trace 1` sınav uçuşunun saniye saniye dökümünü yazar; tohumlar paralel eğitilir. `robot` (Robot Laboratuvarı) da benzer seçenekler alır (`--reward`, `--learning`, `--explore`, `--horizon`, `--fall-end 0|1`, `--imu 0|1`, `--joint-speed 0|1`, `--motors zayif|orta|guclu`, `--terrain 0|1`, `--push 0|1`, `--payload 0|1`, `--scanner 0|1`, `--robots`, `--neurons`, `--layers`, `--param`, `--rounds`, `--every`).

Ödül programları `../content/rewards/*.py`, görevler `../content/challenges/*.json`, pistler `../content/tracks/*.json`, drone parkurları `../content/courses/*.json`, uçak rotaları `../content/routes/*.json` altında. `ppo` komutunda `--param AD=değer` ödülün kaydırıcılarını değiştirir.

`hash` komutunun son satırı her makinede aynı olmalıdır (circuit_01, 64 ajan, 10.000 adım, tohum 1 için `ecca30428a29f3db`). Robot için `fizik` (`527d1f3642d6e7c1`), uçak için `ucak` (`6a6e86b4e14d6cf9`) komutlarının özetleri de öyle.
