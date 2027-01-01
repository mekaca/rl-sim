//! Robot Laboratuvarı'nın Godot sınıfı: `NnsimRobotLab`.
//!
//! Akış Uçuş ve Uçak Akademisi'ndekiyle aynı: seviye seç (`load_level`) → garaj (`set_setup_json`,
//! `cost_json`) → eğitim (`start_training`; izleme kipi `live_step`, Hızlı ileri `fast_forward` arka
//! plan iş parçacığında) → sınav (`exam_begin`, `solo_step` ile gerçek zamanlı yürüyüş,
//! `exam_report_json` ile yıldızlar). Öğrenme yöntemi PPO: bir "tur" bir güncellemedir (her robot 128
//! adım, 2,56 sn yürür). Yöntem adları `NnsimHangar` ve `NnsimAirfield` ile mümkün olduğunca aynı.
//!
//! Koordinatlar: robotun fiziği (Rapier) Godot ile aynı eksenleri kullanır: x ileri, y yukarı, z
//! robotun sağı; metre. Pozlar doğrudan Godot'ta kullanılır.
//! Robot pozu: 9 gövde (gövde, sonra her bacak için uyluk ve baldır: sağ ön, sol ön, sağ arka, sol
//! arka), her biri [x, y, z, qx, qy, qz, qw]: robot başına 63 sayı. Gövdelerin orijini merkezleridir.

use crate::{gs, pf32, pi32};
use godot::prelude::*;
use nnsim_academy::robot::{robot_end_label, WalkTrack, REPLAY_EVERY};
use nnsim_academy::{grade_robot, list_robot_levels, load_robot_reward, RobotExamReport, RobotLevel, RobotRound, RobotSetup, RobotTrainer, Walk};
use nnsim_core::BatchEnv;
use nnsim_envs::QuadrupedEnv;
use nnsim_nn::Mlp;
use serde_json::json;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;

/// Robot başına poz sayısı: 9 gövde × 7
const POSE: usize = 63;

struct FastForward {
    handle: JoinHandle<RobotTrainer>,
    done: Arc<AtomicU32>,
    total: u32,
    cancel: Arc<AtomicBool>,
    rounds: Arc<Mutex<Vec<RobotRound>>>,
    /// En yeni deneme yürüyüşünün yolu ve görüntü kaydı
    latest: Arc<Mutex<Option<(Vec<[f32; 3]>, Vec<f32>)>>>,
}

/// Tek robotlu yürüyüş: sınav (en iyi beyin) ya da deneme
struct Solo {
    env: QuadrupedEnv,
    track: Option<WalkTrack>,
    mlp: Mlp,
    params: Vec<f32>,
    obs: Vec<f32>,
    act: Vec<f32>,
    scratch: Vec<f32>,
    path: Vec<[f32; 3]>,
    k: u32,
    kind: &'static str,
    best_round: u32,
}

impl Solo {
    fn finished(&self) -> bool {
        !self.env.alive()[0]
    }

