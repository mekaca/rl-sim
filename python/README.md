# NN-SIM Python referansları

Canlı Kod'un algoritma panelinde görünen kodlar ve Rust çekirdeğini doğrulamak için kullanılan karşılaştırma betikleri.

| Dosya | İçerik |
|---|---|
| `ppo.py` | PPO; CleanRL'nin tek dosyalık uygulamasıyla aynı adımlar. `# @phase` satırları panelde vurgulanan aşamalardır |
| `ga.py` | Genetik algoritma; çekirdekteki GA ile aynı adımlar |
| `mlp.py` | Tam bağlantılı ağ, Adam ve gradyan kırpma (numpy) |
| `cartpole.py` | Ters sarkaç (CartPole-v1) ortamı, toplu ve kendiliğinden sıfırlanan |
| `compare_cartpole.py` | PPO'yu ters sarkaçta çalıştırıp çözme adımını ölçer |
| `quadruped_mujoco.py` | Dört bacaklı robotun MuJoCo karşılığı (Rust'taki Rapier modeliyle aynı ölçüler, motorlar ve gözlem); hız, determinizm, durma kayması, rastgele eylem kararlılığı ve açık döngü tırıs ölçümü |
| `quadruped_transfer.py` | Rapier'de eğitilen robot politikasını (`nnsim-bench ppo --env quadruped --save-policy …`) MuJoCo'da çalıştırır: motordan motora aktarım testi |

Kurulum ve çalıştırma (numpy ve mujoco proje içindeki `.venv` klasörüne kurulu):

```bash
python3 -m venv .venv && .venv/bin/pip install numpy mujoco
```

```bash
.venv/bin/python compare_cartpole.py --seeds 5
```

```bash
.venv/bin/python quadruped_mujoco.py --substeps 5
```

```bash
.venv/bin/python quadruped_transfer.py --rapier-json ../reports/olcum/m4_ppo_quadruped.json ../reports/olcum/m4_kopek_politika_1000.json
```
