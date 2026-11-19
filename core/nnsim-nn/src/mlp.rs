//! Tam bağlantılı (çok katmanlı) sinir ağı: ileri geçiş, toplu ileri geçiş ve geri yayılım.

use nnsim_core::{math, Rng};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Activation {
    Tanh,
    Relu,
    /// Etkinleştirme yok (çıkış katmanında değer tahmini ve olasılık dağılımı için)
    Linear,
}

impl Activation {
    #[inline]
    pub fn apply(self, x: f32) -> f32 {
        match self {
            Activation::Tanh => math::tanh(x),
            Activation::Relu => x.max(0.0),
            Activation::Linear => x,
        }
    }

    /// Türev, etkinleştirmenin **çıkışı** cinsinden (tanh için 1 − a²)
    #[inline]
    pub fn grad_from_output(self, a: f32) -> f32 {
        match self {
            Activation::Tanh => 1.0 - a * a,
            Activation::Relu => {
                if a > 0.0 {
                    1.0
                } else {
                    0.0
                }
            }
            Activation::Linear => 1.0,
        }
    }

    /// PyTorch'taki karşılığı (Canlı Kod'un beyin paneli için)
    pub fn torch_name(self) -> Option<&'static str> {
        match self {
            Activation::Tanh => Some("Tanh()"),
            Activation::Relu => Some("ReLU()"),
            Activation::Linear => None,
        }
    }
}

/// Tam bağlantılı ağ.
///
/// Parametre düzeni katman katman: önce ağırlıklar (çıkış × giriş, satır öncelikli), sonra
/// sapmalar. `new` ile kurulan ağın çıkışında tanh vardır (eylemler [-1, 1] aralığında kalır);
/// `with_output` ile çıkış etkinleştirmesi seçilebilir.
#[derive(Clone, Debug)]
pub struct Mlp {
    sizes: Vec<usize>,
    hidden_act: Activation,
    out_act: Activation,
}

/// Toplu ileri geçişin geri yayılım için sakladığı katman çıktıları
#[derive(Clone, Debug, Default)]
pub struct Cache {
    /// `acts[0]` giriş, `acts[l + 1]` l. katmanın çıktısı; her biri `toplu boyut × genişlik`
    pub acts: Vec<Vec<f32>>,
    deltas: Vec<Vec<f32>>,
    /// Ağırlıkların devriği (giriş × çıkış): iç döngü bitişik bellekte çalışsın diye
    wt: Vec<f32>,
}

impl Mlp {
    /// `sizes`: [giriş, gizli…, çıkış]; çıkışta tanh
    pub fn new(sizes: &[usize], hidden_act: Activation) -> Self {
        Self::with_output(sizes, hidden_act, Activation::Tanh)
    }

    pub fn with_output(sizes: &[usize], hidden_act: Activation, out_act: Activation) -> Self {
        assert!(sizes.len() >= 2, "en az giriş ve çıkış katmanı gerekli");
        assert!(sizes.iter().all(|&s| s > 0));
        Mlp {
            sizes: sizes.to_vec(),
            hidden_act,
            out_act,
        }
    }

    pub fn sizes(&self) -> &[usize] {
        &self.sizes
    }

    pub fn input_dim(&self) -> usize {
        self.sizes[0]
    }

    pub fn output_dim(&self) -> usize {
        *self.sizes.last().unwrap()
    }

    pub fn param_count(&self) -> usize {
        self.sizes.windows(2).map(|w| w[0] * w[1] + w[1]).sum()
    }

    /// `forward` için gereken geçici bellek uzunluğu
    pub fn scratch_len(&self) -> usize {
        2 * self.sizes.iter().copied().max().unwrap()
    }

    fn layer_act(&self, layer: usize) -> Activation {
        if layer == self.sizes.len() - 2 {
            self.out_act
        } else {
            self.hidden_act
        }
    }

    /// Ağırlıkları N(0, 1/giriş) dağılımıyla, sapmaları sıfırla başlatır.
    pub fn init(&self, rng: &mut Rng, params: &mut [f32]) {
        self.init_scaled(rng, params, 1.0, 1.0);
    }

