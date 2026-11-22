//! Uçuş Akademisi (Hangar): drone seviyeleri (`content/ucus/*.json`), garaj kurulumu (mesafe
//! sensörü, beyin, paralel drone sayısı, öğrenme hızı, eğitimde rüzgâr, ödül), pekiştirmeli öğrenmeyle
//! (PPO) eğitim, her turdan sonra deneme uçuşu, sınav ve yıldızlar.
//!
//! Sürüş Akademisi evrimle (genetik algoritma) öğretir; burada tek bir beyin, paralel uçan
//! drone'ların deneyiminden öğrenir. Bir "tur", PPO'nun bir güncellemesidir: her drone 128 adım
//! (2,56 sn) uçar, toplanan deneyimle beyin güncellenir. Turdan sonra beyin gürültüsüz (ortalama
//! eylemle) bir kez uçurulur: bu deneme uçuşu ilerlemeyi gösterir ve en iyi beyni seçer.

use crate::level::{de_usize, BrainSetup, Feature, Prediction, RewardChoice};
use nnsim_algos::{Ppo, PpoConfig};
use nnsim_core::BatchEnv;
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::{Course, DroneEnd, DroneEnv, DroneEnvConfig, Wind};
use nnsim_nn::Mlp;
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;

pub const FLIGHT_FORMAT: &str = "nnsim.ucus/0.1";
/// PPO: drone başına tur başına adım
pub const ROLLOUT_STEPS: usize = 128;

#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
pub struct FlightSetup {
    /// Mesafe sensörünün yatay ışın sayısı (0 = sensör yok)
    #[serde(deserialize_with = "de_usize")]
    pub rays: usize,
    pub ray_range_m: f32,
    pub brain: BrainSetup,
    /// Paralel uçan drone sayısı (deneyim toplayan kopyalar)
    #[serde(deserialize_with = "de_usize")]
    pub drones: usize,
    /// Öğrenme hızı: "yavas", "orta", "hizli"
    pub learning: String,
    /// Eğitimde rüzgâr (seviyede seçenek açıksa)
    #[serde(default)]
    pub wind_training: bool,
    pub reward: String,
    #[serde(default)]
    pub params: BTreeMap<String, f32>,
    /// Oyuncunun düzenlediği ödül kodu (garajın kod panelinden); yoksa kartın dosyası (`reward`)
    /// kullanılır
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward_code: Option<String>,
}

impl FlightSetup {
    pub fn sensor_points(&self) -> f32 {
        self.rays as f32 * self.ray_range_m / 10.0
    }

    pub fn neurons(&self) -> usize {
        self.brain.layers * self.brain.neurons
    }

    pub fn hidden(&self) -> Vec<usize> {
        vec![self.brain.neurons.max(1); self.brain.layers.max(1)]
    }

    pub fn learning_rate(&self) -> f32 {
        match self.learning.as_str() {
            "yavas" => 3.0e-4,
            "hizli" => 2.0e-3,
            _ => 1.0e-3,
        }
    }

