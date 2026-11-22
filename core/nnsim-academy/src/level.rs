//! Seviye dosyası (`content/levels/*.json`) ve garaj kurulumu.

use nnsim_envs::{CameraConfig, CarEnvConfig, Track, World, WorldDef};
use nnsim_nn::{Activation, Mlp};
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;

pub const LEVEL_FORMAT: &str = "nnsim.level/0.1";

#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
pub struct LidarSetup {
    pub rays: usize,
    pub fov_deg: f32,
    pub range_m: f32,
}

#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
pub struct BrainSetup {
    /// Gizli katman sayısı
    #[serde(deserialize_with = "de_usize")]
    pub layers: usize,
    /// Katman başına nöron
    #[serde(deserialize_with = "de_usize")]
    pub neurons: usize,
}

/// Tamsayı alanı: kabuktan gelen JSON'da sayılar ondalıklı (ör. 2.0) yazılabilir
pub fn de_usize<'de, D: serde::Deserializer<'de>>(d: D) -> Result<usize, D::Error> {
    let v = f64::deserialize(d)?;
    if v < 0.0 || v.fract() != 0.0 {
        return Err(serde::de::Error::custom(format!("tamsayı bekleniyordu: {v}")));
    }
    Ok(v as usize)
}

/// Oyuncunun garajda kurduğu araç: sensörler, beyin, ödül
#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
pub struct Setup {
    pub lidar: LidarSetup,
    /// Kamera sütun sayısı (16, 24 ya da 32); yoksa kamera kapalı
    #[serde(default)]
    pub camera: Option<usize>,
    pub brain: BrainSetup,
    pub population: usize,
    /// Ödül programı dosyası (`content/rewards/` altında)
    pub reward: String,
    /// Ödülün kaydırıcı değerleri (dosyadaki varsayılanların üstüne)
    #[serde(default)]
    pub params: BTreeMap<String, f32>,
    /// Oyuncunun düzenlediği ödül kodu (garajın kod panelinden); yoksa kartın dosyası (`reward`)
    /// kullanılır
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward_code: Option<String>,
}

impl Setup {
    /// Sensör puanı: LIDAR ışını başına 0,5; kamera 16/24/32 sütun için 3/4/5
    pub fn sensor_points(&self) -> f32 {
        let cam = match self.camera {
            None => 0.0,
            Some(c) if c <= 16 => 3.0,
            Some(c) if c <= 24 => 4.0,
            Some(_) => 5.0,
        };
        0.5 * self.lidar.rays as f32 + cam
    }

    pub fn neurons(&self) -> usize {
        self.brain.layers * self.brain.neurons
    }

    /// Beynin giriş boyutu: LIDAR + kameranın tespit ettiği nesneler (3 × 4 değer) + hız
    pub fn obs_dim(&self) -> usize {
        let cam = if self.camera.is_some() { 3 * nnsim_envs::car_env::CAM_OBJECT_VALUES } else { 0 };
        self.lidar.rays + cam + 1
    }