    /// Ağırlıkları N(0, kazanç²/giriş) ile başlatır; son katman ayrı kazançla.
    /// PPO'da politika çıkışı küçük (0,01), değer çıkışı 1 kazançla başlatılır.
    pub fn init_scaled(&self, rng: &mut Rng, params: &mut [f32], hidden_gain: f32, out_gain: f32) {
        assert_eq!(params.len(), self.param_count());
        let last = self.sizes.len() - 2;
        let mut off = 0;
        for (l, w) in self.sizes.windows(2).enumerate() {
            let (fan_in, fan_out) = (w[0], w[1]);
            let gain = if l == last { out_gain } else { hidden_gain };
            let std = gain / math::sqrt(fan_in as f32);
            for p in &mut params[off..off + fan_in * fan_out] {
                *p = rng.normal() * std;
            }
            off += fan_in * fan_out;
            for p in &mut params[off..off + fan_out] {
                *p = 0.0;
            }
            off += fan_out;
        }
    }

    /// Tek bir ağın ileri geçişi. Toplama sırası sabit olduğu için sonuç her makinede aynıdır.
    /// `scratch` en az `scratch_len()` uzunluğunda olmalıdır.
    pub fn forward(&self, params: &[f32], input: &[f32], scratch: &mut [f32], out: &mut [f32]) {
        debug_assert_eq!(params.len(), self.param_count());
        debug_assert_eq!(input.len(), self.input_dim());
        let maxw = scratch.len() / 2;
        let (buf_a, buf_b) = scratch.split_at_mut(maxw);
        let mut src: &mut [f32] = buf_a;
        let mut dst: &mut [f32] = buf_b;
        src[..input.len()].copy_from_slice(input);
        let mut off = 0;
        let mut cur = input.len();
        for (l, w) in self.sizes.windows(2).enumerate() {
            let (fan_in, fan_out) = (w[0], w[1]);
            let weights = &params[off..off + fan_in * fan_out];
            let bias = &params[off + fan_in * fan_out..off + fan_in * fan_out + fan_out];
            let act = self.layer_act(l);
            for j in 0..fan_out {
                let row = &weights[j * fan_in..(j + 1) * fan_in];
                let mut sum = bias[j];
                for k in 0..fan_in {
                    sum += row[k] * src[k];
                }
                dst[j] = act.apply(sum);
            }
            off += fan_in * fan_out + fan_out;
            cur = fan_out;
            std::mem::swap(&mut src, &mut dst);
        }
        out[..cur].copy_from_slice(&src[..cur]);
    }

    /// İleri geçişi tüm katman çıktılarını kaydederek yapar (Canlı Kod'un beyin paneli için).
    /// İlk eleman girişin kendisidir.
    pub fn forward_trace(&self, params: &[f32], input: &[f32]) -> Vec<Vec<f32>> {
        let mut cache = Cache::default();
        self.forward_batch(params, input, 1, &mut cache);
        cache.acts
    }

    /// `batch` örneklik toplu ileri geçiş; çıktı `cache.acts.last()` içindedir.
    ///
    /// Ağırlıklar önce devrilir; böylece her örnek için çıkış satırına "ağırlık sütunu × giriş"
    /// eklenir ve iç döngü vektörleşir. Her çıkışın toplama sırası (önce sapma, sonra k = 0, 1, …)
    /// tekli `forward` ile aynıdır; iki yol bit düzeyinde aynı sonucu verir.
    pub fn forward_batch(&self, params: &[f32], input: &[f32], batch: usize, cache: &mut Cache) {
        debug_assert_eq!(input.len(), batch * self.input_dim());
        let nl = self.sizes.len();
        cache.acts.resize(nl, Vec::new());
        cache.acts[0].clear();
        cache.acts[0].extend_from_slice(input);
        let mut off = 0;
        for (l, w) in self.sizes.windows(2).enumerate() {
            let (fan_in, fan_out) = (w[0], w[1]);
            let act = self.layer_act(l);
            let weights = &params[off..off + fan_in * fan_out];
            let bias = &params[off + fan_in * fan_out..off + fan_in * fan_out + fan_out];
            cache.wt.clear();
            cache.wt.resize(fan_in * fan_out, 0.0);
            for j in 0..fan_out {
                let row = &weights[j * fan_in..(j + 1) * fan_in];
                for (k, &wjk) in row.iter().enumerate() {
                    cache.wt[k * fan_out + j] = wjk;
                }
            }
            let (prev, next) = cache.acts.split_at_mut(l + 1);
            let a = &prev[l];
            let z = &mut next[0];
            z.resize(batch * fan_out, 0.0);
            for b in 0..batch {
                let x = &a[b * fan_in..(b + 1) * fan_in];
                let zr = &mut z[b * fan_out..(b + 1) * fan_out];
                zr.copy_from_slice(bias);
                for (k, &xk) in x.iter().enumerate() {
                    let wcol = &cache.wt[k * fan_out..(k + 1) * fan_out];
                    for (zj, &wkj) in zr.iter_mut().zip(wcol) {
                        *zj += wkj * xk;
                    }
                }
                for zj in zr.iter_mut() {
                    *zj = act.apply(*zj);
                }
            }
            off += fan_in * fan_out + fan_out;
        }
    }

