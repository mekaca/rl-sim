//! Uçak Akademisi'nin Godot sınıfı: `NnsimAirfield`.
//!
//! Akış Uçuş Akademisi'ndekiyle (`NnsimHangar`) aynı: seviye seç (`load_level`) → garaj
//! (`set_setup_json`, `cost_json`) → eğitim (`start_training`; izleme kipi `live_step`, Hızlı ileri
//! `fast_forward` arka plan iş parçacığında) → sınav (`exam_begin`, `solo_step` ile gerçek zamanlı
//! uçuş, `exam_report_json` ile yıldızlar). Öğrenme yöntemi PPO: bir "tur" bir güncellemedir (her
//! uçak 128 adım, 5,12 sn uçar). Yöntem adları `NnsimHangar` ile mümkün olduğunca aynı.
//!
//! Koordinatlar Godot ekseninde: çekirdeğin (x, y, z yukarı) noktası Godot'ta (x, z, −y) olur.
//! Uçak pozu: konum, gövdenin ileri ve yukarı yönleri (modelin +X'i ve +Y'si; sağ = ileri × yukarı),
//! hayatta mı, motor gücü, varılan rota noktası, kumanda yüzeyleri (irtifa dümeni, kanatçık,
//! istikamet dümeni; −1…1) ve tekerleklerin yere değip değmediği.

use crate::{gs, pf32, pi32};
use godot::prelude::*;
use nnsim_academy::ucak::{finish_plane_eval, plane_end_label, Flight, Track};
use nnsim_academy::{grade_plane, list_plane_levels, load_plane_reward, PlaneExamReport, PlaneLevel, PlaneRound, PlaneSetup, PlaneTrainer};
use nnsim_core::BatchEnv;
use nnsim_envs::PlaneEnv;
use nnsim_nn::Mlp;
use nnsim_physics::math3d::V3;
use serde_json::json;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;

/// Pozun öğe sayısı: konum (3), ileri (3), yukarı (3), hayatta, motor, rota noktası, irtifa dümeni,
/// kanatçık, istikamet dümeni, yerde
const POSE: usize = 16;

fn g3(v: V3) -> [f32; 3] {
    [v.x, v.z, -v.y]
}

struct FastForward {
    handle: JoinHandle<PlaneTrainer>,
    done: Arc<AtomicU32>,
    total: u32,
    cancel: Arc<AtomicBool>,
    rounds: Arc<Mutex<Vec<PlaneRound>>>,
}

/// Tek uçaklı uçuş: sınav (en iyi beyin) ya da deneme
struct Solo {
    env: PlaneEnv,
    track: Track,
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
            let p = self.env.plane(0).pos;
            self.path.push([p.x, p.y, p.z]);
        }
        self.env.observations(&mut self.obs);
        self.mlp.forward(&self.params, &self.obs, &mut self.scratch, &mut self.act);
        self.env.step(&self.act);
        self.track.update(&self.env);
        self.k += 1;
        if self.finished() {
            let p = self.env.plane(0).pos;
            self.path.push([p.x, p.y, p.z]);
        }
    }
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct NnsimAirfield {
    base: Base<RefCounted>,
    content: PathBuf,
    error: String,
    level: Option<Arc<PlaneLevel>>,
    setup: Option<PlaneSetup>,
    trainer: Option<PlaneTrainer>,
    trained_setup: Option<PlaneSetup>,
    ff: Option<FastForward>,
    solo: Option<Solo>,
    report: Option<PlaneExamReport>,
    history: Vec<PlaneRound>,
    last_path: Vec<[f32; 3]>,
}

#[godot_api]
impl IRefCounted for NnsimAirfield {
    fn init(base: Base<RefCounted>) -> Self {
        NnsimAirfield {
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
        }
    }
}

