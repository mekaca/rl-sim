//! İniş ortamı: N roket aynı iniş alanına, birbirini görmeden iner.
//!
//! Her deneme roket iniş alanının üstünde bir yerde, alçalırken başlar (yükseklik, düşüş hızı,
//! yatay uzaklık ve hız, eğim tohumdan çekilir). Roket yere ayaklarının üstünde, yumuşakça ve dik
//! inip bir saniye kıpırdamadan durursa iniş başarılıdır; ayak kırılırsa, gövdenin altı yere
//! değerse ya da roket devrilirse kaza; iniş alanından fazla uzaklaşırsa kayıp. Yakıt bitince motor
//! durur. Ay'ın havası yok; Mars'ın havası ince (sürükleme çok küçük).
//!
//! Gözlem (19): iniş alanına göre konum (yatay ve ayakların yerden yüksekliği, 50 m'ye bölünmüş),
//! hız (10 m/s'ye bölünmüş; hız sensörü yoksa sıfır), gövdenin "yukarı" ve "yan" eksenlerinin
//! dünyadaki yönü, açısal hız, kalan yakıt, yere değen ayaklar, motorun itkisi, yerçekimi
//! (yerçekimi sensörü yoksa sıfır).
//! Eylem (3, [-1, 1]): gaz ve iki yanal komut (denetim kipine göre yalpa açısı ya da eğim).

use nnsim_core::{math, BatchEnv, EnvSpec, FieldTable, RenderFrame, Rng, StateHasher};
use nnsim_physics::rocket::{
    step_rocket, Quat, RocketControl, RocketCrash, RocketParams, RocketState, V3, MARS_G, MOON_G,
};

pub const ROCKET_OBS: usize = 19;
pub const ROCKET_ACT: usize = 3;

/// Gezegen: yerçekimi ve atmosfer
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Planet {
    pub gravity: f32,
    pub air_density: f32,
}

pub const MOON: Planet = Planet {
    gravity: MOON_G,
    air_density: 0.0,
};
pub const MARS: Planet = Planet {
    gravity: MARS_G,
    air_density: 0.02,
};

impl Planet {
    pub fn id(&self) -> &'static str {
        if self.gravity > 2.5 {
            "mars"
        } else {
            "ay"
        }
    }
}

#[derive(Clone, Debug)]
pub struct RocketEnvConfig {
    /// Denetim adımı (s) ve adım başına fizik alt adımı
    pub dt: f32,
    pub substeps: u32,
    pub episode_s: f32,
    pub rocket: RocketParams,
    pub control: RocketControl,
    /// Her denemede biri seçilir (tohumla)
    pub planets: Vec<Planet>,
    /// Başlangıç: yükseklik ve dikey hız aralıkları (m, m/s; aşağı negatif), iniş alanından en çok
    /// yatay uzaklık (m), en çok yatay hız (m/s), en çok eğim (rad)
    pub start_alt: [f32; 2],
    pub start_vz: [f32; 2],
    pub start_offset: f32,
    pub start_hspeed: f32,
    pub start_tilt: f32,
    /// Sabit başlangıç (sınav): verilirse aralıklar yerine bu kullanılır
    pub fixed_start: Option<FixedStart>,
    /// Başlangıç yakıtı (kg)
    pub fuel_kg: f32,
    /// İniş alanının yarıçapı (m)
    pub pad_radius: f32,
    /// İniş alanından yatayda bu kadar uzaklaşan ya da başladığı yerin bu kadar üstüne çıkan roket
    /// kayboldu sayılır (m)
    pub max_distance: f32,
    pub max_climb: f32,
    /// İnişin onayı: roket bu kadar süre ayaklarının üstünde kıpırdamadan durmalı (s)
    pub land_hold_s: f32,
    /// Sensörler
    pub velocity_sensor: bool,
    pub gravity_sensor: bool,
}