    /// Geri yayılım: `dout` (toplu boyut × çıkış) kaybın çıkışa göre türevi. Parametre
    /// gradyanları `grad`'a **eklenir**. Önce `forward_batch` aynı girişle çağrılmış olmalı.
    pub fn backward_batch(
        &self,
        params: &[f32],
        cache: &mut Cache,
        batch: usize,
        dout: &[f32],
        grad: &mut [f32],
    ) {
        let nl = self.sizes.len();
        debug_assert_eq!(dout.len(), batch * self.output_dim());
        debug_assert_eq!(grad.len(), self.param_count());
        cache.deltas.resize(nl, Vec::new());
        cache.deltas[nl - 1].clear();
        cache.deltas[nl - 1].extend_from_slice(dout);

        // Katmanların parametre başlangıçları
        let mut offs = Vec::with_capacity(nl - 1);
        let mut off = 0;
        for w in self.sizes.windows(2) {
            offs.push(off);
            off += w[0] * w[1] + w[1];
        }

        for l in (0..nl - 1).rev() {
            let (fan_in, fan_out) = (self.sizes[l], self.sizes[l + 1]);
            let act = self.layer_act(l);
            let off = offs[l];
            let weights = &params[off..off + fan_in * fan_out];
            // dZ = dA ⊙ f'(Z)  (f' çıkış cinsinden)
            let mut dz = std::mem::take(&mut cache.deltas[l + 1]);
            let a_out = &cache.acts[l + 1];
            for (d, &a) in dz.iter_mut().zip(a_out.iter()) {
                *d *= act.grad_from_output(a);
            }
            let a_in = &cache.acts[l];
            {
                let (gw, gb) = grad[off..off + fan_in * fan_out + fan_out].split_at_mut(fan_in * fan_out);
                for b in 0..batch {
                    let x = &a_in[b * fan_in..(b + 1) * fan_in];
                    for j in 0..fan_out {
                        let g = dz[b * fan_out + j];
                        if g == 0.0 {
                            continue;
                        }
                        gb[j] += g;
                        let row = &mut gw[j * fan_in..(j + 1) * fan_in];
                        for (r, &xk) in row.iter_mut().zip(x) {
                            *r += g * xk;
                        }
                    }
                }
            }
            if l > 0 {
                let mut dprev = std::mem::take(&mut cache.deltas[l]);
                dprev.clear();
                dprev.resize(batch * fan_in, 0.0);
                for b in 0..batch {
                    let dp = &mut dprev[b * fan_in..(b + 1) * fan_in];
                    for j in 0..fan_out {
                        let g = dz[b * fan_out + j];
                        if g == 0.0 {
                            continue;
                        }
                        let row = &weights[j * fan_in..(j + 1) * fan_in];
                        for (d, &w) in dp.iter_mut().zip(row) {
                            *d += w * g;
                        }
                    }
                }
                cache.deltas[l] = dprev;
            }
            cache.deltas[l + 1] = dz;
        }
    }

    /// PyTorch benzeri görünüm: Canlı Kod'un beyin panelinde gösterilecek metin.
    pub fn describe(&self) -> String {
        self.describe_named("brain")
    }