impl NnsimAirfield {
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
    }

    /// Görünümdeki ortam: tek uçaklı uçuş varsa o, yoksa eğitimin ortamı
    fn view_env(&self) -> Option<&PlaneEnv> {
        if let Some(s) = &self.solo {
            return Some(&s.env);
        }
        self.trainer.as_ref().map(|t| &t.env)
    }

    fn clamp_i(env: &PlaneEnv, i: i64) -> usize {
        (i.max(0) as usize).min(env.num_agents().saturating_sub(1))
    }

    fn pose_of(env: &PlaneEnv, i: usize, out: &mut Vec<f32>) {
        let s = env.plane(i);
        let a = env.last_action(i);
        out.extend_from_slice(&g3(s.pos));
        out.extend_from_slice(&g3(s.rot.rotate(V3::new(1.0, 0.0, 0.0))));
        out.extend_from_slice(&g3(s.rot.rotate(V3::new(0.0, 0.0, 1.0))));
        out.push(if env.alive()[i] { 1.0 } else { 0.0 });
        out.push(s.engine);
        out.push(env.waypoints_reached(i) as f32);
        out.extend_from_slice(&[a[0], a[1], a[2]]);
        out.push(if env.wheels_on_ground(i) > 0 { 1.0 } else { 0.0 });
    }

    /// Beyin ve `i`. uçağın şu anki gözlemi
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

    fn setup_from_json(&self, text: &str) -> Result<PlaneSetup, String> {
        let lvl = self.level.as_ref().ok_or("seviye yüklenmedi")?;
        let s: PlaneSetup = serde_json::from_str(text).map_err(|e| e.to_string())?;
        lvl.check_setup(&s)?;
        Ok(s)
    }
}

#[godot_api]
impl NnsimAirfield {
    #[func]
    fn set_content_dir(&mut self, path: GString) {
        self.content = PathBuf::from(path.to_string());
    }

    #[func]
    fn last_error(&self) -> GString {
        gs(&self.error)
    }

    /// Bütün uçak seviyelerinin tanımları (numara sırasıyla)
    #[func]
    fn levels_json(&mut self) -> GString {
        let mut out = Vec::new();
        for id in list_plane_levels(&self.content) {
            match PlaneLevel::load(&self.content, &id) {
                Ok(l) => out.push(json!({"id": id, "def": l.def})),
                Err(e) => self.error = e,
            }
        }
        gs(&serde_json::Value::Array(out).to_string())
    }