impl Default for RocketEnvConfig {
    fn default() -> Self {
        let rocket = RocketParams::lander();
        let fuel = rocket.fuel_capacity;
        RocketEnvConfig {
            dt: 0.1,
            substeps: 8,
            episode_s: 60.0,
            rocket,
            control: RocketControl::Attitude,
            planets: vec![MOON],
            start_alt: [90.0, 130.0],
            start_vz: [-10.0, -5.0],
            start_offset: 40.0,
            start_hspeed: 4.0,
            start_tilt: 0.1,
            fixed_start: None,
            fuel_kg: fuel,
            pad_radius: 10.0,
            max_distance: 150.0,
            max_climb: 100.0,
            land_hold_s: 1.0,
            velocity_sensor: true,
            gravity_sensor: false,
        }
    }
}

/// Sabit başlangıç: iniş alanına göre yatay konum ve ayakların yerden yüksekliği (m), hız (m/s),
/// eğim (rad; burnun x ve y yönüne yatması)
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct FixedStart {
    pub pos: [f32; 3],
    pub vel: [f32; 3],
    pub tilt: [f32; 2],
}

/// Bir roketin en son biten denemesi (yeni deneme başlasa da kalır; görünüm için)
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct RocketLastEnd {
    pub end: RocketEnd,
    /// Biten deneme sayısı (artınca yeni bir deneme bitmiştir)
    pub count: u32,
    /// Ağırlık merkezinin son yeri (fizik ekseni)
    pub pos: [f32; 3],
}

/// Denemenin bitiş nedeni
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum RocketEnd {
    #[default]
    None,
    Landed,
    LegBreak,
    Belly,
    TipOver,
    Lost,
    Timeout,
}

impl RocketEnd {
    pub fn id(self) -> &'static str {
        match self {
            RocketEnd::None => "",
            RocketEnd::Landed => "landed",
            RocketEnd::LegBreak => "leg_break",
            RocketEnd::Belly => "belly",
            RocketEnd::TipOver => "tip_over",
            RocketEnd::Lost => "lost",
            RocketEnd::Timeout => "timeout",
        }
    }

    /// Görünüm için sayı: 0 sürüyor, 1 indi, 2 ayak kırıldı, 3 gövde yere vurdu, 4 devrildi, 5 kayboldu,
    /// 6 süre doldu
    pub fn code(self) -> u32 {
        match self {
            RocketEnd::None => 0,
            RocketEnd::Landed => 1,
            RocketEnd::LegBreak => 2,
            RocketEnd::Belly => 3,
            RocketEnd::TipOver => 4,
            RocketEnd::Lost => 5,
            RocketEnd::Timeout => 6,
        }
    }

    pub fn is_crash(self) -> bool {
        matches!(self, RocketEnd::LegBreak | RocketEnd::Belly | RocketEnd::TipOver)
    }

    fn from_crash(c: RocketCrash) -> RocketEnd {
        match c {
            RocketCrash::None => RocketEnd::None,
            RocketCrash::LegBreak => RocketEnd::LegBreak,
            RocketCrash::Belly => RocketEnd::Belly,
            RocketCrash::TipOver => RocketEnd::TipOver,
        }
    }
}

/// Bir denemenin ölçüleri (görünüm ve sınav için)
#[derive(Clone, Copy, Debug, Default)]
pub struct RocketLog {
    /// Yere değme sayısı (havadan yere her inişte bir)
    pub touchdowns: u32,
    /// Yere değerken en büyük dikey hız (m/s)
    pub max_impact: f32,
    /// İlk yere değişin dikey hızı ve iniş alanına uzaklığı
    pub first_impact: f32,
    pub first_touch_dist: f32,
    /// Harcanan yakıt (kg) ve yakıtın bittiği an (s, bitmediyse negatif)
    pub fuel_used: f32,
    pub fuel_out_s: f32,
    /// En yüksek yükseklik (m) ve havada asılı geçen süre (yerden 3 m'den yüksekte, dikey hızı
    /// 0,5 m/s'den yavaş)
    pub max_alt: f32,
    pub hover_s: f32,
}

