//! Pervaneli uçak: pistten kalkış ve rota noktaları. N uçak aynı rotada, birbirini görmeden uçar.
//!
//! Gözlem (20): sıradaki ve ondan sonraki rota noktasının gövde eksenindeki yönü ve uzaklığı,
//! gövde eksenindeki hız, gövde eksenindeki "yukarı" yönü, açısal hız, irtifa, motor gücü,
//! tekerleklerin yere değip değmediği.
//! Eylem (4, [-1, 1]): irtifa dümeni, kanatçık, istikamet dümeni, gaz.
//! Rotalar `content/routes/*.json` dosyalarından yüklenir; rota noktaları bir döngüdür (sonuncudan
//! sonra yine birinciye gidilir).

use nnsim_core::{math, BatchEnv, EnvSpec, FieldTable, RenderFrame, Rng, StateHasher};
use nnsim_physics::plane::{step_plane, Crash, PlaneParams, PlaneState, Quat, V3};
use rayon::prelude::*;
use serde::Deserialize;
use std::path::Path;
use std::sync::Arc;

pub const ROUTE_FORMAT: &str = "nnsim.route/0.1";
pub const PLANE_OBS: usize = 20;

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
        if def.waypoints.is_empty() {
            return Err("rotada en az bir nokta olmalı".into());
        }
        if def.waypoint_radius_m <= 0.0 {
            return Err("rota noktası yarıçapı pozitif olmalı".into());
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

    /// Yatay düzlemdeki (x, y) noktası pistin üstünde mi. Pist, uçağın başladığı noktanın 10 m
    /// gerisinden başlar.
    pub fn on_runway(&self, x: f32, y: f32) -> bool {
        let (c, s) = (math::cos(self.runway_heading), math::sin(self.runway_heading));
        let dx = x - self.runway_start.x;
        let dy = y - self.runway_start.y;
        let along = dx * c + dy * s;
        let across = -dx * s + dy * c;
        along >= -10.0 && along <= self.runway_length && across.abs() <= 0.5 * self.runway_width
    }
}

#[derive(Clone, Debug)]
pub struct PlaneEnvConfig {
    /// Denetim adımı (s)
    pub dt: f32,
    /// Denetim adımı başına fizik alt adımı
    pub substeps: u32,
    pub episode_s: f32,
    /// Sıradaki rota noktasından bu kadar uzaklaşan uçak "kayboldu" sayılır (m)
    pub max_distance: f32,
    /// Müfredat: bölümlerin bu oranı pistte değil havada başlar (pistin 350 m ilerisinde, 25 m
    /// irtifada, 38 m/s ile tırmanırken). Uçuşu havadan başlayan bölümlerden, kalkışı pistten
    /// başlayanlardan öğrenir. Ölçümdeki değerlendirme her zaman pistten başlar.
    pub airborne_start: f32,
    pub plane: PlaneParams,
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
        }
    }
}

/// Bir uçağın bölüm durumu
#[derive(Clone, Debug)]
struct Craft {
    st: PlaneState,
    next: usize,
    reached: u32,
    prev_dist: f32,
    alive: bool,
    ended_now: bool,
    crashed: bool,
    /// Kazanın türü; `lost` sıradaki noktadan çok uzaklaştığı için bitirildiğini söyler
    crash: Crash,
    lost: bool,
    t: u32,
    // son adımın olayları
    progress: f32,
    reached_now: bool,
    stalled: bool,
    tail_strike: bool,
    wheels: u8,
    /// İlk kez yerden kesildiği an (s)
    liftoff_s: f32,
}

impl Craft {
    fn new(cfg: &PlaneEnvConfig, route: &Route, seed: u64) -> Self {
        let airborne = cfg.airborne_start > 0.0
            && Rng::derive(seed, 0x0a1b_0e5e).uniform() < cfg.airborne_start;
        let st = if airborne {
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
        };
        let prev_dist = route.waypoints[0].sub(st.pos).length();
        Craft {
            st,
            next: 0,
            reached: 0,
            prev_dist,
            alive: true,
            ended_now: false,
            crashed: false,
            crash: Crash::None,
            lost: false,
            t: 0,
            progress: 0.0,
            reached_now: false,
            stalled: false,
            tail_strike: false,
            wheels: 3,
            liftoff_s: -1.0,
        }
    }

