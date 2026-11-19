//! 3D alanlar için oturum: drone, dört bacaklı robot ve pervaneli uçak (PPO).
//!
//! `NnsimArena`, araba oturumuyla (`NnsimSession`) aynı adlı yöntemleri sunar (ödül kodu,
//! kaydırıcılar, terim değerleri, beyin, algoritma paneli); böylece kabuktaki Canlı Kod panelleri
//! iki oturumla da çalışır. Ek olarak her ajanın 3D gövde pozlarını (`poses`), parkur
//! geometrisini (`course_json`) ve her güncellemeden sonraki ortalama eylemli denemenin yolunu
//! (hayalet) verir. Konumlar ve dördeyler Godot eksenindedir (y yukarı).

use crate::{argmax, gs, pf32, pi32};
use godot::prelude::*;
use nnsim_algos::{Ppo, PpoConfig};
use nnsim_core::{BatchEnv, EnvSpec, FieldTable, RenderFrame, RewardFn};
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::{Course, DroneEnv, DroneEnvConfig, PlaneEnv, PlaneEnvConfig, QuadrupedConfig, QuadrupedEnv, Route};
use serde_json::json;
use std::path::PathBuf;
use std::sync::Arc;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Domain {
    Drone,
    Robot,
    Plane,
}

impl Domain {
    fn id(self) -> &'static str {
        match self {
            Domain::Drone => "drone",
            Domain::Robot => "robot",
            Domain::Plane => "plane",
        }
    }
}

/// Üç ortamı tek bir `BatchEnv` arkasında toplar (PPO genel bir ortam bekler).
enum ArenaEnv {
    Drone(DroneEnv),
    Robot(QuadrupedEnv),
    Plane(PlaneEnv),
}

macro_rules! each {
    ($self:expr, $e:ident => $body:expr) => {
        match $self {
            ArenaEnv::Drone($e) => $body,
            ArenaEnv::Robot($e) => $body,
            ArenaEnv::Plane($e) => $body,
        }
    };
}

impl BatchEnv for ArenaEnv {
    fn spec(&self) -> &EnvSpec {
        each!(self, e => e.spec())
    }
    fn num_agents(&self) -> usize {
        each!(self, e => e.num_agents())
    }
    fn reset(&mut self, seeds: &[u64]) {
        each!(self, e => e.reset(seeds))
    }
    fn reset_agents(&mut self, mask: &[bool], seeds: &[u64]) {
        each!(self, e => e.reset_agents(mask, seeds))
    }
    fn step(&mut self, actions: &[f32]) {
        each!(self, e => e.step(actions))
    }
    fn fields(&self) -> &FieldTable {
        each!(self, e => e.fields())
    }
    fn observations(&self, out: &mut [f32]) {
        each!(self, e => e.observations(out))
    }
    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        each!(self, e => e.terminations(terminated, truncated))
    }
    fn alive(&self) -> &[bool] {
        each!(self, e => e.alive())
    }
    fn render_state(&self, ids: &[u32], out: &mut RenderFrame) {
        each!(self, e => e.render_state(ids, out))
    }
    fn end_agents(&mut self, mask: &[bool]) {
        each!(self, e => e.end_agents(mask))
    }
    fn state_hash(&self) -> u64 {
        each!(self, e => e.state_hash())
    }
}

/// Bizim dünya eksenimizden (z yukarı) Godot'ya (y yukarı): (x, y, z) → (x, z, −y)
fn to_godot(x: f32, y: f32, z: f32) -> [f32; 3] {
    [x, z, -y]
}

/// Dördeyin (w, x, y, z) Godot eksenindeki karşılığı: dönüş ekseni aynı biçimde döner.
fn quat_to_godot(w: f32, x: f32, y: f32, z: f32) -> [f32; 4] {
    [x, z, -y, w]
}

/// Ortalama eylemli değerlendirme denemesinin sonucu
struct EvalRecord {
    update: u32,
    /// Denemede toplanan ödül
    reward: f32,
    /// Ödül hacklendiyse açıklaması (uçakta: taksi ya da pistte bekleme)
    exploit: Option<String>,
    /// Alanın ana ölçüsü: geçilen kapı, yürünen metre, varılan rota noktası
    score: f32,
    success: bool,
    summary: String,
    /// Yol (Godot ekseninde), seyreltilmiş
    path: Vec<[f32; 3]>,
}

