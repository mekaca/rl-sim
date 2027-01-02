//! Uçuş Akademisi'nin Godot sınıfı: `NnsimHangar`.
//!
//! Akış Sürüş Akademisi'ndekiyle aynı: seviye seç (`load_level`) → garaj (`set_setup_json`,
//! `cost_json`) → eğitim (`start_training`; izleme kipi `live_step`, Hızlı ileri `fast_forward` arka
//! plan iş parçacığında) → sınav (`exam_begin`, `solo_step` ile gerçek zamanlı uçuş, `exam_report_json`
//! ile yıldızlar). Öğrenme yöntemi PPO: bir "tur" bir güncellemedir.
//!
//! Koordinatlar Godot ekseninde: çekirdeğin (x, y, z yukarı) noktası Godot'ta (x, z, −y) olur.
//! Drone pozu: konum ve gövde ekseninin iki yönü (ileri = Godot'ta modelin +X'i, yukarı = +Y);
//! üçüncü eksen kabukta X × Y ile bulunur.

use crate::{gs, pf32, pi32};
use godot::prelude::*;
use nnsim_academy::ucus::end_label;
use nnsim_academy::{
    forest_env, forest_exam, grade, list_flight_levels, load_flight_reward, FlightExamReport, FlightLevel, FlightRound, FlightSetup, FlightTrainer,
    ForestFlight, ForestRun,
};
use nnsim_core::BatchEnv;
use nnsim_envs::{make_forest, DroneEnv};
use nnsim_nn::Mlp;
use nnsim_physics::math3d::V3;
use serde_json::json;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;

/// Pozun öğe sayısı: konum (3), ileri (3), yukarı (3), hayatta, itki, geçilen kapı
const POSE: usize = 12;

fn g3(v: V3) -> [f32; 3] {
    [v.x, v.z, -v.y]
}

struct FastForward {
    handle: JoinHandle<FlightTrainer>,
    done: Arc<AtomicU32>,
    total: u32,
    cancel: Arc<AtomicBool>,
    rounds: Arc<Mutex<Vec<FlightRound>>>,
}

/// Tek drone'lu uçuş: sınav (en iyi beyin) ya da deneme
struct Solo {
    env: DroneEnv,
    mlp: Mlp,
    params: Vec<f32>,
    obs: Vec<f32>,
    act: Vec<f32>,
    scratch: Vec<f32>,
    path: Vec<[f32; 3]>,
    k: u32,
    kind: &'static str,
    best_round: u32,
    /// Orman seviyesinde kaçıncı orman
    forest: u64,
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
            let p = self.env.drone(0).pos;
            self.path.push([p.x, p.y, p.z]);
        }
        self.env.observations(&mut self.obs);
        self.mlp.forward(&self.params, &self.obs, &mut self.scratch, &mut self.act);
        self.env.step(&self.act);
        self.k += 1;
    }
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct NnsimHangar {
    base: Base<RefCounted>,
    content: PathBuf,
    error: String,
    level: Option<Arc<FlightLevel>>,
    setup: Option<FlightSetup>,
    trainer: Option<FlightTrainer>,
    trained_setup: Option<FlightSetup>,
    ff: Option<FastForward>,
    solo: Option<Solo>,
    report: Option<FlightExamReport>,
    history: Vec<FlightRound>,
    last_path: Vec<[f32; 3]>,
    /// Orman sınavının ekranda uçulmuş ormanları
    flights: Vec<ForestFlight>,
    /// Bütçe bitince sıradaki deneme ormanı
    practice_k: u64,
}

#[godot_api]
impl IRefCounted for NnsimHangar {
    fn init(base: Base<RefCounted>) -> Self {
        NnsimHangar {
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
            flights: Vec::new(),
            practice_k: 0,
        }
    }
}

