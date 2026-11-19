"""Python referans PPO'sunu ters sarkaçta çalıştırır ve "çözme" adımını ölçer.

Çözme: son 20 denemenin ortalama getirisi ≥ 475 (CartPole-v1'in eşiği).
Kullanım: python compare_cartpole.py --seeds 5 --max-steps 500000 --json sonuc.json
"""
import argparse
import json
import time

import numpy as np

from cartpole import CartPoleVec
from ppo import PPO


def run(seed, max_steps, num_envs=4):
    envs = CartPoleVec(num_envs, seed)
    agent = PPO(obs_dim=4, n_actions=2, num_envs=num_envs, seed=seed, total_steps=max_steps)
    agent.start(envs)
    t0 = time.time()
    steps, solved_at = 0, None
    while steps < max_steps:
        agent.train_update(envs)
        steps += num_envs * agent.num_steps
        recent = envs.finished_returns[-20:]
        if solved_at is None and len(recent) == 20 and np.mean(recent) >= 475:
            solved_at = steps
            break
    recent = envs.finished_returns[-20:]
    return {"seed": seed, "solved_at": solved_at, "steps": steps,
            "recent_return": float(np.mean(recent)) if recent else 0.0,
            "time_s": time.time() - t0}


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--seeds", type=int, default=5)
    ap.add_argument("--max-steps", type=int, default=500_000)
    ap.add_argument("--json")
    args = ap.parse_args()
    rows = []
    for s in range(args.seeds):
        r = run(1000 + s, args.max_steps)
        rows.append(r)
        print(f"tohum {r['seed']}: çözme adımı {r['solved_at']}, son getiri {r['recent_return']:.1f}, {r['time_s']:.1f} sn",
              flush=True)
    solved = [r["solved_at"] for r in rows if r["solved_at"] is not None]
    print(f"özet: {len(solved)}/{len(rows)} tohum çözdü, medyan çözme adımı {np.median(solved) if solved else 'yok'}")
    if args.json:
        with open(args.json, "w") as f:
            json.dump({"impl": "python-numpy", "rows": rows}, f, indent=2)