struct Run {
    ppo: Ppo,
    env: ArenaEnv,
    reward: ProgramReward,
    /// Ajan başına bu denemedeki terim toplamları
    terms: Vec<f32>,
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct NnsimArena {
    base: Base<RefCounted>,
    content: PathBuf,
    domain: Domain,
    course: Option<Arc<Course>>,
    route: Option<Arc<Route>>,
    program: Option<Arc<RewardProgram>>,
    params: Vec<f32>,
    run: Option<Run>,
    pop: usize,
    evals: Vec<EvalRecord>,
    last_error: String,
}

#[godot_api]
impl IRefCounted for NnsimArena {
    fn init(base: Base<RefCounted>) -> Self {
        NnsimArena {
            base,
            content: PathBuf::from("."),
            domain: Domain::Drone,
            course: None,
            route: None,
            program: None,
            params: Vec::new(),
            run: None,
            pop: 64,
            evals: Vec::new(),
            last_error: String::new(),
        }
    }
}

impl NnsimArena {
    /// Eğitim ortamı. Uçakta müfredat açık: bölümlerin yarısı havada başlar.
    fn make_env(&self, n: usize, training: bool) -> Option<ArenaEnv> {
        Some(match self.domain {
            Domain::Drone => ArenaEnv::Drone(DroneEnv::new(self.course.clone()?, DroneEnvConfig::default(), n)),
            Domain::Robot => ArenaEnv::Robot(QuadrupedEnv::new(QuadrupedConfig::default(), n)),
            Domain::Plane => ArenaEnv::Plane(PlaneEnv::new(
                self.route.clone()?,
                PlaneEnvConfig {
                    airborne_start: if training { 0.5 } else { 0.0 },
                    ..PlaneEnvConfig::default()
                },
                n,
            )),
        })
    }

    fn make_reward(&self) -> Option<ProgramReward> {
        let prog = self.program.as_ref()?;
        let mut r = ProgramReward::new(prog.clone());
        r.set_param_values(&self.params);
        Some(r)
    }

    /// Bir ajanın gövde pozları (Godot ekseninde): [x, y, z, qx, qy, qz, qw] × gövde
    fn agent_pose(env: &ArenaEnv, i: usize) -> Vec<f32> {
        match env {
            ArenaEnv::Drone(e) => {
                let s = e.drone(i);
                let p = to_godot(s.pos.x, s.pos.y, s.pos.z);
                let q = quat_to_godot(s.rot.w, s.rot.x, s.rot.y, s.rot.z);
                vec![p[0], p[1], p[2], q[0], q[1], q[2], q[3]]
            }
            ArenaEnv::Plane(e) => {
                let s = e.plane(i);
                let p = to_godot(s.pos.x, s.pos.y, s.pos.z);
                let q = quat_to_godot(s.rot.w, s.rot.x, s.rot.y, s.rot.z);
                vec![p[0], p[1], p[2], q[0], q[1], q[2], q[3]]
            }
            // Rapier dünyası zaten y yukarı
            ArenaEnv::Robot(e) => e.pose(i),
        }
    }

    /// Ajanın gövde merkezi (Godot ekseninde)
    fn agent_center(env: &ArenaEnv, i: usize) -> [f32; 3] {
        let p = Self::agent_pose(env, i);
        [p[0], p[1], p[2]]
    }

