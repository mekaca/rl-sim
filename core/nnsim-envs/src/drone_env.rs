//! Drone ortamı: N drone aynı parkurda, birbirini görmeden uçar.
//!
//! Görevler: kapı yarışı (yuvarlak halka ya da kare kapı, kapının çerçevesine çarpmak kaza) ya da
//! bir noktada havada asılı kalma. Parkurda engeller (ağaç, direk: dikey silindir) olabilir. Uçuşu
//! rüzgâr ve esinti zorlaştırabilir; pil sınırlıysa itki enerji harcar ve pil bitince motorlar durur.
//!
//! Gözlem: uçuş bilgisayarı ve hedef pusulası (18): sıradaki ve ondan sonraki kapının (asılı kalmada
//! hedef noktanın) gövde eksenindeki konumu, sıradaki kapının yönü, gövde eksenindeki hız, gövde
//! eksenindeki "yukarı" yönü, açısal hız. Mesafe sensörü varsa ek olarak drone'un yönüne göre yatay
//! ışınlarla engellere uzaklık ve yerden yükseklik (menzile bölünmüş, 0–1).
//! Eylem (4, [-1, 1]): toplam itki ve üç eksende dönüş hızı (CTBR).
//! Parkurlar `content/courses/*.json` dosyalarından yüklenir.

use nnsim_core::{math, BatchEnv, EnvSpec, FieldTable, RenderFrame, Rng, StateHasher};
use nnsim_physics::drone::{step_drone_wind, DroneParams, DroneState, Quat, V3};
use serde::Deserialize;
use std::path::Path;
use std::sync::Arc;

pub const COURSE_FORMAT: &str = "nnsim.course/0.1";

#[derive(Deserialize, Clone, Debug)]
pub struct GateDef {
    pub pos: [f32; 3],
    /// Kapıdan geçiş yönü (yatay düzlemde, derece)
    pub yaw_deg: f32,
}

#[derive(Deserialize, Clone, Debug)]
pub struct StartDef {
    pub pos: [f32; 3],
    pub yaw_deg: f32,
}

#[derive(Deserialize, Clone, Debug)]
pub struct HoverDef {
    pub pos: [f32; 3],
    /// Hedefin "içinde" sayılan yarıçap (m)
    #[serde(default = "default_hover_radius")]
    pub radius_m: f32,
}

fn default_hover_radius() -> f32 {
    0.5
}

#[derive(Deserialize, Clone, Debug)]
pub struct ObstacleDef {
    /// Tabanın merkezi (yatay düzlemde)
    pub pos: [f32; 2],
    pub radius_m: f32,
    pub height_m: f32,
    /// Görünüm için tür ("agac", "direk" …)
    #[serde(default)]
    pub kind: String,
    /// Her denemede engelin yeri bu kadar kayar (yana tam, ileri-geri yarısı kadar; 0 = sabit)
    #[serde(default)]
    pub jitter_m: f32,
}

fn default_gate_radius() -> f32 {
    1.2
}

#[derive(Deserialize, Clone, Debug)]
pub struct CourseDef {
    pub format: String,
    pub name: String,
    /// Yuvarlak kapının yarıçapı
    #[serde(default = "default_gate_radius")]
    pub gate_radius_m: f32,
    /// Kare kapı: açıklığın yarı genişliği (verilirse kapılar kare olur)
    #[serde(default)]
    pub gate_half_m: Option<f32>,
    /// Kapı çerçevesinin kalınlığı: çerçeveye çarpan drone kaza yapar (0 = çerçeve yok)
    #[serde(default)]
    pub frame_m: f32,
    pub start: StartDef,
    #[serde(default)]
    pub gates: Vec<GateDef>,
    #[serde(default)]
    pub hover: Option<HoverDef>,
    #[serde(default)]
    pub obstacles: Vec<ObstacleDef>,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Obstacle {
    pub x: f32,
    pub y: f32,
    pub r: f32,
    pub h: f32,
    pub jitter: f32,
    /// Taç: bu yükseklikten (m) yukarıda engelin yarıçapı `crown_r` olur (0 = taçsız, baştan sona `r`)
    pub crown_z: f32,
    pub crown_r: f32,
}

impl Obstacle {
    /// Engelin `z` yüksekliğindeki yarıçapı
    fn radius_at(&self, z: f32) -> f32 {
        if self.crown_r > 0.0 && z > self.crown_z {
            self.crown_r
        } else {
            self.r
        }
    }
}

/// Tohumdan dizilen orman: parkurun çevresindeki dikdörtgene gövdeler serpilir. Aynı tohum aynı ormandır.
#[derive(Clone, Debug)]
pub struct ForestConfig {
    /// Ormanın yanları ve boyu (m, dünya ekseninde)
    pub x: [f32; 2],
    pub y: [f32; 2],
    /// Gövdelerin merkezleri arası en az uzaklık (m): her zaman geçilecek bir aralık kalır
    pub gap: f32,
    pub radius: [f32; 2],
    pub height: [f32; 2],
    /// Taçların başladığı yükseklik ve yarıçapı (m)
    pub crown_z: f32,
    pub crown_r: f32,
    /// Kapıların ve kalkışın çevresinde ağaçsız yarıçap (m)
    pub clear: f32,
    pub trees: usize,
    /// Uçuşların yapıldığı ayrı orman sayısı (0 = her uçuşta yeni orman)
    pub layouts: u64,
    /// Ormanların tohumu: eğitimin ve sınavın ormanları ayrı
    pub seed: u64,
}

impl ForestConfig {
    /// `k`. ormanın tohumu
    pub fn layout_seed(&self, k: u64) -> u64 {
        Rng::derive(self.seed, k).next_u64()
    }
}

/// Ormanın ağaçları: gövdeler kapılara ve kalkışa `clear`den, birbirine `gap`ten yakın olmaz
pub fn make_forest(f: &ForestConfig, course: &Course, seed: u64) -> Vec<Obstacle> {
    let mut rng = Rng::derive(seed, 0xF0_4E57);
    let mut out: Vec<Obstacle> = Vec::with_capacity(f.trees);
    let near = |x: f32, y: f32, px: f32, py: f32, d: f32| (x - px) * (x - px) + (y - py) * (y - py) < d * d;
    for _ in 0..f.trees {
        for _ in 0..40 {
            let x = rng.range(f.x[0], f.x[1]);
            let y = rng.range(f.y[0], f.y[1]);
            if near(x, y, course.start_pos.x, course.start_pos.y, f.clear)
                || course.gates.iter().any(|(c, _)| near(x, y, c.x, c.y, f.clear))
                || out.iter().any(|o| near(x, y, o.x, o.y, f.gap))
            {
                continue;
            }
            out.push(Obstacle {
                x,
                y,
                r: rng.range(f.radius[0], f.radius[1]),
                h: rng.range(f.height[0], f.height[1]),
                jitter: 0.0,
                crown_z: f.crown_z,
                crown_r: f.crown_r,
            });
            break;
        }
    }
    out
}

pub struct Course {
    pub name: String,
    pub radius: f32,
    /// Kare kapının yarı genişliği
    pub half: Option<f32>,
    pub frame: f32,
    /// (merkez, geçiş yönü)
    pub gates: Vec<(V3, V3)>,
    /// Asılı kalma hedefi ve yarıçapı
    pub hover: Option<(V3, f32)>,
    pub obstacles: Vec<Obstacle>,
    pub obstacle_kinds: Vec<String>,
    pub start_pos: V3,
    pub start_yaw: f32,
}

impl Course {
    pub fn load(path: &Path) -> Result<Course, String> {
        let text =
            std::fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: CourseDef =
            serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        Course::from_def(&def)
    }

