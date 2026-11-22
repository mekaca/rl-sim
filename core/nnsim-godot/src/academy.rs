//! Sürüş Akademisi'nin Godot sınıfı: `NnsimAcademy`.
//!
//! Akış: seviye seç (`load_level`) → garajda kurulum (`set_setup_json`, `cost_json`) → eğitim
//! (`start_training`; izleme kipi `live_begin`/`live_step`, Hızlı ileri `fast_forward` arka plan
//! iş parçacığında) → sınav (`exam_begin` ile gerçek zamanlı sürüş, `exam_report_json` ile
//! yıldızlar) ve "Ajan ol" (`manual_begin`, `manual_step`: oyuncu yalnızca sensörlerle sürer).
//!
//! Görünüm her zaman tek bir ortamı gösterir: tek arabalı sürüş (sınav ya da Ajan ol) varsa o,
//! yoksa izlenen neslin ortamı. `cars`, `walkers`, `world_json`, sensör ve beyin yöntemleri bu
//! ortamdan okur. Karmaşık veriler JSON metni, sayı dizileri paketli dizi olarak gider.

use crate::{gs, pf32, pi32};
use godot::prelude::*;
use nnsim_academy::{full_exam, list_levels, load_reward, load_setup_reward, ExamReport, GenSummary, Level, LiveGen, Setup, Trainer};
use nnsim_core::BatchEnv;
use nnsim_envs::{CarEnv, Track};
use nnsim_nn::Mlp;
use serde_json::json;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;

/// Arka planda koşan Hızlı ileri
struct FastForward {
    handle: JoinHandle<Trainer>,
    done: Arc<AtomicU32>,
    total: u32,
    cancel: Arc<AtomicBool>,
    summaries: Arc<Mutex<Vec<GenSummary>>>,
}

/// Tek arabalı sürüş: sınav (eğitilmiş beyin) ya da Ajan ol (oyuncu sürer)
struct Solo {
    env: CarEnv,
    mlp: Mlp,
    genome: Option<Vec<f32>>,
    obs: Vec<f32>,
    act: [f32; 2],
    scratch: Vec<f32>,
    xs: Vec<f32>,
    ys: Vec<f32>,
    k: u32,
    /// "exam", "test" ya da "manual"
    kind: &'static str,
    name: String,
}

impl Solo {
    fn finished(&self) -> bool {
        !self.env.alive()[0] || self.env.lap_time(0).is_some()
    }

    /// `exam_run` ile adım adım aynı döngü: sınavın görüntüsü ile sonucu aynıdır.
    fn step(&mut self, manual: Option<[f32; 2]>) {
        if self.finished() {
            return;
        }
        if self.k % 3 == 0 {
            let c = self.env.car_state(0);
            self.xs.push(c.x);
            self.ys.push(c.y);
        }
        self.env.observations(&mut self.obs);
        match (&self.genome, manual) {
            (Some(g), _) => self.mlp.forward(g, &self.obs, &mut self.scratch, &mut self.act),
            (None, Some(a)) => self.act = a,
            (None, None) => self.act = [0.0, 0.0],
        }
        self.env.step(&self.act);
        self.k += 1;
    }
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct NnsimAcademy {
    base: Base<RefCounted>,
    content: PathBuf,
    error: String,
    level: Option<Arc<Level>>,
    /// Garajdaki kurulum
    setup: Option<Setup>,
    trainer: Option<Trainer>,
    /// Eğitimin kurulumu (eğitim sürerken garaj değişse de sınav bununla yapılır)
    trained_setup: Option<Setup>,
    live: Option<LiveGen>,
    ff: Option<FastForward>,
    solo: Option<Solo>,
    report: Option<ExamReport>,
    /// Biten nesillerin özetleri (Hızlı ileri sürerken de okunabilsin diye ayrı tutulur)
    history: Vec<GenSummary>,
    /// Sınav sırasında kullanılan nesil sayısı
    best_gen: u32,
}

#[godot_api]
impl IRefCounted for NnsimAcademy {
    fn init(base: Base<RefCounted>) -> Self {
        NnsimAcademy {
            base,
            content: PathBuf::from("content"),
            error: String::new(),
            level: None,
            setup: None,
            trainer: None,
            trained_setup: None,
            live: None,
            ff: None,
            solo: None,
            report: None,
            history: Vec::new(),
            best_gen: 0,
        }
    }
}

fn pv2(pts: impl Iterator<Item = (f32, f32)>) -> PackedVector2Array {
    let mut a = PackedVector2Array::new();
    for (x, y) in pts {
        a.push(Vector2::new(x, y));
    }
    a
}

impl NnsimAcademy {
    fn fail(&mut self, e: impl Into<String>) -> bool {
        self.error = e.into();
        false
    }

