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
use nnsim_envs::{Course, DroneEnd, DroneEnv, DroneEnvConfig, ForestConfig, Wind};
use nnsim_nn::Mlp;
use rayon::prelude::*;
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;

pub const FLIGHT_FORMAT: &str = "nnsim.ucus/0.1";
/// PPO: drone başına tur başına adım
pub const ROLLOUT_STEPS: usize = 128;
/// Ormanda en iyi beyin, son bu kadar turun deneme puanlarının ortalamasıyla seçilir: tek turun 20
/// ormanlık denemesi şansa çok bağlıdır, yüzlerce tur arasından en yükseği seçilince şans seçilir
pub const FOREST_WINDOW: usize = 9;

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
    /// Orman seviyesinde eğitimin yapıldığı ayrı orman sayısı (0 = her uçuşta yeni orman)
    #[serde(default, deserialize_with = "de_usize", skip_serializing_if = "is_zero")]
    pub forests: usize,
    pub reward: String,
    #[serde(default)]
    pub params: BTreeMap<String, f32>,
    /// Oyuncunun düzenlediği ödül kodu (garajın kod panelinden); yoksa kartın dosyası (`reward`)
    /// kullanılır
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward_code: Option<String>,
}

fn is_zero(n: &usize) -> bool {
    *n == 0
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

/// Tohumdan dizilen orman: eğitimde ve sınavda ayrı ormanlar
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct ForestDef {
    /// Ormanın yanları ve boyu (m)
    pub x: [f32; 2],
    pub y: [f32; 2],
    /// Gövdelerin merkezleri arası en az uzaklık (m)
    pub gap_m: f32,
    pub radius: [f32; 2],
    pub height: [f32; 2],
    #[serde(default)]
    pub crown_z: f32,
    #[serde(default)]
    pub crown_r: f32,
    /// Kapıların ve kalkışın çevresinde ağaçsız yarıçap (m)
    pub clear_m: f32,
    #[serde(deserialize_with = "de_usize")]
    pub trees: usize,
    /// Uçuş bilgisayarının burnu sıradaki kapıya döndürme hızı (1/s; 0 = beyin döndürür)
    #[serde(default)]
    pub nose_gain: f32,
    /// Turdan sonra kaç deneme ormanında uçulur (en iyi beyin burada seçilir; eğitim bu ormanları görmez)
    #[serde(default = "one_forest", deserialize_with = "de_usize")]
    pub practice_forests: usize,
    /// Sınav kaç yeni ormanda yapılır, ilk kaçı ekranda canlı uçulur
    #[serde(default = "one_forest", deserialize_with = "de_usize")]
    pub exam_forests: usize,
    #[serde(default = "one_forest", deserialize_with = "de_usize")]
    pub live_forests: usize,
    /// Keşif gürültüsü (σ): başlangıcı ve üst sınırı (0 = PPO'nun varsayılanı), entropi primi
    #[serde(default)]
    pub init_sigma: f32,
    #[serde(default)]
    pub max_sigma: f32,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub ent_coef: Option<f32>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub gamma: Option<f32>,
}

fn one_forest() -> usize {
    1
}

/// Ormanda uçuşun yeri. Eğitim, deneme ve sınavın ormanları ayrıdır (makine öğrenmesinde eğitim,
/// doğrulama ve test kümesi): başarı, görülmemiş ormanda ölçülür.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ForestRun {
    /// Eğitimin ormanları: oyuncunun seçtiği sayıda (ya da her uçuşta yenisi)
    Train,
    /// Deneme ormanları: eğitim bunları görmez, en iyi beyin burada seçilir
    Practice,
    /// Sınav ormanları: ne eğitimde ne denemede görülür
    Exam,
}

impl ForestRun {
    fn seed(self) -> u64 {
        match self {
            ForestRun::Train => 0xA6AC_0001,
            ForestRun::Practice => 0xDE2E_0001,
            ForestRun::Exam => 0x51AA_0001,
        }
    }
}