struct FieldIdx {
    altitude: usize,
    vertical_speed: usize,
    descent_speed: usize,
    horizontal_speed: usize,
    speed: usize,
    pad_distance: usize,
    pad_progress: usize,
    descent: usize,
    tilt: usize,
    angular_rate_sq: usize,
    fuel: usize,
    fuel_burn: usize,
    throttle: usize,
    legs_down: usize,
    airborne: usize,
    touchdown: usize,
    touchdown_speed: usize,
    max_impact: usize,
    landed: usize,
    on_pad: usize,
    crashed: usize,
    lost: usize,
    time_alive: usize,
    dt: usize,
    gravity: usize,
}

pub struct RocketEnv {
    spec: EnvSpec,
    cfg: RocketEnvConfig,
    n: usize,
    st: Vec<RocketState>,
    params: Vec<RocketParams>,
    planet: Vec<Planet>,
    start: Vec<V3>,
    alive: Vec<bool>,
    ended_now: Vec<bool>,
    end: Vec<RocketEnd>,
    t: Vec<u32>,
    legs: Vec<u8>,
    hold: Vec<f32>,
    log: Vec<RocketLog>,
    last_ends: Vec<RocketLastEnd>,
    prev_dist: Vec<f32>,
    episode_steps: u32,
    steps: u64,
    fields: FieldTable,
    f: FieldIdx,
}