    pub fn from_def(def: &CourseDef) -> Result<Course, String> {
        if def.format != COURSE_FORMAT {
            return Err(format!("bilinmeyen parkur biçimi: {}", def.format));
        }
        if def.gates.len() < 2 && def.hover.is_none() {
            return Err("parkurda en az iki kapı ya da bir asılı kalma hedefi olmalı".into());
        }
        let gates = def
            .gates
            .iter()
            .map(|g| {
                let a = g.yaw_deg.to_radians();
                (
                    V3::new(g.pos[0], g.pos[1], g.pos[2]),
                    V3::new(math::cos(a), math::sin(a), 0.0),
                )
            })
            .collect();
        Ok(Course {
            name: def.name.clone(),
            radius: def.gate_radius_m,
            half: def.gate_half_m,
            frame: def.frame_m.max(0.0),
            gates,
            hover: def
                .hover
                .as_ref()
                .map(|h| (V3::new(h.pos[0], h.pos[1], h.pos[2]), h.radius_m)),
            obstacles: def
                .obstacles
                .iter()
                .map(|o| Obstacle {
                    x: o.pos[0],
                    y: o.pos[1],
                    r: o.radius_m,
                    h: o.height_m,
                    jitter: o.jitter_m.max(0.0),
                    crown_z: 0.0,
                    crown_r: 0.0,
                })
                .collect(),
            obstacle_kinds: def.obstacles.iter().map(|o| o.kind.clone()).collect(),
            start_pos: V3::new(def.start.pos[0], def.start.pos[1], def.start.pos[2]),
            start_yaw: def.start.yaw_deg.to_radians(),
        })
    }

    pub fn is_hover(&self) -> bool {
        self.gates.is_empty()
    }

    /// `k`. hedef: kapının merkezi ya da asılı kalma noktası
    pub fn target(&self, k: usize) -> V3 {
        if self.gates.is_empty() {
            self.hover.map_or(self.start_pos, |h| h.0)
        } else {
            self.gates[k % self.gates.len()].0
        }
    }

    /// `k`. kapının geçiş yönü (asılı kalmada sıfır)
    pub fn normal(&self, k: usize) -> V3 {
        if self.gates.is_empty() {
            V3::ZERO
        } else {
            self.gates[k % self.gates.len()].1
        }
    }
}

/// Rüzgâr: ortalama ve esinti. Esinti her denemede rastgele evreyle başlayan, yavaşça yön değiştiren
/// iki dalganın toplamıdır (tohumla belirli: aynı tohum aynı rüzgâr).
#[derive(Clone, Debug, Default)]
pub struct Wind {
    /// Ortalama rüzgâr (m/s, dünya ekseninde, yatay)
    pub mean: [f32; 2],
    /// Esintinin genliği (m/s)
    pub gust: f32,
    /// Esintinin tipik süresi (s)
    pub period_s: f32,
}

impl Wind {
    pub fn is_calm(&self) -> bool {
        self.mean == [0.0, 0.0] && self.gust == 0.0
    }

