//! Pervaneli uçak: pistten kalkış, rota noktaları ve iniş. N uçak aynı rotada, birbirini görmeden uçar.
//!
//! İki görev var:
//! - **Rota** (varsayılan): uçak pistte durur, kalkar ve rota noktalarına sırayla uçar. Rota
//!   noktaları bir döngüdür (sonuncudan sonra yine birinciye gidilir). `finish_waypoints` > 0 ise
//!   o kadar noktaya varınca bölüm başarıyla biter.
//! - **İniş** (`landing`): uçak son yaklaşmada, süzülüş yolunun üstünde başlar; piste teker koyup
//!   pistte durmalıdır. Pistin dışında yere değmek, sert iniş, burun ya da kanat ucu kazadır.
//!   Gaz yarının altındayken ana tekerlekler frenlenir: gaz kolu ne kadar geride ise fren o kadar
//!   güçlü (−1'de, rölantide, tam fren).
//!
//! Gözlem (20): sıradaki ve ondan sonraki hedefin gövde eksenindeki yönü ve uzaklığı (rotada rota
//! noktaları; inişte pistteki nişan noktası ve pistin sonu), gövde eksenindeki hız, gövde eksenindeki
//! "yukarı" yönü, açısal hız, irtifa, motor gücü, tekerleklerin yere değip değmediği. İniş görevinde
//! 25: yere yakın hassas irtifa (radar altimetre, 0–20 m), dikey hız ve aletli iniş sisteminin (ILS)
//! göstergeleri (pist ekseninden ve süzülüş yolundan sapma, burnun pist yönünden sapması) eklenir.
//! Eylem (4, [-1, 1]): irtifa dümeni, kanatçık, istikamet dümeni, gaz.
//! Rotalar `content/routes/*.json` dosyalarından yüklenir. İsteğe bağlı rüzgâr (drone ortamındakiyle
//! aynı model) yalnızca aerodinamiği etkiler; tekerlekler yere göre hızı görür.

use crate::drone_env::Wind;
use nnsim_core::{math, BatchEnv, EnvSpec, FieldTable, RenderFrame, Rng, StateHasher};
use nnsim_physics::plane::{step_plane_ext, Crash, PlaneParams, PlaneState, Quat, V3};
use rayon::prelude::*;
use serde::Deserialize;
use std::path::Path;
use std::sync::Arc;

pub const ROUTE_FORMAT: &str = "nnsim.route/0.1";
pub const PLANE_OBS: usize = 20;
/// İniş görevinde gözleme beş öğe eklenir: yere yakınken hassas irtifa (radar altimetre, 0–20 m),
/// dikey hız ve aletli iniş sisteminin (ILS) göstergeleri: pist ekseninden yana sapma (localizer),
/// süzülüş yolundan sapma (glide slope) ve burnun pist yönünden sapması
pub const PLANE_OBS_LANDING: usize = 25;
/// Meydan turunda bir öğe daha: sıra inişte mi (0 rota, 1 son yaklaşma)
pub const PLANE_OBS_CIRCUIT: usize = 26;

#[derive(Deserialize, Clone, Debug)]
pub struct RunwayDef {
    /// Uçağın başladığı nokta (pist başı), yatay düzlemde
    pub pos: [f32; 2],
    pub heading_deg: f32,
    pub length_m: f32,
    pub width_m: f32,
}

#[derive(Deserialize, Clone, Debug)]
pub struct RouteDef {
    pub format: String,
    pub name: String,
    pub waypoint_radius_m: f32,
    pub runway: RunwayDef,
    /// Rota noktaları (iniş görevinde boş olabilir)
    #[serde(default)]
    pub waypoints: Vec<[f32; 3]>,
}

pub struct Route {
    pub name: String,
    pub radius: f32,
    pub waypoints: Vec<V3>,
    pub runway_start: V3,
    pub runway_heading: f32,
    pub runway_length: f32,
    pub runway_width: f32,
}

impl Route {
    pub fn load(path: &Path) -> Result<Route, String> {
        let text =
            std::fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: RouteDef =
            serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        Route::from_def(&def)
    }

    pub fn from_def(def: &RouteDef) -> Result<Route, String> {
        if def.format != ROUTE_FORMAT {
            return Err(format!("bilinmeyen rota biçimi: {}", def.format));
        }
        if def.waypoint_radius_m <= 0.0 {
            return Err("rota noktası yarıçapı pozitif olmalı".into());
        }
        if def.runway.length_m <= 0.0 || def.runway.width_m <= 0.0 {
            return Err("pistin uzunluğu ve genişliği pozitif olmalı".into());
        }
        Ok(Route {
            name: def.name.clone(),
            radius: def.waypoint_radius_m,
            waypoints: def.waypoints.iter().map(|w| V3::new(w[0], w[1], w[2])).collect(),
            runway_start: V3::new(def.runway.pos[0], def.runway.pos[1], 0.0),
            runway_heading: def.runway.heading_deg.to_radians(),
            runway_length: def.runway.length_m,
            runway_width: def.runway.width_m,
        })
    }

    /// Pistin yönü (yatay birim vektör)
    pub fn runway_dir(&self) -> V3 {
        V3::new(math::cos(self.runway_heading), math::sin(self.runway_heading), 0.0)
    }

    /// Pist eksenine göre konum: (pist başından ileri, eksenden sola) m
    pub fn runway_coords(&self, x: f32, y: f32) -> (f32, f32) {
        let (c, s) = (math::cos(self.runway_heading), math::sin(self.runway_heading));
        let dx = x - self.runway_start.x;
        let dy = y - self.runway_start.y;
        (dx * c + dy * s, -dx * s + dy * c)
    }

    /// Pistin ekseninde, pist başından `along` m ilerideki nokta, `z` yüksekliğinde
    pub fn runway_point(&self, along: f32, z: f32) -> V3 {
        let d = self.runway_dir();
        V3::new(self.runway_start.x + d.x * along, self.runway_start.y + d.y * along, z)
    }

    /// Yatay düzlemdeki (x, y) noktası pistin üstünde mi. Pist, uçağın başladığı noktanın 10 m
    /// gerisinden başlar.
    pub fn on_runway(&self, x: f32, y: f32) -> bool {
        let (along, across) = self.runway_coords(x, y);
        along >= -10.0 && along <= self.runway_length && across.abs() <= 0.5 * self.runway_width
    }
}

/// İniş görevi: süzülüş yolu, başlangıç ve "durdu" ölçütü
#[derive(Clone, Debug)]
pub struct LandingConfig {
    /// Süzülüş yolunun açısı (rad)
    pub glide: f32,
    /// Nişan noktasının pist başından uzaklığı (m): süzülüş yolu piste bu noktada değer
    pub aim_m: f32,
    /// Başlangıç: nişan noktasına uzaklık (m), hız (m/s), motor gücü (0..1)
    pub start_dist: f32,
    pub start_speed: f32,
    pub start_engine: f32,
    /// Başlangıçta süzülüş yoluna göre sabit sapmalar: yana (m, sola +), irtifa (m), yön (rad, sola +)
    pub offset: [f32; 3],
    /// Eğitimde her bölüme eklenen rastgele sapmaların genliği (aynı sırayla)
    pub jitter: [f32; 3],
    /// Müfredat: bölümlerin bu oranı piste yakın başlar (nişan noktasına 40 m ile `start_dist` arası)
    pub near_start: f32,
    /// Pistte üç tekerlek yerdeyken yer hızı bunun altına inince "indi" sayılır (m/s)
    pub stop_speed: f32,
}

impl Default for LandingConfig {
    fn default() -> Self {
        LandingConfig {
            glide: 3.0f32.to_radians(),
            aim_m: 250.0,
            start_dist: 1000.0,
            start_speed: 33.0,
            start_engine: 0.15,
            offset: [0.0; 3],
            jitter: [0.0; 3],
            near_start: 0.0,
            stop_speed: 3.0,
        }
    }
}

/// Meydan turu görevi: pistten kalk, rota noktalarını sırayla geç, aynı piste in ve dur. Son rota
/// noktasına varınca iniş başlar (`on_final`): hedef nişan noktası olur, tekerlekler frenlenir.
#[derive(Clone, Debug)]
pub struct CircuitConfig {
    /// Uçuşun turun neresinde başladığının payları: 0. pist başı, k. ise k. rota noktası (oradan
    /// sonraki bacak); toplamı 1 olmak zorunda değil. Boşsa hep pist başı.
    pub starts: Vec<f32>,
    /// Bacakların başında hız (m/s; son yaklaşmada `LandingConfig::start_speed`)
    pub leg_speed: f32,
    /// Bacak başlangıçlarına eklenen rastgele sapma: yana (m), irtifa (m), yön (rad)
    pub jitter: [f32; 3],
    /// Uçuş bacağın neresinden başlar: 0 hep başından, 0,8 bacağın ilk %80'inde rastgele bir yerden
    pub spread: f32,
    /// Sıradaki hedeften, bacağın başındaki uzaklıktan bu kadar daha uzağa giden uçak rotadan
    /// uzaklaşmış sayılır (m; 0 = yalnızca `max_distance`)
    pub stray_m: f32,
}