    /// Görünümdeki ortam: tek arabalı sürüş, yoksa izlenen nesil
    fn view_env(&self) -> Option<&CarEnv> {
        if let Some(s) = &self.solo {
            return Some(&s.env);
        }
        self.live.as_ref().map(|l| &l.env)
    }

    /// Görünümdeki pist
    fn view_track(&self) -> Option<&Track> {
        if let Some(s) = &self.solo {
            return Some(s.env.track());
        }
        self.level.as_ref().map(|l| l.track.as_ref())
    }

    /// Görünümdeki zaman (s): yayaların konumu buna göre
    fn view_time(&self) -> f32 {
        if let Some(s) = &self.solo {
            return s.k as f32 * s.env.config().dt;
        }
        self.live.as_ref().map_or(0.0, |l| l.step as f32 * l.env.config().dt)
    }

    /// Hızlı ileri sürüyorsa durdurup eğiticiyi geri alır.
    fn stop_ff(&mut self) {
        if let Some(ff) = self.ff.take() {
            ff.cancel.store(true, Ordering::Relaxed);
            if let Ok(t) = ff.handle.join() {
                self.trainer = Some(t);
            }
            self.drain(&ff.summaries);
        }
    }

    fn drain(&mut self, summaries: &Arc<Mutex<Vec<GenSummary>>>) -> usize {
        let mut v = summaries.lock().unwrap();
        let n = v.len();
        self.history.append(&mut v);
        n
    }

    fn reset_training(&mut self) {
        self.stop_ff();
        self.trainer = None;
        self.trained_setup = None;
        self.live = None;
        self.solo = None;
        self.report = None;
        self.history.clear();
        self.best_gen = 0;
    }

    /// Beynin ağırlıkları ve gözlemi (görünümdeki `i`. araba)
    fn brain_input(&self, i: usize) -> Option<(&Mlp, Vec<f32>, Vec<f32>)> {
        if let Some(s) = &self.solo {
            let g = s.genome.as_ref()?;
            let mut obs = vec![0.0; s.env.spec().obs_dim];
            s.env.observations(&mut obs);
            return Some((&s.mlp, g.clone(), obs));
        }
        let live = self.live.as_ref()?;
        let t = self.trainer.as_ref()?;
        let n = live.env.num_agents();
        let i = i.min(n - 1);
        let od = live.env.spec().obs_dim;
        let mut all = vec![0.0; n * od];
        live.env.observations(&mut all);
        let d = t.mlp.param_count();
        Some((&t.mlp, t.ga.genomes()[i * d..(i + 1) * d].to_vec(), all[i * od..(i + 1) * od].to_vec()))
    }

    fn setup_from_json(&self, text: &str) -> Result<Setup, String> {
        let lvl = self.level.as_ref().ok_or("seviye yüklenmedi")?;
        let s: Setup = serde_json::from_str(text).map_err(|e| format!("kurulum okunamadı: {e}"))?;
        lvl.check_setup(&s)?;
        Ok(s)
    }
}

#[godot_api]
impl NnsimAcademy {
    #[func]
    fn set_content_dir(&mut self, path: GString) {
        self.content = PathBuf::from(path.to_string());
    }

    #[func]
    fn last_error(&self) -> GString {
        gs(&self.error)
    }

    /// Bütün seviyeler (harita için): [{def, track_length, obstacles, walkers}]
    #[func]
    fn levels_json(&mut self) -> GString {
        let mut out = Vec::new();
        for id in list_levels(&self.content) {
            match Level::load(&self.content, &id) {
                Ok(l) => {
                    let inst = l.world.as_ref().map(|w| w.instance(&l.track, l.def.exam_seed, l.def.episode_s));
                    out.push(json!({
                        "def": l.def,
                        "track_length": l.track.length,
                        "obstacles": inst.as_ref().map_or(0, |i| i.obstacles.len()),
                        "walkers": inst.as_ref().map_or(0, |i| i.walkers.len()),
                        "crosswalks": l.world.as_ref().map_or(0, |w| w.crosswalks.len()),
                    }));
                }
                Err(e) => self.error = e,
            }
        }
        gs(&serde_json::Value::Array(out).to_string())
    }