    /// `t` anındaki rüzgâr; `phase` her denemede tohumdan çekilen üç evre
    pub fn at(&self, phase: &[f32; 3], t: f32) -> V3 {
        if self.is_calm() {
            return V3::ZERO;
        }
        let ph = phase;
        let p = self.period_s.max(0.5);
        let a1 = 6.2832 * t / p + ph[0];
        let a2 = 6.2832 * t / (p * 0.37) + ph[1];
        // Esintinin yönü yavaşça döner
        let dir = 0.4 * t / p + ph[2];
        let g1 = self.gust * (0.65 * math::sin(a1) + 0.35 * math::sin(a2));
        V3::new(
            self.mean[0] + g1 * math::cos(dir),
            self.mean[1] + g1 * math::sin(dir),
            0.15 * self.gust * math::sin(a2 * 1.3),
        )
    }
}

#[derive(Clone, Debug)]
pub struct DroneEnvConfig {
    /// Denetim adımı (s)
    pub dt: f32,
    /// Denetim adımı başına fizik alt adımı
    pub substeps: u32,
    pub episode_s: f32,
    /// Sıradaki hedeften bu kadar uzaklaşan drone "kayboldu" sayılır (m)
    pub max_distance: f32,
    pub drone: DroneParams,
    pub wind: Wind,
    /// Pil sığası (J); 0 = sınırsız
    pub battery_j: f32,
    /// Tam itkide motorların çektiği güç (W); güç itki oranının karesiyle artar
    pub max_power_w: f32,
    /// Hava direncinin gücü: hızın küpüyle artar (W / (m/s)³); hızlı uçuş pili çabuk bitirir
    pub drag_power: f32,
    /// Mesafe sensörü: yatay ışın sayısı (0 = yok) ve menzili (m)
    pub rays: usize,
    pub ray_range: f32,
    /// Mesafe sensörünün huzme yarıçapı (m): ışın ince bir çizgi değil, dar bir koni gibi engeli
    /// biraz kalın görür (ultrasonik ya da ToF sensör)
    pub ray_beam: f32,
    /// Drone'un çarpışma yarıçapı (m)
    pub body_radius: f32,
    /// Başlangıç konumuna eklenen rastgele sapma (m)
    pub start_jitter: f32,
    /// Bu kadar tur bitince deneme başarıyla biter (0 = bitmez)
    pub finish_laps: u32,
    /// Tohumdan dizilen orman (parkurun kendi engellerinin yerine)
    pub forest: Option<ForestConfig>,
    /// Uçuş bilgisayarı burnu sıradaki hedefe döndürür (1/s; 0 = kapalı, dönüşü beyin yapar): mesafe
    /// sensörü hep gidilen yöne bakar
    pub nose_gain: f32,
}

impl Default for DroneEnvConfig {
    fn default() -> Self {
        DroneEnvConfig {
            dt: 1.0 / 50.0,
            substeps: 2,
            episode_s: 30.0,
            max_distance: 40.0,
            drone: DroneParams::default(),
            wind: Wind::default(),
            battery_j: 0.0,
            max_power_w: 360.0,
            drag_power: 0.06,
            rays: 0,
            ray_range: 10.0,
            ray_beam: 0.35,
            body_radius: 0.25,
            start_jitter: 0.0,
            finish_laps: 0,
            forest: None,
            nose_gain: 0.0,
        }
    }
}

/// Denemenin bitiş nedeni
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum DroneEnd {
    None,
    Ground,
    Obstacle,
    Frame,
    Lost,
    Battery,
    Timeout,
    Finished,
}

impl DroneEnd {
    pub fn id(self) -> &'static str {
        match self {
            DroneEnd::None => "",
            DroneEnd::Ground => "ground",
            DroneEnd::Obstacle => "obstacle",
            DroneEnd::Frame => "frame",
            DroneEnd::Lost => "lost",
            DroneEnd::Battery => "battery",
            DroneEnd::Timeout => "timeout",
            DroneEnd::Finished => "finished",
        }
    }
}

struct FieldIdx {
    gate_progress: usize,
    gate_passed: usize,
    gates_passed: usize,
    crashed: usize,
    speed: usize,
    height: usize,
    tilt: usize,
    angular_rate_sq: usize,
    lap_time: usize,
    time_alive: usize,
    dt: usize,
    target_dist: usize,
    inside: usize,
    obstacle_dist: usize,
    hit_obstacle: usize,
    hit_frame: usize,
    battery: usize,
    energy: usize,
    thrust: usize,
    wind_speed: usize,
    laps: usize,
    finished: usize,
}

pub struct DroneEnv {
    spec: EnvSpec,
    cfg: DroneEnvConfig,
    course: Arc<Course>,
    n: usize,
    st: Vec<DroneState>,
    next_gate: Vec<usize>,
    gates_passed: Vec<u32>,
    prev_dist: Vec<f32>,
    prev_side: Vec<f32>,
    alive: Vec<bool>,
    ended_now: Vec<bool>,
    crashed: Vec<bool>,
    end: Vec<DroneEnd>,
    t: Vec<u32>,
    lap_time: Vec<f32>,
    battery: Vec<f32>,
    thrust: Vec<f32>,
    /// Rüzgâr evreleri (her ajan, her deneme)
    wind_phase: Vec<[f32; 3]>,
    wind_now: Vec<V3>,
    /// Asılı kalmada hedefin içinde geçen süre ve toplam uzaklık (sınav ölçüsü)
    inside_s: Vec<f32>,
    err_sum: Vec<f32>,
    err_n: Vec<u32>,
    /// Her ajanın bu denemedeki engelleri (kayan engeller her denemede yer değiştirir)
    obst: Vec<Vec<Obstacle>>,
    /// Her drone'un ormanının tohumu (tohumdan dizilen orman yoksa 0)
    forest_seed: Vec<u64>,
    episode_steps: u32,
    steps: u64,
    fields: FieldTable,
    f: FieldIdx,
}

