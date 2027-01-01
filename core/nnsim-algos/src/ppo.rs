//! PPO (Proximal Policy Optimization). Adımlar CleanRL'nin tek dosyalık `ppo.py` uygulamasıyla
//! aynıdır; okunabilir Python karşılığı `python/ppo.py` dosyasındadır.
//!
//! Her güncelleme üç aşamadan oluşur. Canlı Kod'un algoritma paneli bu aşamaları Python
//! referansındaki `# @phase` işaretli bölümlerle eşler:
//! 1. `collect_rollouts`: N ortamda `num_steps` adım deneyim toplanır.
//! 2. `compute_advantages`: GAE ile avantajlar ve getiriler hesaplanır.
//! 3. `update`: `update_epochs` tur boyunca, karıştırılmış mini yığınlarla kırpılmış amaç eniyilenir.

use nnsim_core::{math, BatchEnv, EnvSpec, RewardFn, Rng};
use nnsim_nn::{clip_grad_norm, Activation, Adam, Cache, Mlp};
use rayon::prelude::*;
use std::collections::VecDeque;

const LOG_SQRT_2PI: f32 = 0.918_938_5;
/// Gradyan hesabının bölündüğü sabit parça büyüklüğü: sonuç iş parçacığı sayısından bağımsız kalır.
const GRAD_CHUNK: usize = 256;

#[derive(Clone, Debug)]
pub struct PpoConfig {
    /// Her ortamda güncelleme başına toplanan adım
    pub num_steps: usize,
    pub gamma: f32,
    pub gae_lambda: f32,
    pub num_minibatches: usize,
    pub update_epochs: usize,
    pub clip_coef: f32,
    pub ent_coef: f32,
    pub vf_coef: f32,
    pub max_grad_norm: f32,
    pub learning_rate: f32,
    /// Öğrenme oranı eğitim boyunca doğrusal olarak sıfıra iner
    pub anneal_lr: bool,
    /// Öğrenme oranı azaltımı için toplam adım
    pub total_steps: u64,
    pub norm_adv: bool,
    pub clip_vloss: bool,
    /// Ödülleri indirimli getirinin standart sapmasıyla ölçekle
    pub norm_reward: bool,
    pub hidden: Vec<usize>,
    pub init_log_std: f32,
    /// Keşif gürültüsünün üst sınırı (ln σ; `None` = sınırsız). Komutlar −1…1'e kırpıldığı için uzun
    /// eğitimde entropi primi σ'yı durmadan büyütebilir: o zaman eğitimde yalnızca uç komutlar denenir ve
    /// gürültüsüz beyin eğitimdekinden bambaşka davranır.
    pub max_log_std: Option<f32>,
    pub seed: u64,
}

impl PpoConfig {
    /// CleanRL'nin ayrık eylem (CartPole) varsayılanları
    pub fn discrete_defaults() -> Self {
        PpoConfig {
            num_steps: 128,
            gamma: 0.99,
            gae_lambda: 0.95,
            num_minibatches: 4,
            update_epochs: 4,
            clip_coef: 0.2,
            ent_coef: 0.01,
            vf_coef: 0.5,
            max_grad_norm: 0.5,
            learning_rate: 2.5e-4,
            anneal_lr: true,
            total_steps: 500_000,
            norm_adv: true,
            clip_vloss: true,
            norm_reward: false,
            hidden: vec![64, 64],
            init_log_std: 0.0,
            max_log_std: None,
            seed: 1,
        }
    }

    /// Sürekli kontrol (araba) varsayılanları. Entropi katsayısı 0,01: arabada keşif
    /// olmadan PPO 3 tohumun 1'inde bir virajda takıldı; 0,01 ile 5 tohumun 5'i tur attı.
    pub fn continuous_defaults() -> Self {
        PpoConfig {
            num_steps: 128,
            num_minibatches: 8,
            update_epochs: 10,
            ent_coef: 0.01,
            learning_rate: 3e-4,
            total_steps: 3_000_000,
            norm_reward: true,
            ..Self::discrete_defaults()
        }
    }
}

/// Algoritmanın o anki aşaması (Canlı Kod'un algoritma paneli için)
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Phase {
    Collect,
    Advantages,
    Update,
}

impl Phase {
    pub fn id(self) -> &'static str {
        match self {
            Phase::Collect => "collect_rollouts",
            Phase::Advantages => "compute_advantages",
            Phase::Update => "update",
        }
    }
}