    /// Seviyeyi yükler; garaj seviyenin hazır kurulumuyla başlar.
    #[func]
    fn load_level(&mut self, id: GString) -> bool {
        self.reset_training();
        match Level::load(&self.content, &id.to_string()) {
            Ok(l) => {
                self.setup = Some(l.def.garage.clone());
                self.level = Some(Arc::new(l));
                true
            }
            Err(e) => self.fail(e),
        }
    }

    #[func]
    fn level_json(&self) -> GString {
        let Some(l) = &self.level else { return gs("{}") };
        gs(&json!({
            "def": l.def,
            "track_length": l.track.length,
            "track_width": l.track.width,
            "tests": l.tests.iter().map(|t| json!({"name": t.name, "track": t.track.name, "noise_scale": t.noise_scale})).collect::<Vec<_>>(),
        })
        .to_string())
    }

    // ------------------------------------------------------------- pist ve dünya

    #[func]
    fn track_left(&self) -> PackedVector2Array {
        self.view_track().map_or_else(PackedVector2Array::new, |t| pv2(t.left.iter().map(|p| (p.x, p.y))))
    }

    #[func]
    fn track_right(&self) -> PackedVector2Array {
        self.view_track().map_or_else(PackedVector2Array::new, |t| pv2(t.right.iter().map(|p| (p.x, p.y))))
    }

    #[func]
    fn track_center(&self) -> PackedVector2Array {
        self.view_track().map_or_else(PackedVector2Array::new, |t| pv2(t.center.iter().map(|p| (p.x, p.y))))
    }

    #[func]
    fn track_name(&self) -> GString {
        self.view_track().map_or_else(GString::new, |t| gs(&t.name))
    }

    #[func]
    fn track_length(&self) -> f64 {
        self.view_track().map_or(0.0, |t| t.length as f64)
    }

    /// Pist boyunca `s` metredeki konum ve yön: [x, y, tx, ty]
    #[func]
    fn track_pose(&self, s: f64) -> PackedFloat32Array {
        let Some(t) = self.view_track() else { return PackedFloat32Array::new() };
        let (p, tan, _) = t.pose_at(s as f32);
        pf32(&[p.x, p.y, tan.x, tan.y])
    }

    /// Görünümdeki dünyanın sabit nesneleri. `preview` doğruysa (brifing haritası) sınav
    /// dünyasından bir örnek: {obstacles: [{kind, x, y, angle, half_len, half_wid, height}],
    /// crosswalks: [{x, y, ax, ay, half_len}], sidewalk_m, zones: [...]}.
    #[func]
    fn world_json(&self, preview: bool) -> GString {
        let Some(lvl) = &self.level else { return gs("{}") };
        let (world, inst) = if !preview && self.view_env().is_some() {
            let env = self.view_env().unwrap();
            (env.world(), Some(env.world_instance(0).clone()))
        } else {
            let w = lvl.world.as_deref();
            (w, w.map(|w| w.instance(&lvl.track, lvl.def.exam_seed.wrapping_mul(0x9E37_79B9_7F4A_7C15), lvl.def.episode_s)))
        };
        let obstacles: Vec<_> = inst.as_ref().map_or(Vec::new(), |i| {
            i.obstacles
                .iter()
                .map(|o| {
                    json!({"kind": o.kind.id(), "x": o.pos.x, "y": o.pos.y, "angle": o.along.y.atan2(o.along.x),
                           "half_len": o.half_len, "half_wid": o.half_wid, "height": o.kind.height(), "s": o.s})
                })
                .collect()
        });
        let crosswalks: Vec<_> = world.map_or(Vec::new(), |w| {
            w.crosswalks
                .iter()
                .map(|c| json!({"x": c.center.x, "y": c.center.y, "ax": c.across.x, "ay": c.across.y, "half_len": c.half_len, "s": c.s}))
                .collect()
        });
        // Yeri değişen engellerin bölgeleri (brifing haritası için)
        let zones: Vec<_> = lvl.def.world.obstacles.iter().filter_map(|o| {
            o.zone.as_ref().map(|z| json!({"kind": o.kind.id(), "s": z.s, "d": z.d, "mirror": o.mirror, "count": o.count}))
        }).collect();
        gs(&json!({
            "obstacles": obstacles,
            "crosswalks": crosswalks,
            "sidewalk_m": world.map_or(0.0, |w| w.sidewalk_m),
            "zones": zones,
        })
        .to_string())
    }