    fn step(&mut self) {
        if self.finished() {
            return;
        }
        if self.k % 5 == 0 {
            let p = self.env.pose(0);
            self.path.push([p[0], p[1], p[2]]);
        }
        if let Some(t) = self.track.as_mut() {
            t.before(&self.env);
        }
        self.env.observations(&mut self.obs);
        self.mlp.forward(&self.params, &self.obs, &mut self.scratch, &mut self.act);
        self.env.step(&self.act);
        if let Some(t) = self.track.as_mut() {
            t.after(&self.env);
        }
        self.k += 1;
        if self.finished() {
            let p = self.env.pose(0);
            self.path.push([p[0], p[1], p[2]]);
        }
    }
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct NnsimRobotLab {
    base: Base<RefCounted>,
    content: PathBuf,
    error: String,
    level: Option<Arc<RobotLevel>>,
    setup: Option<RobotSetup>,
    trainer: Option<RobotTrainer>,
    trained_setup: Option<RobotSetup>,
    ff: Option<FastForward>,
    solo: Option<Solo>,
    report: Option<RobotExamReport>,
    history: Vec<RobotRound>,
    last_path: Vec<[f32; 3]>,
    last_replay: Vec<f32>,
    /// Deneme yürüyüşünün tahtaları (birkaç dizilişte denenirse ilki, kayıttan oynatılan): [x,
    /// derinlik, yükseklik] × n
    practice_planks: Vec<f32>,
}

#[godot_api]
impl IRefCounted for NnsimRobotLab {
    fn init(base: Base<RefCounted>) -> Self {
        NnsimRobotLab {
            base,
            content: PathBuf::from("content"),
            error: String::new(),
            level: None,
            setup: None,
            trainer: None,
            trained_setup: None,
            ff: None,
            solo: None,
            report: None,
            history: Vec::new(),
            last_path: Vec::new(),
            last_replay: Vec::new(),
            practice_planks: Vec::new(),
        }
    }
}

/// Tahtalar düz dizi olarak: tahta başına [x (ön kenar), derinlik, yükseklik]
fn flat_planks(planks: &[nnsim_envs::quadruped_env::Plank]) -> Vec<f32> {
    planks.iter().flat_map(|p| [p.x, p.depth, p.height]).collect()
}

impl NnsimRobotLab {
    fn reset_training(&mut self) {
        if let Some(ff) = self.ff.take() {
            ff.cancel.store(true, Ordering::Relaxed);
            let _ = ff.handle.join();
        }
        self.trainer = None;
        self.solo = None;
        self.report = None;
        self.history.clear();
        self.last_path.clear();
        self.last_replay.clear();
    }

    /// Görünümdeki ortam: tek robotlu yürüyüş varsa o, yoksa eğitimin ortamı
    fn view_env(&self) -> Option<&QuadrupedEnv> {
        if let Some(s) = &self.solo {
            return Some(&s.env);
        }
        self.trainer.as_ref().map(|t| &t.env)
    }

    fn clamp_i(env: &QuadrupedEnv, i: i64) -> usize {
        (i.max(0) as usize).min(env.num_agents().saturating_sub(1))
    }

    /// Beyin ve `i`. robotun şu anki gözlemi
    fn brain_input(&self, i: usize) -> Option<(Mlp, Vec<f32>, Vec<f32>)> {
        if let Some(s) = &self.solo {
            let mut obs = vec![0.0; s.env.spec().obs_dim];
            s.env.observations(&mut obs);
            return Some((s.mlp.clone(), s.params.clone(), obs));
        }
        let t = self.trainer.as_ref()?;
        let od = t.env.spec().obs_dim;
        let n = t.env.num_agents();
        let i = i.min(n - 1);
        let mut obs = vec![0.0; n * od];
        t.env.observations(&mut obs);
        Some((t.ppo.actor.clone(), t.ppo.actor_params.clone(), obs[i * od..(i + 1) * od].to_vec()))
    }

    fn setup_from_json(&self, text: &str) -> Result<RobotSetup, String> {
        let lvl = self.level.as_ref().ok_or("seviye yüklenmedi")?;
        let s: RobotSetup = serde_json::from_str(text).map_err(|e| e.to_string())?;
        lvl.check_setup(&s)?;
        Ok(s)
    }
}

#[godot_api]
impl NnsimRobotLab {
    #[func]
    fn set_content_dir(&mut self, path: GString) {
        self.content = PathBuf::from(path.to_string());
    }

    #[func]
    fn last_error(&self) -> GString {
        gs(&self.error)
    }

    /// Bütün robot seviyelerinin tanımları (numara sırasıyla)
    #[func]
    fn levels_json(&mut self) -> GString {
        let mut out = Vec::new();
        for id in list_robot_levels(&self.content) {
            match RobotLevel::load(&self.content, &id) {
                Ok(l) => out.push(json!({"id": id, "def": l.def})),
                Err(e) => self.error = e,
            }
        }
        gs(&serde_json::Value::Array(out).to_string())
    }

