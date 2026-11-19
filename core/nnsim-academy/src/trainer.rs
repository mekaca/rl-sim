//! Evrimle eğitim. Her nesil kendi dünya tohumuyla dener: bir nesildeki bütün arabalar aynı
//! koni dizilişini ve aynı yaya zamanlamasını görür (adil karşılaştırma), nesilden nesile dünya
//! değişir (ezber işe yaramaz).
//!
//! İki kip aynı sonucu verir: `run_generation` bütün çekirdeklerde paralel (Hızlı ileri),
//! `LiveGen` adım adım (izleme kipi). Değişen dünyalı seviyelerde her araba bir nesilde birkaç
//! dünyada dener (`worlds_per_generation`); izleme kipinde ilki görünür, diğerleri nesil
//! bitince arka planda hızla hesaplanır.

use crate::exam::{exam_run, ExamResult};
use crate::level::{Level, Setup};
use nnsim_algos::{evaluate_population, Ga, GaConfig};
use nnsim_core::{BatchEnv, RewardFn};
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::{CarEnv, EndReason};
use nnsim_nn::Mlp;
use serde::Serialize;
use std::sync::Arc;

/// Bir nesildeki denemelerin bitiş nedenleri
#[derive(Clone, Copy, Debug, Default, Serialize, PartialEq, Eq)]
pub struct EndCounts {
    pub wall: u32,
    pub obstacle: u32,
    pub pedestrian: u32,
    /// Yayanın yakınından hızlı geçti
    pub pedestrian_danger: u32,
    pub stuck: u32,
    pub timeout: u32,
    pub wrong_way: u32,
    pub program: u32,
}

impl EndCounts {
    fn add(&mut self, r: EndReason) {
        match r {
            EndReason::Crash => self.wall += 1,
            EndReason::HitObstacle => self.obstacle += 1,
            EndReason::HitPedestrian => self.pedestrian += 1,
            EndReason::PedestrianDanger => self.pedestrian_danger += 1,
            EndReason::Stuck => self.stuck += 1,
            EndReason::Timeout | EndReason::Running => self.timeout += 1,
            EndReason::WrongWay => self.wrong_way += 1,
            EndReason::Program => self.program += 1,
        }
    }
}

/// Bir neslin özeti (anlatıcı, grafik ve ölçüm için)
#[derive(Clone, Debug, Default, Serialize)]
pub struct GenSummary {
    pub gen: u32,
    pub population: usize,
    /// En iyi bireyin bu nesildeki dizini
    pub best: usize,
    pub best_fitness: f32,
    pub mean_fitness: f32,
    /// Pistin ne kadarı (1 = bir tur)
    pub best_progress: f32,
    pub mean_progress: f32,
    /// Tur atan araba sayısı
    pub laps: u32,
    pub best_lap_time: Option<f32>,
    pub ends: EndCounts,
    /// Denemelerin ortalama süresi (s)
    pub mean_time_s: f32,
}

/// Şimdiye kadarki en iyi sürücü: her nesilden sonra şampiyon üç deneme sürüşüne çıkar (ne
/// eğitimde ne sınavda kullanılan dünyalarda); en iyi deneme sonucunu alan saklanır ve sınava o
/// girer. Makine öğrenmesindeki "doğrulamayla en iyiyi saklama"nın karşılığı.
#[derive(Clone, Debug)]
pub struct BestAgent {
    pub genome: Vec<f32>,
    /// Hangi neslin sonunda (1'den başlar)
    pub gen: u32,
    pub practice: Practice,
}

/// Deneme sürüşlerinin özeti
#[derive(Clone, Debug, Default, Serialize)]
pub struct Practice {
    pub drives: u32,
    /// Tur atılan deneme sayısı
    pub laps: u32,
    /// Tur atılanların ortalama süresi (s)
    pub mean_lap_time: Option<f32>,
    /// Ortalama ilerleme (1 = tur)
    pub mean_progress: f32,
    /// Denemelerin bitiş nedenleri
    pub ends: Vec<String>,
}

impl Practice {
    /// Karşılaştırma: çok tur önce, sonra kısa ortalama tur süresi, sonra ilerleme
    fn key(&self) -> (u32, f32, f32) {
        (self.laps, -self.mean_lap_time.unwrap_or(1e9), self.mean_progress)
    }
}

