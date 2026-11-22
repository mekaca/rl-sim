//! İniş roketi v0: 6 serbestlik dereceli rijit cisim; yalpalı (gimbal) ana motor, tepki iticileri
//! (RCS), yanan yakıtla azalan kütle, dört bacaklı iniş takımı.
//!
//! Ana motor gövdenin altında, ağırlık merkezinin `engine_offset` kadar altındaki yalpa noktasında
//! durur; itkinin yönü iki eksende ±`gimbal_max` kadar eğilebilir. Eğik itki ağırlık merkezinin
//! dışından geçtiği için gövdeyi döndürür: roket burnunu eğip itkiyi yana vererek yatay hızını
//! yönetir (helikopter gibi). Motor gaz komutunu birinci dereceden bir gecikmeyle izler; yakıt
//! bitince motor durur. Yakıt akışı itki / (özgül itki × g₀).
//!
//! İki denetim kipi var:
//! - `Raw` (elle): eylemler motorun yalpa açılarıdır; gövdeyi dik tutmak ajanın işidir. Motor
//!   çalışmıyorsa gövde döndürülemez.
//! - `Attitude` (uçuş bilgisayarı): eylemler istenen eğimdir (itkinin dünyada hangi yöne
//!   yaslanacağı); uçuş bilgisayarı yalpayı ve RCS'yi kullanarak gövdeyi o eğime getirir ve tutar.
//!   Gerçek iniş araçlarında güdüm (nereye gidilecek) ile denetim (gövde nasıl çevrilecek) böyle
//!   ayrılır.
//!
//! Her iki kipte de RCS gövde ekseni etrafındaki dönüşü söndürür (iniş için önemsiz).
//!
//! İniş takımı: gövdenin çevresine dağılmış dört ayak, her biri yay-sönümleyici ve sürtünmeli
//! temas noktası. Ayak yere bu hızdan hızlı değerse kırılır; gövdenin altı (motor çanı) yere
//! değerse ya da yerdeyken roket fazla yatarsa kaza. Yer düz (z = 0).
//!
//! Dünya ekseni: x, y yatay, z yukarı. Gövde ekseni: z gövdenin ekseni boyunca yukarı (burun),
//! x ve y gövdenin iki yanı. Eylemler (3, [-1, 1]): gaz (−1 motor kapalı, +1 tam itki) ve iki
//! yanal komut (kipe göre yalpa açısı ya da istenen eğim).

pub use crate::math3d::{Quat, V3};
use nnsim_core::math;

const G0: f32 = 9.80665;

/// Ayın ve Mars'ın yerçekimi (m/s²)
pub const MOON_G: f32 = 1.62;
pub const MARS_G: f32 = 3.71;

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum RocketControl {
    /// Eylemler motorun yalpa açıları
    #[default]
    Raw,
    /// Eylemler istenen eğim; uçuş bilgisayarı gövdeyi çevirir
    Attitude,
}

#[derive(Clone, Debug)]
pub struct RocketParams {
    /// Kuru kütle ve dolu yakıt (kg)
    pub dry_mass: f32,
    pub fuel_capacity: f32,
    /// Tam itki (N), özgül itki (s), gaz gecikmesi (s)
    pub max_thrust: f32,
    pub isp: f32,
    pub engine_tau: f32,
    /// Motorun en çok eğilmesi (rad) ve yalpa noktasının ağırlık merkezine uzaklığı (m, aşağıda)
    pub gimbal_max: f32,
    pub engine_offset: f32,
    /// RCS'nin eksen başına tam torku (N·m) ve eksen başına tam açıkken yakıt akışı (kg/s)
    pub rcs_torque: f32,
    pub rcs_flow: f32,
    /// Uçuş bilgisayarı: en büyük eğim komutu (rad), tepki frekansı (rad/s), sönüm oranı
    pub max_tilt: f32,
    pub att_freq: f32,
    pub att_damping: f32,
    /// Gövde: silindir yarıçapı ve boyu (m); eylemsizlik bunlardan ve anlık kütleden
    pub radius: f32,
    pub height: f32,
    /// Ayaklar: gövde ekseninden uzaklık (m) ve ağırlık merkezinin altında ayak tabanı (m)
    pub leg_spread: f32,
    pub leg_drop: f32,
    /// Ayak başına yay sertliği (N/m), sönüm (N·s/m), sürtünme katsayısı
    pub leg_k: f32,
    pub leg_c: f32,
    pub foot_mu: f32,
    /// Ayak yere bu dikey hızdan hızlı değerse kırılır (m/s)
    pub max_impact: f32,
    /// Gövdenin en alt noktası (motor çanı): ağırlık merkezinin altında (m); yere değerse kaza
    pub belly_drop: f32,
    /// Yerdeyken bu kadar yatan roket devrilmiş sayılır (rad)
    pub max_ground_tilt: f32,
    /// Yerçekimi (m/s²), atmosfer yoğunluğu (kg/m³), sürükleme alanı Cd·A (m²)
    pub gravity: f32,
    pub air_density: f32,
    pub drag_area: f32,
}