    /// Ortalama eylemle bir değerlendirme denemesi
    fn evaluate(&self) -> Option<EvalRecord> {
        let run = self.run.as_ref()?;
        let mut env = self.make_env(1, false)?;
        let mut reward = self.make_reward()?;
        let mut rew = [0.0f32];
        let mut total = 0.0f32;
        let od = env.spec().obs_dim;
        let ad = env.spec().act_dim;
        let mut obs = vec![0.0; od];
        let mut act = vec![0.0; ad];
        let mut path = vec![Self::agent_center(&env, 0)];
        let mut k = 0u32;
        let mut third: Option<f32> = None;
        while env.alive()[0] {
            env.observations(&mut obs);
            run.ppo.act_mean(&obs, &mut act);
            env.step(&act);
            reward.compute(env.fields(), &mut rew);
            if let Some(ends) = reward.end_requests() {
                if ends[0] {
                    env.end_agents(ends);
                }
            }
            total += rew[0];
            k += 1;
            if k % 4 == 0 {
                path.push(Self::agent_center(&env, 0));
            }
            if let ArenaEnv::Plane(e) = &env {
                if third.is_none() && e.waypoints_reached(0) >= 3 {
                    third = Some(k as f32 * e.spec().dt);
                }
            }
        }
        path.push(Self::agent_center(&env, 0));
        let update = run.ppo.stats.updates;
        let mut exploit = None;
        if let ArenaEnv::Plane(e) = &env {
            if e.liftoff_time(0).is_none() {
                if total > 2.0 {
                    exploit = Some(format!(
                        "Uçak hiç kalkmadan {:.1} puan topladı: uçmak yerine pistte rota noktasına doğru taksi yapıyor",
                        total
                    ).replace('.', ","));
                } else if update >= 30 && total.abs() < 0.5 {
                    exploit = Some("Uçak pistte bekliyor: hiç kalkmamak kaza riskinden daha güvenli görünüyor (kaza cezası büyük olabilir)".to_string());
                }
            }
        }
        let (score, success, summary) = match &env {
            ArenaEnv::Drone(e) => {
                let gates = e.gates_passed(0);
                let lap = e.lap_time(0);
                let mut s = format!("{gates} kapı");
                if let Some(t) = lap {
                    s += &format!(", tam tur {:.1} sn", t).replace('.', ",");
                }
                if e.crashed(0) {
                    s += ", kaza";
                }
                (gates as f32, lap.is_some(), s)
            }
            ArenaEnv::Robot(e) => {
                let m = e.progress(0);
                let alive_s = e.steps_alive(0) as f32 * e.spec().dt;
                let s = if e.fallen(0) {
                    format!("{:.1} m, {:.1} sn'de düştü", m, alive_s)
                } else {
                    format!("{:.1} m, düşmeden", m)
                };
                (m, !e.fallen(0) && m >= 10.0, s.replace('.', ","))
            }
            ArenaEnv::Plane(e) => {
                let n = e.waypoints_reached(0);
                let mut s = match e.liftoff_time(0) {
                    Some(t) => format!("kalkış {:.1} sn, {n} rota noktası", t),
                    None => "kalkış yok".to_string(),
                };
                if let Some(t) = third {
                    s += &format!(" (3. nokta {:.1} sn)", t);
                }
                if let Some(r) = e.crash_reason(0) {
                    s += &format!(", kaza: {}", crash_label(r));
                }
                (n as f32, n >= 3, s.replace('.', ","))
            }
        };
        Some(EvalRecord {
            update,
            reward: total,
            exploit,
            score,
            success,
            summary,
            path,
        })
    }

    /// PPO'da bir ortam adımı; güncelleme olduysa `true`.
    fn ppo_step(&mut self) -> bool {
        let Some(run) = self.run.as_mut() else { return false };
        let full = run.ppo.collect_step(&mut run.env, &mut run.reward);
        let nt = run.reward.terms().len();
        let tv = run.reward.term_values();
        let n = run.env.num_agents();
        let dones = run.ppo.last_dones();
        for i in 0..n {
            for k in 0..nt {
                run.terms[i * nt + k] += tv[i * nt + k];
            }
            if dones[i] > 0.5 {
                run.terms[i * nt..(i + 1) * nt].fill(0.0);
            }
        }
        if full {
            run.ppo.compute_advantages();
            run.ppo.update();
            if let Some(rec) = self.evaluate() {
                self.evals.push(rec);
            }
        }
        full
    }

    fn brain_obs(&self, agent: usize) -> Option<Vec<f32>> {
        let run = self.run.as_ref()?;
        let od = run.env.spec().obs_dim;
        let n = run.env.num_agents();
        let i = agent.min(n.saturating_sub(1));
        let mut obs = vec![0.0; n * od];
        run.env.observations(&mut obs);
        Some(obs[i * od..(i + 1) * od].to_vec())
    }
}

fn crash_label(r: &str) -> &'static str {
    match r {
        "nose" => "burun yere vurdu",
        "wing_tip" => "kanat ucu yere değdi",
        "hard_landing" => "sert iniş",
        "lost" => "rotadan çok uzaklaştı",
        _ => "kaza",
    }
}

#[godot_api]
impl NnsimArena {
    #[func]
    fn set_content_dir(&mut self, path: GString) {
        self.content = PathBuf::from(path.to_string());
    }

    #[func]
    fn last_error(&self) -> GString {
        gs(&self.last_error)
    }