/// Deneme sürüşü sayısı
pub const PRACTICE_DRIVES: u32 = 3;

pub struct Trainer {
    pub level: Arc<Level>,
    pub setup: Setup,
    pub mlp: Mlp,
    pub ga: Ga,
    pub program: Arc<RewardProgram>,
    pub params: Vec<f32>,
    pub history: Vec<GenSummary>,
    pub best: Option<BestAgent>,
    /// Son neslin şampiyonunun deneme sürüşleri
    pub last_practice: Option<Practice>,
    seed: u64,
}

impl Trainer {
    pub fn new(level: Arc<Level>, setup: Setup, program: Arc<RewardProgram>, seed: u64) -> Result<Trainer, String> {
        level.check_setup(&setup)?;
        let mut params: Vec<f32> = program.params.iter().map(|p| p.default).collect();
        for (name, v) in &setup.params {
            let i = program
                .param_index(name)
                .ok_or_else(|| format!("ödülde '{name}' adlı kaydırıcı yok"))?;
            let p = &program.params[i];
            params[i] = v.clamp(p.min, p.max);
        }
        let mlp = setup.mlp();
        let pop = setup.population;
        let ga = Ga::new(
            GaConfig {
                population: pop,
                elite: (pop / 20).max(1),
                parent_frac: 0.2,
                mutation_std: 0.1,
                seed,
            },
            mlp.param_count(),
            |rng, g| mlp.init(rng, g),
        );
        Ok(Trainer {
            level,
            setup,
            mlp,
            ga,
            program,
            params,
            history: Vec::new(),
            best: None,
            last_practice: None,
            seed,
        })
    }

    /// `k`. deneme sürüşünün tohumu: eğitim ve sınav dünyalarından ayrı
    pub fn practice_seed(&self, k: u32) -> u64 {
        self.level.def.exam_seed ^ 0x5A5A_C3C3_0F0F_9999 ^ (k as u64 + 1).wrapping_mul(0xA24B_AED4_963E_E407)
    }

    /// Yeni neslin şampiyonunu deneme sürüşlerine çıkarır; daha iyiyse en iyi olarak saklar.
    fn practice(&mut self) {
        let genome = self.champion().to_vec();
        let lvl = self.level.clone();
        let runs: Vec<ExamResult> = (0..PRACTICE_DRIVES)
            .map(|k| {
                exam_run(&lvl, &self.setup, &self.mlp, &genome, "Deneme sürüşü", &lvl.track, &lvl.world, self.practice_seed(k), 1.0)
            })
            .collect();
        let laps: Vec<f32> = runs.iter().filter_map(|r| r.lap_time).collect();
        let p = Practice {
            drives: PRACTICE_DRIVES,
            laps: laps.len() as u32,
            mean_lap_time: (!laps.is_empty()).then(|| laps.iter().sum::<f32>() / laps.len() as f32),
            mean_progress: runs.iter().map(|r| r.progress.min(1.0)).sum::<f32>() / runs.len() as f32,
            ends: runs.iter().map(|r| r.end.clone()).collect(),
        };
        let better = match &self.best {
            None => true,
            Some(b) => p.key() > b.practice.key(),
        };
        if better {
            self.best = Some(BestAgent {
                genome,
                gen: self.generation(),
                practice: p.clone(),
            });
        }
        self.last_practice = Some(p);
    }

    /// Sınava girecek sürücü: şimdiye kadarki en iyi (yoksa son şampiyon)
    pub fn exam_genome(&self) -> &[f32] {
        self.best.as_ref().map_or_else(|| self.champion(), |b| &b.genome)
    }

    /// Şimdiye kadar biten nesil sayısı
    pub fn generation(&self) -> u32 {
        self.ga.generation()
    }

    /// `gen`. neslin `k`. dünyasının tohumu
    pub fn world_seed(&self, gen: u32, k: u32) -> u64 {
        self.seed.wrapping_mul(0x2545_F491_4F6C_DD1D)
            ^ (gen as u64 + 1).wrapping_mul(0x9E37_79B9_7F4A_7C15)
            ^ (k as u64).wrapping_mul(0xD1B5_4A32_D192_ED03)
    }

