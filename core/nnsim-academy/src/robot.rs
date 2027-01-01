//! Robot Laboratuvarı: dört bacaklı robot seviyeleri (`content/robot/*.json`), garaj kurulumu (beyin,
//! paralel robot sayısı, öğrenme hızı, keşif, ufuk, eğitimde engel, itme ve yük, düşünce bitirme,
//! yükseklik tarayıcısı, ödül), pekiştirmeli öğrenmeyle (PPO) eğitim, her turdan sonra deneme
//! yürüyüşü, sınav ve yıldızlar.
//!
//! Uçuş ve Uçak Akademisi gibi tek bir beyin paralel yürüyen robotların deneyiminden öğrenir. Bir
//! "tur" PPO'nun bir güncellemesidir: her robot 128 adım (2,56 sn) yürür, beyin güncellenir. Turdan
//! sonra beyin gürültüsüz bir kez yürütülür (deneme yürüyüşü); sınava en iyi deneme yürüyüşünü yapan
//! beyin girer. Robotun fiziği `nnsim_envs::quadruped_env` içinde (Rapier).

use crate::level::{de_usize, BrainSetup, Feature, Prediction, RewardChoice};
use crate::ucus::FlightGoals;
use nnsim_algos::{Ppo, PpoConfig};
use nnsim_core::BatchEnv;
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::quadruped_env::{LessonPlan, PushConfig, TerrainConfig};
use nnsim_envs::{QuadrupedConfig, QuadrupedEnv};
use nnsim_nn::Mlp;
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;

pub const ROBOT_FORMAT: &str = "nnsim.robot/0.1";
/// PPO: robot başına tur başına adım (2,56 sn)
pub const ROBOT_ROLLOUT_STEPS: usize = 128;
/// Deneme yürüyüşünün görüntü kaydı: her bu kadar adımda bir poz
pub const REPLAY_EVERY: u32 = 2;

fn orta() -> String {
    "orta".into()
}
fn uzun() -> String {
    "uzun".into()
}
fn yes() -> bool {
    true
}
fn guclu() -> String {
    "guclu".into()
}
fn pass_default() -> f32 {
    4.0
}

#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
pub struct RobotSetup {
    pub brain: BrainSetup,
    /// Paralel yürüyen robot sayısı
    #[serde(deserialize_with = "de_usize")]
    pub robots: usize,
    /// Öğrenme hızı: "yavas", "orta", "hizli"
    pub learning: String,
    /// Keşif (eğitimin başındaki eylem gürültüsü): "az" (σ 0,25), "orta" (σ 0,5), "cok" (σ 1)
    #[serde(default = "orta")]
    pub exploration: String,
    /// Ufuk: beynin ne kadar ilerisini düşündüğü (PPO'nun indirim katsayısı γ): "kisa" 0,9 (yaklaşık
    /// 0,2 sn), "orta" 0,97 (0,7 sn), "uzun" 0,99 (2 sn)
    #[serde(default = "uzun")]
    pub horizon: String,
    /// Eğitimde düşünce deneme biter mi (seviye izin veriyorsa)
    #[serde(default = "yes")]
    pub end_on_fall: bool,
    /// Eğitimde engel tahtaları, itmeler, yük (seviye izin veriyorsa)
    #[serde(default)]
    pub terrain_training: bool,
    #[serde(default)]
    pub push_training: bool,
    #[serde(default)]
    pub payload_training: bool,
    /// Yükseklik tarayıcısı (gözleme önündeki zeminin yüksekliği)
    #[serde(default)]
    pub scanner: bool,
    /// Pusula (gözleme gövdenin yola göre yönü)
    #[serde(default)]
    pub compass: bool,
    /// Denge sensörü (IMU) ve eklem hızı sensörleri (seviye izin veriyorsa seçilir)
    #[serde(default = "yes")]
    pub imu: bool,
    #[serde(default = "yes")]
    pub joint_speed: bool,
    /// Motor gücü: "zayif" (8 Nm), "orta" (15 Nm), "guclu" (25 Nm)
    #[serde(default = "guclu")]
    pub motors: String,
    /// Ders planı (seviye izin veriyorsa): sırayla derslerin tahta yüksekliği (cm; 0 = düz zemin).
    /// Boşsa ders yok.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub lessons: Vec<f32>,
    /// Dersi geçmek için gidilecek yol (m); bunun yarısından az giden robot bir
    /// alt derse iner
    #[serde(default = "pass_default")]
    pub pass_m: f32,
    pub reward: String,
    #[serde(default)]
    pub params: BTreeMap<String, f32>,
    /// Oyuncunun düzenlediği ödül kodu (garajın kod panelinden); yoksa kartın dosyası (`reward`)
    /// kullanılır
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward_code: Option<String>,
}

impl RobotSetup {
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

    /// Keşif gürültüsünün başlangıç değeri: ln σ
    pub fn init_log_std(&self) -> f32 {
        match self.exploration.as_str() {
            "az" => (0.25f32).ln(),
            "cok" => 0.0,
            _ => (0.5f32).ln(),
        }
    }

    /// Motorların en büyük torku (Nm)
    pub fn max_torque(&self) -> f32 {
        match self.motors.as_str() {
            "zayif" => 8.0,
            "orta" => 15.0,
            _ => 25.0,
        }
    }

