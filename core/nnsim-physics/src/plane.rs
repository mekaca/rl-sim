//! Pervaneli uçak v0: 6 serbestlik dereceli rijit cisim, yüzey başına aerodinamik.
//!
//! Uçak taşıyıcı yüzeylerden oluşur (eğitim uçağında sol ve sağ kanat yarısı, yatay ve dikey
//! kuyruk). Her yüzey kendi noktasındaki hava hızından (gövde hızı + açısal hız × konum) hücum
//! açısını bulur. Kaldırma katsayısı hücum açısıyla doğrusal artar, stall açısından sonra düz
//! levha değerine iner (Beard ve McLain'in karışım fonksiyonu). Kumanda yüzeyleri (irtifa
//! dümeni, kanatçık, istikamet dümeni) yüzeyin etkin hücum açısını değiştirir. Yuvarlanma,
//! yunuslama ve sapma sönümü ayrıca eklenmez: açısal hız yüzeylerin gördüğü havayı değiştirdiği
//! için kendiliğinden ortaya çıkar. Kanatların V açısı (dihedral) yana kaymada uçağı düzeltir.
//!
//! İtki pervaneden gelir ve hız arttıkça azalır; motor gaz komutunu birinci dereceden bir
//! gecikmeyle izler. İniş takımı üç tekerlekli: her tekerlek bir yay-sönümleyici, tekerlek
//! yönünde yuvarlanma direnci, yana kaymaya karşı sürtünme; burun tekerleği istikamet
//! dümeniyle döner. Burun ya da kanat ucu yere değerse veya tekerlek yere çok hızlı vurursa uçak
//! kaza yapmış sayılır; burnu fazla kaldırınca kuyruk altındaki pabuç yere sürtünür (kaza değil).
//!
//! Uçak türleri (planör, eğitim uçağı…) yalnızca farklı `PlaneParams` değerleridir.
//!
//! Dünya ekseni: x, y yatay, z yukarı; yer z = 0. Gövde ekseni: x ileri, y sol, z yukarı.
//! Eylemler [-1, 1]: irtifa dümeni (+ burun yukarı), kanatçık (+ sağa yatış), istikamet
//! dümeni (+ burun sağa), gaz (−1 rölanti, +1 tam güç).

pub use crate::math3d::{Quat, V3};
use nnsim_core::math;

/// Stall'da doğrusal kaldırmadan düz levhaya geçişin genişliği (rad)
const STALL_BLEND: f32 = 0.02;
/// Sonlu açıklıklı düz levhanın normal kuvvet katsayısı
const FLAT_PLATE_CN: f32 = 1.2;
/// Bu hızın altında yüzey kuvvetleri hesaplanmaz (m/s): sıfıra bölmeyi önler
const MIN_SURFACE_SPEED: f32 = 1e-3;

/// Kaza türü (oyuncuya "neden düştü?" sorusunun cevabı)
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Crash {
    #[default]
    None,
    /// Burun ya da pervane yere değdi
    Nose,
    /// Kanat ucu yere değdi
    WingTip,
    /// Tekerlek yere çok hızlı vurdu
    HardLanding,
}

impl Crash {
    pub fn id(self) -> &'static str {
        match self {
            Crash::None => "none",
            Crash::Nose => "nose",
            Crash::WingTip => "wing_tip",
            Crash::HardLanding => "hard_landing",
        }
    }
}

/// Taşıyıcı yüzey (kanat yarısı, kuyruk)
#[derive(Clone, Debug)]
pub struct Surface {
    /// Basınç merkezi: gövde ekseninde, ağırlık merkezine göre (m)
    pub pos: V3,
    /// Yüzeyin birim normali: kaldırmanın pozitif yönü (gövde ekseni). Veter her yüzeyde gövde x'idir.
    pub normal: V3,
    /// Alan (m²)
    pub area: f32,
    /// Kaldırma eğimi (1/rad); sonlu açıklık için 2π·AR/(AR+2)
    pub cl_alpha: f32,
    /// Stall hücum açısı (rad): kaldırma bu açı civarında düz levha değerine iner
    pub stall_alpha: f32,
    /// Takılma açısı (rad)
    pub incidence: f32,
    /// Profil sürüklemesi
    pub cd0: f32,
    /// İndüklenmiş sürükleme çarpanı: 1/(π·e·AR)
    pub induced: f32,
    /// Eylem birimi başına etkin hücum açısı değişimi (rad): irtifa dümeni, kanatçık, istikamet dümeni
    pub control: [f32; 3],
}

