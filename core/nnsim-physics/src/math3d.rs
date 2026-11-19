//! Üç boyutlu vektör ve dördey: drone ve uçak gibi 6 serbestlik dereceli gövdeler için.
//!
//! Dünya ekseni: x, y yatay, z yukarı. Gövde ekseni: x ileri, y sol, z yukarı.

use nnsim_core::math;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct V3 {
    pub x: f32,
    pub y: f32,
    pub z: f32,
}

impl V3 {
    pub const fn new(x: f32, y: f32, z: f32) -> Self {
        V3 { x, y, z }
    }
    pub const ZERO: V3 = V3::new(0.0, 0.0, 0.0);
    #[inline]
    pub fn add(self, o: V3) -> V3 {
        V3::new(self.x + o.x, self.y + o.y, self.z + o.z)
    }
    #[inline]
    pub fn sub(self, o: V3) -> V3 {
        V3::new(self.x - o.x, self.y - o.y, self.z - o.z)
    }
    #[inline]
    pub fn scale(self, k: f32) -> V3 {
        V3::new(self.x * k, self.y * k, self.z * k)
    }
    #[inline]
    pub fn dot(self, o: V3) -> f32 {
        self.x * o.x + self.y * o.y + self.z * o.z
    }
    #[inline]
    pub fn cross(self, o: V3) -> V3 {
        V3::new(
            self.y * o.z - self.z * o.y,
            self.z * o.x - self.x * o.z,
            self.x * o.y - self.y * o.x,
        )
    }
    #[inline]
    pub fn length(self) -> f32 {
        math::sqrt(self.dot(self))
    }
}

/// Birim dördey (w + xi + yj + zk): gövdeden dünyaya dönüş
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Quat {
    pub w: f32,
    pub x: f32,
    pub y: f32,
    pub z: f32,
}

impl Quat {
    pub const IDENTITY: Quat = Quat {
        w: 1.0,
        x: 0.0,
        y: 0.0,
        z: 0.0,
    };

    /// Dikey eksen etrafında dönüş (yön açısı)
    pub fn from_yaw(yaw: f32) -> Quat {
        Quat {
            w: math::cos(0.5 * yaw),
            x: 0.0,
            y: 0.0,
            z: math::sin(0.5 * yaw),
        }
    }

    #[inline]
    pub fn mul(self, o: Quat) -> Quat {
        Quat {
            w: self.w * o.w - self.x * o.x - self.y * o.y - self.z * o.z,
            x: self.w * o.x + self.x * o.w + self.y * o.z - self.z * o.y,
            y: self.w * o.y - self.x * o.z + self.y * o.w + self.z * o.x,
            z: self.w * o.z + self.x * o.y - self.y * o.x + self.z * o.w,
        }
    }

    #[inline]
    pub fn normalized(self) -> Quat {
        let n = math::sqrt(self.w * self.w + self.x * self.x + self.y * self.y + self.z * self.z);
        Quat {
            w: self.w / n,
            x: self.x / n,
            y: self.y / n,
            z: self.z / n,
        }
    }

    /// Gövde vektörünü dünyaya döndürür.
    #[inline]
    pub fn rotate(self, v: V3) -> V3 {
        let u = V3::new(self.x, self.y, self.z);
        let t = u.cross(v).scale(2.0);
        v.add(t.scale(self.w)).add(u.cross(t))
    }

    /// Dünya vektörünü gövdeye döndürür.
    #[inline]
    pub fn inverse_rotate(self, v: V3) -> V3 {
        Quat {
            w: self.w,
            x: -self.x,
            y: -self.y,
            z: -self.z,
        }
        .rotate(v)
    }

    /// Yön açısı (dünya z ekseni etrafında, görüntü için)
    pub fn yaw(self) -> f32 {
        let f = self.rotate(V3::new(1.0, 0.0, 0.0));
        math::atan2(f.y, f.x)
    }
}

impl Quat {
    /// Pozitif yön: sağa yatış (sağ kanat aşağı), radyan
    pub fn roll(self) -> f32 {
        let left = self.rotate(V3::new(0.0, 1.0, 0.0));
        let up = self.rotate(V3::new(0.0, 0.0, 1.0));
        math::atan2(left.z, up.z)
    }

    /// Pozitif yön: burun yukarı, radyan
    pub fn pitch(self) -> f32 {
        let f = self.rotate(V3::new(1.0, 0.0, 0.0));
        let z = f.z.clamp(-1.0, 1.0);
        math::atan2(z, math::sqrt(1.0 - z * z))
    }

    /// Birim `axis` ekseni etrafında `angle` radyanlık dönüş (sağ el kuralı)
    pub fn from_axis_angle(axis: V3, angle: f32) -> Quat {
        let s = math::sin(0.5 * angle);
        Quat {
            w: math::cos(0.5 * angle),
            x: axis.x * s,
            y: axis.y * s,
            z: axis.z * s,
        }
    }
}