impl RocketEnv {
    pub fn new(cfg: RocketEnvConfig, n: usize) -> Self {
        let mut fields = FieldTable::new(n);
        let f = FieldIdx {
            altitude: fields.define("altitude", 1),
            vertical_speed: fields.define("vertical_speed", 1),
            descent_speed: fields.define("descent_speed", 1),
            horizontal_speed: fields.define("horizontal_speed", 1),
            speed: fields.define("speed", 1),
            pad_distance: fields.define("pad_distance", 1),
            pad_progress: fields.define("pad_progress", 1),
            descent: fields.define("descent", 1),
            tilt: fields.define("tilt", 1),
            angular_rate_sq: fields.define("angular_rate_sq", 1),
            fuel: fields.define("fuel", 1),
            fuel_burn: fields.define("fuel_burn", 1),
            throttle: fields.define("throttle", 1),
            legs_down: fields.define("legs_down", 1),
            airborne: fields.define("airborne", 1),
            touchdown: fields.define("touchdown", 1),
            touchdown_speed: fields.define("touchdown_speed", 1),
            max_impact: fields.define("max_impact", 1),
            landed: fields.define("landed", 1),
            on_pad: fields.define("on_pad", 1),
            crashed: fields.define("crashed", 1),
            lost: fields.define("lost", 1),
            time_alive: fields.define("time_alive", 1),
            dt: fields.define("dt", 1),
            gravity: fields.define("gravity", 1),
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let mut env = RocketEnv {
            spec: EnvSpec {
                name: "roket".into(),
                obs_dim: ROCKET_OBS,
                act_dim: ROCKET_ACT,
                discrete_actions: 0,
                dt: cfg.dt,
            },
            params: vec![cfg.rocket.clone(); n],
            cfg,
            n,
            st: vec![RocketState::default(); n],
            planet: vec![MOON; n],
            start: vec![V3::ZERO; n],
            alive: vec![true; n],
            ended_now: vec![false; n],
            end: vec![RocketEnd::None; n],
            t: vec![0; n],
            legs: vec![0; n],
            hold: vec![0.0; n],
            log: vec![RocketLog::default(); n],
            last_ends: vec![RocketLastEnd::default(); n],
            prev_dist: vec![0.0; n],
            episode_steps,
            steps: 0,
            fields,
            f,
        };
        env.reset(&vec![0u64; n]);
        env
    }

    pub fn config(&self) -> &RocketEnvConfig {
        &self.cfg
    }

    pub fn rocket(&self, i: usize) -> &RocketState {
        &self.st[i]
    }

    pub fn params(&self, i: usize) -> &RocketParams {
        &self.params[i]
    }

    pub fn planet(&self, i: usize) -> Planet {
        self.planet[i]
    }

    pub fn end_reason(&self, i: usize) -> RocketEnd {
        self.end[i]
    }

    pub fn is_alive(&self, i: usize) -> bool {
        self.alive[i]
    }

    pub fn time_s(&self, i: usize) -> f32 {
        self.t[i] as f32 * self.cfg.dt
    }

    pub fn log(&self, i: usize) -> &RocketLog {
        &self.log[i]
    }

    pub fn last_end(&self, i: usize) -> RocketLastEnd {
        self.last_ends[i]
    }

    pub fn legs_down(&self, i: usize) -> u8 {
        self.legs[i]
    }

    /// Denemenin başladığı yer
    pub fn start_pos(&self, i: usize) -> V3 {
        self.start[i]
    }

    /// Ayakların yerden yüksekliği (dik dururken; m)
    pub fn altitude(&self, i: usize) -> f32 {
        self.st[i].pos.z - self.params[i].leg_drop
    }

    /// İniş alanının merkezine yatay uzaklık (m)
    pub fn pad_distance(&self, i: usize) -> f32 {
        let p = self.st[i].pos;
        math::sqrt(p.x * p.x + p.y * p.y)
    }

    pub fn on_pad(&self, i: usize) -> bool {
        self.pad_distance(i) <= self.cfg.pad_radius
    }

    /// Yakıtın kalan oranı (0–1)
    pub fn fuel_fraction(&self, i: usize) -> f32 {
        self.st[i].fuel / self.params[i].fuel_capacity.max(1.0)
    }

    fn reset_agent(&mut self, i: usize, seed: u64) {
        let mut rng = Rng::derive(seed, 0x0C3E ^ i as u64);
        let c = &self.cfg;
        let planet = c.planets[(rng.next_u64() % c.planets.len().max(1) as u64) as usize];
        let mut p = c.rocket.clone();
        p.gravity = planet.gravity;
        p.air_density = planet.air_density;
        let a = rng.range(0.0, 6.283_185);
        let r = c.start_offset * math::sqrt(rng.range(0.0, 1.0));
        let alt = rng.range(c.start_alt[0], c.start_alt[1]);
        let vz = rng.range(c.start_vz[0], c.start_vz[1]);
        let ha = rng.range(0.0, 6.283_185);
        let hs = c.start_hspeed * rng.range(0.0, 1.0);
        let ta = rng.range(0.0, 6.283_185);
        let tilt = c.start_tilt * rng.range(0.0, 1.0);
        let (pos, vel, tx, ty) = match c.fixed_start {
            Some(f) => (
                V3::new(f.pos[0], f.pos[1], f.pos[2] + p.leg_drop),
                V3::new(f.vel[0], f.vel[1], f.vel[2]),
                f.tilt[0],
                f.tilt[1],
            ),
            None => (
                V3::new(r * math::cos(a), r * math::sin(a), alt + p.leg_drop),
                V3::new(hs * math::cos(ha), hs * math::sin(ha), vz),
                tilt * math::cos(ta),
                tilt * math::sin(ta),
            ),
        };
        // Burnu x yönüne yatırmak y ekseni etrafında, y yönüne yatırmak −x ekseni etrafında dönmektir
        let tl = math::sqrt(tx * tx + ty * ty);
        let rot = if tl > 1e-6 {
            Quat::from_axis_angle(V3::new(-ty / tl, tx / tl, 0.0), tl)
        } else {
            Quat::IDENTITY
        };
        self.st[i] = RocketState {
            pos,
            vel,
            rot,
            fuel: c.fuel_kg.min(p.fuel_capacity),
            ..Default::default()
        };
        self.params[i] = p;
        self.planet[i] = planet;
        self.start[i] = pos;
        self.alive[i] = true;
        self.ended_now[i] = false;
        self.end[i] = RocketEnd::None;
        self.t[i] = 0;
        self.legs[i] = 0;
        self.hold[i] = 0.0;
        self.log[i] = RocketLog {
            fuel_out_s: -1.0,
            max_alt: pos.z - self.params[i].leg_drop,
            first_impact: -1.0,
            first_touch_dist: -1.0,
            ..Default::default()
        };
        self.prev_dist[i] = self.pad_distance(i);
        for f in [
            self.f.pad_progress,
            self.f.descent,
            self.f.fuel_burn,
            self.f.touchdown,
            self.f.touchdown_speed,
            self.f.max_impact,
            self.f.landed,
            self.f.on_pad,
            self.f.crashed,
            self.f.lost,
        ] {
            self.fields.get_mut(f)[i] = 0.0;
        }
        self.write_fields(i);
    }

    fn write_fields(&mut self, i: usize) {
        let s = self.st[i];
        let hs = math::sqrt(s.vel.x * s.vel.x + s.vel.y * s.vel.y);
        let alt = self.altitude(i);
        let pd = self.pad_distance(i);
        let fuel = self.fuel_fraction(i);
        let legs = self.legs[i];
        let g = self.planet[i].gravity;
        let t = self.time_s(i);
        let f = &self.f;
        let fl = &mut self.fields;
        fl.get_mut(f.altitude)[i] = alt;
        fl.get_mut(f.vertical_speed)[i] = s.vel.z;
        fl.get_mut(f.descent_speed)[i] = (-s.vel.z).max(0.0);
        fl.get_mut(f.horizontal_speed)[i] = hs;
        fl.get_mut(f.speed)[i] = s.vel.length();
        fl.get_mut(f.pad_distance)[i] = pd;
        fl.get_mut(f.tilt)[i] = s.tilt();
        fl.get_mut(f.angular_rate_sq)[i] = s.omega.dot(s.omega);
        fl.get_mut(f.fuel)[i] = fuel;
        fl.get_mut(f.throttle)[i] = s.engine;
        fl.get_mut(f.legs_down)[i] = legs as f32;
        fl.get_mut(f.airborne)[i] = if legs == 0 { 1.0 } else { 0.0 };
        fl.get_mut(f.time_alive)[i] = t;
        fl.get_mut(f.gravity)[i] = g;
    }

    fn finish(&mut self, i: usize, end: RocketEnd) {
        self.alive[i] = false;
        self.ended_now[i] = true;
        self.end[i] = end;
        let le = &mut self.last_ends[i];
        le.end = end;
        le.count += 1;
        let p = self.st[i].pos;
        le.pos = [p.x, p.y, p.z];
    }

    fn step_agent(&mut self, i: usize, a: &[f32]) {
        let sub_dt = self.cfg.dt / self.cfg.substeps as f32;
        let alt0 = self.altitude(i);
        let airborne0 = self.legs[i] == 0;
        let mut crash = RocketCrash::None;
        let mut burned = 0.0;
        let mut impact = 0.0f32;
        let mut new_contact = false;
        let mut legs = 0u8;
        for _ in 0..self.cfg.substeps {
            let info = step_rocket(&self.params[i], sub_dt, &mut self.st[i], self.cfg.control, a, V3::ZERO);
            burned += info.fuel_burned;
            if info.new_contact {
                new_contact = true;
                impact = impact.max(info.impact);
            }
            legs = info.legs_down;
            if info.crash != RocketCrash::None {
                crash = info.crash;
                break;
            }
        }
        self.t[i] += 1;
        self.legs[i] = legs;
        let s = self.st[i];
        let dt = self.cfg.dt;
        let alt = self.altitude(i);
        let pd = self.pad_distance(i);
        let progress = self.prev_dist[i] - pd;
        self.prev_dist[i] = pd;

        // Yere değme: havadayken (ayakların hepsi yerden kesik) yere yeniden değmek
        let touchdown = new_contact && airborne0;
        let log = &mut self.log[i];
        log.fuel_used += burned;
        if s.fuel <= 0.0 && log.fuel_out_s < 0.0 {
            log.fuel_out_s = self.t[i] as f32 * dt;
        }
        log.max_alt = log.max_alt.max(alt);
        if alt > 3.0 && s.vel.z.abs() < 0.5 {
            log.hover_s += dt;
        }
        if touchdown {
            log.touchdowns += 1;
            if log.first_impact < 0.0 {
                log.first_impact = impact;
                log.first_touch_dist = pd;
            }
        }
        if new_contact {
            log.max_impact = log.max_impact.max(impact);
        }

        // İnişin onayı: en az üç ayak yerde, roket dik ve kıpırtısız
        let still = legs >= 3 && s.vel.length() < 0.5 && s.tilt() < 0.3 && s.omega.length() < 0.3;
        self.hold[i] = if still { self.hold[i] + dt } else { 0.0 };

        let end = if crash != RocketCrash::None {
            RocketEnd::from_crash(crash)
        } else if self.hold[i] >= self.cfg.land_hold_s - 1e-4 {
            RocketEnd::Landed
        } else if pd > self.cfg.max_distance || s.pos.z > self.start[i].z + self.cfg.max_climb {
            RocketEnd::Lost
        } else if self.t[i] >= self.episode_steps {
            RocketEnd::Timeout
        } else {
            RocketEnd::None
        };
        if end != RocketEnd::None {
            self.finish(i, end);
        }
        let on_pad = end == RocketEnd::Landed && pd <= self.cfg.pad_radius;
        let b = |x: bool| if x { 1.0 } else { 0.0 };
        let f = &self.f;
        let fl = &mut self.fields;
        fl.get_mut(f.pad_progress)[i] = progress;
        fl.get_mut(f.descent)[i] = alt0 - alt;
        fl.get_mut(f.fuel_burn)[i] = burned;
        fl.get_mut(f.touchdown)[i] = b(touchdown);
        fl.get_mut(f.touchdown_speed)[i] = if touchdown { impact } else { 0.0 };
        fl.get_mut(f.max_impact)[i] = self.log[i].max_impact;
        fl.get_mut(f.landed)[i] = b(end == RocketEnd::Landed);
        fl.get_mut(f.on_pad)[i] = b(on_pad);
        fl.get_mut(f.crashed)[i] = b(end.is_crash());
        fl.get_mut(f.lost)[i] = b(end == RocketEnd::Lost);
        self.write_fields(i);
    }
}

impl BatchEnv for RocketEnv {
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
        for i in 0..self.n {
            self.ended_now[i] = false;
            if !self.alive[i] {
                for f in [
                    self.f.pad_progress,
                    self.f.descent,
                    self.f.fuel_burn,
                    self.f.touchdown,
                    self.f.touchdown_speed,
                    self.f.landed,
                    self.f.on_pad,
                    self.f.crashed,
                    self.f.lost,
                ] {
                    self.fields.get_mut(f)[i] = 0.0;
                }
                continue;
            }
            let a = [actions[i * ROCKET_ACT], actions[i * ROCKET_ACT + 1], actions[i * ROCKET_ACT + 2]];
            self.step_agent(i, &a);
        }
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        let od = self.spec.obs_dim;
        for i in 0..self.n {
            let s = self.st[i];
            let o = &mut out[i * od..(i + 1) * od];
            o[0] = -s.pos.x / 50.0;
            o[1] = -s.pos.y / 50.0;
            o[2] = self.altitude(i) / 50.0;
            if self.cfg.velocity_sensor {
                o[3] = s.vel.x / 10.0;
                o[4] = s.vel.y / 10.0;
                o[5] = s.vel.z / 10.0;
            } else {
                o[3..6].fill(0.0);
            }
            let up = s.up();
            let side = s.rot.rotate(V3::new(1.0, 0.0, 0.0));
            o[6] = up.x;
            o[7] = up.y;
            o[8] = up.z;
            o[9] = side.x;
            o[10] = side.y;
            o[11] = side.z;
            o[12] = s.omega.x * 0.5;
            o[13] = s.omega.y * 0.5;
            o[14] = s.omega.z * 0.5;
            o[15] = self.fuel_fraction(i);
            o[16] = self.legs[i] as f32 / 4.0;
            o[17] = s.engine;
            o[18] = if self.cfg.gravity_sensor { self.planet[i].gravity / 4.0 } else { 0.0 };
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for i in 0..self.n {
            let ended = self.ended_now[i];
            let timeout = self.end[i] == RocketEnd::Timeout;
            terminated[i] = ended && !timeout;
            truncated[i] = ended && timeout;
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
                self.finish(i, RocketEnd::Timeout);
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
            h.write_f32(s.fuel);
        }
        h.finish()
    }
}

/// Örnek iniş otopilotu (uçuş bilgisayarı kipinde): yükseldikçe hızlanan, yere yaklaştıkça yavaşlayan
/// bir düşüş hızını izler ve iniş alanına doğru yanaşır. Testler ve ölçüm aracı için.
pub fn landing_autopilot(env: &RocketEnv, i: usize) -> [f32; 3] {
    let s = env.rocket(i);
    let p = env.params(i);
    let alt = env.altitude(i);
    let m = s.mass(p);
    let g = p.gravity;
    // Bir ayak bile yere değdiyse motoru kes ve gövdeyi dik tut (yerdeyken yatmak devirir)
    if env.legs_down(i) >= 1 {
        return [-1.0, 0.0, 0.0];
    }
    // Yatay: iniş alanına doğru istenen hız, ondan istenen ivme
    let want_vx = (-0.12 * s.pos.x).clamp(-6.0, 6.0);
    let want_vy = (-0.12 * s.pos.y).clamp(-6.0, 6.0);
    let ax = 0.6 * (want_vx - s.vel.x);
    let ay = 0.6 * (want_vy - s.vel.y);
    // Dikey: istenen düşüş hızı
    let want_vz = -(0.12 * alt + 0.7).clamp(0.7, 12.0);
    let az = g + 1.2 * (want_vz - s.vel.z);
    let az = az.max(0.0);
    let tx = (ax / az.max(0.5)).clamp(-0.5, 0.5);
    let ty = (ay / az.max(0.5)).clamp(-0.5, 0.5);
    let tilt_x = math::atan2(tx, 1.0);
    let tilt_y = math::atan2(ty, 1.0);
    let up_z = 1.0 / math::sqrt(1.0 + tx * tx + ty * ty);
    let thrust = m * az / up_z.max(0.5);
    let throttle = (thrust / p.max_thrust).clamp(0.0, 1.0);
    [2.0 * throttle - 1.0, tilt_x / p.max_tilt, tilt_y / p.max_tilt]
}

#[cfg(test)]
mod tests {
    use super::*;