    /// PPO'nun indirim katsayısı
    pub fn gamma(&self) -> f32 {
        match self.horizon.as_str() {
            "kisa" => 0.9,
            "orta" => 0.97,
            _ => 0.99,
        }
    }
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct RobotLimits {
    /// Eğitim bütçesi (tur = PPO güncellemesi)
    pub rounds: u32,
    pub max_neurons: usize,
    pub max_robots: usize,
    /// Garajda görünen seçenekler
    #[serde(default)]
    pub fall_option: bool,
    #[serde(default)]
    pub terrain_option: bool,
    #[serde(default)]
    pub push_option: bool,
    #[serde(default)]
    pub payload_option: bool,
    #[serde(default)]
    pub scanner_option: bool,
    #[serde(default)]
    pub compass_option: bool,
    #[serde(default)]
    pub horizon_option: bool,
    #[serde(default)]
    pub exploration_option: bool,
    #[serde(default)]
    pub sensor_option: bool,
    #[serde(default)]
    pub motor_option: bool,
    /// Ders planı garajda düzenlenir (`RobotLevelDef::lesson_plan`)
    #[serde(default)]
    pub lesson_option: bool,
}

/// Ders planının sınırları: tahtaların dizilişi (yüksekliği dersten gelir), ders sayısı, en yüksek
/// tahta ve geçme yolunun aralığı
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct LessonPlanDef {
    /// Ders sayısı
    #[serde(deserialize_with = "de_usize")]
    pub count: usize,
    /// Oyuncunun seçebileceği en yüksek tahta (cm)
    pub max_cm: f32,
    /// Dersi geçme yolunun aralığı [en az, en çok] (m)
    pub pass_range: [f32; 2],
    /// Bir dersteki en alçak tahtanın dersin yüksekliğine oranı
    pub low: f32,
    pub start_x: f32,
    pub spacing: [f32; 2],
    pub depth: [f32; 2],
    #[serde(default = "terrain_length")]
    pub length: f32,
    /// Turdan sonraki deneme yürüyüşü son dersin zemininde kaç dizilişte yapılır: en iyi beyin
    /// bunların ortalama puanıyla seçilir (ekranda ilki görünür)
    #[serde(default = "one_layout", deserialize_with = "de_usize")]
    pub practice_layouts: usize,
    /// Eğitimde bu kadar saniye ilerleyemeyen robotun denemesi biter (0 = kapalı)
    #[serde(default)]
    pub stuck_s: f32,
}

fn one_layout() -> usize {
    1
}

impl LessonPlanDef {
    /// Tahtaları `cm` yüksekliğinde bir dersin zemini (0 = düz)
    pub fn terrain(&self, cm: f32) -> Option<TerrainConfig> {
        (cm > 0.05).then(|| TerrainConfig {
            start_x: self.start_x,
            spacing: self.spacing,
            height: [0.01 * cm * self.low, 0.01 * cm],
            depth: self.depth,
            length: self.length,
        })
    }
}

/// Engel tahtaları (eğitimde aralıklar rastgele, sınavda sabit verilir)
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct TerrainDef {
    pub start_x: f32,
    pub spacing: [f32; 2],
    pub height: [f32; 2],
    pub depth: [f32; 2],
    #[serde(default = "terrain_length")]
    pub length: f32,
}

fn terrain_length() -> f32 {
    30.0
}

impl TerrainDef {
    fn to_config(&self) -> TerrainConfig {
        TerrainConfig {
            start_x: self.start_x,
            spacing: self.spacing,
            height: self.height,
            depth: self.depth,
            length: self.length,
        }
    }
}

/// İtmeler
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct PushDef {
    pub first_s: f32,
    pub interval: [f32; 2],
    pub impulse: [f32; 2],
    #[serde(default)]
    pub lateral: f32,
}

impl PushDef {
    fn to_config(&self) -> PushConfig {
        PushConfig {
            first_s: self.first_s,
            interval: self.interval,
            impulse: self.impulse,
            lateral: self.lateral,
        }
    }
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct RobotHint {
    /// Bitiş nedeni ("fallen") ya da durum ("still", "crawl", "short", "slow", "energy", "trip",
    /// "pushed", "load", "drift", "third")
    pub when: String,
    pub text: String,
    /// Kademeli ipucu: gözlem (birinci kademe) ve yönlendiren soru (ikinci kademe); `text` açık çözüm
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub observe: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub question: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub end_on_fall: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub terrain: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub push: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub payload: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub scanner: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub compass: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub horizon: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub imu: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub joint_speed: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub motors: Option<String>,
    /// Ders planı: ilk dersin tahtası en az bu kadar (cm)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub first_min_cm: Option<f32>,
    /// Ders planı: son dersin tahtası en çok bu kadar (cm)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub last_max_cm: Option<f32>,
    /// Ders planı: son dersin tahtası en az bu kadar (cm)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub last_min_cm: Option<f32>,
    /// Ders planı: geçme yolu en az bu kadar (m)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pass_min_m: Option<f32>,
    /// Ders planı: geçme yolu en çok bu kadar (m)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub pass_max_m: Option<f32>,
}

impl RobotHint {
    pub fn applies(&self, when: &str, s: &RobotSetup) -> bool {
        self.when == when
            && self.reward.as_ref().is_none_or(|r| *r == s.reward)
            && self.end_on_fall.is_none_or(|v| v == s.end_on_fall)
            && self.terrain.is_none_or(|v| v == s.terrain_training)
            && self.push.is_none_or(|v| v == s.push_training)
            && self.payload.is_none_or(|v| v == s.payload_training)
            && self.scanner.is_none_or(|v| v == s.scanner)
            && self.compass.is_none_or(|v| v == s.compass)
            && self.horizon.as_ref().is_none_or(|h| *h == s.horizon)
            && self.imu.is_none_or(|v| v == s.imu)
            && self.joint_speed.is_none_or(|v| v == s.joint_speed)
            && self.motors.as_ref().is_none_or(|m| *m == s.motors)
            && self.first_min_cm.is_none_or(|v| s.lessons.first().is_some_and(|h| *h >= v))
            && self.last_max_cm.is_none_or(|v| s.lessons.last().is_some_and(|h| *h <= v))
            && self.last_min_cm.is_none_or(|v| s.lessons.last().is_some_and(|h| *h >= v))
            && self.pass_min_m.is_none_or(|v| s.pass_m >= v)
            && self.pass_max_m.is_none_or(|v| s.pass_m <= v)
    }
}

fn first_seed_default() -> u64 {
    1
}

fn exam_seed_default() -> u64 {
    0xB0_0001
}

fn episode_default() -> f32 {
    20.0
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct RobotLevelDef {
    pub format: String,
    pub id: String,
    pub number: u32,
    pub title: String,
    pub concept: String,
    pub story: String,
    #[serde(default)]
    pub new_feature: Option<Feature>,
    #[serde(default = "episode_default")]
    pub episode_s: f32,
    /// Eğitimdeki engel tahtaları (`terrain_training` ya da `always_terrain`) ve sınavınki
    #[serde(default)]
    pub terrain: Option<TerrainDef>,
    #[serde(default)]
    pub exam_terrain: Option<TerrainDef>,
    #[serde(default)]
    pub always_terrain: bool,
    /// Ders planı (`lesson_option`): eğitimde her robot kendi dersinde yürür
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub lesson_plan: Option<LessonPlanDef>,
    /// Eğitimdeki itmeler (`push_training`) ve sınavınki
    #[serde(default)]
    pub pushes: Option<PushDef>,
    #[serde(default)]
    pub exam_pushes: Option<PushDef>,
    /// Eğitimde yük: en çok bu kadar kg (`payload_training`); sınavda sabit yük
    #[serde(default)]
    pub payload_kg: f32,
    #[serde(default)]
    pub exam_payload_kg: f32,
    pub limits: RobotLimits,
    pub garage: RobotSetup,
    pub solution: RobotSetup,
    pub goals: FlightGoals,
    #[serde(default)]
    pub hints: Vec<RobotHint>,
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
    #[serde(default = "exam_seed_default")]
    pub exam_seed: u64,
    /// Oyuncunun ilk eğitiminin tohumu; sonrakiler birer artar (kabuk, `attempt_seed`). İlk eğitim
    /// seviyenin anlattığı davranışı göstersin diye, ölçülen tohumlardan tipik biri seçilir.
    #[serde(default = "first_seed_default")]
    pub first_seed: u64,
}

pub struct RobotLevel {
    pub def: RobotLevelDef,
}

/// Hangi yürüyüş: eğitim (paralel robotlar), deneme (her turdan sonra) ya da sınav
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Walk {
    Training,
    Practice,
    Exam,
}

impl RobotLevel {
    pub fn load(content: &Path, id: &str) -> Result<RobotLevel, String> {
        let path = content.join("robot").join(format!("{id}.json"));
        let text = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: RobotLevelDef = serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        RobotLevel::from_def(def)
    }

    pub fn from_def(def: RobotLevelDef) -> Result<RobotLevel, String> {
        if def.format != ROBOT_FORMAT {
            return Err(format!("bilinmeyen robot seviyesi biçimi: {}", def.format));
        }
        let lvl = RobotLevel { def };
        lvl.check_setup(&lvl.def.garage).map_err(|e| format!("{}: başlangıç kurulumu: {e}", lvl.def.id))?;
        lvl.check_setup(&lvl.def.solution).map_err(|e| format!("{}: çözüm: {e}", lvl.def.id))?;
        Ok(lvl)
    }

    pub fn check_setup(&self, s: &RobotSetup) -> Result<(), String> {
        let l = &self.def.limits;
        if s.neurons() > l.max_neurons {
            return Err(format!("en çok {} nöron", l.max_neurons));
        }
        if s.robots < 2 || s.robots > l.max_robots {
            return Err(format!("robot sayısı 2–{}", l.max_robots));
        }
        if s.brain.layers == 0 || s.brain.layers > 3 || s.brain.neurons == 0 {
            return Err("beyin 1–3 katman olmalı".into());
        }
        if !matches!(s.exploration.as_str(), "az" | "orta" | "cok") {
            return Err("keşif 'az', 'orta' ya da 'cok' olmalı".into());
        }
        if !matches!(s.horizon.as_str(), "kisa" | "orta" | "uzun") {
            return Err("ufuk 'kisa', 'orta' ya da 'uzun' olmalı".into());
        }
        if !matches!(s.motors.as_str(), "zayif" | "orta" | "guclu") {
            return Err("motor 'zayif', 'orta' ya da 'guclu' olmalı".into());
        }
        if l.lesson_option {
            let p = self.def.lesson_plan.as_ref().ok_or("ders planının sınırları yok (lesson_plan)")?;
            if s.lessons.is_empty() || s.lessons.len() > p.count {
                return Err(format!("ders sayısı 1–{}", p.count));
            }
            if s.lessons.iter().any(|h| !(0.0..=p.max_cm + 1e-3).contains(h)) {
                return Err(format!("tahta yüksekliği 0–{} cm", p.max_cm));
            }
            if !(p.pass_range[0] - 1e-3..=p.pass_range[1] + 1e-3).contains(&s.pass_m) {
                return Err(format!("geçme yolu {}–{} m", p.pass_range[0], p.pass_range[1]));
            }
        }
        Ok(())
    }

    /// Ders planı: seviye izin veriyorsa oyuncunun dersleri
    fn plan(&self, s: &RobotSetup) -> Option<LessonPlan> {
        let p = self.def.lesson_plan.as_ref().filter(|_| self.def.limits.lesson_option)?;
        Some(LessonPlan {
            lessons: s.lessons.iter().map(|&cm| p.terrain(cm)).collect(),
            pass_m: s.pass_m,
            fail_m: 0.5 * s.pass_m,
            stuck_s: p.stuck_s,
        })
    }

    /// Ortamın ayarı. Eğitimde ve deneme yürüyüşünde kurulumun seçtiği eğitim koşulları (deneme
    /// yürüyüşü sabit tohumla; ders planında son dersin zemininde), sınavda sınav koşulları (düşünce
    /// deneme biter).
    pub fn env_config(&self, s: &RobotSetup, walk: Walk) -> QuadrupedConfig {
        let d = &self.def;
        let l = &d.limits;
        let exam = walk == Walk::Exam;
        let plan = if exam { None } else { self.plan(s) };
        let terrain = if exam {
            d.exam_terrain.as_ref().map(|t| t.to_config())
        } else if let Some(p) = &plan {
            p.lessons.last().cloned().flatten()
        } else if d.always_terrain || (l.terrain_option && s.terrain_training) {
            d.terrain.as_ref().map(|t| t.to_config())
        } else {
            None
        };
        let pushes = if exam {
            d.exam_pushes.as_ref().map(|p| p.to_config())
        } else if l.push_option && s.push_training {
            d.pushes.as_ref().map(|p| p.to_config())
        } else {
            None
        };
        let (payload, jitter) = if exam {
            (d.exam_payload_kg, 0.0)
        } else if l.payload_option && s.payload_training {
            (0.0, d.payload_kg)
        } else {
            (0.0, 0.0)
        };
        QuadrupedConfig {
            episode_s: d.episode_s,
            end_on_fall: exam || !l.fall_option || s.end_on_fall,
            terrain,
            lessons: plan.filter(|_| walk == Walk::Training),
            pushes,
            payload_kg: payload,
            payload_jitter_kg: jitter,
            scanner: l.scanner_option && s.scanner,
            compass: l.compass_option && s.compass,
            imu: !l.sensor_option || s.imu,
            joint_speed_sensors: !l.sensor_option || s.joint_speed,
            max_torque: if l.motor_option { s.max_torque() } else { QuadrupedConfig::default().max_torque },
            ..QuadrupedConfig::default()
        }
    }
}

/// Seviyenin alanlarıyla bir ödül dosyasını derler
pub fn load_robot_reward(content: &Path, level: &RobotLevel, setup: &RobotSetup) -> Result<Arc<RewardProgram>, String> {
    if let Some(code) = &setup.reward_code {
        return compile_robot_reward(level, setup, code).map_err(|e| format!("ödül kodu: {e}"));
    }
    let path = content.join("rewards").join(&setup.reward);
    let src = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    compile_robot_reward(level, setup, &src).map_err(|e| format!("{}: {e}", setup.reward))
}

/// Ödülün okuyabileceği alanlar: (ad, genişlik)
pub fn robot_reward_fields(level: &RobotLevel, setup: &RobotSetup) -> Vec<(String, usize)> {
    let probe = QuadrupedEnv::new(level.env_config(setup, Walk::Training), 1);
    crate::field_list(probe.fields())
}

pub fn compile_robot_reward(level: &RobotLevel, setup: &RobotSetup, src: &str) -> Result<Arc<RewardProgram>, String> {
    let probe = QuadrupedEnv::new(level.env_config(setup, Walk::Training), 1);
    RewardProgram::compile(src, probe.fields()).map(Arc::new).map_err(|e| e.to_string())
}

/// `content/robot` altındaki robot seviyeleri, numara sırasıyla
pub fn list_robot_levels(content: &Path) -> Vec<String> {
    let mut v: Vec<(u32, String)> = Vec::new();
    if let Ok(rd) = std::fs::read_dir(content.join("robot")) {
        for e in rd.flatten() {
            let p = e.path();
            if p.extension().is_some_and(|x| x == "json") {
                if let Ok(text) = std::fs::read_to_string(&p) {
                    if let Ok(d) = serde_json::from_str::<RobotLevelDef>(&text) {
                        v.push((d.number, d.id));
                    }
                }
            }
        }
    }
    v.sort();
    v.into_iter().map(|x| x.1).collect()
}

/// Bir yürüyüşün ölçüleri (deneme ya da sınav)
#[derive(Serialize, Clone, Debug, Default)]
pub struct RobotEval {
    /// "fallen" (düştü) ya da "timeout" (süre doldu)
    pub end: String,
    pub time_s: f32,
    /// İleri gidilen yol (m)
    pub distance: f32,
    /// Ortalama ve en düşük gövde yüksekliği (m)
    pub mean_height: f32,
    pub min_height: f32,
    /// Harcanan enerji (J) ve metre başına (J/m)
    pub energy_j: f32,
    pub energy_per_m: f32,
    /// Ortalama hız (m/s) ve yana kayma (m)
    pub speed: f32,
    pub drift: f32,
    /// İtme sayısı, geçilen tahta, yük (kg), düşüş sayısı
    pub pushes: u32,
    pub planks: u32,
    pub payload: f32,
    pub falls: u32,
    /// Deneme yürüyüşünde oyuncunun ödülüyle toplanan puan (en iyi beyni bu seçer)
    pub reward_sum: f32,
    pub score: f32,
    /// Sınava girilene kadar eğitilen tur (sınavı çağıran yazar; ustalık yıldızı "en çok N turda")
    pub rounds_used: u32,
    /// Gövdenin yolu (her 5 adımda bir; fizik ekseni x ileri, y yukarı, z yan)
    #[serde(skip)]
    pub path: Vec<[f32; 3]>,
    /// Görüntü kaydı: her `REPLAY_EVERY` adımda bir 9 gövdenin pozu (63 sayı)
    #[serde(skip)]
    pub replay: Vec<f32>,
}

impl RobotEval {
    pub fn failed(&self) -> bool {
        self.end == "fallen"
    }

    pub fn metric(&self, name: &str, setup: &RobotSetup) -> f32 {
        let b = |x: bool| if x { 1.0 } else { 0.0 };
        match name {
            "survived" => b(!self.failed()),
            "distance" => self.distance,
            "mean_height" => self.mean_height,
            "min_height" => self.min_height,
            "energy_per_m" => {
                if self.distance > 0.5 {
                    self.energy_per_m
                } else {
                    999.0
                }
            }
            "speed" => self.speed,
            "drift" => self.drift.abs(),
            "planks" => self.planks as f32,
            "pushes" => self.pushes as f32,
            "time" => self.time_s,
            "robots" => setup.robots as f32,
            "neurons" => setup.neurons() as f32,
            "rounds" => self.rounds_used as f32,
            // Kurulumun donanımı: motor torku (Nm) ve açık sensör sayısı (denge, eklem hızı)
            "torque" => setup.max_torque(),
            "sensors" => (setup.imu as u32 + setup.joint_speed as u32) as f32,
            _ => 0.0,
        }
    }
}

/// Bir yürüyüşü adım adım izler ve ölçüleri toplar
pub struct WalkTrack {
    k: u32,
    sum_h: f32,
    min_h: f32,
    energy: f32,
    pub path: Vec<[f32; 3]>,
    pub replay: Vec<f32>,
    record: bool,
}

impl WalkTrack {
    pub fn new(record: bool) -> WalkTrack {
        WalkTrack {
            k: 0,
            sum_h: 0.0,
            min_h: f32::INFINITY,
            energy: 0.0,
            path: Vec::new(),
            replay: Vec::new(),
            record,
        }
    }

    /// Adım öncesi kayıt (yol ve görüntü)
    pub fn before(&mut self, env: &QuadrupedEnv) {
        if self.record {
            if self.k % 5 == 0 {
                let p = env.pose(0);
                self.path.push([p[0], p[1], p[2]]);
            }
            if self.k % REPLAY_EVERY == 0 {
                self.replay.extend_from_slice(&env.pose(0));
            }
        }
    }

    /// Adım sonrası ölçüler
    pub fn after(&mut self, env: &QuadrupedEnv) {
        let p = env.pose(0);
        let h = p[1];
        self.sum_h += h;
        self.min_h = self.min_h.min(h);
        self.energy += env.power(0) * env.config().dt;
        self.k += 1;
    }

    pub fn finish(mut self, env: &QuadrupedEnv, mut out: RobotEval) -> RobotEval {
        if self.record {
            let p = env.pose(0);
            self.path.push([p[0], p[1], p[2]]);
            self.replay.extend_from_slice(&p);
        }
        let n = self.k.max(1) as f32;
        out.end = if env.fallen(0) { "fallen".into() } else { "timeout".into() };
        out.time_s = env.steps_alive(0) as f32 * env.config().dt;
        out.distance = env.progress(0);
        out.mean_height = self.sum_h / n;
        out.min_height = if self.min_h.is_finite() { self.min_h } else { 0.0 };
        out.energy_j = self.energy;
        out.energy_per_m = self.energy / out.distance.max(0.1);
        out.speed = out.distance / out.time_s.max(0.1);
        out.drift = env.lateral(0);
        out.pushes = env.last_push(0).1 as u32;
        let x = env.pose(0)[0];
        out.planks = env.planks(0).iter().filter(|p| x > p.x + p.depth).count() as u32;
        out.payload = env.payload(0);
        out.falls = env.falls(0);
        out.path = self.path;
        out.replay = self.replay;
        out
    }
}

/// Yıldızlar (sırayla kazanılır) ve her yıldızın koşulu
pub fn stars_of(level: &RobotLevel, setup: &RobotSetup, e: &RobotEval) -> (u32, [bool; 3]) {
    let g = &level.def.goals;
    let mut ok = [false; 3];
    for k in 0..3 {
        ok[k] = g.stars[k].iter().all(|c| {
            let v = e.metric(&c.metric, setup);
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
    (stars, ok)
}

/// Puan: en iyi beyni seçmek için; önce seviyenin yıldızları, sonra yol, ayakta kalma ve verim
fn score(level: &RobotLevel, setup: &RobotSetup, e: &RobotEval) -> f32 {
    let (stars, _) = stars_of(level, setup, e);
    let mut s = 1000.0 * stars as f32 + 10.0 * e.distance;
    if !e.failed() {
        s += 50.0;
    }
    s - 0.05 * e.energy_per_m.min(500.0) + 20.0 * e.mean_height
}

/// Beyni (aktör ağı) gürültüsüz yürütür. `reward` verilirse oyuncunun ödülüyle toplanan puan
/// `reward_sum`'a yazılır.
#[allow(clippy::too_many_arguments)]
pub fn walk_robot(
    level: &RobotLevel,
    setup: &RobotSetup,
    actor: &Mlp,
    params: &[f32],
    walk: Walk,
    seed: u64,
    record: bool,
    mut reward: Option<&mut ProgramReward>,
) -> RobotEval {
    use nnsim_core::RewardFn;
    let mut env = QuadrupedEnv::new(level.env_config(setup, walk), 1);
    env.reset(&[seed]);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; 8];
    let mut scratch = vec![0.0; actor.scratch_len()];
    let mut track = WalkTrack::new(record);
    let mut r1 = [0.0f32];
    let mut sum = 0.0;
    while env.alive()[0] {
        track.before(&env);
        env.observations(&mut obs);
        actor.forward(params, &obs, &mut scratch, &mut act);
        env.step(&act);
        track.after(&env);
        if let Some(rf) = reward.as_deref_mut() {
            rf.compute(env.fields(), &mut r1);
            sum += r1[0];
        }
    }
    let mut e = track.finish(&env, RobotEval::default());
    e.reward_sum = sum;
    e.score = score(level, setup, &e);
    e
}

/// Aynı beynin `seeds` dizilişlerindeki gürültüsüz yürüyüşleri (yan yana): ödül toplamı, yol (m),
/// düştü mü
fn walk_layouts(
    level: &RobotLevel,
    setup: &RobotSetup,
    actor: &Mlp,
    params: &[f32],
    walk: Walk,
    seeds: &[u64],
    reward: &mut ProgramReward,
) -> Vec<(f32, f32, bool)> {
    use nnsim_core::RewardFn;
    let n = seeds.len();
    let mut env = QuadrupedEnv::new(level.env_config(setup, walk), n);
    env.reset(seeds);
    let dim = env.spec().obs_dim;
    let mut obs = vec![0.0; dim * n];
    let mut act = vec![0.0; 8 * n];
    let mut scratch = vec![0.0; actor.scratch_len()];
    let mut r = vec![0.0; n];
    let mut sums = vec![0.0; n];
    while env.alive().iter().any(|a| *a) {
        let alive = env.alive().to_vec();
        env.observations(&mut obs);
        for (o, a) in obs.chunks_exact(dim).zip(act.chunks_exact_mut(8)) {
            actor.forward(params, o, &mut scratch, a);
        }
        env.step(&act);
        reward.compute(env.fields(), &mut r);
        for ((s, x), on) in sums.iter_mut().zip(&r).zip(&alive) {
            if *on {
                *s += x;
            }
        }
    }
    sums.iter().enumerate().map(|(i, &s)| (s, env.progress(i), env.fallen(i))).collect()
}

/// Bir turun özeti
#[derive(Serialize, Clone, Debug)]
pub struct RobotRound {
    pub round: u32,
    pub steps: u64,
    pub mean_return: f32,
    /// Ekranda görünen deneme yürüyüşü (birkaç dizilişte denendiyse ilki)
    pub eval: RobotEval,
    /// Turdan sonraki deneme yürüyüşü sayısı (ders planında birkaç diziliş), puanlarının ve
    /// yollarının ortalaması, düşenler
    pub practice_walks: u32,
    pub practice_reward: f32,
    pub practice_distance: f32,
    pub practice_falls: u32,
    pub best_score: f32,
    /// Ders planında tur biterken her dersteki robot sayısı
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub lessons: Vec<u32>,
}

/// PPO ile eğitim: paralel robotlar, tek beyin
pub struct RobotTrainer {
    pub level: Arc<RobotLevel>,
    pub setup: RobotSetup,
    pub env: QuadrupedEnv,
    pub ppo: Ppo,
    pub reward: ProgramReward,
    pub rounds: Vec<RobotRound>,
    /// En iyi deneme yürüyüşünün ödül puanı, turu ve beyni
    pub best: Option<(f32, u32, Vec<f32>)>,
    /// Son deneme yürüyüşünün yolu ve görüntü kaydı
    pub last_path: Vec<[f32; 3]>,
    pub last_replay: Vec<f32>,
    pub seed: u64,
    /// Görünüm için: her robotun bu denemedeki ödül terimleri toplamı (robot × terim)
    pub terms: Vec<f32>,
    /// Deneme yürüyüşünün puanı için tek robotluk ödül
    practice_reward: ProgramReward,
}

impl RobotTrainer {
    pub fn new(level: Arc<RobotLevel>, setup: RobotSetup, program: Arc<RewardProgram>, seed: u64) -> RobotTrainer {
        Self::with_ppo(level, setup, program, seed, |_| {})
    }

    pub fn with_ppo(
        level: Arc<RobotLevel>,
        setup: RobotSetup,
        program: Arc<RewardProgram>,
        seed: u64,
        tweak: impl FnOnce(&mut PpoConfig),
    ) -> RobotTrainer {
        let n = setup.robots.max(2);
        let mut env = QuadrupedEnv::new(level.env_config(&setup, Walk::Training), n);
        let mut reward = ProgramReward::new(program.clone());
        let mut practice_reward = ProgramReward::new(program);
        for (k, v) in &setup.params {
            reward.set_param(k, *v);
            practice_reward.set_param(k, *v);
        }
        let rounds = level.def.limits.rounds.max(1) as u64;
        let mut cfg = PpoConfig {
            seed,
            hidden: setup.hidden(),
            learning_rate: setup.learning_rate(),
            num_steps: ROBOT_ROLLOUT_STEPS,
            total_steps: rounds * (ROBOT_ROLLOUT_STEPS * n) as u64,
            anneal_lr: true,
            init_log_std: setup.init_log_std(),
            gamma: setup.gamma(),
            ..PpoConfig::continuous_defaults()
        };
        tweak(&mut cfg);
        let mut ppo = Ppo::new(cfg, env.spec(), n);
        ppo.start(&mut env);
        RobotTrainer {
            level,
            setup,
            env,
            ppo,
            reward,
            rounds: Vec::new(),
            best: None,
            last_path: Vec::new(),
            last_replay: Vec::new(),
            seed,
            terms: Vec::new(),
            practice_reward,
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

    /// Ders planında şu an her dersteki robot sayısı (ders planı yoksa boş)
    pub fn lesson_counts(&self) -> Vec<u32> {
        let Some(p) = &self.env.config().lessons else { return Vec::new() };
        let mut c = vec![0u32; p.lessons.len()];
        for i in 0..self.env.num_agents() {
            c[self.env.lesson(i)] += 1;
        }
        c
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
        let mut eval = walk_robot(
            &self.level,
            &self.setup,
            &self.ppo.actor,
            &self.ppo.actor_params,
            Walk::Practice,
            self.seed ^ 0x5EED,
            true,
            Some(&mut self.practice_reward),
        );
        // Ders planında deneme birkaç dizilişte: beyni tek bir dizilişteki şansı seçmesin
        let mut walks = vec![(eval.reward_sum, eval.distance, eval.failed())];
        let layouts = self.level.def.lesson_plan.as_ref().map_or(1, |p| p.practice_layouts);
        if layouts > 1 {
            let seeds: Vec<u64> = (1..layouts as u64).map(|k| self.seed ^ 0x5EED ^ (k << 32)).collect();
            walks.extend(walk_layouts(
                &self.level,
                &self.setup,
                &self.ppo.actor,
                &self.ppo.actor_params,
                Walk::Practice,
                &seeds,
                &mut self.practice_reward,
            ));
        }
        let n = walks.len() as f32;
        let mean = walks.iter().map(|w| w.0).sum::<f32>() / n;
        // En iyi beyin: oyuncunun ödülüne göre en iyi deneme yürüyüşü (beyin ödülün istediğini yapar)
        let better = self.best.as_ref().is_none_or(|b| mean > b.0);
        if better {
            self.best = Some((mean, r, self.ppo.actor_params.clone()));
        }
        self.last_path = eval.path.clone();
        self.last_replay = std::mem::take(&mut eval.replay);
        self.rounds.push(RobotRound {
            round: r,
            steps: self.ppo.stats.global_step,
            mean_return: self.ppo.stats.recent_return,
            practice_walks: walks.len() as u32,
            practice_reward: mean,
            practice_distance: walks.iter().map(|w| w.1).sum::<f32>() / n,
            practice_falls: walks.iter().filter(|w| w.2).count() as u32,
            best_score: self.best.as_ref().map_or(mean, |b| b.0),
            lessons: self.lesson_counts(),
            eval,
        });
    }

    /// Sınava girecek beyin: deneme yürüyüşlerinin en iyisi (yoksa şimdiki)
    pub fn exam_params(&self) -> &[f32] {
        self.best.as_ref().map_or(&self.ppo.actor_params, |b| &b.2)
    }

    /// Şimdiki keşif gürültüsü (eylem başına σ ortalaması)
    pub fn exploration_sigma(&self) -> f32 {
        let ls = &self.ppo.log_std;
        if ls.is_empty() {
            return 0.0;
        }
        ls.iter().map(|x| x.exp()).sum::<f32>() / ls.len() as f32
    }
}

/// Sınavın sonucu
#[derive(Serialize, Clone, Debug)]
pub struct RobotExamReport {
    pub eval: RobotEval,
    pub stars: u32,
    pub star_ok: [bool; 3],
    pub hint: Option<String>,
    pub hint_observe: Option<String>,
    pub hint_question: Option<String>,
    pub hint_when: String,
    pub best_round: u32,
}

/// Sınav ölçülerinden yıldızlar ve ipucu
pub fn grade_robot(level: &RobotLevel, setup: &RobotSetup, eval: RobotEval, best_round: u32) -> RobotExamReport {
    let (stars, ok) = stars_of(level, setup, &eval);
    let d = &level.def;
    let mut whens: Vec<String> = Vec::new();
    if eval.failed() {
        if eval.pushes > 0 && d.exam_pushes.is_some() {
            whens.push("pushed".into());
        }
        if d.exam_terrain.is_some() {
            whens.push("trip".into());
        }
        if d.exam_payload_kg > 0.0 {
            whens.push("load".into());
        }
        whens.push("fallen".into());
    }
    if eval.distance < 1.0 && !eval.failed() {
        whens.push("still".into());
    }
    if eval.mean_height < 0.3 {
        whens.push("crawl".into());
    }
    // Ustalık ipucu (iki yıldız): yürüyüşün genel kusurlarından (enerji, yana kayma) ve "yavaş"
    // ipucundan önce gelir
    if stars == 2 {
        whens.push("third".into());
    }
    if eval.energy_per_m > 60.0 && eval.distance > 0.5 {
        whens.push("energy".into());
    }
    if eval.drift.abs() > 2.0 {
        whens.push("drift".into());
    }
    if eval.distance < 4.0 {
        whens.push("short".into());
    }
    if (1..3).contains(&stars) {
        whens.push("slow".into());
    }
    let mut hint = None;
    let mut hint_when = String::new();
    let mut hint_observe = None;
    let mut hint_question = None;
    'outer: for w in &whens {
        for h in &d.hints {
            if h.applies(w, setup) {
                hint = Some(h.text.clone());
                hint_observe = h.observe.clone();
                hint_question = h.question.clone();
                hint_when = w.clone();
                break 'outer;
            }
        }
    }
    RobotExamReport {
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

/// Sınav: en iyi beyin sınav koşullarında (engel, itme, yük), gürültüsüz yürür
pub fn robot_exam(level: &RobotLevel, setup: &RobotSetup, actor: &Mlp, params: &[f32], best_round: u32, rounds_used: u32) -> RobotExamReport {
    let mut eval = walk_robot(level, setup, actor, params, Walk::Exam, level.def.exam_seed, true, None);
    eval.rounds_used = rounds_used;
    eval.score = score(level, setup, &eval);
    grade_robot(level, setup, eval, best_round)
}

/// Bitişin adı (kabuk için)
pub fn robot_end_label(end: &str) -> &'static str {
    match end {
        "fallen" => "düştü",
        "timeout" => "süre doldu, ayakta",
        _ => "",
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::PathBuf;

    fn content() -> PathBuf {
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../content")
    }

    #[test]
    fn all_robot_levels_load() {
        let ids = list_robot_levels(&content());
        assert!(ids.len() >= 6, "seviyeler: {ids:?}");
        for id in ids {
            let lvl = RobotLevel::load(&content(), &id).unwrap();
            for s in [&lvl.def.garage, &lvl.def.solution] {
                load_robot_reward(&content(), &lvl, s).unwrap();
            }
            for r in &lvl.def.rewards {
                let mut s = lvl.def.garage.clone();
                s.reward = r.file.clone();
                load_robot_reward(&content(), &lvl, &s).unwrap();
            }
        }
    }

    /// Ders planlı deneme seviyesi: 1. seviyeye dört derslik plan eklenmiş hâli
    fn lesson_level() -> RobotLevel {
        let mut def = RobotLevel::load(&content(), "robot_01").unwrap().def;
        def.limits.lesson_option = true;
        def.lesson_plan = Some(LessonPlanDef {
            count: 4,
            max_cm: 12.0,
            pass_range: [1.0, 10.0],
            low: 0.8,
            start_x: 1.5,
            spacing: [0.9, 1.4],
            depth: [0.12, 0.3],
            length: 24.0,
            practice_layouts: 1,
            stuck_s: 0.0,
        });
        def.exam_terrain = Some(TerrainDef {
            start_x: 1.5,
            spacing: [0.9, 1.4],
            height: [0.08, 0.1],
            depth: [0.12, 0.3],
            length: 40.0,
        });
        def.garage.lessons = vec![0.0, 4.0, 7.0, 10.0];
        def.garage.pass_m = 3.0;
        def.solution = def.garage.clone();
        RobotLevel::from_def(def).unwrap()
    }

    #[test]
    fn lesson_plan_shapes_training_practice_and_exam() {
        let lvl = lesson_level();
        let s = lvl.def.garage.clone();
        let train = lvl.env_config(&s, Walk::Training);
        let plan = train.lessons.as_ref().expect("eğitimde ders planı var");
        assert_eq!((plan.lessons.len(), plan.pass_m, plan.fail_m), (4, 3.0, 1.5));
        assert!(plan.lessons[0].is_none(), "0 cm düz zemin");
        let h = plan.lessons[2].as_ref().unwrap().height;
        assert!((h[0] - 0.056).abs() < 1e-6 && (h[1] - 0.07).abs() < 1e-6);
        // Deneme yürüyüşü son dersin zemininde, sınav sınavın tahtalarında; ikisinde de ders yok
        let practice = lvl.env_config(&s, Walk::Practice);
        assert!(practice.lessons.is_none());
        assert!((practice.terrain.as_ref().unwrap().height[1] - 0.1).abs() < 1e-6);
        let exam = lvl.env_config(&s, Walk::Exam);
        assert!(exam.lessons.is_none());
        assert_eq!(exam.terrain.as_ref().unwrap().length, 40.0);
        // Sınırların dışı reddedilir
        let bad = |f: &dyn Fn(&mut RobotSetup)| {
            let mut b = s.clone();
            f(&mut b);
            lvl.check_setup(&b).is_err()
        };
        assert!(bad(&|b| b.lessons.clear()));
        assert!(bad(&|b| b.lessons.push(3.0)));
        assert!(bad(&|b| b.lessons[1] = 13.0));
        assert!(bad(&|b| b.pass_m = 0.5));
        assert!(lvl.check_setup(&s).is_ok());
        // Seçeneği olmayan seviyede plan yok sayılır
        let plain = RobotLevel::load(&content(), "robot_01").unwrap();
        assert!(plain.env_config(&s, Walk::Training).lessons.is_none());
    }

    #[test]
    fn robots_start_in_the_first_lesson_and_rounds_count_them() {
        let lvl = Arc::new(lesson_level());
        let setup = lvl.def.garage.clone();
        let prog = load_robot_reward(&content(), &lvl, &setup).unwrap();
        let mut t = RobotTrainer::new(lvl, setup, prog, 3);
        t.train_round();
        let c = &t.rounds.last().unwrap().lessons;
        assert_eq!(c.len(), 4);
        assert_eq!(c.iter().sum::<u32>() as usize, t.env.num_agents());
        assert_eq!(c[0] as usize, t.env.num_agents(), "ilk turda kimse 3 m yürüyemez");
    }

    #[test]
    fn hints_can_look_at_the_lesson_plan() {
        let hint: RobotHint = serde_json::from_str(r#"{"when":"short","text":"x","first_min_cm":6,"pass_min_m":2}"#).unwrap();
        let mut s = lesson_level().def.garage;
        assert!(!hint.applies("short", &s), "ilk ders düz");
        s.lessons[0] = 6.0;
        assert!(hint.applies("short", &s));
        s.pass_m = 1.0;
        assert!(!hint.applies("short", &s));
        let last: RobotHint = serde_json::from_str(r#"{"when":"short","text":"x","last_max_cm":5}"#).unwrap();
        let high: RobotHint = serde_json::from_str(r#"{"when":"short","text":"x","last_min_cm":5}"#).unwrap();
        assert!(!last.applies("short", &s) && high.applies("short", &s));
        s.lessons[3] = 4.0;
        assert!(last.applies("short", &s) && !high.applies("short", &s));
        let early: RobotHint = serde_json::from_str(r#"{"when":"short","text":"x","pass_max_m":6}"#).unwrap();
        assert!(early.applies("short", &s), "geçme yolu 1 m");
        s.pass_m = 8.0;
        assert!(!early.applies("short", &s));
    }

    #[test]
    fn robot_training_is_deterministic() {
        let lvl = Arc::new(RobotLevel::load(&content(), "robot_01").unwrap());
        let setup = lvl.def.solution.clone();
        let prog = load_robot_reward(&content(), &lvl, &setup).unwrap();
        let run = || {
            let mut t = RobotTrainer::new(lvl.clone(), setup.clone(), prog.clone(), 7);
            for _ in 0..2 {
                t.train_round();
            }
            (t.rounds.last().unwrap().eval.score, t.env.state_hash())
        };
        assert_eq!(run(), run());
    }
}