#[derive(Clone, Debug, Default)]
pub struct PpoStats {
    pub updates: u32,
    pub global_step: u64,
    pub policy_loss: f32,
    pub value_loss: f32,
    pub entropy: f32,
    pub approx_kl: f32,
    pub clip_frac: f32,
    pub explained_var: f32,
    pub learning_rate: f32,
    pub episodes: u64,
    /// Son 20 denemenin ortalama (ölçeklenmemiş) getirisi
    pub recent_return: f32,
}

/// Koşan ortalama ve varyans (paralel Welford)
#[derive(Clone, Debug)]
struct RunningMeanStd {
    mean: f64,
    var: f64,
    count: f64,
}

impl RunningMeanStd {
    fn new() -> Self {
        RunningMeanStd {
            mean: 0.0,
            var: 1.0,
            count: 1e-4,
        }
    }

    fn update(&mut self, xs: &[f32]) {
        if xs.is_empty() {
            return;
        }
        let n = xs.len() as f64;
        let bm = xs.iter().map(|&x| x as f64).sum::<f64>() / n;
        let bv = xs.iter().map(|&x| (x as f64 - bm).powi(2)).sum::<f64>() / n;
        let delta = bm - self.mean;
        let tot = self.count + n;
        self.mean += delta * n / tot;
        let m2 = self.var * self.count + bv * n + delta * delta * self.count * n / tot;
        self.var = m2 / tot;
        self.count = tot;
    }
}

pub struct Ppo {
    pub cfg: PpoConfig,
    pub actor: Mlp,
    pub critic: Mlp,
    pub actor_params: Vec<f32>,
    pub critic_params: Vec<f32>,
    /// Sürekli eylemlerde Gauss dağılımının log standart sapması (durumdan bağımsız)
    pub log_std: Vec<f32>,
    pub phase: Phase,
    pub stats: PpoStats,
    obs_dim: usize,
    act_dim: usize,
    discrete: usize,
    num_envs: usize,
    opt: Adam,
    rng: Rng,
    seed_counter: u64,
    // deneyim tamponu: adım × ortam
    obs: Vec<f32>,
    actions: Vec<f32>,
    logprobs: Vec<f32>,
    rewards: Vec<f32>,
    dones: Vec<f32>,
    values: Vec<f32>,
    advantages: Vec<f32>,
    returns: Vec<f32>,
    next_obs: Vec<f32>,
    next_done: Vec<f32>,
    step_in_rollout: usize,
    ret_rms: RunningMeanStd,
    disc_ret: Vec<f32>,
    ep_return: Vec<f32>,
    recent: VecDeque<f32>,
    // geçici
    env_actions: Vec<f32>,
    rew_buf: Vec<f32>,
    roll_a: Cache,
    roll_c: Cache,
}

/// Mini yığın gradyanı için salt okunur bağlam
struct GradCtx<'a> {
    actor: &'a Mlp,
    critic: &'a Mlp,
    actor_params: &'a [f32],
    critic_params: &'a [f32],
    log_std: &'a [f32],
    obs: &'a [f32],
    actions: &'a [f32],
    logprobs: &'a [f32],
    values: &'a [f32],
    returns: &'a [f32],
    adv: &'a [f32],
    od: usize,
    ad: usize,
    discrete: usize,
    cfg: &'a PpoConfig,
    inv_m: f32,
}

#[derive(Clone, Default)]
struct ChunkGrad {
    actor: Vec<f32>,
    critic: Vec<f32>,
    log_std: Vec<f32>,
    pg_loss: f64,
    v_loss: f64,
    entropy: f64,
    approx_kl: f64,
    clip: f64,
}