impl Surface {
    /// Etkin hücum açısından kaldırma ve sürükleme katsayıları
    pub fn coefficients(&self, alpha: f32) -> (f32, f32) {
        let cl_lin = self.cl_alpha * alpha;
        let cd_lin = self.cd0 + self.induced * cl_lin * cl_lin;
        let (s, c) = (math::sin(alpha), math::cos(alpha));
        let cn = FLAT_PLATE_CN * s;
        let cl_fp = cn * c;
        let cd_fp = self.cd0 + cn * s;
        let sigma = 1.0 / (1.0 + math::exp(-(alpha.abs() - self.stall_alpha) / STALL_BLEND));
        (
            (1.0 - sigma) * cl_lin + sigma * cl_fp,
            (1.0 - sigma) * cd_lin + sigma * cd_fp,
        )
    }

    /// Veterden ve normalden açıklık ekseni
    fn span_axis(&self) -> V3 {
        self.normal.cross(V3::new(1.0, 0.0, 0.0))
    }
}

#[derive(Clone, Debug)]
pub struct Wheel {
    /// Lastiğin yere değdiği nokta: gövde ekseninde, ağırlık merkezine göre (m)
    pub pos: V3,
    /// İstikamet dümeniyle döner mi (burun tekerleği)
    pub steer: bool,
}

#[derive(Clone, Debug)]
pub struct PlaneParams {
    /// Kütle (kg)
    pub mass: f32,
    /// Asal eylemsizlik momentleri Ixx, Iyy, Izz (kg·m², gövde ekseni)
    pub inertia: V3,
    pub surfaces: Vec<Surface>,
    /// Duran uçakta tam güç itkisi (N)
    pub max_thrust: f32,
    /// İtkinin sıfıra indiği hava hızı (m/s)
    pub prop_speed: f32,
    /// Motorun gaz komutunu izleme zaman sabiti (s)
    pub engine_tau: f32,
    /// Gövde, tekerlek ve dikmelerin sürükleme alanı Cd·A (m²)
    pub fuselage_cda: f32,
    pub wheels: Vec<Wheel>,
    /// Tekerlek başına yay sertliği (N/m) ve sönüm (N·s/m)
    pub gear_k: f32,
    pub gear_c: f32,
    /// Yuvarlanma direnci katsayısı
    pub rolling: f32,
    /// Tam frende ana tekerleklere eklenen sürtünme katsayısı (`step_plane_ext`)
    pub brake_mu: f32,
    /// Lastiğin yana sürtünme katsayısı ve yana kaymadaki sönümü (N·s/m)
    pub tire_mu: f32,
    pub tire_c: f32,
    /// Burun tekerleğinin en büyük dönüş açısı (rad)
    pub max_steer: f32,
    /// Tekerleğin yere bu hızdan hızlı (m/s) inmesi kazadır
    pub max_sink: f32,
    /// Yere değerse kaza sayılan gövde noktaları (burun, kanat uçları)
    pub hard_points: Vec<(V3, Crash)>,
    /// Kuyruk altındaki sürtme pabucu: yere değerse kaza değil, sürtünür (aşırı burun kaldırma)
    pub skids: Vec<V3>,
    /// Ağırlık merkezinin yerde dururken yüksekliği (m): irtifa bundan ölçülür
    pub rest_height: f32,
    /// Hava yoğunluğu (kg/m³)
    pub rho: f32,
    pub gravity: f32,
}