impl Default for CircuitConfig {
    fn default() -> Self {
        CircuitConfig {
            starts: Vec::new(),
            leg_speed: 40.0,
            jitter: [0.0; 3],
            spread: 0.0,
            stray_m: 0.0,
        }
    }
}

#[derive(Clone, Debug)]
pub struct PlaneEnvConfig {
    /// Denetim adımı (s)
    pub dt: f32,
    /// Denetim adımı başına fizik alt adımı
    pub substeps: u32,
    pub episode_s: f32,
    /// Sıradaki hedeften bu kadar uzaklaşan uçak "kayboldu" sayılır (m)
    pub max_distance: f32,
    /// Müfredat (rota görevi): bölümlerin bu oranı pistte değil havada başlar (pistin 350 m
    /// ilerisinde, 25 m irtifada, 38 m/s ile tırmanırken). Uçuşu havadan başlayan bölümlerden,
    /// kalkışı pistten başlayanlardan öğrenir. Ölçümdeki değerlendirme her zaman pistten başlar.
    pub airborne_start: f32,
    pub plane: PlaneParams,
    pub wind: Wind,
    /// Rota görevinde bu kadar rota noktasına varınca bölüm başarıyla biter (0 = süre dolana kadar)
    pub finish_waypoints: u32,
    /// İniş görevi (yoksa kalkış ve rota)
    pub landing: Option<LandingConfig>,
    /// Meydan turu: `landing` ile birlikte verilir (süzülüş yolu ve durma ölçütü oradan)
    pub circuit: Option<CircuitConfig>,
}

impl Default for PlaneEnvConfig {
    fn default() -> Self {
        PlaneEnvConfig {
            dt: 1.0 / 25.0,
            substeps: 4,
            episode_s: 120.0,
            max_distance: 2500.0,
            airborne_start: 0.0,
            plane: PlaneParams::trainer(),
            wind: Wind::default(),
            finish_waypoints: 0,
            landing: None,
            circuit: None,
        }
    }
}

impl PlaneEnvConfig {
    /// Gözlemin boyu
    pub fn obs_dim(&self) -> usize {
        match (&self.landing, &self.circuit) {
            (Some(_), Some(_)) => PLANE_OBS_CIRCUIT,
            (Some(_), None) => PLANE_OBS_LANDING,
            _ => PLANE_OBS,
        }
    }
}

/// Bölümün bitiş nedeni
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum PlaneEnd {
    #[default]
    None,
    /// Burun ya da pervane yere değdi
    Nose,
    /// Kanat ucu yere değdi
    WingTip,
    /// Tekerlek yere çok hızlı vurdu
    HardLanding,
    /// Hedeften çok uzaklaştı
    Lost,
    /// İniş görevinde tekerlekler pistin dışında yere değdi
    OffRunway,
    /// Süre doldu
    Timeout,
    /// Rota görevinde istenen sayıda rota noktasına vardı
    Finished,
    /// İniş görevinde pistte durdu
    Landed,
}

impl PlaneEnd {
    pub fn id(self) -> &'static str {
        match self {
            PlaneEnd::None => "",
            PlaneEnd::Nose => "nose",
            PlaneEnd::WingTip => "wing_tip",
            PlaneEnd::HardLanding => "hard_landing",
            PlaneEnd::Lost => "lost",
            PlaneEnd::OffRunway => "off_runway",
            PlaneEnd::Timeout => "timeout",
            PlaneEnd::Finished => "finished",
            PlaneEnd::Landed => "landed",
        }
    }

    /// Kaza ya da başarısızlık (kayboldu, pistten çıktı dahil)
    pub fn is_failure(self) -> bool {
        matches!(
            self,
            PlaneEnd::Nose | PlaneEnd::WingTip | PlaneEnd::HardLanding | PlaneEnd::Lost | PlaneEnd::OffRunway
        )
    }

    /// Görünüm için sayı: 0 sürüyor, 1 burun, 2 kanat ucu, 3 sert iniş, 4 kayboldu, 5 pistten çıktı,
    /// 6 süre doldu, 7 rotayı bitirdi, 8 indi ve durdu
    pub fn code(self) -> u32 {
        match self {
            PlaneEnd::None => 0,
            PlaneEnd::Nose => 1,
            PlaneEnd::WingTip => 2,
            PlaneEnd::HardLanding => 3,
            PlaneEnd::Lost => 4,
            PlaneEnd::OffRunway => 5,
            PlaneEnd::Timeout => 6,
            PlaneEnd::Finished => 7,
            PlaneEnd::Landed => 8,
        }
    }

    fn from_crash(c: Crash) -> Self {
        match c {
            Crash::None => PlaneEnd::None,
            Crash::Nose => PlaneEnd::Nose,
            Crash::WingTip => PlaneEnd::WingTip,
            Crash::HardLanding => PlaneEnd::HardLanding,
        }
    }
}

/// İniş görevinin nişan noktası (ağırlık merkezinin yerde dururken yüksekliğinde)
fn aim_point(route: &Route, l: &LandingConfig, rest: f32) -> V3 {
    route.runway_point(l.aim_m, rest)
}

/// Gözlemdeki iki hedef ve sıradaki hedef. İnişte (`on_final`) nişan noktası ve pistin sonu, rotada
/// sıradaki iki rota noktası; meydan turunda son noktadan sonrası nişan noktasıdır.
fn targets(cfg: &PlaneEnvConfig, route: &Route, next: usize, on_final: bool) -> [V3; 2] {
    let rest = cfg.plane.rest_height;
    let n = route.waypoints.len();
    match &cfg.landing {
        Some(l) if on_final => [aim_point(route, l, rest), route.runway_point(route.runway_length, rest)],
        Some(l) if next + 1 >= n => [route.waypoints[next], aim_point(route, l, rest)],
        _ => [route.waypoints[next], route.waypoints[(next + 1) % n]],
    }
}

/// Son yaklaşmada, süzülüş yolunun üstünde başlayan uçak
fn approach_state(cfg: &PlaneEnvConfig, l: &LandingConfig, route: &Route, seed: u64) -> PlaneState {
    let mut rng = Rng::derive(seed, 0x1a2d_1e55);
    let mut dist = l.start_dist;
    if l.near_start > 0.0 && rng.uniform() < l.near_start {
        dist = rng.range(40.0f32.min(l.start_dist), l.start_dist);
    }
    let mut jit = [0.0f32; 3];
    for k in 0..3 {
        if l.jitter[k] > 0.0 {
            jit[k] = rng.range(-l.jitter[k], l.jitter[k]);
        }
    }
    let lat = l.offset[0] + jit[0];
    let alt = (dist * math::tan(l.glide) + l.offset[1] + jit[1]).max(5.0);
    let hdg = route.runway_heading + l.offset[2] + jit[2];
    let d = route.runway_dir();
    let left = V3::new(-d.y, d.x, 0.0);
    let p = aim_point(route, l, 0.0).sub(d.scale(dist)).add(left.scale(lat));
    let (c, s) = (math::cos(hdg), math::sin(hdg));
    let v = l.start_speed;
    let (cg, sg) = (math::cos(l.glide), math::sin(l.glide));
    // Süzülüşte burun hücum açısı kadar yukarıda, süzülüş açısı kadar aşağıda: ≈ 4°
    let pitch = 0.075;
    PlaneState {
        pos: V3::new(p.x, p.y, cfg.plane.rest_height + alt),
        vel: V3::new(c * v * cg, s * v * cg, -v * sg),
        rot: Quat::from_yaw(hdg).mul(Quat::from_axis_angle(V3::new(0.0, 1.0, 0.0), -pitch)),
        omega: V3::ZERO,
        engine: l.start_engine,
    }
}

