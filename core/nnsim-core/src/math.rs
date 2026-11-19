//! Deterministik matematik.
//!
//! Platformun matematik kütüphanesi (sin, cos, tanh…) işletim sistemine ve işlemciye
//! göre farklı sonuç verebilir. Puanlanan her yol bu fonksiyonları kullanır; hepsi
//! `libm` crate'inin saf Rust uygulamalarıdır ve her makinede aynı bitleri üretir.

pub const PI: f32 = core::f32::consts::PI;

#[inline]
pub fn sin(x: f32) -> f32 {
    libm::sinf(x)
}

#[inline]
pub fn cos(x: f32) -> f32 {
    libm::cosf(x)
}

#[inline]
pub fn tan(x: f32) -> f32 {
    libm::tanf(x)
}

#[inline]
pub fn tanh(x: f32) -> f32 {
    libm::tanhf(x)
}

#[inline]
pub fn atan2(y: f32, x: f32) -> f32 {
    libm::atan2f(y, x)
}

#[inline]
pub fn exp(x: f32) -> f32 {
    libm::expf(x)
}

#[inline]
pub fn ln(x: f32) -> f32 {
    libm::logf(x)
}

/// Karekök IEEE 754'te tam yuvarlanmış olarak tanımlıdır; her platformda aynı sonucu verir.
#[inline]
pub fn sqrt(x: f32) -> f32 {
    x.sqrt()
}

/// Açıyı [-π, π] aralığına getirir.
#[inline]
pub fn wrap_angle(mut a: f32) -> f32 {
    while a > PI {
        a -= 2.0 * PI;
    }
    while a < -PI {
        a += 2.0 * PI;
    }
    a
}
