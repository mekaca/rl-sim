//! Uzay Üssü'nün Godot sınıfı: `NnsimSpaceport`.
//!
//! Akış öteki akademilerdekiyle aynı: seviye seç (`load_level`) → garaj (`set_setup_json`,
//! `cost_json`) → eğitim (`start_training`; izleme kipi `live_step`, Hızlı ileri `fast_forward` arka
//! plan iş parçacığında) → sınav (`exam_begin`, `solo_step` ile gerçek zamanlı iniş,
//! `exam_report_json` ile yıldızlar). Öğrenme yöntemi PPO: bir "tur" bir güncellemedir (her roket 128
//! adım, 12,8 sn uçar). Yöntem adları `NnsimRobotLab` ile mümkün olduğunca aynı.
//!
//! Koordinatlar: roketin fiziği x, y yatay, z yukarı kullanır; buradan çıkan her şey Godot
//! ekseninde (x, y yukarı, −z), metre. İniş alanının merkezi orijindedir, yer y = 0.
//! Roket pozu (kare): 15 sayı [ağırlık merkezi (3), gövdenin yan ekseni (3; modelin yerel x'i),
//! gövdenin ekseni (3; modelin yerel y'si, burun yönü), motorun itkisi (0–1), yalpa x ve y (rad; itki
//! modelin yerel +x ve −z yönüne yaslanır), yere değen ayak sayısı, deneme sürüyor mu (1/0), kalan yakıt
//! (0–1)]. Modelin yerel z'si x × y'dir. Ağırlık merkezi ayak tabanlarının 2,1 m üstündedir.

use crate::{gs, pf32, pi32};
use godot::prelude::*;
use nnsim_academy::uzay::{g3, pose_frame, space_end_label, Descent, DescentTrack, FRAME};
use nnsim_academy::{grade_space, list_space_levels, load_space_reward, SpaceExamReport, SpaceLevel, SpaceRound, SpaceSetup, SpaceTrainer};
use nnsim_core::BatchEnv;
use nnsim_envs::RocketEnv;
use nnsim_nn::Mlp;
use serde_json::json;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;

struct FastForward {
    handle: JoinHandle<SpaceTrainer>,
    done: Arc<AtomicU32>,
    total: u32,
    cancel: Arc<AtomicBool>,
    rounds: Arc<Mutex<Vec<SpaceRound>>>,
    /// En yeni deneme inişinin yolu ve görüntü kaydı
    latest: Arc<Mutex<Option<(Vec<[f32; 3]>, Vec<f32>)>>>,
}

/// Tek roketli iniş: sınav (en iyi beyin) ya da deneme
struct Solo {
    env: RocketEnv,
    track: Option<DescentTrack>,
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
        if self.k % 2 == 0 {
            self.path.push(g3(self.env.rocket(0).pos));
        }
        if let Some(t) = self.track.as_mut() {
            t.before(&self.env);
        }
        self.env.observations(&mut self.obs);
        self.mlp.forward(&self.params, &self.obs, &mut self.scratch, &mut self.act);
        self.env.step(&self.act);
        self.k += 1;
        if self.finished() {
            self.path.push(g3(self.env.rocket(0).pos));
        }
    }
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct NnsimSpaceport {
    base: Base<RefCounted>,
    content: PathBuf,
    error: String,
    level: Option<Arc<SpaceLevel>>,
    setup: Option<SpaceSetup>,
    trainer: Option<SpaceTrainer>,
    trained_setup: Option<SpaceSetup>,
    ff: Option<FastForward>,
    solo: Option<Solo>,
    report: Option<SpaceExamReport>,
    history: Vec<SpaceRound>,
    last_path: Vec<[f32; 3]>,
    last_replay: Vec<f32>,
}

#[godot_api]
impl IRefCounted for NnsimSpaceport {
    fn init(base: Base<RefCounted>) -> Self {
        NnsimSpaceport {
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
        }
    }
}

impl NnsimSpaceport {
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

    /// Görünümdeki ortam: tek roketli iniş varsa o, yoksa eğitimin ortamı
    fn view_env(&self) -> Option<&RocketEnv> {
        if let Some(s) = &self.solo {
            return Some(&s.env);
        }
        self.trainer.as_ref().map(|t| &t.env)
    }

    fn clamp_i(env: &RocketEnv, i: i64) -> usize {
        (i.max(0) as usize).min(env.num_agents().saturating_sub(1))
    }

    /// Beyin ve `i`. roketin şu anki gözlemi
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

