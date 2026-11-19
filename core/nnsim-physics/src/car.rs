//! Araba modeli v0: kinematik bisiklet modeli + tutunma sınırı.
//!
//! Düzlemsel dinamik; 3D kabuk arabayı yere oturtur. Lastik tutunması aşılınca araba
//! istenen kadar dönemez ve kayarak hız kaybeder, bu yüzden virajdan önce yavaşlamak gerekir.
//! Yanal kaymayı ve lastik modelini içeren dinamik bisiklet modeli sonraki adımda gelecek.

use nnsim_core::math;

/// Araba ayarları. Araba türleri (go-kart, GT, ralli…) yalnızca farklı ayar setleridir.
#[derive(Clone, Debug)]
pub struct CarParams {
    /// Dingil mesafesi (m)
    pub wheelbase_m: f32,
    /// En büyük direksiyon açısı (radyan)
    pub max_steer_rad: f32,
    /// Tam gazdaki ivme (m/s²)
    pub engine_accel: f32,
    /// Tam frendeki yavaşlama (m/s²)
    pub brake_decel: f32,
    /// Hava direnci katsayısı (v² ile çarpılır)
    pub drag: f32,
    /// Yuvarlanma direnci katsayısı (v ile çarpılır)
    pub rolling: f32,
    /// Lastiklerin taşıyabileceği en büyük yanal ivme (m/s², yaklaşık μ·g)
    pub grip_accel: f32,
    /// Tamamen kayarken oluşan en büyük ek yavaşlama (m/s²)
    pub scrub_decel: f32,
    /// Arabanın yarı genişliği (m); duvar teması için
    pub half_width_m: f32,
}

impl Default for CarParams {
    fn default() -> Self {
        CarParams {
            wheelbase_m: 2.6,
            max_steer_rad: 30f32.to_radians(),
            engine_accel: 7.0,
            brake_decel: 14.0,
            drag: 7.0 / (32.0 * 32.0),
            rolling: 0.05,
            grip_accel: 9.0,
            scrub_decel: 6.0,
            half_width_m: 0.9,
        }
    }
}

impl CarParams {
    /// Son hız: tam gazda motor ivmesinin dirençlere eşit olduğu hız
    /// (drag·v² + rolling·v = engine_accel denkleminin pozitif kökü).
    pub fn top_speed(&self) -> f32 {
        let (a, b, c) = (self.drag, self.rolling, -self.engine_accel);
        (-b + math::sqrt(b * b - 4.0 * a * c)) / (2.0 * a)
    }
}

/// Bir arabanın durumu
#[derive(Clone, Copy, Debug, Default)]
pub struct CarState {
    pub x: f32,
    pub y: f32,
    pub heading: f32,
    pub v: f32,
}

/// Bir arabayı `dt` saniye ilerletir. Eylemler [-1, 1] aralığına kırpılır:
/// `steer` sola (+) / sağa (−) direksiyon, `throttle` gaz (+) / fren (−).
/// Dönüş değeri istenen yanal ivmedir (tutunma sınırı uygulanmadan önceki).
#[inline]
pub fn step_car(p: &CarParams, dt: f32, s: &mut CarState, steer: f32, throttle: f32) -> f32 {
    let steer = steer.clamp(-1.0, 1.0);
    let throttle = throttle.clamp(-1.0, 1.0);

    let mut accel = if throttle >= 0.0 {
        throttle * p.engine_accel
    } else {
        throttle * p.brake_decel
    };
    accel -= p.drag * s.v * s.v + p.rolling * s.v;

    let delta = steer * p.max_steer_rad;
    let mut yaw_rate = s.v / p.wheelbase_m * math::tan(delta);
    let lat = s.v * yaw_rate;
    let lat_abs = lat.abs();
    if lat_abs > p.grip_accel {
        // Tutunma aşıldı: dönüş sınırlanır, araba kayar ve hız kaybeder.
        let limit = p.grip_accel / s.v.max(0.1);
        yaw_rate = yaw_rate.clamp(-limit, limit);
        accel -= p.scrub_decel * (1.0 - p.grip_accel / lat_abs);
    }

    s.v = (s.v + accel * dt).max(0.0);
    s.heading = math::wrap_angle(s.heading + yaw_rate * dt);
    s.x += s.v * math::cos(s.heading) * dt;
    s.y += s.v * math::sin(s.heading) * dt;
    lat
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn full_throttle_approaches_top_speed() {
        let p = CarParams::default();
        let mut s = CarState::default();
        for _ in 0..(60 * 30) {
            step_car(&p, 1.0 / 30.0, &mut s, 0.0, 1.0);
        }
        let top = p.top_speed();
        assert!(s.v > 0.95 * top && s.v <= top + 0.01, "hız {} son hız {}", s.v, top);
        assert!(s.y.abs() < 1e-3, "düz giderken yana kaymamalı");
    }

    #[test]
    fn braking_stops_the_car() {
        let p = CarParams::default();
        let mut s = CarState {
            v: 20.0,
            ..Default::default()
        };
        for _ in 0..(5 * 30) {
            step_car(&p, 1.0 / 30.0, &mut s, 0.0, -1.0);
        }
        assert_eq!(s.v, 0.0);
    }

    #[test]
    fn grip_limits_turning_at_speed() {
        let p = CarParams::default();
        let dt = 1.0 / 30.0;
        let mut slow = CarState {
            v: 5.0,
            ..Default::default()
        };
        let mut fast = CarState {
            v: 30.0,
            ..Default::default()
        };
        step_car(&p, dt, &mut slow, 1.0, 0.0);
        step_car(&p, dt, &mut fast, 1.0, 0.0);
        let slow_yaw = slow.heading / dt;
        let fast_yaw = fast.heading / dt;
        // Hızlı araba yanal ivme sınırına takılır, yavaş olandan az döner ve hız kaybeder.
        assert!(fast_yaw * 30.0 <= p.grip_accel + 1e-3);
        assert!(fast_yaw < slow_yaw);
        assert!(fast.v < 30.0);
    }
}