/// Meydan turunda `leg`. rota noktasında, sonraki hedefe dönük başlayan uçak
fn leg_state(cfg: &PlaneEnvConfig, c: &CircuitConfig, route: &Route, leg: usize, seed: u64) -> PlaneState {
    let mut rng = Rng::derive(seed, 0x7a11_1e65);
    let mut jit = [0.0f32; 3];
    for k in 0..3 {
        if c.jitter[k] > 0.0 {
            jit[k] = rng.range(-c.jitter[k], c.jitter[k]);
        }
    }
    let to = route.waypoints[leg];
    let d = to.sub(route.waypoints[leg - 1]);
    let u = if c.spread > 0.0 { rng.range(0.0, c.spread) } else { 0.0 };
    let from = route.waypoints[leg - 1].add(d.scale(u));
    let hdg = math::atan2(d.y, d.x) + jit[2];
    let (c0, s0) = (math::cos(hdg), math::sin(hdg));
    let v = c.leg_speed;
    PlaneState {
        pos: V3::new(from.x - s0 * jit[0], from.y + c0 * jit[0], (from.z + jit[1]).max(cfg.plane.rest_height + 10.0)),
        vel: V3::new(c0 * v, s0 * v, 0.0),
        rot: Quat::from_yaw(hdg).mul(Quat::from_axis_angle(V3::new(0.0, 1.0, 0.0), -0.04)),
        omega: V3::ZERO,
        engine: 0.6,
    }
}

/// Meydan turunda uçuşun başladığı yer: 0 pist başı, k ise k. rota noktası
fn start_leg(c: &CircuitConfig, legs: usize, seed: u64) -> usize {
    let total: f32 = c.starts.iter().take(legs + 1).map(|w| w.max(0.0)).sum();
    if total <= 0.0 {
        return 0;
    }
    let mut u = Rng::derive(seed, 0x0de5_57a7).uniform() * total;
    for (k, w) in c.starts.iter().take(legs + 1).enumerate() {
        u -= w.max(0.0);
        if u < 0.0 {
            return k;
        }
    }
    legs.min(c.starts.len() - 1)
}

/// Bir uçağın bölüm durumu
#[derive(Clone, Debug)]
struct Craft {
    st: PlaneState,
    next: usize,
    reached: u32,
    /// İnişte mi: iniş görevinde hep, meydan turunda son rota noktasından sonra
    on_final: bool,
    /// Uçuşun başladığı yer (meydan turunda: 0 pist başı, k ise k. rota noktası)
    start: usize,
    /// Bacağın başında sıradaki hedefe uzaklık (m)
    leg_dist: f32,
    prev_dist: f32,
    alive: bool,
    ended_now: bool,
    /// Bitiş nedeni (sürerken `None`)
    end: PlaneEnd,
    t: u32,
    // son adımın olayları
    progress: f32,
    reached_now: bool,
    stalled: bool,
    tail_strike: bool,
    wheels: u8,
    touchdown_now: bool,
    /// İlk kez yerden kesildiği an (s)
    liftoff_s: f32,
    /// Havada bulundu mu (yere değmesi "teker koyma" sayılsın diye)
    airborne: bool,
    /// Havadan sonra tekerleğin yere ilk değdiği an (s; −1 = henüz değil), o anki alçalma hızı
    /// (m/s) ve yeri
    touchdown_s: f32,
    touchdown_sink: f32,
    touchdown_pos: V3,
    wind_phase: [f32; 3],
    /// Bu adımdaki rüzgâr (dünya ekseni, m/s)
    wind: V3,
    /// Son eylem (görünüm için: kumanda yüzeyleri ve gaz)
    action: [f32; 4],
}

impl Craft {
    fn new(cfg: &PlaneEnvConfig, route: &Route, seed: u64) -> Self {
        let legs = route.waypoints.len();
        let start = cfg.circuit.as_ref().map_or(0, |c| start_leg(c, legs, seed));
        let on_final = cfg.landing.is_some() && (cfg.circuit.is_none() || start >= legs);
        let st = if let (Some(l), true) = (&cfg.landing, on_final) {
            approach_state(cfg, l, route, seed)
        } else if let (Some(c), true) = (&cfg.circuit, start > 0) {
            leg_state(cfg, c, route, start, seed)
        } else {
            let airborne = cfg.airborne_start > 0.0
                && Rng::derive(seed, 0x0a1b_0e5e).uniform() < cfg.airborne_start;
            if airborne {
                let h = route.runway_heading;
                let (c, s) = (math::cos(h), math::sin(h));
                let (dist, alt, speed, climb, pitch) = (350.0, 25.0, 38.0, 0.05, 0.08);
                PlaneState {
                    pos: V3::new(
                        route.runway_start.x + c * dist,
                        route.runway_start.y + s * dist,
                        cfg.plane.rest_height + alt,
                    ),
                    vel: V3::new(c * speed, s * speed, speed * climb),
                    // Burun yukarı: gövde y (sol) ekseni etrafında negatif dönüş
                    rot: Quat::from_yaw(h).mul(Quat::from_axis_angle(V3::new(0.0, 1.0, 0.0), -pitch)),
                    omega: V3::ZERO,
                    engine: 1.0,
                }
            } else {
                PlaneState::on_ground(
                    &cfg.plane,
                    route.runway_start.x,
                    route.runway_start.y,
                    route.runway_heading,
                )
            }
        };
        let wind_phase = if cfg.wind.is_calm() {
            [0.0; 3]
        } else {
            let mut r = Rng::derive(seed, 0x0a1b_3d11);
            [r.range(0.0, 6.283), r.range(0.0, 6.283), r.range(0.0, 6.283)]
        };
        let next = if on_final { 0 } else { start };
        let prev_dist = targets(cfg, route, next, on_final)[0].sub(st.pos).length();
        let flying = on_final || start > 0;
        Craft {
            st,
            next,
            reached: start as u32,
            on_final,
            start,
            leg_dist: prev_dist,
            prev_dist,
            alive: true,
            ended_now: false,
            end: PlaneEnd::None,
            t: 0,
            progress: 0.0,
            reached_now: false,
            stalled: false,
            tail_strike: false,
            wheels: if flying { 0 } else { 3 },
            touchdown_now: false,
            liftoff_s: -1.0,
            airborne: flying,
            touchdown_s: -1.0,
            touchdown_sink: 0.0,
            touchdown_pos: V3::ZERO,
            wind_phase,
            wind: V3::ZERO,
            action: [0.0; 4],
        }
    }

    fn step(&mut self, cfg: &PlaneEnvConfig, route: &Route, a: &[f32], episode_steps: u32) {
        self.ended_now = false;
        self.progress = 0.0;
        self.reached_now = false;
        self.touchdown_now = false;
        if !self.alive {
            self.stalled = false;
            self.tail_strike = false;
            return;
        }
        for (k, x) in self.action.iter_mut().enumerate() {
            *x = a[k].clamp(-1.0, 1.0);
        }
        let sub_dt = cfg.dt / cfg.substeps as f32;
        // Rüzgâr denetim adımı boyunca sabit; fren yalnızca inişte
        self.wind = cfg.wind.at(&self.wind_phase, self.t as f32 * cfg.dt);
        let brake = if self.on_final { (-a[3]).clamp(0.0, 1.0) } else { 0.0 };
        let mut stalled = false;
        let mut tail = false;
        let mut wheels = 0;
        let mut crash = Crash::None;
        for _ in 0..cfg.substeps {
            let vz = self.st.vel.z;
            let info = step_plane_ext(&cfg.plane, sub_dt, &mut self.st, a, self.wind, brake);
            stalled |= info.stalled && info.wheels_on_ground == 0;
            tail |= info.tail_strike;
            wheels = info.wheels_on_ground;
            if wheels > 0 && self.airborne && self.touchdown_s < 0.0 && (self.on_final || cfg.circuit.is_none()) {
                self.touchdown_s = (self.t + 1) as f32 * cfg.dt;
                self.touchdown_sink = (-vz).max(0.0);
                self.touchdown_pos = self.st.pos;
                self.touchdown_now = true;
            }
            if info.crashed() {
                crash = info.crash;
                break;
            }
        }
        self.t += 1;
        self.stalled = stalled;
        self.tail_strike = tail;
        self.wheels = wheels;
        let lifted = wheels == 0 && self.st.pos.z > cfg.plane.rest_height + 1.0;
        if self.liftoff_s < 0.0 && lifted {
            self.liftoff_s = self.t as f32 * cfg.dt;
        }
        self.airborne |= lifted;

        let mut end = PlaneEnd::from_crash(crash);
        // Meydan turunda ilk rota noktasından sonra pistin dışına değmek, inişten önce de "pistten
        // çıktı". Kalkışta değil: ilk denemelerde uçak kısa sıçrayışlarla çime değer.
        if cfg.circuit.is_some() && !self.on_final && self.reached > 0 && wheels > 0 && end == PlaneEnd::None {
            let p = self.st.pos;
            if !route.on_runway(p.x, p.y) {
                end = PlaneEnd::OffRunway;
            }
        }
        if let (Some(l), true) = (&cfg.landing, self.on_final) {
            let dist = aim_point(route, l, cfg.plane.rest_height).sub(self.st.pos).length();
            self.progress = self.prev_dist - dist;
            self.prev_dist = dist;
            if end == PlaneEnd::None && wheels > 0 {
                let p = self.st.pos;
                let v = self.st.vel;
                if !route.on_runway(p.x, p.y) {
                    end = PlaneEnd::OffRunway;
                } else if wheels >= 3 && math::sqrt(v.x * v.x + v.y * v.y) < l.stop_speed {
                    end = PlaneEnd::Landed;
                }
            }
        } else {
            let n = route.waypoints.len();
            let dist = route.waypoints[self.next].sub(self.st.pos).length();
            self.progress = self.prev_dist - dist;
            if dist <= route.radius {
                self.reached += 1;
                self.reached_now = true;
                self.next = (self.next + 1) % n;
                if cfg.circuit.is_some() && self.next == 0 {
                    self.on_final = true;
                }
                self.prev_dist = targets(cfg, route, self.next, self.on_final)[0].sub(self.st.pos).length();
                self.leg_dist = self.prev_dist;
            } else {
                self.prev_dist = dist;
            }
            if end == PlaneEnd::None && cfg.finish_waypoints > 0 && self.reached >= cfg.finish_waypoints {
                end = PlaneEnd::Finished;
            }
        }

        let st = self.st;
        let bad = !(st.pos.x.is_finite() && st.vel.length().is_finite());
        let stray = cfg
            .circuit
            .as_ref()
            .is_some_and(|c| c.stray_m > 0.0 && self.wheels == 0 && self.prev_dist > self.leg_dist + c.stray_m);
        if end == PlaneEnd::None && (self.prev_dist > cfg.max_distance || stray || bad) {
            end = PlaneEnd::Lost;
        }
        if end == PlaneEnd::None && self.t >= episode_steps {
            end = PlaneEnd::Timeout;
        }
        if end != PlaneEnd::None {
            self.alive = false;
            self.ended_now = true;
            self.end = end;
        }
    }

