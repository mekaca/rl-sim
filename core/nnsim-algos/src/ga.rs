//! Genetik algoritma (varsayılan öğrenme motoru).
//!
//! Popülasyondaki her birey bir ağırlık vektörüdür. Her nesilde bireyler toplam ödüle göre
//! sıralanır; en iyi `elite` birey aynen korunur, kalanlar en iyi kesimden seçilen
//! ebeveynlerin Gauss gürültüsüyle değiştirilmiş kopyaları olur. Seçim yalnızca sıralamaya
//! baktığı için oyuncu ödülü nasıl ölçeklerse ölçeklesin aynı sonucu verir.

use nnsim_core::Rng;

#[derive(Clone, Debug)]
pub struct GaConfig {
    pub population: usize,
    /// Değişmeden aktarılan en iyi birey sayısı
    pub elite: usize,
    /// Ebeveyn olarak seçilebilecek en iyi kesim (0–1)
    pub parent_frac: f32,
    /// Mutasyon gürültüsünün standart sapması
    pub mutation_std: f32,
    pub seed: u64,
}

impl Default for GaConfig {
    fn default() -> Self {
        GaConfig {
            population: 200,
            elite: 10,
            parent_frac: 0.2,
            mutation_std: 0.1,
            seed: 1,
        }
    }
}

pub struct Ga {
    cfg: GaConfig,
    dim: usize,
    genomes: Vec<f32>,
    generation: u32,
}

impl Ga {
    /// `init` her bireyin başlangıç ağırlıklarını yazar; her birey kendi rastgele akışını alır.
    pub fn new(cfg: GaConfig, dim: usize, mut init: impl FnMut(&mut Rng, &mut [f32])) -> Self {
        assert!(cfg.population > 0 && dim > 0);
        assert!(cfg.elite < cfg.population, "elit sayısı popülasyondan küçük olmalı");
        let mut genomes = vec![0.0; cfg.population * dim];
        for i in 0..cfg.population {
            let mut rng = Rng::derive(cfg.seed, 0x1000_0000 + i as u64);
            init(&mut rng, &mut genomes[i * dim..(i + 1) * dim]);
        }
        Ga {
            cfg,
            dim,
            genomes,
            generation: 0,
        }
    }

    pub fn config(&self) -> &GaConfig {
        &self.cfg
    }

    pub fn dim(&self) -> usize {
        self.dim
    }

    pub fn generation(&self) -> u32 {
        self.generation
    }

    pub fn genomes(&self) -> &[f32] {
        &self.genomes
    }

    pub fn genome(&self, i: usize) -> &[f32] {
        &self.genomes[i * self.dim..(i + 1) * self.dim]
    }

    /// Bireyleri uygunluğa göre en iyiden kötüye sıralar. Eşitlikte küçük dizin önce gelir,
    /// NaN en kötü sayılır; böylece sıralama her makinede aynıdır.
    pub fn rank(fitness: &[f32]) -> Vec<usize> {
        let key = |i: usize| {
            if fitness[i].is_nan() {
                f32::NEG_INFINITY
            } else {
                fitness[i]
            }
        };
        let mut order: Vec<usize> = (0..fitness.len()).collect();
        order.sort_by(|&a, &b| key(b).partial_cmp(&key(a)).unwrap().then(a.cmp(&b)));
        order
    }

    /// Yeni nesli üretir ve bu neslin sıralamasını (en iyiden kötüye) döndürür.
    pub fn evolve(&mut self, fitness: &[f32]) -> Vec<usize> {
        let p = self.cfg.population;
        let d = self.dim;
        assert_eq!(fitness.len(), p);
        let order = Self::rank(fitness);
        let n_parents = ((p as f32 * self.cfg.parent_frac).round() as usize).clamp(1, p);

        let mut next = vec![0.0; p * d];
        for (e, &src) in order.iter().take(self.cfg.elite).enumerate() {
            next[e * d..(e + 1) * d].copy_from_slice(&self.genomes[src * d..(src + 1) * d]);
        }
        let mut rng = Rng::derive(self.cfg.seed, self.generation as u64 + 1);
        let std = self.cfg.mutation_std;
        for c in self.cfg.elite..p {
            let parent = order[rng.below(n_parents)];
            let src = &self.genomes[parent * d..(parent + 1) * d];
            let dst = &mut next[c * d..(c + 1) * d];
            for k in 0..d {
                dst[k] = src[k] + std * rng.normal();
            }
        }
        self.genomes = next;
        self.generation += 1;
        order
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ga(seed: u64) -> Ga {
        let cfg = GaConfig {
            population: 20,
            elite: 2,
            parent_frac: 0.25,
            mutation_std: 0.1,
            seed,
        };
        Ga::new(cfg, 5, |rng, g| {
            for x in g {
                *x = rng.normal();
            }
        })
    }

    #[test]
    fn elite_survives_unchanged() {
        let mut g = ga(1);
        let fitness: Vec<f32> = (0..20).map(|i| i as f32).collect();
        let best = g.genome(19).to_vec();
        let order = g.evolve(&fitness);
        assert_eq!(order[0], 19);
        assert_eq!(g.genome(0), best.as_slice());
    }

    #[test]
    fn evolution_is_deterministic() {
        let fitness: Vec<f32> = (0..20).map(|i| ((i * 7) % 11) as f32).collect();
        let mut a = ga(5);
        let mut b = ga(5);
        for _ in 0..3 {
            a.evolve(&fitness);
            b.evolve(&fitness);
        }
        assert_eq!(a.genomes(), b.genomes());
    }

    #[test]
    fn ranking_breaks_ties_by_index_and_puts_nan_last() {
        let order = Ga::rank(&[1.0, f32::NAN, 3.0, 3.0]);
        assert_eq!(order, vec![2, 3, 0, 1]);
    }
}
