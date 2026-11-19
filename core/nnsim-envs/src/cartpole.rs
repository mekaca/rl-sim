//! Ters sarkaç (CartPole): Gymnasium'daki `CartPole-v1` ile aynı dinamik.
//!
//! Akademi'nin "gradyanla öğrenme" ünitesinin ortamı ve PPO'nun yayımlanmış sonuçlarla
//! karşılaştırıldığı referans görev. Gözlem: [x, ẋ, θ, θ̇]; ayrık eylem: 0 = sola it, 1 = sağa it.
//! Ödül programı her adım için +1 verir (bkz. `content/rewards/ayakta_tut.py`).

use nnsim_core::{math, BatchEnv, EnvSpec, FieldTable, RenderFrame, Rng, StateHasher};

const GRAVITY: f32 = 9.8;
const MASS_CART: f32 = 1.0;
const MASS_POLE: f32 = 0.1;
const TOTAL_MASS: f32 = MASS_CART + MASS_POLE;
const HALF_LENGTH: f32 = 0.5;
const POLE_MASS_LENGTH: f32 = MASS_POLE * HALF_LENGTH;
const FORCE: f32 = 10.0;
const TAU: f32 = 0.02;
const X_LIMIT: f32 = 2.4;
const THETA_LIMIT: f32 = 12.0 * 2.0 * math::PI / 360.0;
const MAX_STEPS: u32 = 500;

pub struct CartPoleEnv {
    spec: EnvSpec,
    n: usize,
    state: Vec<[f32; 4]>,
    t: Vec<u32>,
    alive: Vec<bool>,
    ended_now: Vec<bool>,
    truncated: Vec<bool>,
    steps: u64,
    fields: FieldTable,
    f_state: [usize; 4],
    f_time: usize,
}

impl CartPoleEnv {
    pub fn new(n: usize) -> Self {
        let mut fields = FieldTable::new(n);
        let f_state = [
            fields.define("x", 1),
            fields.define("x_velocity", 1),
            fields.define("theta", 1),
            fields.define("theta_velocity", 1),
        ];
        let f_time = fields.define("time_alive", 1);
        let f_dt = fields.define("dt", 1);
        fields.get_mut(f_dt).fill(TAU);
        let mut env = CartPoleEnv {
            spec: EnvSpec {
                name: "cartpole".into(),
                obs_dim: 4,
                act_dim: 1,
                discrete_actions: 2,
                dt: TAU,
            },
            n,
            state: vec![[0.0; 4]; n],
            t: vec![0; n],
            alive: vec![true; n],
            ended_now: vec![false; n],
            truncated: vec![false; n],
            steps: 0,
            fields,
            f_state,
            f_time,
        };
        let seeds: Vec<u64> = (0..n as u64).collect();
        env.reset(&seeds);
        env
    }

    fn reset_agent(&mut self, i: usize, seed: u64) {
        let mut rng = Rng::derive(seed, i as u64);
        for k in 0..4 {
            self.state[i][k] = rng.range(-0.05, 0.05);
        }
        self.t[i] = 0;
        self.alive[i] = true;
        self.ended_now[i] = false;
        self.truncated[i] = false;
        self.write_fields(i);
    }

    fn write_fields(&mut self, i: usize) {
        for k in 0..4 {
            self.fields.get_mut(self.f_state[k])[i] = self.state[i][k];
        }
        self.fields.get_mut(self.f_time)[i] = self.t[i] as f32 * TAU;
    }

    /// Ajanın bu denemede yaşadığı adım sayısı (Gymnasium'daki bölüm getirisine eşit)
    pub fn steps_alive(&self, i: usize) -> u32 {
        self.t[i]
    }

    pub fn state(&self, i: usize) -> [f32; 4] {
        self.state[i]
    }
}

impl BatchEnv for CartPoleEnv {
    fn spec(&self) -> &EnvSpec {
        &self.spec
    }

    fn num_agents(&self) -> usize {
        self.n
    }

    fn reset(&mut self, seeds: &[u64]) {
        for i in 0..self.n {
            self.reset_agent(i, seeds[i]);
        }
        self.steps = 0;
    }

    fn reset_agents(&mut self, mask: &[bool], seeds: &[u64]) {
        for i in 0..self.n {
            if mask[i] {
                self.reset_agent(i, seeds[i]);
            }
        }
    }