    /// Her nesilde denenen dünya sayısı
    pub fn worlds(&self) -> u32 {
        self.level.def.limits.worlds_per_generation.max(1)
    }

    /// Şu anki neslin `k`. dünyasının ortamı
    pub fn env_k(&self, n: usize, k: u32) -> CarEnv {
        let cfg = self.level.env_config(&self.setup, self.world_seed(self.generation(), k), 1.0);
        CarEnv::with_world(self.level.track.clone(), self.level.world.clone(), cfg, n)
    }

    /// Şu anki neslin ilk dünyasının ortamı (izleme kipinde görünen)
    pub fn env(&self, n: usize) -> CarEnv {
        self.env_k(n, 0)
    }

    /// Ek dünyaları (1..K) paralel değerlendirir: birey başına toplam uygunluk
    fn extra_worlds_fitness(&self) -> Vec<f32> {
        let pop = self.setup.population;
        let mut total = vec![0.0f32; pop];
        let chunk = (pop / (rayon::current_num_threads() * 2)).max(4);
        for k in 1..self.worlds() {
            let eval = evaluate_population(
                self.ga.genomes(),
                &self.mlp,
                chunk,
                self.max_steps(),
                &|n| self.env_k(n, k),
                &|_| self.reward(),
                &[],
            );
            for (t, f) in total.iter_mut().zip(&eval.fitness) {
                *t += f;
            }
        }
        total
    }

    pub fn reward(&self) -> ProgramReward {
        let mut r = ProgramReward::new(self.program.clone());
        r.set_param_values(&self.params);
        r
    }

    pub fn max_steps(&self) -> usize {
        (self.level.def.episode_s * 30.0).round() as usize
    }

    /// Bir nesli bütün çekirdeklerde paralel değerlendirir ve yeni nesli üretir.
    pub fn run_generation(&mut self) -> GenSummary {
        let pop = self.setup.population;
        let chunk = (pop / (rayon::current_num_threads() * 2)).max(4);
        let eval = evaluate_population(
            self.ga.genomes(),
            &self.mlp,
            chunk,
            self.max_steps(),
            &|n| self.env(n),
            &|_| self.reward(),
            &["progress", "lap_time", "end_reason", "time_alive"],
        );
        let length = self.level.track.length;
        let ends: Vec<EndReason> = eval.finals[2].iter().map(|&c| EndReason::from_code(c)).collect();
        let lap_times: Vec<Option<f32>> = eval.finals[1].iter().map(|&t| (t >= 0.0).then_some(t)).collect();
        let mut fitness = eval.fitness.clone();
        if self.worlds() > 1 {
            for (f, x) in fitness.iter_mut().zip(self.extra_worlds_fitness()) {
                *f += x;
            }
        }
        let summary = summarize(
            self.generation(),
            &fitness,
            &eval.finals[0],
            &lap_times,
            &ends,
            &eval.finals[3],
            length,
        );
        self.ga.evolve(&fitness);
        self.history.push(summary.clone());
        self.practice();
        summary
    }

    /// İzleme kipi için şu anki neslin canlı denemesi
    pub fn live(&self) -> LiveGen {
        let n = self.setup.population;
        let env = self.env(n);
        let reward = self.reward();
        let od = env.spec().obs_dim;
        let nt = reward.terms().len();
        LiveGen {
            fitness: vec![0.0; n],
            terms: vec![0.0; n * nt],
            obs: vec![0.0; n * od],
            act: vec![0.0; n * 2],
            rew: vec![0.0; n],
            scratch: vec![0.0; self.mlp.scratch_len()],
            alive_before: vec![false; n],
            step: 0,
            max_steps: self.max_steps() as u32,
            env,
            reward,
        }
    }

