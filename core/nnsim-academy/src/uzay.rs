//! Uzay Üssü: iniş roketi seviyeleri (`content/uzay/*.json`), garaj kurulumu (beyin, paralel roket
//! sayısı, öğrenme hızı, keşif, ufuk, denetim kipi, hız ve yerçekimi sensörleri, eğitimin gezegeni,
//! ödül), pekiştirmeli öğrenmeyle (PPO) eğitim, her turdan sonra deneme inişleri, sınav ve yıldızlar.
//!
//! Öteki akademiler gibi tek bir beyin paralel inen roketlerin deneyiminden öğrenir. Bir "tur" PPO'nun
//! bir güncellemesidir: her roket 128 adım (12,8 sn) uçar, beyin güncellenir. Turdan sonra beyin
//! gürültüsüz olarak beş deneme inişi yapar (eğitim koşullarında, sabit tohumlarla); sınava, deneme
//! inişlerinde oyuncunun ödülünden en çok puan toplayan beyin (ya da ona %3 kadar yakın daha yeni bir
//! beyin) girer. Roketin fiziği
//! `nnsim_physics::rocket`, ortamı `nnsim_envs::rocket_env` içinde.

use crate::level::{de_usize, BrainSetup, Feature, Prediction, RewardChoice};
use crate::ucus::FlightGoals;
use nnsim_algos::{Ppo, PpoConfig};
use nnsim_core::BatchEnv;
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::{FixedStart, Planet, RocketEnv, RocketEnvConfig, MARS, MOON};
use nnsim_nn::Mlp;
use nnsim_physics::rocket::{RocketControl, V3};
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::Path;
use std::sync::Arc;

pub const SPACE_FORMAT: &str = "nnsim.uzay/0.1";
/// PPO: roket başına tur başına adım (12,8 sn)
pub const SPACE_ROLLOUT_STEPS: usize = 128;
/// Her turdan sonraki deneme inişi sayısı (sınava girecek beyin bu inişlerle seçilir; üçle bazı
/// beyinler sınavın başlangıcında takılıyordu)
pub const PRACTICE_FLIGHTS: u64 = 5;
/// Görüntü kaydında kare başına sayı (bkz. `pose_frame`)
pub const FRAME: usize = 15;

fn orta() -> String {
    "orta".into()
}
fn uzun() -> String {
    "uzun".into()
}
fn bilgisayar() -> String {
    "bilgisayar".into()
}
fn yes() -> bool {
    true
}
fn ay() -> String {
    "ay".into()
}

#[derive(Deserialize, Serialize, Clone, Debug, PartialEq)]
pub struct SpaceSetup {
    pub brain: BrainSetup,
    /// Paralel inen roket sayısı
    #[serde(deserialize_with = "de_usize")]
    pub rockets: usize,
    /// Öğrenme hızı: "yavas", "orta", "hizli"
    pub learning: String,
    /// Keşif (eğitimin başındaki eylem gürültüsü): "az" (σ 0,25), "orta" (σ 0,5), "cok" (σ 1)
    #[serde(default = "orta")]
    pub exploration: String,
    /// Ufuk (PPO'nun indirim katsayısı γ): "kisa" 0,9 (yaklaşık 1 sn), "orta" 0,97 (3 sn), "uzun"
    /// 0,99 (10 sn)
    #[serde(default = "uzun")]
    pub horizon: String,
    /// Denetim kipi: "elle" (beyin motorun yalpa açısını verir, gövdeyi kendisi dengeler) ya da
    /// "bilgisayar" (beyin istenen eğimi verir, uçuş bilgisayarı gövdeyi çevirir)
    #[serde(default = "bilgisayar")]
    pub control: String,
    /// Hız sensörü (Doppler radar) ve yerçekimi sensörü (seviye izin veriyorsa seçilir)
    #[serde(default = "yes")]
    pub velocity_sensor: bool,
    #[serde(default)]
    pub gravity_sensor: bool,
    /// Eğitimin gezegeni: "ay", "mars" ya da "ikisi" (seviye izin veriyorsa; boşsa seviyeninki)
    #[serde(default)]
    pub planets: String,
    pub reward: String,
    #[serde(default)]
    pub params: BTreeMap<String, f32>,
    /// Oyuncunun düzenlediği ödül kodu (garajın kod panelinden); yoksa kartın dosyası (`reward`)
    /// kullanılır
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub reward_code: Option<String>,
}