    fn setup_from_json(&self, text: &str) -> Result<SpaceSetup, String> {
        let lvl = self.level.as_ref().ok_or("seviye yüklenmedi")?;
        let s: SpaceSetup = serde_json::from_str(text).map_err(|e| e.to_string())?;
        lvl.check_setup(&s)?;
        Ok(s)
    }
}

#[godot_api]
impl NnsimSpaceport {
    #[func]
    fn set_content_dir(&mut self, path: GString) {
        self.content = PathBuf::from(path.to_string());
    }

    #[func]
    fn last_error(&self) -> GString {
        gs(&self.error)
    }

    /// Bütün Uzay Üssü seviyelerinin tanımları (numara sırasıyla)
    #[func]
    fn levels_json(&mut self) -> GString {
        let mut out = Vec::new();
        for id in list_space_levels(&self.content) {
            match SpaceLevel::load(&self.content, &id) {
                Ok(l) => out.push(json!({"id": id, "def": l.def})),
                Err(e) => self.error = e,
            }
        }
        gs(&serde_json::Value::Array(out).to_string())
    }

    #[func]
    fn load_level(&mut self, id: GString) -> bool {
        self.reset_training();
        match SpaceLevel::load(&self.content, &id.to_string()) {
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

    /// İniş sahasının düzeni: deneme süresi, görünüm, gezegen ("ay" ya da "mars"; eğitimde "ikisi"
    /// olabilir), yerçekimi, iniş alanının yarıçapı, başlangıç (sınavda sabit; eğitimde aralığın
    /// ortası) ve roketin ağırlık merkezinin ayak tabanından yüksekliği
    #[func]
    fn site_json(&self, exam: bool) -> GString {
        let Some(l) = &self.level else { return gs("{}") };
        let setup = self.setup.clone().unwrap_or_else(|| l.def.garage.clone());
        let flight = if exam { Descent::Exam } else { Descent::Practice };
        let mut env = RocketEnv::new(l.env_config(&setup, flight), 1);
        env.reset(&[if exam { l.def.exam_seed } else { 0 }]);
        let planet = if exam { l.def.exam_planet.clone() } else { l.training_planets_id(&setup) };
        let s = &l.def.start;
        gs(&json!({
            "episode_s": l.def.episode_s,
            "look": l.def.look,
            "planet": planet,
            "gravity": env.params(0).gravity,
            "pad_radius": l.def.pad_radius,
            "start": g3(env.rocket(0).pos),
            "start_alt": if exam { l.def.exam_start.pos[2] } else { 0.5 * (s.alt[0] + s.alt[1]) },
            "start_offset": s.offset,
            "leg_drop": env.params(0).leg_drop,
            "fuel_kg": env.rocket(0).fuel,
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

    /// Kurulumun özeti: nöron, giriş ve çıkış sayısı, keşif gürültüsü, öğrenme hızı, ufuk, denetim kipi,
    /// sensörler, eğitimin gezegeni, hata
    #[func]
    fn cost_json(&self, text: GString) -> GString {
        let Some(lvl) = &self.level else { return gs("{}") };
        let l = &lvl.def.limits;
        match serde_json::from_str::<SpaceSetup>(&text.to_string()) {
            Ok(s) => {
                let cfg = lvl.env_config(&s, Descent::Training);
                gs(&json!({
                    "neurons": s.neurons(),
                    "max_neurons": l.max_neurons,
                    "inputs": nnsim_envs::rocket_env::ROCKET_OBS,
                    "outputs": nnsim_envs::rocket_env::ROCKET_ACT,
                    "sigma": s.init_log_std().exp(),
                    "learning_rate": s.learning_rate(),
                    "gamma": s.gamma(),
                    "control": lvl.control_of(&s),
                    "velocity_sensor": cfg.velocity_sensor,
                    "gravity_sensor": cfg.gravity_sensor,
                    "planets": lvl.training_planets_id(&s),
                    "exam_planet": lvl.def.exam_planet,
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
        gs(&crate::reward_compile_json(nnsim_academy::compile_space_reward(&lvl, &setup, &src.to_string())))
    }

    /// Ödülün okuyabileceği alanlar: [{name, width, text}]
    #[func]
    fn reward_fields_json(&self) -> GString {
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            return gs("[]");
        };
        gs(&crate::reward_fields_json(&self.content, "uzay", nnsim_academy::space_reward_fields(&lvl, &setup)))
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
        match load_space_reward(&self.content, &lvl, &s) {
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
        let prog = match load_space_reward(&self.content, &lvl, &setup) {
            Ok(p) => p,
            Err(e) => {
                self.error = e;
                return false;
            }
        };
        self.trainer = Some(SpaceTrainer::new(lvl, setup.clone(), prog, seed.max(0) as u64));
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

    /// İzleme kipi: `n` ortam adımı (her roket bir adım, 0,1 sn). Dönüş: bu çağrıda biten tur sayısı.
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

    /// Görünümdeki roket sayısı
    #[func]
    fn rocket_count(&self) -> i64 {
        self.view_env().map_or(0, |e| e.num_agents() as i64)
    }

    /// Bütün roketlerin pozu: roket başına 15 sayı (kare biçimi dosyanın başında)
    #[func]
    fn poses(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * FRAME);
        for i in 0..env.num_agents() {
            pose_frame(env, i, &mut out);
        }
        pf32(&out)
    }

    /// Roketlerin durumu: roket başına 6 sayı [deneme sürüyor, ayakların yerden yüksekliği (m), hız
    /// (m/s), kalan yakıt (0–1), gezegen (0 Ay, 1 Mars), iniş alanına yatay uzaklık (m)]
    #[func]
    fn rocket_states(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * 6);
        for i in 0..env.num_agents() {
            out.extend_from_slice(&[
                if env.is_alive(i) { 1.0 } else { 0.0 },
                env.altitude(i),
                env.rocket(i).vel.length(),
                env.fuel_fraction(i),
                if env.planet(i).id() == "mars" { 1.0 } else { 0.0 },
                env.pad_distance(i),
            ]);
        }
        pf32(&out)
    }

    /// Her roketin en son biten denemesi: roket başına 5 sayı [bitiş (1 indi, 2 ayak kırıldı, 3 gövde
    /// yere vurdu, 4 devrildi, 5 kayboldu, 6 süre doldu), biten deneme sayısı, x, y, z (Godot; ağırlık
    /// merkezinin son yeri)]. Sayı artınca yeni bir deneme bitmiştir.
    #[func]
    fn last_ends(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * 5);
        for i in 0..env.num_agents() {
            let e = env.last_end(i);
            out.push(e.end.code() as f32);
            out.push(e.count as f32);
            out.extend_from_slice(&[e.pos[0], e.pos[2], -e.pos[1]]);
        }
        pf32(&out)
    }

    /// Öne çıkan roket: denemesi süren roketler içinde inişe en yakın olan (yükseklik + uzaklık en az)
    #[func]
    fn leader(&self) -> i64 {
        let Some(env) = self.view_env() else { return 0 };
        let mut best = 0;
        let mut key = f32::INFINITY;
        for i in 0..env.num_agents() {
            if !env.alive()[i] {
                continue;
            }
            let k = env.altitude(i).max(0.0) + env.pad_distance(i);
            if k < key {
                key = k;
                best = i;
            }
        }
        best as i64
    }

    /// Son deneme inişinin (ya da süren tek roketli inişin) yolu (0,2 sn'de bir nokta)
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

    /// Son deneme inişinin görüntü kaydı: kare başına 15 sayı (roket pozu); kareler arası süre
    /// `replay_dt`. Hızlı ileri sürerken her `ff_poll` en yeni deneme inişini getirir.
    #[func]
    fn replay(&self) -> PackedFloat32Array {
        pf32(&self.last_replay)
    }

    #[func]
    fn replay_dt(&self) -> f64 {
        nnsim_envs::RocketEnvConfig::default().dt as f64
    }

    /// Görünümdeki ortamın geçen süresi (ilk roketin denemesi)
    #[func]
    fn view_time_s(&self) -> f64 {
        self.view_env().map_or(0.0, |e| e.time_s(0) as f64)
    }

    /// `i`. roketin göstergeleri
    #[func]
    fn rocket_state_json(&self, i: i64) -> GString {
        let Some(env) = self.view_env() else { return gs("{}") };
        let i = Self::clamp_i(env, i);
        let s = env.rocket(i);
        let p = env.params(i);
        let log = env.log(i);
        let end = if env.is_alive(i) { "" } else { env.end_reason(i).id() };
        gs(&json!({
            "time": env.time_s(i),
            "alive": env.is_alive(i),
            "end": end,
            "end_label": space_end_label(end),
            "altitude": env.altitude(i),
            "vertical_speed": s.vel.z,
            "horizontal_speed": (s.vel.x * s.vel.x + s.vel.y * s.vel.y).sqrt(),
            "pad_distance": env.pad_distance(i),
            "on_pad": env.on_pad(i),
            "tilt_deg": s.tilt().to_degrees(),
            "fuel_pct": 100.0 * env.fuel_fraction(i),
            "fuel_kg": s.fuel,
            "mass_kg": s.mass(p),
            "throttle": s.engine,
            "gimbal": s.gimbal,
            "rcs": s.rcs,
            "legs_down": env.legs_down(i),
            "touchdowns": log.touchdowns,
            "touchdown_speed": log.first_impact,
            "max_impact": log.max_impact,
            "hover_s": log.hover_s,
            "planet": env.planet(i).id(),
            "gravity": p.gravity,
            "hover_throttle": p.hover_throttle(s.fuel),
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

    /// Hızlı ileriden biten turları alır (ve en yeni deneme inişinin kaydını); iş bittiyse eğiticiyi
    /// geri alır. Yeni tur sayısı döner.
    #[func]
    fn ff_poll(&mut self) -> i64 {
        let Some(ff) = &self.ff else { return 0 };
        let new: Vec<SpaceRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
        let k = new.len() as i64;
        if let Some((path, replay)) = ff.latest.lock().unwrap().take() {
            self.last_path = path;
            self.last_replay = replay;
        }
        self.history.extend(new);
        if ff.handle.is_finished() {
            let ff = self.ff.take().unwrap();
            if let Ok(t) = ff.handle.join() {
                let rest: Vec<SpaceRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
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

    /// `which` 0: sınav (sınavın gezegeni, sabit başlangıç), 1: deneme (eğitim koşulları, ilk deneme
    /// inişinin tohumu). En iyi beyin iner.
    #[func]
    fn exam_begin(&mut self, which: i64) -> bool {
        let (Some(lvl), Some(t)) = (self.level.clone(), self.trainer.as_ref()) else {
            self.error = "önce eğitim gerekli".into();
            return false;
        };
        let setup = self.trained_setup.clone().unwrap_or_else(|| t.setup.clone());
        let exam = which == 0;
        let flight = if exam { Descent::Exam } else { Descent::Practice };
        let mut env = RocketEnv::new(lvl.env_config(&setup, flight), 1);
        let seed = if exam { lvl.def.exam_seed } else { t.practice_seed(0) };
        env.reset(&[seed]);
        let od = env.spec().obs_dim;
        let ad = env.spec().act_dim;
        self.report = None;
        self.solo = Some(Solo {
            env,
            track: Some(DescentTrack::new(false)),
            mlp: t.ppo.actor.clone(),
            params: t.exam_params().to_vec(),
            obs: vec![0.0; od],
            act: vec![0.0; ad],
            scratch: vec![0.0; t.ppo.actor.scratch_len()],
            path: Vec::new(),
            k: 0,
            kind: if exam { "exam" } else { "test" },
            best_round: t.best.as_ref().map_or(0, |b| b.1),
        });
        true
    }

    /// Tek roketli inişi `n` adım ilerletir. İniş sürüyorsa `true`.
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
        let mut eval = track.finish(&s.env, nnsim_academy::SpaceEval::default());
        eval.path = s.path.clone();
        eval.rounds_used = self.history.len() as u32;
        // Seviyede ikinci sınav varsa aynı beyin öteki gezegende de iner (yalnızca sınavda)
        if s.kind == "exam" {
            nnsim_academy::add_also_exam(&lvl, &setup, &s.mlp, &s.params, &mut eval);
        }
        let rep = grade_space(&lvl, &setup, eval, s.best_round);
        let text = report_json(&rep);
        self.report = Some(rep);
        gs(&text)
    }

    #[func]
    fn solo_end(&mut self) {
        self.solo = None;
    }

    // ------------------------------------------------------------- beyin

    /// `i`. roketin son kararı (−1…1): gaz, yanal komut x ve y (denetim kipine göre yalpa açısı ya da
    /// istenen eğim)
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

fn report_json(r: &SpaceExamReport) -> String {
    json!({
        "stars": r.stars,
        "star_ok": r.star_ok,
        "hint": r.hint,
        "hint_observe": r.hint_observe,
        "hint_question": r.hint_question,
        "hint_when": r.hint_when,
        "best_round": r.best_round,
        "eval": r.eval,
        "end_label": space_end_label(&r.eval.end),
    })
    .to_string()
}