impl NnsimHangar {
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
        self.flights.clear();
        self.practice_k = 0;
    }

    /// Görünümdeki ortam: tek drone'lu uçuş varsa o, yoksa eğitimin ortamı
    fn view_env(&self) -> Option<&DroneEnv> {
        if let Some(s) = &self.solo {
            return Some(&s.env);
        }
        self.trainer.as_ref().map(|t| &t.env)
    }

    /// `run` takımının `k`. ormanı: ağaç başına x, z (Godot ekseninde), yarıçap
    fn forest_trees(&self, run: ForestRun, k: i64) -> PackedFloat32Array {
        let (Some(lvl), Some(setup)) = (&self.level, &self.setup) else { return PackedFloat32Array::new() };
        let Some(f) = lvl.def.forest.as_ref().map(|f| f.config(setup, run)) else { return PackedFloat32Array::new() };
        let trees = make_forest(&f, &lvl.course, f.layout_seed(k.max(0) as u64));
        pf32(&trees.iter().flat_map(|o| [o.x, -o.y, o.r]).collect::<Vec<f32>>())
    }

    fn pose_of(env: &DroneEnv, i: usize, out: &mut Vec<f32>) {
        let s = env.drone(i);
        let p = g3(s.pos);
        let fwd = g3(s.rot.rotate(V3::new(1.0, 0.0, 0.0)));
        let up = g3(s.rot.rotate(V3::new(0.0, 0.0, 1.0)));
        out.extend_from_slice(&p);
        out.extend_from_slice(&fwd);
        out.extend_from_slice(&up);
        out.push(if env.alive()[i] { 1.0 } else { 0.0 });
        out.push(env.thrust(i));
        out.push(env.gates_passed(i) as f32);
    }

    /// Beyin ve `i`. drone'un şu anki gözlemi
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

    fn setup_from_json(&self, text: &str) -> Result<FlightSetup, String> {
        let lvl = self.level.as_ref().ok_or("seviye yüklenmedi")?;
        let s: FlightSetup = serde_json::from_str(text).map_err(|e| e.to_string())?;
        lvl.check_setup(&s)?;
        Ok(s)
    }
}

#[godot_api]
impl NnsimHangar {
    #[func]
    fn set_content_dir(&mut self, path: GString) {
        self.content = PathBuf::from(path.to_string());
    }

    #[func]
    fn last_error(&self) -> GString {
        gs(&self.error)
    }

    /// Bütün uçuş seviyelerinin tanımları (numara sırasıyla)
    #[func]
    fn levels_json(&mut self) -> GString {
        let mut out = Vec::new();
        for id in list_flight_levels(&self.content) {
            match FlightLevel::load(&self.content, &id) {
                Ok(l) => out.push(json!({"id": id, "def": l.def})),
                Err(e) => self.error = e,
            }
        }
        gs(&serde_json::Value::Array(out).to_string())
    }