impl SpaceSetup {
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
pub struct SpaceLimits {
    /// Eğitim bütçesi (tur = PPO güncellemesi)
    pub rounds: u32,
    pub max_neurons: usize,
    pub max_rockets: usize,
    /// Garajda görünen seçenekler
    #[serde(default)]
    pub control_option: bool,
    #[serde(default)]
    pub sensor_option: bool,
    #[serde(default)]
    pub gravity_option: bool,
    #[serde(default)]
    pub planet_option: bool,
    #[serde(default)]
    pub horizon_option: bool,
    #[serde(default)]
    pub exploration_option: bool,
}

/// Eğitimdeki başlangıçlar: her denemede bu aralıklardan çekilir
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct StartRange {
    /// Ayakların yerden yüksekliği (m) ve dikey hız (m/s, aşağı negatif) aralıkları
    pub alt: [f32; 2],
    pub vz: [f32; 2],
    /// İniş alanından en çok yatay uzaklık (m), en çok yatay hız (m/s), en çok eğim (derece)
    pub offset: f32,
    pub hspeed: f32,
    #[serde(default)]
    pub tilt_deg: f32,
}

/// Sınavın başlangıcı
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct ExamStart {
    /// İniş alanına göre yatay konum ve ayakların yüksekliği (m)
    pub pos: [f32; 3],
    /// Hız (m/s)
    pub vel: [f32; 3],
    /// Burnun x ve y yönüne yatması (derece)
    #[serde(default)]
    pub tilt_deg: [f32; 2],
}

/// İkinci sınav: aynı beyin başka bir gezegende de iner (ustalık yıldızı için)
#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct AlsoExam {
    /// "ay" ya da "mars"
    pub planet: String,
    /// Başlangıç (verilmezse ana sınavınki)
    #[serde(default)]
    pub start: Option<ExamStart>,
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct SpaceHint {
    /// Bitiş nedeni ("leg_break", "belly", "tip_over", "lost", "timeout") ya da durum ("hover",
    /// "hop", "crash", "fuel_out", "off_pad", "hard", "also" (ikinci sınavda inemedi), "slow",
    /// "third")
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
    pub control: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub velocity_sensor: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub gravity_sensor: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub planets: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub horizon: Option<String>,
}

impl SpaceHint {
    pub fn applies(&self, when: &str, level: &SpaceLevel, s: &SpaceSetup) -> bool {
        self.when == when
            && self.reward.as_ref().is_none_or(|r| *r == s.reward)
            && self.control.as_ref().is_none_or(|c| *c == level.control_of(s))
            && self.velocity_sensor.is_none_or(|v| v == s.velocity_sensor)
            && self.gravity_sensor.is_none_or(|v| v == s.gravity_sensor)
            && self.planets.as_ref().is_none_or(|p| *p == level.training_planets_id(s))
            && self.horizon.as_ref().is_none_or(|h| *h == s.horizon)
    }
}

fn exam_seed_default() -> u64 {
    0x5A_0001
}

fn episode_default() -> f32 {
    60.0
}

fn pad_default() -> f32 {
    10.0
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct SpaceLevelDef {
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
    /// Eğitimin gezegeni ("ay", "mars", "ikisi"; kurulum seçebiliyorsa onunki) ve sınavınki
    #[serde(default = "ay")]
    pub planet: String,
    #[serde(default = "ay")]
    pub exam_planet: String,
    pub start: StartRange,
    pub exam_start: ExamStart,
    /// Başlangıç yakıtı (kg; verilmezse dolu depo)
    #[serde(default)]
    pub fuel_kg: Option<f32>,
    #[serde(default = "pad_default")]
    pub pad_radius: f32,
    pub limits: SpaceLimits,
    pub garage: SpaceSetup,
    pub solution: SpaceSetup,
    pub goals: FlightGoals,
    #[serde(default)]
    pub hints: Vec<SpaceHint>,
    #[serde(default)]
    pub rewards: Vec<RewardChoice>,
    #[serde(default)]
    pub prediction: Option<Prediction>,
    /// "Ödülü sen yaz" gibi serbest seviyeler: ilk eğitim kilidi ve tahmin sorusu yok, garaj baştan açık
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub free_garage: bool,
    /// Görünüm: gezegenin yüzeyi ve saat (kabuktaki atmosfer adı)
    #[serde(default)]
    pub look: String,
    #[serde(default = "exam_seed_default")]
    pub exam_seed: u64,
    /// İkinci sınav (verilirse sınavdan sonra aynı beyin bu gezegende de iner)
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub also: Option<AlsoExam>,
}

pub struct SpaceLevel {
    pub def: SpaceLevelDef,
}

/// Hangi uçuş: eğitim (paralel roketler), deneme (her turdan sonra) ya da sınav
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Descent {
    Training,
    Practice,
    Exam,
    /// İkinci sınav (seviyenin `also` gezegeninde)
    Also,
}

fn planets_of(id: &str) -> Vec<Planet> {
    match id {
        "mars" => vec![MARS],
        "ikisi" => vec![MOON, MARS],
        _ => vec![MOON],
    }
}

impl SpaceLevel {
    pub fn load(content: &Path, id: &str) -> Result<SpaceLevel, String> {
        let path = content.join("uzay").join(format!("{id}.json"));
        let text = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: SpaceLevelDef = serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        SpaceLevel::from_def(def)
    }

    pub fn from_def(def: SpaceLevelDef) -> Result<SpaceLevel, String> {
        if def.format != SPACE_FORMAT {
            return Err(format!("bilinmeyen uzay üssü seviyesi biçimi: {}", def.format));
        }
        for p in [&def.planet, &def.exam_planet] {
            if !matches!(p.as_str(), "ay" | "mars" | "ikisi") {
                return Err(format!("{}: gezegen 'ay', 'mars' ya da 'ikisi' olmalı", def.id));
            }
        }
        let lvl = SpaceLevel { def };
        lvl.check_setup(&lvl.def.garage).map_err(|e| format!("{}: başlangıç kurulumu: {e}", lvl.def.id))?;
        lvl.check_setup(&lvl.def.solution).map_err(|e| format!("{}: çözüm: {e}", lvl.def.id))?;
        Ok(lvl)
    }

    pub fn check_setup(&self, s: &SpaceSetup) -> Result<(), String> {
        let l = &self.def.limits;
        if s.neurons() > l.max_neurons {
            return Err(format!("en çok {} nöron", l.max_neurons));
        }
        if s.rockets < 2 || s.rockets > l.max_rockets {
            return Err(format!("roket sayısı 2–{}", l.max_rockets));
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
        if !matches!(s.control.as_str(), "elle" | "bilgisayar") {
            return Err("denetim 'elle' ya da 'bilgisayar' olmalı".into());
        }
        if !matches!(s.planets.as_str(), "" | "ay" | "mars" | "ikisi") {
            return Err("eğitimin gezegeni 'ay', 'mars' ya da 'ikisi' olmalı".into());
        }
        Ok(())
    }

    /// Kurulumun gerçekte kullandığı denetim kipi ("elle" ya da "bilgisayar")
    pub fn control_of(&self, s: &SpaceSetup) -> String {
        if self.def.limits.control_option {
            s.control.clone()
        } else {
            "bilgisayar".into()
        }
    }

    /// Eğitimin gezegeni ("ay", "mars", "ikisi")
    pub fn training_planets_id(&self, s: &SpaceSetup) -> String {
        if self.def.limits.planet_option && !s.planets.is_empty() {
            s.planets.clone()
        } else {
            self.def.planet.clone()
        }
    }

    /// Ortamın ayarı. Eğitimde ve deneme inişlerinde eğitim koşulları (başlangıçlar aralıklardan),
    /// sınavda sınavın gezegeni ve sabit başlangıcı.
    pub fn env_config(&self, s: &SpaceSetup, flight: Descent) -> RocketEnvConfig {
        let d = &self.def;
        let l = &d.limits;
        let exam = matches!(flight, Descent::Exam | Descent::Also);
        let planets = match (flight, &d.also) {
            (Descent::Also, Some(a)) => planets_of(&a.planet),
            _ if exam => planets_of(&d.exam_planet),
            _ => planets_of(&self.training_planets_id(s)),
        };
        let control = if self.control_of(s) == "elle" { RocketControl::Raw } else { RocketControl::Attitude };
        let def = RocketEnvConfig::default();
        let e = match (flight, &d.also) {
            (Descent::Also, Some(AlsoExam { start: Some(st), .. })) => st,
            _ => &d.exam_start,
        };
        RocketEnvConfig {
            episode_s: d.episode_s,
            control,
            planets,
            start_alt: d.start.alt,
            start_vz: d.start.vz,
            start_offset: d.start.offset,
            start_hspeed: d.start.hspeed,
            start_tilt: d.start.tilt_deg.to_radians(),
            fixed_start: exam.then(|| FixedStart {
                pos: e.pos,
                vel: e.vel,
                tilt: [e.tilt_deg[0].to_radians(), e.tilt_deg[1].to_radians()],
            }),
            fuel_kg: d.fuel_kg.unwrap_or(def.rocket.fuel_capacity),
            pad_radius: d.pad_radius,
            velocity_sensor: !l.sensor_option || s.velocity_sensor,
            gravity_sensor: l.gravity_option && s.gravity_sensor,
            ..def
        }
    }
}

/// Seviyenin alanlarıyla bir ödül dosyasını derler
pub fn load_space_reward(content: &Path, level: &SpaceLevel, setup: &SpaceSetup) -> Result<Arc<RewardProgram>, String> {
    if let Some(code) = &setup.reward_code {
        return compile_space_reward(level, setup, code).map_err(|e| format!("ödül kodu: {e}"));
    }
    let path = content.join("rewards").join(&setup.reward);
    let src = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    compile_space_reward(level, setup, &src).map_err(|e| format!("{}: {e}", setup.reward))
}

/// Ödülün okuyabileceği alanlar: (ad, genişlik)
pub fn space_reward_fields(level: &SpaceLevel, setup: &SpaceSetup) -> Vec<(String, usize)> {
    let probe = RocketEnv::new(level.env_config(setup, Descent::Training), 1);
    crate::field_list(probe.fields())
}

pub fn compile_space_reward(level: &SpaceLevel, setup: &SpaceSetup, src: &str) -> Result<Arc<RewardProgram>, String> {
    let probe = RocketEnv::new(level.env_config(setup, Descent::Training), 1);
    RewardProgram::compile(src, probe.fields()).map(Arc::new).map_err(|e| e.to_string())
}

/// `content/uzay` altındaki seviyeler, numara sırasıyla
pub fn list_space_levels(content: &Path) -> Vec<String> {
    let mut v: Vec<(u32, String)> = Vec::new();
    if let Ok(rd) = std::fs::read_dir(content.join("uzay")) {
        for e in rd.flatten() {
            let p = e.path();
            if p.extension().is_some_and(|x| x == "json") {
                if let Ok(text) = std::fs::read_to_string(&p) {
                    if let Ok(d) = serde_json::from_str::<SpaceLevelDef>(&text) {
                        v.push((d.number, d.id));
                    }
                }
            }
        }
    }
    v.sort();
    v.into_iter().map(|x| x.1).collect()
}

/// Fizik ekseninden (x, y yatay, z yukarı) Godot eksenine (x, y yukarı, −z)
pub fn g3(v: V3) -> [f32; 3] {
    [v.x, v.z, -v.y]
}

/// Görüntü kaydının bir karesi (Godot ekseninde): [ağırlık merkezi (3), gövdenin yan ekseni (3; modelin
/// yerel x'i), gövdenin ekseni (3; modelin yerel y'si), motorun itkisi (0–1), yalpa x ve y (rad; itki
/// modelin yerel +x ve −z yönüne yaslanır), yere değen ayak sayısı, deneme sürüyor mu (1/0), kalan yakıt
/// (0–1)]
pub fn pose_frame(env: &RocketEnv, i: usize, out: &mut Vec<f32>) {
    let s = env.rocket(i);
    out.extend_from_slice(&g3(s.pos));
    out.extend_from_slice(&g3(s.rot.rotate(V3::new(1.0, 0.0, 0.0))));
    out.extend_from_slice(&g3(s.rot.rotate(V3::new(0.0, 0.0, 1.0))));
    out.push(s.engine);
    out.push(s.gimbal[0]);
    out.push(s.gimbal[1]);
    out.push(env.legs_down(i) as f32);
    out.push(if env.is_alive(i) { 1.0 } else { 0.0 });
    out.push(env.fuel_fraction(i));
}

/// Bir inişin ölçüleri (deneme ya da sınav)
#[derive(Serialize, Clone, Debug, Default)]
pub struct SpaceEval {
    /// "landed", "leg_break", "belly", "tip_over", "lost", "timeout"
    pub end: String,
    /// "ay" ya da "mars"
    pub planet: String,
    pub time_s: f32,
    pub landed: bool,
    pub on_pad: bool,
    /// Bitişte iniş alanının merkezine yatay uzaklık (m)
    pub pad_distance: f32,
    /// İlk yere değişin dikey hızı (m/s; hiç değmediyse −1) ve en sert değiş
    pub touchdown_speed: f32,
    pub max_impact: f32,
    /// Havadan yere değiş sayısı
    pub touchdowns: u32,
    /// Harcanan yakıt (kg), kalan yakıt (%), yakıt bitti mi
    pub fuel_used: f32,
    pub fuel_left: f32,
    pub fuel_out: bool,
    /// Havada asılı geçen süre (s) ve en yüksek yükseklik (m)
    pub hover_s: f32,
    pub max_alt: f32,
    /// İkinci sınav (seviyede varsa): gezegeni, bitişi, indi mi, alana mı, ilk değme hızı, alana
    /// uzaklık
    #[serde(skip_serializing_if = "Option::is_none")]
    pub also_planet: Option<String>,
    pub also_end: String,
    pub also_landed: bool,
    pub also_on_pad: bool,
    pub also_touchdown_speed: f32,
    pub also_pad_distance: f32,
    /// Sınava girilene kadar eğitilen tur (sınavı çağıran yazar; ustalık yıldızı "en çok N turda")
    pub rounds_used: u32,
    /// Deneme inişlerinde oyuncunun ödülüyle toplanan puan (en iyi beyni bu seçer)
    pub reward_sum: f32,
    pub score: f32,
    /// Ağırlık merkezinin yolu (Godot ekseninde, her 2 adımda bir: 0,2 sn)
    #[serde(skip)]
    pub path: Vec<[f32; 3]>,
    /// Görüntü kaydı: her adımda bir kare (`FRAME` sayı)
    #[serde(skip)]
    pub replay: Vec<f32>,
}

impl SpaceEval {
    pub fn crashed(&self) -> bool {
        matches!(self.end.as_str(), "leg_break" | "belly" | "tip_over")
    }

    pub fn metric(&self, name: &str, setup: &SpaceSetup) -> f32 {
        let b = |x: bool| if x { 1.0 } else { 0.0 };
        match name {
            "landed" => b(self.landed),
            "on_pad" => b(self.landed && self.on_pad),
            "pad_distance" => self.pad_distance,
            "touchdown_speed" => {
                if self.touchdown_speed < 0.0 {
                    99.0
                } else {
                    self.touchdown_speed
                }
            }
            "fuel_left" => self.fuel_left,
            "fuel_used" => self.fuel_used,
            "time" => self.time_s,
            "touchdowns" => self.touchdowns as f32,
            "hover" => self.hover_s,
            "rockets" => setup.rockets as f32,
            "neurons" => setup.neurons() as f32,
            "rounds" => self.rounds_used as f32,
            "also_landed" => b(self.also_landed),
            "also_on_pad" => b(self.also_landed && self.also_on_pad),
            "also_touchdown_speed" => {
                if self.also_touchdown_speed < 0.0 {
                    99.0
                } else {
                    self.also_touchdown_speed
                }
            }
            _ => 0.0,
        }
    }
}

/// Bir inişi adım adım izler (yol ve görüntü kaydı)
pub struct DescentTrack {
    k: u32,
    pub path: Vec<[f32; 3]>,
    pub replay: Vec<f32>,
    record: bool,
}

impl DescentTrack {
    pub fn new(record: bool) -> DescentTrack {
        DescentTrack {
            k: 0,
            path: Vec::new(),
            replay: Vec::new(),
            record,
        }
    }

    /// Adım öncesi kayıt
    pub fn before(&mut self, env: &RocketEnv) {
        if self.record {
            if self.k % 2 == 0 {
                self.path.push(g3(env.rocket(0).pos));
            }
            pose_frame(env, 0, &mut self.replay);
        }
        self.k += 1;
    }

    pub fn finish(mut self, env: &RocketEnv, mut out: SpaceEval) -> SpaceEval {
        if self.record {
            self.path.push(g3(env.rocket(0).pos));
            pose_frame(env, 0, &mut self.replay);
        }
        let log = env.log(0);
        let end = env.end_reason(0);
        out.end = end.id().to_string();
        out.planet = env.planet(0).id().to_string();
        out.time_s = env.time_s(0);
        out.landed = end == nnsim_envs::RocketEnd::Landed;
        out.on_pad = env.on_pad(0);
        out.pad_distance = env.pad_distance(0);
        out.touchdown_speed = log.first_impact;
        out.max_impact = log.max_impact;
        out.touchdowns = log.touchdowns;
        out.fuel_used = log.fuel_used;
        out.fuel_left = 100.0 * env.fuel_fraction(0);
        out.fuel_out = log.fuel_out_s >= 0.0;
        out.hover_s = log.hover_s;
        out.max_alt = log.max_alt;
        out.path = self.path;
        out.replay = self.replay;
        out
    }
}

/// Yıldızlar (sırayla kazanılır) ve her yıldızın koşulu
pub fn stars_of(level: &SpaceLevel, setup: &SpaceSetup, e: &SpaceEval) -> (u32, [bool; 3]) {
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

/// Puan: önce seviyenin yıldızları, sonra iniş, iniş alanına yakınlık, yumuşaklık, yakıt
fn score(level: &SpaceLevel, setup: &SpaceSetup, e: &SpaceEval) -> f32 {
    let (stars, _) = stars_of(level, setup, e);
    let mut s = 1000.0 * stars as f32;
    if e.landed {
        s += 200.0;
    }
    if e.crashed() {
        s -= 100.0;
    }
    s - e.pad_distance.min(100.0) + e.fuel_left * 0.5
}

/// Beyni (aktör ağı) gürültüsüz uçurur. `reward` verilirse oyuncunun ödülüyle toplanan puan
/// `reward_sum`'a yazılır.
#[allow(clippy::too_many_arguments)]
pub fn fly_rocket(
    level: &SpaceLevel,
    setup: &SpaceSetup,
    actor: &Mlp,
    params: &[f32],
    flight: Descent,
    seed: u64,
    record: bool,
    mut reward: Option<&mut ProgramReward>,
) -> SpaceEval {
    use nnsim_core::RewardFn;
    let mut env = RocketEnv::new(level.env_config(setup, flight), 1);
    env.reset(&[seed]);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; env.spec().act_dim];
    let mut scratch = vec![0.0; actor.scratch_len()];
    let mut track = DescentTrack::new(record);
    let mut r1 = [0.0f32];
    let mut sum = 0.0;
    while env.alive()[0] {
        track.before(&env);
        env.observations(&mut obs);
        actor.forward(params, &obs, &mut scratch, &mut act);
        env.step(&act);
        if let Some(rf) = reward.as_deref_mut() {
            rf.compute(env.fields(), &mut r1);
            sum += r1[0];
        }
    }
    let mut e = track.finish(&env, SpaceEval::default());
    e.reward_sum = sum;
    e.score = score(level, setup, &e);
    e
}

/// Bir turun özeti
#[derive(Serialize, Clone, Debug)]
pub struct SpaceRound {
    pub round: u32,
    pub steps: u64,
    pub mean_return: f32,
    /// İlk deneme inişi (görüntüsü kaydedilen)
    pub eval: SpaceEval,
    /// Deneme inişi sayısı; kaçı indi, kaçı iniş alanına indi
    pub practice_flights: u32,
    pub landed: u32,
    pub on_pad: u32,
    /// Deneme inişlerinin ödül puanı ortalaması ve şimdiye kadarki en yüksek ortalama
    pub practice_reward: f32,
    pub best_score: f32,
}

/// PPO ile eğitim: paralel roketler, tek beyin
pub struct SpaceTrainer {
    pub level: Arc<SpaceLevel>,
    pub setup: SpaceSetup,
    pub env: RocketEnv,
    pub ppo: Ppo,
    pub reward: ProgramReward,
    pub rounds: Vec<SpaceRound>,
    /// Sınava girecek beyin: deneme inişlerindeki ödül puanı (ortalama), turu ve kendisi
    pub best: Option<(f32, u32, Vec<f32>)>,
    /// Şimdiye kadarki en yüksek deneme puanı
    pub best_mean: f32,
    /// Son deneme inişinin yolu ve görüntü kaydı
    pub last_path: Vec<[f32; 3]>,
    pub last_replay: Vec<f32>,
    pub seed: u64,
    /// Görünüm için: her roketin bu denemedeki ödül terimleri toplamı (roket × terim)
    pub terms: Vec<f32>,
    practice_reward: ProgramReward,
}

impl SpaceTrainer {
    pub fn new(level: Arc<SpaceLevel>, setup: SpaceSetup, program: Arc<RewardProgram>, seed: u64) -> SpaceTrainer {
        Self::with_ppo(level, setup, program, seed, |_| {})
    }

    pub fn with_ppo(
        level: Arc<SpaceLevel>,
        setup: SpaceSetup,
        program: Arc<RewardProgram>,
        seed: u64,
        tweak: impl FnOnce(&mut PpoConfig),
    ) -> SpaceTrainer {
        let n = setup.rockets.max(2);
        let mut env = RocketEnv::new(level.env_config(&setup, Descent::Training), n);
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
            num_steps: SPACE_ROLLOUT_STEPS,
            total_steps: rounds * (SPACE_ROLLOUT_STEPS * n) as u64,
            anneal_lr: true,
            init_log_std: setup.init_log_std(),
            gamma: setup.gamma(),
            ..PpoConfig::continuous_defaults()
        };
        tweak(&mut cfg);
        let mut ppo = Ppo::new(cfg, env.spec(), n);
        ppo.start(&mut env);
        SpaceTrainer {
            level,
            setup,
            env,
            ppo,
            reward,
            rounds: Vec::new(),
            best: None,
            best_mean: f32::NEG_INFINITY,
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

    /// Deneme inişlerinin tohumu
    pub fn practice_seed(&self, k: u64) -> u64 {
        self.seed ^ 0x5EED ^ (k << 20)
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
        let mut first: Option<SpaceEval> = None;
        let (mut sum, mut landed, mut on_pad) = (0.0, 0, 0);
        for k in 0..PRACTICE_FLIGHTS {
            let e = fly_rocket(
                &self.level,
                &self.setup,
                &self.ppo.actor,
                &self.ppo.actor_params,
                Descent::Practice,
                self.practice_seed(k),
                k == 0,
                Some(&mut self.practice_reward),
            );
            sum += e.reward_sum;
            landed += e.landed as u32;
            on_pad += (e.landed && e.on_pad) as u32;
            if first.is_none() {
                first = Some(e);
            }
        }
        let mean = sum / PRACTICE_FLIGHTS as f32;
        let mut eval = first.unwrap_or_default();
        // Sınava girecek beyin oyuncunun ödülüyle seçilir (beyin ödülün istediğini yapar): en yüksek
        // deneme puanına %3 kadar yakın olan en yeni beyin. Eğitimin başında şans eseri yüksek puan alan
        // bir beyin, neredeyse aynı puanı alan daha uzun eğitilmiş beyinlerin önüne geçmesin (eğitimin
        // başından seçilen bir beyin sınavın başlangıcında yere hiç değmeden süreyi doldurmuştu).
        self.best_mean = self.best_mean.max(mean);
        let margin = 0.03 * self.best_mean.abs() + 0.5;
        if mean >= self.best_mean - margin {
            self.best = Some((mean, r, self.ppo.actor_params.clone()));
        }
        self.last_path = eval.path.clone();
        self.last_replay = std::mem::take(&mut eval.replay);
        self.rounds.push(SpaceRound {
            round: r,
            steps: self.ppo.stats.global_step,
            mean_return: self.ppo.stats.recent_return,
            eval,
            practice_flights: PRACTICE_FLIGHTS as u32,
            landed,
            on_pad,
            practice_reward: mean,
            best_score: self.best_mean,
        });
    }

    /// Sınava girecek beyin: deneme inişlerinin en iyisi (yoksa şimdiki)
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
pub struct SpaceExamReport {
    pub eval: SpaceEval,
    pub stars: u32,
    pub star_ok: [bool; 3],
    pub hint: Option<String>,
    pub hint_observe: Option<String>,
    pub hint_question: Option<String>,
    pub hint_when: String,
    pub best_round: u32,
}

/// Sınav ölçülerinden yıldızlar ve ipucu
pub fn grade_space(level: &SpaceLevel, setup: &SpaceSetup, eval: SpaceEval, best_round: u32) -> SpaceExamReport {
    let (stars, ok) = stars_of(level, setup, &eval);
    let d = &level.def;
    let mut whens: Vec<String> = Vec::new();
    if eval.touchdowns >= 2 {
        whens.push("hop".into());
    }
    if !eval.landed && eval.hover_s > 8.0 {
        whens.push("hover".into());
    }
    if eval.crashed() && eval.fuel_out {
        whens.push("fuel_out".into());
    }
    if !eval.end.is_empty() && eval.end != "landed" {
        whens.push(eval.end.clone());
    }
    if eval.crashed() {
        whens.push("crash".into());
    }
    if eval.landed && !eval.on_pad {
        whens.push("off_pad".into());
    }
    if eval.landed && eval.touchdown_speed > 2.0 {
        whens.push("hard".into());
    }
    if eval.landed && eval.also_planet.is_some() && !eval.also_landed {
        whens.push("also".into());
    }
    // İki yıldızda önce üçüncü yıldızın (ustalığın) ipucu, sonra genel "yavaş"
    if stars == 2 {
        whens.push("third".into());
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
            if h.applies(w, level, setup) {
                hint = Some(h.text.clone());
                hint_observe = h.observe.clone();
                hint_question = h.question.clone();
                hint_when = w.clone();
                break 'outer;
            }
        }
    }
    SpaceExamReport {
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

/// Seviyede ikinci sınav varsa aynı beyni o gezegende de indirir ve sonucunu `eval`e yazar
pub fn add_also_exam(level: &SpaceLevel, setup: &SpaceSetup, actor: &Mlp, params: &[f32], eval: &mut SpaceEval) {
    let Some(a) = &level.def.also else { return };
    let e = fly_rocket(level, setup, actor, params, Descent::Also, level.def.exam_seed ^ 0xA150, false, None);
    eval.also_planet = Some(a.planet.clone());
    eval.also_end = e.end;
    eval.also_landed = e.landed;
    eval.also_on_pad = e.on_pad;
    eval.also_touchdown_speed = e.touchdown_speed;
    eval.also_pad_distance = e.pad_distance;
}

/// Sınav: en iyi beyin sınavın gezegeninde, sabit başlangıçtan, gürültüsüz iner (seviyede ikinci
/// sınav varsa öteki gezegende de)
pub fn space_exam(
    level: &SpaceLevel,
    setup: &SpaceSetup,
    actor: &Mlp,
    params: &[f32],
    best_round: u32,
    rounds_used: u32,
) -> SpaceExamReport {
    let mut eval = fly_rocket(level, setup, actor, params, Descent::Exam, level.def.exam_seed, true, None);
    eval.rounds_used = rounds_used;
    add_also_exam(level, setup, actor, params, &mut eval);
    eval.score = score(level, setup, &eval);
    grade_space(level, setup, eval, best_round)
}

/// Bitişin adı (kabuk için)
pub fn space_end_label(end: &str) -> &'static str {
    match end {
        "landed" => "indi",
        "leg_break" => "ayak kırıldı",
        "belly" => "gövde yere vurdu",
        "tip_over" => "devrildi",
        "lost" => "uzaklaştı, kayboldu",
        "timeout" => "süre doldu, inmedi",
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
    fn all_space_levels_load() {
        let ids = list_space_levels(&content());
        assert!(ids.len() >= 6, "seviyeler: {ids:?}");
        for id in ids {
            let lvl = SpaceLevel::load(&content(), &id).unwrap();
            for s in [&lvl.def.garage, &lvl.def.solution] {
                load_space_reward(&content(), &lvl, s).unwrap();
            }
            for r in &lvl.def.rewards {
                let mut s = lvl.def.garage.clone();
                s.reward = r.file.clone();
                load_space_reward(&content(), &lvl, &s).unwrap();
            }
        }
    }

    #[test]
    fn space_training_is_deterministic() {
        let lvl = Arc::new(SpaceLevel::load(&content(), "uzay_01").unwrap());
        let setup = lvl.def.solution.clone();
        let prog = load_space_reward(&content(), &lvl, &setup).unwrap();
        let run = || {
            let mut t = SpaceTrainer::new(lvl.clone(), setup.clone(), prog.clone(), 7);
            for _ in 0..2 {
                t.train_round();
            }
            (t.rounds.last().unwrap().eval.score, t.env.state_hash())
        };
        assert_eq!(run(), run());
    }
}