    #[func]
    fn load_level(&mut self, id: GString) -> bool {
        self.reset_training();
        match RobotLevel::load(&self.content, &id.to_string()) {
            Ok(l) => {
                self.setup = Some(l.def.garage.clone());
                self.level = Some(Arc::new(l));
                true
            }
            Err(e) => {
                self.error = e;
                false
            }
        }
    }

    #[func]
    fn level_json(&self) -> GString {
        self.level.as_ref().map_or_else(|| gs("{}"), |l| gs(&serde_json::to_string(&l.def).unwrap_or_default()))
    }

    /// Laboratuvarın düzeni: deneme süresi, görünüm, sınavın engelleri (tahtalar: [x, derinlik,
    /// yükseklik]), itmeleri ve yükü, robotun duruş yüksekliği
    #[func]
    fn lab_json(&self, exam: bool) -> GString {
        let Some(l) = &self.level else { return gs("{}") };
        let setup = self.setup.clone().unwrap_or_else(|| l.def.garage.clone());
        let walk = if exam { Walk::Exam } else { Walk::Practice };
        let mut env = QuadrupedEnv::new(l.env_config(&setup, walk), 1);
        // Sınavın tahtaları sınavın tohumundan (sınav yürüyüşüyle aynı dizilim)
        env.reset(&[if exam { l.def.exam_seed } else { 0 }]);
        let planks: Vec<_> = env.planks(0).iter().map(|p| [p.x, p.depth, p.height]).collect();
        gs(&json!({
            "episode_s": l.def.episode_s,
            "look": l.def.look,
            "planks": planks,
            "pushes": if exam { l.def.exam_pushes.is_some() } else { setup.push_training && l.def.pushes.is_some() },
            "payload_kg": if exam { l.def.exam_payload_kg } else { 0.0 },
            "start_height": env.pose(0)[1],
        })
        .to_string())
    }

    // ------------------------------------------------------------- garaj

    #[func]
    fn setup_json(&self) -> GString {
        self.setup.as_ref().map_or_else(|| gs("{}"), |s| gs(&serde_json::to_string(s).unwrap_or_default()))
    }

    /// Garaj kurulumunu değiştirir; seviyenin sınırlarına uymuyorsa hata metni döner (uyuyorsa boş)
    #[func]
    fn set_setup_json(&mut self, text: GString) -> GString {
        match self.setup_from_json(&text.to_string()) {
            Ok(s) => {
                self.setup = Some(s);
                gs("")
            }
            Err(e) => gs(&e),
        }
    }

    /// Kurulumun özeti: nöron, giriş sayısı, keşif gürültüsü, öğrenme hızı, ufuk, motor torku, hata
    #[func]
    fn cost_json(&self, text: GString) -> GString {
        let Some(lvl) = &self.level else { return gs("{}") };
        let l = &lvl.def.limits;
        match serde_json::from_str::<RobotSetup>(&text.to_string()) {
            Ok(s) => {
                let cfg = lvl.env_config(&s, Walk::Training);
                gs(&json!({
                    "neurons": s.neurons(),
                    "max_neurons": l.max_neurons,
                    "inputs": cfg.obs_dim(),
                    "sigma": s.init_log_std().exp(),
                    "learning_rate": s.learning_rate(),
                    "gamma": s.gamma(),
                    "max_torque": cfg.max_torque,
                    "imu": cfg.imu,
                    "joint_speed": cfg.joint_speed_sensors,
                    "scanner": cfg.scanner,
                    "compass": cfg.compass,
                    "fail_m": cfg.lessons.as_ref().map(|p| p.fail_m),
                    "error": lvl.check_setup(&s).err().unwrap_or_default(),
                })
                .to_string())
            }
            Err(e) => gs(&json!({"error": e.to_string()}).to_string()),
        }
    }