    #[func]
    fn load_level(&mut self, id: GString) -> bool {
        self.reset_training();
        match FlightLevel::load(&self.content, &id.to_string()) {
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

    /// Parkurun geometrisi (Godot ekseninde): kapılar, asılı kalma hedefi, engeller, başlangıç.
    /// `exam` doğruysa sınav parkuru. Engeller parkurdaki yerleri (kayan engellerin her denemedeki
    /// yeri için `obstacles`).
    #[func]
    fn course_json(&self, exam: bool) -> GString {
        let Some(l) = &self.level else { return gs("{}") };
        let c = if exam { &l.exam_course } else { &l.course };
        let gates: Vec<_> = c
            .gates
            .iter()
            .map(|(p, n)| json!({"pos": g3(*p), "yaw": n.y.atan2(n.x), "dir": g3(*n)}))
            .collect();
        let obstacles: Vec<_> = c
            .obstacles
            .iter()
            .zip(&c.obstacle_kinds)
            .map(|(o, k)| json!({"pos": [o.x, 0.0, -o.y], "r": o.r, "h": o.h, "kind": k, "jitter": o.jitter}))
            .collect();
        gs(&json!({
            "name": c.name,
            "gates": gates,
            "half": c.half.unwrap_or(c.radius),
            "square": c.half.is_some(),
            "frame": c.frame,
            "hover": c.hover.map(|(p, r)| json!({"pos": g3(p), "radius": r})),
            "obstacles": obstacles,
            "start": {"pos": g3(c.start_pos), "yaw": c.start_yaw},
            "look": l.def.look,
            // Sınavda rüzgâr var mı (yalnızca eğitim rüzgârı olan seviyede parkur sakin sayılır;
            // eğitim rüzgârını kabuk kurulumdan bilir)
            "wind": l.def.exam_wind.is_some() || l.def.always_wind,
            "training_wind": l.def.wind.is_some(),
            "battery": l.def.battery_j > 0.0,
            "finish_laps": l.def.finish_laps,
        })
        .to_string())
    }

    // ------------------------------------------------------------- garaj

    #[func]
    fn setup_json(&self) -> GString {
        self.setup.as_ref().map_or_else(|| gs("{}"), |s| gs(&serde_json::to_string(s).unwrap_or_default()))
    }

    /// Garaj kurulumunu değiştirir; bütçeye uymuyorsa hata metni döner (uyuyorsa boş)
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

    #[func]
    fn cost_json(&self, text: GString) -> GString {
        let Some(lvl) = &self.level else { return gs("{}") };
        let l = &lvl.def.limits;
        match serde_json::from_str::<FlightSetup>(&text.to_string()) {
            Ok(s) => gs(&json!({
                "points": s.sensor_points(),
                "max_points": l.sensor_points,
                "neurons": s.neurons(),
                "max_neurons": l.max_neurons,
                "inputs": s.obs_dim(),
                "error": lvl.check_setup(&s).err().unwrap_or_default(),
            })
            .to_string()),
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
        gs(&crate::reward_compile_json(nnsim_academy::compile_flight_reward(&lvl, &setup, &src.to_string())))
    }

    /// Ödülün okuyabileceği alanlar: [{name, width, text}]
    #[func]
    fn reward_fields_json(&self) -> GString {
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            return gs("[]");
        };
        gs(&crate::reward_fields_json(&self.content, "ucus", nnsim_academy::flight_reward_fields(&lvl, &setup)))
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
        match load_flight_reward(&self.content, &lvl, &s) {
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
        let prog = match load_flight_reward(&self.content, &lvl, &setup) {
            Ok(p) => p,
            Err(e) => {
                self.error = e;
                return false;
            }
        };
        self.trainer = Some(FlightTrainer::new(lvl, setup.clone(), prog, seed.max(0) as u64));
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

    /// İzleme kipi: `n` ortam adımı (her drone bir adım). Dönüş: bu çağrıda biten tur sayısı.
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
            }
        }
        done
    }

    #[func]
    fn training_finished(&self) -> bool {
        self.trainer.as_ref().is_some_and(|t| t.finished())
    }

    /// Görünümdeki drone sayısı
    #[func]
    fn drone_count(&self) -> i64 {
        self.view_env().map_or(0, |e| e.num_agents() as i64)
    }

    /// Bütün drone'ların pozu: drone başına 12 sayı (konum, ileri, yukarı, hayatta, itki, kapı)
    #[func]
    fn poses(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * POSE);
        for i in 0..env.num_agents() {
            Self::pose_of(env, i, &mut out);
        }
        pf32(&out)
    }

    /// En çok kapı geçen (eşitlikte hedefe en yakın) drone
    #[func]
    fn leader(&self) -> i64 {
        let Some(env) = self.view_env() else { return 0 };
        let mut best = 0;
        let mut key = (-1i64, f32::INFINITY);
        for i in 0..env.num_agents() {
            if !env.alive()[i] {
                continue;
            }
            let g = env.gates_passed(i) as i64;
            let d = env.drone(i).pos.sub(env.course().target(env.next_gate(i))).length();
            if g > key.0 || (g == key.0 && d < key.1) {
                key = (g, d);
                best = i;
            }
        }
        best as i64
    }

    /// `i`. drone'un sıradaki kapısı
    #[func]
    fn next_gate(&self, i: i64) -> i64 {
        let Some(env) = self.view_env() else { return 0 };
        let i = (i.max(0) as usize).min(env.num_agents().saturating_sub(1));
        env.next_gate(i) as i64
    }