impl PlaneParams {
    /// Yüksek kanatlı, tek motorlu eğitim uçağı (Cessna 172 sınıfı, biraz daha hafif ve güçlü).
    /// Yaklaşık değerler: stall 27 m/s, düz uçuşta en yüksek hız 60 m/s, kalkış koşusu 150 m.
    pub fn trainer() -> Self {
        let dihedral: f32 = 0.035; // 2°
        let (sd, cd) = (math::sin(dihedral), math::cos(dihedral));
        let wing = |y: f32, aileron: f32, ny: f32| Surface {
            pos: V3::new(0.2, y, 0.8),
            normal: V3::new(0.0, ny, cd),
            area: 8.25,
            cl_alpha: 4.9,
            stall_alpha: 0.27,
            incidence: 0.035,
            cd0: 0.012,
            induced: 0.054,
            control: [0.0, aileron, 0.0],
        };
        PlaneParams {
            mass: 900.0,
            inertia: V3::new(1100.0, 1600.0, 2300.0),
            surfaces: vec![
                // Sol kanat yarısı: ucu yukarı kalkık olduğu için normali içe (−y) eğik
                wing(2.75, 0.07, -sd),
                wing(-2.75, -0.07, sd),
                // Yatay kuyruk ve irtifa dümeni (+ eylem kuyruğu aşağı bastırır, burun kalkar)
                // Kısa açıklıklı, simetrik profilli kuyruklar ana kanattan daha geç stall olur.
                Surface {
                    pos: V3::new(-4.6, 0.0, 0.1),
                    normal: V3::new(0.0, 0.0, 1.0),
                    area: 3.0,
                    cl_alpha: 4.2,
                    stall_alpha: 0.38,
                    incidence: -0.022,
                    cd0: 0.012,
                    induced: 0.1,
                    control: [-0.3, 0.0, 0.0],
                },
                // Dikey kuyruk ve istikamet dümeni (+ eylem kuyruğu sola iter, burun sağa döner)
                Surface {
                    pos: V3::new(-4.8, 0.0, 0.8),
                    normal: V3::new(0.0, 1.0, 0.0),
                    area: 1.5,
                    cl_alpha: 3.5,
                    stall_alpha: 0.38,
                    incidence: 0.0,
                    cd0: 0.012,
                    induced: 0.16,
                    control: [0.0, 0.0, 0.3],
                },
            ],
            max_thrust: 3200.0,
            prop_speed: 120.0,
            engine_tau: 0.4,
            fuselage_cda: 0.35,
            wheels: vec![
                Wheel {
                    pos: V3::new(1.4, 0.0, -1.05),
                    steer: true,
                },
                Wheel {
                    pos: V3::new(-0.35, 1.25, -1.05),
                    steer: false,
                },
                Wheel {
                    pos: V3::new(-0.35, -1.25, -1.05),
                    steer: false,
                },
            ],
            gear_k: 50_000.0,
            gear_c: 4_000.0,
            rolling: 0.02,
            brake_mu: 0.45,
            tire_mu: 0.8,
            tire_c: 20_000.0,
            max_steer: 0.26,
            max_sink: 5.0,
            hard_points: vec![
                (V3::new(2.3, 0.0, -0.75), Crash::Nose),
                (V3::new(0.2, 5.5, 0.8), Crash::WingTip),
                (V3::new(0.2, -5.5, 0.8), Crash::WingTip),
            ],
            skids: vec![V3::new(-5.0, 0.0, -0.05)],
            rest_height: 1.0,
            rho: 1.225,
            gravity: 9.81,
        }
    }
}

impl Default for PlaneParams {
    fn default() -> Self {
        Self::trainer()
    }
}

#[derive(Clone, Copy, Debug)]
pub struct PlaneState {
    pub pos: V3,
    pub vel: V3,
    /// Gövdeden dünyaya dönüş
    pub rot: Quat,
    /// Gövde ekseninde açısal hız
    pub omega: V3,
    /// Motorun o anki gücü (0..1)
    pub engine: f32,
}

impl PlaneState {
    /// Yerde, `pos` (x, y) noktasında, `yaw` yönünde, motoru rölantide duran uçak
    pub fn on_ground(p: &PlaneParams, x: f32, y: f32, yaw: f32) -> Self {
        PlaneState {
            pos: V3::new(x, y, p.rest_height),
            vel: V3::ZERO,
            rot: Quat::from_yaw(yaw),
            omega: V3::ZERO,
            engine: 0.0,
        }
    }

    /// Gövde eksenindeki hava hızı (rüzgâr yok)
    pub fn body_velocity(&self) -> V3 {
        self.rot.inverse_rotate(self.vel)
    }

    /// Hücum açısı (rad): gövde x ekseni ile hava hızı arasındaki dikey açı, burun yukarıda pozitif
    pub fn angle_of_attack(&self) -> f32 {
        let v = self.body_velocity();
        if v.length() < MIN_SURFACE_SPEED {
            return 0.0;
        }
        math::atan2(-v.z, v.x)
    }

    /// Yana kayma açısı (rad): bağıl rüzgâr sağdan geliyorsa pozitif
    pub fn sideslip(&self) -> f32 {
        let v = self.body_velocity();
        let speed = v.length();
        if speed < MIN_SURFACE_SPEED {
            return 0.0;
        }
        let s = (-v.y / speed).clamp(-1.0, 1.0);
        math::atan2(s, math::sqrt(1.0 - s * s))
    }
}

/// Bir alt adımın sonucu
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct StepInfo {
    /// Yere değen tekerlek sayısı
    pub wheels_on_ground: u8,
    /// Kuyruk pabucu yere sürtüyor
    pub tail_strike: bool,
    /// Ana kanat yüzeylerinden biri stall'da (havadayken anlamlı)
    pub stalled: bool,
    pub crash: Crash,
}

