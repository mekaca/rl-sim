//! Quadcopter drone v0: 6 serbestlik dereceli rijit cisim, CTBR kontrolü.
//!
//! CTBR ("collective thrust and body rates"): ajan toplam itkiyi ve gövdenin üç eksendeki
//! dönüş hızını ister; gövdenin içindeki hız denetleyicisi istenen dönüş hızını birinci
//! dereceden bir gecikmeyle izler. Yarış droneları ve drone RL çalışmalarında yaygın olan,
//! öğrenmesi motor motor kontrolden kolay arayüz budur.
//!
//! Dünya ekseni: x, y yatay, z yukarı. Gövde ekseni: x ileri, y sol, z yukarı.

pub use crate::math3d::{Quat, V3};

#[derive(Clone, Debug)]
pub struct DroneParams {
    pub mass: f32,
    /// En büyük itki / ağırlık oranı
    pub thrust_to_weight: f32,
    /// En büyük dönüş hızı (rad/s)
    pub max_rate: f32,
    /// Hız denetleyicisinin zaman sabiti (s)
    pub rate_tau: f32,
    /// Doğrusal hava sürtünmesi katsayısı (1/s)
    pub drag: f32,
    pub gravity: f32,
}

impl Default for DroneParams {
    fn default() -> Self {
        DroneParams {
            mass: 0.8,
            thrust_to_weight: 3.0,
            max_rate: 5.0,
            rate_tau: 0.05,
            drag: 0.25,
            gravity: 9.81,
        }
    }
}

#[derive(Clone, Copy, Debug)]
pub struct DroneState {
    pub pos: V3,
    pub vel: V3,
    pub rot: Quat,
    /// Gövde ekseninde açısal hız
    pub omega: V3,
}

impl Default for DroneState {
    fn default() -> Self {
        DroneState {
            pos: V3::ZERO,
            vel: V3::ZERO,
            rot: Quat::IDENTITY,
            omega: V3::ZERO,
        }
    }
}

/// Bir drone'u `dt` saniye ilerletir. Eylemler [-1, 1]: itki, dönüş hızları (x, y, z).
#[inline]
pub fn step_drone(p: &DroneParams, dt: f32, s: &mut DroneState, action: &[f32]) {
    step_drone_wind(p, dt, s, action, V3::ZERO, 1.0);
}

/// Rüzgârlı adım: sürtünme drone'un havaya göre hızına etki eder (`wind` dünya ekseninde, m/s);
/// itki oranı `max_thrust` ile sınırlanır (pil bitince 0). Dönüş: kullanılan itki oranı (0–1).
/// Rüzgâr sıfır ve sınır 1 iken `step_drone` ile birebir aynı sonucu verir.
#[inline]
pub fn step_drone_wind(p: &DroneParams, dt: f32, s: &mut DroneState, action: &[f32], wind: V3, max_thrust: f32) -> f32 {
    let thrust_frac = (0.5 * (action[0].clamp(-1.0, 1.0) + 1.0)).min(max_thrust);
    let thrust = thrust_frac * p.thrust_to_weight * p.mass * p.gravity;
    let cmd = V3::new(
        action[1].clamp(-1.0, 1.0),
        action[2].clamp(-1.0, 1.0),
        action[3].clamp(-1.0, 1.0),
    )
    .scale(p.max_rate);
    // Hız denetleyicisi: istenen dönüş hızına birinci dereceden yaklaşma
    let k = (dt / p.rate_tau).min(1.0);
    s.omega = s.omega.add(cmd.sub(s.omega).scale(k));
    // Yönelim: q ← q ⊗ exp(ω dt / 2)
    let h = s.omega.scale(0.5 * dt);
    let dq = Quat {
        w: 1.0,
        x: h.x,
        y: h.y,
        z: h.z,
    };
    s.rot = s.rot.mul(dq).normalized();
    // Kuvvetler: itki (gövde z), yerçekimi, havaya göre hızla sürtünme
    let f_thrust = s.rot.rotate(V3::new(0.0, 0.0, thrust));
    let acc = f_thrust
        .scale(1.0 / p.mass)
        .add(V3::new(0.0, 0.0, -p.gravity))
        .sub(s.vel.sub(wind).scale(p.drag));
    s.vel = s.vel.add(acc.scale(dt));
    s.pos = s.pos.add(s.vel.scale(dt));
    thrust_frac
}

/// Havada asılı kalmak için gereken itki eylemi (itki kanalı)
pub fn hover_action(p: &DroneParams) -> f32 {
    2.0 / p.thrust_to_weight - 1.0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hover_keeps_altitude() {
        let p = DroneParams {
            drag: 0.0,
            ..Default::default()
        };
        let mut s = DroneState {
            pos: V3::new(0.0, 0.0, 2.0),
            ..Default::default()
        };
        let a = [hover_action(&p), 0.0, 0.0, 0.0];
        for _ in 0..500 {
            step_drone(&p, 0.01, &mut s, &a);
        }
        assert!((s.pos.z - 2.0).abs() < 1e-3, "yükseklik {}", s.pos.z);
    }

    #[test]
    fn zero_thrust_falls() {
        let p = DroneParams::default();
        let mut s = DroneState {
            pos: V3::new(0.0, 0.0, 10.0),
            ..Default::default()
        };
        for _ in 0..100 {
            step_drone(&p, 0.01, &mut s, &[-1.0, 0.0, 0.0, 0.0]);
        }
        assert!(s.pos.z < 6.0);
    }

    #[test]
    fn pitching_forward_moves_forward() {
        // Gövde y ekseninde pozitif dönüş burnu aşağı indirir; itki ileri iter.
        let p = DroneParams::default();
        let mut s = DroneState {
            pos: V3::new(0.0, 0.0, 5.0),
            ..Default::default()
        };
        for _ in 0..20 {
            step_drone(&p, 0.01, &mut s, &[0.0, 0.0, 1.0, 0.0]);
        }
        for _ in 0..100 {
            step_drone(&p, 0.01, &mut s, &[0.0, 0.0, 0.0, 0.0]);
        }
        assert!(s.pos.x > 0.5, "x {}", s.pos.x);
    }

    #[test]
    fn rotation_roundtrip() {
        let q = Quat::from_yaw(1.0).mul(Quat {
            w: 0.9,
            x: 0.3,
            y: 0.2,
            z: 0.1,
        }
        .normalized());
        let v = V3::new(0.3, -1.2, 2.0);
        let back = q.inverse_rotate(q.rotate(v));
        assert!(back.sub(v).length() < 1e-5);
    }
}