    /// `i`. drone'un bu denemedeki engelleri (Godot ekseninde: x, 0, z, yarıçap, yükseklik)
    #[func]
    fn obstacles(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let i = (i.max(0) as usize).min(env.num_agents().saturating_sub(1));
        let mut out = Vec::new();
        for o in env.obstacles_of(i) {
            out.extend_from_slice(&[o.x, 0.0, -o.y, o.r, o.h]);
        }
        pf32(&out)
    }

    /// Hangi drone'lar `i` ile aynı ormanda uçuyor (1/0)? Ötekiler başka ormanlarda olduğu için
    /// ekranda ağaçların içinden geçiyormuş gibi görünürdü; kabuk onları çizmez.
    #[func]
    fn same_forest(&self, i: i64) -> PackedByteArray {
        let Some(env) = self.view_env() else { return PackedByteArray::new() };
        let n = env.num_agents();
        let i = (i.max(0) as usize).min(n.saturating_sub(1));
        PackedByteArray::from((0..n).map(|j| env.same_forest(i, j) as u8).collect::<Vec<u8>>().as_slice())
    }

    /// Garajdaki kurulumun `k`. eğitim ormanı: ağaç başına x, z (Godot ekseninde), yarıçap
    #[func]
    fn forest_preview(&self, k: i64) -> PackedFloat32Array {
        self.forest_trees(ForestRun::Train, k)
    }

    /// Brifingin örnek ormanları: `k`. deneme ormanı (sınavınkiler önceden gösterilmez)
    #[func]
    fn forest_sample(&self, k: i64) -> PackedFloat32Array {
        self.forest_trees(ForestRun::Practice, k)
    }

    /// Orman sınavı: {live: canlı uçulacak, total: bütün sınav ormanları, k: şimdiki, ends: bitenlerin sonucu}
    #[func]
    fn forest_exam_json(&self) -> GString {
        let Some(f) = self.level.as_ref().and_then(|l| l.def.forest.as_ref()) else { return gs("{}") };
        gs(&json!({
            "live": f.live_forests.min(f.exam_forests),
            "total": f.exam_forests,
            "k": self.solo.as_ref().map_or(0, |s| s.forest),
            "ends": self.flights.iter().map(|x| x.end.clone()).collect::<Vec<_>>(),
        })
        .to_string())
    }

    /// Orman sınavında biten uçuşu kaydeder. Canlı uçulacak orman kaldıysa sıradakini başlatır ve `true` döner.
    #[func]
    fn exam_next(&mut self) -> bool {
        let (Some(lvl), Some(s)) = (self.level.clone(), self.solo.as_mut()) else { return false };
        let Some(f) = &lvl.def.forest else { return false };
        if s.kind != "exam" || !s.finished() || self.flights.len() != s.forest as usize {
            return false;
        }
        self.flights.push(ForestFlight::of(&s.env, &s.path));
        if self.flights.len() >= f.live_forests.min(f.exam_forests) {
            return false;
        }
        let setup = self.trained_setup.clone().unwrap_or_else(|| lvl.def.garage.clone());
        s.forest += 1;
        s.env = forest_env(&lvl, &setup, ForestRun::Exam, s.forest);
        s.path.clear();
        s.k = 0;
        true
    }

    /// Son deneme uçuşunun yolu (Godot ekseninde)
    #[func]
    fn ghost(&self) -> PackedVector3Array {
        let mut a = PackedVector3Array::new();
        let path = match &self.solo {
            Some(s) => &s.path,
            None => &self.last_path,
        };
        for p in path {
            a.push(Vector3::new(p[0], p[2], -p[1]));
        }
        a
    }

    /// Görünümdeki ortamın geçen süresi (ilk drone'un denemesi)
    #[func]
    fn view_time_s(&self) -> f64 {
        self.view_env().map_or(0.0, |e| e.time_s(0) as f64)
    }