    fn observe(&self, cfg: &PlaneEnvConfig, route: &Route, o: &mut [f32]) {
        let s = &self.st;
        let mut k = 0;
        for w in targets(cfg, route, self.next, self.on_final) {
            let d = w.sub(s.pos);
            let dist = d.length().max(1e-3);
            let dir = s.rot.inverse_rotate(d.scale(1.0 / dist));
            o[k] = dir.x;
            o[k + 1] = dir.y;
            o[k + 2] = dir.z;
            o[k + 3] = (dist / 1000.0).min(3.0);
            k += 4;
        }
        let vb = s.body_velocity().scale(1.0 / 50.0);
        let up = s.rot.inverse_rotate(V3::new(0.0, 0.0, 1.0));
        let w = s.omega.scale(0.5);
        for v in [vb, up, w] {
            o[k] = v.x;
            o[k + 1] = v.y;
            o[k + 2] = v.z;
            k += 3;
        }
        let alt = s.pos.z - cfg.plane.rest_height;
        o[k] = (alt / 100.0).min(5.0);
        o[k + 1] = s.engine;
        o[k + 2] = if self.wheels > 0 { 1.0 } else { 0.0 };
        if let Some(l) = &cfg.landing {
            o[k + 3] = (alt / 20.0).clamp(0.0, 1.0);
            o[k + 4] = (s.vel.z / 5.0).clamp(-2.0, 2.0);
            let (along, across) = route.runway_coords(s.pos.x, s.pos.y);
            let glide_err = alt - (l.aim_m - along).max(0.0) * math::tan(l.glide);
            o[k + 5] = (across / 30.0).clamp(-2.0, 2.0);
            o[k + 6] = (glide_err / 15.0).clamp(-2.0, 2.0);
            o[k + 7] = math::wrap_angle(s.rot.yaw() - route.runway_heading).clamp(-1.0, 1.0);
            if cfg.circuit.is_some() {
                o[k + 8] = if self.on_final { 1.0 } else { 0.0 };
                if !self.on_final {
                    // Pist göstergeleri (eksen, süzülüş yolu, pist yönü) son yaklaşmaya kadar kapalı.
                    // Açıkken pistin başında bekleyen uçak, inip durmuş uçakla neredeyse aynı şeyi
                    // görüyor: beyin inişte öğrendiği "gazı kes, frenle"yi kalkışta da yapıyordu.
                    o[k + 5..k + 8].fill(0.0);
                }
            }
        }
    }
}

/// Gövde eksenindeki hava hızından hücum ve yana kayma açıları (rad)
fn air_angles(v: V3) -> (f32, f32) {
    let speed = v.length();
    if speed < 1e-3 {
        return (0.0, 0.0);
    }
    let s = (-v.y / speed).clamp(-1.0, 1.0);
    (math::atan2(-v.z, v.x), math::atan2(s, math::sqrt(1.0 - s * s)))
}

struct FieldIdx {
    airspeed: usize,
    angle_of_attack: usize,
    sideslip: usize,
    altitude: usize,
    vertical_speed: usize,
    pitch: usize,
    roll: usize,
    throttle: usize,
    on_ground: usize,
    on_runway: usize,
    stalled: usize,
    tail_strike: usize,
    crashed: usize,
    waypoint_rel_pos: usize,
    waypoint_distance: usize,
    waypoint_progress: usize,
    waypoint_reached: usize,
    waypoints_reached: usize,
    angular_rate_sq: usize,
    time_alive: usize,
    dt: usize,
    ground_speed: usize,
    wind_speed: usize,
    centerline: usize,
    heading_error: usize,
    aim_distance: usize,
    glide_error: usize,
    touchdown: usize,
    touchdown_sink: usize,
    landed: usize,
    off_runway: usize,
    finished: usize,
    on_final: usize,
}

/// Bir uçağın en son biten denemesi: bitiş nedeni, o ana kadar biten deneme sayısı, bittiği yer
#[derive(Clone, Copy, Debug)]
pub struct LastEnd {
    pub end: PlaneEnd,
    pub count: u32,
    pub pos: V3,
}

impl Default for LastEnd {
    fn default() -> Self {
        LastEnd {
            end: PlaneEnd::None,
            count: 0,
            pos: V3::ZERO,
        }
    }
}

pub struct PlaneEnv {
    spec: EnvSpec,
    cfg: PlaneEnvConfig,
    route: Arc<Route>,
    crafts: Vec<Craft>,
    /// Her uçağın son biten denemesi (yeni deneme başlasa da kalır; görünüm için)
    last_ends: Vec<LastEnd>,
    alive: Vec<bool>,
    episode_steps: u32,
    steps: u64,
    fields: FieldTable,
    f: FieldIdx,
}