impl Ppo {
    pub fn new(cfg: PpoConfig, spec: &EnvSpec, num_envs: usize) -> Self {
        let od = spec.obs_dim;
        let discrete = spec.discrete_actions;
        let ad = spec.act_dim;
        let n_out = if discrete > 0 { discrete } else { ad };
        let mut sizes = vec![od];
        sizes.extend_from_slice(&cfg.hidden);
        let mut a_sizes = sizes.clone();
        a_sizes.push(n_out);
        let mut c_sizes = sizes;
        c_sizes.push(1);
        let actor = Mlp::with_output(&a_sizes, Activation::Tanh, Activation::Linear);
        let critic = Mlp::with_output(&c_sizes, Activation::Tanh, Activation::Linear);
        let mut rng = Rng::derive(cfg.seed, 0xA11CE);
        let mut actor_params = vec![0.0; actor.param_count()];
        let mut critic_params = vec![0.0; critic.param_count()];
        let gain = std::f32::consts::SQRT_2;
        actor.init_scaled(&mut rng, &mut actor_params, gain, 0.01);
        critic.init_scaled(&mut rng, &mut critic_params, gain, 1.0);
        let log_std = vec![if discrete > 0 { 0.0 } else { cfg.init_log_std }; if discrete > 0 { 0 } else { ad }];
        let n_params = actor_params.len() + critic_params.len() + log_std.len();
        let t = cfg.num_steps;
        let n = num_envs;
        Ppo {
            opt: Adam::new(n_params, cfg.learning_rate),
            phase: Phase::Collect,
            stats: PpoStats {
                learning_rate: cfg.learning_rate,
                ..Default::default()
            },
            obs_dim: od,
            act_dim: ad,
            discrete,
            num_envs: n,
            seed_counter: cfg.seed.wrapping_mul(1_000_003),
            obs: vec![0.0; t * n * od],
            actions: vec![0.0; t * n * ad],
            logprobs: vec![0.0; t * n],
            rewards: vec![0.0; t * n],
            dones: vec![0.0; t * n],
            values: vec![0.0; t * n],
            advantages: vec![0.0; t * n],
            returns: vec![0.0; t * n],
            next_obs: vec![0.0; n * od],
            next_done: vec![0.0; n],
            step_in_rollout: 0,
            ret_rms: RunningMeanStd::new(),
            disc_ret: vec![0.0; n],
            ep_return: vec![0.0; n],
            recent: VecDeque::new(),
            env_actions: vec![0.0; n * ad],
            rew_buf: vec![0.0; n],
            roll_a: Cache::default(),
            roll_c: Cache::default(),
            rng,
            actor,
            critic,
            actor_params,
            critic_params,
            log_std,
            cfg,
        }
    }

    pub fn batch_size(&self) -> usize {
        self.cfg.num_steps * self.num_envs
    }

    pub fn rollout_progress(&self) -> f32 {
        self.step_in_rollout as f32 / self.cfg.num_steps as f32
    }

    /// Son adımda denemesi biten (ve sıfırlanan) ortamlar: 1 bitti, 0 sürüyor
    pub fn last_dones(&self) -> &[f32] {
        &self.next_done
    }

    fn next_seeds(&mut self, n: usize) -> Vec<u64> {
        (0..n)
            .map(|_| {
                self.seed_counter = self.seed_counter.wrapping_add(1);
                self.seed_counter
            })
            .collect()
    }

    /// Ortamı sıfırlar ve ilk gözlemleri alır.
    pub fn start<E: BatchEnv>(&mut self, env: &mut E) {
        assert_eq!(env.num_agents(), self.num_envs);
        let seeds = self.next_seeds(self.num_envs);
        env.reset(&seeds);
        env.observations(&mut self.next_obs);
        self.next_done.fill(0.0);
        self.step_in_rollout = 0;
        self.phase = Phase::Collect;
    }

    /// Ortalama eylem (değerlendirme için): sürekli eylemde Gauss ortalaması, ayrıkta en olası eylem.
    pub fn act_mean(&self, obs: &[f32], action: &mut [f32]) {
        let mut scratch = vec![0.0; self.actor.scratch_len()];
        let mut out = vec![0.0; self.actor.output_dim()];
        self.actor.forward(&self.actor_params, obs, &mut scratch, &mut out);
        if self.discrete > 0 {
            let mut best = 0;
            for k in 1..out.len() {
                if out[k] > out[best] {
                    best = k;
                }
            }
            action[0] = best as f32;
        } else {
            action.copy_from_slice(&out);
        }
    }

    /// Bir gözlem için durum değeri V(s)
    pub fn value(&self, obs: &[f32]) -> f32 {
        let mut scratch = vec![0.0; self.critic.scratch_len()];
        let mut out = [0.0f32];
        self.critic.forward(&self.critic_params, obs, &mut scratch, &mut out);
        out[0]
    }