    /// Oyuncunun yazdığı ödül kodunu seviyenin alanlarına göre derler (garajın kod paneli için):
    /// {ok, params, terms} ya da {ok: false, line, col, message}
    #[func]
    fn compile_reward_json(&self, src: GString) -> GString {
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            return gs(r#"{"ok":false,"line":0,"col":0,"message":"seviye yüklenmedi"}"#);
        };
        gs(&crate::reward_compile_json(nnsim_academy::compile_robot_reward(&lvl, &setup, &src.to_string())))
    }

    /// Ödülün okuyabileceği alanlar: [{name, width, text}]
    #[func]
    fn reward_fields_json(&self) -> GString {
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            return gs("[]");
        };
        gs(&crate::reward_fields_json(&self.content, "robot", nnsim_academy::robot_reward_fields(&lvl, &setup)))
    }

    #[func]
    fn reward_source(&self, file: GString) -> GString {
        let p = self.content.join("rewards").join(file.to_string());
        gs(&std::fs::read_to_string(p).unwrap_or_default())
    }

    /// Ödülün kaydırıcıları: [{name, label, default, min, max}]
    #[func]
    fn reward_params_json(&mut self, file: GString) -> GString {
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else { return gs("[]") };
        let mut s = setup;
        s.reward = file.to_string();
        match load_robot_reward(&self.content, &lvl, &s) {
            Ok(p) => gs(&serde_json::Value::Array(
                p.params
                    .iter()
                    .map(|q| json!({"name": q.name, "label": q.label, "default": q.default, "min": q.min, "max": q.max}))
                    .collect(),
            )
            .to_string()),
            Err(e) => {
                self.error = e;
                gs("[]")
            }
        }
    }

    // ------------------------------------------------------------- eğitim

