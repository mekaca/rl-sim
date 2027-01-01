//! Uçak Akademisi: pervaneli eğitim uçağı seviyeleri (`content/ucak/*.json`), garaj kurulumu (beyin,
//! paralel uçak sayısı, öğrenme hızı, keşif, müfredat, eğitimde rüzgâr, ödül), pekiştirmeli öğrenmeyle
//! (PPO) eğitim, her turdan sonra deneme uçuşu, sınav ve yıldızlar.
//!
//! Uçuş Akademisi'ndeki drone'lar gibi tek bir beyin, paralel uçan uçakların deneyiminden öğrenir.
//! Bir "tur" PPO'nun bir güncellemesidir: her uçak 128 adım (5,12 sn) uçar, toplanan deneyimle beyin
//! güncellenir. Turdan sonra beyin gürültüsüz (ortalama eylemle) bir kez uçurulur: bu deneme uçuşu
//! ilerlemeyi gösterir ve en iyi beyni seçer; sınavda en iyi beyin uçar.
//!
//! Üç görev var: **rota** (pistten kalk, rota noktalarına var), **iniş** (son yaklaşmadan piste in,
//! pistte dur) ve **meydan turu** (pistten kalk, rotayı tamamla, aynı piste in). Uçağın fiziği ve
//! görevler `nnsim_envs::plane_env` içinde.

use crate::level::{de_usize, BrainSetup, Feature, Prediction, RewardChoice};
use crate::ucus::{FlightGoals, WindDef};
use nnsim_algos::{Ppo, PpoConfig};
use nnsim_core::BatchEnv;
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::plane_env::CircuitConfig;
use nnsim_envs::{LandingConfig, PlaneEnd, PlaneEnv, PlaneEnvConfig, Route};
use nnsim_nn::Mlp;
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;

pub const PLANE_FORMAT: &str = "nnsim.ucak/0.1";
/// PPO: uçak başına tur başına adım (5,12 sn uçuş)
pub const PLANE_ROLLOUT_STEPS: usize = 128;
/// PPO'nun entropi katsayısı (keşfi canlı tutan ek ödül)
pub const PLANE_ENT_COEF: f32 = 0.01;

fn exploration_default() -> String {
    "orta".into()
}

fn variety_default() -> bool {
    true
}

fn starts_default() -> [f32; 3] {
    [1.0, 0.0, 0.0]
}

fn is_starts_default(s: &[f32; 3]) -> bool {
    *s == starts_default()
}

#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
pub struct PlaneSetup {
    pub brain: BrainSetup,
    /// Paralel uçan uçak sayısı (deneyim toplayan kopyalar)
    #[serde(deserialize_with = "de_usize")]
    pub planes: usize,
    /// Öğrenme hızı: "yavas", "orta", "hizli"
    pub learning: String,
    /// Keşif (eğitimin başındaki eylem gürültüsü): "az" (σ 0,25), "orta" (σ 0,5), "cok" (σ 1)
    #[serde(default = "exploration_default")]
    pub exploration: String,
    /// Müfredat: eğitim bölümlerinin bu oranı kolay başlar (rotada havada, kalkış yolunda; inişte
    /// piste yakın). 0..1; sınav her zaman baştan başlar.
    #[serde(default)]
    pub curriculum: f32,
    /// Eğitimde rüzgâr (seviyede seçenek açıksa)
    #[serde(default)]
    pub wind_training: bool,
    /// İniş görevinde eğitim yaklaşmaları çeşitli mi (her biri biraz farklı yerden ve yükseklikten);
    /// yalnızca seviyede seçenek açıksa bir anlamı var, yoksa çeşitlilik hep açık
    #[serde(default = "variety_default")]
    pub variety: bool,
    /// Meydan turunda eğitim uçuşlarının başladığı yerlerin payları: pist başı, rota (her nokta eşit),
    /// son yaklaşma; toplamı 1 olmak zorunda değil. Deneme uçuşu ve sınav hep pist başından.
    #[serde(default = "starts_default", skip_serializing_if = "is_starts_default")]
    pub starts: [f32; 3],
    pub reward: String,
    #[serde(default)]
    pub params: BTreeMap<String, f32>,
    /// Oyuncunun düzenlediği ödül kodu (garajın kod panelinden); yoksa kartın dosyası (`reward`)
    /// kullanılır
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward_code: Option<String>,
}

impl PlaneSetup {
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

