"""Rapier'de eğitilen dört bacaklı robot politikasını MuJoCo'da çalıştırır (motordan motora aktarım).

`nnsim-bench ppo --env quadruped --save-policy YOL_{seed}.json` ile kaydedilen aktör ağını yükler;
quadruped_mujoco.py'deki aynı robotu ve aynı 26 boyutlu gözlemi kullanarak ortalama eylemle 20 sn
yürütür. Politika hiç MuJoCo görmedi: aynı beyin iki motorda benzer yol alıyorsa iki fizik bu robot
için benzer davranıyor demektir; çok farklıysa politika motorun kendine özgü bir davranışına
(ör. sürtünme ya da temas ayrıntısına) yaslanmıştır.

Kullanım: .venv/bin/python quadruped_transfer.py [--rapier-json m4_ppo_quadruped.json]
                                                  [--substeps 2,5,10] [--json YOL] POLİTİKA.json…
"""

import argparse
import json
import re

import mujoco
import numpy as np

import quadruped_mujoco as q


def load_policy(path):
    with open(path) as f:
        d = json.load(f)
    sizes = d["sizes"]
    p = np.array(d["params"], dtype=np.float32)
    layers, off = [], 0
    for n_in, n_out in zip(sizes[:-1], sizes[1:]):
        w = p[off : off + n_in * n_out].reshape(n_out, n_in)
        off += n_in * n_out
        b = p[off : off + n_out]
        off += n_out
        layers.append((w, b))
    assert off == len(p), "parametre sayısı katman boyutlarıyla uyuşmuyor"

    def act(obs):
        x = obs.astype(np.float32)
        for i, (w, b) in enumerate(layers):
            x = w @ x + b
            if i < len(layers) - 1:
                x = np.tanh(x)
        return x

    return act


def run(policy, substeps, seconds=20.0):
    q.SUBSTEPS = substeps
    model = q.make_model()
    data = mujoco.MjData(model)
    q.reset(model, data)
    steps = int(round(seconds / q.DT))
    check = int(round(10.0 / q.DT))
    at10, fell, heights = None, False, []
    k = 0
    for k in range(steps):
        a = np.clip(policy(q.observe(data)), -1.0, 1.0)
        data.ctrl[:] = q.DEFAULTS + a * q.RANGES
        for _ in range(substeps):
            mujoco.mj_step(model, data)
        h, up = q.height_upright(data)
        heights.append(h)
        if h < q.FALL_HEIGHT or up < q.MIN_UPRIGHT:
            fell = True
            break
        if k + 1 == check:
            at10 = float(data.qpos[0])
    return {
        "alive_s": (k + 1) * q.DT if fell else seconds,
        "progress_10s_m": at10,
        "progress_end_m": float(data.qpos[0]),
        "fell": fell,
        "mean_height_m": float(np.mean(heights)),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("policies", nargs="+")
    ap.add_argument("--rapier-json", help="nnsim-bench ppo --json çıktısı (Rapier sonuçlarını yan yana yazar)")
    ap.add_argument("--substeps", default="2,5,10")
    ap.add_argument("--json")
    args = ap.parse_args()
    substeps = [int(x) for x in args.substeps.split(",")]
    rapier = {}
    if args.rapier_json:
        with open(args.rapier_json) as f:
            for row in json.load(f)["rows"]:
                rapier[row["seed"]] = row
    print(f"Rapier'de eğitilen politikalar MuJoCo {mujoco.__version__} içinde (ortalama eylem, 20 sn)")
    rows = []
    for path in args.policies:
        m = re.search(r"(\d+)\.json$", path)
        seed = int(m.group(1)) if m else None
        policy = load_policy(path)
        r = rapier.get(seed)
        line = f"  tohum {seed}:"
        if r:
            line += (
                f" Rapier {q.tr(r['final_eval_progress_m'], 2)} m"
                f" ({'düştü' if r['final_eval_alive_s'] < 20 else 'ayakta'})"
            )
        row = {"seed": seed, "policy": path, "rapier": r and {
            "progress_end_m": r["final_eval_progress_m"],
            "alive_s": r["final_eval_alive_s"],
            "mean_height_m": r.get("final_eval_mean_height_m"),
        }, "mujoco": {}}
        for k in substeps:
            res = run(policy, k)
            row["mujoco"][f"dt_{q.DT / k:.4f}"] = res
            line += (
                f" │ MuJoCo dt {q.tr(q.DT / k * 1000, 0)} ms: {q.tr(res['progress_end_m'], 2)} m"
                f" ({'düştü ' + q.tr(res['alive_s'], 1) + ' sn' if res['fell'] else 'ayakta'})"
            )
        print(line)
        rows.append(row)
    if args.json:
        with open(args.json, "w") as f:
            json.dump({"scenario": "rapier_to_mujoco_transfer", "mujoco": mujoco.__version__, "rows": rows},
                      f, ensure_ascii=False, indent=2)
        print(f"sonuçlar: {args.json}")


if __name__ == "__main__":
    main()