    fn run(env: &mut RocketEnv, policy: impl Fn(&RocketEnv) -> [f32; 3]) {
        for _ in 0..2000 {
            if !env.alive()[0] {
                break;
            }
            let a = policy(env);
            env.step(&a);
        }
    }

    #[test]
    fn falling_rocket_crashes() {
        let mut env = RocketEnv::new(RocketEnvConfig::default(), 1);
        run(&mut env, |_| [-1.0, 0.0, 0.0]);
        assert!(env.end_reason(0).is_crash(), "{:?}", env.end_reason(0));
        assert!(env.log(0).first_impact > 10.0);
    }

    #[test]
    fn autopilot_lands_on_the_pad_on_the_moon_and_mars() {
        for (planet, seed) in [(MOON, 1u64), (MOON, 2), (MARS, 3), (MARS, 4)] {
            let cfg = RocketEnvConfig {
                planets: vec![planet],
                ..Default::default()
            };
            let mut env = RocketEnv::new(cfg, 1);
            env.reset(&[seed]);
            run(&mut env, |e| landing_autopilot(e, 0));
            let log = env.log(0);
            assert_eq!(env.end_reason(0), RocketEnd::Landed, "{} tohum {seed}: {log:?}", planet.id());
            assert!(env.on_pad(0), "uzaklık {}", env.pad_distance(0));
            assert!(log.first_impact < 1.5, "değme hızı {}", log.first_impact);
            assert_eq!(log.touchdowns, 1);
            assert!(env.time_s(0) < 40.0, "süre {}", env.time_s(0));
        }
    }