    /// `i`. drone'un durumu: {time, gates, laps, battery, end, end_label, speed, height}
    #[func]
    fn drone_state_json(&self, i: i64) -> GString {
        let Some(env) = self.view_env() else { return gs("{}") };
        let i = (i.max(0) as usize).min(env.num_agents().saturating_sub(1));
        let s = env.drone(i);
        let end = env.end_reason(i).id();
        gs(&json!({
            "time": env.time_s(i),
            "gates": env.gates_passed(i),
            "laps": env.laps(i),
            "battery": env.battery(i),
            "end": end,
            "end_label": end_label(end),
            "speed": s.vel.length(),
            "height": s.pos.z,
            "alive": env.alive()[i],
            "hover": env.hover_stats(i).0,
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
        let (d2, c2, r2) = (done.clone(), cancel.clone(), rounds.clone());
        let handle = std::thread::spawn(move || {
            for _ in 0..n {
                if c2.load(Ordering::Relaxed) || t.finished() {
                    break;
                }
                t.train_round();
                if let Some(r) = t.rounds.last() {
                    r2.lock().unwrap().push(r.clone());
                }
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

    /// Hızlı ileriden biten turları alır; iş bittiyse eğiticiyi geri alır. Yeni tur sayısı döner.
    #[func]
    fn ff_poll(&mut self) -> i64 {
        let Some(ff) = &self.ff else { return 0 };
        let new: Vec<FlightRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
        let k = new.len() as i64;
        self.history.extend(new);
        if ff.handle.is_finished() {
            let ff = self.ff.take().unwrap();
            if let Ok(t) = ff.handle.join() {
                let rest: Vec<FlightRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
                self.history.extend(rest);
                self.last_path = t.last_path.clone();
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

    /// `which` 0: sınav (sınav parkuru ve rüzgârı), 1: deneme (eğitim parkuru, sakin). En iyi beyin uçar.
    #[func]
    fn exam_begin(&mut self, which: i64) -> bool {
        let (Some(lvl), Some(t)) = (self.level.clone(), self.trainer.as_ref()) else {
            self.error = "önce eğitim gerekli".into();
            return false;
        };
        let setup = self.trained_setup.clone().unwrap_or_else(|| t.setup.clone());
        let exam = which == 0;
        let course = if exam { lvl.exam_course.clone() } else { lvl.course.clone() };
        let mut forest = 0;
        let env = if let Some(f) = &lvl.def.forest {
            // Orman: sınav ilk sınav ormanından başlar; bütçe sonrası denemeler deneme ormanlarını dolaşır
            if exam {
                self.flights.clear();
            } else {
                forest = self.practice_k % f.practice_forests.max(1) as u64;
                self.practice_k += 1;
            }
            forest_env(&lvl, &setup, if exam { ForestRun::Exam } else { ForestRun::Practice }, forest)
        } else {
            let mut env = DroneEnv::new(course, lvl.env_config(&setup, exam), 1);
            let seed = if exam { lvl.def.exam_seed } else { t.seed ^ 0x5EED };
            env.reset(&[seed]);
            env
        };
        let od = env.spec().obs_dim;
        self.report = None;
        self.solo = Some(Solo {
            env,
            mlp: t.ppo.actor.clone(),
            params: t.exam_params().to_vec(),
            obs: vec![0.0; od],
            act: vec![0.0; 4],
            scratch: vec![0.0; t.ppo.actor.scratch_len()],
            path: Vec::new(),
            k: 0,
            kind: if exam { "exam" } else { "test" },
            best_round: t.best.as_ref().map_or(0, |b| b.1),
            forest,
        });
        true
    }

    /// Tek drone'lu uçuşu `n` adım ilerletir. Uçuş sürüyorsa `true`.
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
        let (Some(lvl), Some(s)) = (self.level.clone(), self.solo.as_ref()) else {
            return self.report.as_ref().map_or_else(|| gs("{}"), |r| gs(&report_json(r)));
        };
        if !s.finished() {
            return gs("{}");
        }
        let setup = self.trained_setup.clone().or_else(|| self.setup.clone()).unwrap_or_else(|| lvl.def.garage.clone());
        if lvl.def.forest.is_some() && s.kind == "exam" {
            // Canlı uçulanlar ve kalan sınav ormanları (bunlar ekransız uçulur)
            let mut live = self.flights.clone();
            if live.len() == s.forest as usize {
                live.push(ForestFlight::of(&s.env, &s.path));
            }
            let seen = self.history.iter().find(|r| r.round == s.best_round).map_or((0, 0), |r| (r.eval.seen, r.eval.seen_passed));
            let rep = forest_exam(&lvl, &setup, &s.mlp, &s.params, live, seen, s.best_round, self.history.len() as u32);
            let text = report_json(&rep);
            self.report = Some(rep);
            return gs(&text);
        }
        let mut eval = nnsim_academy::FlightEval::default();
        eval.path = s.path.clone();
        let mut eval = finish(&s.env, eval);
        eval.rounds_used = self.history.len() as u32;
        let rep = grade(&lvl, &setup, eval, s.best_round);
        let text = report_json(&rep);
        self.report = Some(rep);
        gs(&text)
    }

    #[func]
    fn solo_end(&mut self) {
        self.solo = None;
    }

    // ------------------------------------------------------------- sensör ve beyin

    /// `i`. drone'un mesafe sensörü: ışınlar (menzile bölünmüş) ve yükseklik; sensör yoksa boş
    #[func]
    fn sensors(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let n = env.config().rays;
        if n == 0 {
            return PackedFloat32Array::new();
        }
        let i = (i.max(0) as usize).min(env.num_agents().saturating_sub(1));
        let mut out = vec![0.0; n + 1];
        env.rangefinder(i, &mut out);
        pf32(&out)
    }

    /// Mesafe sensörü: [ışın sayısı, menzil]
    #[func]
    fn sensor_info(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        pf32(&[env.config().rays as f32, env.config().ray_range])
    }

    /// `i`. drone'un pusulası: sıradaki hedefin gövde eksenindeki yönü ve uzaklığı [x ileri, y sol, z yukarı, m]
    #[func]
    fn beacon(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let i = (i.max(0) as usize).min(env.num_agents().saturating_sub(1));
        let s = env.drone(i);
        let d = env.course().target(env.next_gate(i)).sub(s.pos);
        let b = s.rot.inverse_rotate(d);
        pf32(&[b.x, b.y, b.z, d.length()])
    }

    /// `i`. drone'un son kararı: [itki, yuvarlanma, yunuslama, sapma], −1…1
    #[func]
    fn action(&self, i: i64) -> PackedFloat32Array {
        match self.brain_input(i.max(0) as usize) {
            Some((mlp, p, obs)) => {
                let mut scratch = vec![0.0; mlp.scratch_len()];
                let mut out = vec![0.0; mlp.output_dim()];
                mlp.forward(&p, &obs, &mut scratch, &mut out);
                pf32(&out)
            }
            None => PackedFloat32Array::new(),
        }
    }

    /// `i`. drone'un şu anki rüzgârı (Godot ekseninde, m/s)
    #[func]
    fn wind(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let i = (i.max(0) as usize).min(env.num_agents().saturating_sub(1));
        pf32(&g3(env.wind(i)))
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

fn finish(env: &DroneEnv, mut out: nnsim_academy::FlightEval) -> nnsim_academy::FlightEval {
    out.end = env.end_reason(0).id().to_string();
    out.time_s = env.time_s(0);
    out.gates = env.gates_passed(0);
    out.laps = env.laps(0);
    out.lap_time = env.lap_time(0);
    let (inside, err) = env.hover_stats(0);
    out.hover_inside_s = inside;
    out.hover_err = err.is_finite().then_some(err);
    out.battery_left = env.battery(0);
    out
}

fn report_json(r: &FlightExamReport) -> String {
    json!({
        "stars": r.stars,
        "star_ok": r.star_ok,
        "hint": r.hint,
        "hint_observe": r.hint_observe,
        "hint_question": r.hint_question,
        "hint_when": r.hint_when,
        "best_round": r.best_round,
        "eval": r.eval,
        "end_label": end_label(&r.eval.end),
        "flights": r.flights,
    })
    .to_string()
}