    /// Deneyim toplamada bir adım. Tampon dolduysa `true`.
    pub fn collect_step<E: BatchEnv, R: RewardFn>(&mut self, env: &mut E, reward: &mut R) -> bool {
        self.phase = Phase::Collect;
        let (n, od, ad) = (self.num_envs, self.obs_dim, self.act_dim);
        let t = self.step_in_rollout;
        let base = t * n;
        self.obs[base * od..(base + n) * od].copy_from_slice(&self.next_obs);
        self.dones[base..base + n].copy_from_slice(&self.next_done);

        // Tüm ortamlar için politika ve değer, tek toplu ileri geçişle
        self.actor
            .forward_batch(&self.actor_params, &self.next_obs, n, &mut self.roll_a);
        self.critic
            .forward_batch(&self.critic_params, &self.next_obs, n, &mut self.roll_c);
        let n_out = self.actor.output_dim();
        let outs = self.roll_a.acts.last().unwrap();
        let vals = self.roll_c.acts.last().unwrap();
        for i in 0..n {
            self.values[base + i] = vals[i];
            let out = &outs[i * n_out..(i + 1) * n_out];
            let logp;
            if self.discrete > 0 {
                let z = &out[..self.discrete];
                let m = z.iter().copied().fold(f32::NEG_INFINITY, f32::max);
                let sum: f32 = z.iter().map(|&x| math::exp(x - m)).sum();
                let lse = m + math::ln(sum);
                let u = self.rng.uniform();
                let mut acc = 0.0;
                let mut a = self.discrete - 1;
                for (k, &zk) in z.iter().enumerate() {
                    acc += math::exp(zk - lse);
                    if u < acc {
                        a = k;
                        break;
                    }
                }
                logp = z[a] - lse;
                self.actions[(base + i) * ad] = a as f32;
                self.env_actions[i * ad] = a as f32;
            } else {
                let mut lp = 0.0;
                for d in 0..ad {
                    let mu = out[d];
                    let ls = self.log_std[d];
                    let a = mu + math::exp(ls) * self.rng.normal();
                    let zz = (a - mu) / math::exp(ls);
                    lp += -0.5 * zz * zz - ls - LOG_SQRT_2PI;
                    self.actions[(base + i) * ad + d] = a;
                    self.env_actions[i * ad + d] = a;
                }
                logp = lp;
            }
            self.logprobs[base + i] = logp;
        }

        env.step(&self.env_actions);
        reward.compute(env.fields(), &mut self.rew_buf);
        if let Some(ends) = reward.end_requests() {
            if ends.iter().any(|&e| e) {
                env.end_agents(ends);
            }
        }
        // Bu adımda biten ajanlar
        let alive = env.alive();
        let ended: Vec<bool> = (0..n).map(|i| !alive[i]).collect();

        // Ödül ölçekleme (gym'deki NormalizeReward gibi)
        for i in 0..n {
            self.ep_return[i] += self.rew_buf[i];
            self.disc_ret[i] = self.disc_ret[i] * self.cfg.gamma + self.rew_buf[i];
        }
        if self.cfg.norm_reward {
            let dr = self.disc_ret.clone();
            self.ret_rms.update(&dr);
            let scale = 1.0 / ((self.ret_rms.var + 1e-8).sqrt() as f32);
            for i in 0..n {
                self.rewards[base + i] = self.rew_buf[i] * scale;
            }
        } else {
            self.rewards[base..base + n].copy_from_slice(&self.rew_buf);
        }

        for i in 0..n {
            if ended[i] {
                self.recent.push_back(self.ep_return[i]);
                if self.recent.len() > 20 {
                    self.recent.pop_front();
                }
                self.stats.episodes += 1;
                self.ep_return[i] = 0.0;
                self.disc_ret[i] = 0.0;
            }
            self.next_done[i] = if ended[i] { 1.0 } else { 0.0 };
        }
        if ended.iter().any(|&e| e) {
            let seeds = self.next_seeds(n);
            env.reset_agents(&ended, &seeds);
        }
        env.observations(&mut self.next_obs);
        if !self.recent.is_empty() {
            self.stats.recent_return = self.recent.iter().sum::<f32>() / self.recent.len() as f32;
        }
        self.stats.global_step += n as u64;
        self.step_in_rollout += 1;
        self.step_in_rollout == self.cfg.num_steps
    }