    /// Canlı denemeyi bitirir: özet, sonra yeni nesil. `run_generation` ile aynı sonucu verir.
    pub fn finish_live(&mut self, live: LiveGen) -> GenSummary {
        let n = live.env.num_agents();
        let progress: Vec<f32> = (0..n).map(|i| live.env.progress(i)).collect();
        let lap_times: Vec<Option<f32>> = (0..n).map(|i| live.env.lap_time(i)).collect();
        let ends: Vec<EndReason> = (0..n).map(|i| live.env.end_reason(i)).collect();
        let times: Vec<f32> = (0..n).map(|i| live.env.episode_time(i)).collect();
        let mut fitness = live.fitness.clone();
        if self.worlds() > 1 {
            for (f, x) in fitness.iter_mut().zip(self.extra_worlds_fitness()) {
                *f += x;
            }
        }
        let summary = summarize(
            self.generation(),
            &fitness,
            &progress,
            &lap_times,
            &ends,
            &times,
            self.level.track.length,
        );
        self.ga.evolve(&fitness);
        self.history.push(summary.clone());
        self.practice();
        summary
    }

    /// Son biten neslin en iyisi (yeni nesilde ilk sırada, değişmeden korunur)
    pub fn champion(&self) -> &[f32] {
        self.ga.genome(0)
    }
}

fn summarize(
    gen: u32,
    fitness: &[f32],
    progress: &[f32],
    lap_times: &[Option<f32>],
    ends: &[EndReason],
    times: &[f32],
    length: f32,
) -> GenSummary {
    let n = fitness.len();
    let order = Ga::rank(fitness);
    let best = order[0];
    let mut s = GenSummary {
        gen,
        population: n,
        best,
        best_fitness: fitness[best],
        mean_fitness: fitness.iter().sum::<f32>() / n as f32,
        best_progress: progress.iter().cloned().fold(f32::NEG_INFINITY, f32::max) / length,
        mean_progress: progress.iter().sum::<f32>() / n as f32 / length,
        mean_time_s: times.iter().sum::<f32>() / n as f32,
        ..GenSummary::default()
    };
    for i in 0..n {
        if let Some(t) = lap_times[i] {
            s.laps += 1;
            s.best_lap_time = Some(s.best_lap_time.map_or(t, |b: f32| b.min(t)));
        }
        s.ends.add(ends[i]);
    }
    s
}

/// İzleme kipinde adım adım yürüyen bir nesil denemesi
pub struct LiveGen {
    pub env: CarEnv,
    pub reward: ProgramReward,
    /// Birey başına toplam ödül
    pub fitness: Vec<f32>,
    /// Birey × terim toplamları (Canlı Kod'un satır yanı değerleri)
    pub terms: Vec<f32>,
    obs: Vec<f32>,
    act: Vec<f32>,
    rew: Vec<f32>,
    scratch: Vec<f32>,
    alive_before: Vec<bool>,
    pub step: u32,
    pub max_steps: u32,
}

impl LiveGen {
    /// Bütün arabalar bitti mi
    pub fn done(&self) -> bool {
        self.step >= self.max_steps || !self.env.alive().iter().any(|&a| a)
    }

    /// Bir adım ilerletir; nesil bittiyse `true`.
    pub fn step(&mut self, trainer: &Trainer) -> bool {
        if self.done() {
            return true;
        }
        let n = self.env.num_agents();
        let d = trainer.mlp.param_count();
        let od = self.env.spec().obs_dim;
        self.alive_before.copy_from_slice(self.env.alive());
        self.env.observations(&mut self.obs);
        let genomes = trainer.ga.genomes();
        for i in 0..n {
            if self.alive_before[i] {
                trainer.mlp.forward(
                    &genomes[i * d..(i + 1) * d],
                    &self.obs[i * od..(i + 1) * od],
                    &mut self.scratch,
                    &mut self.act[i * 2..(i + 1) * 2],
                );
            }
        }
        self.env.step(&self.act);
        self.reward.compute(self.env.fields(), &mut self.rew);
        if let Some(ends) = self.reward.end_requests() {
            if ends.iter().any(|&e| e) {
                let ends = ends.to_vec();
                self.env.end_agents(&ends);
            }
        }
        let nt = self.reward.terms().len();
        let tv = self.reward.term_values();
        for i in 0..n {
            if self.alive_before[i] {
                self.fitness[i] += self.rew[i];
                for k in 0..nt {
                    self.terms[i * nt + k] += tv[i * nt + k];
                }
            }
        }
        self.step += 1;
        self.done()
    }

    /// Bir arabanın son kararı: (direksiyon, gaz/fren)
    pub fn action(&self, i: usize) -> (f32, f32) {
        (self.act[i * 2], self.act[i * 2 + 1])
    }
}
