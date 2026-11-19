//! Drone kapı yarışı: N drone aynı parkurda, birbirini görmeden uçar.
//!
//! Gözlem (18): sıradaki ve ondan sonraki kapının gövde eksenindeki konumu, sıradaki kapının
//! yönü, gövde eksenindeki hız, gövde eksenindeki "yukarı" yönü, açısal hız.
//! Eylem (4, [-1, 1]): toplam itki ve üç eksende dönüş hızı (CTBR).
//! Parkurlar `content/courses/*.json` dosyalarından yüklenir.

use nnsim_core::{math, BatchEnv, EnvSpec, FieldTable, RenderFrame, StateHasher};
use nnsim_physics::drone::{step_drone, DroneParams, DroneState, Quat, V3};
use serde::Deserialize;
use std::path::Path;
use std::sync::Arc;

pub const COURSE_FORMAT: &str = "nnsim.course/0.1";

#[derive(Deserialize, Clone, Debug)]
pub struct GateDef {
    pub pos: [f32; 3],
    /// Kapıdan geçiş yönü (yatay düzlemde, derece)
    pub yaw_deg: f32,
}

#[derive(Deserialize, Clone, Debug)]
pub struct StartDef {
    pub pos: [f32; 3],
    pub yaw_deg: f32,
}

#[derive(Deserialize, Clone, Debug)]
pub struct CourseDef {
    pub format: String,
    pub name: String,
    pub gate_radius_m: f32,
    pub start: StartDef,
    pub gates: Vec<GateDef>,
}

pub struct Course {
    pub name: String,
    pub radius: f32,
    /// (merkez, geçiş yönü)
    pub gates: Vec<(V3, V3)>,
    pub start_pos: V3,
    pub start_yaw: f32,
}

impl Course {
    pub fn load(path: &Path) -> Result<Course, String> {
        let text =
            std::fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: CourseDef =
            serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        Course::from_def(&def)
    }

    pub fn from_def(def: &CourseDef) -> Result<Course, String> {
        if def.format != COURSE_FORMAT {
            return Err(format!("bilinmeyen parkur biçimi: {}", def.format));
        }
        if def.gates.len() < 2 {
            return Err("parkurda en az iki kapı olmalı".into());
        }
        let gates = def
            .gates
            .iter()
            .map(|g| {
                let a = g.yaw_deg.to_radians();
                (
                    V3::new(g.pos[0], g.pos[1], g.pos[2]),
                    V3::new(math::cos(a), math::sin(a), 0.0),
                )
            })
            .collect();
        Ok(Course {
            name: def.name.clone(),
            radius: def.gate_radius_m,
            gates,
            start_pos: V3::new(def.start.pos[0], def.start.pos[1], def.start.pos[2]),
            start_yaw: def.start.yaw_deg.to_radians(),
        })
    }
}

#[derive(Clone, Debug)]
pub struct DroneEnvConfig {
    /// Denetim adımı (s)
    pub dt: f32,
    /// Denetim adımı başına fizik alt adımı
    pub substeps: u32,
    pub episode_s: f32,
    /// Sıradaki kapıdan bu kadar uzaklaşan drone "kayboldu" sayılır (m)
    pub max_distance: f32,
    pub drone: DroneParams,
}

impl Default for DroneEnvConfig {
    fn default() -> Self {
        DroneEnvConfig {
            dt: 1.0 / 50.0,
            substeps: 2,
            episode_s: 30.0,
            max_distance: 40.0,
            drone: DroneParams::default(),
        }
    }
}

struct FieldIdx {
    gate_progress: usize,
    gate_passed: usize,
    gates_passed: usize,
    crashed: usize,
    speed: usize,
    height: usize,
    tilt: usize,
    angular_rate_sq: usize,
    lap_time: usize,
    time_alive: usize,
    dt: usize,
}

pub struct DroneEnv {
    spec: EnvSpec,
    cfg: DroneEnvConfig,
    course: Arc<Course>,
    n: usize,
    st: Vec<DroneState>,
    next_gate: Vec<usize>,
    gates_passed: Vec<u32>,
    prev_dist: Vec<f32>,
    prev_side: Vec<f32>,
    alive: Vec<bool>,
    ended_now: Vec<bool>,
    crashed: Vec<bool>,
    t: Vec<u32>,
    lap_time: Vec<f32>,
    episode_steps: u32,
    steps: u64,
    fields: FieldTable,
    f: FieldIdx,
}