impl RocketParams {
    /// Küçük iniş aracı: 1,2 t kuru, 0,6 t yakıt, 18 kN motor. Ay'da itki/ağırlık ≈ 6, Mars'ta ≈ 2,7.
    pub fn lander() -> Self {
        RocketParams {
            dry_mass: 1200.0,
            fuel_capacity: 600.0,
            max_thrust: 18_000.0,
            isp: 300.0,
            engine_tau: 0.15,
            gimbal_max: 0.14,
            engine_offset: 1.6,
            rcs_torque: 2000.0,
            rcs_flow: 0.5,
            max_tilt: 0.5,
            att_freq: 2.5,
            att_damping: 0.9,
            radius: 1.4,
            height: 4.5,
            leg_spread: 2.4,
            leg_drop: 2.1,
            leg_k: 60_000.0,
            leg_c: 9_000.0,
            foot_mu: 0.8,
            max_impact: 3.5,
            belly_drop: 1.5,
            max_ground_tilt: 0.7,
            gravity: MOON_G,
            air_density: 0.0,
            drag_area: 4.0,
        }
    }

    /// Ayakların gövde eksenindeki yerleri (dört yön, 45°'lerde)
    pub fn feet(&self) -> [V3; 4] {
        let s = self.leg_spread * std::f32::consts::FRAC_1_SQRT_2;
        let z = -self.leg_drop;
        [V3::new(s, s, z), V3::new(-s, s, z), V3::new(-s, -s, z), V3::new(s, -s, z)]
    }

    /// Ayakta dururken ağırlık merkezinin yerden yüksekliği (yaylar sıkışmadan önce)
    pub fn rest_height(&self) -> f32 {
        self.leg_drop
    }

    /// Asılı kalmak için gereken gaz (0–1), `fuel` kg yakıtla
    pub fn hover_throttle(&self, fuel: f32) -> f32 {
        (self.dry_mass + fuel) * self.gravity / self.max_thrust
    }

    /// Eylemsizlik (gövde ekseninde, `m` kütleyle): dolu silindir
    pub fn inertia(&self, m: f32) -> V3 {
        let ixx = m * (3.0 * self.radius * self.radius + self.height * self.height) / 12.0;
        let izz = 0.5 * m * self.radius * self.radius;
        V3::new(ixx, ixx, izz)
    }
}

impl Default for RocketParams {
    fn default() -> Self {
        Self::lander()
    }
}

#[derive(Clone, Copy, Debug)]
pub struct RocketState {
    pub pos: V3,
    pub vel: V3,
    /// Gövdeden dünyaya dönüş
    pub rot: Quat,
    /// Gövde ekseninde açısal hız
    pub omega: V3,
    /// Kalan yakıt (kg) ve motorun o anki itki oranı (0..1)
    pub fuel: f32,
    pub engine: f32,
    /// Ayakların bir önceki alt adımda yere değip değmediği (çarpma hızı için)
    pub contact: [bool; 4],
    /// Görünüm için: son yalpa açıları (rad, gövde x ve y) ve RCS'nin eksen başına kullanımı (−1..1)
    pub gimbal: [f32; 2],
    pub rcs: [f32; 3],
}

impl Default for RocketState {
    fn default() -> Self {
        RocketState {
            pos: V3::ZERO,
            vel: V3::ZERO,
            rot: Quat::IDENTITY,
            omega: V3::ZERO,
            fuel: 0.0,
            engine: 0.0,
            contact: [false; 4],
            gimbal: [0.0; 2],
            rcs: [0.0; 3],
        }
    }
}

impl RocketState {
    pub fn mass(&self, p: &RocketParams) -> f32 {
        p.dry_mass + self.fuel.max(0.0)
    }

    /// Gövde ekseninin (burnun) dünyadaki yönü
    pub fn up(&self) -> V3 {
        self.rot.rotate(V3::new(0.0, 0.0, 1.0))
    }