impl StepInfo {
    pub fn crashed(&self) -> bool {
        self.crash != Crash::None
    }
}

/// Bir uçağı `dt` saniye ilerletir. Eylemler [-1, 1]: irtifa dümeni, kanatçık, istikamet dümeni, gaz.
pub fn step_plane(p: &PlaneParams, dt: f32, s: &mut PlaneState, action: &[f32]) -> StepInfo {
    step_plane_ext(p, dt, s, action, V3::ZERO, 0.0)
}

/// `step_plane`, rüzgâr ve tekerlek freniyle. Rüzgâr (dünya ekseninde, m/s) yalnızca aerodinamiği
/// etkiler: yüzeyler uçağın havaya göre hızını görür, tekerlekler yere göre hızını. Fren (0..1) ana
/// tekerleklerin yuvarlanma direncine `brake_mu` kadar sürtünme ekler (burun tekerleği frenlenmez).
/// Rüzgâr sıfır ve fren 0 iken sonuç `step_plane`'inkiyle bit düzeyinde aynıdır.
pub fn step_plane_ext(p: &PlaneParams, dt: f32, s: &mut PlaneState, action: &[f32], wind: V3, brake: f32) -> StepInfo {
    let u = [
        action[0].clamp(-1.0, 1.0),
        action[1].clamp(-1.0, 1.0),
        action[2].clamp(-1.0, 1.0),
    ];
    let throttle = 0.5 * (action[3].clamp(-1.0, 1.0) + 1.0);
    let mut info = StepInfo::default();

    // Motor: gaz komutuna birinci dereceden yaklaşma
    let k = (dt / p.engine_tau).min(1.0);
    s.engine += (throttle - s.engine) * k;

    // Havaya göre hız (rüzgâr sıfırken yere göre hızın kendisi)
    let v_body = s.rot.inverse_rotate(s.vel.sub(wind));
    let mut force = V3::ZERO; // gövde ekseni
    let mut torque = V3::ZERO; // gövde ekseni

    // Yüzeyler
    let fwd = V3::new(1.0, 0.0, 0.0);
    for sf in &p.surfaces {
        let v_loc = v_body.add(s.omega.cross(sf.pos));
        let span = sf.span_axis();
        let v_p = v_loc.sub(span.scale(v_loc.dot(span)));
        let speed = v_p.length();
        if speed < MIN_SURFACE_SPEED {
            continue;
        }
        let alpha = math::atan2(-v_p.dot(sf.normal), v_p.dot(fwd));
        let alpha_eff = alpha
            + sf.incidence
            + sf.control[0] * u[0]
            + sf.control[1] * u[1]
            + sf.control[2] * u[2];
        if sf.normal.z > 0.5 && sf.area > 4.0 && alpha_eff.abs() > sf.stall_alpha {
            info.stalled = true;
        }
        let (cl, cd) = sf.coefficients(alpha_eff);
        let q = 0.5 * p.rho * speed * speed * sf.area;
        let inv = 1.0 / speed;
        let lift_dir = v_p.cross(span).scale(inv);
        let drag_dir = v_p.scale(-inv);
        let f = lift_dir.scale(cl * q).add(drag_dir.scale(cd * q));
        force = force.add(f);
        torque = torque.add(sf.pos.cross(f));
    }

    // İtki (gövde x ekseninde, ağırlık merkezinden) ve gövde sürüklemesi
    let thrust = s.engine * p.max_thrust * (1.0 - v_body.x.max(0.0) / p.prop_speed).max(0.0);
    force = force.add(V3::new(thrust, 0.0, 0.0));
    let speed = v_body.length();
    force = force.sub(v_body.scale(0.5 * p.rho * p.fuselage_cda * speed));

    // Dünya eksenine: aerodinamik + yerçekimi
    let mut f_world = s.rot.rotate(force).add(V3::new(0.0, 0.0, -p.mass * p.gravity));
    let mut t_world_extra = V3::ZERO;

    // İniş takımı
    for w in &p.wheels {
        let r_world = s.rot.rotate(w.pos);
        let pz = s.pos.z + r_world.z;
        if pz >= 0.0 {
            continue;
        }
        info.wheels_on_ground += 1;
        let v_c = s.vel.add(s.rot.rotate(s.omega.cross(w.pos)));
        if v_c.z < -p.max_sink && info.crash == Crash::None {
            info.crash = Crash::HardLanding;
        }
        let fn_ = (-p.gear_k * pz - p.gear_c * v_c.z).max(0.0);
        // Tekerleğin yuvarlanma yönü (burun tekerleği istikamet dümeniyle döner), yere izdüşümü
        let steer = if w.steer { p.max_steer * u[2] } else { 0.0 };
        let dir_b = V3::new(math::cos(steer), -math::sin(steer), 0.0);
        let dir_w = s.rot.rotate(dir_b);
        let h = math::sqrt(dir_w.x * dir_w.x + dir_w.y * dir_w.y).max(1e-6);
        let roll_dir = V3::new(dir_w.x / h, dir_w.y / h, 0.0);
        let side_dir = V3::new(-roll_dir.y, roll_dir.x, 0.0);
        let v_long = v_c.dot(roll_dir);
        let v_lat = v_c.dot(side_dir);
        let mu = if brake > 0.0 && !w.steer {
            p.rolling + brake.min(1.0) * p.brake_mu
        } else {
            p.rolling
        };
        let f_roll = -mu * fn_ * math::tanh(v_long / 0.5);
        let lim = p.tire_mu * fn_;
        let f_lat = (-p.tire_c * v_lat).clamp(-lim, lim);
        let f = V3::new(0.0, 0.0, fn_)
            .add(roll_dir.scale(f_roll))
            .add(side_dir.scale(f_lat));
        f_world = f_world.add(f);
        t_world_extra = t_world_extra.add(r_world.cross(f));
    }
    // Kuyruk pabucu: yay-sönümleyici ve kayma sürtünmesi (tekerlek gibi, ama yuvarlanmaz)
    for sk in &p.skids {
        let r_world = s.rot.rotate(*sk);
        let pz = s.pos.z + r_world.z;
        if pz >= 0.0 {
            continue;
        }
        info.tail_strike = true;
        let v_c = s.vel.add(s.rot.rotate(s.omega.cross(*sk)));
        let fn_ = (-p.gear_k * pz - p.gear_c * v_c.z).max(0.0);
        let vh = math::sqrt(v_c.x * v_c.x + v_c.y * v_c.y);
        let k = p.tire_mu * fn_ * math::tanh(vh / 0.5) / vh.max(1e-6);
        let f = V3::new(-v_c.x * k, -v_c.y * k, fn_);
        f_world = f_world.add(f);
        t_world_extra = t_world_extra.add(r_world.cross(f));
    }
    for (hp, kind) in &p.hard_points {
        if info.crash == Crash::None && s.pos.z + s.rot.rotate(*hp).z < 0.0 {
            info.crash = *kind;
        }
    }

    // Öteleme (yarı örtük Euler)
    s.vel = s.vel.add(f_world.scale(dt / p.mass));
    s.pos = s.pos.add(s.vel.scale(dt));

    // Dönme: I ω̇ = τ − ω × (I ω)
    let tau = torque.add(s.rot.inverse_rotate(t_world_extra));
    let i = p.inertia;
    let iw = V3::new(i.x * s.omega.x, i.y * s.omega.y, i.z * s.omega.z);
    let gyro = s.omega.cross(iw);
    let dw = tau.sub(gyro);
    s.omega = s.omega.add(V3::new(dw.x / i.x, dw.y / i.y, dw.z / i.z).scale(dt));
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
    info
}