    /// GAE ile avantajlar ve getiriler.
    pub fn compute_advantages(&mut self) {
        self.phase = Phase::Advantages;
        let (n, od) = (self.num_envs, self.obs_dim);
        let t_max = self.cfg.num_steps;
        let next_values: Vec<f32> = (0..n)
            .map(|i| self.value(&self.next_obs[i * od..(i + 1) * od]))
            .collect();
        let (gamma, lam) = (self.cfg.gamma, self.cfg.gae_lambda);
        let mut lastgaelam = vec![0.0f32; n];
        for t in (0..t_max).rev() {
            for i in 0..n {
                let (nextnonterminal, nextvalue) = if t == t_max - 1 {
                    (1.0 - self.next_done[i], next_values[i])
                } else {
                    (1.0 - self.dones[(t + 1) * n + i], self.values[(t + 1) * n + i])
                };
                let k = t * n + i;
                let delta = self.rewards[k] + gamma * nextvalue * nextnonterminal - self.values[k];
                lastgaelam[i] = delta + gamma * lam * nextnonterminal * lastgaelam[i];
                self.advantages[k] = lastgaelam[i];
                self.returns[k] = self.advantages[k] + self.values[k];
            }
        }
    }

    /// Kırpılmış amaç fonksiyonuyla eniyileme.
    pub fn update(&mut self) {
        self.phase = Phase::Update;
        let b = self.batch_size();
        let m = b / self.cfg.num_minibatches;
        if self.cfg.anneal_lr {
            let num_updates = (self.cfg.total_steps / b as u64).max(1) as f32;
            let frac = (1.0 - self.stats.updates as f32 / num_updates).max(0.0);
            self.opt.lr = frac * self.cfg.learning_rate;
        }
        self.stats.learning_rate = self.opt.lr;
        let na = self.actor_params.len();
        let nc = self.critic_params.len();
        let mut order: Vec<usize> = (0..b).collect();
        let mut last = ChunkGrad::default();
        let mut last_count = 0usize;

        for epoch in 0..self.cfg.update_epochs {
            // Karıştır (Fisher–Yates)
            for i in (1..b).rev() {
                let j = self.rng.below(i + 1);
                order.swap(i, j);
            }
            if epoch + 1 == self.cfg.update_epochs {
                last = ChunkGrad::default();
                last_count = 0;
            }
            for mb in 0..self.cfg.num_minibatches {
                let idx = &order[mb * m..(mb + 1) * m];
                // Mini yığında avantaj normalizasyonu
                let mut adv: Vec<f32> = idx.iter().map(|&k| self.advantages[k]).collect();
                if self.cfg.norm_adv && m > 1 {
                    let mean = adv.iter().sum::<f32>() / m as f32;
                    let var = adv.iter().map(|a| (a - mean) * (a - mean)).sum::<f32>() / (m as f32 - 1.0);
                    let std = math::sqrt(var) + 1e-8;
                    for a in adv.iter_mut() {
                        *a = (*a - mean) / std;
                    }
                }
                let ctx = GradCtx {
                    actor: &self.actor,
                    critic: &self.critic,
                    actor_params: &self.actor_params,
                    critic_params: &self.critic_params,
                    log_std: &self.log_std,
                    obs: &self.obs,
                    actions: &self.actions,
                    logprobs: &self.logprobs,
                    values: &self.values,
                    returns: &self.returns,
                    adv: &adv,
                    od: self.obs_dim,
                    ad: self.act_dim,
                    discrete: self.discrete,
                    cfg: &self.cfg,
                    inv_m: 1.0 / m as f32,
                };
                let positions: Vec<usize> = (0..m).collect();
                let parts: Vec<ChunkGrad> = positions
                    .par_chunks(GRAD_CHUNK)
                    .map(|pos| chunk_grad(&ctx, idx, pos))
                    .collect();
                // Parçaları sabit sırayla topla (deterministik)
                let mut grad = vec![0.0f32; na + nc + self.log_std.len()];
                let mut sums = ChunkGrad::default();
                for p in &parts {
                    for (g, x) in grad[..na].iter_mut().zip(&p.actor) {
                        *g += x;
                    }
                    for (g, x) in grad[na..na + nc].iter_mut().zip(&p.critic) {
                        *g += x;
                    }
                    for (g, x) in grad[na + nc..].iter_mut().zip(&p.log_std) {
                        *g += x;
                    }
                    sums.pg_loss += p.pg_loss;
                    sums.v_loss += p.v_loss;
                    sums.entropy += p.entropy;
                    sums.approx_kl += p.approx_kl;
                    sums.clip += p.clip;
                }
                clip_grad_norm(&mut grad, self.cfg.max_grad_norm);
                let mut all = Vec::with_capacity(grad.len());
                all.extend_from_slice(&self.actor_params);
                all.extend_from_slice(&self.critic_params);
                all.extend_from_slice(&self.log_std);
                self.opt.step(&mut all, &grad);
                self.actor_params.copy_from_slice(&all[..na]);
                self.critic_params.copy_from_slice(&all[na..na + nc]);
                let ls = self.log_std.len();
                self.log_std.copy_from_slice(&all[na + nc..na + nc + ls]);
                if let Some(m) = self.cfg.max_log_std {
                    for x in self.log_std.iter_mut() {
                        *x = x.min(m);
                    }
                }
                if epoch + 1 == self.cfg.update_epochs {
                    last.pg_loss += sums.pg_loss;
                    last.v_loss += sums.v_loss;
                    last.entropy += sums.entropy;
                    last.approx_kl += sums.approx_kl;
                    last.clip += sums.clip;
                    last_count += m;
                }
            }
        }
        let c = last_count.max(1) as f64;
        self.stats.policy_loss = (last.pg_loss / c) as f32;
        self.stats.value_loss = (last.v_loss / c) as f32;
        self.stats.entropy = (last.entropy / c) as f32;
        self.stats.approx_kl = (last.approx_kl / c) as f32;
        self.stats.clip_frac = (last.clip / c) as f32;
        // Açıklanan varyans
        let mean_r = self.returns.iter().sum::<f32>() / b as f32;
        let var_r = self.returns.iter().map(|r| (r - mean_r).powi(2)).sum::<f32>() / b as f32;
        let diff: Vec<f32> = self.returns.iter().zip(&self.values).map(|(r, v)| r - v).collect();
        let mean_d = diff.iter().sum::<f32>() / b as f32;
        let var_d = diff.iter().map(|d| (d - mean_d).powi(2)).sum::<f32>() / b as f32;
        self.stats.explained_var = if var_r > 0.0 { 1.0 - var_d / var_r } else { f32::NAN };
        self.stats.updates += 1;
        self.step_in_rollout = 0;
        self.phase = Phase::Collect;
    }

