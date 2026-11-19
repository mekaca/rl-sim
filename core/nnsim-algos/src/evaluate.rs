//! Popülasyon değerlendirme ve tek ajan tekrar oynatma.

use nnsim_core::{BatchEnv, RenderFrame, RewardFn};
use nnsim_nn::Mlp;
use rayon::prelude::*;

pub struct Evaluation {
    /// Birey başına toplam ödül (genetik algoritmanın uygunluk değeri)
    pub fitness: Vec<f32>,
    /// Simüle edilen toplam ajan-adım sayısı
    pub agent_steps: u64,
    /// İstenen alanların deneme sonundaki değerleri: `finals[alan][birey]`
    pub finals: Vec<Vec<f32>>,
    /// Ödül terimi sayısı
    pub num_terms: usize,
    /// Birey başına terim toplamları: birey × terim (Canlı Kod'un ödül çubukları için)
    pub term_totals: Vec<f32>,
}

type ChunkResult = (Vec<f32>, u64, Vec<Vec<f32>>, usize, Vec<f32>);

/// Popülasyonu `chunk` büyüklüğünde parçalara bölüp paralel değerlendirir: her parça kendi
/// ortamında, kendi iş parçacığında bir deneme yapar. Ajanlar birbirini etkilemediği ve
/// parçaların sonuçları sırayla birleştirildiği için sonuç iş parçacığı sayısından bağımsızdır.
pub fn evaluate_population<E, R, FE, FR>(
    genomes: &[f32],
    mlp: &Mlp,
    chunk: usize,
    max_steps: usize,
    make_env: &FE,
    make_reward: &FR,
    final_fields: &[&str],
) -> Evaluation
where
    E: BatchEnv,
    R: RewardFn,
    FE: Fn(usize) -> E + Sync,
    FR: Fn(&E) -> R + Sync,
{
    let d = mlp.param_count();
    assert!(chunk > 0);
    assert_eq!(genomes.len() % d, 0);
    let parts: Vec<ChunkResult> = genomes
        .par_chunks(chunk * d)
        .map(|g| run_chunk(g, mlp, max_steps, make_env, make_reward, final_fields))
        .collect();

    let mut fitness = Vec::with_capacity(genomes.len() / d);
    let mut agent_steps = 0;
    let mut finals = vec![Vec::new(); final_fields.len()];
    let mut num_terms = 0;
    let mut term_totals = Vec::new();
    for (f, s, fin, nt, tt) in parts {
        fitness.extend(f);
        agent_steps += s;
        for (dst, src) in finals.iter_mut().zip(fin) {
            dst.extend(src);
        }
        num_terms = nt;
        term_totals.extend(tt);
    }
    Evaluation {
        fitness,
        agent_steps,
        finals,
        num_terms,
        term_totals,
    }
}

fn run_chunk<E, R, FE, FR>(
    genomes: &[f32],
    mlp: &Mlp,
    max_steps: usize,
    make_env: &FE,
    make_reward: &FR,
    final_fields: &[&str],
) -> ChunkResult
where
    E: BatchEnv,
    R: RewardFn,
    FE: Fn(usize) -> E + Sync,
    FR: Fn(&E) -> R + Sync,
{
    let d = mlp.param_count();
    let n = genomes.len() / d;
    let mut env = make_env(n);
    let mut reward = make_reward(&env);
    let od = env.spec().obs_dim;
    let ad = env.spec().act_dim;
    assert_eq!(od, mlp.input_dim());
    assert_eq!(ad, mlp.output_dim());
    env.reset(&vec![0u64; n]);

    let nt = reward.terms().len();
    let mut obs = vec![0.0; n * od];
    let mut act = vec![0.0; n * ad];
    let mut rew = vec![0.0; n];
    let mut fit = vec![0.0f32; n];
    let mut terms = vec![0.0f32; n * nt];
    let mut alive_before = vec![false; n];
    let mut scratch = vec![0.0; mlp.scratch_len()];
    let mut steps = 0u64;

    for _ in 0..max_steps {
        alive_before.copy_from_slice(env.alive());
        let n_alive = alive_before.iter().filter(|&&a| a).count();
        if n_alive == 0 {
            break;
        }
        env.observations(&mut obs);
        for i in 0..n {
            if alive_before[i] {
                mlp.forward(
                    &genomes[i * d..(i + 1) * d],
                    &obs[i * od..(i + 1) * od],
                    &mut scratch,
                    &mut act[i * ad..(i + 1) * ad],
                );
            }
        }
        env.step(&act);
        reward.compute(env.fields(), &mut rew);
        if let Some(ends) = reward.end_requests() {
            if ends.iter().any(|&e| e) {
                env.end_agents(ends);
            }
        }
        let tv = reward.term_values();
        for i in 0..n {
            if alive_before[i] {
                fit[i] += rew[i];
                for k in 0..nt {
                    terms[i * nt + k] += tv[i * nt + k];
                }
            }
        }
        steps += n_alive as u64;
    }

    let fields = env.fields();
    let finals = final_fields
        .iter()
        .map(|name| {
            let idx = fields
                .index(name)
                .unwrap_or_else(|| panic!("ortamda {name} alanı yok"));
            let w = fields.width(idx);
            let data = fields.get(idx);
            (0..n).map(|i| data[i * w]).collect()
        })
        .collect();
    (fit, steps, finals, nt, terms)
}

/// Tek bir bireyin denemesinin kaydı (nesil hayaletleri ve davranış analizi için)
#[derive(Clone, Debug, Default)]
pub struct Rollout {
    pub reward: f32,
    pub steps: u32,
    pub xs: Vec<f32>,
    pub ys: Vec<f32>,
    pub headings: Vec<f32>,
    /// Terim toplamları
    pub term_totals: Vec<f32>,
}

/// Tek bir bireyi tek ajanlı bir ortamda baştan sona oynatır ve yörüngesini kaydeder.
/// Ortam deterministik olduğu için sonuç, popülasyon değerlendirmesindekiyle aynıdır.
pub fn rollout_single<E: BatchEnv, R: RewardFn>(
    genome: &[f32],
    mlp: &Mlp,
    env: &mut E,
    reward: &mut R,
    max_steps: usize,
) -> Rollout {
    assert_eq!(env.num_agents(), 1);
    env.reset(&[0]);
    let od = env.spec().obs_dim;
    let ad = env.spec().act_dim;
    let nt = reward.terms().len();
    let mut obs = vec![0.0; od];
    let mut act = vec![0.0; ad];
    let mut rew = [0.0f32];
    let mut scratch = vec![0.0; mlp.scratch_len()];
    let mut frame = RenderFrame::default();
    let mut out = Rollout {
        term_totals: vec![0.0; nt],
        ..Default::default()
    };

    let record = |env: &E, frame: &mut RenderFrame, out: &mut Rollout| {
        env.render_state(&[0], frame);
        out.xs.push(frame.x[0]);
        out.ys.push(frame.y[0]);
        out.headings.push(frame.heading[0]);
    };
    record(env, &mut frame, &mut out);
    for _ in 0..max_steps {
        if !env.alive()[0] {
            break;
        }
        env.observations(&mut obs);
        mlp.forward(genome, &obs, &mut scratch, &mut act);
        env.step(&act);
        reward.compute(env.fields(), &mut rew);
        if let Some(ends) = reward.end_requests() {
            if ends[0] {
                env.end_agents(ends);
            }
        }
        out.reward += rew[0];
        for (t, v) in out.term_totals.iter_mut().zip(reward.term_values()) {
            *t += v;
        }
        out.steps += 1;
        record(env, &mut frame, &mut out);
    }
    out
}