impl PlaneEnv {
    pub fn new(route: Arc<Route>, cfg: PlaneEnvConfig, n: usize) -> Self {
        assert!(
            (cfg.landing.is_some() && cfg.circuit.is_none()) || !route.waypoints.is_empty(),
            "rota görevinde ve meydan turunda en az bir rota noktası olmalı"
        );
        assert!(
            cfg.circuit.is_none() || cfg.landing.is_some(),
            "meydan turunda iniş ayarı da verilmeli"
        );
        let mut fields = FieldTable::new(n);
        let f = FieldIdx {
            airspeed: fields.define("airspeed", 1),
            angle_of_attack: fields.define("angle_of_attack", 1),
            sideslip: fields.define("sideslip", 1),
            altitude: fields.define("altitude", 1),
            vertical_speed: fields.define("vertical_speed", 1),
            pitch: fields.define("pitch", 1),
            roll: fields.define("roll", 1),
            throttle: fields.define("throttle", 1),
            on_ground: fields.define("on_ground", 1),
            on_runway: fields.define("on_runway", 1),
            stalled: fields.define("stalled", 1),
            tail_strike: fields.define("tail_strike", 1),
            crashed: fields.define("crashed", 1),
            waypoint_rel_pos: fields.define("waypoint_rel_pos", 3),
            waypoint_distance: fields.define("waypoint_distance", 1),
            waypoint_progress: fields.define("waypoint_progress", 1),
            waypoint_reached: fields.define("waypoint_reached", 1),
            waypoints_reached: fields.define("waypoints_reached", 1),
            angular_rate_sq: fields.define("angular_rate_sq", 1),
            time_alive: fields.define("time_alive", 1),
            dt: fields.define("dt", 1),
            ground_speed: fields.define("ground_speed", 1),
            wind_speed: fields.define("wind_speed", 1),
            centerline: fields.define("centerline", 1),
            heading_error: fields.define("heading_error", 1),
            aim_distance: fields.define("aim_distance", 1),
            glide_error: fields.define("glide_error", 1),
            touchdown: fields.define("touchdown", 1),
            touchdown_sink: fields.define("touchdown_sink", 1),
            landed: fields.define("landed", 1),
            off_runway: fields.define("off_runway", 1),
            finished: fields.define("finished", 1),
            on_final: fields.define("on_final", 1),
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let crafts = (0..n).map(|_| Craft::new(&cfg, &route, 0)).collect();
        let obs_dim = cfg.obs_dim();
        let mut env = PlaneEnv {
            spec: EnvSpec {
                name: format!("plane/{}", route.name),
                obs_dim,
                act_dim: 4,
                discrete_actions: 0,
                dt: cfg.dt,
            },
            cfg,
            route,
            crafts,
            last_ends: vec![LastEnd::default(); n],
            alive: vec![true; n],
            episode_steps,
            steps: 0,
            fields,
            f,
        };
        for i in 0..n {
            env.write_fields(i);
        }
        env
    }

    pub fn route(&self) -> &Route {
        &self.route
    }

    pub fn config(&self) -> &PlaneEnvConfig {
        &self.cfg
    }

    pub fn plane(&self, i: usize) -> PlaneState {
        self.crafts[i].st
    }

    pub fn waypoints_reached(&self, i: usize) -> u32 {
        self.crafts[i].reached
    }

    pub fn next_waypoint(&self, i: usize) -> usize {
        self.crafts[i].next
    }

    /// Sıradaki hedef: rota görevinde rota noktası, iniş görevinde pistteki nişan noktası
    pub fn target(&self, i: usize) -> V3 {
        targets(&self.cfg, &self.route, self.crafts[i].next, self.crafts[i].on_final)[0]
    }

    /// Uçak inişte mi (iniş görevinde hep; meydan turunda son rota noktasından sonra)
    pub fn on_final(&self, i: usize) -> bool {
        self.crafts[i].on_final
    }

    /// Uçuşun başladığı yer (meydan turunda: 0 pist başı, k ise k. rota noktası)
    pub fn start_leg(&self, i: usize) -> usize {
        self.crafts[i].start
    }

    /// Meydan turunda bundan sonra başlayan uçuşların başlangıç payları (ders planı ilerledikçe
    /// değişir; süren uçuşlar etkilenmez)
    pub fn set_starts(&mut self, starts: Vec<f32>) {
        if let Some(c) = &mut self.cfg.circuit {
            c.starts = starts;
        }
    }

    /// İniş görevinin nişan noktası
    pub fn aim_point(&self) -> Option<V3> {
        self.cfg.landing.as_ref().map(|l| aim_point(&self.route, l, self.cfg.plane.rest_height))
    }

    /// Bölüm kazayla ya da başarısızlıkla bittiyse `true` (kayboldu ve pistten çıktı dahil)
    pub fn crashed(&self, i: usize) -> bool {
        self.crafts[i].end.is_failure()
    }

    /// Bölüm kazayla bittiyse nedeni: `nose`, `wing_tip`, `hard_landing`, `lost` (kayboldu) ya da
    /// `off_runway` (pistin dışına değdi)
    pub fn crash_reason(&self, i: usize) -> Option<&'static str> {
        let e = self.crafts[i].end;
        e.is_failure().then_some(e.id())
    }

    /// Bitiş nedeni (sürüyorsa `PlaneEnd::None`)
    pub fn end_reason(&self, i: usize) -> PlaneEnd {
        self.crafts[i].end
    }

    /// İlk kez yerden kesildiği an (s)
    pub fn liftoff_time(&self, i: usize) -> Option<f32> {
        let t = self.crafts[i].liftoff_s;
        (t >= 0.0).then_some(t)
    }

    /// Havadan sonra ilk teker koyma: (an, alçalma hızı m/s, yer)
    pub fn touchdown(&self, i: usize) -> Option<(f32, f32, V3)> {
        let c = &self.crafts[i];
        (c.touchdown_s >= 0.0).then_some((c.touchdown_s, c.touchdown_sink, c.touchdown_pos))
    }

    pub fn wheels_on_ground(&self, i: usize) -> u8 {
        self.crafts[i].wheels
    }

    /// Bu adımdaki rüzgâr (dünya ekseni, m/s)
    pub fn wind(&self, i: usize) -> V3 {
        self.crafts[i].wind
    }

    pub fn steps_alive(&self, i: usize) -> u32 {
        self.crafts[i].t
    }

    /// Son eylem: irtifa dümeni, kanatçık, istikamet dümeni, gaz (−1…1)
    pub fn last_action(&self, i: usize) -> [f32; 4] {
        self.crafts[i].action
    }

    /// `i`. uçağın en son biten denemesi (eğitimde bölüm bitince uçak hemen yeniden başlar; bitişin
    /// nedeni ve yeri burada kalır)
    pub fn last_end(&self, i: usize) -> LastEnd {
        self.last_ends[i]
    }

    fn note_ends(&mut self) {
        for (c, e) in self.crafts.iter().zip(self.last_ends.iter_mut()) {
            if c.ended_now {
                e.end = c.end;
                e.count += 1;
                e.pos = c.st.pos;
            }
        }
    }

    /// Bölüm sürüyor mu
    pub fn is_alive(&self, i: usize) -> bool {
        self.crafts[i].alive
    }

    pub fn time_s(&self, i: usize) -> f32 {
        self.crafts[i].t as f32 * self.cfg.dt
    }

    fn write_fields(&mut self, i: usize) {
        let c = &self.crafts[i];
        let s = &c.st;
        let p = &self.cfg.plane;
        let wp = targets(&self.cfg, &self.route, c.next, c.on_final)[0];
        let rel = wp.sub(s.pos);
        let on_ground = c.wheels > 0;
        let alt = s.pos.z - p.rest_height;
        let air = s.vel.sub(c.wind);
        let (aoa, slip) = air_angles(s.rot.inverse_rotate(air));
        let (along, across) = self.route.runway_coords(s.pos.x, s.pos.y);
        let (aim_dist, glide_err) = match &self.cfg.landing {
            Some(l) => {
                let d = l.aim_m - along;
                (d, alt - d.max(0.0) * math::tan(l.glide))
            }
            None => (0.0, 0.0),
        };
        let ended = |e: PlaneEnd| if c.ended_now && c.end == e { 1.0 } else { 0.0 };
        let vals = [
            (self.f.airspeed, air.length()),
            (self.f.angle_of_attack, aoa),
            (self.f.sideslip, slip),
            (self.f.altitude, alt),
            (self.f.vertical_speed, s.vel.z),
            (self.f.pitch, s.rot.pitch()),
            (self.f.roll, s.rot.roll()),
            (self.f.throttle, s.engine),
            (self.f.on_ground, if on_ground { 1.0 } else { 0.0 }),
            (
                self.f.on_runway,
                if on_ground && self.route.on_runway(s.pos.x, s.pos.y) { 1.0 } else { 0.0 },
            ),
            (self.f.stalled, if c.stalled { 1.0 } else { 0.0 }),
            (self.f.tail_strike, if c.tail_strike { 1.0 } else { 0.0 }),
            (self.f.crashed, if c.ended_now && c.end.is_failure() { 1.0 } else { 0.0 }),
            (self.f.waypoint_distance, rel.length()),
            (self.f.waypoint_progress, c.progress),
            (self.f.waypoint_reached, if c.reached_now { 1.0 } else { 0.0 }),
            (self.f.waypoints_reached, c.reached as f32),
            (self.f.angular_rate_sq, if c.alive || c.ended_now { s.omega.dot(s.omega) } else { 0.0 }),
            (self.f.time_alive, c.t as f32 * self.cfg.dt),
            (self.f.ground_speed, math::sqrt(s.vel.x * s.vel.x + s.vel.y * s.vel.y)),
            (self.f.wind_speed, c.wind.length()),
            (self.f.centerline, across),
            (self.f.heading_error, math::wrap_angle(s.rot.yaw() - self.route.runway_heading)),
            (self.f.aim_distance, aim_dist),
            (self.f.glide_error, glide_err),
            (self.f.touchdown, if c.touchdown_now { 1.0 } else { 0.0 }),
            (self.f.touchdown_sink, c.touchdown_sink),
            (self.f.landed, ended(PlaneEnd::Landed)),
            (self.f.off_runway, ended(PlaneEnd::OffRunway)),
            (self.f.finished, ended(PlaneEnd::Finished)),
            (self.f.on_final, if c.on_final { 1.0 } else { 0.0 }),
        ];
        for (f, v) in vals {
            self.fields.get_mut(f)[i] = v;
        }
        let r = self.fields.get_mut(self.f.waypoint_rel_pos);
        r[i * 3] = rel.x;
        r[i * 3 + 1] = rel.y;
        r[i * 3 + 2] = rel.z;
        self.alive[i] = c.alive;
    }
}

