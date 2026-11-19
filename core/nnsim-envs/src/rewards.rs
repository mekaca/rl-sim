//! Yerleşik ödüller. Ödül dili (DSL) gelene kadar Rust'ta yazılı; her biri ödül
//! dilindeki karşılığıyla birlikte belgelenir, çünkü Canlı Kod paneli bu metni gösterecek.

use nnsim_core::{FieldTable, RewardFn};

/// Pist boyunca ilerleme. "AI learns to drive" videolarındaki klasik ödül.
///
/// ```python
/// def reward(s):
///     return s.checkpoint_progress   # bu adımda pist boyunca kat edilen metre
/// ```
pub struct ProgressReward {
    idx: usize,
}

impl ProgressReward {
    pub fn new(fields: &FieldTable) -> Self {
        ProgressReward {
            idx: fields
                .index("checkpoint_progress")
                .expect("ortamda checkpoint_progress alanı yok"),
        }
    }
}

impl RewardFn for ProgressReward {
    fn name(&self) -> &str {
        "ilerleme"
    }

    fn compute(&mut self, fields: &FieldTable, out: &mut [f32]) {
        out.copy_from_slice(fields.get(self.idx));
    }
}

/// Hız ödülü. Bilerek kusurlu: hızı ödüllendirir ama yönü umursamaz.
/// Ödül hackleme senaryoları (ör. pistte daire çizmek) için tutuluyor.
///
/// ```python
/// def reward(s):
///     return s.forward_velocity * DT   # bu adımda gidilen yol, yönden bağımsız
/// ```
pub struct SpeedReward {
    idx: usize,
    dt: f32,
}

impl SpeedReward {
    pub fn new(fields: &FieldTable, dt: f32) -> Self {
        SpeedReward {
            idx: fields
                .index("forward_velocity")
                .expect("ortamda forward_velocity alanı yok"),
            dt,
        }
    }
}

impl RewardFn for SpeedReward {
    fn name(&self) -> &str {
        "hız"
    }

    fn compute(&mut self, fields: &FieldTable, out: &mut [f32]) {
        for (o, v) in out.iter_mut().zip(fields.get(self.idx)) {
            *o = v * self.dt;
        }
    }
}