    pub fn mlp(&self) -> Mlp {
        let mut sizes = vec![self.obs_dim()];
        for _ in 0..self.brain.layers {
            sizes.push(self.brain.neurons);
        }
        sizes.push(2);
        Mlp::new(&sizes, Activation::Tanh)
    }
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct Limits {
    /// Eğitim bütçesi (nesil)
    pub generations: u32,
    /// En çok sensör puanı
    pub sensor_points: f32,
    /// En çok toplam nöron
    pub max_neurons: usize,
    #[serde(default = "max_rays_default")]
    pub max_rays: usize,
    /// Kamera bu seviyede kullanılabilir mi
    #[serde(default)]
    pub camera: bool,
    /// Kameranın menzili (m)
    #[serde(default = "camera_range_default")]
    pub camera_range_m: f32,
    /// LIDAR gürültüsü (m); seviyenin koşulu, oyuncu seçmez
    #[serde(default)]
    pub lidar_noise_m: f32,
    #[serde(default = "pop_default")]
    pub max_population: usize,
    /// Her nesilde her araba kaç farklı dünyada denenir (değişen dünyalı seviyelerde 1'den büyük:
    /// şanslı tek bir denemeyle değil, her dünyada iyi olanlar seçilir)
    #[serde(default = "worlds_default")]
    pub worlds_per_generation: u32,
}

fn worlds_default() -> u32 {
    1
}

fn max_rays_default() -> usize {
    32
}
fn camera_range_default() -> f32 {
    25.0
}
fn pop_default() -> usize {
    200
}

/// Üç yıldızın üçüncüsünün koşulu
#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
#[serde(tag = "kind", rename_all = "snake_case")]
pub enum ThirdStar {
    /// En çok bu kadar nesilde
    MaxGenerations { value: u32 },
    /// En çok bu kadar LIDAR ışınıyla
    MaxRays { value: usize },
    /// Yaya yakınında hız hiç bu değeri aşmasın (m/s)
    MaxSpeedNearPedestrian { value: f32 },
    /// Sınav pistlerinin (`tests`) hepsinde de tur
    Tests,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct Goals {
    /// Yıldızların oyuncuya gösterilen metinleri
    pub texts: [String; 3],
    /// İki yıldız için tur süresi sınırı (s)
    pub lap_time_s: f32,
    pub third: ThirdStar,
}

/// Sınav: eğitimde görülmemiş bir pist ya da dünya
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct TestDef {
    /// Kullanıcıya görünen ad
    pub name: String,
    /// Pist (verilmezse seviyenin pisti)
    #[serde(default)]
    pub track: Option<String>,
    /// Dünya (verilmezse seviyenin dünyası; başka pistte ise boş)
    #[serde(default)]
    pub world: Option<WorldDef>,
    pub seed: u64,
    /// LIDAR gürültüsünün çarpanı (Gece Sürüşü)
    #[serde(default = "one_f")]
    pub noise_scale: f32,
}

fn one_f() -> f32 {
    1.0
}

#[derive(Deserialize, Serialize, Clone, Copy, Debug)]
pub struct PedestrianSafety {
    /// Yayaya bu uzaklıktan yakın ...
    pub distance_m: f32,
    /// ... ve bu hızdan hızlı geçmek ihlaldir
    pub speed_mps: f32,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct Feature {
    pub title: String,
    pub text: String,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct Hint {
    /// Ne olunca: wall, obstacle, pedestrian, stuck, timeout, wrong_way, slow, tests
    pub when: String,
    /// Açık çözüm (üçüncü kademe)
    pub text: String,
    /// Kademeli ipucu: birinci kademe gözlem (ne oldu, nereye bakmalı; neden ve çözüm yok), ikinci
    /// kademe yönlendiren soru. Kabuk sınavın kaçıncı denemesi olduğuna göre birini gösterir.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub observe: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub question: Option<String>,
    /// Verilirse ipucu yalnızca kurulumda kamera varken (true) ya da yokken (false) gösterilir
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub camera: Option<bool>,
}

impl Hint {
    /// Bu ipucu, bu sonuçta ve bu kurulumda gösterilir mi?
    pub fn applies(&self, when: &str, setup: &Setup) -> bool {
        self.when == when && self.camera.is_none_or(|c| c == setup.camera.is_some())
    }
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct RewardChoice {
    pub file: String,
    pub title: String,
    pub text: String,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct LevelDef {
    pub format: String,
    pub id: String,
    pub number: u32,
    pub title: String,
    pub concept: String,
    pub story: String,
    #[serde(default)]
    pub new_feature: Option<Feature>,
    pub track: String,
    #[serde(default = "episode_default")]
    pub episode_s: f32,
    #[serde(default = "stuck_default")]
    pub stuck_window_s: f32,
    #[serde(default)]
    pub world: WorldDef,
    /// Yaya güvenliği kuralı (yaya geçitli seviyelerde)
    #[serde(default)]
    pub pedestrian_safety: Option<PedestrianSafety>,
    pub limits: Limits,
    /// Garajdaki hazır kurulum (bilerek eksik)
    pub garage: Setup,
    /// Kalibrasyon için örnek çözüm (oyuncuya gösterilmez)
    pub solution: Setup,
    pub goals: Goals,
    /// Sınav dünyasının tohumu (eğitimdekilerden farklı)
    #[serde(default = "exam_seed_default")]
    pub exam_seed: u64,
    #[serde(default)]
    pub tests: Vec<TestDef>,
    #[serde(default)]
    pub hints: Vec<Hint>,
    /// Garajda kart olarak sunulan ödüller (1. seviye)
    #[serde(default)]
    pub reward_choices: Vec<RewardChoice>,
    /// Gece (yalnızca görüntü: karanlık gökyüzü, farlar)
    #[serde(default)]
    pub night: bool,
    /// Brifingdeki "Tahmin et" sorusu
    #[serde(default)]
    pub prediction: Option<Prediction>,
    /// "Ödülü sen yaz" gibi serbest seviyeler: ilk eğitim kilidi ve tahmin sorusu yok, garaj baştan açık
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub free_garage: bool,
}

/// Brifingdeki tahmin sorusu: oyuncu eğitimin başında ne olacağını tahmin eder
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct Prediction {
    pub question: String,
    pub options: Vec<String>,
    /// Doğru seçeneğin dizini
    pub answer: usize,
    /// Cevaptan sonra gösterilen açıklama
    pub explain: String,
}

fn episode_default() -> f32 {
    90.0
}
fn stuck_default() -> f32 {
    3.0
}
fn exam_seed_default() -> u64 {
    0xE7A3_0001
}

/// Pisti ve dünyası yüklenmiş bir sınav
pub struct TestCase {
    pub name: String,
    pub track: Arc<Track>,
    pub world: Option<Arc<World>>,
    pub seed: u64,
    pub noise_scale: f32,
}

/// Yüklenmiş seviye
pub struct Level {
    pub def: LevelDef,
    pub track: Arc<Track>,
    pub world: Option<Arc<World>>,
    pub tests: Vec<TestCase>,
}

fn load_track(content: &Path, name: &str) -> Result<Arc<Track>, String> {
    let t = Track::load(&content.join("tracks").join(format!("{name}.json")))?;
    t.validate()?;
    Ok(Arc::new(t))
}

impl Level {
    pub fn load(content: &Path, id: &str) -> Result<Level, String> {
        let path = content.join("levels").join(format!("{id}.json"));
        let text = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: LevelDef =
            serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        Level::from_def(content, def)
    }

    pub fn from_def(content: &Path, def: LevelDef) -> Result<Level, String> {
        if def.format != LEVEL_FORMAT {
            return Err(format!("bilinmeyen seviye biçimi: {}", def.format));
        }
        let track = load_track(content, &def.track)?;
        let world = if def.world.is_empty() {
            None
        } else {
            Some(Arc::new(World::new(def.world.clone(), &track)?))
        };
        let mut tests = Vec::new();
        for t in &def.tests {
            let (tr, w) = match &t.track {
                Some(name) if name != &def.track => {
                    let tr = load_track(content, name)?;
                    let w = match &t.world {
                        Some(wd) if !wd.is_empty() => Some(Arc::new(World::new(wd.clone(), &tr)?)),
                        _ => None,
                    };
                    (tr, w)
                }
                _ => {
                    let w = match &t.world {
                        Some(wd) if !wd.is_empty() => Some(Arc::new(World::new(wd.clone(), &track)?)),
                        Some(_) => None,
                        None => world.clone(),
                    };
                    (track.clone(), w)
                }
            };
            tests.push(TestCase {
                name: t.name.clone(),
                track: tr,
                world: w,
                seed: t.seed,
                noise_scale: t.noise_scale,
            });
        }
        let lvl = Level {
            def,
            track,
            world,
            tests,
        };
        lvl.check_setup(&lvl.def.garage)
            .map_err(|e| format!("{}: hazır kurulum: {e}", lvl.def.id))?;
        lvl.check_setup(&lvl.def.solution)
            .map_err(|e| format!("{}: örnek çözüm: {e}", lvl.def.id))?;
        Ok(lvl)
    }

    /// Kurulum seviyenin bütçesine uyuyor mu
    pub fn check_setup(&self, s: &Setup) -> Result<(), String> {
        let l = &self.def.limits;
        if s.lidar.rays == 0 || s.lidar.rays > l.max_rays {
            return Err(format!("LIDAR ışını 1–{} olmalı", l.max_rays));
        }
        if s.camera.is_some() && !l.camera {
            return Err("bu seviyede kamera yok".into());
        }
        if let Some(c) = s.camera {
            if ![16, 24, 32].contains(&c) {
                return Err("kamera 16, 24 ya da 32 sütun olmalı".into());
            }
        }
        if s.sensor_points() > l.sensor_points + 1e-3 {
            return Err(format!(
                "sensör puanı {} > {}",
                s.sensor_points(),
                l.sensor_points
            ));
        }
        if s.neurons() > l.max_neurons || s.brain.layers == 0 || s.brain.neurons == 0 {
            return Err(format!("beyin 1–{} nöron olmalı", l.max_neurons));
        }
        if s.population < 10 || s.population > l.max_population {
            return Err(format!("popülasyon 10–{} olmalı", l.max_population));
        }
        if !(5.0..=60.0).contains(&s.lidar.range_m) || !(30.0..=360.0).contains(&s.lidar.fov_deg) {
            return Err("LIDAR menzili 5–60 m, açısı 30–360° olmalı".into());
        }
        Ok(())
    }

    /// Bu kurulumla ortam ayarları (dünya tohumu sonra verilir)
    pub fn env_config(&self, s: &Setup, world_seed: u64, noise_scale: f32) -> CarEnvConfig {
        let l = &self.def.limits;
        CarEnvConfig {
            episode_s: self.def.episode_s,
            rays: s.lidar.rays,
            fov_deg: s.lidar.fov_deg,
            ray_range_m: s.lidar.range_m,
            stuck_window_s: self.def.stuck_window_s,
            heading_obs: false,
            ray_noise_m: l.lidar_noise_m * noise_scale,
            camera: s.camera.map(|c| CameraConfig {
                range_m: l.camera_range_m,
                ..CameraConfig::with_columns(c)
            }),
            world_seed,
            pedestrian_safety: self.def.pedestrian_safety.map(|p| (p.distance_m, p.speed_mps)),
            ..CarEnvConfig::default()
        }
    }
}