    #[test]
    fn hovering_rocket_times_out() {
        let cfg = RocketEnvConfig {
            episode_s: 20.0,
            ..Default::default()
        };
        let mut env = RocketEnv::new(cfg, 1);
        run(&mut env, |e| {
            let s = e.rocket(0);
            let p = e.params(0);
            let az = p.gravity - 1.0 * s.vel.z;
            let th = (s.mass(p) * az / p.max_thrust).clamp(0.0, 1.0);
            [2.0 * th - 1.0, 0.0, 0.0]
        });
        assert_eq!(env.end_reason(0), RocketEnd::Timeout);
        assert!(env.log(0).hover_s > 10.0);
    }

    #[test]
    fn hopping_counts_touchdowns() {
        // İnip yeniden kalkan roket her yere değişte bir "touchdown" alır
        let mut env = RocketEnv::new(RocketEnvConfig::default(), 1);
        let mut touch = 0.0;
        let mut k = 0;
        while env.alive()[0] && k < 2000 {
            let mut a = landing_autopilot(&env, 0);
            if env.legs_down(0) >= 3 && env.log(0).touchdowns < 2 {
                a = [0.2, 0.0, 0.0];
            }
            env.step(&a);
            let t = env.fields().get(env.fields().index("touchdown").unwrap())[0];
            touch += t;
            k += 1;
        }
        assert!(touch >= 2.0, "değme {touch}");
        assert_eq!(env.log(0).touchdowns as f32, touch);
    }

