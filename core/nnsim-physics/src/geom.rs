//! 2D geometri yardımcıları.

use nnsim_core::math;

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct V2 {
    pub x: f32,
    pub y: f32,
}

impl V2 {
    pub const fn new(x: f32, y: f32) -> Self {
        V2 { x, y }
    }

    #[inline]
    pub fn add(self, o: V2) -> V2 {
        V2::new(self.x + o.x, self.y + o.y)
    }

    #[inline]
    pub fn sub(self, o: V2) -> V2 {
        V2::new(self.x - o.x, self.y - o.y)
    }

    #[inline]
    pub fn scale(self, k: f32) -> V2 {
        V2::new(self.x * k, self.y * k)
    }

    #[inline]
    pub fn dot(self, o: V2) -> f32 {
        self.x * o.x + self.y * o.y
    }

    /// 2D çapraz çarpım (z bileşeni). Pozitifse `o`, `self`'in solundadır.
    #[inline]
    pub fn cross(self, o: V2) -> f32 {
        self.x * o.y - self.y * o.x
    }

    #[inline]
    pub fn length(self) -> f32 {
        math::sqrt(self.dot(self))
    }

    #[inline]
    pub fn normalized(self) -> V2 {
        let l = self.length();
        if l > 0.0 {
            self.scale(1.0 / l)
        } else {
            V2::new(1.0, 0.0)
        }
    }

    /// Sola dik vektör
    #[inline]
    pub fn perp_left(self) -> V2 {
        V2::new(-self.y, self.x)
    }
}

/// Işın–doğru parçası kesişimi. Işın `o + t·d` (t ≥ 0, `d` birim vektör), parça `a → b`.
/// Kesişme varsa ışın boyunca uzaklığı döndürür.
#[inline]
pub fn ray_segment(o: V2, d: V2, a: V2, b: V2) -> Option<f32> {
    let e = b.sub(a);
    let denom = d.cross(e);
    if denom.abs() < 1e-9 {
        return None;
    }
    let ao = a.sub(o);
    let t = ao.cross(e) / denom;
    let u = ao.cross(d) / denom;
    if t >= 0.0 && (0.0..=1.0).contains(&u) {
        Some(t)
    } else {
        None
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ray_hits_wall_in_front() {
        let t = ray_segment(
            V2::new(0.0, 0.0),
            V2::new(1.0, 0.0),
            V2::new(5.0, -1.0),
            V2::new(5.0, 1.0),
        );
        assert!((t.unwrap() - 5.0).abs() < 1e-6);
    }

    #[test]
    fn ray_misses_wall_behind_and_beside() {
        let o = V2::new(0.0, 0.0);
        let d = V2::new(1.0, 0.0);
        assert!(ray_segment(o, d, V2::new(-5.0, -1.0), V2::new(-5.0, 1.0)).is_none());
        assert!(ray_segment(o, d, V2::new(5.0, 2.0), V2::new(5.0, 3.0)).is_none());
    }
}