#[cfg(test)]
mod tests {
    use super::*;

    const DT: f32 = 0.01;

    fn airborne(speed: f32, height: f32) -> PlaneState {
        PlaneState {
            pos: V3::new(0.0, 0.0, height),
            vel: V3::new(speed, 0.0, 0.0),
            rot: Quat::IDENTITY,
            omega: V3::ZERO,
            engine: 0.5,
        }
    }

    /// Basit otopilot: kanatları düz tutar, istenen yunuslama açısını izler.
    fn autopilot(s: &PlaneState, pitch_target: f32, throttle: f32) -> [f32; 4] {
        let roll = s.rot.roll();
        let pitch = s.rot.pitch();
        // Burun yukarı dönüş hızı −ω_y'dir (gövde y ekseni sola bakar)
        let elev = (6.0 * (pitch_target - pitch) + 1.0 * s.omega.y).clamp(-1.0, 1.0);
        let ail = (-2.0 * roll - 0.5 * s.omega.x).clamp(-1.0, 1.0);
        let rud = (1.0 * s.omega.z).clamp(-1.0, 1.0);
        [elev, ail, rud, throttle]
    }

    #[test]
    fn rests_on_its_gear() {
        let p = PlaneParams::trainer();
        let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
        let mut info = StepInfo::default();
        for _ in 0..500 {
            info = step_plane(&p, DT, &mut s, &[0.0, 0.0, 0.0, -1.0]);
        }
        assert_eq!(info.wheels_on_ground, 3);
        assert!(!info.crashed());
        assert!(s.pos.z > 0.85 && s.pos.z < 1.0, "yükseklik {}", s.pos.z);
        assert!(s.rot.pitch().abs() < 0.03, "yunuslama {}", s.rot.pitch());
        assert!(s.rot.roll().abs() < 1e-3);
        assert!(s.vel.length() < 0.01);
        assert!(s.pos.x.abs() < 0.05, "kayma {}", s.pos.x);
    }