    #[func]
    fn engine(&self) -> GString {
        gs("ppo")
    }

    #[func]
    fn domain(&self) -> GString {
        gs(self.domain.id())
    }

    /// "drone", "robot" ya da "plane"; parkur ya da rota yüklenir, eğitim sıfırlanır.
    #[func]
    fn load_domain(&mut self, name: GString) -> bool {
        self.run = None;
        self.evals.clear();
        self.program = None;
        let res = match name.to_string().as_str() {
            "drone" => {
                self.domain = Domain::Drone;
                Course::load(&self.content.join("courses").join("halka_01.json")).map(|c| {
                    self.course = Some(Arc::new(c));
                })
            }
            "robot" => {
                self.domain = Domain::Robot;
                Ok(())
            }
            "plane" => {
                self.domain = Domain::Plane;
                Route::load(&self.content.join("routes").join("rota_01.json")).map(|r| {
                    self.route = Some(Arc::new(r));
                })
            }
            other => Err(format!("bilinmeyen alan: {other}")),
        };
        match res {
            Ok(()) => true,
            Err(e) => {
                self.last_error = e;
                false
            }
        }
    }

    #[func]
    fn read_reward_file(&self, file: GString) -> GString {
        let path = self.content.join("rewards").join(file.to_string());
        gs(&std::fs::read_to_string(path).unwrap_or_default())
    }

    /// Ödül kodunu derler. Dönüş JSON: `{ok, params, terms}` ya da `{ok:false, line, col, message}`.
    #[func]
    fn set_reward_source(&mut self, source: GString) -> GString {
        let Some(probe) = self.make_env(1, false) else {
            return gs(&json!({"ok": false, "line": 1, "col": 1, "message": "önce bir alan yükleyin"}).to_string());
        };
        match RewardProgram::compile(&source.to_string(), probe.fields()) {
            Ok(p) => {
                self.params = p.params.iter().map(|x| x.default).collect();
                let params: Vec<_> = p
                    .params
                    .iter()
                    .map(|x| json!({"name": x.name, "label": x.label, "value": x.default, "min": x.min, "max": x.max, "line": x.line}))
                    .collect();
                let terms: Vec<_> = p.terms.iter().map(|t| json!({"label": t.label, "line": t.line})).collect();
                let nt = p.terms.len();
                self.program = Some(Arc::new(p));
                if let Some(r) = self.make_reward() {
                    if let Some(run) = self.run.as_mut() {
                        run.reward = r;
                        run.terms = vec![0.0; run.env.num_agents() * nt];
                    }
                }
                gs(&json!({"ok": true, "params": params, "terms": terms}).to_string())
            }
            Err(e) => gs(&json!({"ok": false, "line": e.line, "col": e.col, "message": e.message}).to_string()),
        }
    }

    #[func]
    fn set_param(&mut self, name: GString, value: f64) {
        let Some(prog) = self.program.as_ref() else { return };
        if let Some(i) = prog.param_index(&name.to_string()) {
            let p = &prog.params[i];
            self.params[i] = (value as f32).clamp(p.min, p.max);
            let values = self.params.clone();
            if let Some(run) = self.run.as_mut() {
                run.reward.set_param_values(&values);
            }
        }
    }

    /// Eğitimi baştan başlatır: `pop` paralel ajan (en çok 64), aynı politikayı paylaşır.
    #[func]
    fn reset_training(&mut self, pop: i64, seed: i64) -> bool {
        self.evals.clear();
        self.run = None;
        self.pop = pop.clamp(2, 64) as usize;
        let Some(mut env) = self.make_env(self.pop, true) else { return false };
        let Some(reward) = self.make_reward() else { return false };
        let nt = reward.terms().len();
        let mut cfg = PpoConfig {
            seed: seed as u64,
            ..PpoConfig::continuous_defaults()
        };
        // Öğrenme oranı takvimi ve başlangıç gürültüsü ölçüm aracıyla aynı: aynı tohum kabukta da
        // aynı sonucu verir.
        match self.domain {
            Domain::Drone => cfg.total_steps = 5_000_000,
            Domain::Robot => cfg.total_steps = 30_000_000,
            Domain::Plane => {
                cfg.total_steps = 30_000_000;
                cfg.init_log_std = -0.7;
            }
        }
        let mut ppo = Ppo::new(cfg, env.spec(), self.pop);
        ppo.start(&mut env);
        self.run = Some(Run {
            ppo,
            env,
            reward,
            terms: vec![0.0; self.pop * nt],
        });
        true
    }

