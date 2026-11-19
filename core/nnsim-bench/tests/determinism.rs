//! Determinizm testleri: sonuçlar iş parçacığı sayısına, parça büyüklüğüne ve
//! tekrar oynatmaya göre bit düzeyinde aynı olmalı.

use nnsim_algos::{evaluate_population, rollout_single, Ga, GaConfig};
use nnsim_core::BatchEnv;
use nnsim_envs::{CarEnv, CarEnvConfig, ProgressReward, Track};
use nnsim_nn::{Activation, Mlp};
use std::path::Path;
use std::sync::Arc;

fn setup() -> (Arc<Track>, CarEnvConfig, Mlp, Ga) {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content/tracks/oval_01.json");
    let track = Arc::new(Track::load(&path).unwrap());
    let cfg = CarEnvConfig {
        episode_s: 8.0,
        ..CarEnvConfig::default()
    };
    let probe = CarEnv::new(track.clone(), cfg.clone(), 1);
    let mlp = Mlp::new(&[probe.spec().obs_dim, 8, 2], Activation::Tanh);
    let ga = Ga::new(
        GaConfig {
            population: 48,
            elite: 4,
            parent_frac: 0.25,
            mutation_std: 0.1,
            seed: 7,
        },
        mlp.param_count(),
        |rng, g| mlp.init(rng, g),
    );
    (track, cfg, mlp, ga)
}

fn bits(v: &[f32]) -> Vec<u32> {
    v.iter().map(|x| x.to_bits()).collect()
}

#[test]
fn evaluation_does_not_depend_on_threads_or_chunking() {
    let (track, cfg, mlp, ga) = setup();
    let max_steps = (cfg.episode_s / cfg.dt) as usize;
    let make_env = |n: usize| CarEnv::new(track.clone(), cfg.clone(), n);
    let make_reward = |e: &CarEnv| ProgressReward::new(e.fields());
    let eval = |threads: usize, chunk: usize| {
        let pool = rayon::ThreadPoolBuilder::new()
            .num_threads(threads)
            .build()
            .unwrap();
        pool.install(|| {
            evaluate_population(
                ga.genomes(),
                &mlp,
                chunk,
                max_steps,
                &make_env,
                &make_reward,
                &["progress"],
            )
        })
    };
    let a = eval(1, 48);
    let b = eval(4, 8);
    let c = eval(3, 5);
    assert_eq!(bits(&a.fitness), bits(&b.fitness));
    assert_eq!(bits(&a.fitness), bits(&c.fitness));
    assert_eq!(a.agent_steps, b.agent_steps);
}

#[test]
fn replay_reproduces_population_fitness() {
    let (track, cfg, mlp, ga) = setup();
    let max_steps = (cfg.episode_s / cfg.dt) as usize;
    let make_env = |n: usize| CarEnv::new(track.clone(), cfg.clone(), n);
    let make_reward = |e: &CarEnv| ProgressReward::new(e.fields());
    let eval = evaluate_population(
        ga.genomes(),
        &mlp,
        8,
        max_steps,
        &make_env,
        &make_reward,
        &[],
    );
    let mut env = make_env(1);
    let mut reward = ProgressReward::new(env.fields());
    for i in [0usize, 5, 17, 47] {
        let ro = rollout_single(ga.genome(i), &mlp, &mut env, &mut reward, max_steps);
        assert_eq!(ro.reward.to_bits(), eval.fitness[i].to_bits(), "birey {i}");
    }
}