    #[test]
    fn full_throttle_rolls_straight_and_fast() {
        let p = PlaneParams::trainer();
        let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
        for _ in 0..800 {
            let info = step_plane(&p, DT, &mut s, &[0.0, 0.0, 0.0, 1.0]);
            assert!(!info.crashed());
        }
        let speed = s.vel.length();
        assert!(speed > 20.0, "hız {speed}");
        assert!(s.pos.y.abs() < 0.5, "yana sapma {}", s.pos.y);
        assert!(s.pos.z < 1.5, "irtifa {}", s.pos.z);
    }

    #[test]
    fn autopilot_takes_off_and_climbs() {
        let p = PlaneParams::trainer();
        let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
        let mut liftoff_x = None;
        for k in 0..4000 {
            let speed = s.vel.length();
            let target = if speed > 27.0 { 0.14 } else { 0.0 };
            let a = autopilot(&s, target, 1.0);
            let info = step_plane(&p, DT, &mut s, &a);
            assert!(!info.crashed(), "kaza: adım {k}, durum {s:?}");
            if liftoff_x.is_none() && info.wheels_on_ground == 0 && s.pos.z > p.rest_height + 1.0 {
                liftoff_x = Some(s.pos.x);
            }
        }
        let lx = liftoff_x.expect("kalkamadı");
        assert!(lx > 80.0 && lx < 400.0, "kalkış koşusu {lx} m");
        assert!(s.pos.z > 60.0, "40 sn sonra irtifa {}", s.pos.z);
    }

    #[test]
    fn cruise_is_stable_without_input() {
        // Elle dokunmadan: uçak yatışa ya da dalışa geçmemeli (statik ve dinamik kararlılık)
        let p = PlaneParams::trainer();
        let mut s = airborne(45.0, 500.0);
        for _ in 0..3000 {
            let info = step_plane(&p, DT, &mut s, &[0.0, 0.0, 0.0, 0.0]);
            assert!(!info.crashed());
        }
        let speed = s.vel.length();
        assert!(speed > 30.0 && speed < 60.0, "hız {speed}");
        assert!(s.rot.roll().abs() < 0.2, "yatış {}", s.rot.roll());
        assert!(s.rot.pitch().abs() < 0.3, "yunuslama {}", s.rot.pitch());
        assert!(s.omega.length() < 0.1, "açısal hız {:?}", s.omega);
    }

    #[test]
    fn controls_have_the_documented_signs() {
        let p = PlaneParams::trainer();
        let run = |a: [f32; 4]| {
            let mut s = airborne(45.0, 500.0);
            for _ in 0..50 {
                step_plane(&p, DT, &mut s, &a);
            }
            s
        };
        let up = run([1.0, 0.0, 0.0, 0.0]);
        assert!(up.rot.pitch() > 0.05, "irtifa dümeni: {}", up.rot.pitch());
        let right = run([0.0, 1.0, 0.0, 0.0]);
        assert!(right.rot.roll() > 0.2, "kanatçık: {}", right.rot.roll());
        let yaw_right = run([0.0, 0.0, 1.0, 0.0]);
        assert!(yaw_right.rot.yaw() < -0.02, "istikamet dümeni: {}", yaw_right.rot.yaw());
    }

    #[test]
    fn pulling_hard_at_low_speed_stalls() {
        let p = PlaneParams::trainer();
        let mut s = airborne(32.0, 500.0);
        let mut stalled = false;
        for _ in 0..300 {
            stalled |= step_plane(&p, DT, &mut s, &[1.0, 0.0, 0.0, -1.0]).stalled;
        }
        assert!(stalled);
    }

    #[test]
    fn diving_into_the_ground_crashes() {
        let p = PlaneParams::trainer();
        let mut s = airborne(45.0, 30.0);
        let mut crashed = false;
        for _ in 0..1000 {
            crashed |= step_plane(&p, DT, &mut s, &[-1.0, 0.0, 0.0, 1.0]).crashed();
            if crashed {
                break;
            }
        }
        assert!(crashed);
    }