    /// Eğitim uçuşlarının payları, toplamı 1 (hepsi 0 ise pist başı)
    pub fn start_shares(&self) -> [f32; 3] {
        let s = self.starts.map(|x| x.max(0.0));
        let total: f32 = s.iter().sum();
        if total > 0.0 {
            s.map(|x| x / total)
        } else {
            starts_default()
        }
    }
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct PlaneLimits {
    /// Eğitim bütçesi (tur = PPO güncellemesi)
    pub rounds: u32,
    pub max_neurons: usize,
    pub max_planes: usize,
    /// Garajda görünen seçenekler
    #[serde(default)]
    pub curriculum_option: bool,
    #[serde(default)]
    pub exploration_option: bool,
    #[serde(default)]
    pub wind_option: bool,
    /// İniş görevinde "çeşitli yaklaşmalar" seçeneği
    #[serde(default)]
    pub variety_option: bool,
    /// Meydan turunda eğitim uçuşlarının nereden başlayacağı garajda seçilir (`PlaneSetup::starts`)
    #[serde(default)]
    pub starts_option: bool,
}

fn approach_dist_default() -> f32 {
    1000.0
}
fn approach_speed_default() -> f32 {
    33.0
}
fn glide_default() -> f32 {
    3.0
}
fn aim_default() -> f32 {
    250.0
}

/// İniş görevinin başlangıcı: süzülüş yolu ve sapmalar
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct ApproachDef {
    /// Nişan noktasına uzaklık (m)
    #[serde(default = "approach_dist_default")]
    pub dist_m: f32,
    #[serde(default = "approach_speed_default")]
    pub speed: f32,
    /// Süzülüş açısı (derece) ve nişan noktasının pist başından uzaklığı (m)
    #[serde(default = "glide_default")]
    pub glide_deg: f32,
    #[serde(default = "aim_default")]
    pub aim_m: f32,
    /// Süzülüş yoluna göre sabit sapma: yana (m, sola +), irtifa (m), yön (derece, sola +)
    #[serde(default)]
    pub offset: [f32; 3],
    /// Eğitimde her bölüme eklenen rastgele sapmanın genliği (aynı sırayla); sınavda yok
    #[serde(default)]
    pub jitter: [f32; 3],
}

impl Default for ApproachDef {
    fn default() -> Self {
        ApproachDef {
            dist_m: approach_dist_default(),
            speed: approach_speed_default(),
            glide_deg: glide_default(),
            aim_m: aim_default(),
            offset: [0.0; 3],
            jitter: [0.0; 3],
        }
    }
}

/// Meydan turu: rotanın ortasından başlayan eğitim uçuşları
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct CircuitDef {
    /// Rota noktasından başlayan uçuşların hızı (m/s) ve rastgele sapmanın genliği: yana (m), irtifa
    /// (m), yön (derece)
    pub leg_speed: f32,
    pub jitter: [f32; 3],
    /// Uçuş bacağın neresinden başlar: 0 hep başından, 0,8 bacağın ilk %80'inde rastgele bir yerden
    pub spread: f32,
    /// Sıradaki hedeften, bacağın başındaki uzaklıktan bu kadar daha uzağa giden uçak rotadan
    /// uzaklaşmış sayılır (m; 0 = yok)
    pub stray_m: f32,
    /// Son yaklaşmadan başlayan uçuşların bu kadarı piste daha yakın başlar (0..1)
    pub near: f32,
    /// Öğrenmenin ufku (PPO'nun γ'sı): tur uzun, ödülü geç gelir
    pub gamma: f32,
    /// Keşif gürültüsünün (σ) üst sınırı (0 = yok; bkz. `PpoConfig::max_log_std`)
    #[serde(default)]
    pub max_sigma: f32,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct PlaneHint {
    /// Bitiş nedeni ("nose", "wing_tip", "hard_landing", "lost", "off_runway", "timeout") ya da
    /// durum ("taxi", "coward", "climb", "few_waypoints", "no_touchdown", "hard", "short", "long",
    /// "offset", "slow", "third")
    pub when: String,
    pub text: String,
    /// Kademeli ipucu: gözlem (birinci kademe) ve yönlendiren soru (ikinci kademe); `text` açık çözüm
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub observe: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub question: Option<String>,
    /// Yalnızca müfredat açıkken (true) ya da kapalıyken (false)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub curriculum: Option<bool>,
    /// Yalnızca eğitimde rüzgâr açıkken (true) ya da kapalıyken (false)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub wind: Option<bool>,
    /// Yalnızca bu ödül dosyasıyla
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward: Option<String>,
    /// Yalnızca bu keşif ayarıyla
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub exploration: Option<String>,
    /// Yalnızca çeşitli yaklaşmalar açıkken (true) ya da kapalıyken (false)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub variety: Option<bool>,
    /// Meydan turunda: pist başından, rotadan ve son yaklaşmadan başlayan eğitim uçuşu varken (true)
    /// ya da yokken (false)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub from_runway: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub from_route: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub from_final: Option<bool>,
}

impl PlaneHint {
    pub fn applies(&self, when: &str, setup: &PlaneSetup) -> bool {
        self.when == when
            && self.curriculum.is_none_or(|c| c == (setup.curriculum > 0.0))
            && self.wind.is_none_or(|w| w == setup.wind_training)
            && self.reward.as_ref().is_none_or(|r| *r == setup.reward)
            && self.exploration.as_ref().is_none_or(|e| *e == setup.exploration)
            && self.variety.is_none_or(|v| v == setup.variety)
            && [self.from_runway, self.from_route, self.from_final]
                .iter()
                .zip(setup.start_shares())
                .all(|(want, share)| want.is_none_or(|v| v == (share > 0.0)))
    }
}

fn first_seed_default() -> u64 {
    1
}

fn exam_seed_default() -> u64 {
    0xA1_0001
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct PlaneLevelDef {
    pub format: String,
    pub id: String,
    pub number: u32,
    pub title: String,
    pub concept: String,
    pub story: String,
    #[serde(default)]
    pub new_feature: Option<Feature>,
    /// Rota: `content/routes/<ad>.json` (pist ve rota noktaları)
    pub route: String,
    #[serde(default)]
    pub exam_route: Option<String>,
    /// "route" (kalkış ve rota), "landing" (iniş) ya da "circuit" (meydan turu)
    pub task: String,
    pub episode_s: f32,
    /// Rota görevinde bu kadar noktaya varınca uçuş başarıyla biter (0 = süre dolana kadar)
    #[serde(default)]
    pub finish_waypoints: u32,
    /// İniş görevi: eğitimde ve sınavda başlangıç (sınavın ayrıysa `exam_approach`)
    #[serde(default)]
    pub approach: Option<ApproachDef>,
    #[serde(default)]
    pub exam_approach: Option<ApproachDef>,
    /// Meydan turu: rotanın ortasından başlayan eğitim uçuşları (iniş `approach`'tan)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub circuit: Option<CircuitDef>,
    /// Eğitim rüzgârı ("eğitimde rüzgâr" seçilince ya da `always_wind`)
    #[serde(default)]
    pub wind: Option<WindDef>,
    /// Sınav rüzgârı
    #[serde(default)]
    pub exam_wind: Option<WindDef>,
    #[serde(default)]
    pub always_wind: bool,
    pub limits: PlaneLimits,
    pub garage: PlaneSetup,
    pub solution: PlaneSetup,
    pub goals: FlightGoals,
    #[serde(default)]
    pub hints: Vec<PlaneHint>,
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
    /// Oyuncunun ilk eğitiminin tohumu; sonrakiler birer artar (kabuk, `attempt_seed`). İlk eğitim
    /// seviyenin anlattığı davranışı göstersin diye, ölçülen tohumlardan tipik biri seçilir.
    #[serde(default = "first_seed_default")]
    pub first_seed: u64,
}

/// Hangi uçuş: eğitim (paralel uçaklar), deneme (her turdan sonra) ya da sınav
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Flight {
    Training,
    Practice,
    Exam,
}

pub struct PlaneLevel {
    pub def: PlaneLevelDef,
    pub route: Arc<Route>,
    pub exam_route: Arc<Route>,
}

impl PlaneLevel {
    pub fn load(content: &Path, id: &str) -> Result<PlaneLevel, String> {
        let path = content.join("ucak").join(format!("{id}.json"));
        let text = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: PlaneLevelDef = serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        PlaneLevel::from_def(content, def)
    }

    pub fn from_def(content: &Path, def: PlaneLevelDef) -> Result<PlaneLevel, String> {
        if def.format != PLANE_FORMAT {
            return Err(format!("bilinmeyen uçak seviyesi biçimi: {}", def.format));
        }
        if !matches!(def.task.as_str(), "route" | "landing" | "circuit") {
            return Err(format!("{}: görev 'route', 'landing' ya da 'circuit' olmalı", def.id));
        }
        if def.task == "circuit" && (def.circuit.is_none() || def.approach.is_none()) {
            return Err(format!("{}: meydan turunda 'circuit' ve 'approach' verilmeli", def.id));
        }
        let load = |name: &str| -> Result<Arc<Route>, String> {
            Ok(Arc::new(Route::load(&content.join("routes").join(format!("{name}.json")))?))
        };
        let route = load(&def.route)?;
        let exam_route = match &def.exam_route {
            Some(n) => load(n)?,
            None => route.clone(),
        };
        if def.task != "landing" && (route.waypoints.is_empty() || exam_route.waypoints.is_empty()) {
            return Err(format!("{}: rota görevinde rota noktası olmalı", def.id));
        }
        let lvl = PlaneLevel { def, route, exam_route };
        lvl.check_setup(&lvl.def.garage).map_err(|e| format!("{}: başlangıç kurulumu: {e}", lvl.def.id))?;
        lvl.check_setup(&lvl.def.solution).map_err(|e| format!("{}: çözüm: {e}", lvl.def.id))?;
        Ok(lvl)
    }

    pub fn is_landing(&self) -> bool {
        self.def.task == "landing"
    }

    /// Meydan turu: kalkış, rota ve iniş bir arada
    pub fn is_circuit(&self) -> bool {
        self.def.task == "circuit"
    }

    /// Beynin giriş sayısı (rotada 20, inişte 25, meydan turunda 26)
    pub fn obs_dim(&self, setup: &PlaneSetup) -> usize {
        self.env_config(setup, false).obs_dim()
    }

    /// Kurulum seviyenin sınırlarına uyuyor mu?
    pub fn check_setup(&self, s: &PlaneSetup) -> Result<(), String> {
        let l = &self.def.limits;
        if s.neurons() > l.max_neurons {
            return Err(format!("en çok {} nöron", l.max_neurons));
        }
        if s.planes < 2 || s.planes > l.max_planes {
            return Err(format!("uçak sayısı 2–{}", l.max_planes));
        }
        if s.brain.layers == 0 || s.brain.layers > 3 || s.brain.neurons == 0 {
            return Err("beyin 1–3 katman olmalı".into());
        }
        if !(0.0..=1.0).contains(&s.curriculum) {
            return Err("müfredat oranı 0–1 olmalı".into());
        }
        if !matches!(s.exploration.as_str(), "az" | "orta" | "cok") {
            return Err("keşif 'az', 'orta' ya da 'cok' olmalı".into());
        }
        if self.is_circuit() && !s.starts.iter().any(|x| *x > 0.0) {
            return Err("en az bir başlangıç yerine pay ver".into());
        }
        Ok(())
    }

    pub fn training_wind(&self, setup: &PlaneSetup) -> nnsim_envs::Wind {
        let on = self.def.always_wind || (self.def.limits.wind_option && setup.wind_training);
        match (&self.def.wind, on) {
            (Some(w), true) => w.to_wind(),
            _ => nnsim_envs::Wind::default(),
        }
    }

    /// Eğitim ortamının ayarı: müfredat ve rastgele sapmalar dahil
    pub fn env_config(&self, setup: &PlaneSetup, exam: bool) -> PlaneEnvConfig {
        self.env_config_for(setup, if exam { Flight::Exam } else { Flight::Training })
    }

    /// Ortamın ayarı. Eğitimde müfredat ve rastgele sapmalar var; deneme uçuşu eğitim rotasında ve
    /// eğitim rüzgârında, ama sınav gibi baştan (pistten ya da yaklaşmanın başından) başlar; sınav
    /// sınav rotasında ve sınav rüzgârında.
    pub fn env_config_for(&self, setup: &PlaneSetup, flight: Flight) -> PlaneEnvConfig {
        let exam = flight == Flight::Exam;
        let fixed = flight != Flight::Training;
        let wind = if exam {
            self.def.exam_wind.as_ref().map(|w| w.to_wind()).unwrap_or_default()
        } else {
            self.training_wind(setup)
        };
        let landing = if self.is_landing() || self.is_circuit() {
            let a = if exam {
                self.def.exam_approach.clone().or_else(|| self.def.approach.clone())
            } else {
                self.def.approach.clone()
            }
            .unwrap_or_default();
            Some(LandingConfig {
                glide: a.glide_deg.to_radians(),
                aim_m: a.aim_m,
                start_dist: a.dist_m,
                start_speed: a.speed,
                offset: [a.offset[0], a.offset[1], a.offset[2].to_radians()],
                jitter: if fixed || (self.def.limits.variety_option && !setup.variety) {
                    [0.0; 3]
                } else {
                    [a.jitter[0], a.jitter[1], a.jitter[2].to_radians()]
                },
                near_start: match &self.def.circuit {
                    _ if fixed => 0.0,
                    Some(c) => c.near,
                    None => setup.curriculum,
                },
                ..LandingConfig::default()
            })
        } else {
            None
        };
        // Meydan turunda eğitim uçuşları oyuncunun paylarıyla pist başından, rotadan ya da son
        // yaklaşmadan başlar; deneme uçuşu ve sınav hep pist başından
        let circuit = self.def.circuit.as_ref().filter(|_| self.is_circuit()).map(|c| {
            let legs = if exam { &self.exam_route } else { &self.route }.waypoints.len();
            let [runway, path, last] = if fixed { starts_default() } else { setup.start_shares() };
            let mut starts = vec![path / (legs.max(2) - 1) as f32; legs + 1];
            starts[0] = runway;
            starts[legs] = last;
            CircuitConfig {
                starts,
                leg_speed: c.leg_speed,
                jitter: if fixed { [0.0; 3] } else { [c.jitter[0], c.jitter[1], c.jitter[2].to_radians()] },
                spread: if fixed { 0.0 } else { c.spread },
                stray_m: c.stray_m,
            }
        });
        PlaneEnvConfig {
            episode_s: self.def.episode_s,
            airborne_start: if fixed || landing.is_some() { 0.0 } else { setup.curriculum },
            wind,
            finish_waypoints: self.def.finish_waypoints,
            landing,
            circuit,
            ..PlaneEnvConfig::default()
        }
    }
}

/// Seviyenin alanlarıyla bir ödül dosyasını derler
pub fn load_plane_reward(content: &Path, level: &PlaneLevel, setup: &PlaneSetup) -> Result<Arc<RewardProgram>, String> {
    if let Some(code) = &setup.reward_code {
        return compile_plane_reward(level, setup, code).map_err(|e| format!("ödül kodu: {e}"));
    }
    let path = content.join("rewards").join(&setup.reward);
    let src = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    compile_plane_reward(level, setup, &src).map_err(|e| format!("{}: {e}", setup.reward))
}

/// Ödülün okuyabileceği alanlar: (ad, genişlik)
pub fn plane_reward_fields(level: &PlaneLevel, setup: &PlaneSetup) -> Vec<(String, usize)> {
    let probe = PlaneEnv::new(level.route.clone(), level.env_config(setup, false), 1);
    crate::field_list(probe.fields())
}

pub fn compile_plane_reward(level: &PlaneLevel, setup: &PlaneSetup, src: &str) -> Result<Arc<RewardProgram>, String> {
    let probe = PlaneEnv::new(level.route.clone(), level.env_config(setup, false), 1);
    RewardProgram::compile(src, probe.fields()).map(Arc::new).map_err(|e| e.to_string())
}

/// `content/ucak` altındaki uçak seviyeleri, numara sırasıyla
pub fn list_plane_levels(content: &Path) -> Vec<String> {
    let mut v: Vec<(u32, String)> = Vec::new();
    if let Ok(rd) = std::fs::read_dir(content.join("ucak")) {
        for e in rd.flatten() {
            let p = e.path();
            if p.extension().is_some_and(|x| x == "json") {
                if let Ok(text) = std::fs::read_to_string(&p) {
                    if let Ok(d) = serde_json::from_str::<PlaneLevelDef>(&text) {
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
pub struct PlaneEval {
    pub end: String,
    pub time_s: f32,
    /// Yerden kesilme anı (s) ve yeri: pist başından uzaklık (m)
    pub liftoff_s: Option<f32>,
    pub liftoff_along: Option<f32>,
    /// Pistin uzunluğu (m): pistin bitiminden önce kalkmak gerekir
    pub runway_m: f32,
    pub waypoints: u32,
    /// En yüksek irtifa (m)
    pub max_alt: f32,
    /// Başlangıç noktasından en çok yatay uzaklık (m)
    pub travel_m: f32,
    /// Teker koyma: an (s), alçalma hızı (m/s), pist başından uzaklık (m), eksenden sapma (m)
    pub touchdown_s: Option<f32>,
    pub touchdown_sink: Option<f32>,
    pub touchdown_along: Option<f32>,
    pub touchdown_offset: Option<f32>,
    /// Pistte durduğu yer: pist başından (m)
    pub stop_along: Option<f32>,
    /// Nişan noktası (iniş görevinde; pist başından m)
    pub aim_m: Option<f32>,
    pub score: f32,
    /// Sınava girilene kadar eğitilen tur (sınavı çağıran yazar; ustalık yıldızı "en çok N turda")
    pub rounds_used: u32,
    /// Yol (her 5 adımda bir; ortam ekseni x, y, z)
    #[serde(skip)]
    pub path: Vec<[f32; 3]>,
}

impl PlaneEval {
    /// Kaza ya da başarısızlıkla bitti (kayboldu, pistten çıktı dahil)
    pub fn failed(&self) -> bool {
        matches!(self.end.as_str(), "nose" | "wing_tip" | "hard_landing" | "lost" | "off_runway")
    }

    /// Pistin bitiminden önce yerden kesildi mi
    pub fn liftoff_on_runway(&self) -> bool {
        self.liftoff_along.is_some_and(|a| a <= self.runway_m)
    }

    /// Teker koyma noktasının nişan noktasından uzaklığı (m)
    pub fn touchdown_error(&self) -> Option<f32> {
        Some((self.touchdown_along? - self.aim_m?).abs())
    }

    /// Yıldız koşullarında kullanılan ölçü
    pub fn metric(&self, name: &str, setup: &PlaneSetup) -> f32 {
        let b = |x: bool| if x { 1.0 } else { 0.0 };
        match name {
            "survived" => b(!self.failed()),
            "liftoff" => b(self.liftoff_s.is_some()),
            "liftoff_on_runway" => b(self.liftoff_on_runway()),
            "liftoff_time" => self.liftoff_s.unwrap_or(999.0),
            "waypoints" => self.waypoints as f32,
            "finished" => b(self.end == "finished"),
            "finish_time" => {
                if self.end == "finished" {
                    self.time_s
                } else {
                    999.0
                }
            }
            "max_altitude" => self.max_alt,
            "landed" => b(self.end == "landed"),
            "landing_time" => {
                if self.end == "landed" {
                    self.time_s
                } else {
                    999.0
                }
            }
            "touchdown_sink" => self.touchdown_sink.unwrap_or(999.0),
            "touchdown_error" => self.touchdown_error().unwrap_or(999.0),
            "centerline" => self.touchdown_offset.unwrap_or(999.0),
            "planes" => setup.planes as f32,
            "neurons" => setup.neurons() as f32,
            "rounds" => self.rounds_used as f32,
            // Müfredatın payı (havada başlayan eğitim uçuşları, 0–1)
            "curriculum" => setup.curriculum,
            // Meydan turunda eğitim uçuşlarının başladığı yerlerin sayısı (payı 0 olmayanlar)
            "start_places" => setup.start_shares().iter().filter(|x| **x > 0.0).count() as f32,
            _ => 0.0,
        }
    }
}

/// Puan: en iyi beyni seçmek için (rotada nokta, bitiş ve süre; inişte durmak, yumuşak ve doğru
/// yere teker koymak; meydan turunda nokta, sonra iniş)
fn score(e: &PlaneEval, landing: bool, circuit: bool) -> f32 {
    if circuit {
        let mut s = e.waypoints as f32 * 20.0;
        if e.liftoff_on_runway() {
            s += 5.0;
        }
        if let (Some(sink), Some(off)) = (e.touchdown_sink, e.touchdown_offset) {
            s += 60.0 - 10.0 * sink.min(5.0) - off.min(30.0);
        }
        if e.end == "landed" {
            s += 200.0;
        }
        return s;
    }
    if landing {
        let mut s = 0.0;
        if e.end == "landed" {
            s += 200.0;
        }
        if let (Some(sink), Some(err), Some(off)) = (e.touchdown_sink, e.touchdown_error(), e.touchdown_offset) {
            s += 60.0 - 10.0 * sink.min(5.0) - 0.05 * err.min(600.0) - 1.0 * off.min(30.0);
        }
        if e.failed() {
            s -= 40.0;
        }
        return s + e.time_s.min(60.0) * 0.2;
    }
    let mut s = e.waypoints as f32 * 20.0;
    if e.liftoff_on_runway() {
        s += 10.0;
    }
    if e.liftoff_s.is_some() {
        s += 5.0 + e.max_alt.min(60.0) * 0.1;
    } else {
        s += e.travel_m.min(1000.0) * 0.002;
    }
    if e.end == "finished" {
        s += 100.0 - 0.5 * e.time_s;
    }
    if e.failed() {
        s -= 10.0;
    }
    s
}

/// Beyni (aktör ağı) gürültüsüz uçurur
pub fn fly_plane(level: &PlaneLevel, setup: &PlaneSetup, actor: &Mlp, params: &[f32], exam: bool, seed: u64, path: bool) -> PlaneEval {
    let route = if exam { level.exam_route.clone() } else { level.route.clone() };
    let flight = if exam { Flight::Exam } else { Flight::Practice };
    let mut env = PlaneEnv::new(route, level.env_config_for(setup, flight), 1);
    env.reset(&[seed]);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; 4];
    let mut scratch = vec![0.0; actor.scratch_len()];
    let mut track = Track::new(&env);
    let mut out = PlaneEval::default();
    let mut k = 0u32;
    while env.alive()[0] {
        if path && k % 5 == 0 {
            let p = env.plane(0).pos;
            out.path.push([p.x, p.y, p.z]);
        }
        env.observations(&mut obs);
        actor.forward(params, &obs, &mut scratch, &mut act);
        env.step(&act);
        track.update(&env);
        k += 1;
    }
    if path {
        let p = env.plane(0).pos;
        out.path.push([p.x, p.y, p.z]);
    }
    finish_plane_eval(&env, &track, out)
}

/// Uçuş boyunca izlenen ölçüler (en yüksek irtifa, en uzak nokta, kalkış yeri)
pub struct Track {
    start: [f32; 2],
    pub max_alt: f32,
    pub travel: f32,
    pub liftoff_along: Option<f32>,
}

impl Track {
    pub fn new(env: &PlaneEnv) -> Track {
        let p = env.plane(0).pos;
        Track {
            start: [p.x, p.y],
            max_alt: 0.0,
            travel: 0.0,
            liftoff_along: None,
        }
    }

    pub fn update(&mut self, env: &PlaneEnv) {
        let p = env.plane(0).pos;
        self.max_alt = self.max_alt.max(p.z - env.config().plane.rest_height);
        let (dx, dy) = (p.x - self.start[0], p.y - self.start[1]);
        self.travel = self.travel.max((dx * dx + dy * dy).sqrt());
        if self.liftoff_along.is_none() && env.liftoff_time(0).is_some() {
            self.liftoff_along = Some(env.route().runway_coords(p.x, p.y).0);
        }
    }
}

/// Bitmiş (ya da süren) tek uçaklı uçuşun ölçüleri
pub fn finish_plane_eval(env: &PlaneEnv, track: &Track, mut out: PlaneEval) -> PlaneEval {
    let landing = env.config().landing.as_ref();
    let circuit = env.config().circuit.is_some();
    let takeoff = landing.is_none() || circuit;
    out.end = env.end_reason(0).id().to_string();
    out.time_s = env.time_s(0);
    out.liftoff_s = if takeoff { env.liftoff_time(0) } else { None };
    out.liftoff_along = if takeoff { track.liftoff_along } else { None };
    out.runway_m = env.route().runway_length;
    out.waypoints = env.waypoints_reached(0);
    out.max_alt = track.max_alt;
    out.travel_m = track.travel;
    out.aim_m = landing.map(|l| l.aim_m);
    if let Some((t, sink, p)) = env.touchdown(0) {
        let (along, across) = env.route().runway_coords(p.x, p.y);
        out.touchdown_s = Some(t);
        out.touchdown_sink = Some(sink);
        out.touchdown_along = Some(along);
        out.touchdown_offset = Some(across.abs());
    }
    if env.end_reason(0) == PlaneEnd::Landed {
        let p = env.plane(0).pos;
        out.stop_along = Some(env.route().runway_coords(p.x, p.y).0);
    }
    out.score = score(&out, landing.is_some(), circuit);
    out
}

/// Bir turun özeti
#[derive(Serialize, Clone, Debug)]
pub struct PlaneRound {
    pub round: u32,
    pub steps: u64,
    /// Son denemelerin ortalama getirisi (eğitimdeki ödül)
    pub mean_return: f32,
    pub eval: PlaneEval,
    pub best_score: f32,
    /// Meydan turunda: eğitimin başından beri turun her parçasında geçen uçak adımı (k. sayı: k+1.
    /// noktaya giderken; sonuncusu son yaklaşma). Beyin turun neresini ne kadar çalıştı?
    #[serde(skip_serializing_if = "Vec::is_empty")]
    pub legs: Vec<u32>,
}

/// PPO ile eğitim: paralel uçaklar, tek beyin
pub struct PlaneTrainer {
    pub level: Arc<PlaneLevel>,
    pub setup: PlaneSetup,
    pub env: PlaneEnv,
    pub ppo: Ppo,
    pub reward: ProgramReward,
    pub rounds: Vec<PlaneRound>,
    /// En iyi deneme uçuşunun puanı, turu ve beyni
    pub best: Option<(f32, u32, Vec<f32>)>,
    pub last_path: Vec<[f32; 3]>,
    pub seed: u64,
    /// Görünüm için: her uçağın bu denemedeki ödül terimleri toplamı (uçak × terim)
    pub terms: Vec<f32>,
    /// Meydan turunda turun parçalarında geçen uçak adımları (`PlaneRound::legs`)
    legs: Vec<u32>,
}

impl PlaneTrainer {
    pub fn new(level: Arc<PlaneLevel>, setup: PlaneSetup, program: Arc<RewardProgram>, seed: u64) -> PlaneTrainer {
        Self::with_ppo(level, setup, program, seed, |_| {})
    }

    /// `new`, PPO ayarına dokunarak (ölçüm aracındaki deneyler için)
    pub fn with_ppo(
        level: Arc<PlaneLevel>,
        setup: PlaneSetup,
        program: Arc<RewardProgram>,
        seed: u64,
        tweak: impl FnOnce(&mut PpoConfig),
    ) -> PlaneTrainer {
        let n = setup.planes.max(2);
        let mut env = PlaneEnv::new(level.route.clone(), level.env_config(&setup, false), n);
        let mut reward = ProgramReward::new(program);
        for (k, v) in &setup.params {
            reward.set_param(k, *v);
        }
        let rounds = level.def.limits.rounds.max(1) as u64;
        let cfg = PpoConfig {
            seed,
            hidden: setup.hidden(),
            learning_rate: setup.learning_rate(),
            num_steps: PLANE_ROLLOUT_STEPS,
            total_steps: rounds * (PLANE_ROLLOUT_STEPS * n) as u64,
            anneal_lr: true,
            init_log_std: setup.init_log_std(),
            ent_coef: PLANE_ENT_COEF,
            ..PpoConfig::continuous_defaults()
        };
        let mut cfg = cfg;
        if let Some(c) = &level.def.circuit {
            cfg.gamma = c.gamma;
            if c.max_sigma > 0.0 {
                cfg.max_log_std = Some(c.max_sigma.ln());
            }
        }
        tweak(&mut cfg);
        let mut ppo = Ppo::new(cfg, env.spec(), n);
        ppo.start(&mut env);
        let legs = vec![0; if level.is_circuit() { level.route.waypoints.len() + 1 } else { 0 }];
        PlaneTrainer {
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
            legs,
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
        if let Some(last) = self.legs.len().checked_sub(1) {
            for i in 0..self.env.num_agents() {
                let k = if self.env.on_final(i) { last } else { self.env.next_waypoint(i).min(last) };
                self.legs[k] += 1;
            }
        }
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
        let eval = fly_plane(&self.level, &self.setup, &self.ppo.actor, &self.ppo.actor_params, false, self.seed ^ 0x5EED, true);
        let better = self.best.as_ref().is_none_or(|b| eval.score > b.0);
        if better {
            self.best = Some((eval.score, r, self.ppo.actor_params.clone()));
        }
        self.last_path = eval.path.clone();
        self.rounds.push(PlaneRound {
            round: r,
            steps: self.ppo.stats.global_step,
            mean_return: self.ppo.stats.recent_return,
            best_score: self.best.as_ref().map_or(eval.score, |b| b.0),
            eval,
            legs: self.legs.clone(),
        });
    }

    /// Sınavda uçacak beyin: deneme uçuşlarının en iyisi (yoksa şimdiki)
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
pub struct PlaneExamReport {
    pub eval: PlaneEval,
    pub stars: u32,
    pub star_ok: [bool; 3],
    pub hint: Option<String>,
    pub hint_observe: Option<String>,
    pub hint_question: Option<String>,
    pub hint_when: String,
    pub best_round: u32,
}

/// Sınav ölçülerinden yıldızlar ve ipucu
pub fn grade_plane(level: &PlaneLevel, setup: &PlaneSetup, eval: PlaneEval, best_round: u32) -> PlaneExamReport {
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
    if eval.failed() {
        whens.push(eval.end.clone());
    }
    // Ustalık ipucu (iki yıldız): inişin ve rotanın genel ipuçlarından ve "yavaş"tan önce gelir
    if stars == 2 {
        whens.push("third".into());
    }
    // Meydan turunda önce rota, bütün noktalar tamamsa iniş
    let need = if level.is_circuit() {
        level.exam_route.waypoints.len() as u32
    } else {
        level.def.finish_waypoints.max(1)
    };
    if level.is_landing() || (level.is_circuit() && eval.waypoints >= need) {
        if eval.touchdown_s.is_none() && !eval.failed() {
            whens.push("no_touchdown".into());
        }
        if eval.touchdown_sink.is_some_and(|s| s > 2.0) {
            whens.push("hard".into());
        }
        if let (Some(a), Some(aim)) = (eval.touchdown_along, eval.aim_m) {
            if a < aim - 150.0 {
                whens.push("short".into());
            } else if a > aim + 150.0 {
                whens.push("long".into());
            }
        }
        if eval.touchdown_offset.is_some_and(|o| o > 5.0) {
            whens.push("offset".into());
        }
    } else {
        if eval.liftoff_s.is_none() && eval.travel_m < 60.0 {
            whens.push("coward".into());
        } else if !eval.liftoff_on_runway() {
            // Hiç kalkmadı ya da pistin bitiminden sonra, çimde kalktı
            whens.push("taxi".into());
        }
        let top = level.exam_route.waypoints.iter().map(|w| w.z).fold(0.0f32, f32::max);
        if eval.waypoints < need && eval.max_alt > top + 60.0 {
            whens.push("climb".into());
        }
        if eval.waypoints < need {
            whens.push("few_waypoints".into());
        }
    }
    if eval.end == "timeout" {
        whens.push("timeout".into());
    }
    if (1..3).contains(&stars) {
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
    PlaneExamReport {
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

/// Sınav: en iyi beyin sınav rotasında (ya da sınav yaklaşmasında), sınav rüzgârıyla, gürültüsüz uçar
pub fn plane_exam(level: &PlaneLevel, setup: &PlaneSetup, actor: &Mlp, params: &[f32], best_round: u32, rounds_used: u32) -> PlaneExamReport {
    let mut eval = fly_plane(level, setup, actor, params, true, level.def.exam_seed, true);
    eval.rounds_used = rounds_used;
    grade_plane(level, setup, eval, best_round)
}

/// Sonlanan bir uçuşun bitiş adı (kabuk için)
pub fn plane_end_label(end: &str) -> &'static str {
    match end {
        "nose" => "burnu yere vurdu",
        "wing_tip" => "kanat ucu yere değdi",
        "hard_landing" => "sert indi",
        "lost" => "rotadan uzaklaştı",
        "off_runway" => "pistin dışına çıktı",
        "timeout" => "süre doldu",
        "finished" => "rotayı bitirdi",
        "landed" => "piste indi ve durdu",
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
    fn all_plane_levels_load() {
        let ids = list_plane_levels(&content());
        assert!(ids.len() >= 6, "seviyeler: {ids:?}");
        for id in ids {
            let lvl = PlaneLevel::load(&content(), &id).unwrap();
            for s in [&lvl.def.garage, &lvl.def.solution] {
                load_plane_reward(&content(), &lvl, s).unwrap();
            }
            for r in &lvl.def.rewards {
                let mut s = lvl.def.garage.clone();
                s.reward = r.file.clone();
                load_plane_reward(&content(), &lvl, &s).unwrap();
            }
        }
    }

    /// İlk rota seviyesinin meydan turuna çevrilmiş hâli
    fn circuit_level() -> PlaneLevel {
        let mut def = PlaneLevel::load(&content(), "ucak_03").unwrap().def;
        def.task = "circuit".into();
        def.finish_waypoints = 0;
        def.limits.starts_option = true;
        def.approach = Some(ApproachDef {
            jitter: [25.0, 8.0, 6.0],
            ..ApproachDef::default()
        });
        def.circuit = Some(CircuitDef {
            leg_speed: 40.0,
            jitter: [20.0, 8.0, 8.0],
            spread: 0.8,
            stray_m: 250.0,
            near: 0.5,
            gamma: 0.995,
            max_sigma: 1.0,
        });
        PlaneLevel::from_def(&content(), def).unwrap()
    }

    #[test]
    fn circuit_flights_start_by_the_players_shares() {
        let lvl = circuit_level();
        let legs = lvl.route.waypoints.len();
        let mut s = lvl.def.garage.clone();
        assert_eq!(s.starts, [1.0, 0.0, 0.0], "eski kurulumlar pist başından");
        s.starts = [1.0, 2.0, 1.0];
        let cfg = lvl.env_config(&s, false);
        assert_eq!(cfg.obs_dim(), nnsim_envs::plane_env::PLANE_OBS_CIRCUIT);
        let w = cfg.circuit.unwrap().starts;
        assert_eq!((w[0], w[legs]), (0.25, 0.25));
        assert!(w[1..legs].iter().all(|x| (x - 0.5 / (legs - 1) as f32).abs() < 1e-6));
        // Deneme uçuşu ve sınav hep pist başından, sapmasız
        for f in [Flight::Practice, Flight::Exam] {
            let c = lvl.env_config_for(&s, f);
            let l = c.landing.unwrap();
            assert_eq!((l.near_start, l.jitter), (0.0, [0.0; 3]));
            let c = c.circuit.unwrap();
            assert_eq!((c.starts[0], c.starts[1..].iter().sum::<f32>(), c.jitter), (1.0, 0.0, [0.0; 3]));
        }
        // Ustalık ölçüsü: kaç başlangıç yerine pay verildi
        let e = PlaneEval::default();
        for (starts, n) in [([1.0, 2.0, 1.0], 3.0), ([1.0, 0.0, 2.0], 2.0), ([4.0, 0.0, 0.0], 1.0)] {
            s.starts = starts;
            assert_eq!(e.metric("start_places", &s), n);
        }
        s.starts = [0.0; 3];
        assert!(lvl.check_setup(&s).is_err());
    }

    #[test]
    fn circuit_rounds_tell_where_the_brain_practised() {
        let mut lvl = circuit_level();
        lvl.def.garage.planes = 16;
        let prog = load_plane_reward(&content(), &lvl, &lvl.def.garage).unwrap();
        let lvl = Arc::new(lvl);
        let legs = |starts: [f32; 3]| {
            let mut s = lvl.def.garage.clone();
            s.starts = starts;
            let mut t = PlaneTrainer::new(lvl.clone(), s, prog.clone(), 3);
            t.train_round();
            t.train_round();
            let l = t.rounds.last().unwrap().legs.clone();
            assert_eq!(l.len(), lvl.route.waypoints.len() + 1);
            assert_eq!(l.iter().sum::<u32>() as usize, 2 * PLANE_ROLLOUT_STEPS * 16, "her uçak adımı bir parçada");
            l
        };
        let only_runway = legs([1.0, 0.0, 0.0]);
        assert_eq!(only_runway[0] as usize, 2 * PLANE_ROLLOUT_STEPS * 16, "ilk 10 saniyede kimse 1. noktaya varamaz");
        let mixed = legs([1.0, 2.0, 1.0]);
        assert!(mixed.iter().all(|&c| c > 0), "karışık başlangıçta her parça çalışılır: {mixed:?}");
    }

    #[test]
    fn circuit_hints_follow_the_route_then_the_landing() {
        let mut lvl = circuit_level();
        let hint = |when: &str, from_route: Option<bool>| PlaneHint {
            when: when.into(),
            text: when.into(),
            observe: None,
            question: None,
            curriculum: None,
            wind: None,
            reward: None,
            exploration: None,
            variety: None,
            from_runway: None,
            from_route,
            from_final: None,
        };
        lvl.def.hints = vec![
            hint("few_waypoints", Some(false)),
            hint("few_waypoints", None),
            hint("no_touchdown", None),
        ];
        lvl.def.hints[1].text = "rota var".into();
        let need = lvl.exam_route.waypoints.len() as u32;
        let eval = |waypoints: u32| PlaneEval {
            end: "timeout".into(),
            liftoff_s: Some(10.0),
            liftoff_along: Some(300.0),
            runway_m: 800.0,
            waypoints,
            ..PlaneEval::default()
        };
        let mut s = lvl.def.garage.clone();
        let say = |lvl: &PlaneLevel, s: &PlaneSetup, w: u32| grade_plane(lvl, s, eval(w), 1).hint.unwrap();
        assert_eq!(say(&lvl, &s, 1), "few_waypoints", "rotadan başlayan uçuş yokken");
        s.starts = [1.0, 1.0, 0.0];
        assert_eq!(say(&lvl, &s, 1), "rota var");
        assert_eq!(say(&lvl, &s, need), "no_touchdown", "rota tamamsa iniş");
    }

    #[test]
    fn plane_training_is_deterministic() {
        let lvl = Arc::new(PlaneLevel::load(&content(), "ucak_01").unwrap());
        let setup = lvl.def.solution.clone();
        let prog = load_plane_reward(&content(), &lvl, &setup).unwrap();
        let run = || {
            let mut t = PlaneTrainer::new(lvl.clone(), setup.clone(), prog.clone(), 7);
            for _ in 0..2 {
                t.train_round();
            }
            (t.rounds.last().unwrap().eval.score, t.env.state_hash())
        };
        assert_eq!(run(), run());
    }
}