    /// Gövdenin düşeyden sapması (rad)
    pub fn tilt(&self) -> f32 {
        let u = self.up();
        math::atan2(math::sqrt(u.x * u.x + u.y * u.y), u.z)
    }
}

/// Kaza türü
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum RocketCrash {
    #[default]
    None,
    /// Ayak yere çok hızlı değdi ve kırıldı
    LegBreak,
    /// Gövdenin altı (motor çanı) yere değdi
    Belly,
    /// Yerdeyken devrildi
    TipOver,
}

impl RocketCrash {
    pub fn id(self) -> &'static str {
        match self {
            RocketCrash::None => "none",
            RocketCrash::LegBreak => "leg_break",
            RocketCrash::Belly => "belly",
            RocketCrash::TipOver => "tip_over",
        }
    }
}

/// Bir alt adımın sonucu
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct RocketStep {
    /// Yere değen ayak sayısı
    pub legs_down: u8,
    /// Bu alt adımda yanan yakıt (kg)
    pub fuel_burned: f32,
    /// Bir ayak bu alt adımda yere ilk değdiyse o andaki dikey hızı (m/s, aşağı pozitif)
    pub impact: f32,
    /// Bu alt adımda yere yeni değen ayak var mı
    pub new_contact: bool,
    pub crash: RocketCrash,
}

/// Uçuş bilgisayarının istediği gövde torku: gövdeyi istenen "yukarı" yönüne çevirir ve gövde
/// ekseni etrafındaki dönüşü söndürür
fn attitude_torque(p: &RocketParams, s: &RocketState, want_up: V3, inertia: V3) -> V3 {
    let u = s.up();
    let c = u.cross(want_up);
    let sn = c.length();
    let cs = u.dot(want_up);
    let ang = math::atan2(sn, cs);
    let e_w = if sn > 1e-6 { c.scale(ang / sn) } else { V3::ZERO };
    let e = s.rot.inverse_rotate(e_w);
    let kp = p.att_freq * p.att_freq;
    let kd = 2.0 * p.att_damping * p.att_freq;
    V3::new(
        inertia.x * (kp * e.x - kd * s.omega.x),
        inertia.y * (kp * e.y - kd * s.omega.y),
        inertia.z * (-kd * s.omega.z),
    )
}