impl DroneEnv {
    pub fn new(course: Arc<Course>, cfg: DroneEnvConfig, n: usize) -> Self {
        let mut fields = FieldTable::new(n);
        let f = FieldIdx {
            gate_progress: fields.define("gate_progress", 1),
            gate_passed: fields.define("gate_passed", 1),
            gates_passed: fields.define("gates_passed", 1),
            crashed: fields.define("crashed", 1),
            speed: fields.define("speed", 1),
            height: fields.define("height", 1),
            tilt: fields.define("tilt", 1),
            angular_rate_sq: fields.define("angular_rate_sq", 1),
            lap_time: fields.define("lap_time", 1),
            time_alive: fields.define("time_alive", 1),
            dt: fields.define("dt", 1),
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let mut env = DroneEnv {
            spec: EnvSpec {
                name: format!("drone/{}", course.name),
                obs_dim: 18,
                act_dim: 4,
                discrete_actions: 0,
                dt: cfg.dt,
            },
            cfg,
            course,
            n,
            st: vec![DroneState::default(); n],
            next_gate: vec![0; n],
            gates_passed: vec![0; n],
            prev_dist: vec![0.0; n],
            prev_side: vec![0.0; n],
            alive: vec![true; n],
            ended_now: vec![false; n],
            crashed: vec![false; n],
            t: vec![0; n],
            lap_time: vec![-1.0; n],
            episode_steps,
            steps: 0,
            fields,
            f,
        };
        let seeds = vec![0u64; n];
        env.reset(&seeds);
        env
    }

    pub fn course(&self) -> &Course {
        &self.course
    }

    pub fn drone(&self, i: usize) -> DroneState {
        self.st[i]
    }

    pub fn gates_passed(&self, i: usize) -> u32 {
        self.gates_passed[i]
    }

    pub fn next_gate(&self, i: usize) -> usize {
        self.next_gate[i]
    }

    /// Tüm kapıları sırayla geçmenin (bir tur) süresi
    pub fn lap_time(&self, i: usize) -> Option<f32> {
        (self.lap_time[i] >= 0.0).then_some(self.lap_time[i])
    }

    pub fn crashed(&self, i: usize) -> bool {
        self.crashed[i]
    }

    fn reset_agent(&mut self, i: usize) {
        self.st[i] = DroneState {
            pos: self.course.start_pos,
            vel: V3::ZERO,
            rot: Quat::from_yaw(self.course.start_yaw),
            omega: V3::ZERO,
        };
        self.next_gate[i] = 0;
        self.gates_passed[i] = 0;
        let (g, nrm) = self.course.gates[0];
        let d = self.st[i].pos.sub(g);
        self.prev_dist[i] = d.length();
        self.prev_side[i] = d.dot(nrm);
        self.alive[i] = true;
        self.ended_now[i] = false;
        self.crashed[i] = false;
        self.t[i] = 0;
        self.lap_time[i] = -1.0;
        for f in [self.f.gate_progress, self.f.gate_passed, self.f.crashed, self.f.angular_rate_sq] {
            self.fields.get_mut(f)[i] = 0.0;
        }
        self.write_fields(i);
    }

    fn write_fields(&mut self, i: usize) {
        let s = self.st[i];
        let up = s.rot.rotate(V3::new(0.0, 0.0, 1.0));
        self.fields.get_mut(self.f.gates_passed)[i] = self.gates_passed[i] as f32;
        self.fields.get_mut(self.f.speed)[i] = s.vel.length();
        self.fields.get_mut(self.f.height)[i] = s.pos.z;
        self.fields.get_mut(self.f.tilt)[i] = 1.0 - up.z;
        self.fields.get_mut(self.f.lap_time)[i] = self.lap_time[i];
        self.fields.get_mut(self.f.time_alive)[i] = self.t[i] as f32 * self.cfg.dt;
    }
}

impl BatchEnv for DroneEnv {
    fn spec(&self) -> &EnvSpec {
        &self.spec
    }

    fn num_agents(&self) -> usize {
        self.n
    }

    fn reset(&mut self, _seeds: &[u64]) {
        for i in 0..self.n {
            self.reset_agent(i);
        }
        self.steps = 0;
    }

    fn reset_agents(&mut self, mask: &[bool], _seeds: &[u64]) {
        for i in 0..self.n {
            if mask[i] {
                self.reset_agent(i);
            }
        }
    }

