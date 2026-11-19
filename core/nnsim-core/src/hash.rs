//! Determinizm testleri için durum özeti (FNV-1a, 64 bit).
//! Kayan noktalı sayılar bit düzeyinde özetlenir; tek bir bit farkı bile özeti değiştirir.

pub struct StateHasher {
    h: u64,
}

impl StateHasher {
    pub fn new() -> Self {
        StateHasher {
            h: 0xcbf2_9ce4_8422_2325,
        }
    }

    #[inline]
    pub fn write_u32(&mut self, v: u32) {
        for b in v.to_le_bytes() {
            self.h ^= b as u64;
            self.h = self.h.wrapping_mul(0x0000_0100_0000_01B3);
        }
    }

    #[inline]
    pub fn write_u64(&mut self, v: u64) {
        self.write_u32(v as u32);
        self.write_u32((v >> 32) as u32);
    }

    #[inline]
    pub fn write_f32(&mut self, v: f32) {
        self.write_u32(v.to_bits());
    }

    #[inline]
    pub fn write_bool(&mut self, v: bool) {
        self.write_u32(v as u32);
    }

    pub fn finish(&self) -> u64 {
        self.h
    }
}

impl Default for StateHasher {
    fn default() -> Self {
        Self::new()
    }
}