    #[test]
    fn stall_drops_lift() {
        let p = PlaneParams::trainer();
        let w = &p.surfaces[0];
        let (cl_pre, _) = w.coefficients(w.stall_alpha - 0.05);
        let (cl_post, cd_post) = w.coefficients(w.stall_alpha + 0.1);
        assert!(cl_pre > 1.0, "stall öncesi {cl_pre}");
        assert!(cl_post < 0.7 * cl_pre, "stall sonrası {cl_post}");
        assert!(cd_post > 0.1);
        // Simetri
        let (a, _) = w.coefficients(0.1);
        let (b, _) = w.coefficients(-0.1);
        assert!((a + b).abs() < 1e-6);
    }

    /// Uçağın karakteristiği (ayar için): `cargo test -p nnsim-physics --release characterize -- --ignored --nocapture`
    #[test]
    #[ignore]
    fn characterize() {
        let p = PlaneParams::trainer();
        // Duran uçak
        let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
        for _ in 0..500 {
            step_plane(&p, DT, &mut s, &[0.0, 0.0, 0.0, -1.0]);
        }
        println!("dururken: z {:.3} m, yunuslama {:.2}°, x kayması {:.4} m", s.pos.z, s.rot.pitch().to_degrees(), s.pos.x);
        // Kalkış
        let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
        let mut lift = None;
        let mut t27 = None;
        for k in 0..6000 {
            let speed = s.vel.length();
            if t27.is_none() && speed > 27.0 {
                t27 = Some((k as f32 * DT, s.pos.x));
            }
            let target = if speed > 27.0 { 0.14 } else { 0.0 };
            let a = autopilot(&s, target, 1.0);
            let info = step_plane(&p, DT, &mut s, &a);
            if lift.is_none() && info.wheels_on_ground == 0 && s.pos.z > p.rest_height + 0.5 {
                lift = Some((k as f32 * DT, s.pos.x, s.vel.length()));
            }
            if k % 500 == 0 {
                println!("  t {:>5.1} s │ x {:>7.1} │ z {:>6.1} │ V {:>5.1} │ α {:>5.1}° │ θ {:>5.1}° │ teker {}", k as f32 * DT, s.pos.x, s.pos.z, s.vel.length(), s.angle_of_attack().to_degrees(), s.rot.pitch().to_degrees(), info.wheels_on_ground);
            }
        }
        println!("27 m/s'ye: {:?}; kalkış (t, x, V): {:?}", t27, lift);
        // Tam irtifa dümeniyle burun kaldırma: burun tekerleği hangi hızda kalkıyor?
        let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
        for _ in 0..3000 {
            let info = step_plane(&p, DT, &mut s, &[1.0, 0.0, 0.0, 1.0]);
            if info.wheels_on_ground < 3 && s.rot.pitch() > 0.02 {
                println!("tam irtifa dümeninde burun tekerleği {:.1} m/s'de kalkıyor", s.vel.length());
                break;
            }
        }
        // Düz uçuşta en yüksek hız ve stall hızı: irtifayı koruyan otopilotla, farklı gazlarla
        for thr in [1.0f32, 0.0, -1.0] {
            let mut s = airborne(45.0, 1000.0);
            for _ in 0..6000 {
                // irtifa tutma: hedef yunuslama dikey hızla ayarlanır
                let target = (-0.02 * s.vel.z + 0.002 * (1000.0 - s.pos.z)).clamp(-0.2, 0.25);
                let a = autopilot(&s, target, thr);
                step_plane(&p, DT, &mut s, &a);
            }
            println!("gaz {thr:+}: düz uçuş hızı {:.1} m/s, α {:.1}°, irtifa {:.0} m", s.vel.length(), s.angle_of_attack().to_degrees(), s.pos.z);
        }
        // Eller serbest seyir
        let mut s = airborne(45.0, 1000.0);
        for _ in 0..6000 {
            step_plane(&p, DT, &mut s, &[0.0, 0.0, 0.0, 0.0]);
        }
        println!("eller serbest (yarım gaz) 60 sn: V {:.1} m/s, dikey hız {:.2} m/s, θ {:.1}°, yatış {:.1}°", s.vel.length(), s.vel.z, s.rot.pitch().to_degrees(), s.rot.roll().to_degrees());
        // Yuvarlanma hızı
        let mut s = airborne(45.0, 1000.0);
        for _ in 0..100 {
            step_plane(&p, DT, &mut s, &[0.0, 1.0, 0.0, 0.0]);
        }
        println!("tam kanatçık 1 sn: yatış {:.0}°, yuvarlanma hızı {:.0}°/s", s.rot.roll().to_degrees(), s.omega.x.to_degrees());
        // Stall hızı: gaz rölanti, burun yavaşça kalkar
        let mut s = airborne(40.0, 1000.0);
        for k in 0..3000 {
            let target = 0.05 + 0.0002 * k as f32;
            let a = autopilot(&s, target.min(0.6), -1.0);
            let info = step_plane(&p, DT, &mut s, &a);
            if info.stalled {
                println!("stall: V {:.1} m/s, α {:.1}°", s.vel.length(), s.angle_of_attack().to_degrees());
                break;
            }
        }
    }