    #[func]
    fn has_training(&self) -> bool {
        self.run.is_some()
    }

    /// İzle kipi: `n` ortam adımı. Dönüş: biten güncelleme sayısı.
    #[func]
    fn step(&mut self, n: i64) -> i64 {
        let mut done = 0;
        for _ in 0..n.max(0) {
            if self.run.is_none() {
                break;
            }
            if self.ppo_step() {
                done += 1;
            }
        }
        done
    }

    /// Hızlı kip: bir PPO güncellemesi.
    #[func]
    fn fast_generation(&mut self) {
        while self.run.is_some() && !self.ppo_step() {}
    }

    #[func]
    fn generation(&self) -> i64 {
        self.evals.len() as i64
    }

    #[func]
    fn episode_step(&self) -> i64 {
        self.run
            .as_ref()
            .map_or(0, |r| (r.ppo.rollout_progress() * r.ppo.cfg.num_steps as f32).round() as i64)
    }

    #[func]
    fn alive_count(&self) -> i64 {
        self.run
            .as_ref()
            .map_or(0, |r| r.env.alive().iter().filter(|&&a| a).count() as i64)
    }

    /// Öne çıkan ajan: drone'da en çok kapı geçen, robotta en çok ilerleyen, uçakta en çok
    /// rota noktasına varan (eşitlikte sıradaki noktaya en yakın)
    #[func]
    fn leader(&self) -> i64 {
        let Some(run) = self.run.as_ref() else { return 0 };
        let n = run.env.num_agents();
        let score: Vec<f32> = match &run.env {
            ArenaEnv::Drone(e) => (0..n)
                .map(|i| {
                    let s = e.drone(i);
                    let (g, _) = e.course().gates[e.next_gate(i)];
                    let d = s.pos.sub(g).length();
                    e.gates_passed(i) as f32 * 1000.0 - d + if e.alive()[i] { 0.0 } else { -1e6 }
                })
                .collect(),
            ArenaEnv::Robot(e) => (0..n).map(|i| if e.alive()[i] { e.progress(i) } else { e.progress(i) - 100.0 }).collect(),
            ArenaEnv::Plane(e) => {
                let wd = e.fields().index("waypoint_distance").unwrap();
                let d = e.fields().get(wd);
                (0..n)
                    .map(|i| e.waypoints_reached(i) as f32 * 1e4 - d[i] + if e.alive()[i] { 0.0 } else { -1e6 })
                    .collect()
            }
        };
        argmax(&score) as i64
    }

    /// Ajan başına gövde sayısı (drone ve uçak 1, robot 9: gövde + 4 × (uyluk, baldır))
    #[func]
    fn bodies_per_agent(&self) -> i64 {
        match self.domain {
            Domain::Robot => 9,
            _ => 1,
        }
    }

    /// Tüm ajanların gövde pozları: [x, y, z, qx, qy, qz, qw, hayatta] × gövde × ajan (Godot ekseni)
    #[func]
    fn poses(&self) -> PackedFloat32Array {
        let Some(run) = self.run.as_ref() else { return PackedFloat32Array::new() };
        let n = run.env.num_agents();
        let mut v = Vec::with_capacity(n * 8 * self.bodies_per_agent() as usize);
        for i in 0..n {
            let alive = if run.env.alive()[i] { 1.0 } else { 0.0 };
            for b in Self::agent_pose(&run.env, i).chunks(7) {
                v.extend_from_slice(b);
                v.push(alive);
            }
        }
        pf32(&v)
    }