impl BatchEnv for PlaneEnv {
    fn spec(&self) -> &EnvSpec {
        &self.spec
    }

    fn num_agents(&self) -> usize {
        self.crafts.len()
    }

    fn reset(&mut self, seeds: &[u64]) {
        for i in 0..self.crafts.len() {
            self.crafts[i] = Craft::new(&self.cfg, &self.route, seeds[i]);
            self.write_fields(i);
        }
        self.steps = 0;
    }

    fn reset_agents(&mut self, mask: &[bool], seeds: &[u64]) {
        for i in 0..self.crafts.len() {
            if mask[i] {
                self.crafts[i] = Craft::new(&self.cfg, &self.route, seeds[i]);
                self.write_fields(i);
            }
        }
    }

    fn step(&mut self, actions: &[f32]) {
        let cfg = &self.cfg;
        let route = &*self.route;
        let es = self.episode_steps;
        self.crafts
            .par_iter_mut()
            .zip(actions.par_chunks(4))
            .with_min_len(16)
            .for_each(|(c, a)| c.step(cfg, route, a, es));
        for i in 0..self.crafts.len() {
            self.write_fields(i);
        }
        self.note_ends();
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        let d = self.spec.obs_dim;
        for (i, c) in self.crafts.iter().enumerate() {
            c.observe(&self.cfg, &self.route, &mut out[i * d..(i + 1) * d]);
        }
    }

    /// Kaza, kaybolma, pistten çıkma, rotayı bitirme ve pistte durma bölümü sonlandırır (gelecek
    /// yok); süre dolması kesmedir (gelecek tahminle sürer).
    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for (i, c) in self.crafts.iter().enumerate() {
            let timeout = c.end == PlaneEnd::Timeout;
            terminated[i] = c.ended_now && !timeout;
            truncated[i] = c.ended_now && timeout;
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
            let c = &self.crafts[id as usize];
            out.ids.push(id);
            out.x.push(c.st.pos.x);
            out.y.push(c.st.pos.y);
            out.heading.push(c.st.rot.yaw());
            out.alive.push(c.alive);
        }
    }

    fn end_agents(&mut self, mask: &[bool]) {
        for (i, c) in self.crafts.iter_mut().enumerate() {
            if mask[i] && c.alive {
                c.alive = false;
                c.ended_now = true;
                c.end = PlaneEnd::Timeout;
                self.alive[i] = false;
                let e = &mut self.last_ends[i];
                e.end = PlaneEnd::Timeout;
                e.count += 1;
                e.pos = c.st.pos;
            }
        }
    }

    fn state_hash(&self) -> u64 {
        let mut h = StateHasher::new();
        h.write_u64(self.steps);
        for c in &self.crafts {
            let s = &c.st;
            for v in [s.pos, s.vel, s.omega] {
                h.write_f32(v.x);
                h.write_f32(v.y);
                h.write_f32(v.z);
            }
            for q in [s.rot.w, s.rot.x, s.rot.y, s.rot.z, s.engine] {
                h.write_f32(q);
            }
            h.write_u32(c.reached);
        }
        h.finish()
    }
}

/// Kalkış ve uçuş için basit bir otopilot: testlerde ve ölçüm aracında taban çizgisi olarak.
/// Pistte tam gazla hızlanır, 25 m/s'de burnu kaldırır; havada sıradaki rota noktasına döner.
pub fn autopilot_action(s: &PlaneState, target: V3, out: &mut [f32]) {
    let speed = s.vel.length();
    let pitch = s.rot.pitch();
    let roll = s.rot.roll();
    let airborne = s.pos.z > 3.0;
    // Hedefe yatay yön farkı (sola pozitif) ve tırmanma açısı
    let d = target.sub(s.pos);
    let yaw = s.rot.yaw();
    let want_yaw = math::atan2(d.y, d.x);
    let dyaw = math::wrap_angle(want_yaw - yaw);
    let horiz = math::sqrt(d.x * d.x + d.y * d.y).max(1.0);
    let climb = math::atan2(d.z, horiz).clamp(-0.15, 0.15);
    let pitch_target = if airborne {
        0.04 + climb
    } else if speed > 25.0 {
        0.12
    } else {
        0.0
    };
    // Sola dönmek için sola yatış (negatif yatış), en çok 35°
    let roll_target = if airborne { (-1.5 * dyaw).clamp(-0.6, 0.6) } else { 0.0 };
    out[0] = (6.0 * (pitch_target - pitch) + 1.0 * s.omega.y + 0.8 * roll.abs()).clamp(-1.0, 1.0);
    out[1] = (2.5 * (roll_target - roll) - 0.5 * s.omega.x).clamp(-1.0, 1.0);
    out[2] = if airborne {
        (1.0 * s.omega.z + 2.0 * s.sideslip()).clamp(-1.0, 1.0)
    } else {
        (-2.0 * dyaw + 0.5 * s.omega.z).clamp(-1.0, 1.0)
    };
    out[3] = 1.0;
}

/// İniş için basit bir otopilot (testlerde ve ölçüm aracında taban çizgisi): süzülüş yolunu ve pist
/// eksenini izler, hızı gazla tutar; 6 m'nin altında burnu kaldırıp gazı keser (yuvarlama), yerde
/// burun tekerleğiyle eksende kalır ve frenler. `wind` uçağın bu adımdaki rüzgârı.
pub fn landing_autopilot(s: &PlaneState, route: &Route, l: &LandingConfig, rest: f32, on_ground: bool, wind: V3, out: &mut [f32]) {
    let alt = s.pos.z - rest;
    let (along, across) = route.runway_coords(s.pos.x, s.pos.y);
    let glide_alt = (l.aim_m - along).max(0.0) * math::tan(l.glide);
    let yaw = s.rot.yaw();
    let pitch = s.rot.pitch();
    let roll = s.rot.roll();
    let air = s.rot.inverse_rotate(s.vel.sub(wind));
    let airspeed = air.length();
    // Eksenden sola sapınca sağa dön (sapma açısı küçülür); yan rüzgâra karşı burnu rüzgâra çevir
    let d = route.runway_dir();
    let cross_wind = -wind.x * d.y + wind.y * d.x;
    let crab = math::atan2(-cross_wind, airspeed.max(20.0));
    let track = route.runway_heading + (-0.006 * across).clamp(-0.35, 0.35);
    if on_ground {
        // Yerde tekerlekler yere göre gider: rüzgâr düzeltmesi yok
        let dyaw = math::wrap_angle(track - yaw);
        out[0] = -0.2;
        out[1] = (-2.5 * roll - 0.5 * s.omega.x).clamp(-1.0, 1.0);
        out[2] = (-2.0 * dyaw + 0.5 * s.omega.z).clamp(-1.0, 1.0);
        out[3] = -1.0;
        return;
    }
    let dyaw = math::wrap_angle(track + crab - yaw);
    let flare = alt < 6.0;
    let pitch_target = if flare {
        0.13 - 0.01 * alt
    } else {
        0.06 + (0.015 * (glide_alt - alt)).clamp(-0.08, 0.1)
    };
    let roll_target = if flare { 0.0 } else { (-1.5 * dyaw).clamp(-0.4, 0.4) };
    let (_, slip) = air_angles(air);
    out[0] = (6.0 * (pitch_target - pitch) + 1.0 * s.omega.y + 0.8 * roll.abs()).clamp(-1.0, 1.0);
    out[1] = (2.5 * (roll_target - roll) - 0.5 * s.omega.x).clamp(-1.0, 1.0);
    out[2] = (1.0 * s.omega.z + 2.0 * slip).clamp(-1.0, 1.0);
    out[3] = if flare {
        -1.0
    } else {
        (-0.7 + 0.15 * (33.0 - airspeed) + 0.03 * (glide_alt - alt)).clamp(-1.0, 1.0)
    };
}

#[cfg(test)]
mod tests {
    use super::*;