impl DroneEnv {
    pub fn new(course: Arc<Course>, cfg: DroneEnvConfig, n: usize) -> Self {
        let mut fields = FieldTable::new(n);
        let f = FieldIdx {
            gate_progress: fields.define("gate_progress", 1),
            gate_passed: fields.define("gate_passed", 1),
            gates_passed: fields.define("gates_passed", 1),
            crashed: fields.define("crashed", 1),
            speed: fields.define("speed", 1),
            height: fields.define("height", 1),
            tilt: fields.define("tilt", 1),
            angular_rate_sq: fields.define("angular_rate_sq", 1),
            lap_time: fields.define("lap_time", 1),
            time_alive: fields.define("time_alive", 1),
            dt: fields.define("dt", 1),
            target_dist: fields.define("target_dist", 1),
            inside: fields.define("inside", 1),
            obstacle_dist: fields.define("obstacle_dist", 1),
            hit_obstacle: fields.define("hit_obstacle", 1),
            hit_frame: fields.define("hit_frame", 1),
            battery: fields.define("battery", 1),
            energy: fields.define("energy", 1),
            thrust: fields.define("thrust", 1),
            wind_speed: fields.define("wind_speed", 1),
            laps: fields.define("laps", 1),
            finished: fields.define("finished", 1),
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let obs_dim = 18 + if cfg.rays > 0 { cfg.rays + 1 } else { 0 };
        let mut env = DroneEnv {
            spec: EnvSpec {
                name: format!("drone/{}", course.name),
                obs_dim,
                act_dim: 4,
                discrete_actions: 0,
                dt: cfg.dt,
            },
            cfg,
            course,
            n,
            st: vec![DroneState::default(); n],
            next_gate: vec![0; n],
            gates_passed: vec![0; n],
            prev_dist: vec![0.0; n],
            prev_side: vec![0.0; n],
            alive: vec![true; n],
            ended_now: vec![false; n],
            crashed: vec![false; n],
            end: vec![DroneEnd::None; n],
            t: vec![0; n],
            lap_time: vec![-1.0; n],
            battery: vec![1.0; n],
            thrust: vec![0.0; n],
            wind_phase: vec![[0.0; 3]; n],
            wind_now: vec![V3::ZERO; n],
            inside_s: vec![0.0; n],
            err_sum: vec![0.0; n],
            err_n: vec![0; n],
            obst: vec![Vec::new(); n],
            forest_seed: vec![0; n],
            episode_steps,
            steps: 0,
            fields,
            f,
        };
        let seeds = vec![0u64; n];
        env.reset(&seeds);
        env
    }

    pub fn course(&self) -> &Course {
        &self.course
    }

    pub fn config(&self) -> &DroneEnvConfig {
        &self.cfg
    }

    pub fn drone(&self, i: usize) -> DroneState {
        self.st[i]
    }

    pub fn gates_passed(&self, i: usize) -> u32 {
        self.gates_passed[i]
    }

    pub fn next_gate(&self, i: usize) -> usize {
        self.next_gate[i]
    }

    /// Tüm kapıları sırayla geçmenin (bir tur) süresi
    pub fn lap_time(&self, i: usize) -> Option<f32> {
        (self.lap_time[i] >= 0.0).then_some(self.lap_time[i])
    }

    pub fn crashed(&self, i: usize) -> bool {
        self.crashed[i]
    }

    pub fn end_reason(&self, i: usize) -> DroneEnd {
        self.end[i]
    }

    /// Kalan pil (0–1; sınırsız pilde 1)
    pub fn battery(&self, i: usize) -> f32 {
        self.battery[i]
    }

    /// Son adımdaki itki oranı (0–1)
    pub fn thrust(&self, i: usize) -> f32 {
        self.thrust[i]
    }

    /// Ajanın şu anki rüzgârı (dünya ekseninde, m/s)
    pub fn wind(&self, i: usize) -> V3 {
        self.wind_now[i]
    }

    pub fn time_s(&self, i: usize) -> f32 {
        self.t[i] as f32 * self.cfg.dt
    }

    /// Asılı kalma ölçüleri: hedefin içinde geçen süre ve ortalama uzaklık
    pub fn hover_stats(&self, i: usize) -> (f32, f32) {
        let mean = if self.err_n[i] > 0 {
            self.err_sum[i] / self.err_n[i] as f32
        } else {
            f32::INFINITY
        };
        (self.inside_s[i], mean)
    }

    /// Bitmiş tur sayısı
    pub fn laps(&self, i: usize) -> u32 {
        let ng = self.course.gates.len() as u32;
        if ng == 0 {
            0
        } else {
            self.gates_passed[i] / ng
        }
    }

    fn reset_agent(&mut self, i: usize, seed: u64) {
        let mut rng = Rng::derive(seed, 0xD20E ^ i as u64);
        let j = self.cfg.start_jitter;
        let jit = if j > 0.0 {
            V3::new(rng.range(-j, j), rng.range(-j, j), rng.range(-j * 0.3, j * 0.3))
        } else {
            V3::ZERO
        };
        self.st[i] = DroneState {
            pos: self.course.start_pos.add(jit),
            vel: V3::ZERO,
            rot: Quat::from_yaw(self.course.start_yaw),
            omega: V3::ZERO,
        };
        self.wind_phase[i] = [rng.range(0.0, 6.283), rng.range(0.0, 6.283), rng.range(0.0, 6.283)];
        if let Some(f) = &self.cfg.forest {
            let layout = if f.layouts > 0 { seed % f.layouts } else { seed };
            self.forest_seed[i] = f.layout_seed(layout);
            self.obst[i] = make_forest(f, &self.course, self.forest_seed[i]);
        } else {
            let mut ob = self.course.obstacles.clone();
            for o in ob.iter_mut() {
                if o.jitter > 0.0 {
                    o.x += rng.range(-o.jitter, o.jitter);
                    o.y += rng.range(-o.jitter * 0.5, o.jitter * 0.5);
                }
            }
            self.obst[i] = ob;
        }
        self.next_gate[i] = 0;
        self.gates_passed[i] = 0;
        let g = self.course.target(0);
        let nrm = self.course.normal(0);
        let d = self.st[i].pos.sub(g);
        self.prev_dist[i] = d.length();
        self.prev_side[i] = d.dot(nrm);
        self.alive[i] = true;
        self.ended_now[i] = false;
        self.crashed[i] = false;
        self.end[i] = DroneEnd::None;
        self.t[i] = 0;
        self.lap_time[i] = -1.0;
        self.battery[i] = 1.0;
        self.thrust[i] = 0.0;
        self.inside_s[i] = 0.0;
        self.err_sum[i] = 0.0;
        self.err_n[i] = 0;
        self.wind_now[i] = self.wind_at(i, 0.0);
        for f in [
            self.f.gate_progress,
            self.f.gate_passed,
            self.f.crashed,
            self.f.angular_rate_sq,
            self.f.hit_obstacle,
            self.f.hit_frame,
            self.f.energy,
            self.f.finished,
        ] {
            self.fields.get_mut(f)[i] = 0.0;
        }
        self.write_fields(i);
    }

    /// `i` ve `j` aynı ormanda mı uçuyor? (tohumdan dizilen orman yoksa hep aynı yerdeler)
    pub fn same_forest(&self, i: usize, j: usize) -> bool {
        self.forest_seed[i] == self.forest_seed[j]
    }

    /// Burnu sıradaki hedefe döndüren dönüş komutu (−1…1)
    fn nose_command(&self, i: usize) -> f32 {
        let s = self.st[i];
        let d = self.course.target(self.next_gate[i]).sub(s.pos);
        let e = math::wrap_angle(math::atan2(d.y, d.x) - s.rot.yaw());
        (self.cfg.nose_gain * e / self.cfg.drone.max_rate).clamp(-1.0, 1.0)
    }

    fn wind_at(&self, i: usize, t: f32) -> V3 {
        self.cfg.wind.at(&self.wind_phase[i], t)
    }

    /// Ajanın bu denemedeki engelleri (görünüm için)
    pub fn obstacles_of(&self, i: usize) -> &[Obstacle] {
        &self.obst[i]
    }

    /// En yakın engelin yüzeyine yatay uzaklık (engelin tepesinden yüksekteyse sayılmaz)
    fn obstacle_dist(&self, i: usize, p: V3) -> f32 {
        let mut best = 50.0f32;
        for o in &self.obst[i] {
            if p.z > o.h + self.cfg.body_radius {
                continue;
            }
            let dx = p.x - o.x;
            let dy = p.y - o.y;
            let d = math::sqrt(dx * dx + dy * dy) - o.radius_at(p.z + self.cfg.body_radius);
            best = best.min(d);
        }
        best
    }

    /// Yatay ışın: (x, y)'den `a` yönünde `near` listesindeki engellere uzaklık (menzile kadar)
    fn ray(&self, near: &[Obstacle], p: V3, a: f32) -> f32 {
        let r = self.cfg.ray_range;
        let (dx, dy) = (math::cos(a), math::sin(a));
        let mut best = r;
        for o in near {
            let ox = o.x - p.x;
            let oy = o.y - p.y;
            let along = ox * dx + oy * dy;
            let rr = o.radius_at(p.z) + self.cfg.ray_beam;
            if along < -rr {
                continue;
            }
            let perp2 = ox * ox + oy * oy - along * along;
            let r2 = rr * rr;
            if perp2 > r2 {
                continue;
            }
            let hit = along - math::sqrt(r2 - perp2);
            if hit >= 0.0 && hit < best {
                best = hit;
            } else if hit < 0.0 {
                best = 0.0;
            }
        }
        best
    }

    /// Mesafe sensörünün okuması: ışınlar (drone'un yönüne göre) ve yükseklik, menzile bölünmüş
    pub fn rangefinder(&self, i: usize, out: &mut [f32]) {
        let n = self.cfg.rays;
        if n == 0 {
            return;
        }
        let s = self.st[i];
        let yaw = s.rot.yaw();
        let r = self.cfg.ray_range;
        // Menzile giremeyecek engeller baştan elenir (sonucu değiştirmez; sık ormanda ışınlar hızlanır)
        let near: Vec<Obstacle> = self.obst[i]
            .iter()
            .filter(|o| {
                let d = r + o.radius_at(s.pos.z) + self.cfg.ray_beam;
                let (dx, dy) = (o.x - s.pos.x, o.y - s.pos.y);
                s.pos.z <= o.h && dx * dx + dy * dy <= d * d
            })
            .copied()
            .collect();
        // Işınlar drone'un burnunun önünde yelpaze gibi açılır (120°): ileriyi sık görür
        let fov = 2.094_4f32;
        for k in 0..n {
            let a = if n == 1 { yaw } else { yaw - fov * 0.5 + fov * k as f32 / (n - 1) as f32 };
            out[k] = self.ray(&near, s.pos, a) / r;
        }
        out[n] = (s.pos.z / r).min(1.0);
    }

    fn write_fields(&mut self, i: usize) {
        let s = self.st[i];
        let up = s.rot.rotate(V3::new(0.0, 0.0, 1.0));
        let target = self.course.target(self.next_gate[i]);
        let td = s.pos.sub(target).length();
        let inside = self
            .course
            .hover
            .map_or(0.0, |(_, r)| if self.course.is_hover() && td <= r { 1.0 } else { 0.0 });
        let od = self.obstacle_dist(i, s.pos);
        let laps = self.laps(i) as f32;
        let w = self.wind_now[i];
        self.fields.get_mut(self.f.gates_passed)[i] = self.gates_passed[i] as f32;
        self.fields.get_mut(self.f.speed)[i] = s.vel.length();
        self.fields.get_mut(self.f.height)[i] = s.pos.z;
        self.fields.get_mut(self.f.tilt)[i] = 1.0 - up.z;
        self.fields.get_mut(self.f.lap_time)[i] = self.lap_time[i];
        self.fields.get_mut(self.f.time_alive)[i] = self.t[i] as f32 * self.cfg.dt;
        self.fields.get_mut(self.f.target_dist)[i] = td;
        self.fields.get_mut(self.f.inside)[i] = inside;
        self.fields.get_mut(self.f.obstacle_dist)[i] = od;
        self.fields.get_mut(self.f.battery)[i] = self.battery[i];
        self.fields.get_mut(self.f.thrust)[i] = self.thrust[i];
        self.fields.get_mut(self.f.wind_speed)[i] = math::sqrt(w.x * w.x + w.y * w.y);
        self.fields.get_mut(self.f.laps)[i] = laps;
    }

    fn finish(&mut self, i: usize, end: DroneEnd) {
        self.alive[i] = false;
        self.ended_now[i] = true;
        self.end[i] = end;
        self.crashed[i] = matches!(end, DroneEnd::Ground | DroneEnd::Obstacle | DroneEnd::Frame | DroneEnd::Lost | DroneEnd::Battery);
    }
}

impl BatchEnv for DroneEnv {
    fn spec(&self) -> &EnvSpec {
        &self.spec
    }