    /// Garajdaki kurulumla yeni bir eğitim başlatır (eski eğitim silinir)
    #[func]
    fn start_training(&mut self, seed: i64) -> bool {
        self.reset_training();
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            self.error = "seviye yüklenmedi".into();
            return false;
        };
        let prog = match load_robot_reward(&self.content, &lvl, &setup) {
            Ok(p) => p,
            Err(e) => {
                self.error = e;
                return false;
            }
        };
        let seed = seed.max(0) as u64;
        let mut practice = QuadrupedEnv::new(lvl.env_config(&setup, Walk::Practice), 1);
        practice.reset(&[seed ^ 0x5EED]);
        self.practice_planks = flat_planks(practice.planks(0));
        self.trainer = Some(RobotTrainer::new(lvl, setup.clone(), prog, seed));
        self.trained_setup = Some(setup);
        true
    }

    #[func]
    fn has_training(&self) -> bool {
        self.trainer.is_some() || self.ff.is_some()
    }

    /// Biten tur sayısı
    #[func]
    fn generation(&self) -> i64 {
        self.history.len() as i64
    }

    #[func]
    fn budget(&self) -> i64 {
        self.level.as_ref().map_or(0, |l| l.def.limits.rounds as i64)
    }

    #[func]
    fn history_json(&self) -> GString {
        gs(&serde_json::to_string(&self.history).unwrap_or_else(|_| "[]".into()))
    }

    #[func]
    fn last_round_json(&self) -> GString {
        self.history.last().map_or_else(|| gs("{}"), |r| gs(&serde_json::to_string(r).unwrap_or_default()))
    }

    /// İzleme kipi: `n` ortam adımı (her robot bir adım, 0,02 sn). Dönüş: bu çağrıda biten tur sayısı.
    #[func]
    fn live_step(&mut self, n: i64) -> i64 {
        let Some(t) = self.trainer.as_mut() else { return 0 };
        let mut done = 0;
        for _ in 0..n.max(0) {
            if t.finished() {
                break;
            }
            if t.step() {
                done += 1;
                if let Some(r) = t.rounds.last() {
                    self.history.push(r.clone());
                }
                self.last_path = t.last_path.clone();
                self.last_replay = t.last_replay.clone();
            }
        }
        done
    }

    #[func]
    fn training_finished(&self) -> bool {
        self.trainer.as_ref().is_some_and(|t| t.finished())
    }

    /// Şimdiki keşif gürültüsü σ (eylem başına ortalama)
    #[func]
    fn exploration(&self) -> f64 {
        self.trainer.as_ref().map_or(0.0, |t| t.exploration_sigma() as f64)
    }

    /// Görünümdeki robot sayısı
    #[func]
    fn robot_count(&self) -> i64 {
        self.view_env().map_or(0, |e| e.num_agents() as i64)
    }

    /// Bütün robotların pozu: robot başına 63 sayı (9 gövde × [x, y, z, qx, qy, qz, qw])
    #[func]
    fn poses(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * POSE);
        for i in 0..env.num_agents() {
            out.extend_from_slice(&env.pose(i));
        }
        pf32(&out)
    }

    /// Robotların durumu: robot başına 6 sayı [deneme sürüyor, gövde yerde ya da devrik, ileri gidilen
    /// yol (m), motor gücü (W), ayak temasları (4 bit: sağ ön 1, sol ön 2, sağ arka 4, sol arka 8), son
    /// itmeden beri geçen adım (itme yoksa −1)]
    #[func]
    fn robot_states(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * 6);
        for i in 0..env.num_agents() {
            let c = env.foot_contacts(i);
            let bits = c.iter().enumerate().map(|(k, &b)| if b { 1 << k } else { 0 }).sum::<u32>();
            let since = env.last_push(i).0.map_or(-1.0, |(t, _)| env.steps_alive(i) as f32 - t as f32);
            out.extend_from_slice(&[
                if env.is_alive(i) { 1.0 } else { 0.0 },
                if env.is_down(i) { 1.0 } else { 0.0 },
                env.progress(i),
                env.power(i),
                bits as f32,
                since,
            ]);
        }
        pf32(&out)
    }

    /// Her robotun en son biten denemesi: robot başına 5 sayı [bitiş (1 düştü + 2 dersini geçti + 4
    /// yerinde saydı; hiçbiri değilse süre doldu), biten deneme sayısı, x, y, z (gövdenin son yeri)].
    /// Sayı artınca yeni bir deneme bitmiştir.
    #[func]
    fn last_ends(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * 5);
        for i in 0..env.num_agents() {
            let e = env.last_end(i);
            out.push((e.fallen as u8 + 2 * e.passed as u8 + 4 * e.stuck as u8) as f32);
            out.push(e.count as f32);
            out.extend_from_slice(&e.pos);
        }
        pf32(&out)
    }

    /// `i`. robotun bu denemedeki tahtaları: tahta başına [x (ön kenar), derinlik, yükseklik]
    #[func]
    fn planks(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        pf32(&flat_planks(env.planks(Self::clamp_i(env, i))))
    }

    /// Eğitimde her turdan sonra kayıttan oynatılan deneme yürüyüşünün tahtaları (`planks` biçiminde)
    #[func]
    fn practice_planks(&self) -> PackedFloat32Array {
        pf32(&self.practice_planks)
    }

    /// Ders planında `lesson` dersinin tahtaları (`planks` biçiminde; ders düzse boş)
    #[func]
    fn lesson_planks(&self, lesson: i64) -> PackedFloat32Array {
        let Some(t) = &self.trainer else { return PackedFloat32Array::new() };
        pf32(&flat_planks(&t.env.lesson_planks(lesson.max(0) as usize)))
    }

    /// Ders planında her robotun şu anki dersi (0'dan başlar); ders planı yoksa boş
    #[func]
    fn lessons(&self) -> PackedInt32Array {
        match self.view_env() {
            Some(env) if env.config().lessons.is_some() => {
                pi32(&(0..env.num_agents()).map(|i| env.lesson(i) as i32).collect::<Vec<_>>())
            }
            _ => PackedInt32Array::new(),
        }
    }

    /// Öne çıkan robot: denemesi süren robotlar içinde en çok ilerleyen
    #[func]
    fn leader(&self) -> i64 {
        let Some(env) = self.view_env() else { return 0 };
        let mut best = 0;
        let mut key = f32::NEG_INFINITY;
        for i in 0..env.num_agents() {
            if !env.alive()[i] {
                continue;
            }
            let p = env.progress(i);
            if p > key {
                key = p;
                best = i;
            }
        }
        best as i64
    }

    /// Son deneme yürüyüşünün (ya da süren tek robotlu yürüyüşün) gövde yolu (0,1 sn'de bir nokta)
    #[func]
    fn ghost(&self) -> PackedVector3Array {
        let mut a = PackedVector3Array::new();
        let path = match &self.solo {
            Some(s) => &s.path,
            None => &self.last_path,
        };
        for p in path {
            a.push(Vector3::new(p[0], p[1], p[2]));
        }
        a
    }

    /// Son deneme yürüyüşünün görüntü kaydı: kare başına 63 sayı (9 gövdenin pozu); kareler arası
    /// süre `replay_dt`. Hızlı ileri sürerken her `ff_poll` en yeni deneme yürüyüşünü getirir.
    #[func]
    fn replay(&self) -> PackedFloat32Array {
        pf32(&self.last_replay)
    }

    #[func]
    fn replay_dt(&self) -> f64 {
        let dt = self.level.as_ref().map_or(0.02, |_| nnsim_envs::QuadrupedConfig::default().dt);
        (dt * REPLAY_EVERY as f32) as f64
    }

    /// Görünümdeki ortamın geçen süresi (ilk robotun denemesi)
    #[func]
    fn view_time_s(&self) -> f64 {
        self.view_env().map_or(0.0, |e| e.time_s(0) as f64)
    }

    /// `i`. robotun göstergeleri
    #[func]
    fn robot_state_json(&self, i: i64) -> GString {
        let Some(env) = self.view_env() else { return gs("{}") };
        let i = Self::clamp_i(env, i);
        let f = env.fields();
        let get = |name: &str| f.index(name).map_or(0.0, |k| f.get(k)[i]);
        let ended = !env.is_alive(i);
        let end = if !ended {
            ""
        } else if env.fallen(i) {
            "fallen"
        } else {
            "timeout"
        };
        let (push, pushes) = env.last_push(i);
        gs(&json!({
            "time": env.time_s(i),
            "alive": env.is_alive(i),
            "end": end,
            "end_label": robot_end_label(end),
            "progress": env.progress(i),
            "speed": get("forward_velocity"),
            "lateral_speed": get("lateral_velocity"),
            "height": get("torso_height"),
            "upright": env.upright(i),
            "power": env.power(i),
            "down": env.is_down(i),
            "falls": env.falls(i),
            "drift": env.lateral(i),
            "feet": env.foot_contacts(i),
            "joints": env.joint_offsets(i),
            "pushes": pushes,
            "last_push": push.map(|(t, v)| json!({"step": t, "impulse": v})),
            "payload": env.payload(i),
            "planks_crossed": get("planks_crossed"),
        })
        .to_string())
    }

    // ------------------------------------------------------------- hızlı ileri

    #[func]
    fn fast_forward(&mut self, n: i64) -> bool {
        if self.ff.is_some() {
            return false;
        }
        let Some(mut t) = self.trainer.take() else { return false };
        let left = t.budget().saturating_sub(t.rounds_done());
        let n = (n.max(0) as u32).min(left);
        if n == 0 {
            self.trainer = Some(t);
            return false;
        }
        let done = Arc::new(AtomicU32::new(0));
        let cancel = Arc::new(AtomicBool::new(false));
        let rounds = Arc::new(Mutex::new(Vec::new()));
        let latest = Arc::new(Mutex::new(None));
        let (d2, c2, r2, l2) = (done.clone(), cancel.clone(), rounds.clone(), latest.clone());
        let handle = std::thread::spawn(move || {
            for _ in 0..n {
                if c2.load(Ordering::Relaxed) || t.finished() {
                    break;
                }
                t.train_round();
                if let Some(r) = t.rounds.last() {
                    r2.lock().unwrap().push(r.clone());
                }
                *l2.lock().unwrap() = Some((t.last_path.clone(), t.last_replay.clone()));
                d2.fetch_add(1, Ordering::Relaxed);
            }
            t
        });
        self.ff = Some(FastForward {
            handle,
            done,
            total: n,
            cancel,
            rounds,
            latest,
        });
        true
    }

    #[func]
    fn ff_status(&self) -> PackedInt32Array {
        match &self.ff {
            Some(f) => pi32(&[f.done.load(Ordering::Relaxed) as i32, f.total as i32]),
            None => PackedInt32Array::new(),
        }
    }

    /// Hızlı ileriden biten turları alır (ve en yeni deneme yürüyüşünün kaydını); iş bittiyse eğiticiyi
    /// geri alır. Yeni tur sayısı döner.
    #[func]
    fn ff_poll(&mut self) -> i64 {
        let Some(ff) = &self.ff else { return 0 };
        let new: Vec<RobotRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
        let k = new.len() as i64;
        if let Some((path, replay)) = ff.latest.lock().unwrap().take() {
            self.last_path = path;
            self.last_replay = replay;
        }
        self.history.extend(new);
        if ff.handle.is_finished() {
            let ff = self.ff.take().unwrap();
            if let Ok(t) = ff.handle.join() {
                let rest: Vec<RobotRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
                self.history.extend(rest);
                self.last_path = t.last_path.clone();
                self.last_replay = t.last_replay.clone();
                self.trainer = Some(t);
            }
        }
        k
    }

    #[func]
    fn ff_running(&self) -> bool {
        self.ff.is_some()
    }

    #[func]
    fn ff_cancel(&mut self) {
        if let Some(ff) = &self.ff {
            ff.cancel.store(true, Ordering::Relaxed);
        }
    }

    // ------------------------------------------------------------- sınav

    /// `which` 0: sınav (sınav koşulları), 1: deneme (eğitim koşulları, sabit tohum). En iyi beyin yürür.
    #[func]
    fn exam_begin(&mut self, which: i64) -> bool {
        let (Some(lvl), Some(t)) = (self.level.clone(), self.trainer.as_ref()) else {
            self.error = "önce eğitim gerekli".into();
            return false;
        };
        let setup = self.trained_setup.clone().unwrap_or_else(|| t.setup.clone());
        let exam = which == 0;
        let walk = if exam { Walk::Exam } else { Walk::Practice };
        let mut env = QuadrupedEnv::new(lvl.env_config(&setup, walk), 1);
        let seed = if exam { lvl.def.exam_seed } else { t.seed ^ 0x5EED };
        env.reset(&[seed]);
        let od = env.spec().obs_dim;
        self.report = None;
        self.solo = Some(Solo {
            env,
            track: Some(WalkTrack::new(false)),
            mlp: t.ppo.actor.clone(),
            params: t.exam_params().to_vec(),
            obs: vec![0.0; od],
            act: vec![0.0; 8],
            scratch: vec![0.0; t.ppo.actor.scratch_len()],
            path: Vec::new(),
            k: 0,
            kind: if exam { "exam" } else { "test" },
            best_round: t.best.as_ref().map_or(0, |b| b.1),
        });
        true
    }

    /// Tek robotlu yürüyüşü `n` adım ilerletir. Yürüyüş sürüyorsa `true`.
    #[func]
    fn solo_step(&mut self, n: i64) -> bool {
        let Some(s) = self.solo.as_mut() else { return false };
        for _ in 0..n.max(0) {
            s.step();
        }
        !s.finished()
    }

    #[func]
    fn solo_active(&self) -> bool {
        self.solo.is_some()
    }

    #[func]
    fn solo_kind(&self) -> GString {
        gs(self.solo.as_ref().map_or("", |s| s.kind))
    }

    /// Sınav ya da deneme bitince sonucu (yıldızlar, ölçüler, ipucu); bitmediyse "{}"
    #[func]
    fn exam_report_json(&mut self) -> GString {
        let (Some(lvl), Some(s)) = (self.level.clone(), self.solo.as_mut()) else {
            return self.report.as_ref().map_or_else(|| gs("{}"), |r| gs(&report_json(r)));
        };
        if !s.finished() {
            return gs("{}");
        }
        let Some(track) = s.track.take() else {
            return self.report.as_ref().map_or_else(|| gs("{}"), |r| gs(&report_json(r)));
        };
        let setup = self.trained_setup.clone().or_else(|| self.setup.clone()).unwrap_or_else(|| lvl.def.garage.clone());
        let mut eval = track.finish(&s.env, nnsim_academy::RobotEval::default());
        eval.path = s.path.clone();
        eval.rounds_used = self.history.len() as u32;
        let rep = grade_robot(&lvl, &setup, eval, s.best_round);
        let text = report_json(&rep);
        self.report = Some(rep);
        gs(&text)
    }

    #[func]
    fn solo_end(&mut self) {
        self.solo = None;
    }

    // ------------------------------------------------------------- beyin

    /// `i`. robotun son kararı: 8 eklemin hedef açısının varsayılandan sapması (−1…1; sırayla sağ ön
    /// kalça, sağ ön diz, sol ön kalça, sol ön diz, sağ arka kalça, sağ arka diz, sol arka kalça, sol arka diz)
    #[func]
    fn action(&self, i: i64) -> PackedFloat32Array {
        match self.brain_input(i.max(0) as usize) {
            Some((mlp, p, obs)) => {
                let mut scratch = vec![0.0; mlp.scratch_len()];
                let mut out = vec![0.0; mlp.output_dim()];
                mlp.forward(&p, &obs, &mut scratch, &mut out);
                for x in out.iter_mut() {
                    *x = x.clamp(-1.0, 1.0);
                }
                pf32(&out)
            }
            None => PackedFloat32Array::new(),
        }
    }

    #[func]
    fn brain_layers(&self) -> PackedInt32Array {
        let mlp = if let Some(s) = &self.solo { Some(&s.mlp) } else { self.trainer.as_ref().map(|t| &t.ppo.actor) };
        mlp.map_or_else(PackedInt32Array::new, |m| pi32(&m.sizes().iter().map(|&s| s as i32).collect::<Vec<_>>()))
    }

    #[func]
    fn brain_activations(&self, i: i64) -> PackedFloat32Array {
        match self.brain_input(i.max(0) as usize) {
            Some((mlp, p, obs)) => pf32(&mlp.forward_trace(&p, &obs).concat()),
            None => PackedFloat32Array::new(),
        }
    }

    #[func]
    fn term_info_json(&self) -> GString {
        let Some(t) = &self.trainer else { return gs("[]") };
        use nnsim_core::RewardFn;
        let v: Vec<_> = t
            .reward
            .terms()
            .iter()
            .map(|x| json!({"label": x.label, "line": x.line, "negative": x.negative}))
            .collect();
        gs(&serde_json::Value::Array(v).to_string())
    }

    #[func]
    fn term_values(&self, i: i64) -> PackedFloat32Array {
        let Some(t) = &self.trainer else { return PackedFloat32Array::new() };
        use nnsim_core::RewardFn;
        let nt = t.reward.terms().len();
        let n = t.env.num_agents();
        if nt == 0 || t.terms.len() < n * nt {
            return PackedFloat32Array::new();
        }
        let i = (i.max(0) as usize).min(n - 1);
        pf32(&t.terms[i * nt..(i + 1) * nt])
    }
}

fn report_json(r: &RobotExamReport) -> String {
    json!({
        "stars": r.stars,
        "star_ok": r.star_ok,
        "hint": r.hint,
        "hint_observe": r.hint_observe,
        "hint_question": r.hint_question,
        "hint_when": r.hint_when,
        "best_round": r.best_round,
        "eval": r.eval,
        "end_label": robot_end_label(&r.eval.end),
    })
    .to_string()
}