    fn route() -> Arc<Route> {
        let def = RouteDef {
            format: ROUTE_FORMAT.into(),
            name: "test".into(),
            waypoint_radius_m: 50.0,
            runway: RunwayDef {
                pos: [0.0, 0.0],
                heading_deg: 0.0,
                length_m: 800.0,
                width_m: 30.0,
            },
            waypoints: vec![[900.0, 0.0, 60.0], [1600.0, 600.0, 120.0], [900.0, 1200.0, 120.0]],
        };
        Arc::new(Route::from_def(&def).unwrap())
    }

    #[test]
    fn idle_plane_waits_on_the_runway() {
        let mut env = PlaneEnv::new(route(), PlaneEnvConfig::default(), 2);
        for _ in 0..250 {
            env.step(&[0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, -1.0]);
        }
        assert!(env.alive()[0]);
        let f = env.fields();
        assert_eq!(f.get(f.index("on_ground").unwrap())[0], 1.0);
        assert_eq!(f.get(f.index("on_runway").unwrap())[0], 1.0);
        assert!(f.get(f.index("altitude").unwrap())[0].abs() < 0.05);
        assert_eq!(env.waypoints_reached(0), 0);
    }

    #[test]
    fn autopilot_takes_off_and_reaches_three_waypoints() {
        let r = route();
        let mut env = PlaneEnv::new(r.clone(), PlaneEnvConfig::default(), 1);
        let mut a = [0.0; 4];
        while env.alive()[0] && env.waypoints_reached(0) < 3 {
            let s = env.plane(0);
            autopilot_action(&s, r.waypoints[env.next_waypoint(0)], &mut a);
            env.step(&a);
        }
        assert!(!env.crashed(0), "kaza: {:?}", env.plane(0));
        assert_eq!(env.waypoints_reached(0), 3, "durum {:?}", env.plane(0));
        let lo = env.liftoff_time(0).unwrap();
        assert!(lo > 5.0 && lo < 25.0, "kalkış {lo} sn");
    }

    #[test]
    fn nose_dive_crashes_and_terminates() {
        let mut env = PlaneEnv::new(route(), PlaneEnvConfig::default(), 1);
        let mut a = [0.0; 4];
        let r = route();
        // Önce kalk, sonra burnu yere göm
        while env.plane(0).pos.z < 40.0 && env.alive()[0] {
            autopilot_action(&env.plane(0), r.waypoints[0], &mut a);
            env.step(&a);
        }
        let mut term = [false];
        let mut trunc = [false];
        while env.alive()[0] {
            env.step(&[-1.0, 0.0, 0.0, 1.0]);
        }
        env.terminations(&mut term, &mut trunc);
        assert!(env.crashed(0));
        assert!(term[0] && !trunc[0]);
        let f = env.fields();
        assert_eq!(f.get(f.index("crashed").unwrap())[0], 1.0);
    }

    #[test]
    fn airborne_starts_follow_the_ratio_and_fly() {
        let cfg = PlaneEnvConfig {
            airborne_start: 0.5,
            ..PlaneEnvConfig::default()
        };
        let mut env = PlaneEnv::new(route(), cfg, 200);
        let seeds: Vec<u64> = (1..=200).collect();
        env.reset(&seeds);
        let airborne = (0..200).filter(|&i| env.plane(i).pos.z > 10.0).count();
        assert!((70..130).contains(&airborne), "havada başlayan {airborne}");
        // Havada başlayan uçak kumandasız birkaç saniye düşmeden süzülmeli
        let i = (0..200).find(|&i| env.plane(i).pos.z > 10.0).unwrap();
        let mut acts = vec![0.0f32; 200 * 4];
        for a in acts.chunks_mut(4) {
            a[3] = 1.0;
        }
        for _ in 0..75 {
            env.step(&acts);
        }
        assert!(env.alive()[i] && env.plane(i).pos.z > 20.0, "durum {:?}", env.plane(i));
    }

    #[test]
    fn same_actions_same_hash_regardless_of_threads() {
        let run = |threads: usize| {
            let pool = rayon::ThreadPoolBuilder::new().num_threads(threads).build().unwrap();
            pool.install(|| {
                let mut env = PlaneEnv::new(route(), PlaneEnvConfig::default(), 40);
                let mut acts = vec![0.0f32; 40 * 4];
                for k in 0..600 {
                    for (i, a) in acts.chunks_mut(4).enumerate() {
                        let t = k as f32 * 0.04 + i as f32;
                        a[0] = 0.5 * math::sin(t);
                        a[1] = 0.3 * math::cos(0.7 * t);
                        a[2] = 0.2 * math::sin(1.3 * t);
                        a[3] = 1.0;
                    }
                    env.step(&acts);
                }
                env.state_hash()
            })
        };
        assert_eq!(run(1), run(4));
    }

    fn landing_env(cfg: LandingConfig, wind: Wind, n: usize) -> PlaneEnv {
        let c = PlaneEnvConfig {
            episode_s: 70.0,
            landing: Some(cfg),
            wind,
            ..PlaneEnvConfig::default()
        };
        PlaneEnv::new(route(), c, n)
    }

    fn fly_landing(env: &mut PlaneEnv) {
        let r = route();
        let l = env.config().landing.clone().unwrap();
        let rest = env.config().plane.rest_height;
        let mut a = [0.0; 4];
        while env.alive()[0] {
            let s = env.plane(0);
            landing_autopilot(&s, &r, &l, rest, env.wheels_on_ground(0) > 0, env.wind(0), &mut a);
            env.step(&a);
        }
    }

    #[test]
    fn landing_starts_on_the_glide_path() {
        let env = landing_env(LandingConfig::default(), Wind::default(), 1);
        let f = env.fields();
        let alt = f.get(f.index("altitude").unwrap())[0];
        assert!((alt - 1000.0 * 3.0f32.to_radians().tan()).abs() < 0.5, "irtifa {alt}");
        assert!(f.get(f.index("glide_error").unwrap())[0].abs() < 0.5);
        assert!((f.get(f.index("aim_distance").unwrap())[0] - 1000.0).abs() < 0.5);
        assert_eq!(f.get(f.index("on_ground").unwrap())[0], 0.0);
    }

    #[test]
    fn landing_autopilot_lands_and_stops_on_the_runway() {
        let mut env = landing_env(LandingConfig::default(), Wind::default(), 1);
        fly_landing(&mut env);
        assert_eq!(env.end_reason(0), PlaneEnd::Landed, "durum {:?}", env.plane(0));
        let (t, sink, p) = env.touchdown(0).unwrap();
        let (along, across) = env.route().runway_coords(p.x, p.y);
        assert!(sink < 2.5, "alçalma {sink} m/s");
        assert!(along > 100.0 && along < 550.0, "teker koyma {along} m");
        assert!(across.abs() < 3.0, "eksenden {across} m");
        assert!(t > 20.0 && t < 45.0, "teker koyma anı {t} sn");
        let mut term = [false];
        let mut trunc = [false];
        env.terminations(&mut term, &mut trunc);
        assert!(term[0] && !trunc[0]);
    }

    #[test]
    fn landing_with_offset_and_crosswind_still_lands() {
        let cfg = LandingConfig {
            offset: [40.0, 10.0, 0.1],
            ..LandingConfig::default()
        };
        let wind = Wind {
            mean: [0.0, -4.0],
            gust: 1.0,
            period_s: 4.0,
        };
        let mut env = landing_env(cfg, wind, 1);
        fly_landing(&mut env);
        assert_eq!(env.end_reason(0), PlaneEnd::Landed, "durum {:?}", env.plane(0));
        assert!(env.wind(0).length() > 1.0);
    }

    #[test]
    fn touching_down_beside_the_runway_ends_the_episode() {
        // Pistin 60 m solundan, eksene dönmeden in
        let cfg = LandingConfig {
            offset: [60.0, 0.0, 0.0],
            ..LandingConfig::default()
        };
        let mut env = landing_env(cfg, Wind::default(), 1);
        let r = route();
        let l = env.config().landing.clone().unwrap();
        let rest = env.config().plane.rest_height;
        let mut a = [0.0; 4];
        while env.alive()[0] {
            let s = env.plane(0);
            // Otopilotun dikey kumandası, yanal kumanda yok: pistin yanına iner
            landing_autopilot(&s, &r, &l, rest, env.wheels_on_ground(0) > 0, V3::ZERO, &mut a);
            a[1] = (-2.5 * s.rot.roll() - 0.5 * s.omega.x).clamp(-1.0, 1.0);
            a[2] = 0.0;
            env.step(&a);
        }
        assert_eq!(env.end_reason(0), PlaneEnd::OffRunway);
        assert!(env.crashed(0));
        assert_eq!(env.crash_reason(0), Some("off_runway"));
        let f = env.fields();
        assert_eq!(f.get(f.index("off_runway").unwrap())[0], 1.0);
        assert_eq!(f.get(f.index("crashed").unwrap())[0], 1.0);
    }