impl ForestDef {
    pub fn config(&self, setup: &FlightSetup, run: ForestRun) -> ForestConfig {
        ForestConfig {
            x: self.x,
            y: self.y,
            gap: self.gap_m,
            radius: self.radius,
            height: self.height,
            crown_z: self.crown_z,
            crown_r: self.crown_r,
            clear: self.clear_m,
            trees: self.trees,
            layouts: if run == ForestRun::Train { setup.forests as u64 } else { 0 },
            seed: run.seed(),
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
    /// Yalnızca eğitimde en çok bu kadar ayrı orman varken (her uçuşta yeni orman sınırsız sayılır)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub max_forests: Option<u32>,
}

impl FlightHint {
    pub fn applies(&self, when: &str, setup: &FlightSetup) -> bool {
        self.when == when
            && self.rays.is_none_or(|r| r == (setup.rays > 0))
            && self.wind.is_none_or(|w| w == setup.wind_training)
            && self.max_forests.is_none_or(|m| setup.forests > 0 && setup.forests <= m as usize)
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
    /// Tohumdan dizilen orman (parkurun kendi engellerinin yerine)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub forest: Option<ForestDef>,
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
    /// İlk eğitimin tohumu: sonraki denemeler bundan sırayla artar. Hazır kurulumun seviyenin anlattığı
    /// davranışı gösterdiği ölçülmüş bir tohum seçilir.
    #[serde(default = "first_seed_default")]
    pub first_seed: u64,
}

fn exam_seed_default() -> u64 {
    0xF1_0001
}

fn first_seed_default() -> u64 {
    1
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
            forest: self.def.forest.as_ref().map(|f| f.config(setup, if exam { ForestRun::Exam } else { ForestRun::Train })),
            nose_gain: self.def.forest.as_ref().map_or(0.0, |f| f.nose_gain),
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
    /// Orman seviyesinde: uçulan yeni orman ve kaçında parkur bitti (turdan sonra deneme ormanları,
    /// sınavda sınav ormanları)
    pub forests: u32,
    pub forests_passed: u32,
    /// Aynı beynin eğitim ormanlarındaki uçuşları ve kaçında parkur bitti
    pub seen: u32,
    pub seen_passed: u32,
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
            "forests_passed" => self.forests_passed as f32,
            // Parkuru bitirdiği ormanlardaki ortalama süre
            "forest_time" => {
                if self.forests_passed > 0 {
                    self.time_s
                } else {
                    999.0
                }
            }
            // Eğitimdeki ayrı orman sayısı (0 = her uçuşta yeni orman: sınırsız)
            "train_forests" => {
                if setup.forests == 0 {
                    1e9
                } else {
                    setup.forests as f32
                }
            }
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
    fly_with(level, level.env_config(setup, exam), actor, params, exam, seed, path)
}

/// Orman seviyesinde `k`. ormanda bir uçuş
pub fn fly_forest(level: &FlightLevel, setup: &FlightSetup, actor: &Mlp, params: &[f32], run: ForestRun, k: u64, path: bool) -> FlightEval {
    fly_env(&mut forest_env(level, setup, run, k), actor, params, path)
}

/// Orman sınavında ya da denemesinde bir uçuş: üstten yolu ve ormanın ağaçları (sonuç ekranının
/// küçük haritaları için)
#[derive(Serialize, Clone, Debug, Default)]
pub struct ForestFlight {
    pub end: String,
    pub time_s: f32,
    pub gates: u32,
    pub path: Vec<[f32; 2]>,
    /// x, y, gövde yarıçapı
    pub trees: Vec<[f32; 3]>,
}

impl ForestFlight {
    pub fn of(env: &DroneEnv, path: &[[f32; 3]]) -> ForestFlight {
        let cm = |x: f32| (x * 100.0).round() / 100.0;
        let p = env.drone(0).pos;
        ForestFlight {
            end: env.end_reason(0).id().to_string(),
            time_s: env.time_s(0),
            gates: env.gates_passed(0),
            path: path.iter().map(|p| [cm(p[0]), cm(p[1])]).chain([[cm(p.x), cm(p.y)]]).collect(),
            trees: env.obstacles_of(0).iter().map(|o| [cm(o.x), cm(o.y), cm(o.r)]).collect(),
        }
    }
}

/// Orman sınavının ortamı: `k`. sınav ormanı (`run` Practice ise `k`. deneme ormanı)
pub fn forest_env(level: &FlightLevel, setup: &FlightSetup, run: ForestRun, k: u64) -> DroneEnv {
    let exam = run == ForestRun::Exam;
    let mut cfg = level.env_config(setup, exam);
    cfg.forest = level.def.forest.as_ref().map(|f| f.config(setup, run));
    let course = if exam { level.exam_course.clone() } else { level.course.clone() };
    let mut env = DroneEnv::new(course, cfg, 1);
    env.reset(&[k]);
    env
}

fn fly_with(level: &FlightLevel, cfg: DroneEnvConfig, actor: &Mlp, params: &[f32], exam: bool, seed: u64, path: bool) -> FlightEval {
    let course = if exam { level.exam_course.clone() } else { level.course.clone() };
    let mut env = DroneEnv::new(course, cfg, 1);
    env.reset(&[seed]);
    fly_env(&mut env, actor, params, path)
}

/// Uçuşu sonuna kadar götürür
fn fly_env(env: &mut DroneEnv, actor: &Mlp, params: &[f32], path: bool) -> FlightEval {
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
    finish_eval(env, env.course(), out)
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
    /// Bu tura kadarki en iyi beynin puanı (ormanda son turların ortalaması)
    pub best_score: f32,
}

/// `round`. turun (1'den başlar) deneme ormanları: her tur yenileri. Böylece son turların ortalaması
/// hep aynı ormanlara değil, pencere dolusu ayrı ormana bakar.
pub fn practice_range(round: u32, n: u64) -> std::ops::Range<u64> {
    let a = (round.max(1) as u64 - 1) * n;
    a..a + n
}

/// Biten turların puanlarıyla bu turunkinin (`now`) ortalaması: son `window` tur
pub fn trailing_score(rounds: &[FlightRound], now: f32, window: usize) -> f32 {
    let last = &rounds[rounds.len().saturating_sub(window.max(1) - 1)..];
    (last.iter().map(|r| r.eval.score).sum::<f32>() + now) / (last.len() + 1) as f32
}

/// PPO ile eğitim: paralel drone'lar, tek beyin
pub struct FlightTrainer {
    pub level: Arc<FlightLevel>,
    pub setup: FlightSetup,
    pub env: DroneEnv,
    pub ppo: Ppo,
    pub reward: ProgramReward,
    pub rounds: Vec<FlightRound>,
    /// En iyi deneme uçuşunun puanı (ormanda son turların ortalaması), turu ve beyni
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
        let mut cfg = PpoConfig {
            seed,
            hidden: setup.hidden(),
            learning_rate: setup.learning_rate(),
            num_steps: ROLLOUT_STEPS,
            total_steps: rounds * (ROLLOUT_STEPS * n) as u64,
            anneal_lr: true,
            ..PpoConfig::continuous_defaults()
        };
        if let Some(f) = &level.def.forest {
            if f.init_sigma > 0.0 {
                cfg.init_log_std = f.init_sigma.ln();
            }
            if f.max_sigma > 0.0 {
                cfg.max_log_std = Some(f.max_sigma.ln());
            }
            if let Some(e) = f.ent_coef {
                cfg.ent_coef = e;
            }
            if let Some(g) = f.gamma {
                cfg.gamma = g;
            }
        }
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
        let eval = match &self.level.def.forest {
            // Ormanda: aynı beyin hem deneme ormanlarında (puan bunların ortalaması) hem eğitim
            // ormanlarında uçar; aradaki fark, drone'un ne kadarını ezberlediğini gösterir
            Some(f) => {
                let n = f.practice_forests.max(1) as u64;
                let ks = practice_range(r, n);
                let (lvl, su, ppo) = (&self.level, &self.setup, &self.ppo);
                let fly = |run: ForestRun| -> Vec<FlightEval> {
                    let first = ks.start;
                    ks.clone().into_par_iter().map(|k| fly_forest(lvl, su, &ppo.actor, &ppo.actor_params, run, k, run == ForestRun::Practice && k == first)).collect()
                };
                let (new, seen) = rayon::join(|| fly(ForestRun::Practice), || fly(ForestRun::Train));
                let passed = |v: &[FlightEval]| v.iter().filter(|e| e.end == "finished").count() as u32;
                let mut e = new[0].clone();
                e.score = new.iter().map(|e| e.score).sum::<f32>() / n as f32;
                (e.forests, e.forests_passed) = (n as u32, passed(&new));
                (e.seen, e.seen_passed) = (n as u32, passed(&seen));
                e
            }
            None => fly(&self.level, &self.setup, &self.ppo.actor, &self.ppo.actor_params, false, self.seed ^ 0x5EED, true),
        };
        let rank = if self.level.def.forest.is_some() { trailing_score(&self.rounds, eval.score, FOREST_WINDOW) } else { eval.score };
        let better = self.best.as_ref().is_none_or(|b| rank > b.0);
        if better {
            self.best = Some((rank, r, self.ppo.actor_params.clone()));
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
    /// Orman sınavının uçuşları (her biri ayrı bir yeni ormanda)
    pub flights: Vec<ForestFlight>,
}

/// Orman sınavında ipucunun nedenleri, önce en temeli: drone görmüyor; eğitim ormanlarını geçiyor ama
/// yenilerini geçemiyor (ezber); yoksa en sık bitiş nedeni
fn forest_whens(eval: &FlightEval, setup: &FlightSetup, stars: u32) -> Vec<String> {
    let mut w: Vec<String> = Vec::new();
    if stars < 2 {
        if setup.rays == 0 {
            w.push("blind".into());
        }
        let rate = |k: u32, n: u32| k as f32 / n.max(1) as f32;
        if rate(eval.seen_passed, eval.seen) - rate(eval.forests_passed, eval.forests) >= 0.25 {
            w.push("memorised".into());
        }
        w.push(eval.end.clone());
    }
    if stars == 2 {
        w.push("third".into());
    }
    if (1..3).contains(&stars) {
        w.push("slow".into());
    }
    w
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
    let forest = level.def.forest.is_some();
    let mut whens: Vec<String> = if forest { forest_whens(&eval, setup, stars) } else { Vec::new() };
    if !forest && eval.crashed() {
        whens.push(eval.end.clone());
    }
    // Hedefte yeterince kalamadı (iki yıldız yok); iki yıldızda ustalık ipucu gelir
    if level.course.is_hover() && stars < 2 {
        whens.push("drift".into());
    }
    if !forest && !level.course.is_hover() && eval.gates < level.course.gates.len() as u32 {
        whens.push("few_gates".into());
    }
    if !forest && eval.end == "timeout" {
        whens.push("timeout".into());
    }
    // Ustalık ipucu (iki yıldız) genel "yavaş" ipucundan önce gelir
    if !forest && stars == 2 {
        whens.push("third".into());
    }
    if !forest && stars >= 1 && stars < 3 {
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
        flights: Vec::new(),
    }
}

/// Orman sınavı: `live` ekranda uçulmuş ilk uçuşlardır, kalan sınav ormanları burada uçulur. `seen`:
/// aynı beynin eğitim ormanlarındaki (uçuş, başarı) sayısı.
#[allow(clippy::too_many_arguments)]
pub fn forest_exam(
    level: &FlightLevel,
    setup: &FlightSetup,
    actor: &Mlp,
    params: &[f32],
    mut live: Vec<ForestFlight>,
    seen: (u32, u32),
    best_round: u32,
    rounds_used: u32,
) -> FlightExamReport {
    let n = level.def.forest.as_ref().map_or(1, |f| f.exam_forests.max(1));
    live.truncate(n);
    let rest: Vec<ForestFlight> = (live.len() as u64..n as u64)
        .into_par_iter()
        .map(|k| {
            let mut env = forest_env(level, setup, ForestRun::Exam, k);
            let e = fly_env(&mut env, actor, params, true);
            ForestFlight::of(&env, &e.path)
        })
        .collect();
    live.extend(rest);
    let done: Vec<&ForestFlight> = live.iter().filter(|f| f.end == "finished").collect();
    let mut eval = FlightEval {
        forests: n as u32,
        forests_passed: done.len() as u32,
        seen: seen.0,
        seen_passed: seen.1,
        rounds_used,
        battery_left: 1.0,
        ..Default::default()
    };
    if !done.is_empty() {
        eval.time_s = done.iter().map(|f| f.time_s).sum::<f32>() / done.len() as f32;
    }
    // Sınavın bitiş nedeni: hepsi bittiyse "finished", yoksa geçilemeyen ormanlarda en sık olan
    let mut ends: BTreeMap<&str, u32> = BTreeMap::new();
    for f in live.iter().filter(|f| f.end != "finished") {
        *ends.entry(f.end.as_str()).or_default() += 1;
    }
    eval.end = ends.iter().max_by_key(|(_, &k)| k).map_or("finished", |(e, _)| e).to_string();
    let mut rep = grade(level, setup, eval, best_round);
    rep.flights = live;
    rep
}

impl FlightTrainer {
    /// En iyi beynin, seçildiği turdaki eğitim ormanı denemeleri: (uçuş, başarı)
    pub fn seen_rate(&self) -> (u32, u32) {
        let r = self.best.as_ref().map_or(0, |b| b.1);
        self.rounds.iter().find(|x| x.round == r).map_or((0, 0), |x| (x.eval.seen, x.eval.seen_passed))
    }

    /// Eğitimin sınavı (ekransız): en iyi beyinle
    pub fn exam(&self) -> FlightExamReport {
        let best = self.best.as_ref().map_or(0, |b| b.1);
        if self.level.def.forest.is_some() {
            return forest_exam(&self.level, &self.setup, &self.ppo.actor, self.exam_params(), Vec::new(), self.seen_rate(), best, self.rounds_done());
        }
        flight_exam(&self.level, &self.setup, &self.ppo.actor, self.exam_params(), best, self.rounds_done())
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

    fn forest_level() -> (Arc<FlightLevel>, FlightSetup) {
        let lvl = Arc::new(FlightLevel::load(&content(), "ucus_08").unwrap());
        let setup = lvl.def.garage.clone();
        (lvl, setup)
    }

    /// Eğitim, deneme ve sınav ormanları ayrıdır; oyuncunun seçtiği sayı yalnızca eğitimi değiştirir
    #[test]
    fn exam_forests_are_never_seen_in_training_or_practice() {
        let (lvl, mut setup) = forest_level();
        let trees = |su: &FlightSetup, run: ForestRun, k: u64| -> Vec<[f32; 2]> {
            forest_env(&lvl, su, run, k).obstacles_of(0).iter().map(|o| [o.x, o.y]).collect()
        };
        setup.forests = 3;
        let exam = trees(&setup, ForestRun::Exam, 0);
        assert!(exam.len() > 40, "ağaç: {}", exam.len());
        for k in 0..20 {
            assert_ne!(exam, trees(&setup, ForestRun::Train, k));
            assert_ne!(exam, trees(&setup, ForestRun::Practice, k));
            assert_ne!(trees(&setup, ForestRun::Practice, 0), trees(&setup, ForestRun::Train, k));
        }
        let distinct = |su: &FlightSetup, run: ForestRun| -> usize {
            let mut v: Vec<String> = (0..20).map(|k| format!("{:?}", trees(su, run, k))).collect();
            v.sort();
            v.dedup();
            v.len()
        };
        assert_eq!(distinct(&setup, ForestRun::Train), 3);
        assert_eq!(distinct(&setup, ForestRun::Practice), 20);
        // Her turun deneme ormanları ayrıdır
        assert_eq!((practice_range(1, 20), practice_range(2, 20)), (0..20, 20..40));
        assert_ne!(trees(&setup, ForestRun::Practice, 0), trees(&setup, ForestRun::Practice, 20));
        assert_eq!(distinct(&setup, ForestRun::Exam), 20);
        let mut free = setup.clone();
        free.forests = 0;
        assert_eq!(distinct(&free, ForestRun::Train), 20);
        assert_eq!(exam, trees(&free, ForestRun::Exam, 0));
    }

    /// Sınav bütün ormanlarda uçulur; ekranda uçulanlar olduğu gibi kalır, kalanlar eklenir
    #[test]
    fn forest_exam_flies_every_forest_once() {
        let (lvl, setup) = forest_level();
        let prog = load_flight_reward(&content(), &lvl, &setup).unwrap();
        let t = FlightTrainer::new(lvl.clone(), setup.clone(), prog, 3);
        let (actor, params) = (&t.ppo.actor, t.exam_params());
        let f = lvl.def.forest.as_ref().unwrap();
        let all = forest_exam(&lvl, &setup, actor, params, Vec::new(), (20, 20), 1, 1);
        assert_eq!(all.flights.len(), f.exam_forests);
        assert_eq!(all.eval.forests as usize, f.exam_forests);
        assert_eq!(all.eval.forests_passed as usize, all.flights.iter().filter(|x| x.end == "finished").count());
        assert!(all.flights.iter().all(|x| !x.trees.is_empty() && !x.path.is_empty()));
        let live = all.flights[..f.live_forests].to_vec();
        let again = forest_exam(&lvl, &setup, actor, params, live, (20, 20), 1, 1);
        let key = |r: &FlightExamReport| r.flights.iter().map(|x| (x.end.clone(), x.time_s.to_bits(), x.gates)).collect::<Vec<_>>();
        assert_eq!(key(&all), key(&again));
        // Eğitilmemiş beyin hiçbir ormanı geçemez; eğitim ormanlarını geçseydi adı ezber olurdu
        assert_eq!((all.stars, all.hint_when.as_str()), (0, "memorised"));
    }

    #[test]
    fn forest_stars_and_hints_follow_the_gap_between_seen_and_new() {
        let (lvl, mut setup) = forest_level();
        let eval = |new: u32, seen: u32| FlightEval {
            end: if new == 20 { "finished" } else { "obstacle" }.into(),
            time_s: 10.0,
            forests: 20,
            forests_passed: new,
            seen: 20,
            seen_passed: seen,
            ..Default::default()
        };
        let when = |su: &FlightSetup, new: u32, seen: u32| {
            let r = grade(&lvl, su, eval(new, seen), 1);
            (r.stars, r.hint_when.clone(), r.hint.is_some() || r.stars == 3)
        };
        setup.forests = 1;
        assert_eq!(when(&setup, 4, 20), (0, "memorised".into(), true));
        // Ezberleyen beyin yeni ormanların yarısını geçse de yıldız alamaz
        assert_eq!(when(&setup, 10, 20), (0, "memorised".into(), true));
        setup.forests = 0;
        assert_eq!(when(&setup, 6, 8), (0, "obstacle".into(), true));
        assert_eq!(when(&setup, 12, 14), (1, "obstacle".into(), true));
        assert_eq!(when(&setup, 18, 18), (2, "third".into(), true));
        assert_eq!(when(&setup, 19, 18).0, 3);
        setup.rays = 0;
        assert_eq!(when(&setup, 2, 2), (0, "blind".into(), true));
        // Eğitim ormanı sayısı da bir ölçüdür: her uçuşta yeni orman sınırsız sayılır
        let ev = eval(17, 18);
        assert!(ev.metric("train_forests", &setup) > 1e6);
        setup.forests = 10;
        assert_eq!(ev.metric("train_forests", &setup), 10.0);
    }
}