    /// Görünümdeki `i`. arabanın dünyasında şu an görünen yayalar: [x, y, yön_x, yön_y, hız] × M.
    /// Hız, kaldırımda bekleyen yaya için 0, yürüyen ya da koşan yaya için m/s (yürüme
    /// animasyonu için). Zamanlı yayalar her arabada aynıdır; tepkili yayalar ise her arabaya kendi
    /// yaklaşmasında çıkar.
    #[func]
    fn walkers(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let i = (i.max(0) as usize).min(env.num_agents() - 1);
        let t = self.view_time();
        let mut v = Vec::new();
        for w in &env.world_instance(i).walkers {
            if let Some(q) = w.pos_at(t) {
                let moving = t >= w.t0 + w.wait;
                v.extend_from_slice(&[q.x, q.y, w.dir.x, w.dir.y, if moving { w.speed } else { 0.0 }]);
            }
        }
        pf32(&v)
    }

    // ------------------------------------------------------------- arabalar

    /// Görünümdeki arabalar: [x, y, yön, hız, hayatta, ilerleme(1 = tur), bitiş kodu] × N
    #[func]
    fn cars(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let n = env.num_agents();
        let len = env.track().length.max(1.0);
        let mut v = Vec::with_capacity(n * 7);
        for i in 0..n {
            let c = env.car_state(i);
            v.extend_from_slice(&[
                c.x,
                c.y,
                c.heading,
                c.v,
                if env.alive()[i] { 1.0 } else { 0.0 },
                env.progress(i) / len,
                env.end_reason(i).code(),
            ]);
        }
        pf32(&v)
    }

    /// Önde giden araba: hayatta olanlar arasında en çok ilerleyen (hiçbiri yoksa genel)
    #[func]
    fn leader(&self) -> i64 {
        let Some(env) = self.view_env() else { return 0 };
        let n = env.num_agents();
        let mut best: Option<(bool, f32, usize)> = None;
        for i in 0..n {
            let key = (env.alive()[i], env.progress(i), i);
            if best.map_or(true, |b| (key.0, key.1) > (b.0, b.1)) {
                best = Some(key);
            }
        }
        best.map_or(0, |b| b.2 as i64)
    }

    #[func]
    fn alive_count(&self) -> i64 {
        self.view_env().map_or(0, |e| e.alive().iter().filter(|&&a| a).count() as i64)
    }

    #[func]
    fn view_time_s(&self) -> f64 {
        self.view_time() as f64
    }

    // ------------------------------------------------------------- sensörler

    #[func]
    fn ray_angles(&self) -> PackedFloat32Array {
        self.view_env().map_or_else(PackedFloat32Array::new, |e| pf32(e.ray_angles()))
    }

    /// LIDAR okuması (m), görünümdeki `i`. araba
    #[func]
    fn lidar(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let i = (i.max(0) as usize).min(env.num_agents() - 1);
        pf32(env.lidar(i))
    }

    /// [ışın, görüş açısı°, menzil m, gürültü m]
    #[func]
    fn lidar_info(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        let c = env.config();
        pf32(&[c.rays as f32, c.fov_deg, c.ray_range_m, c.ray_noise_m])
    }

    /// [sütun, satır, görüş açısı°, menzil m]; kamera yoksa boş
    #[func]
    fn camera_info(&self) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        match &env.config().camera {
            Some(c) => pf32(&[c.columns as f32, c.rows as f32, c.fov_deg, c.range_m]),
            None => PackedFloat32Array::new(),
        }
    }

    #[func]
    fn camera_angles(&self) -> PackedFloat32Array {
        self.view_env().map_or_else(PackedFloat32Array::new, |e| pf32(e.camera_angles()))
    }

    /// Kamera görüntüsü: her sütun için [uzaklık m, sınıf (0 yok, 1 kenar, 2 engel, 3 yaya)]
    #[func]
    fn camera_columns(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        if env.config().camera.is_none() {
            return PackedFloat32Array::new();
        }
        let i = (i.max(0) as usize).min(env.num_agents() - 1);
        let (dist, class) = env.camera(i);
        let mut v = Vec::with_capacity(dist.len() * 2);
        for (d, c) in dist.iter().zip(class) {
            v.extend_from_slice(&[*d, *c as f32]);
        }
        pf32(&v)
    }