    #[test]
    fn route_finishes_after_the_requested_waypoints() {
        let r = route();
        let cfg = PlaneEnvConfig {
            finish_waypoints: 2,
            ..PlaneEnvConfig::default()
        };
        let mut env = PlaneEnv::new(r.clone(), cfg, 1);
        let mut a = [0.0; 4];
        while env.alive()[0] {
            autopilot_action(&env.plane(0), r.waypoints[env.next_waypoint(0)], &mut a);
            env.step(&a);
        }
        assert_eq!(env.end_reason(0), PlaneEnd::Finished);
        assert_eq!(env.waypoints_reached(0), 2);
        assert!(!env.crashed(0));
        let mut term = [false];
        let mut trunc = [false];
        env.terminations(&mut term, &mut trunc);
        assert!(term[0] && !trunc[0]);
        let f = env.fields();
        assert_eq!(f.get(f.index("finished").unwrap())[0], 1.0);
    }

    #[test]
    fn calm_config_matches_the_old_environment_bit_for_bit() {
        // Rüzgâr, fren ve iniş eklenince rota görevi değişmemeli (özet `6a6e86b4e14d6cf9` bunu
        // ölçüm aracında da denetler): sakin rüzgârda aynı eylemler aynı durumu verir.
        let a = PlaneEnvConfig::default();
        let b = PlaneEnvConfig {
            wind: Wind {
                mean: [0.0, 0.0],
                gust: 0.0,
                period_s: 9.0,
            },
            ..PlaneEnvConfig::default()
        };
        let mut e1 = PlaneEnv::new(route(), a, 4);
        let mut e2 = PlaneEnv::new(route(), b, 4);
        let mut acts = vec![0.0f32; 16];
        for k in 0..800 {
            for (i, x) in acts.chunks_mut(4).enumerate() {
                let t = k as f32 * 0.04 + i as f32;
                x[0] = 0.4 * math::sin(t);
                x[1] = 0.2 * math::cos(0.5 * t);
                x[2] = 0.1 * math::sin(t);
                x[3] = 1.0;
            }
            e1.step(&acts);
            e2.step(&acts);
        }
        assert_eq!(e1.state_hash(), e2.state_hash());
    }

    /// 800 × 45 m pistin çevresinde meydan turu: kalkış, karşı yön, son yaklaşma kapısı
    fn circuit_route() -> Arc<Route> {
        let def = RouteDef {
            format: ROUTE_FORMAT.into(),
            name: "tur".into(),
            waypoint_radius_m: 50.0,
            runway: RunwayDef {
                pos: [0.0, 0.0],
                heading_deg: 0.0,
                length_m: 800.0,
                width_m: 45.0,
            },
            waypoints: vec![
                [900.0, 0.0, 55.0],
                [1200.0, 300.0, 80.0],
                [900.0, 600.0, 95.0],
                [-950.0, 600.0, 95.0],
                [-1250.0, 300.0, 80.0],
                [-950.0, 0.0, 62.9],
            ],
        };
        Arc::new(Route::from_def(&def).unwrap())
    }

    fn circuit_cfg(starts: Vec<f32>) -> PlaneEnvConfig {
        PlaneEnvConfig {
            episode_s: 250.0,
            landing: Some(LandingConfig {
                start_dist: 1200.0,
                ..LandingConfig::default()
            }),
            circuit: Some(CircuitConfig {
                starts,
                ..CircuitConfig::default()
            }),
            ..PlaneEnvConfig::default()
        }
    }

    #[test]
    fn autopilot_flies_the_whole_circuit() {
        let r = circuit_route();
        let mut env = PlaneEnv::new(r.clone(), circuit_cfg(Vec::new()), 1);
        assert_eq!(env.spec().obs_dim, PLANE_OBS_CIRCUIT);
        assert_eq!((env.start_leg(0), env.on_final(0)), (0, false));
        assert!(env.wheels_on_ground(0) > 0, "tur pistte başlar");
        let l = env.config().landing.clone().unwrap();
        let rest = env.config().plane.rest_height;
        let mut a = [0.0; 4];
        let mut final_at = None;
        while env.alive()[0] {
            let s = env.plane(0);
            if env.on_final(0) {
                final_at.get_or_insert(env.waypoints_reached(0));
                landing_autopilot(&s, &r, &l, rest, env.wheels_on_ground(0) > 0, V3::ZERO, &mut a);
            } else {
                autopilot_action(&s, r.waypoints[env.next_waypoint(0)], &mut a);
                if s.pos.z > 15.0 {
                    // Tam gazda dönüş yarıçapı 500 m'yi geçer; tur için hız 38 m/s'de tutulur
                    a[3] = (0.4 * (38.0 - s.vel.length()) + 0.1).clamp(-1.0, 1.0);
                }
            }
            env.step(&a);
        }
        assert_eq!(final_at, Some(6), "iniş altı noktadan sonra başlar");
        assert_eq!(env.end_reason(0), PlaneEnd::Landed, "durum {:?}", env.plane(0));
        assert!(env.touchdown(0).unwrap().1 < 3.0);
    }

    #[test]
    fn landing_gauges_stay_off_until_the_final_leg() {
        let r = circuit_route();
        // Pist başından, 4. noktadan ve son yaklaşmadan başlayan uçuşlar
        let mut env = PlaneEnv::new(r, circuit_cfg(vec![1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0]), 60);
        env.reset(&(1..=60).collect::<Vec<u64>>());
        env.step(&[0.0; 240]);
        let mut o = vec![0.0; 60 * PLANE_OBS_CIRCUIT];
        env.observations(&mut o);
        let mut seen = [0; 2];
        for (i, o) in o.chunks(PLANE_OBS_CIRCUIT).enumerate() {
            let on = env.on_final(i);
            seen[on as usize] += 1;
            assert_eq!(o[25], if on { 1.0 } else { 0.0 });
            assert_eq!(o[22..25].iter().any(|&x| x != 0.0), on, "uçuş {i}: {:?}", &o[22..25]);
        }
        assert!(seen[0] > 10 && seen[1] > 10, "{seen:?}");
    }

    #[test]
    fn circuit_flights_start_where_the_lesson_says() {
        let r = circuit_route();
        // Yalnızca 4. noktadan (rüzgâr altı bacağının sonu) ve son yaklaşmadan
        let mut env = PlaneEnv::new(r.clone(), circuit_cfg(vec![0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0]), 200);
        let seeds: Vec<u64> = (1..=200).collect();
        env.reset(&seeds);
        let legs: Vec<usize> = (0..200).map(|i| env.start_leg(i)).collect();
        assert!(legs.iter().all(|&l| l == 4 || l == 6));
        let last = legs.iter().filter(|&&l| l == 6).count();
        assert!((70..130).contains(&last), "son yaklaşmadan başlayan {last}");
        let i = legs.iter().position(|&l| l == 4).unwrap();
        assert!((env.plane(i).pos.sub(r.waypoints[3])).length() < 1.0);
        assert_eq!((env.next_waypoint(i), env.on_final(i)), (4, false));
        let k = legs.iter().position(|&l| l == 6).unwrap();
        assert!(env.on_final(k) && env.wheels_on_ground(k) == 0);
        assert!((env.target(k).x - 250.0).abs() < 1.0, "hedef nişan noktası");
        // Ders değişince yeni uçuşlar pistten başlar
        env.set_starts(vec![1.0]);
        env.reset(&seeds);
        assert!((0..200).all(|i| env.start_leg(i) == 0 && env.wheels_on_ground(i) > 0));
    }

    #[test]
    fn last_end_survives_the_reset() {
        let mut env = PlaneEnv::new(route(), PlaneEnvConfig::default(), 1);
        let r = route();
        let mut a = [0.0; 4];
        while env.plane(0).pos.z < 40.0 && env.alive()[0] {
            autopilot_action(&env.plane(0), r.waypoints[0], &mut a);
            env.step(&a);
        }
        while env.alive()[0] {
            env.step(&[-1.0, 0.0, 0.0, 1.0]);
        }
        let e = env.last_end(0);
        assert_eq!(e.count, 1);
        assert!(e.end.is_failure() && e.end.code() >= 1 && e.end.code() <= 3);
        let crash_pos = e.pos;
        env.reset_agents(&[true], &[5]);
        assert!(env.alive()[0]);
        let e2 = env.last_end(0);
        assert_eq!((e2.count, e2.end), (1, e.end));
        assert_eq!(e2.pos.x, crash_pos.x);
    }
}
