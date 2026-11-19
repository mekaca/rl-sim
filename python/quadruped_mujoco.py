"""Dört bacaklı robotun MuJoCo karşılığı: Rapier ile karşılaştırma için.

core/nnsim-envs/src/quadruped_env.rs ile aynı ölçüler, kütle yoğunlukları, eklem sınırları, PD motorlar
(kp 40, kd 2, en çok 25 Nm), 50 Hz denetim ve denetim adımı başına 2 fizik alt adımı.

Eksenler: Rapier'de x ileri, y yukarı, z sağ; MuJoCo'da x ileri, y sol, z yukarı. Rapier vektörü
(x, y, z) MuJoCo'da (x, -z, y) olur; Rapier'de +z etrafındaki dönüş MuJoCo'da -y etrafındadır.
Bu yüzden eklem eksenleri "0 -1 0" ve açılar iki motorda aynı işaretlidir.

Ölçülenler (nnsim-bench fizik ile aynı):
  1. Hız: 64 robot x 1000 denetim adımı açık döngü tırısla, 1 ve tüm iş parçacıklarıyla (mujoco.rollout)
  2. Determinizm: 1 ve N iş parçacığında son durumlar bit bit aynı mı
  3. Hareketsiz durma: 20 sn varsayılan duruş, gövde yüksekliği ve yatay kayma
  4. Rastgele eylemler: düşme ve patlama (NaN ya da >20 m/sn) sayısı
  5. Açık döngü tırıs 10 sn: ilerleme

Kullanım: .venv/bin/python quadruped_mujoco.py [--agents 64] [--steps 1000] [--substeps 2] [--json YOL]
"""

import argparse
import hashlib
import json
import math
import os
import platform
import subprocess
import time

import mujoco
import numpy as np
from mujoco import rollout

TORSO_HALF = (0.25, 0.06, 0.12)  # Rapier ekseninde: ileri, yukarı, yan
LEG_X, LEG_Z = 0.2, 0.14
THIGH_HALF, THIGH_R = 0.09, 0.03
SHIN_HALF, SHIN_R = 0.09, 0.025
DT, SUBSTEPS = 1.0 / 50.0, 2
KP, KD, MAX_TORQUE = 40.0, 2.0, 25.0
HIP_DEFAULT, HIP_RANGE = -0.4, 0.8
KNEE_DEFAULT, KNEE_RANGE = 0.8, 0.8
FALL_HEIGHT, MIN_UPRIGHT = 0.2, 0.3
DEFAULTS = np.array([HIP_DEFAULT, KNEE_DEFAULT] * 4)
RANGES = np.array([HIP_RANGE, KNEE_RANGE] * 4)
FRICTION = "1 0.005 0.0001"


def start_height():
    return (
        TORSO_HALF[1]
        + 2 * THIGH_HALF * math.cos(HIP_DEFAULT)
        + 2 * SHIN_HALF * math.cos(HIP_DEFAULT + KNEE_DEFAULT)
        + SHIN_R
        + 0.005
    )


def mjcf():
    legs, acts = [], []
    # Rust ile aynı bacak sırası: (sx, sz) = (1,1), (1,-1), (-1,1), (-1,-1); Rapier z -> MuJoCo -y
    for i, (sx, sz) in enumerate([(1, 1), (1, -1), (-1, 1), (-1, -1)]):
        legs.append(f"""
      <body name="thigh{i}" pos="{sx * LEG_X} {-sz * LEG_Z} {-TORSO_HALF[1]}">
        <joint name="hip{i}" type="hinge" axis="0 -1 0" range="-1.2 1.2"/>
        <geom type="capsule" fromto="0 0 0 0 0 {-2 * THIGH_HALF}" size="{THIGH_R}" density="800"
              friction="{FRICTION}" contype="2" conaffinity="0"/>
        <body name="shin{i}" pos="0 0 {-2 * THIGH_HALF}">
          <joint name="knee{i}" type="hinge" axis="0 -1 0" range="-0.2 2.2"/>
          <geom type="capsule" fromto="0 0 0 0 0 {-2 * SHIN_HALF}" size="{SHIN_R}" density="700"
                friction="{FRICTION}" contype="2" conaffinity="0"/>
        </body>
      </body>""")
        for j in (f"hip{i}", f"knee{i}"):
            acts.append(
                f'<position joint="{j}" kp="{KP}" kv="{KD}" forcelimited="true" '
                f'forcerange="{-MAX_TORQUE} {MAX_TORQUE}"/>'
            )
    return f"""<mujoco model="nnsim_quadruped">
  <compiler angle="radian"/>
  <option timestep="{DT / SUBSTEPS}" integrator="implicitfast"/>
  <worldbody>
    <geom name="ground" type="plane" size="0 0 1" friction="{FRICTION}" contype="0" conaffinity="2"/>
    <body name="torso" pos="0 0 {start_height()}">
      <freejoint/>
      <geom type="box" size="{TORSO_HALF[0]} {TORSO_HALF[2]} {TORSO_HALF[1]}" density="350"
            contype="2" conaffinity="0"/>{"".join(legs)}
    </body>
  </worldbody>
  <actuator>
    {chr(10).join("    " + a for a in acts).strip()}
  </actuator>
</mujoco>"""