    /// Bir güncellemeyi baştan sona yapar: deneyim topla → avantajlar → eniyileme.
    pub fn train_update<E: BatchEnv, R: RewardFn>(&mut self, env: &mut E, reward: &mut R) {
        while !self.collect_step(env, reward) {}
        self.compute_advantages();
        self.update();
    }
}

/// Bir mini yığın parçasının gradyanı. `pos`, mini yığın içindeki konumlar; `idx[pos]` tampon dizini.
fn chunk_grad(ctx: &GradCtx, idx: &[usize], pos: &[usize]) -> ChunkGrad {
    let (od, ad) = (ctx.od, ctx.ad);
    let cfg = ctx.cfg;
    let bs = pos.len();
    let n_out = ctx.actor.output_dim();
    let mut input = Vec::with_capacity(bs * od);
    for &p in pos {
        let k = idx[p];
        input.extend_from_slice(&ctx.obs[k * od..(k + 1) * od]);
    }
    let mut ac = Cache::default();
    let mut cc = Cache::default();
    ctx.actor.forward_batch(ctx.actor_params, &input, bs, &mut ac);
    ctx.critic.forward_batch(ctx.critic_params, &input, bs, &mut cc);
    let out = ac.acts.last().unwrap().clone();
    let vals = cc.acts.last().unwrap().clone();

    let mut d_out = vec![0.0f32; bs * n_out];
    let mut d_val = vec![0.0f32; bs];
    let mut g = ChunkGrad {
        actor: vec![0.0; ctx.actor_params.len()],
        critic: vec![0.0; ctx.critic_params.len()],
        log_std: vec![0.0; ctx.log_std.len()],
        ..Default::default()
    };
    let inv_m = ctx.inv_m;
    let c = cfg.clip_coef;

    for (s, &p) in pos.iter().enumerate() {
        let k = idx[p];
        let adv = ctx.adv[p];
        let o = &out[s * n_out..(s + 1) * n_out];
        // yeni log-olasılık ve entropi
        let (logp, entropy);
        let mut probs = [0.0f32; 16];
        let mut logps = [0.0f32; 16];
        if ctx.discrete > 0 {
            let mx = o.iter().copied().fold(f32::NEG_INFINITY, f32::max);
            let sum: f32 = o.iter().map(|&x| math::exp(x - mx)).sum();
            let lse = mx + math::ln(sum);
            let mut h = 0.0;
            for kk in 0..n_out {
                logps[kk] = o[kk] - lse;
                probs[kk] = math::exp(logps[kk]);
                h -= probs[kk] * logps[kk];
            }
            let a = ctx.actions[k * ad] as usize;
            logp = logps[a];
            entropy = h;
        } else {
            let mut lp = 0.0;
            let mut h = 0.0;
            for d in 0..ad {
                let ls = ctx.log_std[d];
                let z = (ctx.actions[k * ad + d] - o[d]) / math::exp(ls);
                lp += -0.5 * z * z - ls - LOG_SQRT_2PI;
                h += 0.5 + LOG_SQRT_2PI + ls;
            }
            logp = lp;
            entropy = h;
        }
        let logratio = logp - ctx.logprobs[k];
        let ratio = math::exp(logratio);
        let pg1 = -adv * ratio;
        let pg2 = -adv * ratio.clamp(1.0 - c, 1.0 + c);
        let pg_loss = pg1.max(pg2);
        let in_range = ratio >= 1.0 - c && ratio <= 1.0 + c;
        let g_logp = if pg1 >= pg2 || in_range { -adv * ratio } else { 0.0 };

        // değer kaybı
        let v = vals[s];
        let ret = ctx.returns[k];
        let (v_loss, dv) = if cfg.clip_vloss {
            let v_old = ctx.values[k];
            let vu = (v - ret) * (v - ret);
            let delta = (v - v_old).clamp(-c, c);
            let vc = v_old + delta;
            let vcl = (vc - ret) * (vc - ret);
            if vu >= vcl {
                (0.5 * vu, v - ret)
            } else {
                let inside = (v - v_old).abs() < c;
                (0.5 * vcl, if inside { vc - ret } else { 0.0 })
            }
        } else {
            (0.5 * (v - ret) * (v - ret), v - ret)
        };

        // çıktılara göre türevler (mini yığın ortalaması için 1/m ile ölçeklenir)
        if ctx.discrete > 0 {
            let a = ctx.actions[k * ad] as usize;
            for kk in 0..n_out {
                let ind = if kk == a { 1.0 } else { 0.0 };
                let d = g_logp * (ind - probs[kk]) + cfg.ent_coef * probs[kk] * (logps[kk] + entropy);
                d_out[s * n_out + kk] = d * inv_m;
            }
        } else {
            for d in 0..ad {
                let sd = math::exp(ctx.log_std[d]);
                let diff = ctx.actions[k * ad + d] - o[d];
                d_out[s * n_out + d] = g_logp * diff / (sd * sd) * inv_m;
                let z = diff / sd;
                g.log_std[d] += (g_logp * (z * z - 1.0) - cfg.ent_coef) * inv_m;
            }
        }
        d_val[s] = cfg.vf_coef * dv * inv_m;

        g.pg_loss += pg_loss as f64;
        g.v_loss += v_loss as f64;
        g.entropy += entropy as f64;
        g.approx_kl += ((ratio - 1.0) - logratio) as f64;
        g.clip += if (ratio - 1.0).abs() > c { 1.0 } else { 0.0 };
    }
    ctx.actor
        .backward_batch(ctx.actor_params, &mut ac, bs, &d_out, &mut g.actor);
    ctx.critic
        .backward_batch(ctx.critic_params, &mut cc, bs, &d_val, &mut g.critic);
    g
}

