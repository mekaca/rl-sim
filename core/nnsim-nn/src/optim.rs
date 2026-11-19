//! Eniyileyiciler: Adam ve gradyan normu kırpma.

use nnsim_core::math;

/// Adam (Kingma ve Ba, 2015), yanlılık düzeltmeli.
#[derive(Clone, Debug)]
pub struct Adam {
    pub lr: f32,
    pub beta1: f32,
    pub beta2: f32,
    pub eps: f32,
    m: Vec<f32>,
    v: Vec<f32>,
    t: u32,
}

impl Adam {
    pub fn new(n: usize, lr: f32) -> Self {
        Adam {
            lr,
            beta1: 0.9,
            beta2: 0.999,
            eps: 1e-5,
            m: vec![0.0; n],
            v: vec![0.0; n],
            t: 0,
        }
    }

    /// Parametreleri gradyanın tersi yönünde bir adım günceller.
    pub fn step(&mut self, params: &mut [f32], grad: &[f32]) {
        assert_eq!(params.len(), self.m.len());
        assert_eq!(grad.len(), self.m.len());
        self.t += 1;
        let bc1 = 1.0 - libm::powf(self.beta1, self.t as f32);
        let bc2 = 1.0 - libm::powf(self.beta2, self.t as f32);
        let step = self.lr / bc1;
        let inv_sqrt_bc2 = 1.0 / math::sqrt(bc2);
        for i in 0..params.len() {
            let g = grad[i];
            self.m[i] = self.beta1 * self.m[i] + (1.0 - self.beta1) * g;
            self.v[i] = self.beta2 * self.v[i] + (1.0 - self.beta2) * g * g;
            let denom = math::sqrt(self.v[i]) * inv_sqrt_bc2 + self.eps;
            params[i] -= step * self.m[i] / denom;
        }
    }
}

/// Gradyanın toplam (L2) normunu `max_norm` ile sınırlar; kırpmadan önceki normu döndürür.
pub fn clip_grad_norm(grad: &mut [f32], max_norm: f32) -> f32 {
    let norm = math::sqrt(grad.iter().map(|g| g * g).sum::<f32>());
    if norm > max_norm && norm > 0.0 {
        let k = max_norm / (norm + 1e-6);
        for g in grad.iter_mut() {
            *g *= k;
        }
    }
    norm
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn adam_minimizes_a_quadratic() {
        // f(x) = Σ (x_i − i)²
        let mut x = vec![0.0f32; 4];
        let mut opt = Adam::new(4, 0.1);
        for _ in 0..500 {
            let g: Vec<f32> = x.iter().enumerate().map(|(i, &xi)| 2.0 * (xi - i as f32)).collect();
            opt.step(&mut x, &g);
        }
        for (i, xi) in x.iter().enumerate() {
            assert!((xi - i as f32).abs() < 0.05, "x[{i}] = {xi}");
        }
    }

    #[test]
    fn clipping_limits_the_norm() {
        let mut g = vec![3.0, 4.0];
        let n = clip_grad_norm(&mut g, 1.0);
        assert!((n - 5.0).abs() < 1e-6);
        assert!((math::sqrt(g[0] * g[0] + g[1] * g[1]) - 1.0).abs() < 1e-3);
    }
}