    fn step(&mut self, cfg: &PlaneEnvConfig, route: &Route, a: &[f32], episode_steps: u32) {
        self.ended_now = false;
        self.progress = 0.0;
        self.reached_now = false;
        if !self.alive {
            self.stalled = false;
            self.tail_strike = false;
            return;
        }
        let sub_dt = cfg.dt / cfg.substeps as f32;
        let mut stalled = false;
        let mut tail = false;
        let mut wheels = 0;
        for _ in 0..cfg.substeps {
            let info = step_plane(&cfg.plane, sub_dt, &mut self.st, a);
            stalled |= info.stalled && info.wheels_on_ground == 0;
            tail |= info.tail_strike;
            wheels = info.wheels_on_ground;
            if info.crashed() {
                self.crash = info.crash;
                break;
            }
        }
        self.t += 1;
        self.stalled = stalled;
        self.tail_strike = tail;
        self.wheels = wheels;
        if self.liftoff_s < 0.0 && wheels == 0 && self.st.pos.z > cfg.plane.rest_height + 1.0 {
            self.liftoff_s = self.t as f32 * cfg.dt;
        }

        let n = route.waypoints.len();
        let dist = route.waypoints[self.next].sub(self.st.pos).length();
        self.progress = self.prev_dist - dist;
        if dist <= route.radius {
            self.reached += 1;
            self.reached_now = true;
            self.next = (self.next + 1) % n;
            self.prev_dist = route.waypoints[self.next].sub(self.st.pos).length();
        } else {
            self.prev_dist = dist;
        }

        let st = self.st;
        let bad = !(st.pos.x.is_finite() && st.vel.length().is_finite());
        self.lost = self.prev_dist > cfg.max_distance || bad;
        let crashed = self.crash != Crash::None || self.lost;
        if crashed || self.t >= episode_steps {
            self.alive = false;
            self.ended_now = true;
            self.crashed = crashed;
        }
    }

    fn observe(&self, cfg: &PlaneEnvConfig, route: &Route, o: &mut [f32]) {
        let s = &self.st;
        let n = route.waypoints.len();
        let mut k = 0;
        for w in [route.waypoints[self.next], route.waypoints[(self.next + 1) % n]] {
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
        o[k] = ((s.pos.z - cfg.plane.rest_height) / 100.0).min(5.0);
        o[k + 1] = s.engine;
        o[k + 2] = if self.wheels > 0 { 1.0 } else { 0.0 };
    }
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
}

pub struct PlaneEnv {
    spec: EnvSpec,
    cfg: PlaneEnvConfig,
    route: Arc<Route>,
    crafts: Vec<Craft>,
    alive: Vec<bool>,
    episode_steps: u32,
    steps: u64,
    fields: FieldTable,
    f: FieldIdx,
}

impl PlaneEnv {
    pub fn new(route: Arc<Route>, cfg: PlaneEnvConfig, n: usize) -> Self {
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
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let crafts = (0..n).map(|_| Craft::new(&cfg, &route, 0)).collect();
        let mut env = PlaneEnv {
            spec: EnvSpec {
                name: format!("plane/{}", route.name),
                obs_dim: PLANE_OBS,
                act_dim: 4,
                discrete_actions: 0,
                dt: cfg.dt,
            },
            cfg,
            route,
            crafts,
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

    pub fn crashed(&self, i: usize) -> bool {
        self.crafts[i].crashed
    }

    /// Bölüm kazayla bittiyse nedeni: `nose`, `wing_tip`, `hard_landing` ya da `lost` (kayboldu)
    pub fn crash_reason(&self, i: usize) -> Option<&'static str> {
        let c = &self.crafts[i];
        if !c.crashed {
            None
        } else if c.crash != Crash::None {
            Some(c.crash.id())
        } else {
            Some("lost")
        }
    }

    /// İlk kez yerden kesildiği an (s)
    pub fn liftoff_time(&self, i: usize) -> Option<f32> {
        let t = self.crafts[i].liftoff_s;
        (t >= 0.0).then_some(t)
    }

    pub fn steps_alive(&self, i: usize) -> u32 {
        self.crafts[i].t
    }

    fn write_fields(&mut self, i: usize) {
        let c = &self.crafts[i];
        let s = &c.st;
        let p = &self.cfg.plane;
        let wp = self.route.waypoints[c.next];
        let rel = wp.sub(s.pos);
        let on_ground = c.wheels > 0;
        let vals = [
            (self.f.airspeed, s.vel.length()),
            (self.f.angle_of_attack, s.angle_of_attack()),
            (self.f.sideslip, s.sideslip()),
            (self.f.altitude, s.pos.z - p.rest_height),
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
            (self.f.crashed, if c.ended_now && c.crashed { 1.0 } else { 0.0 }),
            (self.f.waypoint_distance, rel.length()),
            (self.f.waypoint_progress, c.progress),
            (self.f.waypoint_reached, if c.reached_now { 1.0 } else { 0.0 }),
            (self.f.waypoints_reached, c.reached as f32),
            (self.f.angular_rate_sq, if c.alive || c.ended_now { s.omega.dot(s.omega) } else { 0.0 }),
            (self.f.time_alive, c.t as f32 * self.cfg.dt),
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
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        for (i, c) in self.crafts.iter().enumerate() {
            c.observe(&self.cfg, &self.route, &mut out[i * PLANE_OBS..(i + 1) * PLANE_OBS]);
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for (i, c) in self.crafts.iter().enumerate() {
            terminated[i] = c.ended_now && c.crashed;
            truncated[i] = c.ended_now && !c.crashed;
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
                self.alive[i] = false;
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
}