#[cfg(test)]
mod tests {
    use super::*;
    use nnsim_core::{FieldTable, RenderFrame};

    /// Çok basit ayrık görev: gözlem sabit, eylem 1 seçilirse ödül 1, 0 seçilirse 0.
    struct Bandit {
        spec: EnvSpec,
        fields: FieldTable,
        alive: Vec<bool>,
        t: Vec<u32>,
    }

    impl Bandit {
        fn new(n: usize) -> Self {
            let mut fields = FieldTable::new(n);
            fields.define("last_action", 1);
            Bandit {
                spec: EnvSpec {
                    name: "bandit".into(),
                    obs_dim: 1,
                    act_dim: 1,
                    discrete_actions: 2,
                    dt: 1.0,
                },
                fields,
                alive: vec![true; n],
                t: vec![0; n],
            }
        }
    }

    impl BatchEnv for Bandit {
        fn spec(&self) -> &EnvSpec {
            &self.spec
        }
        fn num_agents(&self) -> usize {
            self.alive.len()
        }
        fn reset(&mut self, _s: &[u64]) {
            self.alive.fill(true);
            self.t.fill(0);
        }
        fn reset_agents(&mut self, mask: &[bool], _s: &[u64]) {
            for i in 0..mask.len() {
                if mask[i] {
                    self.alive[i] = true;
                    self.t[i] = 0;
                }
            }
        }
        fn step(&mut self, actions: &[f32]) {
            for i in 0..self.alive.len() {
                self.fields.get_mut(0)[i] = actions[i];
                self.t[i] += 1;
                if self.t[i] >= 10 {
                    self.alive[i] = false;
                }
            }
        }
        fn fields(&self) -> &FieldTable {
            &self.fields
        }
        fn observations(&self, out: &mut [f32]) {
            out.fill(1.0);
        }
        fn terminations(&self, _a: &mut [bool], _b: &mut [bool]) {}
        fn alive(&self) -> &[bool] {
            &self.alive
        }
        fn render_state(&self, _ids: &[u32], _out: &mut RenderFrame) {}
        fn end_agents(&mut self, _mask: &[bool]) {}
        fn state_hash(&self) -> u64 {
            0
        }
    }