    fn step(&mut self, actions: &[f32]) {
        let sub_dt = self.cfg.dt / self.cfg.substeps as f32;
        let ng = self.course.gates.len();
        for i in 0..self.n {
            self.ended_now[i] = false;
            if !self.alive[i] {
                for f in [self.f.gate_progress, self.f.gate_passed, self.f.angular_rate_sq] {
                    self.fields.get_mut(f)[i] = 0.0;
                }
                continue;
            }
            let a = &actions[i * 4..(i + 1) * 4];
            for _ in 0..self.cfg.substeps {
                step_drone(&self.cfg.drone, sub_dt, &mut self.st[i], a);
            }
            self.t[i] += 1;
            let s = self.st[i];

            // Sıradaki kapıya yaklaşma ve geçiş
            let (g, nrm) = self.course.gates[self.next_gate[i]];
            let d = s.pos.sub(g);
            let side = d.dot(nrm);
            let dist = d.length();
            let progress = self.prev_dist[i] - dist;
            let lateral = d.sub(nrm.scale(side)).length();
            let passed = self.prev_side[i] < 0.0 && side >= 0.0 && lateral <= self.course.radius;
            if passed {
                self.gates_passed[i] += 1;
                self.next_gate[i] = (self.next_gate[i] + 1) % ng;
                if self.lap_time[i] < 0.0 && self.gates_passed[i] as usize >= ng {
                    self.lap_time[i] = self.t[i] as f32 * self.cfg.dt;
                }
                let (g2, n2) = self.course.gates[self.next_gate[i]];
                let d2 = s.pos.sub(g2);
                self.prev_dist[i] = d2.length();
                self.prev_side[i] = d2.dot(n2);
            } else {
                self.prev_dist[i] = dist;
                self.prev_side[i] = side;
            }

            let crashed = s.pos.z < 0.05 || self.prev_dist[i] > self.cfg.max_distance;
            if crashed || self.t[i] >= self.episode_steps {
                self.alive[i] = false;
                self.ended_now[i] = true;
                self.crashed[i] = crashed;
            }
            self.fields.get_mut(self.f.gate_progress)[i] = progress;
            self.fields.get_mut(self.f.gate_passed)[i] = if passed { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.crashed)[i] = if crashed { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.angular_rate_sq)[i] = s.omega.dot(s.omega);
            self.write_fields(i);
        }
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        let ng = self.course.gates.len();
        for i in 0..self.n {
            let s = self.st[i];
            let (g1, n1) = self.course.gates[self.next_gate[i]];
            let (g2, _) = self.course.gates[(self.next_gate[i] + 1) % ng];
            let r1 = s.rot.inverse_rotate(g1.sub(s.pos)).scale(0.1);
            let r2 = s.rot.inverse_rotate(g2.sub(s.pos)).scale(0.1);
            let nb = s.rot.inverse_rotate(n1);
            let vb = s.rot.inverse_rotate(s.vel).scale(0.1);
            let up = s.rot.inverse_rotate(V3::new(0.0, 0.0, 1.0));
            let w = s.omega.scale(0.2);
            let o = &mut out[i * 18..(i + 1) * 18];
            for (k, v) in [r1, r2, nb, vb, up, w].iter().enumerate() {
                o[k * 3] = v.x;
                o[k * 3 + 1] = v.y;
                o[k * 3 + 2] = v.z;
            }
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for i in 0..self.n {
            terminated[i] = self.ended_now[i] && self.crashed[i];
            truncated[i] = self.ended_now[i] && !self.crashed[i];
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
            let s = self.st[id as usize];
            out.ids.push(id);
            out.x.push(s.pos.x);
            out.y.push(s.pos.y);
            out.heading.push(s.rot.yaw());
            out.alive.push(self.alive[id as usize]);
        }
    }

    fn end_agents(&mut self, mask: &[bool]) {
        for i in 0..self.n {
            if mask[i] && self.alive[i] {
                self.alive[i] = false;
                self.ended_now[i] = true;
            }
        }
    }

    fn state_hash(&self) -> u64 {
        let mut h = StateHasher::new();
        h.write_u64(self.steps);
        for s in &self.st {
            for v in [s.pos, s.vel, s.omega] {
                h.write_f32(v.x);
                h.write_f32(v.y);
                h.write_f32(v.z);
            }
            h.write_f32(s.rot.w);
        }
        h.finish()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use nnsim_physics::drone::hover_action;

    fn course() -> Arc<Course> {
        let def = CourseDef {
            format: COURSE_FORMAT.into(),
            name: "test".into(),
            gate_radius_m: 1.2,
            start: StartDef {
                pos: [0.0, -5.0, 2.0],
                yaw_deg: 90.0,
            },
            gates: vec![
                GateDef {
                    pos: [0.0, 0.0, 2.0],
                    yaw_deg: 90.0,
                },
                GateDef {
                    pos: [0.0, 10.0, 2.0],
                    yaw_deg: 90.0,
                },
            ],
        };
        Arc::new(Course::from_def(&def).unwrap())
    }

    #[test]
    fn hovering_drone_survives_without_progress() {
        let mut env = DroneEnv::new(course(), DroneEnvConfig::default(), 1);
        let a = [hover_action(&DroneParams::default()), 0.0, 0.0, 0.0];
        for _ in 0..200 {
            env.step(&a);
        }
        assert!(env.alive()[0]);
        assert_eq!(env.gates_passed(0), 0);
    }

    #[test]
    fn flying_forward_passes_the_gate() {
        // Burnu biraz indirip o açıda tut: itki ileri iter, ilk kapıdan geçmeli
        let mut env = DroneEnv::new(course(), DroneEnvConfig::default(), 1);
        let hover = hover_action(&DroneParams::default());
        for k in 0..150 {
            let pitch = if k < 6 { 0.5 } else { 0.0 };
            env.step(&[hover + 0.05, 0.0, pitch, 0.0]);
            if env.gates_passed(0) > 0 {
                break;
            }
        }
        assert_eq!(env.gates_passed(0), 1, "konum {:?}", env.drone(0).pos);
        assert_eq!(env.next_gate(0), 1);
    }

    #[test]
    fn falling_drone_crashes() {
        let mut env = DroneEnv::new(course(), DroneEnvConfig::default(), 1);
        for _ in 0..200 {
            env.step(&[-1.0, 0.0, 0.0, 0.0]);
        }
        assert!(!env.alive()[0]);
        assert!(env.crashed(0));
    }
}