    pub fn describe_named(&self, name: &str) -> String {
        let mut s = format!("{name} = Sequential(\n");
        for (l, w) in self.sizes.windows(2).enumerate() {
            match self.layer_act(l).torch_name() {
                Some(a) => s.push_str(&format!("    Linear({}, {}), {},\n", w[0], w[1], a)),
                None => s.push_str(&format!("    Linear({}, {}),\n", w[0], w[1])),
            }
        }
        s.push(')');
        s
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn param_count_is_weights_plus_biases() {
        let m = Mlp::new(&[3, 4, 2], Activation::Tanh);
        assert_eq!(m.param_count(), 3 * 4 + 4 + 4 * 2 + 2);
    }

    #[test]
    fn forward_matches_hand_computation() {
        // 2 giriş → 1 gizli (ReLU) → 1 çıkış (tanh)
        let m = Mlp::new(&[2, 1, 1], Activation::Relu);
        let params = [0.5, -1.0, 0.25, 2.0, -0.5];
        let input = [2.0, 0.5];
        let h = (0.5f32 * 2.0 - 1.0 * 0.5 + 0.25).max(0.0); // 0.75
        let expected = math::tanh(2.0 * h - 0.5);
        let mut scratch = vec![0.0; m.scratch_len()];
        let mut out = [0.0];
        m.forward(&params, &input, &mut scratch, &mut out);
        assert_eq!(out[0], expected);
        let trace = m.forward_trace(&params, &input);
        assert_eq!(trace[1][0], h);
        assert_eq!(trace[2][0], expected);
    }

    #[test]
    fn batch_forward_matches_single_forward() {
        let m = Mlp::with_output(&[3, 5, 4, 2], Activation::Tanh, Activation::Linear);
        let mut rng = Rng::new(3);
        let mut params = vec![0.0; m.param_count()];
        m.init(&mut rng, &mut params);
        let input: Vec<f32> = (0..12).map(|i| (i as f32 * 0.37).sin()).collect();
        let mut cache = Cache::default();
        m.forward_batch(&params, &input, 4, &mut cache);
        let mut scratch = vec![0.0; m.scratch_len()];
        for b in 0..4 {
            let mut out = [0.0; 2];
            m.forward(&params, &input[b * 3..(b + 1) * 3], &mut scratch, &mut out);
            assert_eq!(&cache.acts[3][b * 2..(b + 1) * 2], &out);
        }
    }

    /// Analitik gradyan, sonlu farklarla bulunan gradyana uymalı.
    #[test]
    fn gradients_match_finite_differences() {
        for (hidden, out_act) in [
            (Activation::Tanh, Activation::Linear),
            (Activation::Tanh, Activation::Tanh),
            (Activation::Relu, Activation::Linear),
        ] {
            let m = Mlp::with_output(&[3, 6, 5, 2], hidden, out_act);
            let mut rng = Rng::new(11);
            let mut params = vec![0.0; m.param_count()];
            m.init(&mut rng, &mut params);
            let batch = 4;
            let input: Vec<f32> = (0..batch * 3).map(|_| rng.range(-1.0, 1.0)).collect();
            let target: Vec<f32> = (0..batch * 2).map(|_| rng.range(-1.0, 1.0)).collect();
            // kayıp = 0,5 · Σ (çıkış − hedef)²
            let loss = |p: &[f32]| -> f64 {
                let mut c = Cache::default();
                m.forward_batch(p, &input, batch, &mut c);
                c.acts.last().unwrap().iter().zip(&target).map(|(o, t)| 0.5 * ((o - t) as f64).powi(2)).sum()
            };
            let mut cache = Cache::default();
            m.forward_batch(&params, &input, batch, &mut cache);
            let dout: Vec<f32> = cache.acts.last().unwrap().iter().zip(&target).map(|(o, t)| o - t).collect();
            let mut grad = vec![0.0; m.param_count()];
            m.backward_batch(&params, &mut cache, batch, &dout, &mut grad);

            let eps = 3e-3f32;
            let mut errs = Vec::new();
            for i in 0..params.len() {
                let mut p = params.clone();
                p[i] += eps;
                let up = loss(&p);
                p[i] -= 2.0 * eps;
                let down = loss(&p);
                let numeric = (up - down) / (2.0 * eps as f64);
                errs.push((numeric - grad[i] as f64).abs() / (numeric.abs() + grad[i].abs() as f64 + 1e-3));
            }
            errs.sort_by(|a, b| a.partial_cmp(b).unwrap());
            // ReLU'nun kırılma noktası sonlu farkı birkaç parametrede bozabilir; o yüzden %95'lik dilime bakılır.
            let p95 = errs[(errs.len() as f64 * 0.95) as usize];
            let worst = *errs.last().unwrap();
            if hidden == Activation::Relu {
                assert!(p95 < 0.03, "{hidden:?}/{out_act:?}: %95 göreli hata {p95}");
            } else {
                assert!(worst < 0.03, "{hidden:?}/{out_act:?}: en kötü göreli hata {worst}");
            }
        }
    }

    #[test]
    fn describe_looks_like_pytorch() {
        let m = Mlp::new(&[11, 16, 16, 2], Activation::Tanh);
        let d = m.describe();
        assert!(d.contains("Linear(11, 16), Tanh()"));
        assert!(d.contains("Linear(16, 2), Tanh()"));
        let v = Mlp::with_output(&[4, 64, 1], Activation::Tanh, Activation::Linear);
        assert!(v.describe_named("critic").contains("Linear(64, 1),\n"));
    }
}