    struct ActionReward;
    impl RewardFn for ActionReward {
        fn name(&self) -> &str {
            "eylem"
        }
        fn compute(&mut self, fields: &FieldTable, out: &mut [f32]) {
            out.copy_from_slice(fields.get(0));
        }
    }

    #[test]
    fn ppo_learns_a_bandit_and_is_deterministic() {
        let run = |threads: usize| {
            let pool = rayon::ThreadPoolBuilder::new().num_threads(threads).build().unwrap();
            pool.install(|| {
                let mut env = Bandit::new(8);
                let cfg = PpoConfig {
                    num_steps: 32,
                    learning_rate: 3e-3,
                    total_steps: 8 * 32 * 30,
                    ..PpoConfig::discrete_defaults()
                };
                let mut ppo = Ppo::new(cfg, env.spec(), 8);
                ppo.start(&mut env);
                for _ in 0..30 {
                    ppo.train_update(&mut env, &mut ActionReward);
                }
                (ppo.stats.recent_return, ppo.actor_params.clone())
            })
        };
        let (ret, params1) = run(1);
        let (_, params4) = run(4);
        // 10 adımlık denemede en fazla 10 puan; öğrenen politika neredeyse hep 1'i seçer
        assert!(ret > 9.0, "ortalama getiri {ret}");
        assert_eq!(params1, params4, "sonuç iş parçacığı sayısına bağlı olmamalı");
    }

    #[test]
    fn exploration_noise_can_be_capped() {
        // Ödül hep 0 ve komut sürekli: entropi primi σ'yı durmadan büyütür
        struct Nothing;
        impl RewardFn for Nothing {
            fn name(&self) -> &str {
                "hiç"
            }
            fn compute(&mut self, _fields: &FieldTable, out: &mut [f32]) {
                out.fill(0.0);
            }
        }
        let sigma = |cap: Option<f32>| {
            let mut env = Bandit::new(8);
            env.spec.discrete_actions = 0;
            let cfg = PpoConfig {
                num_steps: 32,
                learning_rate: 1e-2,
                anneal_lr: false,
                norm_adv: false,
                init_log_std: (0.5f32).ln(),
                max_log_std: cap,
                ..PpoConfig::continuous_defaults()
            };
            let mut ppo = Ppo::new(cfg, env.spec(), 8);
            ppo.start(&mut env);
            for _ in 0..10 {
                ppo.train_update(&mut env, &mut Nothing);
            }
            ppo.log_std[0].exp()
        };
        let free = sigma(None);
        assert!(free > 1.0, "sınırsız σ büyür: {free}");
        let capped = sigma(Some((0.6f32).ln()));
        assert!((capped - 0.6).abs() < 1e-3, "sınırlı σ: {capped}");
    }
}