    /// Görüntü işlemenin beyne verdiği nesneler: [uzaklık m, açı rad, sınıf] × k
    #[func]
    fn camera_objects(&self, i: i64) -> PackedFloat32Array {
        let Some(env) = self.view_env() else { return PackedFloat32Array::new() };
        if env.config().camera.is_none() {
            return PackedFloat32Array::new();
        }
        let i = (i.max(0) as usize).min(env.num_agents() - 1);
        let mut v = Vec::new();
        for &(d, a, c) in env.camera_objects(i) {
            v.extend_from_slice(&[d, a, c as f32]);
        }
        pf32(&v)
    }

    // ------------------------------------------------------------- beyin ve ödül

    #[func]
    fn brain_layers(&self) -> PackedInt32Array {
        let mlp = if let Some(s) = &self.solo { Some(&s.mlp) } else { self.trainer.as_ref().map(|t| &t.mlp) };
        mlp.map_or_else(PackedInt32Array::new, |m| pi32(&m.sizes().iter().map(|&s| s as i32).collect::<Vec<_>>()))
    }

    /// Görünümdeki `i`. arabanın şu anki gözlemiyle bütün katmanların çıktıları (art arda)
    #[func]
    fn brain_activations(&self, i: i64) -> PackedFloat32Array {
        match self.brain_input(i.max(0) as usize) {
            Some((mlp, g, obs)) => pf32(&mlp.forward_trace(&g, &obs).concat()),
            None => PackedFloat32Array::new(),
        }
    }

    /// Kararı en çok etkileyen girdi: her girdi tek tek "hiçbir şey görmüyorum" değerine
    /// çekilince karar ne kadar değişiyor? [girdi dizini, değişim] (en büyük)
    #[func]
    fn top_influence(&self, i: i64) -> PackedFloat32Array {
        let Some((mlp, g, obs)) = self.brain_input(i.max(0) as usize) else { return PackedFloat32Array::new() };
        let mut scratch = vec![0.0; mlp.scratch_len()];
        let mut base = [0.0f32; 2];
        mlp.forward(&g, &obs, &mut scratch, &mut base);
        let mut best = (0usize, 0.0f32);
        let mut out = [0.0f32; 2];
        let mut probe = obs.clone();
        for j in 0..obs.len() {
            let keep = probe[j];
            // Işınlar ve kamera uzaklıkları için "boş" = menzil (1), diğerleri için 0
            probe[j] = if keep > 0.0 && keep <= 1.0 && j + 1 < obs.len() { 1.0 } else { 0.0 };
            mlp.forward(&g, &probe, &mut scratch, &mut out);
            probe[j] = keep;
            let d = (out[0] - base[0]).abs() + (out[1] - base[1]).abs();
            if d > best.1 {
                best = (j, d);
            }
        }
        pf32(&[best.0 as f32, best.1])
    }

    /// Son karar: [direksiyon, gaz/fren], ikisi de −1…1
    #[func]
    fn action(&self, i: i64) -> PackedFloat32Array {
        if let Some(s) = &self.solo {
            return pf32(&s.act);
        }
        match &self.live {
            Some(l) => {
                let i = (i.max(0) as usize).min(l.env.num_agents() - 1);
                let (a, b) = l.action(i);
                pf32(&[a, b])
            }
            None => PackedFloat32Array::new(),
        }
    }

    /// Ödül terimlerinin kaynak metinleri ve satırları: [{label, line, negative}]
    #[func]
    fn term_info_json(&self) -> GString {
        let Some(l) = &self.live else { return gs("[]") };
        use nnsim_core::RewardFn;
        let v: Vec<_> = l
            .reward
            .terms()
            .iter()
            .map(|t| json!({"label": t.label, "line": t.line, "negative": t.negative}))
            .collect();
        gs(&serde_json::Value::Array(v).to_string())
    }

    /// Görünümdeki `i`. arabanın bu denemedeki terim toplamları
    #[func]
    fn term_values(&self, i: i64) -> PackedFloat32Array {
        let Some(l) = &self.live else { return PackedFloat32Array::new() };
        use nnsim_core::RewardFn;
        let nt = l.reward.terms().len();
        if nt == 0 {
            return PackedFloat32Array::new();
        }
        let n = l.env.num_agents();
        let i = (i.max(0) as usize).min(n - 1);
        pf32(&l.terms[i * nt..(i + 1) * nt])
    }