    pub fn obs_dim(&self) -> usize {
        18 + if self.rays > 0 { self.rays + 1 } else { 0 }
    }
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct FlightLimits {
    /// Eğitim bütçesi (tur = PPO güncellemesi)
    pub rounds: u32,
    pub sensor_points: f32,
    pub max_neurons: usize,
    pub max_rays: usize,
    pub max_drones: usize,
    /// Garajda "eğitimde rüzgâr" seçeneği görünür mü
    #[serde(default)]
    pub wind_option: bool,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct WindDef {
    pub mean: [f32; 2],
    pub gust: f32,
    #[serde(default = "period_default")]
    pub period_s: f32,
}

fn period_default() -> f32 {
    4.0
}

impl WindDef {
    pub fn to_wind(&self) -> Wind {
        Wind {
            mean: self.mean,
            gust: self.gust,
            period_s: self.period_s,
        }
    }
}

/// Bir yıldızın koşulu: sınav ölçüsü `metric`, `op` ("<=" ya da ">="), `value`
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct StarCond {
    pub metric: String,
    pub op: String,
    pub value: f32,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct FlightGoals {
    pub texts: [String; 3],
    /// Her yıldızın koşulları (hepsi sağlanmalı; yıldızlar sırayla kazanılır)
    pub stars: [Vec<StarCond>; 3],
    /// Sonuç ekranında gösterilecek dağılım: başka eğitimlerin bu ölçüdeki sonuçları (ustalık yıldızı
    /// için oyuncu kendi sonucunu bunlarla karşılaştırır)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub histogram: Option<GoalHistogram>,
}

/// Bir ölçünün başka eğitimlerdeki dağılımı (kalibrasyondan)
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct GoalHistogram {
    /// Yıldız ölçüsünün adı (ör. "touchdown_speed")
    pub metric: String,
    pub label: String,
    pub unit: String,
    /// "higher" ya da "lower": hangisi daha iyi
    pub better: String,
    pub values: Vec<f32>,
    /// Oyuncunun ölçüsü gösterilmeden önce bununla çarpılır (ör. 0–1 kesir olan pil için 100;
    /// `values` gösterilen birimdedir)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub scale: Option<f32>,
    /// Oyuncunun ölçüsünün mutlak değeri alınır (ör. eksi olabilen yana kayma)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub abs: Option<bool>,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct FlightHint {
    /// Bitiş nedeni ("ground", "obstacle", "frame", "lost", "battery", "timeout") ya da durum
    /// ("drift", "slow", "few_gates", "third")
    pub when: String,
    pub text: String,
    /// Kademeli ipucu: gözlem (birinci kademe) ve yönlendiren soru (ikinci kademe); `text` açık çözüm
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub observe: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub question: Option<String>,
    /// Yalnızca mesafe sensörü varken (true) ya da yokken (false)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub rays: Option<bool>,
    /// Yalnızca eğitimde rüzgâr açıkken (true) ya da kapalıyken (false)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub wind: Option<bool>,
}

impl FlightHint {
    pub fn applies(&self, when: &str, setup: &FlightSetup) -> bool {
        self.when == when
            && self.rays.is_none_or(|r| r == (setup.rays > 0))
            && self.wind.is_none_or(|w| w == setup.wind_training)
    }
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct FlightLevelDef {
    pub format: String,
    pub id: String,
    pub number: u32,
    pub title: String,
    pub concept: String,
    pub story: String,
    #[serde(default)]
    pub new_feature: Option<Feature>,
    /// Parkur: `content/courses/<ad>.json`
    pub course: String,
    #[serde(default)]
    pub exam_course: Option<String>,
    pub episode_s: f32,
    /// Bu kadar tur bitince uçuş başarıyla biter (0 = süre dolana kadar)
    #[serde(default)]
    pub finish_laps: u32,
    /// Pil sığası (J; 0 = sınırsız)
    #[serde(default)]
    pub battery_j: f32,
    /// Eğitim rüzgârı ("eğitimde rüzgâr" seçilince ya da `always_wind`)
    #[serde(default)]
    pub wind: Option<WindDef>,
    /// Sınav rüzgârı
    #[serde(default)]
    pub exam_wind: Option<WindDef>,
    #[serde(default)]
    pub always_wind: bool,
    pub limits: FlightLimits,
    pub garage: FlightSetup,
    pub solution: FlightSetup,
    pub goals: FlightGoals,
    #[serde(default)]
    pub hints: Vec<FlightHint>,
    #[serde(default)]
    pub rewards: Vec<RewardChoice>,
    #[serde(default)]
    pub prediction: Option<Prediction>,
    /// "Ödülü sen yaz" gibi serbest seviyeler: ilk eğitim kilidi ve tahmin sorusu yok, garaj baştan açık
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub free_garage: bool,
    /// Görünüm: gökyüzü ve saat (kabuktaki atmosfer adı)
    #[serde(default)]
    pub look: String,
    /// Sınavın tohumu (rüzgârın evresi)
    #[serde(default = "exam_seed_default")]
    pub exam_seed: u64,
}

fn exam_seed_default() -> u64 {
    0xF1_0001
}

pub struct FlightLevel {
    pub def: FlightLevelDef,
    pub course: Arc<Course>,
    pub exam_course: Arc<Course>,
}

impl FlightLevel {
    pub fn load(content: &Path, id: &str) -> Result<FlightLevel, String> {
        let path = content.join("ucus").join(format!("{id}.json"));
        let text = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: FlightLevelDef = serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        FlightLevel::from_def(content, def)
    }

    pub fn from_def(content: &Path, def: FlightLevelDef) -> Result<FlightLevel, String> {
        if def.format != FLIGHT_FORMAT {
            return Err(format!("bilinmeyen uçuş seviyesi biçimi: {}", def.format));
        }
        let load = |name: &str| -> Result<Arc<Course>, String> {
            Ok(Arc::new(Course::load(&content.join("courses").join(format!("{name}.json")))?))
        };
        let course = load(&def.course)?;
        let exam_course = match &def.exam_course {
            Some(n) => load(n)?,
            None => course.clone(),
        };
        let lvl = FlightLevel { def, course, exam_course };
        lvl.check_setup(&lvl.def.garage).map_err(|e| format!("{}: başlangıç kurulumu: {e}", lvl.def.id))?;
        lvl.check_setup(&lvl.def.solution).map_err(|e| format!("{}: çözüm: {e}", lvl.def.id))?;
        Ok(lvl)
    }

    /// Kurulum seviyenin sınırlarına uyuyor mu?
    pub fn check_setup(&self, s: &FlightSetup) -> Result<(), String> {
        let l = &self.def.limits;
        if s.rays > l.max_rays {
            return Err(format!("en çok {} ışın", l.max_rays));
        }
        if s.sensor_points() > l.sensor_points + 1e-4 {
            return Err(format!("sensör puanı en çok {}", l.sensor_points));
        }
        if s.neurons() > l.max_neurons {
            return Err(format!("en çok {} nöron", l.max_neurons));
        }
        if s.drones < 2 || s.drones > l.max_drones {
            return Err(format!("drone sayısı 2–{}", l.max_drones));
        }
        if s.brain.layers == 0 || s.brain.layers > 3 || s.brain.neurons == 0 {
            return Err("beyin 1–3 katman olmalı".into());
        }
        Ok(())
    }

    pub fn training_wind(&self, setup: &FlightSetup) -> Wind {
        let on = self.def.always_wind || (self.def.limits.wind_option && setup.wind_training);
        match (&self.def.wind, on) {
            (Some(w), true) => w.to_wind(),
            _ => Wind::default(),
        }
    }

    /// Ortamın ayarı: eğitimde (`exam` = false) başlangıç biraz rastgele, sınavda sabit
    pub fn env_config(&self, setup: &FlightSetup, exam: bool) -> DroneEnvConfig {
        let wind = if exam {
            self.def.exam_wind.as_ref().map(|w| w.to_wind()).unwrap_or_default()
        } else {
            self.training_wind(setup)
        };
        DroneEnvConfig {
            episode_s: self.def.episode_s,
            battery_j: self.def.battery_j,
            wind,
            rays: setup.rays,
            ray_range: setup.ray_range_m,
            start_jitter: if exam { 0.0 } else { 0.35 },
            finish_laps: self.def.finish_laps,
            ..Default::default()
        }
    }
}

/// Seviyenin alanlarıyla bir ödül dosyasını derler
pub fn load_flight_reward(content: &Path, level: &FlightLevel, setup: &FlightSetup) -> Result<Arc<RewardProgram>, String> {
    if let Some(code) = &setup.reward_code {
        return compile_flight_reward(level, setup, code).map_err(|e| format!("ödül kodu: {e}"));
    }
    let path = content.join("rewards").join(&setup.reward);
    let src = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    compile_flight_reward(level, setup, &src).map_err(|e| format!("{}: {e}", setup.reward))
}

/// Ödülün okuyabileceği alanlar: (ad, genişlik)
pub fn flight_reward_fields(level: &FlightLevel, setup: &FlightSetup) -> Vec<(String, usize)> {
    let probe = DroneEnv::new(level.course.clone(), level.env_config(setup, false), 1);
    crate::field_list(probe.fields())
}

pub fn compile_flight_reward(level: &FlightLevel, setup: &FlightSetup, src: &str) -> Result<Arc<RewardProgram>, String> {
    let probe = DroneEnv::new(level.course.clone(), level.env_config(setup, false), 1);
    RewardProgram::compile(src, probe.fields()).map(Arc::new).map_err(|e| e.to_string())
}

/// `content/ucus` altındaki uçuş seviyeleri, numara sırasıyla
pub fn list_flight_levels(content: &Path) -> Vec<String> {
    let mut v: Vec<(u32, String)> = Vec::new();
    if let Ok(rd) = std::fs::read_dir(content.join("ucus")) {
        for e in rd.flatten() {
            let p = e.path();
            if p.extension().is_some_and(|x| x == "json") {
                if let Ok(text) = std::fs::read_to_string(&p) {
                    if let Ok(d) = serde_json::from_str::<FlightLevelDef>(&text) {
                        v.push((d.number, d.id));
                    }
                }
            }
        }
    }
    v.sort();
    v.into_iter().map(|x| x.1).collect()
}

/// Bir uçuşun ölçüleri (deneme uçuşu ya da sınav)
#[derive(Serialize, Clone, Debug, Default)]
pub struct FlightEval {
    pub end: String,
    pub time_s: f32,
    pub gates: u32,
    pub laps: u32,
    pub lap_time: Option<f32>,
    pub hover_inside_s: f32,
    pub hover_err: Option<f32>,
    pub battery_left: f32,
    pub score: f32,
    /// Sınava girilene kadar eğitilen tur (sınavı çağıran yazar; ustalık yıldızı "en çok N turda")
    pub rounds_used: u32,
    /// Yol (her 5 adımda bir; ortam ekseni x, y, z)
    #[serde(skip)]
    pub path: Vec<[f32; 3]>,
}

impl FlightEval {
    pub fn crashed(&self) -> bool {
        matches!(self.end.as_str(), "ground" | "obstacle" | "frame" | "lost" | "battery")
    }

    /// Yıldız koşullarında kullanılan ölçü
    pub fn metric(&self, name: &str, setup: &FlightSetup) -> f32 {
        match name {
            "survived" => {
                if self.crashed() {
                    0.0
                } else {
                    1.0
                }
            }
            "gates" => self.gates as f32,
            "laps" => self.laps as f32,
            "lap_time" => self.lap_time.unwrap_or(999.0),
            "finish_time" => {
                if self.end == "finished" {
                    self.time_s
                } else {
                    999.0
                }
            }
            "hover_inside" => self.hover_inside_s,
            "hover_err" => self.hover_err.unwrap_or(999.0),
            "battery_left" => self.battery_left,
            "rays" => setup.rays as f32,
            "drones" => setup.drones as f32,
            "neurons" => setup.neurons() as f32,
            "rounds" => self.rounds_used as f32,
            _ => 0.0,
        }
    }
}

/// Puan: en iyi beyni seçmek için (kapı yarışında kapı, tur ve süre; asılı kalmada hassasiyet)
fn score(e: &FlightEval, hover: bool) -> f32 {
    let mut s = if hover {
        e.hover_inside_s * 2.0 - e.hover_err.unwrap_or(20.0).min(20.0) * 4.0 + e.time_s * 0.5
    } else {
        e.gates as f32 * 10.0 + e.lap_time.map_or(0.0, |t| (300.0 - t).max(0.0))
    };
    if e.end == "finished" {
        s += 100.0 - e.time_s;
    }
    if e.crashed() {
        s -= 5.0;
    }
    s + e.battery_left * 10.0
}

/// Beyni (aktör ağı) gürültüsüz uçurur
pub fn fly(level: &FlightLevel, setup: &FlightSetup, actor: &Mlp, params: &[f32], exam: bool, seed: u64, path: bool) -> FlightEval {
    let course = if exam { level.exam_course.clone() } else { level.course.clone() };
    let mut env = DroneEnv::new(course.clone(), level.env_config(setup, exam), 1);
    env.reset(&[seed]);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; 4];
    let mut scratch = vec![0.0; actor.scratch_len()];
    let mut out = FlightEval::default();
    let mut k = 0u32;
    while env.alive()[0] {
        if path && k % 5 == 0 {
            let p = env.drone(0).pos;
            out.path.push([p.x, p.y, p.z]);
        }
        env.observations(&mut obs);
        actor.forward(params, &obs, &mut scratch, &mut act);
        env.step(&act);
        k += 1;
    }
    finish_eval(&env, &course, out)
}

fn finish_eval(env: &DroneEnv, course: &Course, mut out: FlightEval) -> FlightEval {
    out.end = env.end_reason(0).id().to_string();
    out.time_s = env.time_s(0);
    out.gates = env.gates_passed(0);
    out.laps = env.laps(0);
    out.lap_time = env.lap_time(0);
    let (inside, err) = env.hover_stats(0);
    out.hover_inside_s = inside;
    out.hover_err = err.is_finite().then_some(err);
    out.battery_left = env.battery(0);
    out.score = score(&out, course.is_hover());
    out
}

/// Bir turun özeti
#[derive(Serialize, Clone, Debug)]
pub struct FlightRound {
    pub round: u32,
    pub steps: u64,
    /// Son denemelerin ortalama getirisi (eğitimdeki ödül)
    pub mean_return: f32,
    pub eval: FlightEval,
    pub best_score: f32,
}

/// PPO ile eğitim: paralel drone'lar, tek beyin
pub struct FlightTrainer {
    pub level: Arc<FlightLevel>,
    pub setup: FlightSetup,
    pub env: DroneEnv,
    pub ppo: Ppo,
    pub reward: ProgramReward,
    pub rounds: Vec<FlightRound>,
    /// En iyi deneme uçuşunun puanı, turu ve beyni
    pub best: Option<(f32, u32, Vec<f32>)>,
    pub last_path: Vec<[f32; 3]>,
    pub seed: u64,
    /// Görünüm için: her drone'un bu denemedeki ödül terimleri toplamı (drone × terim)
    pub terms: Vec<f32>,
}

impl FlightTrainer {
    pub fn new(level: Arc<FlightLevel>, setup: FlightSetup, program: Arc<RewardProgram>, seed: u64) -> FlightTrainer {
        let n = setup.drones.max(2);
        let mut env = DroneEnv::new(level.course.clone(), level.env_config(&setup, false), n);
        let mut reward = ProgramReward::new(program);
        for (k, v) in &setup.params {
            reward.set_param(k, *v);
        }
        let rounds = level.def.limits.rounds.max(1) as u64;
        let cfg = PpoConfig {
            seed,
            hidden: setup.hidden(),
            learning_rate: setup.learning_rate(),
            num_steps: ROLLOUT_STEPS,
            total_steps: rounds * (ROLLOUT_STEPS * n) as u64,
            anneal_lr: true,
            ..PpoConfig::continuous_defaults()
        };
        let mut ppo = Ppo::new(cfg, env.spec(), n);
        ppo.start(&mut env);
        FlightTrainer {
            level,
            setup,
            env,
            ppo,
            reward,
            rounds: Vec::new(),
            best: None,
            last_path: Vec::new(),
            seed,
            terms: Vec::new(),
        }
    }

    pub fn rounds_done(&self) -> u32 {
        self.rounds.len() as u32
    }

    pub fn budget(&self) -> u32 {
        self.level.def.limits.rounds
    }

    pub fn finished(&self) -> bool {
        self.rounds_done() >= self.budget()
    }

    /// Deneyim toplamada bir adım (izleme kipi). Tur bittiyse güncelleme yapılır ve `true` döner.
    pub fn step(&mut self) -> bool {
        if self.finished() {
            return false;
        }
        let full = self.ppo.collect_step(&mut self.env, &mut self.reward);
        self.accumulate_terms();
        if full {
            self.ppo.compute_advantages();
            self.ppo.update();
            self.end_round();
            return true;
        }
        false
    }

    fn accumulate_terms(&mut self) {
        use nnsim_core::RewardFn;
        let nt = self.reward.terms().len();
        let n = self.env.num_agents();
        if self.terms.len() != n * nt {
            self.terms = vec![0.0; n * nt];
        }
        if nt == 0 {
            return;
        }
        let tv = self.reward.term_values();
        let dones = self.ppo.last_dones();
        for i in 0..n {
            for k in 0..nt {
                self.terms[i * nt + k] += tv[i * nt + k];
            }
            if dones[i] > 0.5 {
                self.terms[i * nt..(i + 1) * nt].fill(0.0);
            }
        }
    }

    /// Bir tur baştan sona (Hızlı ileri)
    pub fn train_round(&mut self) {
        while !self.finished() && !self.step() {}
    }

    fn end_round(&mut self) {
        let r = self.rounds.len() as u32 + 1;
        let eval = fly(&self.level, &self.setup, &self.ppo.actor, &self.ppo.actor_params, false, self.seed ^ 0x5EED, true);
        let better = self.best.as_ref().is_none_or(|b| eval.score > b.0);
        if better {
            self.best = Some((eval.score, r, self.ppo.actor_params.clone()));
        }
        self.last_path = eval.path.clone();
        self.rounds.push(FlightRound {
            round: r,
            steps: self.ppo.stats.global_step,
            mean_return: self.ppo.stats.recent_return,
            best_score: self.best.as_ref().map_or(eval.score, |b| b.0),
            eval,
        });
    }

    /// Sınavda uçacak beyin: deneme uçuşlarının en iyisi (yoksa şimdiki)
    pub fn exam_params(&self) -> &[f32] {
        self.best.as_ref().map_or(&self.ppo.actor_params, |b| &b.2)
    }
}

/// Sınavın sonucu
#[derive(Serialize, Clone, Debug)]
pub struct FlightExamReport {
    pub eval: FlightEval,
    pub stars: u32,
    pub star_ok: [bool; 3],
    pub hint: Option<String>,
    pub hint_observe: Option<String>,
    pub hint_question: Option<String>,
    pub hint_when: String,
    pub best_round: u32,
}

/// Sınav ölçülerinden yıldızlar ve ipucu
pub fn grade(level: &FlightLevel, setup: &FlightSetup, eval: FlightEval, best_round: u32) -> FlightExamReport {
    let g = &level.def.goals;
    let mut ok = [false; 3];
    for k in 0..3 {
        ok[k] = g.stars[k].iter().all(|c| {
            let v = eval.metric(&c.metric, setup);
            if c.op == "<=" {
                v <= c.value + 1e-4
            } else {
                v >= c.value - 1e-4
            }
        });
    }
    let mut stars = 0;
    for &o in &ok {
        if o {
            stars += 1;
        } else {
            break;
        }
    }
    // İpucu: önce bitiş nedeni, sonra duruma göre
    let mut whens: Vec<String> = Vec::new();
    if eval.crashed() {
        whens.push(eval.end.clone());
    }
    // Hedefte yeterince kalamadı (iki yıldız yok); iki yıldızda ustalık ipucu gelir
    if level.course.is_hover() && stars < 2 {
        whens.push("drift".into());
    }
    if !level.course.is_hover() && eval.gates < level.course.gates.len() as u32 {
        whens.push("few_gates".into());
    }
    if eval.end == "timeout" {
        whens.push("timeout".into());
    }
    // Ustalık ipucu (iki yıldız) genel "yavaş" ipucundan önce gelir
    if stars == 2 {
        whens.push("third".into());
    }
    if stars >= 1 && stars < 3 {
        whens.push("slow".into());
    }
    let mut hint = None;
    let mut hint_when = String::new();
    let mut hint_observe = None;
    let mut hint_question = None;
    'outer: for w in &whens {
        for h in &level.def.hints {
            if h.applies(w, setup) {
                hint = Some(h.text.clone());
                hint_observe = h.observe.clone();
                hint_question = h.question.clone();
                hint_when = w.clone();
                break 'outer;
            }
        }
    }
    FlightExamReport {
        eval,
        stars,
        star_ok: ok,
        hint,
        hint_observe,
        hint_question,
        hint_when,
        best_round,
    }
}

/// Sınav: en iyi beyin sınav parkurunda, sınav rüzgârıyla, gürültüsüz uçar
pub fn flight_exam(level: &FlightLevel, setup: &FlightSetup, actor: &Mlp, params: &[f32], best_round: u32, rounds_used: u32) -> FlightExamReport {
    let mut eval = fly(level, setup, actor, params, true, level.def.exam_seed, true);
    eval.rounds_used = rounds_used;
    grade(level, setup, eval, best_round)
}

/// Sonlanan bir uçuşun bitiş adı (kabuk için)
pub fn end_label(end: &str) -> &'static str {
    match end {
        "ground" => "yere çarptı",
        "obstacle" => "ağaca çarptı",
        "frame" => "kapının çerçevesine çarptı",
        "lost" => "parkurdan uzaklaştı",
        "battery" => "pili bitti",
        "timeout" => "süre doldu",
        "finished" => "parkuru bitirdi",
        _ => "",
    }
}

pub fn drone_end_id(e: DroneEnd) -> &'static str {
    e.id()
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::PathBuf;

    fn content() -> PathBuf {
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../content")
    }

    #[test]
    fn all_flight_levels_load() {
        let ids = list_flight_levels(&content());
        assert!(ids.len() >= 6, "seviyeler: {ids:?}");
        for id in ids {
            let lvl = FlightLevel::load(&content(), &id).unwrap();
            for s in [&lvl.def.garage, &lvl.def.solution] {
                load_flight_reward(&content(), &lvl, s).unwrap();
            }
        }
    }

    #[test]
    fn training_is_deterministic() {
        let lvl = Arc::new(FlightLevel::load(&content(), "ucus_01").unwrap());
        let setup = lvl.def.solution.clone();
        let prog = load_flight_reward(&content(), &lvl, &setup).unwrap();
        let run = || {
            let mut t = FlightTrainer::new(lvl.clone(), setup.clone(), prog.clone(), 7);
            for _ in 0..2 {
                t.train_round();
            }
            (t.rounds.last().unwrap().eval.score, t.env.state_hash())
        };
        assert_eq!(run(), run());
    }
}