    /// Parkur geometrisi (JSON, Godot ekseni): drone kapıları ya da uçağın pisti ve rota noktaları
    #[func]
    fn course_json(&self) -> GString {
        let doc = match self.domain {
            Domain::Drone => match self.course.as_ref() {
                Some(c) => json!({
                    "kind": "drone",
                    "radius": c.radius,
                    "start": to_godot(c.start_pos.x, c.start_pos.y, c.start_pos.z),
                    "gates": c.gates.iter().map(|(p, n)| json!({
                        "pos": to_godot(p.x, p.y, p.z),
                        "normal": to_godot(n.x, n.y, n.z),
                    })).collect::<Vec<_>>(),
                }),
                None => json!({}),
            },
            Domain::Plane => match self.route.as_ref() {
                Some(r) => {
                    let h = r.runway_heading;
                    json!({
                        "kind": "plane",
                        "radius": r.radius,
                        "runway_start": to_godot(r.runway_start.x, r.runway_start.y, 0.0),
                        "runway_dir": to_godot(h.cos(), h.sin(), 0.0),
                        "runway_length": r.runway_length,
                        "runway_width": r.runway_width,
                        "waypoints": r.waypoints.iter().map(|w| to_godot(w.x, w.y, w.z)).collect::<Vec<_>>(),
                    })
                }
                None => json!({}),
            },
            Domain::Robot => json!({"kind": "robot"}),
        };
        gs(&doc.to_string())
    }

    /// Bir ajanın bu denemedeki terim toplamları (Canlı Kod'daki satır içi değerler)
    #[func]
    fn term_values(&self, agent: i64) -> PackedFloat32Array {
        let Some(run) = self.run.as_ref() else { return PackedFloat32Array::new() };
        let nt = run.reward.terms().len();
        if nt == 0 {
            return PackedFloat32Array::new();
        }
        let n = run.terms.len() / nt;
        let i = (agent.max(0) as usize).min(n.saturating_sub(1));
        pf32(&run.terms[i * nt..(i + 1) * nt])
    }

    #[func]
    fn agent_reward(&self, agent: i64) -> f64 {
        let t = self.term_values(agent);
        let mut s = 0.0f64;
        for i in 0..t.len() {
            s += t.get(i).unwrap_or(0.0) as f64;
        }
        s
    }

    /// Durum özeti (JSON)
    #[func]
    fn stats_json(&self) -> GString {
        let last = self.evals.last().map(|e| {
            json!({"update": e.update, "score": e.score, "success": e.success, "summary": e.summary,
                   "reward": e.reward, "exploit": e.exploit})
        });
        let first_success = self.evals.iter().find(|e| e.success).map(|e| e.update);
        let best = self
            .evals
            .iter()
            .max_by(|a, b| a.score.partial_cmp(&b.score).unwrap_or(std::cmp::Ordering::Equal))
            .map(|e| json!({"update": e.update, "score": e.score, "summary": e.summary}));
        let ppo = self.run.as_ref().map(|r| {
            let s = &r.ppo.stats;
            json!({
                "updates": s.updates,
                "global_step": s.global_step,
                "policy_loss": s.policy_loss,
                "value_loss": s.value_loss,
                "entropy": s.entropy,
                "approx_kl": s.approx_kl,
                "clip_frac": s.clip_frac,
                "explained_var": if s.explained_var.is_finite() { s.explained_var } else { 0.0 },
                "learning_rate": s.learning_rate,
                "recent_return": s.recent_return,
                "rollout": r.ppo.rollout_progress(),
                "phase": r.ppo.phase.id(),
                "log_std": r.ppo.log_std,
            })
        });
        gs(&json!({
            "engine": "ppo",
            "domain": self.domain.id(),
            "generation": self.evals.len(),
            "step": self.episode_step(),
            "alive": self.alive_count(),
            "pop": self.pop,
            "last": last,
            "best": best,
            "first_success": first_success,
            "ppo": ppo,
        })
        .to_string())
    }

    #[func]
    fn ghost_count(&self) -> i64 {
        self.evals.len() as i64
    }

    #[func]
    fn ghost_gen(&self, i: i64) -> i64 {
        self.evals.get(i.max(0) as usize).map_or(-1, |g| g.update as i64)
    }

    /// Bir güncellemeden sonraki ortalama eylemli denemenin yolu (Godot ekseni)
    #[func]
    fn ghost(&self, i: i64) -> PackedVector3Array {
        let mut a = PackedVector3Array::new();
        if let Some(g) = self.evals.get(i.max(0) as usize) {
            for p in &g.path {
                a.push(Vector3::new(p[0], p[1], p[2]));
            }
        }
        a
    }

    #[func]
    fn brain_text(&self) -> GString {
        self.run.as_ref().map_or_else(GString::new, |r| {
            gs(&format!(
                "# Tüm ajanlar aynı politikayı paylaşır\n{}\n\n{}\n\nlog_std = {:?}",
                r.ppo.actor.describe_named("actor"),
                r.ppo.critic.describe_named("critic"),
                r.ppo.log_std.iter().map(|x| (x * 100.0).round() / 100.0).collect::<Vec<_>>()
            ))
        })
    }