/// Roketi `dt` saniye ilerletir. `wind`: dünya ekseninde rüzgâr (yalnızca sürüklemeyi etkiler).
pub fn step_rocket(
    p: &RocketParams,
    dt: f32,
    s: &mut RocketState,
    control: RocketControl,
    action: &[f32],
    wind: V3,
) -> RocketStep {
    let mut out = RocketStep::default();
    let throttle = 0.5 * (action[0].clamp(-1.0, 1.0) + 1.0);
    let ax = action[1].clamp(-1.0, 1.0);
    let ay = action[2].clamp(-1.0, 1.0);

    // Motor: gaz komutunu gecikmeyle izler; yakıt yoksa durur
    if s.fuel <= 0.0 {
        s.fuel = 0.0;
        s.engine = 0.0;
    } else {
        let k = (dt / p.engine_tau).min(1.0);
        s.engine += (throttle - s.engine) * k;
    }
    let thrust = s.engine * p.max_thrust;
    let m = s.mass(p);
    let inertia = p.inertia(m);

    // Yalpa ve RCS
    let lt = p.engine_offset * thrust;
    let (gx, gy, want) = match control {
        RocketControl::Raw => {
            let roll = inertia.z * (-2.0 * p.att_damping * p.att_freq * s.omega.z);
            (ax * p.gimbal_max, ay * p.gimbal_max, V3::new(0.0, 0.0, roll))
        }
        RocketControl::Attitude => {
            let tx = math::tan(ax * p.max_tilt);
            let ty = math::tan(ay * p.max_tilt);
            let want_up = V3::new(tx, ty, 1.0);
            let want_up = want_up.scale(1.0 / want_up.length());
            let tq = attitude_torque(p, s, want_up, inertia);
            // Önce yalpa: τx = L·Fy, τy = −L·Fx
            let (gx, gy) = if lt > 1.0 {
                (
                    (-tq.y / lt).clamp(-p.gimbal_max, p.gimbal_max),
                    (tq.x / lt).clamp(-p.gimbal_max, p.gimbal_max),
                )
            } else {
                (0.0, 0.0)
            };
            (gx, gy, tq)
        }
    };
    let dir = V3::new(math::sin(gx), math::sin(gy), 1.0);
    let f_b = dir.scale(thrust / dir.length());
    let r_e = V3::new(0.0, 0.0, -p.engine_offset);
    let tq_engine = r_e.cross(f_b);
    // RCS kalan torku verir (gövde ekseni etrafında her kipte; yanlara yalnızca uçuş bilgisayarında)
    let rcs_on = s.fuel > 0.0;
    let mut tq_rcs = V3::ZERO;
    if rcs_on {
        tq_rcs.z = want.z.clamp(-p.rcs_torque, p.rcs_torque);
        if control == RocketControl::Attitude {
            tq_rcs.x = (want.x - tq_engine.x).clamp(-p.rcs_torque, p.rcs_torque);
            tq_rcs.y = (want.y - tq_engine.y).clamp(-p.rcs_torque, p.rcs_torque);
        }
    }
    s.gimbal = [gx, gy];
    s.rcs = [tq_rcs.x / p.rcs_torque, tq_rcs.y / p.rcs_torque, tq_rcs.z / p.rcs_torque];
    let rcs_use = (tq_rcs.x.abs() + tq_rcs.y.abs() + tq_rcs.z.abs()) / p.rcs_torque;
    let burn = (thrust / (p.isp * G0) + rcs_use * p.rcs_flow) * dt;
    let burn = burn.min(s.fuel.max(0.0));
    out.fuel_burned = burn;

    let mut f_w = s.rot.rotate(f_b).add(V3::new(0.0, 0.0, -m * p.gravity));
    if p.air_density > 0.0 {
        let va = s.vel.sub(wind);
        let sp = va.length();
        f_w = f_w.sub(va.scale(0.5 * p.air_density * p.drag_area * sp));
    }

    // Ayaklar: yay-sönümleyici dik kuvvet, sürtünme (bir alt adımda ayağı durduracak kadarla sınırlı)
    let mut t_w_extra = V3::ZERO;
    let feet = p.feet();
    let fric_cap = m / 12.0 / dt;
    for (i, f) in feet.iter().enumerate() {
        let r_w = s.rot.rotate(*f);
        let pz = s.pos.z + r_w.z;
        if pz >= 0.0 {
            s.contact[i] = false;
            continue;
        }
        let v_f = s.vel.add(s.rot.rotate(s.omega.cross(*f)));
        if !s.contact[i] {
            out.new_contact = true;
            out.impact = out.impact.max(-v_f.z);
            if -v_f.z > p.max_impact && out.crash == RocketCrash::None {
                out.crash = RocketCrash::LegBreak;
            }
        }
        s.contact[i] = true;
        out.legs_down += 1;
        let fn_ = (-p.leg_k * pz - p.leg_c * v_f.z).max(0.0);
        let vt = V3::new(v_f.x, v_f.y, 0.0);
        let vts = vt.length();
        let fric = if vts > 1e-6 {
            let mag = (p.foot_mu * fn_).min(fric_cap * vts);
            vt.scale(-mag / vts)
        } else {
            V3::ZERO
        };
        let f = V3::new(0.0, 0.0, fn_).add(fric);
        f_w = f_w.add(f);
        t_w_extra = t_w_extra.add(r_w.cross(f));
    }
    // Gövdenin altı ve devrilme
    let belly = s.pos.z + s.rot.rotate(V3::new(0.0, 0.0, -p.belly_drop)).z;
    if belly < 0.0 && out.crash == RocketCrash::None {
        out.crash = RocketCrash::Belly;
    }
    if out.legs_down > 0 && s.tilt() > p.max_ground_tilt && out.crash == RocketCrash::None {
        out.crash = RocketCrash::TipOver;
    }

    // Öteleme (yarı örtük Euler)
    s.vel = s.vel.add(f_w.scale(dt / m));
    s.pos = s.pos.add(s.vel.scale(dt));

    // Dönme
    let torque_b = tq_engine.add(tq_rcs).add(s.rot.inverse_rotate(t_w_extra));
    let iw = V3::new(inertia.x * s.omega.x, inertia.y * s.omega.y, inertia.z * s.omega.z);
    let dw = torque_b.sub(s.omega.cross(iw));
    s.omega = s
        .omega
        .add(V3::new(dw.x / inertia.x, dw.y / inertia.y, dw.z / inertia.z).scale(dt));
    let h = s.omega.scale(0.5 * dt);
    s.rot = s
        .rot
        .mul(Quat {
            w: 1.0,
            x: h.x,
            y: h.y,
            z: h.z,
        })
        .normalized();
    s.fuel -= burn;
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    const DT: f32 = 0.0125;

    fn resting(p: &RocketParams) -> RocketState {
        RocketState {
            pos: V3::new(0.0, 0.0, p.rest_height()),
            fuel: p.fuel_capacity,
            contact: [true; 4],
            ..Default::default()
        }
    }

    fn flying(p: &RocketParams, z: f32) -> RocketState {
        RocketState {
            pos: V3::new(0.0, 0.0, z),
            fuel: p.fuel_capacity,
            ..Default::default()
        }
    }

    #[test]
    fn rests_on_its_legs() {
        for g in [MOON_G, MARS_G] {
            let p = RocketParams {
                gravity: g,
                ..RocketParams::lander()
            };
            let mut s = resting(&p);
            let mut info = RocketStep::default();
            for _ in 0..800 {
                info = step_rocket(&p, DT, &mut s, RocketControl::Raw, &[-1.0, 0.0, 0.0], V3::ZERO);
            }
            assert_eq!(info.legs_down, 4);
            assert_eq!(info.crash, RocketCrash::None);
            assert!(s.vel.length() < 0.01, "hız {}", s.vel.length());
            assert!(s.tilt() < 1e-3);
            let z = s.pos.z;
            assert!(z < p.rest_height() && z > p.rest_height() - 0.1, "yükseklik {z}");
        }
    }

    #[test]
    fn full_thrust_lifts_off_on_the_moon_and_burns_fuel() {
        let p = RocketParams::lander();
        let mut s = resting(&p);
        for _ in 0..400 {
            step_rocket(&p, DT, &mut s, RocketControl::Raw, &[1.0, 0.0, 0.0], V3::ZERO);
        }
        assert!(s.pos.z > 20.0, "5 sn tam itki: {} m", s.pos.z);
        let burned = p.fuel_capacity - s.fuel;
        let expected = p.max_thrust / (p.isp * G0) * 5.0;
        assert!((burned - expected).abs() < 0.08 * expected, "yanan {burned} kg, beklenen {expected}");
    }

    #[test]
    fn hover_throttle_holds_altitude() {
        let p = RocketParams::lander();
        let mut s = flying(&p, 50.0);
        s.engine = p.hover_throttle(s.fuel);
        for _ in 0..400 {
            let a0 = 2.0 * p.hover_throttle(s.fuel) - 1.0;
            step_rocket(&p, DT, &mut s, RocketControl::Attitude, &[a0, 0.0, 0.0], V3::ZERO);
        }
        assert!((s.pos.z - 50.0).abs() < 0.5, "yükseklik {}", s.pos.z);
        assert!(s.tilt() < 1e-3);
    }

    #[test]
    fn raw_gimbal_tips_the_nose_the_other_way() {
        // Motoru +x'e eğmek kuyruğu +x'e iter, burun −x'e yatar
        let p = RocketParams::lander();
        let mut s = flying(&p, 100.0);
        for _ in 0..80 {
            step_rocket(&p, DT, &mut s, RocketControl::Raw, &[0.0, 1.0, 0.0], V3::ZERO);
        }
        assert!(s.tilt() > 0.05, "yalpa gövdeyi eğmeli: {}", s.tilt());
        assert!(s.up().x < 0.0, "burun −x'e: {:?}", s.up());
        assert!(s.gimbal[0] > 0.1 && s.rcs == [0.0; 3]);
    }

    #[test]
    fn flight_computer_holds_the_commanded_tilt() {
        let p = RocketParams::lander();
        let mut s = flying(&p, 200.0);
        let want = 0.5 * p.max_tilt;
        for _ in 0..400 {
            step_rocket(&p, DT, &mut s, RocketControl::Attitude, &[-0.5, 0.5, 0.0], V3::ZERO);
        }
        let u = s.up();
        assert!(u.x > 0.0 && u.y.abs() < 1e-3, "yukarı {u:?}");
        assert!((s.tilt() - want).abs() < 0.03, "eğim {} istenen {want}", s.tilt());
        assert!(s.omega.length() < 0.02, "dönme {:?}", s.omega);
        // Yatık itki roketi +x'e götürür
        assert!(s.vel.x > 1.0, "hız {:?}", s.vel);
    }

    #[test]
    fn flight_computer_steers_without_the_engine() {
        // Motor kapalıyken yalnızca RCS döndürür
        let p = RocketParams::lander();
        let mut s = flying(&p, 300.0);
        for _ in 0..400 {
            step_rocket(&p, DT, &mut s, RocketControl::Attitude, &[-1.0, 0.0, -1.0], V3::ZERO);
        }
        assert!(s.up().y < -0.3, "yukarı {:?}", s.up());
        assert!(s.rcs[0].abs() < 0.2, "RCS durulmalı {:?}", s.rcs);
    }

    #[test]
    fn hard_touchdown_breaks_a_leg_soft_one_does_not() {
        let p = RocketParams::lander();
        let drop = |vz: f32| {
            let mut s = flying(&p, p.rest_height() + 0.05);
            s.vel = V3::new(0.0, 0.0, vz);
            let mut crash = RocketCrash::None;
            let mut touched = false;
            for _ in 0..400 {
                let info = step_rocket(&p, DT, &mut s, RocketControl::Raw, &[-1.0, 0.0, 0.0], V3::ZERO);
                touched |= info.new_contact;
                if info.crash != RocketCrash::None {
                    crash = info.crash;
                    break;
                }
            }
            assert!(touched);
            (crash, s)
        };
        assert_eq!(drop(-5.0).0, RocketCrash::LegBreak);
        let (crash, s) = drop(-2.0);
        assert_eq!(crash, RocketCrash::None);
        assert!(s.vel.length() < 0.05);
    }

    #[test]
    fn sideways_touchdown_tips_over() {
        // Yana 6 m/s kayarken yere değen roket ayaklarının üstünden devrilir
        let p = RocketParams::lander();
        let mut s = flying(&p, p.rest_height() + 0.05);
        s.vel = V3::new(6.0, 0.0, -1.0);
        let mut crash = RocketCrash::None;
        for _ in 0..800 {
            let info = step_rocket(&p, DT, &mut s, RocketControl::Raw, &[-1.0, 0.0, 0.0], V3::ZERO);
            if info.crash != RocketCrash::None {
                crash = info.crash;
                break;
            }
        }
        assert!(matches!(crash, RocketCrash::TipOver | RocketCrash::Belly), "{crash:?}");
    }

    #[test]
    fn empty_tank_stops_the_engine() {
        let p = RocketParams::lander();
        let mut s = resting(&p);
        s.fuel = 1.0;
        for _ in 0..400 {
            step_rocket(&p, DT, &mut s, RocketControl::Attitude, &[1.0, 0.3, 0.0], V3::ZERO);
        }
        assert_eq!(s.fuel, 0.0);
        assert_eq!(s.engine, 0.0);
        assert_eq!(s.rcs, [0.0; 3]);
    }

    #[test]
    fn mars_air_drags() {
        let p = RocketParams {
            gravity: MARS_G,
            air_density: 0.02,
            ..RocketParams::lander()
        };
        let mut a = flying(&p, 1000.0);
        a.vel = V3::new(0.0, 0.0, -80.0);
        let mut b = a;
        let still = RocketParams {
            air_density: 0.0,
            ..p.clone()
        };
        for _ in 0..80 {
            step_rocket(&p, DT, &mut a, RocketControl::Raw, &[-1.0, 0.0, 0.0], V3::ZERO);
            step_rocket(&still, DT, &mut b, RocketControl::Raw, &[-1.0, 0.0, 0.0], V3::ZERO);
        }
        assert!(a.vel.z > b.vel.z + 0.1, "sürükleme düşüşü yavaşlatmalı: {} {}", a.vel.z, b.vel.z);
    }

    #[test]
    fn same_actions_same_state() {
        let p = RocketParams::lander();
        let run = |c: RocketControl| {
            let mut s = flying(&p, 80.0);
            for k in 0..2000 {
                let t = k as f32 * DT;
                let a = [0.4 * math::sin(t) - 0.5, 0.3 * math::cos(1.3 * t), 0.2 * math::sin(0.7 * t)];
                step_rocket(&p, DT, &mut s, c, &a, V3::ZERO);
            }
            s
        };
        for c in [RocketControl::Raw, RocketControl::Attitude] {
            let (a, b) = (run(c), run(c));
            assert_eq!(a.pos.x.to_bits(), b.pos.x.to_bits());
            assert_eq!(a.rot.w.to_bits(), b.rot.w.to_bits());
        }
    }
}
