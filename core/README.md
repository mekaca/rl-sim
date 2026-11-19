# NN-SIM çekirdeği (Rust)

Simülasyon, ödül, sinir ağı ve eğitim burada çalışır; görüntü ve arayüz Godot kabuğunda (`../shell`). Tasarım: [../docs/teknik-tasarim.md](../docs/teknik-tasarim.md).

## Paketler

| Paket | İçerik |
|---|---|
| `nnsim-core` | Toplu ortam arayüzü (`BatchEnv`), alan tablosu, ödül arayüzü, deterministik matematik, rastgele sayı üreteci, durum özeti |
| `nnsim-physics` | Fizik modülleri: araba v0, drone v0, pervaneli uçak v0; ortak 3B vektör ve dördey |
| `nnsim-envs` | Araba, ters sarkaç, drone, pervaneli uçak ve dört bacaklı robot (Rapier) ortamları; pist, parkur ve rota yükleyicileri (`../content/tracks`, `courses`, `routes`); yerleşik ödüller |
| `nnsim-nn` | Tam bağlantılı sinir ağı: ileri geçiş, geri yayılım, Adam |
| `nnsim-algos` | Genetik algoritma, PPO, paralel ve deterministik değerlendirme |
| `nnsim-dsl` | Ödül dili: Python'un katı alt kümesi, `param()` kaydırıcıları, terimler, toplu yorumlayıcı |
| `nnsim-bench` | Ölçüm aracı: eğitim süresi, hız, determinizm, nesil hayaletleri, istismar deneyleri, robot ve uçak fiziği, CPU–GPU karşılaştırması |
| `nnsim-gpu` | GPU denemesi (wgpu): tam bağlantılı ağın ileri ve geri geçişi ve Adam adımı |
| `nnsim-godot` | Godot kabuğu için eklenti (`NnsimSession`: araba; `NnsimArena`: drone, robot, uçak); bkz. [../shell/README.md](../shell/README.md) |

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
```

Ödül programları `../content/rewards/*.py`, görevler `../content/challenges/*.json`, pistler `../content/tracks/*.json`, drone parkurları `../content/courses/*.json`, uçak rotaları `../content/routes/*.json` altında. `ppo` komutunda `--param AD=değer` ödülün kaydırıcılarını değiştirir.

`hash` komutunun son satırı her makinede aynı olmalıdır (circuit_01, 64 ajan, 10.000 adım, tohum 1 için `ecca30428a29f3db`). Robot için `fizik` (`527d1f3642d6e7c1`), uçak için `ucak` (`6a6e86b4e14d6cf9`) komutlarının özetleri de öyle.