    fn num_agents(&self) -> usize {
        self.n
    }

    fn reset(&mut self, seeds: &[u64]) {
        for i in 0..self.n {
            self.reset_agent(i, seeds.get(i).copied().unwrap_or(0));
        }
        self.steps = 0;
    }

    fn reset_agents(&mut self, mask: &[bool], seeds: &[u64]) {
        for i in 0..self.n {
            if mask[i] {
                self.reset_agent(i, seeds.get(i).copied().unwrap_or(0));
            }
        }
    }

    fn step(&mut self, actions: &[f32]) {
        let sub_dt = self.cfg.dt / self.cfg.substeps as f32;
        let ng = self.course.gates.len();
        let hover = self.course.is_hover();
        let battery_on = self.cfg.battery_j > 0.0;
        for i in 0..self.n {
            self.ended_now[i] = false;
            if !self.alive[i] {
                for f in [
                    self.f.gate_progress,
                    self.f.gate_passed,
                    self.f.angular_rate_sq,
                    self.f.hit_obstacle,
                    self.f.hit_frame,
                    self.f.energy,
                    self.f.finished,
                ] {
                    self.fields.get_mut(f)[i] = 0.0;
                }
                continue;
            }
            let mut a = [0.0f32; 4];
            a.copy_from_slice(&actions[i * 4..(i + 1) * 4]);
            if self.cfg.nose_gain > 0.0 {
                a[3] = self.nose_command(i);
            }
            let t_now = self.t[i] as f32 * self.cfg.dt;
            let wind = self.wind_at(i, t_now);
            self.wind_now[i] = wind;
            let max_thrust = if battery_on && self.battery[i] <= 0.0 { 0.0 } else { 1.0 };
            let mut tf = 0.0;
            for _ in 0..self.cfg.substeps {
                tf = step_drone_wind(&self.cfg.drone, sub_dt, &mut self.st[i], &a, wind, max_thrust);
            }
            self.thrust[i] = tf;
            let v = self.st[i].vel.sub(wind).length();
            let energy = (tf * tf * self.cfg.max_power_w + self.cfg.drag_power * v * v * v) * self.cfg.dt;
            if battery_on {
                self.battery[i] = (self.battery[i] - energy / self.cfg.battery_j).max(0.0);
            }
            self.t[i] += 1;
            let s = self.st[i];

            // Sıradaki hedefe yaklaşma, kapıdan geçiş ve çerçeveye çarpma
            let g = self.course.target(self.next_gate[i]);
            let nrm = self.course.normal(self.next_gate[i]);
            let d = s.pos.sub(g);
            let side = d.dot(nrm);
            let dist = d.length();
            let progress = self.prev_dist[i] - dist;
            let mut passed = false;
            let mut frame_hit = false;
            if !hover && self.prev_side[i] < 0.0 && side >= 0.0 {
                let (inside, near) = match self.course.half {
                    Some(h) => {
                        let u = V3::new(-nrm.y, nrm.x, 0.0);
                        let du = d.dot(u).abs();
                        let dz = d.z.abs();
                        let fr = self.course.frame + self.cfg.body_radius;
                        (du <= h && dz <= h, du <= h + fr && dz <= h + fr)
                    }
                    None => {
                        let lateral = d.sub(nrm.scale(side)).length();
                        let fr = self.course.frame;
                        (lateral <= self.course.radius, fr > 0.0 && lateral <= self.course.radius + fr + self.cfg.body_radius)
                    }
                };
                passed = inside;
                frame_hit = !inside && near && self.course.frame > 0.0;
            }
            if passed {
                self.gates_passed[i] += 1;
                self.next_gate[i] = (self.next_gate[i] + 1) % ng;
                if self.lap_time[i] < 0.0 && self.gates_passed[i] as usize >= ng {
                    self.lap_time[i] = self.t[i] as f32 * self.cfg.dt;
                }
                let g2 = self.course.target(self.next_gate[i]);
                let n2 = self.course.normal(self.next_gate[i]);
                let d2 = s.pos.sub(g2);
                self.prev_dist[i] = d2.length();
                self.prev_side[i] = d2.dot(n2);
            } else {
                self.prev_dist[i] = dist;
                self.prev_side[i] = side;
            }
            if hover {
                if let Some((_, r)) = self.course.hover {
                    if dist <= r {
                        self.inside_s[i] += self.cfg.dt;
                    }
                }
                // Ölçü: ilk 2 saniyeden sonraki ortalama uzaklık (kalkış hareketi sayılmaz)
                if self.t[i] as f32 * self.cfg.dt > 2.0 {
                    self.err_sum[i] += dist;
                    self.err_n[i] += 1;
                }
            }

            // Çarpışmalar ve bitiş
            let od = self.obstacle_dist(i, s.pos);
            let hit_obstacle = od < self.cfg.body_radius;
            let laps = if ng > 0 { self.gates_passed[i] / ng as u32 } else { 0 };
            let end = if frame_hit {
                DroneEnd::Frame
            } else if hit_obstacle {
                DroneEnd::Obstacle
            } else if s.pos.z < 0.05 {
                if battery_on && self.battery[i] <= 0.0 {
                    DroneEnd::Battery
                } else {
                    DroneEnd::Ground
                }
            } else if self.cfg.finish_laps > 0 && laps >= self.cfg.finish_laps {
                // Bitiş, "kayboldu"dan önce: düz parkurda son kapıdan sonra sıradaki hedef (ilk
                // kapı) uzakta kalır
                DroneEnd::Finished
            } else if self.prev_dist[i] > self.cfg.max_distance {
                DroneEnd::Lost
            } else if self.t[i] >= self.episode_steps {
                DroneEnd::Timeout
            } else {
                DroneEnd::None
            };
            if end != DroneEnd::None {
                self.finish(i, end);
            }
            self.fields.get_mut(self.f.gate_progress)[i] = progress;
            self.fields.get_mut(self.f.gate_passed)[i] = if passed { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.crashed)[i] = if self.crashed[i] && self.ended_now[i] { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.hit_obstacle)[i] = if end == DroneEnd::Obstacle { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.hit_frame)[i] = if end == DroneEnd::Frame { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.angular_rate_sq)[i] = s.omega.dot(s.omega);
            self.fields.get_mut(self.f.energy)[i] = energy;
            self.fields.get_mut(self.f.finished)[i] = if end == DroneEnd::Finished { 1.0 } else { 0.0 };
            self.write_fields(i);
        }
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        let od = self.spec.obs_dim;
        let rays = self.cfg.rays;
        let hover = self.course.is_hover();
        for i in 0..self.n {
            let s = self.st[i];
            let k = self.next_gate[i];
            let g1 = self.course.target(k);
            let g2 = if hover { g1 } else { self.course.target(k + 1) };
            let r1 = s.rot.inverse_rotate(g1.sub(s.pos)).scale(0.1);
            let r2 = s.rot.inverse_rotate(g2.sub(s.pos)).scale(0.1);
            let nb = s.rot.inverse_rotate(self.course.normal(k));
            let vb = s.rot.inverse_rotate(s.vel).scale(0.1);
            let up = s.rot.inverse_rotate(V3::new(0.0, 0.0, 1.0));
            let w = s.omega.scale(0.2);
            let o = &mut out[i * od..(i + 1) * od];
            for (j, v) in [r1, r2, nb, vb, up, w].iter().enumerate() {
                o[j * 3] = v.x;
                o[j * 3 + 1] = v.y;
                o[j * 3 + 2] = v.z;
            }
            if rays > 0 {
                self.rangefinder(i, &mut o[18..18 + rays + 1]);
            }
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for i in 0..self.n {
            let ended = self.ended_now[i];
            let term = matches!(self.end[i], DroneEnd::Timeout);
            terminated[i] = ended && !term;
            truncated[i] = ended && term;
        }
    }

    fn alive(&self) -> &[bool] {
        &self.alive
    }

    fn render_state(&self, ids: &[u32], out: &mut RenderFrame) {
        out.ids.clear();
        out.x.clear();
        out.y.clear();
        out.heading.clear();
        out.alive.clear();
        for &id in ids {
            let s = self.st[id as usize];
            out.ids.push(id);
            out.x.push(s.pos.x);
            out.y.push(s.pos.y);
            out.heading.push(s.rot.yaw());
            out.alive.push(self.alive[id as usize]);
        }
    }

    fn end_agents(&mut self, mask: &[bool]) {
        for i in 0..self.n {
            if mask[i] && self.alive[i] {
                self.alive[i] = false;
                self.ended_now[i] = true;
                self.end[i] = DroneEnd::Timeout;
            }
        }
    }

    fn state_hash(&self) -> u64 {
        let mut h = StateHasher::new();
        h.write_u64(self.steps);
        for s in &self.st {
            for v in [s.pos, s.vel, s.omega] {
                h.write_f32(v.x);
                h.write_f32(v.y);
                h.write_f32(v.z);
            }
            h.write_f32(s.rot.w);
        }
        h.finish()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use nnsim_physics::drone::hover_action;

    fn course_def() -> CourseDef {
        CourseDef {
            format: COURSE_FORMAT.into(),
            name: "test".into(),
            gate_radius_m: 1.2,
            gate_half_m: None,
            frame_m: 0.0,
            start: StartDef {
                pos: [0.0, -5.0, 2.0],
                yaw_deg: 90.0,
            },
            gates: vec![
                GateDef {
                    pos: [0.0, 0.0, 2.0],
                    yaw_deg: 90.0,
                },
                GateDef {
                    pos: [0.0, 10.0, 2.0],
                    yaw_deg: 90.0,
                },
            ],
            hover: None,
            obstacles: vec![],
        }
    }

    fn course() -> Arc<Course> {
        Arc::new(Course::from_def(&course_def()).unwrap())
    }

    /// Burnu biraz indirip o açıda tutarak ileri uçar
    fn fly_forward(env: &mut DroneEnv, steps: usize) {
        let hover = hover_action(&DroneParams::default());
        for k in 0..steps {
            let pitch = if k < 6 { 0.5 } else { 0.0 };
            env.step(&[hover + 0.05, 0.0, pitch, 0.0]);
            if !env.alive()[0] {
                break;
            }
        }
    }

    #[test]
    fn hovering_drone_survives_without_progress() {
        let mut env = DroneEnv::new(course(), DroneEnvConfig::default(), 1);
        let a = [hover_action(&DroneParams::default()), 0.0, 0.0, 0.0];
        for _ in 0..200 {
            env.step(&a);
        }
        assert!(env.alive()[0]);
        assert_eq!(env.gates_passed(0), 0);
    }

    #[test]
    fn flying_forward_passes_the_gate() {
        // Burnu biraz indirip o açıda tut: itki ileri iter, ilk kapıdan geçmeli
        let mut env = DroneEnv::new(course(), DroneEnvConfig::default(), 1);
        let hover = hover_action(&DroneParams::default());
        for k in 0..150 {
            let pitch = if k < 6 { 0.5 } else { 0.0 };
            env.step(&[hover + 0.05, 0.0, pitch, 0.0]);
            if env.gates_passed(0) > 0 {
                break;
            }
        }
        assert_eq!(env.gates_passed(0), 1, "konum {:?}", env.drone(0).pos);
        assert_eq!(env.next_gate(0), 1);
    }

    #[test]
    fn falling_drone_crashes() {
        let mut env = DroneEnv::new(course(), DroneEnvConfig::default(), 1);
        for _ in 0..200 {
            env.step(&[-1.0, 0.0, 0.0, 0.0]);
        }
        assert!(!env.alive()[0]);
        assert!(env.crashed(0));
        assert_eq!(env.end_reason(0), DroneEnd::Ground);
    }

    #[test]
    fn square_gate_frame_is_a_crash() {
        // Kapı 1,5 m yana kaymış: drone açıklıktan değil çerçeveden geçer
        let mut def = course_def();
        def.gate_half_m = Some(1.0);
        def.frame_m = 0.15;
        def.gates[0].pos = [1.2, 0.0, 2.0];
        let mut env = DroneEnv::new(Arc::new(Course::from_def(&def).unwrap()), DroneEnvConfig::default(), 1);
        fly_forward(&mut env, 200);
        assert_eq!(env.end_reason(0), DroneEnd::Frame);
    }

    #[test]
    fn tree_in_the_way_is_a_crash_and_rays_see_it() {
        let mut def = course_def();
        def.obstacles.push(ObstacleDef {
            pos: [0.0, -2.5],
            radius_m: 0.4,
            height_m: 6.0,
            kind: "agac".into(),
            jitter_m: 0.0,
        });
        let cfg = DroneEnvConfig {
            rays: 8,
            ray_range: 10.0,
            ..Default::default()
        };
        let mut env = DroneEnv::new(Arc::new(Course::from_def(&def).unwrap()), cfg, 1);
        let mut obs = vec![0.0; env.spec().obs_dim];
        env.observations(&mut obs);
        // 8 ışınlık yelpazenin ortasındaki iki ışın burnun ±8,6°'sinde: ağaca yaklaşık 1,8 m
        let mid = obs[18 + 3].min(obs[18 + 4]);
        assert!(mid < 0.25, "ışın {mid}");
        fly_forward(&mut env, 200);
        assert_eq!(env.end_reason(0), DroneEnd::Obstacle);
    }

    #[test]
    fn hover_target_and_battery() {
        let mut def = course_def();
        def.gates.clear();
        def.hover = Some(HoverDef {
            pos: [0.0, -5.0, 2.0],
            radius_m: 0.5,
        });
        let cfg = DroneEnvConfig {
            battery_j: 50.0,
            ..Default::default()
        };
        let mut env = DroneEnv::new(Arc::new(Course::from_def(&def).unwrap()), cfg, 1);
        let a = [hover_action(&DroneParams::default()), 0.0, 0.0, 0.0];
        for _ in 0..2000 {
            env.step(&a);
            if !env.alive()[0] {
                break;
            }
        }
        // Asılı kalınca hedefin içindeydi; 50 J'lük pil bitince düştü
        assert!(env.hover_stats(0).0 > 1.0);
        assert_eq!(env.end_reason(0), DroneEnd::Battery);
    }

    #[test]
    fn wind_pushes_a_hovering_drone() {
        let cfg = DroneEnvConfig {
            wind: Wind {
                mean: [3.0, 0.0],
                gust: 0.0,
                period_s: 4.0,
            },
            ..Default::default()
        };
        let mut env = DroneEnv::new(course(), cfg, 1);
        let a = [hover_action(&DroneParams::default()), 0.0, 0.0, 0.0];
        for _ in 0..100 {
            env.step(&a);
        }
        assert!(env.drone(0).pos.x > 0.5, "x {}", env.drone(0).pos.x);
    }

    fn forest() -> ForestConfig {
        ForestConfig {
            x: [-12.0, 12.0],
            y: [-3.0, 30.0],
            gap: 3.0,
            radius: [0.3, 0.5],
            height: [11.0, 14.0],
            crown_z: 5.0,
            crown_r: 2.0,
            clear: 2.5,
            trees: 40,
            layouts: 0,
            seed: 7,
        }
    }

    #[test]
    fn forest_is_repeatable_and_leaves_room_to_fly() {
        let (f, c) = (forest(), course());
        let full = make_forest(&f, &c, 5);
        assert_eq!(full, make_forest(&f, &c, 5));
        assert_ne!(full, make_forest(&f, &c, 6));
        assert!(full.len() > 30, "{} ağaç", full.len());
        for (k, a) in full.iter().enumerate() {
            let d = |x: f32, y: f32| ((a.x - x).powi(2) + (a.y - y).powi(2)).sqrt();
            assert!(d(c.start_pos.x, c.start_pos.y) >= f.clear);
            assert!(c.gates.iter().all(|(g, _)| d(g.x, g.y) >= f.clear));
            assert!(full[..k].iter().all(|b| d(b.x, b.y) >= f.gap));
        }
    }

    #[test]
    fn number_of_forests_limits_what_the_drone_sees() {
        let seen = |layouts: u64| {
            let f = ForestConfig { layouts, trees: 20, ..forest() };
            let mut env = DroneEnv::new(course(), DroneEnvConfig { forest: Some(f), ..Default::default() }, 64);
            env.reset(&(100..164).collect::<Vec<u64>>());
            let mut all = env.forest_seed.clone();
            all.sort_unstable();
            all.dedup();
            all.len()
        };
        assert_eq!(seen(1), 1);
        assert_eq!(seen(4), 4);
        assert_eq!(seen(0), 64);
    }

    #[test]
    fn crown_blocks_flight_over_the_trunks_but_not_under_it() {
        let mut def = course_def();
        def.start.pos = [0.0, -5.0, 2.0];
        let cfg = DroneEnvConfig { rays: 9, ray_range: 10.0, ..Default::default() };
        let mut env = DroneEnv::new(Arc::new(Course::from_def(&def).unwrap()), cfg, 1);
        let tree = Obstacle { x: 2.0, y: -2.0, r: 0.3, h: 12.0, jitter: 0.0, crown_z: 5.0, crown_r: 2.5 };
        env.obst[0] = vec![tree];
        let ahead = |env: &DroneEnv| {
            let mut out = vec![0.0; 10];
            env.rangefinder(0, &mut out);
            out[4]
        };
        // Alçakta burnun önü boş; taç hizasında taç ışını keser
        assert_eq!(ahead(&env), 1.0);
        env.st[0].pos.z = 7.0;
        assert!(ahead(&env) < 0.25, "ışın {}", ahead(&env));
        env.st[0].pos.z = 13.0;
        assert_eq!(ahead(&env), 1.0);
    }

    #[test]
    fn nose_follows_the_next_gate_when_the_flight_computer_steers_it() {
        let mut def = course_def();
        def.start.yaw_deg = 0.0;
        let cfg = DroneEnvConfig { nose_gain: 3.0, ..Default::default() };
        let mut env = DroneEnv::new(Arc::new(Course::from_def(&def).unwrap()), cfg, 1);
        // Beynin dönüş komutu ters yönde olsa da burun kapıya (kuzeye) döner
        let a = [hover_action(&DroneParams::default()), 0.0, 0.0, -1.0];
        for _ in 0..100 {
            env.step(&a);
        }
        let yaw = env.drone(0).rot.yaw().to_degrees();
        assert!((yaw - 90.0).abs() < 8.0, "burun {yaw}°");
    }
}