    #[func]
    fn brain_layers(&self) -> PackedInt32Array {
        self.run.as_ref().map_or_else(PackedInt32Array::new, |r| {
            pi32(&r.ppo.actor.sizes().iter().map(|&s| s as i32).collect::<Vec<_>>())
        })
    }

    #[func]
    fn brain_activations(&self, agent: i64) -> PackedFloat32Array {
        let (Some(run), Some(obs)) = (self.run.as_ref(), self.brain_obs(agent.max(0) as usize)) else {
            return PackedFloat32Array::new();
        };
        pf32(&run.ppo.actor.forward_trace(&run.ppo.actor_params, &obs).concat())
    }

    /// En güçlü `k` bağlantı: [katman, kaynak, hedef, ağırlık] × k
    #[func]
    fn brain_top_weights(&self, _agent: i64, k: i64) -> PackedFloat32Array {
        let Some(run) = self.run.as_ref() else { return PackedFloat32Array::new() };
        let (mlp, params) = (&run.ppo.actor, &run.ppo.actor_params);
        let mut all: Vec<(f32, usize, usize, usize)> = Vec::new();
        let mut off = 0;
        for (l, w) in mlp.sizes().windows(2).enumerate() {
            let (fi, fo) = (w[0], w[1]);
            for j in 0..fo {
                for i in 0..fi {
                    all.push((params[off + j * fi + i], l, i, j));
                }
            }
            off += fi * fo + fo;
        }
        all.sort_by(|a, b| b.0.abs().partial_cmp(&a.0.abs()).unwrap_or(std::cmp::Ordering::Equal));
        let mut v = Vec::new();
        for &(w, l, i, j) in all.iter().take(k.max(0) as usize) {
            v.extend_from_slice(&[l as f32, i as f32, j as f32, w]);
        }
        pf32(&v)
    }

    /// Beyin panelindeki giriş ve çıkış adları (JSON: `{inputs, outputs}`)
    #[func]
    fn brain_labels(&self) -> GString {
        let xyz = |p: &str| vec![format!("{p} x"), format!("{p} y"), format!("{p} z")];
        let (inputs, outputs): (Vec<String>, Vec<&str>) = match self.domain {
            Domain::Drone => (
                [xyz("kapı 1"), xyz("kapı 2"), xyz("kapı yönü"), xyz("hız"), xyz("yukarı"), xyz("dönüş")].concat(),
                vec!["itki", "yatış hızı", "yunuslama hızı", "sapma hızı"],
            ),
            Domain::Plane => (
                [
                    xyz("nokta 1 yön"),
                    vec!["nokta 1 uzaklık".into()],
                    xyz("nokta 2 yön"),
                    vec!["nokta 2 uzaklık".into()],
                    xyz("hız"),
                    xyz("yukarı"),
                    xyz("dönüş"),
                    vec!["irtifa".into(), "motor".into(), "yerde".into()],
                ]
                .concat(),
                vec!["irtifa dümeni", "kanatçık", "istikamet dümeni", "gaz"],
            ),
            Domain::Robot => {
                let legs = ["ön sağ", "ön sol", "arka sağ", "arka sol"];
                let mut ins: Vec<String> = vec!["yükseklik".into()];
                ins.extend(xyz("yerçekimi"));
                ins.extend(xyz("hız"));
                ins.extend(xyz("dönüş"));
                for kind in ["açı", "hız"] {
                    for l in legs {
                        ins.push(format!("{l} kalça {kind}"));
                        ins.push(format!("{l} diz {kind}"));
                    }
                }
                (
                    ins,
                    vec![
                        "ön sağ kalça", "ön sağ diz", "ön sol kalça", "ön sol diz",
                        "arka sağ kalça", "arka sağ diz", "arka sol kalça", "arka sol diz",
                    ],
                )
            }
        };
        gs(&json!({"inputs": inputs, "outputs": outputs}).to_string())
    }

    #[func]
    fn algo_source(&self) -> GString {
        let path = self.content.join("..").join("python").join("ppo.py");
        gs(&std::fs::read_to_string(path).unwrap_or_default())
    }

    #[func]
    fn algo_phase(&self) -> GString {
        self.run.as_ref().map_or_else(GString::new, |r| gs(r.ppo.phase.id()))
    }
}