    fn step(&mut self, actions: &[f32]) {
        for i in 0..self.n {
            self.ended_now[i] = false;
            if !self.alive[i] {
                continue;
            }
            let force = if actions[i] >= 0.5 { FORCE } else { -FORCE };
            let [x, x_dot, theta, theta_dot] = self.state[i];
            let (sin, cos) = (math::sin(theta), math::cos(theta));
            let temp = (force + POLE_MASS_LENGTH * theta_dot * theta_dot * sin) / TOTAL_MASS;
            let theta_acc = (GRAVITY * sin - cos * temp)
                / (HALF_LENGTH * (4.0 / 3.0 - MASS_POLE * cos * cos / TOTAL_MASS));
            let x_acc = temp - POLE_MASS_LENGTH * theta_acc * cos / TOTAL_MASS;
            self.state[i] = [
                x + TAU * x_dot,
                x_dot + TAU * x_acc,
                theta + TAU * theta_dot,
                theta_dot + TAU * theta_acc,
            ];
            self.t[i] += 1;
            let s = self.state[i];
            let failed = s[0].abs() > X_LIMIT || s[2].abs() > THETA_LIMIT;
            if failed || self.t[i] >= MAX_STEPS {
                self.alive[i] = false;
                self.ended_now[i] = true;
                self.truncated[i] = !failed;
            }
            self.write_fields(i);
        }
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        for i in 0..self.n {
            out[i * 4..(i + 1) * 4].copy_from_slice(&self.state[i]);
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for i in 0..self.n {
            truncated[i] = self.ended_now[i] && self.truncated[i];
            terminated[i] = self.ended_now[i] && !self.truncated[i];
        }
    }

    fn alive(&self) -> &[bool] {
        &self.alive
    }

    fn render_state(&self, ids: &[u32], out: &mut RenderFrame) {
        out.ids.clear();
        out.x.clear();
        out.y.clear();
        out.heading.clear();
        out.alive.clear();
        for &id in ids {
            let s = self.state[id as usize];
            out.ids.push(id);
            out.x.push(s[0]);
            out.y.push(0.0);
            out.heading.push(s[2]);
            out.alive.push(self.alive[id as usize]);
        }
    }

    fn end_agents(&mut self, mask: &[bool]) {
        for i in 0..self.n {
            if mask[i] && self.alive[i] {
                self.alive[i] = false;
                self.ended_now[i] = true;
                self.truncated[i] = false;
            }
        }
    }

    fn state_hash(&self) -> u64 {
        let mut h = StateHasher::new();
        h.write_u64(self.steps);
        for i in 0..self.n {
            for v in self.state[i] {
                h.write_f32(v);
            }
            h.write_bool(self.alive[i]);
        }
        h.finish()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pole_falls_without_control() {
        let mut env = CartPoleEnv::new(1);
        let mut steps = 0;
        while env.alive()[0] && steps < 600 {
            env.step(&[1.0]); // hep sağa it
            steps += 1;
        }
        assert!(!env.alive()[0]);
        assert!(steps < 60, "çubuk {steps} adımda düştü");
    }

    #[test]
    fn simple_controller_balances() {
        // θ ve θ̇ işaretine göre it: klasik basit denetleyici uzun süre dengede tutar
        let mut env = CartPoleEnv::new(1);
        let mut obs = [0.0; 4];
        while env.alive()[0] {
            env.observations(&mut obs);
            let a = if obs[2] + 0.5 * obs[3] > 0.0 { 1.0 } else { 0.0 };
            env.step(&[a]);
        }
        // Yalnızca çubuğa bakan denetleyici, arabanın kaymasını düzeltmediği için sonunda sınırdan çıkar;
        // ama denetimsiz düşüşten (60 adımın altı) çok daha uzun dayanır.
        assert!(env.steps_alive(0) >= 100, "{} adım", env.steps_alive(0));
    }

    #[test]
    fn reset_agents_only_touches_masked() {
        let mut env = CartPoleEnv::new(2);
        for _ in 0..5 {
            env.step(&[1.0, 1.0]);
        }
        let before = env.state(1);
        env.reset_agents(&[true, false], &[9, 9]);
        assert_eq!(env.steps_alive(0), 0);
        assert_eq!(env.state(1), before);
    }
}