    #[func]
    fn load_level(&mut self, id: GString) -> bool {
        self.reset_training();
        match PlaneLevel::load(&self.content, &id.to_string()) {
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

    /// Rotanın geometrisi (Godot ekseninde): pist (başı, sonu, yönü, genişliği), rota noktaları ve
    /// yarıçapları, iniş görevinde nişan noktası, süzülüş açısı ve yaklaşmanın başı. `exam` doğruysa
    /// sınav rotası ve sınav yaklaşması.
    #[func]
    fn route_json(&self, exam: bool) -> GString {
        let Some(l) = &self.level else { return gs("{}") };
        let r = if exam { &l.exam_route } else { &l.route };
        let setup = self.setup.clone().unwrap_or_else(|| l.def.garage.clone());
        let cfg = l.env_config_for(&setup, if exam { Flight::Exam } else { Flight::Practice });
        let rest = cfg.plane.rest_height;
        let start = r.runway_point(0.0, 0.0);
        let end = r.runway_point(r.runway_length, 0.0);
        let landing = cfg.landing.as_ref().map(|ld| {
            // Yaklaşmanın başı: inişte uçağın başladığı yer, meydan turunda süzülüş yolunun aynı uzaklığı
            let start = if cfg.circuit.is_some() {
                r.runway_point(ld.aim_m - ld.start_dist, rest + ld.start_dist * ld.glide.tan())
            } else {
                PlaneEnv::new(if exam { l.exam_route.clone() } else { l.route.clone() }, cfg.clone(), 1).plane(0).pos
            };
            json!({
                "aim": g3(r.runway_point(ld.aim_m, 0.0)),
                "aim_m": ld.aim_m,
                "glide_deg": ld.glide.to_degrees(),
                "start": g3(start),
                "start_dist": ld.start_dist,
                "speed": ld.start_speed,
            })
        });
        let wps: Vec<_> = r.waypoints.iter().map(|w| g3(*w)).collect();
        gs(&json!({
            "name": r.name,
            "task": l.def.task,
            "runway": {
                "start": g3(start),
                "end": g3(end),
                "heading": r.runway_heading,
                "yaw": r.runway_heading,
                "length": r.runway_length,
                "width": r.runway_width,
            },
            "waypoints": wps,
            "radius": r.radius,
            "finish_waypoints": l.def.finish_waypoints,
            "landing": landing,
            // Meydan turu: önce rota noktaları, sonra aynı piste iniş
            "circuit": cfg.circuit.is_some(),
            "stray_m": cfg.circuit.as_ref().map(|c| c.stray_m),
            "rest_height": rest,
            "look": l.def.look,
            "wind": l.def.wind.is_some() || l.def.exam_wind.is_some(),
            "exam_wind": l.def.exam_wind.as_ref().map(|w| json!({"mean": [w.mean[0], 0.0, -w.mean[1]], "gust": w.gust})),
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

    /// Kurulumun bütçesi: nöron sayısı, ağın giriş sayısı, hata
    #[func]
    fn cost_json(&self, text: GString) -> GString {
        let Some(lvl) = &self.level else { return gs("{}") };
        let l = &lvl.def.limits;
        match serde_json::from_str::<PlaneSetup>(&text.to_string()) {
            Ok(s) => gs(&json!({
                "neurons": s.neurons(),
                "max_neurons": l.max_neurons,
                "inputs": lvl.obs_dim(&s),
                "starts": s.start_shares(),
                "sigma": s.init_log_std().exp(),
                "learning_rate": s.learning_rate(),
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
        gs(&crate::reward_compile_json(nnsim_academy::compile_plane_reward(&lvl, &setup, &src.to_string())))
    }

    /// Ödülün okuyabileceği alanlar: [{name, width, text}]
    #[func]
    fn reward_fields_json(&self) -> GString {
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            return gs("[]");
        };
        gs(&crate::reward_fields_json(&self.content, "ucak", nnsim_academy::plane_reward_fields(&lvl, &setup)))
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
        match load_plane_reward(&self.content, &lvl, &s) {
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
        let prog = match load_plane_reward(&self.content, &lvl, &setup) {
            Ok(p) => p,
            Err(e) => {
                self.error = e;
                return false;
            }
        };
        self.trainer = Some(PlaneTrainer::new(lvl, setup.clone(), prog, seed.max(0) as u64));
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

    /// İzleme kipi: `n` ortam adımı (her uçak bir adım, 0,04 sn). Dönüş: bu çağrıda biten tur sayısı.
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

    /// Şimdiki keşif gürültüsü σ (eylem başına ortalama)
    #[func]
    fn exploration(&self) -> f64 {
        self.trainer.as_ref().map_or(0.0, |t| t.exploration_sigma() as f64)
    }

    /// Görünümdeki uçak sayısı
    #[func]
    fn plane_count(&self) -> i64 {
        self.view_env().map_or(0, |e| e.num_agents() as i64)
    }

    /// Bütün uçakların pozu: uçak başına 16 sayı (konum, ileri, yukarı, hayatta, motor, rota noktası,
    /// irtifa dümeni, kanatçık, istikamet dümeni, yerde)
    #[func]
    fn poses(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * POSE);
        for i in 0..env.num_agents() {
            Self::pose_of(env, i, &mut out);
        }
        pf32(&out)
    }

    /// Her uçağın en son biten denemesi: uçak başına 5 sayı [bitiş kodu, biten deneme sayısı, x, y, z]
    /// (Godot ekseninde bittiği yer). Kodlar: 0 yok, 1 burnu yere vurdu, 2 kanat ucu, 3 sert iniş,
    /// 4 rotadan uzaklaştı, 5 pistten çıktı, 6 süre doldu, 7 rotayı bitirdi, 8 indi ve durdu. Eğitimde
    /// biten uçak hemen yeniden başladığı için kaza ya da iniş yerini görünüm buradan çizer; sayı
    /// arttığında yeni bir bitiş olmuştur.
    #[func]
    fn last_ends(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let mut out = Vec::with_capacity(env.num_agents() * 5);
        for i in 0..env.num_agents() {
            let e = env.last_end(i);
            out.push(e.end.code() as f32);
            out.push(e.count as f32);
            out.extend_from_slice(&g3(e.pos));
        }
        pf32(&out)
    }

    /// Öne çıkan uçak: rotada en çok noktaya varan (eşitlikte hedefe en yakın); inişte hedefe en
    /// yakın hayattaki uçak
    #[func]
    fn leader(&self) -> i64 {
        let Some(env) = self.view_env() else { return 0 };
        let mut best = 0;
        let mut key = (-1i64, f32::INFINITY);
        for i in 0..env.num_agents() {
            if !env.alive()[i] {
                continue;
            }
            let g = env.waypoints_reached(i) as i64;
            let d = env.plane(i).pos.sub(env.target(i)).length();
            if g > key.0 || (g == key.0 && d < key.1) {
                key = (g, d);
                best = i;
            }
        }
        best as i64
    }

    /// `i`. uçağın sıradaki rota noktası
    #[func]
    fn next_waypoint(&self, i: i64) -> i64 {
        let Some(env) = self.view_env() else { return 0 };
        env.next_waypoint(Self::clamp_i(env, i)) as i64
    }

    /// Son deneme uçuşunun (ya da süren tek uçaklı uçuşun) yolu (Godot ekseninde; 0,2 sn'de bir nokta).
    /// Hızlı ileri sürerken de her `ff_poll` en yeni deneme uçuşunun yolunu getirir.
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

    /// Görünümdeki ortamın geçen süresi (ilk uçağın denemesi)
    #[func]
    fn view_time_s(&self) -> f64 {
        self.view_env().map_or(0.0, |e| e.time_s(0) as f64)
    }

    /// `i`. uçağın göstergeleri: süre, rota noktası, bitiş, hava hızı, yer hızı, irtifa, dikey hız,
    /// yunuslama, yatış, yön (derece), motor, yerde mi, kalkış, teker koyma, süzülüş ve eksen sapması,
    /// rüzgâr
    #[func]
    fn plane_state_json(&self, i: i64) -> GString {
        let Some(env) = self.view_env() else { return gs("{}") };
        let i = Self::clamp_i(env, i);
        let s = env.plane(i);
        let f = env.fields();
        let get = |name: &str| f.index(name).map_or(0.0, |k| f.get(k)[i]);
        let end = env.end_reason(i).id();
        let wind = env.wind(i);
        gs(&json!({
            "time": env.time_s(i),
            "waypoints": env.waypoints_reached(i),
            "next": env.next_waypoint(i),
            "on_final": env.on_final(i),
            "alive": env.alive()[i],
            "end": end,
            "end_label": plane_end_label(end),
            "airspeed": get("airspeed"),
            "ground_speed": get("ground_speed"),
            "altitude": get("altitude"),
            "vertical_speed": s.vel.z,
            "pitch": s.rot.pitch().to_degrees(),
            "roll": s.rot.roll().to_degrees(),
            "heading": (90.0 - s.rot.yaw().to_degrees()).rem_euclid(360.0),
            "engine": s.engine,
            "on_ground": env.wheels_on_ground(i) > 0,
            "wheels": env.wheels_on_ground(i),
            "stalled": get("stalled") > 0.5,
            "liftoff": env.liftoff_time(i),
            "touchdown_sink": env.touchdown(i).map(|t| t.1),
            "glide_error": get("glide_error"),
            "centerline": get("centerline"),
            "aim_distance": get("aim_distance"),
            "target_distance": get("waypoint_distance"),
            "wind": g3(wind),
            "wind_speed": wind.length(),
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
        let new: Vec<PlaneRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
        let k = new.len() as i64;
        // Hızlı ileride görünüm en yeni deneme uçuşunun yolunu (ghost) oynatabilsin
        if let Some(r) = new.last() {
            self.last_path = r.eval.path.clone();
        }
        self.history.extend(new);
        if ff.handle.is_finished() {
            let ff = self.ff.take().unwrap();
            if let Ok(t) = ff.handle.join() {
                let rest: Vec<PlaneRound> = std::mem::take(&mut *ff.rounds.lock().unwrap());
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

    /// `which` 0: sınav (sınav rotası, sınav yaklaşması ve rüzgârı), 1: deneme (eğitim rotası ve
    /// rüzgârı, baştan). En iyi beyin uçar.
    #[func]
    fn exam_begin(&mut self, which: i64) -> bool {
        let (Some(lvl), Some(t)) = (self.level.clone(), self.trainer.as_ref()) else {
            self.error = "önce eğitim gerekli".into();
            return false;
        };
        let setup = self.trained_setup.clone().unwrap_or_else(|| t.setup.clone());
        let exam = which == 0;
        let route = if exam { lvl.exam_route.clone() } else { lvl.route.clone() };
        let flight = if exam { Flight::Exam } else { Flight::Practice };
        let mut env = PlaneEnv::new(route, lvl.env_config_for(&setup, flight), 1);
        let seed = if exam { lvl.def.exam_seed } else { t.seed ^ 0x5EED };
        env.reset(&[seed]);
        let od = env.spec().obs_dim;
        let track = Track::new(&env);
        self.report = None;
        self.solo = Some(Solo {
            env,
            track,
            mlp: t.ppo.actor.clone(),
            params: t.exam_params().to_vec(),
            obs: vec![0.0; od],
            act: vec![0.0; 4],
            scratch: vec![0.0; t.ppo.actor.scratch_len()],
            path: Vec::new(),
            k: 0,
            kind: if exam { "exam" } else { "test" },
            best_round: t.best.as_ref().map_or(0, |b| b.1),
        });
        true
    }

    /// Tek uçaklı uçuşu `n` adım ilerletir. Uçuş sürüyorsa `true`.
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
        let eval = nnsim_academy::PlaneEval {
            path: s.path.clone(),
            ..Default::default()
        };
        let mut eval = finish_plane_eval(&s.env, &s.track, eval);
        eval.rounds_used = self.history.len() as u32;
        let rep = grade_plane(&lvl, &setup, eval, s.best_round);
        let text = report_json(&rep);
        self.report = Some(rep);
        gs(&text)
    }

    #[func]
    fn solo_end(&mut self) {
        self.solo = None;
    }

    // ------------------------------------------------------------- beyin

    /// `i`. uçağın son kararı: [irtifa dümeni, kanatçık, istikamet dümeni, gaz], −1…1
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

    /// `i`. uçağın şu anki rüzgârı (Godot ekseninde, m/s)
    #[func]
    fn wind(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        pf32(&g3(env.wind(Self::clamp_i(env, i))))
    }

    /// `i`. uçağın pusulası: sıradaki hedefin (rota noktası ya da nişan noktası) gövde eksenindeki
    /// yönü ve uzaklığı [x ileri, y sol, z yukarı, m]
    #[func]
    fn beacon(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let i = Self::clamp_i(env, i);
        let s = env.plane(i);
        let d = env.target(i).sub(s.pos);
        let b = s.rot.inverse_rotate(d);
        pf32(&[b.x, b.y, b.z, d.length()])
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

fn report_json(r: &PlaneExamReport) -> String {
    json!({
        "stars": r.stars,
        "star_ok": r.star_ok,
        "hint": r.hint,
        "hint_observe": r.hint_observe,
        "hint_question": r.hint_question,
        "hint_when": r.hint_when,
        "best_round": r.best_round,
        "eval": r.eval,
        "end_label": plane_end_label(&r.eval.end),
    })
    .to_string()
}