    #[test]
    fn sensors_can_be_switched_off() {
        let cfg = RocketEnvConfig {
            velocity_sensor: false,
            ..Default::default()
        };
        let env = RocketEnv::new(cfg, 2);
        let mut obs = vec![0.0; 2 * ROCKET_OBS];
        env.observations(&mut obs);
        assert_eq!(&obs[3..6], &[0.0, 0.0, 0.0]);
        assert_eq!(obs[18], 0.0);
        let cfg = RocketEnvConfig {
            gravity_sensor: true,
            planets: vec![MARS],
            ..Default::default()
        };
        let env = RocketEnv::new(cfg, 1);
        let mut obs = vec![0.0; ROCKET_OBS];
        env.observations(&mut obs);
        assert!((obs[18] - MARS_G / 4.0).abs() < 1e-6);
        assert!(obs[5] < 0.0);
    }

    #[test]
    fn fixed_start_is_used_and_tilts_the_right_way() {
        let cfg = RocketEnvConfig {
            fixed_start: Some(FixedStart {
                pos: [20.0, -10.0, 80.0],
                vel: [1.0, 0.0, -6.0],
                tilt: [0.2, 0.0],
            }),
            ..Default::default()
        };
        let mut env = RocketEnv::new(cfg, 2);
        env.reset(&[1, 2]);
        for i in 0..2 {
            let s = env.rocket(i);
            assert!((env.altitude(i) - 80.0).abs() < 1e-4);
            assert_eq!(s.pos.x, 20.0);
            assert_eq!(s.vel.z, -6.0);
            assert!(s.up().x > 0.19 && s.up().y.abs() < 1e-6, "{:?}", s.up());
        }
        assert_eq!(env.last_end(0).count, 0);
        env.end_agents(&[true, false]);
        assert_eq!(env.last_end(0).count, 1);
        assert_eq!(env.last_end(0).end, RocketEnd::Timeout);
    }

    #[test]
    fn planets_are_drawn_per_episode() {
        let cfg = RocketEnvConfig {
            planets: vec![MOON, MARS],
            ..Default::default()
        };
        let mut env = RocketEnv::new(cfg, 16);
        env.reset(&(0..16u64).collect::<Vec<_>>());
        let mars = (0..16).filter(|&i| env.planet(i) == MARS).count();
        assert!(mars > 2 && mars < 14, "Mars {mars}/16");
    }

    #[test]
    fn same_seed_same_flight() {
        let go = || {
            let mut env = RocketEnv::new(RocketEnvConfig::default(), 4);
            env.reset(&[5, 6, 7, 8]);
            for k in 0..300 {
                let a: Vec<f32> = (0..4)
                    .flat_map(|i| {
                        let t = (k + i) as f32 * 0.1;
                        [0.2 * math::sin(t), 0.3 * math::cos(t), 0.1]
                    })
                    .collect();
                env.step(&a);
            }
            env.state_hash()
        };
        assert_eq!(go(), go());
    }
}