def make_model():
    model = mujoco.MjModel.from_xml_string(mjcf())
    return model


def reset(model, data):
    mujoco.mj_resetData(model, data)
    data.qpos[7:15] = DEFAULTS
    data.ctrl[:] = DEFAULTS
    mujoco.mj_forward(model, data)


def height_upright(data):
    return float(data.qpos[2]), float(data.xmat[1].reshape(3, 3)[2, 2])


def observe(data):
    """Rust'taki 26 boyutlu gözlemin aynısı (Rapier eksenlerinde)."""
    rot = data.xmat[1].reshape(3, 3)  # gövde -> dünya
    to_rapier = lambda v: np.array([v[0], v[2], -v[1]])
    g = rot.T @ np.array([0.0, 0.0, -1.0])
    v = rot.T @ data.qvel[0:3]  # serbest eklemde doğrusal hız dünya ekseninde
    w = data.qvel[3:6]  # açısal hız gövde ekseninde
    o = np.empty(26)
    o[0] = data.qpos[2]
    o[1:4] = to_rapier(g)
    o[4:7] = 0.3 * to_rapier(v)
    o[7:10] = 0.2 * to_rapier(w)
    o[10:18] = data.qpos[7:15] - DEFAULTS
    o[18:26] = 0.1 * data.qvel[6:14]
    return o


def trot_action(k):
    w = 2.0 * math.pi * 2.0
    t = k * DT
    a = np.empty(8)
    for leg in range(4):
        phase = 0.0 if leg in (0, 3) else math.pi
        a[leg * 2] = 0.5 * math.sin(w * t + phase)
        a[leg * 2 + 1] = 0.5 * math.cos(w * t + phase)
    return a


def machine_name():
    try:
        out = subprocess.run(
            ["sysctl", "-n", "machdep.cpu.brand_string"], capture_output=True, text=True
        )
        if out.stdout.strip():
            return out.stdout.strip()
    except OSError:
        pass
    return platform.processor() or platform.machine()


def tr(x, d):
    return f"{x:,.{d}f}".replace(",", " ").replace(".", ",").replace(" ", ".")