    #[test]
    fn same_actions_same_state() {
        let p = PlaneParams::trainer();
        let run = || {
            let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.3);
            for k in 0..2000 {
                let t = k as f32 * DT;
                let a = [0.3 * math::sin(t), 0.2 * math::cos(1.3 * t), 0.1, 1.0];
                step_plane(&p, DT, &mut s, &a);
            }
            s
        };
        let (a, b) = (run(), run());
        assert_eq!(a.pos.x.to_bits(), b.pos.x.to_bits());
        assert_eq!(a.rot.w.to_bits(), b.rot.w.to_bits());
    }

    #[test]
    fn calm_ext_matches_step_plane_bit_for_bit() {
        let p = PlaneParams::trainer();
        let mut a = PlaneState::on_ground(&p, 0.0, 0.0, 0.2);
        let mut b = a;
        for k in 0..2000 {
            let t = k as f32 * DT;
            let act = [0.4 * math::sin(t), 0.2 * math::cos(0.7 * t), 0.1 * math::sin(1.9 * t), 1.0];
            let i1 = step_plane(&p, DT, &mut a, &act);
            let i2 = step_plane_ext(&p, DT, &mut b, &act, V3::ZERO, 0.0);
            assert_eq!(i1, i2);
        }
        for (x, y) in [(a.pos, b.pos), (a.vel, b.vel), (a.omega, b.omega)] {
            assert_eq!([x.x.to_bits(), x.y.to_bits(), x.z.to_bits()], [y.x.to_bits(), y.y.to_bits(), y.z.to_bits()]);
        }
        assert_eq!(a.rot.w.to_bits(), b.rot.w.to_bits());
    }

    #[test]
    fn brakes_stop_a_rolling_plane_sooner() {
        let p = PlaneParams::trainer();
        let roll = |brake: f32| {
            let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
            s.vel = V3::new(25.0, 0.0, 0.0);
            let mut k = 0;
            while s.vel.length() > 1.0 && k < 20_000 {
                step_plane_ext(&p, DT, &mut s, &[-0.2, 0.0, 0.0, -1.0], V3::ZERO, brake);
                k += 1;
            }
            s.pos.x
        };
        let free = roll(0.0);
        let braked = roll(1.0);
        assert!(braked < 140.0, "frenle {braked} m");
        assert!(free > 2.5 * braked, "frensiz {free} m, frenle {braked} m");
    }

    #[test]
    fn headwind_lifts_a_parked_plane_and_crosswind_yaws_it() {
        // Rüzgâr yalnızca aerodinamiği etkiler: karşıdan esen rüzgâr duran uçağın kanatlarına hava
        // akıtır, tekerleklerin yükü azalır (amortisörler açılır); yandan esen rüzgâr dikey kuyruğu
        // iter, burun rüzgâra döner (rüzgâr gülü etkisi).
        let p = PlaneParams::trainer();
        let settle = |wind: V3| {
            let mut s = PlaneState::on_ground(&p, 0.0, 0.0, 0.0);
            for _ in 0..800 {
                step_plane_ext(&p, DT, &mut s, &[0.0, 0.0, 0.0, -1.0], wind, 1.0);
            }
            s
        };
        let calm = settle(V3::ZERO);
        let head = settle(V3::new(-25.0, 0.0, 0.0));
        assert!(head.pos.z > calm.pos.z + 0.004, "sakin {} m, karşıdan rüzgâr {} m", calm.pos.z, head.pos.z);
        let mut s = airborne(40.0, 300.0);
        for _ in 0..150 {
            step_plane_ext(&p, DT, &mut s, &[0.0, 0.0, 0.0, 0.2], V3::new(0.0, -8.0, 0.0), 0.0);
        }
        // Rüzgâr −y yönüne esiyor, yani +y'den (soldan) geliyor: burun sola (+ sapma) döner
        assert!(s.rot.yaw() > 0.02, "sapma {}", s.rot.yaw());
    }
}