    // ------------------------------------------------------------- garaj

    #[func]
    fn setup_json(&self) -> GString {
        self.setup.as_ref().map_or_else(|| gs("{}"), |s| gs(&serde_json::to_string(s).unwrap_or_default()))
    }

    /// Garaj kurulumunu değiştirir; bütçeye uymuyorsa hata metni döner (uyuyorsa boş).
    #[func]
    fn set_setup_json(&mut self, text: GString) -> GString {
        match self.setup_from_json(&text.to_string()) {
            Ok(s) => {
                self.setup = Some(s);
                GString::new()
            }
            Err(e) => gs(&e),
        }
    }

    /// Bir kurulumun bütçe karşılığı: {points, max_points, neurons, max_neurons, inputs, error}
    #[func]
    fn cost_json(&self, text: GString) -> GString {
        let Some(lvl) = &self.level else { return gs("{}") };
        let l = &lvl.def.limits;
        match serde_json::from_str::<Setup>(&text.to_string()) {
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
        let Some(lvl) = self.level.clone() else {
            return gs(r#"{"ok":false,"line":0,"col":0,"message":"seviye yüklenmedi"}"#);
        };
        gs(&crate::reward_compile_json(nnsim_academy::compile_reward(&lvl, &src.to_string())))
    }

    /// Ödülün okuyabileceği alanlar: [{name, width, text}]
    #[func]
    fn reward_fields_json(&self) -> GString {
        let Some(lvl) = self.level.clone() else {
            return gs("[]");
        };
        gs(&crate::reward_fields_json(&self.content, "surus", nnsim_academy::reward_fields(&lvl)))
    }

    #[func]
    fn reward_source(&self, file: GString) -> GString {
        let p = self.content.join("rewards").join(file.to_string());
        gs(&std::fs::read_to_string(p).unwrap_or_default())
    }

    /// Ödülün kaydırıcıları: [{name, label, default, min, max}]
    #[func]
    fn reward_params_json(&mut self, file: GString) -> GString {
        let Some(lvl) = self.level.clone() else { return gs("[]") };
        match load_reward(&self.content, &lvl, &file.to_string()) {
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

    /// Garajdaki kurulumla yeni bir eğitim başlatır (eski eğitim silinir).
    #[func]
    fn start_training(&mut self, seed: i64) -> bool {
        self.reset_training();
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            return self.fail("seviye yüklenmedi");
        };
        let program = match load_setup_reward(&self.content, &lvl, &setup) {
            Ok(p) => p,
            Err(e) => return self.fail(e),
        };
        match Trainer::new(lvl, setup.clone(), program, seed as u64) {
            Ok(t) => {
                self.trainer = Some(t);
                self.trained_setup = Some(setup);
                true
            }
            Err(e) => self.fail(e),
        }
    }

    #[func]
    fn has_training(&self) -> bool {
        self.trainer.is_some() || self.ff.is_some()
    }

    /// Biten nesil sayısı
    #[func]
    fn generation(&self) -> i64 {
        self.history.len() as i64
    }

    /// Seviyenin nesil bütçesi
    #[func]
    fn budget(&self) -> i64 {
        self.level.as_ref().map_or(0, |l| l.def.limits.generations as i64)
    }

    #[func]
    fn history_json(&self) -> GString {
        gs(&serde_json::to_string(&self.history).unwrap_or_else(|_| "[]".into()))
    }

    /// Şimdiye kadarki en iyi sürücü: {gen, practice: {drives, laps, mean_lap_time, mean_progress, ends}}
    #[func]
    fn best_json(&self) -> GString {
        match self.trainer.as_ref().and_then(|t| t.best.as_ref()) {
            Some(b) => gs(&json!({"gen": b.gen, "practice": b.practice}).to_string()),
            None => gs("null"),
        }
    }

    /// Yeni bir neslin canlı denemesini başlatır (bütçe bittiyse başlatmaz).
    #[func]
    fn live_begin(&mut self) -> bool {
        if self.ff.is_some() || self.history.len() as i64 >= self.budget() {
            return false;
        }
        let Some(t) = &self.trainer else { return false };
        self.solo = None;
        self.live = Some(t.live());
        true
    }

    #[func]
    fn live_active(&self) -> bool {
        self.live.is_some()
    }

    /// Canlı denemeyi en çok `n` adım ilerletir. Nesil bittiyse yeni nesli üretir ve `true` döner.
    #[func]
    fn live_step(&mut self, n: i64) -> bool {
        let (Some(live), Some(t)) = (self.live.as_mut(), self.trainer.as_ref()) else { return false };
        let mut done = live.done();
        for _ in 0..n.max(0) {
            if done {
                break;
            }
            done = live.step(t);
        }
        if done {
            let live = self.live.take().unwrap();
            let s = self.trainer.as_mut().unwrap().finish_live(live);
            self.history.push(s);
        }
        done
    }

    /// Son neslin özeti (yoksa null)
    #[func]
    fn last_summary_json(&self) -> GString {
        match self.history.last() {
            Some(s) => gs(&serde_json::to_string(s).unwrap_or_default()),
            None => gs("null"),
        }
    }

    /// `n` nesli görüntüsüz, arka planda eğitir (yarıda kalan canlı nesil baştan hesaplanır:
    /// sonuç aynıdır).
    #[func]
    fn fast_forward(&mut self, n: i64) -> bool {
        if self.ff.is_some() {
            return false;
        }
        let left = self.budget() - self.history.len() as i64;
        let n = n.min(left);
        if n <= 0 {
            return false;
        }
        let Some(mut t) = self.trainer.take() else { return false };
        self.live = None;
        self.solo = None;
        let done = Arc::new(AtomicU32::new(0));
        let cancel = Arc::new(AtomicBool::new(false));
        let summaries = Arc::new(Mutex::new(Vec::new()));
        let (d2, c2, s2) = (done.clone(), cancel.clone(), summaries.clone());
        let handle = std::thread::spawn(move || {
            for _ in 0..n {
                if c2.load(Ordering::Relaxed) {
                    break;
                }
                let s = t.run_generation();
                s2.lock().unwrap().push(s);
                d2.fetch_add(1, Ordering::Relaxed);
            }
            t
        });
        self.ff = Some(FastForward {
            handle,
            done,
            total: n as u32,
            cancel,
            summaries,
        });
        true
    }

    /// Hızlı ileri: [biten, toplam]; sürmüyorsa boş
    #[func]
    fn ff_status(&self) -> PackedInt32Array {
        match &self.ff {
            Some(f) => pi32(&[f.done.load(Ordering::Relaxed) as i32, f.total as i32]),
            None => PackedInt32Array::new(),
        }
    }

    /// Hızlı ileriden biten nesilleri alır; iş bittiyse eğiticiyi geri alır. Yeni özet sayısını döner.
    #[func]
    fn ff_poll(&mut self) -> i64 {
        let Some(ff) = &self.ff else { return 0 };
        let summaries = ff.summaries.clone();
        let finished = ff.handle.is_finished();
        let n = self.drain(&summaries);
        if finished {
            let ff = self.ff.take().unwrap();
            if let Ok(t) = ff.handle.join() {
                self.trainer = Some(t);
            }
            return (n + self.drain(&summaries)) as i64;
        }
        n as i64
    }

    #[func]
    fn ff_running(&self) -> bool {
        self.ff.is_some()
    }

    #[func]
    fn ff_cancel(&mut self) {
        if let Some(f) = &self.ff {
            f.cancel.store(true, Ordering::Relaxed);
        }
    }

    // ------------------------------------------------------------- sınav ve Ajan ol

    /// Gerçek zamanlı sınav sürüşünü başlatır: 0 ana sınav, k ≥ 1 seviyenin k. ek sınavı.
    #[func]
    fn exam_begin(&mut self, which: i64) -> bool {
        self.stop_ff();
        let (Some(lvl), Some(t), Some(setup)) = (self.level.clone(), self.trainer.as_ref(), self.trained_setup.clone()) else {
            return self.fail("önce eğitim gerekli");
        };
        let genome = t.exam_genome().to_vec();
        let (name, track, world, seed, noise) = if which <= 0 {
            ("Sınav".to_string(), lvl.track.clone(), lvl.world.clone(), lvl.def.exam_seed, 1.0)
        } else {
            let Some(tc) = lvl.tests.get(which as usize - 1) else { return self.fail("böyle bir sınav yok") };
            (tc.name.clone(), tc.track.clone(), tc.world.clone(), tc.seed, tc.noise_scale)
        };
        let env = CarEnv::with_world(track, world, lvl.env_config(&setup, seed, noise), 1);
        let mlp = setup.mlp();
        self.live = None;
        self.solo = Some(Solo {
            obs: vec![0.0; env.spec().obs_dim],
            scratch: vec![0.0; mlp.scratch_len()],
            env,
            mlp,
            genome: Some(genome),
            act: [0.0; 2],
            xs: Vec::new(),
            ys: Vec::new(),
            k: 0,
            kind: if which <= 0 { "exam" } else { "test" },
            name,
        });
        true
    }

    /// "Ajan ol": oyuncu garajdaki sensörlerle kendisi sürer.
    #[func]
    fn manual_begin(&mut self, seed: i64) -> bool {
        self.stop_ff();
        let (Some(lvl), Some(setup)) = (self.level.clone(), self.setup.clone()) else {
            return self.fail("seviye yüklenmedi");
        };
        // Oyuncu sürerken "takıldı" kuralı ve süre sınırı gevşek: düşünmeye, durup bakmaya zaman olsun
        let mut cfg = lvl.env_config(&setup, seed as u64, 1.0);
        cfg.stuck_window_s = cfg.stuck_window_s.max(60.0);
        cfg.episode_s = cfg.episode_s.max(300.0);
        let env = CarEnv::with_world(lvl.track.clone(), lvl.world.clone(), cfg, 1);
        let mlp = setup.mlp();
        self.live = None;
        self.solo = Some(Solo {
            obs: vec![0.0; env.spec().obs_dim],
            scratch: vec![0.0; mlp.scratch_len()],
            env,
            mlp,
            genome: None,
            act: [0.0; 2],
            xs: Vec::new(),
            ys: Vec::new(),
            k: 0,
            kind: "manual",
            name: "Ajan ol".into(),
        });
        true
    }

    /// Tek arabalı sürüşü `n` adım ilerletir (Ajan ol'da oyuncunun eylemiyle). Bittiyse `true`.
    #[func]
    fn solo_step(&mut self, n: i64, steer: f64, throttle: f64) -> bool {
        let Some(s) = self.solo.as_mut() else { return true };
        let manual = (s.genome.is_none()).then_some([steer as f32, throttle as f32]);
        for _ in 0..n.max(0) {
            if s.finished() {
                break;
            }
            s.step(manual);
        }
        s.finished()
    }

    #[func]
    fn solo_active(&self) -> bool {
        self.solo.is_some()
    }

    /// {kind, name, t, progress, lap_time, end, end_label, speed}
    #[func]
    fn solo_state_json(&self) -> GString {
        let Some(s) = &self.solo else { return gs("null") };
        let lap = s.env.lap_time(0);
        let end = if lap.is_some() { "lap" } else if s.env.alive()[0] { "running" } else { s.env.end_reason(0).id() };
        gs(&json!({
            "kind": s.kind,
            "name": s.name,
            "t": s.k as f32 * s.env.config().dt,
            "progress": s.env.progress(0) / s.env.track().length,
            "lap_time": lap,
            "end": end,
            "end_label": nnsim_academy::end_label(end),
            "speed": s.env.car_state(0).v,
            "track": s.env.track().name,
        })
        .to_string())
    }

    /// Tek arabalı sürüşün yolu
    #[func]
    fn solo_trail(&self) -> PackedVector2Array {
        self.solo.as_ref().map_or_else(PackedVector2Array::new, |s| pv2(s.xs.iter().copied().zip(s.ys.iter().copied())))
    }

    #[func]
    fn solo_end(&mut self) {
        self.solo = None;
    }

    /// Bütün sınav (ana sürüş, ek sınavlar, yıldızlar, ipuçları). Gerçek zamanlı sürüşle aynı
    /// sonucu verir; sonucu saklar.
    #[func]
    fn exam_report_json(&mut self) -> GString {
        self.stop_ff();
        let (Some(lvl), Some(t), Some(setup)) = (self.level.clone(), self.trainer.as_ref(), self.trained_setup.as_ref()) else {
            return gs("null");
        };
        let rep = full_exam(&lvl, setup, &t.mlp, t.exam_genome(), self.history.len() as u32);
        self.best_gen = t.best.as_ref().map_or(0, |b| b.gen);
        let out = json!({
            "report": rep,
            "stars": rep.star_count(),
            "best_gen": self.best_gen,
            "used_generations": self.history.len(),
            "budget": lvl.def.limits.generations,
            "sensor_points": setup.sensor_points(),
            "setup": setup,
        });
        self.report = Some(rep);
        gs(&out.to_string())
    }
}