def main():
    global SUBSTEPS
    ap = argparse.ArgumentParser()
    ap.add_argument("--agents", type=int, default=64)
    ap.add_argument("--steps", type=int, default=1000)
    ap.add_argument("--substeps", type=int, default=SUBSTEPS, help="denetim adımı başına fizik adımı")
    ap.add_argument("--json")
    args = ap.parse_args()
    SUBSTEPS = args.substeps
    n, steps = args.agents, args.steps
    threads = os.cpu_count()
    model = make_model()
    data = mujoco.MjData(model)
    print(
        f"NN-SIM fizik — dört bacaklı robot (MuJoCo {mujoco.__version__}), {n} robot, "
        f"{steps} denetim adımı × {SUBSTEPS} fizik alt adımı, {machine_name()}"
    )
    mass = sum(model.body_mass)
    print(f"  model: {model.nbody - 1} gövde, {model.njnt} eklem, toplam kütle {tr(mass, 2)} kg")

    # 1) Hız ve determinizm (tırıs, açık döngü; düşen robot sıfırlanmaz)
    reset(model, data)
    spec = mujoco.mjtState.mjSTATE_FULLPHYSICS
    size = mujoco.mj_stateSize(model, spec)
    s0 = np.empty(size)
    mujoco.mj_getState(model, data, s0, spec)
    init = np.tile(s0, (n, 1))
    ctrl = np.empty((steps * SUBSTEPS, 8))
    for k in range(steps):
        ctrl[k * SUBSTEPS : (k + 1) * SUBSTEPS] = DEFAULTS + trot_action(k) * RANGES
    ctrl = np.tile(ctrl, (n, 1, 1))

    def run(nthread):
        datas = [mujoco.MjData(model) for _ in range(nthread)]
        with rollout.Rollout(nthread=nthread) as r:
            r.rollout(model, datas, init[:1], ctrl[:1, :10], nstep=10)  # ısınma
            t0 = time.perf_counter()
            state, _ = r.rollout(model, datas, init, ctrl, nstep=steps * SUBSTEPS)
            secs = time.perf_counter() - t0
        return secs, state[:, -1, :]

    t1, last1 = run(1)
    tn, lastn = run(threads)
    sps1, spsn = n * steps / t1, n * steps / tn
    h1 = hashlib.sha256(last1.tobytes()).hexdigest()[:16]
    hn = hashlib.sha256(lastn.tobytes()).hexdigest()[:16]
    print(
        f"  hız: 1 iş parçacığı {tr(sps1, 0)} denetim adımı/sn │ {threads} iş parçacığı "
        f"{tr(spsn, 0)} denetim adımı/sn ({tr(spsn * SUBSTEPS, 0)} fizik adımı/sn)"
    )
    print(f"  determinizm: 1 iş parçacığı {h1} │ {threads} iş parçacığı {hn} → {'aynı' if h1 == hn else 'FARKLI'}")

    # 2) Hareketsiz durma 20 sn
    reset(model, data)
    p0 = data.qpos[0:3].copy()
    still = int(20.0 / DT) - 1
    max_speed_last = 0.0
    for k in range(still):
        prev = data.qpos[0:3].copy()
        data.ctrl[:] = DEFAULTS
        for _ in range(SUBSTEPS):
            mujoco.mj_step(model, data)
        if k + 50 >= still:
            max_speed_last = max(max_speed_last, float(np.linalg.norm(data.qpos[0:3] - prev)) / DT)
    h, up = height_upright(data)
    drift = math.hypot(data.qpos[0] - p0[0], data.qpos[1] - p0[1])
    standing = h >= FALL_HEIGHT and up >= MIN_UPRIGHT
    print(
        f"  hareketsiz durma (20 sn): ayakta {'evet' if standing else 'hayır'} │ gövde yüksekliği "
        f"{tr(h, 3)} m │ yatay kayma {tr(drift * 1000, 2)} mm │ son 1 sn en büyük hız "
        f"{tr(max_speed_last * 1000, 2)} mm/sn"
    )

    # 3) Rastgele eylemlerle kararlılık
    rng = np.random.default_rng(7)
    datas = [mujoco.MjData(model) for _ in range(n)]
    for d in datas:
        reset(model, d)
    falls = explosions = 0
    for _ in range(steps):
        for d in datas:
            d.ctrl[:] = DEFAULTS + rng.uniform(-1, 1, 8) * RANGES
            for _ in range(SUBSTEPS):
                mujoco.mj_step(model, d)
            hh, uu = height_upright(d)
            bad = (
                not np.all(np.isfinite(d.qpos))
                or not np.all(np.isfinite(d.qvel))
                or abs(d.qvel[0]) > 20.0
            )
            if bad:
                explosions += 1
            if bad or hh < FALL_HEIGHT or uu < MIN_UPRIGHT:
                falls += 0 if bad else 1
                reset(model, d)
    print(f"  rastgele eylem ({n} robot × {steps} adım): düşme {falls} │ patlama (NaN ya da >20 m/sn) {explosions}")

    # 4) Açık döngü tırıs 10 sn
    reset(model, data)
    fell = False
    for k in range(500):
        data.ctrl[:] = DEFAULTS + trot_action(k) * RANGES
        for _ in range(SUBSTEPS):
            mujoco.mj_step(model, data)
        hh, uu = height_upright(data)
        if hh < FALL_HEIGHT or uu < MIN_UPRIGHT:
            fell = True
            break
    print(f"  açık döngü tırıs (10 sn): ilerleme {tr(float(data.qpos[0]), 2)} m │ düştü {'evet' if fell else 'hayır'}")

    if args.json:
        doc = {
            "scenario": "fizik_quadruped_mujoco",
            "mujoco": mujoco.__version__,
            "machine": machine_name(),
            "threads": threads,
            "agents": n,
            "steps": steps,
            "substeps": SUBSTEPS,
            "timestep_s": DT / SUBSTEPS,
            "total_mass_kg": float(mass),
            "control_steps_per_s_1t": sps1,
            "control_steps_per_s_nt": spsn,
            "hash_1t": h1,
            "hash_nt": hn,
            "still_height_m": h,
            "still_drift_mm": drift * 1000,
            "still_max_speed_last_mm_s": max_speed_last * 1000,
            "random_falls": falls,
            "random_explosions": explosions,
            "trot_progress_m": float(data.qpos[0]),
            "trot_fell": fell,
        }
        with open(args.json, "w") as f:
            json.dump(doc, f, ensure_ascii=False, indent=2)
        print(f"sonuçlar: {args.json}")


if __name__ == "__main__":
    main()
