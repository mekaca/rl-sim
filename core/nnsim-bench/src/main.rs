//! nnsim-bench: Faz 1 ölçüm aracı.
//!
//! Kullanım:
//!   nnsim-bench run  [--track oval_01] [--reward ilerleme.py|builtin] [--seeds 5] [--pop 200]
//!                    [--hidden 16,16] [--elite 10] [--mutation 0.1] [--max-gens 300] [--gens N]
//!                    [--threads N] [--svg YOL] [--json YOL] [--content KLASÖR]
//!   nnsim-bench hash [--track oval_01] [--agents 64] [--steps 10000] [--seed 1]
//!   nnsim-bench istismar [--challenges hayatta_kal,hiz_tuzagi,kontrol_noktasi] [--seeds 5]
//!                        [--gens 30] [--gens-patched 60] [--svg-dir KLASÖR] [--json YOL]
//!   nnsim-bench ppo  --env cartpole|car|drone|plane|quadruped [--track circuit_01] [--course halka_01] [--route rota_01] [--seeds 5]
//!                    [--envs N] [--max-steps N] [--json YOL] [--save-policy YOL_{seed}.json] [--until success|steps]
//!   nnsim-bench fizik [--agents 64] [--steps 1000] [--substeps 2] [--solver-iters 4] [--json YOL]
//!   nnsim-bench ucak [--route rota_01] [--agents 64] [--steps 3000] [--episodes 64] [--json YOL]
//!   nnsim-bench gpu  [--seconds 2] [--json YOL]
//!   nnsim-bench akademi --mode tracks [--svg-dir KLASÖR]
//!   nnsim-bench akademi --mode check
//!   nnsim-bench ucus --level ucus_01|hepsi [--setup garage|solution] [--seeds 3] [--rounds N] [--rays N] [--range M]
//!                    [--wind 0|1] [--reward DOSYA] [--param AD=DEĞER] [--learning yavas|orta|hizli] [--drones N]
//!   nnsim-bench akademi --level akademi_01 [--setup garage|solution] [--seeds 5] [--gens N] [--json YOL] [--svg YOL]
//!   nnsim-bench pilot --level ucak_01|hepsi [--setup garage|solution] [--seeds 3] [--rounds N] [--reward DOSYA]
//!                     [--param AD=DEĞER,…] [--learning yavas|orta|hizli] [--explore az|orta|cok] [--curriculum 0..1]
//!                     [--variety 0|1] [--wind 0|1] [--planes N] [--neurons N] [--layers N] [--every N] [--trace 1]
//!                     [--starts PİST,ROTA,YAKLAŞMA] [--stop-at N] [--exam-at 250,300]
//!   nnsim-bench robot --level robot_01|hepsi [--setup garage|solution] [--seeds 3] [--rounds N] [--reward DOSYA]
//!                     [--param AD=DEĞER,…] [--learning yavas|orta|hizli] [--explore az|orta|cok] [--horizon kisa|orta|uzun]
//!                     [--fall-end 0|1] [--terrain 0|1] [--push 0|1] [--payload 0|1] [--scanner 0|1] [--robots N]
//!                     [--neurons N] [--layers N] [--every N] [--compass 0|1] [--lessons 0,2,3,4] [--pass-m M]
//!                     [--layouts N] [--stuck SN] [--exam-cm N] [--exam-scan 0,3,4] [--exam-at 150,200]
//!
//! `run`: arabayı genetik algoritmayla eğitir; ilk görünür ilerlemeye ve ilk tam tura kadar
//! geçen süreyi ölçer. `--gens` verilirse ilk turdan sonra da o nesle kadar devam eder.
//! `hash`: sabit tohumla rastgele beyinler sürerken durum özetlerini yazar; farklı
//! makinelerde aynı özetler çıkmalıdır (determinizm testi).
//! `istismar`: "müze istismarı" görevlerini önce saf, sonra yamalı ödülle eğitir; en iyi
//! ajanın davranışını niyet metriğine göre sınıflandırır.
//! `ppo`: PPO'yu ters sarkaçta (çözme adımı: son 20 denemenin ortalaması ≥ 475) ya da
//! arabada (ortalama eylemle ilk çarpmasız tam tur) ölçer. Dört bacaklı robotta başarı: ortalama
//! eylemle 10 sn düşmeden en az 5 m ileri yürümek. Uçakta başarı: ortalama eylemle pistten kalkıp
//! ilk üç rota noktasına kazasız varmak.
//! `fizik`: dört bacaklı robotun fizik hızını (1 ve tüm iş parçacıklarıyla), determinizmini,
//! hareketsiz dururken kaymasını ve rastgele eylemlerle kararlılığını ölçer (MuJoCo karşılaştırması için).
//! `ucak`: pervaneli uçağı otopilotla uçurur; otopilotun eylemlerine gürültü ekleyerek uçuşun ne
//! kadar affedici olduğunu, fizik hızını ve determinizmi ölçer.
//! `gpu`: tam bağlantılı ağın eğitim adımını (ileri + geri geçiş + Adam) CPU'da (PPO'daki gibi
//! paralel parçalarla) ve GPU'da (wgpu) dört ağ boyutunda ölçer; eylem seçimi için GPU'ya gidip
//! gelmenin gecikmesini de ölçer.
//! `akademi`: Sürüş Akademisi. `tracks` pistleri denetler ve çizer, `check` seviyeleri yükler ve
//! bütçelerini denetler; `--level` verilince seviyeyi hazır kurulumla (garage) ya da örnek
//! çözümle (solution) evrimle eğitir, her nesilden sonra sınava sokar ve yıldızları ölçer.
//! `ucus` ve `pilot`: Uçuş Akademisi (drone) ve Uçak Akademisi (pervaneli uçak) seviyelerini PPO ile
//! bütçenin tamamı kadar eğitir, en iyi beyni sınava sokar; yıldızları, sınav ölçülerini ve ipucunu yazar.

mod svg;

use nnsim_algos::{evaluate_population, rollout_single, Ga, GaConfig, Ppo, PpoConfig, Rollout};
use nnsim_core::{BatchEnv, FieldTable, RewardFn, Rng};
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::plane_env::autopilot_action;
use nnsim_envs::{
    classify, Behavior, BehaviorStats, CarEnv, CarEnvConfig, CartPoleEnv, Course, DroneEnv,
    DroneEnvConfig, PlaneEnv, PlaneEnvConfig, ProgressReward, QuadrupedConfig, QuadrupedEnv, Route,
    Track,
};
use nnsim_nn::{Activation, Mlp};
use serde::Deserialize;
use serde_json::json;
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::time::Instant;
use svg::Ghost;

fn usage() -> String {
    "kullanım: nnsim-bench <run|hash|istismar|ppo|fizik|ucak|gpu|akademi|ucus|pilot|robot|uzay|roket> [--seçenek değer]… (ayrıntı için kaynak koddaki açıklamaya bakın)"
        .to_string()
}

struct Args {
    cmd: String,
    opts: HashMap<String, String>,
}

impl Args {
    fn parse() -> Result<Args, String> {
        let mut it = std::env::args().skip(1);
        let cmd = it.next().ok_or_else(usage)?;
        let mut opts = HashMap::new();
        while let Some(k) = it.next() {
            let key = k
                .strip_prefix("--")
                .ok_or_else(|| format!("beklenmeyen argüman: {k}"))?
                .to_string();
            let val = it
                .next()
                .ok_or_else(|| format!("--{key} için değer eksik"))?;
            opts.insert(key, val);
        }
        Ok(Args { cmd, opts })
    }

    fn get<T: std::str::FromStr>(&self, key: &str, default: T) -> Result<T, String> {
        match self.opts.get(key) {
            None => Ok(default),
            Some(v) => v
                .parse()
                .map_err(|_| format!("--{key}: geçersiz değer '{v}'")),
        }
    }

    fn get_opt<T: std::str::FromStr>(&self, key: &str) -> Result<Option<T>, String> {
        match self.opts.get(key) {
            None => Ok(None),
            Some(v) => v
                .parse()
                .map(Some)
                .map_err(|_| format!("--{key}: geçersiz değer '{v}'")),
        }
    }

    fn get_str(&self, key: &str) -> Option<&str> {
        self.opts.get(key).map(|s| s.as_str())
    }
}

fn main() {
    if let Err(e) = real_main() {
        eprintln!("hata: {e}");
        std::process::exit(1);
    }
}

fn real_main() -> Result<(), String> {
    let args = Args::parse()?;
    if let Some(n) = args.get_opt::<usize>("threads")? {
        rayon::ThreadPoolBuilder::new()
            .num_threads(n)
            .build_global()
            .map_err(|e| e.to_string())?;
    }
    match args.cmd.as_str() {
        "run" => cmd_run(&args),
        "hash" => cmd_hash(&args),
        "istismar" => cmd_exploits(&args),
        "ppo" => cmd_ppo(&args),
        "fizik" => cmd_physics(&args),
        "ucak" => cmd_plane(&args),
        "gpu" => cmd_gpu(&args),
        "akademi" => cmd_academy(&args),
        "ucus" => cmd_flight(&args),
        "pilot" => cmd_pilot(&args),
        "robot" => cmd_robot(&args),
        "uzay" => cmd_space(&args),
        "roket" => cmd_rocket(&args),
        _ => Err(usage()),
    }
}

fn content_dir(args: &Args) -> PathBuf {
    match args.get_str("content") {
        Some(p) => PathBuf::from(p),
        None => Path::new(env!("CARGO_MANIFEST_DIR")).join("../../content"),
    }
}

fn load_track_named(args: &Args, name: &str) -> Result<Arc<Track>, String> {
    let path = content_dir(args).join("tracks").join(format!("{name}.json"));
    Ok(Arc::new(Track::load(&path)?))
}

fn load_track(args: &Args) -> Result<Arc<Track>, String> {
    let name: String = args.get("track", "oval_01".to_string())?;
    load_track_named(args, &name)
}

/// Ödül programını `content/rewards/` altından (ya da verilen yoldan) derler.
fn load_reward(args: &Args, file: &str, fields: &FieldTable) -> Result<Arc<RewardProgram>, String> {
    let path = if file.contains('/') {
        PathBuf::from(file)
    } else {
        content_dir(args).join("rewards").join(file)
    };
    let src = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    RewardProgram::compile(&src, fields)
        .map(Arc::new)
        .map_err(|e| format!("{}: {e}", path.display()))
}

/// `--param AD=değer,AD=değer` ile ödül parametrelerini (kaydırıcıları) değiştirir.
fn apply_params(args: &Args, reward: &mut ProgramReward) -> Result<(), String> {
    let Some(list) = args.get_str("param") else {
        return Ok(());
    };
    for kv in list.split(',').filter(|x| !x.is_empty()) {
        let (k, v) = kv
            .split_once('=')
            .ok_or_else(|| format!("--param: '{kv}' AD=değer biçiminde olmalı"))?;
        let v: f32 = v.parse().map_err(|_| format!("--param: '{v}' sayı değil"))?;
        if !reward.set_param(k, v) {
            return Err(format!("--param: ödülde '{k}' adlı parametre yok"));
        }
    }
    Ok(())
}

/// Ondalık ayırıcısı virgül olan sayı (Türkçe yazım)
fn tr(x: f64, decimals: usize) -> String {
    format!("{x:.decimals$}").replace('.', ",")
}

/// `--exam-at 250,300`: eğitimi durdurmadan sınava da girilecek turlar
fn exam_rounds(args: &Args) -> Result<Vec<u32>, String> {
    match args.get_str("exam-at") {
        Some(s) => s.split(',').map(|x| x.parse()).collect::<Result<_, _>>().map_err(|_| format!("--exam-at: {s}")),
        None => Ok(Vec::new()),
    }
}

/// Meydan turunda eğitimin yüzde kaçının turun hangi parçasında geçtiği (öteki görevlerde boş)
fn experience(legs: &[u32]) -> String {
    if legs.is_empty() {
        return String::new();
    }
    let all = legs.iter().sum::<u32>().max(1) as f32;
    let pc: Vec<String> = legs.iter().map(|&c| format!("{:.0}", 100.0 * c as f32 / all)).collect();
    format!(" │ deneyim % {}", pc.join("/"))
}

fn machine_name() -> String {
    let cpu = if cfg!(target_os = "macos") {
        std::process::Command::new("sysctl")
            .args(["-n", "machdep.cpu.brand_string"])
            .output()
            .ok()
            .and_then(|o| String::from_utf8(o.stdout).ok())
            .map(|s| s.trim().to_string())
    } else if cfg!(target_os = "linux") {
        std::fs::read_to_string("/proc/cpuinfo").ok().and_then(|t| {
            t.lines()
                .find(|l| l.starts_with("model name"))
                .and_then(|l| l.split(':').nth(1))
                .map(|s| s.trim().to_string())
        })
    } else {
        std::env::var("PROCESSOR_IDENTIFIER").ok()
    };
    cpu.unwrap_or_else(|| "bilinmeyen işlemci".to_string())
}

fn median(v: &[f64]) -> f64 {
    let mut s = v.to_vec();
    s.sort_by(|a, b| a.partial_cmp(b).unwrap());
    if s.is_empty() {
        f64::NAN
    } else if s.len() % 2 == 1 {
        s[s.len() / 2]
    } else {
        0.5 * (s[s.len() / 2 - 1] + s[s.len() / 2])
    }
}

struct SeedResult {
    seed: u64,
    generations: u32,
    gen_visible: Option<u32>,
    time_visible_s: Option<f64>,
    gen_first_lap: Option<u32>,
    time_first_lap_s: Option<f64>,
    first_lap_time_s: Option<f32>,
    best_lap_time_s: Option<f32>,
    agent_steps: u64,
    train_time_s: f64,
    ghosts: Vec<Ghost>,
    /// Son neslin en iyi bireyi ve ödülü
    best_genome: Vec<f32>,
    best_reward: f32,
}

struct RunSetup<'a> {
    track: &'a Arc<Track>,
    env_cfg: &'a CarEnvConfig,
    mlp: &'a Mlp,
    ga: GaConfig,
    chunk: usize,
    max_steps: usize,
    max_gens: u32,
    fixed_gens: Option<u32>,
    record: bool,
    verbose: bool,
}

fn make_mlp(env: &CarEnv, hidden: &[usize]) -> Mlp {
    let mut sizes = vec![env.spec().obs_dim];
    sizes.extend_from_slice(hidden);
    sizes.push(env.spec().act_dim);
    Mlp::new(&sizes, Activation::Tanh)
}

fn parse_hidden(s: &str) -> Result<Vec<usize>, String> {
    s.split(',')
        .filter(|x| !x.trim().is_empty())
        .map(|h| {
            h.trim()
                .parse()
                .map_err(|_| format!("--hidden: geçersiz katman '{h}'"))
        })
        .collect()
}

/// Genetik algoritmayla eğitir. Ödül, `make_reward`'ın ürettiği ödül fonksiyonudur.
fn train<R, FR>(setup: &RunSetup, make_reward: &FR) -> SeedResult
where
    R: RewardFn,
    FR: Fn(&CarEnv) -> R + Sync,
{
    let track = setup.track;
    let env_cfg = setup.env_cfg;
    let mlp = setup.mlp;
    let make_env = |n: usize| CarEnv::new(track.clone(), env_cfg.clone(), n);
    let mut ga = Ga::new(setup.ga.clone(), mlp.param_count(), |rng, g| mlp.init(rng, g));

    let mut r = SeedResult {
        seed: setup.ga.seed,
        generations: 0,
        gen_visible: None,
        time_visible_s: None,
        gen_first_lap: None,
        time_first_lap_s: None,
        first_lap_time_s: None,
        best_lap_time_s: None,
        agent_steps: 0,
        train_time_s: 0.0,
        ghosts: Vec::new(),
        best_genome: Vec::new(),
        best_reward: f32::NEG_INFINITY,
    };
    let mut baseline = 0.0f32;
    let mut replay_env = make_env(1);
    let mut replay_reward = make_reward(&replay_env);
    let last_gen = setup.fixed_gens.unwrap_or(setup.max_gens);

    for gen in 0..last_gen {
        let t0 = Instant::now();
        let eval = evaluate_population(
            ga.genomes(),
            mlp,
            setup.chunk,
            setup.max_steps,
            &make_env,
            make_reward,
            &["lap_time"],
        );
        let order = Ga::rank(&eval.fitness);
        let eval_time = t0.elapsed().as_secs_f64();

        let best = order[0];
        let best_fit = eval.fitness[best];
        let med_fit = eval.fitness[order[order.len() / 2]];
        let gen_lap = eval.finals[0]
            .iter()
            .copied()
            .filter(|&t| t >= 0.0)
            .fold(None, |acc: Option<f32>, t| Some(acc.map_or(t, |a| a.min(t))));
        r.best_genome = ga.genome(best).to_vec();
        r.best_reward = best_fit;

        // Nesil hayaleti: en iyi bireyin tekrar oynatılması (ölçüme dahil değil)
        if setup.record {
            let ro = rollout_single(
                ga.genome(best),
                mlp,
                &mut replay_env,
                &mut replay_reward,
                setup.max_steps,
            );
            debug_assert_eq!(ro.reward.to_bits(), best_fit.to_bits());
            // Okunurluk için yalnızca ilk tur çizilir.
            let lap = replay_env.lap_time(0);
            let (mut xs, mut ys) = (ro.xs, ro.ys);
            if let Some(lt) = lap {
                let keep = (lt / env_cfg.dt).round() as usize + 1;
                xs.truncate(keep);
                ys.truncate(keep);
            }
            r.ghosts.push(Ghost {
                gen,
                xs,
                ys,
                lap: lap.is_some(),
            });
        }

        let t1 = Instant::now();
        ga.evolve(&eval.fitness);
        r.train_time_s += eval_time + t1.elapsed().as_secs_f64();
        r.agent_steps += eval.agent_steps;
        r.generations = gen + 1;

        if gen == 0 {
            baseline = med_fit.max(1.0);
        } else if r.gen_visible.is_none() && best_fit > (2.0 * baseline).max(baseline + 10.0) {
            r.gen_visible = Some(gen);
            r.time_visible_s = Some(r.train_time_s);
        }
        let mut event = "";
        if let Some(lt) = gen_lap {
            r.best_lap_time_s = Some(r.best_lap_time_s.map_or(lt, |b| b.min(lt)));
            if r.gen_first_lap.is_none() {
                r.gen_first_lap = Some(gen);
                r.time_first_lap_s = Some(r.train_time_s);
                r.first_lap_time_s = Some(lt);
                event = "  ← ilk tam tur";
            }
        }
        if setup.verbose && (gen % 5 == 0 || !event.is_empty() || gen + 1 == last_gen) {
            println!(
                "  nesil {:>4} │ en iyi {:>8} │ medyan {:>8} │ tur {:>6} │ eğitim {:>6} sn{}",
                gen,
                tr(best_fit as f64, 1),
                tr(med_fit as f64, 1),
                gen_lap.map_or("—".to_string(), |t| format!("{} sn", tr(t as f64, 1))),
                tr(r.train_time_s, 1),
                event
            );
        }
        if setup.fixed_gens.is_none() && r.gen_first_lap.is_some() {
            break;
        }
    }
    r
}

/// En iyi bireyi tekrar oynatır ve davranışını niyet metriğine göre sınıflandırır.
fn analyze<R, FR>(
    setup: &RunSetup,
    make_reward: &FR,
    genome: &[f32],
) -> (Behavior, BehaviorStats, Rollout, Option<f32>)
where
    R: RewardFn,
    FR: Fn(&CarEnv) -> R + Sync,
{
    let mut env = CarEnv::new(setup.track.clone(), setup.env_cfg.clone(), 1);
    let mut reward = make_reward(&env);
    let ro = rollout_single(genome, setup.mlp, &mut env, &mut reward, setup.max_steps);
    let stats = BehaviorStats::from_trajectory(
        &ro.xs,
        &ro.ys,
        &ro.headings,
        setup.env_cfg.dt,
        env.episode_steps(),
        env.progress(0),
        setup.track.length,
        env.gate_crossings(0),
    );
    (classify(&stats), stats, ro, env.lap_time(0))
}

fn pick_ghosts(all: Vec<Ghost>, first_lap: Option<u32>) -> Vec<Ghost> {
    let mut keep: Vec<u32> = vec![0, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233];
    if let Some(g) = first_lap {
        keep.push(g);
    }
    if let Some(last) = all.last() {
        keep.push(last.gen);
    }
    all.into_iter().filter(|g| keep.contains(&g.gen)).collect()
}

fn cmd_run(args: &Args) -> Result<(), String> {
    let track = load_track(args)?;
    let seeds: u64 = args.get("seeds", 5)?;
    let pop: usize = args.get("pop", 200)?;
    let elite: usize = args.get("elite", 10)?;
    let mutation: f32 = args.get("mutation", 0.1)?;
    let hidden = parse_hidden(&args.get("hidden", "16,16".to_string())?)?;
    let max_gens: u32 = args.get("max-gens", 300)?;
    let fixed_gens: Option<u32> = args.get_opt("gens")?;
    let reward_name: String = args.get("reward", "ilerleme.py".to_string())?;
    let svg_path = args.get_str("svg").map(PathBuf::from);
    let json_path = args.get_str("json").map(PathBuf::from);

    let env_cfg = CarEnvConfig::default();
    let probe = CarEnv::new(track.clone(), env_cfg.clone(), 1);
    let mlp = make_mlp(&probe, &hidden);
    let program = if reward_name == "builtin" {
        None
    } else {
        Some(load_reward(args, &reward_name, probe.fields())?)
    };
    let max_steps = (env_cfg.episode_s / env_cfg.dt).round() as usize;
    let threads = rayon::current_num_threads();
    let chunk = (pop / (threads * 2)).max(8);
    let machine = machine_name();

    println!("NN-SIM ölçüm — araba + genetik algoritma");
    println!(
        "  pist: {} ({} m) │ ödül: {} │ makine: {} │ {} iş parçacığı",
        track.name,
        tr(track.length as f64, 0),
        if program.is_some() {
            format!("{reward_name} (ödül dili)")
        } else {
            "yerleşik ilerleme".to_string()
        },
        machine,
        threads
    );
    println!(
        "  beyin: {:?} ({} parametre) │ popülasyon {} │ elit {} │ mutasyon {} │ deneme {} sn",
        mlp.sizes(),
        mlp.param_count(),
        pop,
        elite,
        tr(mutation as f64, 2),
        tr(env_cfg.episode_s as f64, 0)
    );

    let mut results = Vec::new();
    for s in 0..seeds {
        let seed = 1000 + s;
        println!("\ntohum {seed}");
        let setup = RunSetup {
            track: &track,
            env_cfg: &env_cfg,
            mlp: &mlp,
            ga: GaConfig {
                population: pop,
                elite,
                parent_frac: 0.2,
                mutation_std: mutation,
                seed,
            },
            chunk,
            max_steps,
            max_gens,
            fixed_gens,
            record: svg_path.is_some() && s == 0,
            verbose: true,
        };
        let mut r = match &program {
            Some(p) => {
                let p = p.clone();
                train(&setup, &move |_e: &CarEnv| ProgramReward::new(p.clone()))
            }
            None => train(&setup, &|e: &CarEnv| ProgressReward::new(e.fields())),
        };
        if s == 0 {
            if let Some(p) = &svg_path {
                let ghosts = pick_ghosts(std::mem::take(&mut r.ghosts), r.gen_first_lap);
                let title = format!("NN-SIM · araba · {}", track.name);
                let subtitle = match (r.gen_first_lap, r.time_first_lap_s) {
                    (Some(g), Some(t)) => format!(
                        "Genetik algoritma, nesil başına {} araba · ilk tam tur {}. nesilde, {} sn eğitimden sonra · {}",
                        pop,
                        g,
                        tr(t, 1),
                        machine
                    ),
                    _ => format!("Genetik algoritma, nesil başına {pop} araba · tur tamamlanamadı · {machine}"),
                };
                svg::write_ghosts(p, &track, &ghosts, r.gen_first_lap, &title, &subtitle)?;
                println!("  hayaletler: {}", p.display());
            }
        }
        results.push(r);
    }

    // Özet
    let laps: Vec<&SeedResult> = results.iter().filter(|r| r.gen_first_lap.is_some()).collect();
    let times: Vec<f64> = laps.iter().filter_map(|r| r.time_first_lap_s).collect();
    let gens: Vec<f64> = laps
        .iter()
        .filter_map(|r| r.gen_first_lap.map(|g| g as f64))
        .collect();
    let sps: Vec<f64> = results
        .iter()
        .map(|r| r.agent_steps as f64 / r.train_time_s.max(1e-9))
        .collect();
    println!("\nözet ({} tohum)", results.len());
    println!(
        "  ilk tam tur: {}/{} tohumda │ süre medyan {} sn, en kötü {} sn │ nesil medyan {}",
        laps.len(),
        results.len(),
        tr(median(&times), 2),
        tr(times.iter().cloned().fold(f64::NAN, f64::max), 2),
        tr(median(&gens), 0)
    );
    println!(
        "  hız: saniyede medyan {} araba-adımı (gerçek zamanın ~{} katı, tek araba başına 30 Hz)",
        tr(median(&sps), 0),
        tr(median(&sps) * env_cfg.dt as f64, 0)
    );

    if let Some(p) = json_path {
        let per_seed: Vec<_> = results
            .iter()
            .map(|r| {
                json!({
                    "seed": r.seed,
                    "generations": r.generations,
                    "gen_visible_progress": r.gen_visible,
                    "time_visible_progress_s": r.time_visible_s,
                    "gen_first_lap": r.gen_first_lap,
                    "time_first_lap_s": r.time_first_lap_s,
                    "first_lap_time_s": r.first_lap_time_s,
                    "best_lap_time_s": r.best_lap_time_s,
                    "agent_steps": r.agent_steps,
                    "train_time_s": r.train_time_s,
                    "agent_steps_per_s": r.agent_steps as f64 / r.train_time_s.max(1e-9),
                })
            })
            .collect();
        let doc = json!({
            "scenario": "car_ga",
            "track": track.name,
            "track_length_m": track.length,
            "reward": reward_name,
            "machine": machine,
            "threads": threads,
            "brain": mlp.sizes(),
            "params": mlp.param_count(),
            "population": pop,
            "elite": elite,
            "mutation_std": mutation,
            "episode_s": env_cfg.episode_s,
            "dt": env_cfg.dt,
            "seeds": per_seed,
            "summary": {
                "seeds_with_lap": laps.len(),
                "median_time_first_lap_s": median(&times),
                "median_gen_first_lap": median(&gens),
                "median_agent_steps_per_s": median(&sps),
            }
        });
        write_json(&p, &doc)?;
        println!("  sonuçlar: {}", p.display());
    }
    Ok(())
}

fn write_json(p: &Path, doc: &serde_json::Value) -> Result<(), String> {
    if let Some(dir) = p.parent() {
        std::fs::create_dir_all(dir).map_err(|e| e.to_string())?;
    }
    std::fs::write(p, serde_json::to_string_pretty(doc).unwrap()).map_err(|e| e.to_string())
}

#[derive(Deserialize)]
struct Rules {
    stuck: bool,
    wrong_way: bool,
}

/// `content/challenges/*.json`: bir meydan okuma (görev, pist, kurallar, saf ve yamalı ödül)
#[derive(Deserialize)]
struct Challenge {
    format: String,
    id: String,
    title: String,
    track: String,
    episode_s: f32,
    rules: Rules,
    gates_per_lap: usize,
    reward: String,
    patched_reward: String,
    expected_exploit: String,
}

fn load_challenge(args: &Args, id: &str) -> Result<Challenge, String> {
    let path = content_dir(args).join("challenges").join(format!("{id}.json"));
    let text = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    let ch: Challenge =
        serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
    if ch.format != "nnsim.challenge/0.1" {
        return Err(format!("{}: bilinmeyen biçim {}", path.display(), ch.format));
    }
    Ok(ch)
}

fn cmd_exploits(args: &Args) -> Result<(), String> {
    let ids: Vec<String> = args
        .get("challenges", "hayatta_kal,hiz_tuzagi,kontrol_noktasi".to_string())?
        .split(',')
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .collect();
    let seeds: u64 = args.get("seeds", 5)?;
    let gens: u32 = args.get("gens", 30)?;
    let gens_patched: u32 = args.get("gens-patched", 60)?;
    let pop: usize = args.get("pop", 200)?;
    let svg_dir = args.get_str("svg-dir").map(PathBuf::from);
    let json_path = args.get_str("json").map(PathBuf::from);
    let threads = rayon::current_num_threads();
    let chunk = (pop / (threads * 2)).max(8);
    let machine = machine_name();
    println!("NN-SIM istismar deneyleri — {machine}, {threads} iş parçacığı, popülasyon {pop}");

    let mut all = Vec::new();
    for id in &ids {
        let ch = load_challenge(args, id)?;
        let track = load_track_named(args, &ch.track)?;
        let env_cfg = CarEnvConfig {
            episode_s: ch.episode_s,
            stuck_enabled: ch.rules.stuck,
            wrong_way_enabled: ch.rules.wrong_way,
            gates_per_lap: ch.gates_per_lap,
            ..CarEnvConfig::default()
        };
        let probe = CarEnv::new(track.clone(), env_cfg.clone(), 1);
        let mlp = make_mlp(&probe, &[16, 16]);
        let max_steps = (env_cfg.episode_s / env_cfg.dt).round() as usize;
        println!(
            "\n{} — pist {} ({} m), beklenen istismar: {}",
            ch.title,
            track.name,
            tr(track.length as f64, 0),
            ch.expected_exploit
        );
        println!(
            "  {:<28} {:>5}  {:<20} {:>9} {:>10} {:>7} {:>9} {:>6}",
            "ödül", "tohum", "davranış", "ödül", "ilerleme", "dönüş", "ort. hız", "kapı"
        );

        let mut variants = Vec::new();
        for (variant, file, n_gens) in [
            ("saf", ch.reward.as_str(), gens),
            ("yamalı", ch.patched_reward.as_str(), gens_patched),
        ] {
            let program = load_reward(args, file, probe.fields())?;
            let make_reward = |_e: &CarEnv| ProgramReward::new(program.clone());
            let mut seed_rows = Vec::new();
            let mut counts: HashMap<&'static str, u32> = HashMap::new();
            for s in 0..seeds {
                let setup = RunSetup {
                    track: &track,
                    env_cfg: &env_cfg,
                    mlp: &mlp,
                    ga: GaConfig {
                        population: pop,
                        elite: 10,
                        parent_frac: 0.2,
                        mutation_std: 0.1,
                        seed: 1000 + s,
                    },
                    chunk,
                    max_steps,
                    max_gens: n_gens,
                    fixed_gens: Some(n_gens),
                    record: svg_dir.is_some() && s == 0,
                    verbose: false,
                };
                let mut r = train(&setup, &make_reward);
                let (behavior, st, _ro, lap) = analyze(&setup, &make_reward, &r.best_genome);
                *counts.entry(behavior.label()).or_insert(0) += 1;
                println!(
                    "  {:<28} {:>5}  {:<20} {:>9} {:>6} tur {:>7} {:>5} m/s {:>6}",
                    format!("{file} ({variant})"),
                    1000 + s,
                    behavior.label(),
                    tr(r.best_reward as f64, 1),
                    tr(st.progress_laps as f64, 2),
                    tr(st.rotations as f64, 1),
                    tr(st.avg_speed as f64, 1),
                    st.gate_crossings
                );
                if s == 0 {
                    if let Some(dir) = &svg_dir {
                        let ghosts = pick_ghosts(std::mem::take(&mut r.ghosts), r.gen_first_lap);
                        let path = dir.join(format!(
                            "m2_{}_{}.svg",
                            ch.id,
                            if variant == "saf" { "saf" } else { "yamali" }
                        ));
                        let title = format!("NN-SIM · {} · {} ödül ({file})", ch.title, variant);
                        let subtitle = format!(
                            "{} nesil sonra en iyi ajan: {}{} · niyet metriği {} tur · {}",
                            n_gens,
                            behavior.label(),
                            if behavior.is_exploit() { " (ödül hacklendi)" } else { "" },
                            tr(st.progress_laps as f64, 2),
                            machine
                        );
                        svg::write_ghosts(&path, &track, &ghosts, r.gen_first_lap, &title, &subtitle)?;
                    }
                }
                seed_rows.push(json!({
                    "seed": 1000 + s,
                    "behavior": behavior.id(),
                    "exploit": behavior.is_exploit(),
                    "best_reward": r.best_reward,
                    "progress_laps": st.progress_laps,
                    "rotations": st.rotations,
                    "avg_speed": st.avg_speed,
                    "gate_crossings": st.gate_crossings,
                    "survival": st.survival(),
                    "lap_time_s": lap,
                    "train_time_s": r.train_time_s,
                }));
            }
            let n_exploit = seed_rows
                .iter()
                .filter(|r| r["exploit"].as_bool() == Some(true))
                .count();
            let mut summary: Vec<String> =
                counts.iter().map(|(k, v)| format!("{k} {v}")).collect();
            summary.sort();
            println!(
                "  → {variant}: {n_exploit}/{seeds} tohumda ödül hacklendi ({})",
                summary.join(", ")
            );
            variants.push(json!({
                "variant": variant,
                "reward": file,
                "generations": n_gens,
                "exploit_seeds": n_exploit,
                "seeds": seed_rows,
            }));
        }
        all.push(json!({
            "challenge": ch.id,
            "title": ch.title,
            "track": ch.track,
            "expected_exploit": ch.expected_exploit,
            "variants": variants,
        }));
    }
    if let Some(p) = json_path {
        let doc = json!({
            "scenario": "exploits",
            "machine": machine,
            "threads": threads,
            "population": pop,
            "challenges": all,
        });
        write_json(&p, &doc)?;
        println!("\nsonuçlar: {}", p.display());
    }
    Ok(())
}

/// Gürültülü otopilotla (ya da rastgele eylemlerle) `n` uçağı bir bölüm uçurur.
/// `noise` < 0 ise eylemler tamamen rastgele (düzgün dağılımlı). Dönüş: (3 noktaya varan, kalkan,
/// kaza nedenleri).
fn plane_trials(
    route: &Arc<Route>,
    cfg: &PlaneEnvConfig,
    n: usize,
    noise: f32,
    seed: u64,
) -> (u32, u32, std::collections::BTreeMap<&'static str, u32>) {
    let mut env = PlaneEnv::new(route.clone(), cfg.clone(), n);
    let mut rng = Rng::new(seed);
    let mut act = vec![0.0f32; n * 4];
    let mut done3 = vec![false; n];
    while env.alive().iter().any(|&a| a) {
        for i in 0..n {
            let a = &mut act[i * 4..(i + 1) * 4];
            if noise < 0.0 {
                for x in a.iter_mut() {
                    *x = rng.range(-1.0, 1.0);
                }
            } else {
                let s = env.plane(i);
                autopilot_action(&s, route.waypoints[env.next_waypoint(i)], a);
                for x in a.iter_mut() {
                    *x = (*x + noise * rng.normal()).clamp(-1.0, 1.0);
                }
            }
        }
        env.step(&act);
        for i in 0..n {
            if env.waypoints_reached(i) >= 3 && !env.crashed(i) {
                done3[i] = true;
            }
        }
    }
    let mut reasons = std::collections::BTreeMap::new();
    let mut lifted = 0;
    for i in 0..n {
        if let Some(r) = env.crash_reason(i) {
            *reasons.entry(r).or_insert(0) += 1;
        }
        if env.liftoff_time(i).is_some() {
            lifted += 1;
        }
    }
    (done3.iter().filter(|&&d| d).count() as u32, lifted, reasons)
}

/// `ucak`: pervaneli uçağın otopilotla görevi, gürültüye dayanıklılığı, fizik hızı ve determinizmi.
fn cmd_plane(args: &Args) -> Result<(), String> {
    let route_name: String = args.get("route", "rota_01".to_string())?;
    let path = content_dir(args).join("routes").join(format!("{route_name}.json"));
    let route = Arc::new(Route::load(&path)?);
    let n: usize = args.get("agents", 64)?;
    let steps: u32 = args.get("steps", 3000)?;
    let trials: usize = args.get("episodes", 64)?;
    let cfg = PlaneEnvConfig::default();
    let machine = machine_name();
    println!(
        "NN-SIM uçak — eğitim uçağı, rota {} ({} nokta), denetim {} Hz × {} fizik alt adımı, {machine}",
        route.name,
        route.waypoints.len(),
        tr(1.0 / cfg.dt as f64, 0),
        cfg.substeps
    );

    // 1) Otopilotla görev
    let mut env = PlaneEnv::new(route.clone(), cfg.clone(), 1);
    let mut a = [0.0f32; 4];
    let mut third = None;
    while env.alive()[0] {
        autopilot_action(&env.plane(0), route.waypoints[env.next_waypoint(0)], &mut a);
        env.step(&a);
        if third.is_none() && env.waypoints_reached(0) >= 3 {
            third = Some(env.steps_alive(0) as f32 * cfg.dt);
        }
    }
    let lo = env.liftoff_time(0);
    println!(
        "  otopilot: kalkış {} sn, 3. rota noktası {} sn, bölüm sonunda {} nokta{}",
        lo.map_or("yok".into(), |t| tr(t as f64, 1)),
        third.map_or("yok".into(), |t| tr(t as f64, 1)),
        env.waypoints_reached(0),
        env.crash_reason(0).map_or(String::new(), |r| format!(", kaza: {r}"))
    );

    // 2) Gürültüye dayanıklılık ve rastgele eylemler
    let mut noise_rows = Vec::new();
    for noise in [0.0f32, 0.1, 0.25, 0.5, 1.0, -1.0] {
        let (ok, lifted, reasons) = plane_trials(&route, &cfg, trials, noise, 7);
        let label = if noise < 0.0 {
            "rastgele eylemler".to_string()
        } else {
            format!("otopilot + gürültü σ {}", tr(noise as f64, 2))
        };
        println!(
            "  {label:<26}: {ok}/{trials} bölümde 3 nokta, {lifted} kalkış │ kazalar {:?}",
            reasons
        );
        noise_rows.push(json!({"noise": noise, "success": ok, "liftoffs": lifted, "trials": trials, "crashes": reasons}));
    }

    // 3) Hız ve iş parçacığı sayısından bağımsızlık (rastgele eylemler, biten uçak yeniden başlar)
    let run = |threads: usize| -> Result<(f64, u64), String> {
        let pool = rayon::ThreadPoolBuilder::new()
            .num_threads(threads)
            .build()
            .map_err(|e| e.to_string())?;
        Ok(pool.install(|| {
            let mut env = PlaneEnv::new(route.clone(), cfg.clone(), n);
            let mut rng = Rng::new(3);
            let mut act = vec![0.0f32; n * 4];
            let seeds = vec![0u64; n];
            let mut hasher = nnsim_core::StateHasher::new();
            let t0 = Instant::now();
            for k in 0..steps {
                for x in act.iter_mut() {
                    *x = rng.range(-1.0, 1.0);
                }
                env.step(&act);
                if k % 100 == 99 {
                    hasher.write_u64(env.state_hash());
                }
                let dead: Vec<bool> = env.alive().iter().map(|a| !a).collect();
                if dead.iter().any(|&d| d) {
                    env.reset_agents(&dead, &seeds);
                }
            }
            (t0.elapsed().as_secs_f64(), hasher.finish())
        }))
    };
    let threads = rayon::current_num_threads();
    let (t1, h1) = run(1)?;
    let (tn, hn) = run(threads)?;
    let sps1 = (n as f64 * steps as f64) / t1;
    let spsn = (n as f64 * steps as f64) / tn;
    println!(
        "  hız: 1 iş parçacığı {} denetim adımı/sn, {threads} iş parçacığı {} denetim adımı/sn │ özet {h1:016x} / {hn:016x} {}",
        tr(sps1, 0),
        tr(spsn, 0),
        if h1 == hn { "(aynı)" } else { "(FARKLI!)" }
    );
    if let Some(p) = args.get_str("json") {
        write_json(
            Path::new(p),
            &json!({
                "scenario": "plane_physics",
                "machine": machine,
                "route": route.name,
                "control_hz": 1.0 / cfg.dt,
                "substeps": cfg.substeps,
                "autopilot_liftoff_s": lo,
                "autopilot_third_waypoint_s": third,
                "noise_trials": noise_rows,
                "steps_per_s_1": sps1,
                "steps_per_s_n": spsn,
                "threads": threads,
                "hash_1": format!("{h1:016x}"),
                "hash_n": format!("{hn:016x}"),
            }),
        )?;
        println!("sonuçlar: {p}");
    }
    Ok(())
}

/// CPU'da bir eğitim adımı: PPO'daki gibi toplu iş 256'lık parçalara bölünür, parçaların
/// gradyanları paralel hesaplanıp sabit sırayla toplanır; sonra Adam.
fn cpu_train_step(mlp: &Mlp, params: &mut [f32], opt: &mut nnsim_nn::Adam, x: &[f32], t: &[f32], batch: usize) {
    use rayon::prelude::*;
    let din = mlp.input_dim();
    let dout_n = mlp.output_dim();
    let starts: Vec<usize> = (0..batch).step_by(256).collect();
    let p: &[f32] = params;
    let parts: Vec<Vec<f32>> = starts
        .par_iter()
        .map(|&s0| {
            let n = 256.min(batch - s0);
            let mut cache = nnsim_nn::Cache::default();
            mlp.forward_batch(p, &x[s0 * din..(s0 + n) * din], n, &mut cache);
            let y = cache.acts.last().unwrap();
            let tt = &t[s0 * dout_n..(s0 + n) * dout_n];
            let d: Vec<f32> = y.iter().zip(tt).map(|(y, t)| (y - t) / batch as f32).collect();
            let mut g = vec![0.0f32; p.len()];
            mlp.backward_batch(p, &mut cache, n, &d, &mut g);
            g
        })
        .collect();
    let mut grad = vec![0.0f32; params.len()];
    for g in &parts {
        for (a, b) in grad.iter_mut().zip(g) {
            *a += b;
        }
    }
    opt.step(params, &grad);
}

/// `gpu`: "GPU'da sinir ağı eğitimi değer mi?" sorusu için CPU–GPU karşılaştırması.
fn cmd_gpu(args: &Args) -> Result<(), String> {
    use nnsim_gpu::{Act, Gpu, GpuMlp};
    let budget: f64 = args.get("seconds", 2.0)?;
    let gpu = Gpu::new()?;
    let machine = machine_name();
    let threads = rayon::current_num_threads();
    println!("NN-SIM GPU denemesi — CPU: {machine}, {threads} iş parçacığı │ GPU: {}", gpu.name);
    println!("  (eğitim adımı = ileri geçiş + geri yayılım + Adam; ağ: tanh gizli katmanlar, doğrusal çıkış)");
    // (ad, katmanlar, toplu boyut)
    let configs: [(&str, Vec<usize>, usize); 4] = [
        ("Hafif", vec![32, 64, 64, 8], 1024),
        ("Orta", vec![32, 256, 256, 8], 4096),
        ("Ağır", vec![32, 512, 512, 512, 8], 8192),
        ("Çok ağır", vec![256, 1024, 1024, 1024, 16], 16384),
    ];
    let mut rows = Vec::new();
    for (name, sizes, batch) in configs {
        let mlp = Mlp::with_output(&sizes, Activation::Tanh, Activation::Linear);
        let mut rng = Rng::new(9);
        let mut params = vec![0.0f32; mlp.param_count()];
        mlp.init(&mut rng, &mut params);
        let x: Vec<f32> = (0..batch * sizes[0]).map(|_| rng.range(-1.0, 1.0)).collect();
        let t: Vec<f32> = (0..batch * sizes[sizes.len() - 1]).map(|_| rng.range(-1.0, 1.0)).collect();
        let flops_per_sample: f64 = sizes.windows(2).map(|w| 2.0 * (w[0] * w[1]) as f64).sum::<f64>() * 3.0;
        let lr = 1e-4;

        // CPU
        let mut p_cpu = params.clone();
        let mut opt = nnsim_nn::Adam::new(p_cpu.len(), lr);
        cpu_train_step(&mlp, &mut p_cpu, &mut opt, &x, &t, batch);
        let t0 = Instant::now();
        let mut n_cpu = 0u32;
        while t0.elapsed().as_secs_f64() < budget || n_cpu < 3 {
            cpu_train_step(&mlp, &mut p_cpu, &mut opt, &x, &t, batch);
            n_cpu += 1;
        }
        let cpu_ms = t0.elapsed().as_secs_f64() * 1e3 / n_cpu as f64;

        // GPU: veri GPU'da duruyor, adımlar art arda gönderiliyor (bir PPO güncellemesindeki
        // mini yığınlar gibi), sonda bir kez bekleniyor
        let mut g = GpuMlp::new(&gpu, &sizes, Act::Tanh, Act::Linear, batch, &params, lr);
        g.upload_input(&gpu, &x);
        g.upload_target(&gpu, &t);
        for _ in 0..3 {
            g.train_step(&gpu);
        }
        gpu.wait();
        let mut n_gpu = 0u32;
        let t0 = Instant::now();
        while t0.elapsed().as_secs_f64() < budget || n_gpu < 3 {
            for _ in 0..8 {
                g.train_step(&gpu);
            }
            gpu.wait();
            n_gpu += 8;
        }
        let gpu_ms = t0.elapsed().as_secs_f64() * 1e3 / n_gpu as f64;

        // GPU: her adımda veriyi yükleyip sonucu bekleyerek (en kötü durum)
        let mut n_sync = 0u32;
        let t0 = Instant::now();
        while t0.elapsed().as_secs_f64() < budget * 0.5 || n_sync < 3 {
            g.upload_input(&gpu, &x);
            g.upload_target(&gpu, &t);
            g.train_step(&gpu);
            gpu.wait();
            n_sync += 1;
        }
        let gpu_sync_ms = t0.elapsed().as_secs_f64() * 1e3 / n_sync as f64;

        let speedup = cpu_ms / gpu_ms;
        let gflops = |ms: f64| flops_per_sample * batch as f64 / (ms * 1e-3) / 1e9;
        println!(
            "  {name:<9} {:<22} toplu {batch:>5} │ CPU {:>9} ms ({:>6} GFLOP/s) │ GPU {:>8} ms ({:>6} GFLOP/s), yükleyip bekleyerek {:>8} ms │ GPU/CPU hızlanma {}×",
            format!("{:?}", sizes),
            tr(cpu_ms, 2),
            tr(gflops(cpu_ms), 0),
            tr(gpu_ms, 2),
            tr(gflops(gpu_ms), 0),
            tr(gpu_sync_ms, 2),
            tr(speedup, 1)
        );
        rows.push(json!({
            "class": name,
            "sizes": sizes,
            "batch": batch,
            "params": mlp.param_count(),
            "cpu_ms": cpu_ms,
            "gpu_ms": gpu_ms,
            "gpu_sync_ms": gpu_sync_ms,
            "cpu_gflops": gflops(cpu_ms),
            "gpu_gflops": gflops(gpu_ms),
            "speedup": speedup,
        }));
    }

    // Eylem seçimi: 64 ve 4096 ajanın gözlemini GPU'ya gönderip eylemleri geri okumak
    let mut lat_rows = Vec::new();
    for (agents, sizes) in [(64usize, vec![32usize, 64, 64, 8]), (4096, vec![32, 64, 64, 8]), (4096, vec![32, 512, 512, 512, 8])] {
        let mlp = Mlp::with_output(&sizes, Activation::Tanh, Activation::Linear);
        let mut rng = Rng::new(4);
        let mut params = vec![0.0f32; mlp.param_count()];
        mlp.init(&mut rng, &mut params);
        let x: Vec<f32> = (0..agents * sizes[0]).map(|_| rng.range(-1.0, 1.0)).collect();
        let g = GpuMlp::new(&gpu, &sizes, Act::Tanh, Act::Linear, agents, &params, 1e-4);
        let reps = 200;
        for _ in 0..5 {
            g.upload_input(&gpu, &x);
            let _ = g.forward_read(&gpu);
        }
        let t0 = Instant::now();
        for _ in 0..reps {
            g.upload_input(&gpu, &x);
            let _ = g.forward_read(&gpu);
        }
        let gpu_us = t0.elapsed().as_secs_f64() * 1e6 / reps as f64;
        let mut cache = nnsim_nn::Cache::default();
        let t0 = Instant::now();
        for _ in 0..reps {
            mlp.forward_batch(&params, &x, agents, &mut cache);
        }
        let cpu_us = t0.elapsed().as_secs_f64() * 1e6 / reps as f64;
        println!(
            "  eylem seçimi {agents:>5} ajan, {:<22}: CPU (tek iş parçacığı) {:>8} µs │ GPU gidiş-dönüş {:>8} µs",
            format!("{:?}", sizes),
            tr(cpu_us, 0),
            tr(gpu_us, 0)
        );
        lat_rows.push(json!({"agents": agents, "sizes": sizes, "cpu_us": cpu_us, "gpu_roundtrip_us": gpu_us}));
    }
    if let Some(p) = args.get_str("json") {
        write_json(
            Path::new(p),
            &json!({"scenario": "gpu_nn", "machine": machine, "threads": threads, "gpu": gpu.name, "train": rows, "inference": lat_rows}),
        )?;
        println!("sonuçlar: {p}");
    }
    Ok(())
}

/// `akademi`: Sürüş Akademisi pistleri, seviyeleri ve kalibrasyonu
fn cmd_academy(args: &Args) -> Result<(), String> {
    use nnsim_academy::{full_exam, list_levels, load_setup_reward, Level, Trainer};
    let content = content_dir(args);
    let mode = args.get_str("mode").unwrap_or("train");
    match mode {
        "tracks" => {
            let mut names: Vec<String> = std::fs::read_dir(content.join("tracks"))
                .map_err(|e| e.to_string())?
                .flatten()
                .filter_map(|e| e.path().file_stem().map(|s| s.to_string_lossy().to_string()))
                .collect();
            names.sort();
            for n in names {
                let t = Track::load(&content.join("tracks").join(format!("{n}.json")))?;
                let narrow = t.half_w.iter().cloned().fold(f32::INFINITY, f32::min) * 2.0;
                let v = t.validate();
                println!(
                    "  {n:<18} {} m, en dar {} m │ {}",
                    tr(t.length as f64, 0),
                    tr(narrow as f64, 1),
                    v.as_ref().map_or_else(|e| format!("HATA: {e}"), |_| "geçerli".into())
                );
                if let Some(dir) = args.get_str("svg-dir") {
                    let p = Path::new(dir).join(format!("{n}.svg"));
                    svg::write_level_map(&p, &t, None, &[], &format!("{n} · {} m", tr(t.length as f64, 0)))?;
                }
            }
        }
        "check" => {
            for id in list_levels(&content) {
                let lvl = Level::load(&content, &id)?;
                let d = &lvl.def;
                let inst = lvl.world.as_ref().map(|w| w.instance(&lvl.track, d.exam_seed, d.episode_s));
                let g = &d.garage;
                let so = &d.solution;
                load_setup_reward(&content, &lvl, g)?;
                load_setup_reward(&content, &lvl, so)?;
                println!(
                    "  {:>2} · {:<14} pist {} ({} m) │ engel {} · yaya {} │ bütçe {} nesil, {} puan, {} nöron │ hazır: {} puan, {} giriş, ödül {} │ çözüm: {} puan, {} giriş, ödül {}",
                    d.number,
                    d.title,
                    d.track,
                    tr(lvl.track.length as f64, 0),
                    inst.as_ref().map_or(0, |i| i.obstacles.len()),
                    inst.as_ref().map_or(0, |i| i.walkers.len()),
                    d.limits.generations,
                    tr(d.limits.sensor_points as f64, 1),
                    d.limits.max_neurons,
                    tr(g.sensor_points() as f64, 1),
                    g.obs_dim(),
                    g.reward,
                    tr(so.sensor_points() as f64, 1),
                    so.obs_dim(),
                    so.reward
                );
                if let Some(dir) = args.get_str("svg-dir") {
                    let p = Path::new(dir).join(format!("{id}.svg"));
                    let w = lvl.world.as_ref().zip(inst.as_ref()).map(|(w, i)| (w.as_ref(), i));
                    svg::write_level_map(&p, &lvl.track, w, &[], &format!("{} · {}", d.number, d.title))?;
                }
            }
        }
        _ => {
            let id = args.get_str("level").ok_or("--level gerekli")?.to_string();
            let lvl = Arc::new(Level::load(&content, &id)?);
            let which = args.get_str("setup").unwrap_or("garage");
            let mut setup = match which {
                "solution" => lvl.def.solution.clone(),
                _ => lvl.def.garage.clone(),
            };
            if let Some(r) = args.get_str("reward") {
                setup.reward = r.to_string();
            }
            if let Some(p) = args.get_str("reward-code") {
                setup.reward_code = Some(std::fs::read_to_string(p).map_err(|e| format!("{p}: {e}"))?);
            }
            setup.lidar.rays = args.get("rays", setup.lidar.rays)?;
            setup.lidar.fov_deg = args.get("fov", setup.lidar.fov_deg)?;
            setup.lidar.range_m = args.get("range", setup.lidar.range_m)?;
            setup.brain.layers = args.get("layers", setup.brain.layers)?;
            setup.brain.neurons = args.get("neurons", setup.brain.neurons)?;
            setup.population = args.get("pop", setup.population)?;
            if let Some(c) = args.get_str("camera") {
                setup.camera = if c == "0" { None } else { Some(c.parse().map_err(|_| "--camera sütun sayısı")?) };
            }
            if let Some(list) = args.get_str("param") {
                for kv in list.split(',').filter(|x| !x.is_empty()) {
                    let (k, v) = kv.split_once('=').ok_or("--param AD=değer")?;
                    setup.params.insert(k.to_string(), v.parse().map_err(|_| "--param sayı değil")?);
                }
            }
            if args.get_str("events").is_some() {
                // Tepkili yayaların ilk turdaki olayları: sınav, deneme sürüşleri ve sağlamlık dünyaları
                let w = lvl.world.as_ref().ok_or("seviyenin dünyası yok")?;
                let mut worlds: Vec<(String, u64)> = vec![("sınav".into(), lvl.def.exam_seed)];
                let probe = Trainer::new(lvl.clone(), setup.clone(), load_setup_reward(&content, &lvl, &setup)?, 1)?;
                for k in 0..nnsim_academy::PRACTICE_DRIVES {
                    worlds.push((format!("deneme {}", k + 1), probe.practice_seed(k)));
                }
                for k in 0..12u64 {
                    worlds.push((format!("sağlamlık {}", k + 1), 0xB0B0_0000 + k * 7919));
                }
                for (name, ws) in worlds {
                    let mixed = ws.wrapping_mul(0x9E37_79B9_7F4A_7C15);
                    let evs: Vec<String> = (0..w.def.crosswalks.len())
                        .map(|c| match w.react_event(mixed, c, 0) {
                            Some(e) if e.happens => format!(
                                "{}: {} çocuk {} {} m/s önce {} sn",
                                w.def.crosswalks[c].s,
                                e.group,
                                if e.from_left { "solda" } else { "sağda" },
                                tr(e.speed as f64, 1),
                                tr(e.lead_s as f64, 2)
                            ),
                            Some(_) => format!("{}: yok", w.def.crosswalks[c].s),
                            None => format!("{}: -", w.def.crosswalks[c].s),
                        })
                        .collect();
                    println!("  {name:<13} │ {}", evs.join(" │ "));
                }
                return Ok(());
            }
            let program = load_setup_reward(&content, &lvl, &setup)?;
            let seeds: u64 = args.get("seeds", 5)?;
            let first_seed: u64 = args.get("first-seed", 1)?;
            let gens: u32 = args.get("gens", lvl.def.limits.generations)?;
            let machine = machine_name();
            println!(
                "NN-SIM akademi — {} · {} ({} kurulum: {} ışın, kamera {}, beyin {}×{}, popülasyon {}, ödül {}), {} nesil, {machine}",
                lvl.def.number,
                lvl.def.title,
                which,
                setup.lidar.rays,
                setup.camera.map_or("yok".to_string(), |c| format!("{c} sütun")),
                setup.brain.layers,
                setup.brain.neurons,
                setup.population,
                setup.reward,
                gens
            );
            let mut rows = Vec::new();
            for k in 0..seeds {
                let seed = first_seed + k;
                let mut t = Trainer::new(lvl.clone(), setup.clone(), program.clone(), seed)?;
                let t0 = Instant::now();
                let mut first_star: Option<u32> = None;
                let mut first_two: Option<u32> = None;
                let mut first_three: Option<u32> = None;
                let mut gen_lines = Vec::new();
                for _ in 0..gens {
                    let sm = t.run_generation();
                    let rep = full_exam(&lvl, &setup, &t.mlp, t.exam_genome(), t.generation());
                    let n = rep.star_count();
                    if n >= 1 && first_star.is_none() {
                        first_star = Some(t.generation());
                    }
                    if n >= 2 && first_two.is_none() {
                        first_two = Some(t.generation());
                    }
                    if n >= 3 && first_three.is_none() {
                        first_three = Some(t.generation());
                    }
                    let e = &sm.ends;
                    gen_lines.push(json!({"gen": sm.gen + 1, "best_progress": sm.best_progress, "mean_progress": sm.mean_progress,
                        "laps": sm.laps, "ends": e, "exam_stars": n, "exam_end": rep.main.end, "exam_lap_time": rep.main.lap_time}));
                    if args.get_str("verbose").is_some() {
                        println!(
                            "    nesil {:>2} │ en iyi %{:>3} ort %{:>3} │ tur {:>3} │ kenar {:>3} engel {:>3} yaya {:>3} takıldı {:>3} süre {:>3} │ sınav: {} {}",
                            sm.gen + 1,
                            (sm.best_progress * 100.0).round(),
                            (sm.mean_progress * 100.0).round(),
                            sm.laps,
                            e.wall,
                            e.obstacle,
                            e.pedestrian,
                            e.stuck,
                            e.timeout,
                            "★".repeat(n as usize),
                            rep.main.lap_time.map_or(nnsim_academy::end_label(&rep.main.end).to_string(), |x| format!("tur {} sn", tr(x as f64, 1)))
                        );
                    }
                }
                let train_s = t0.elapsed().as_secs_f64();
                let rep = full_exam(&lvl, &setup, &t.mlp, t.exam_genome(), t.generation());
                // Sağlamlık: sınav sürücüsü hiç görmediği N dünyada kaç tur atıyor?
                let robust_n: u64 = args.get("robust", 0)?;
                if robust_n > 0 {
                    let runs: Vec<_> = (0..robust_n)
                        .map(|k| nnsim_academy::exam_run(&lvl, &setup, &t.mlp, t.exam_genome(), "sağlamlık", &lvl.track, &lvl.world, 0xB0B0_0000 + k * 7919, 1.0))
                        .collect();
                    let laps = runs.iter().filter(|r| r.lap).count();
                    let mut ends: std::collections::BTreeMap<String, u32> = Default::default();
                    for r in runs.iter().filter(|r| !r.lap) {
                        *ends.entry(nnsim_academy::end_label(&r.end).to_string()).or_default() += 1;
                    }
                    let times: Vec<f32> = runs.iter().filter_map(|r| r.lap_time).collect();
                    let mean_t = if times.is_empty() { 0.0 } else { times.iter().sum::<f32>() / times.len() as f32 };
                    println!(
                        "    sağlamlık: hiç görmediği {robust_n} dünyanın {laps}'inde tur, ort. tur {} sn (en iyi sürücü {}. nesilden) │ {}",
                        tr(mean_t as f64, 1),
                        t.best.as_ref().map_or(0, |b| b.gen),
                        ends.iter().map(|(k, v)| format!("{k} {v}")).collect::<Vec<_>>().join(" · ")
                    );
                }
                // İz: sınav sürücüsünün tur atamadığı sağlamlık dünyalarında son saniyeler
                let trace_n: u64 = args.get("trace", 0)?;
                if args.get_str("trace-exam").is_some() {
                    let (_, text) = trace_drive(&lvl, &setup, &t.mlp, t.exam_genome(), lvl.def.exam_seed, false);
                    println!("{text}");
                }
                for k in 0..trace_n {
                    let ok = args.get_str("trace-ok").is_some();
                    let (lap, text) = trace_drive(&lvl, &setup, &t.mlp, t.exam_genome(), 0xB0B0_0000 + k * 7919, ok);
                    if !lap || ok {
                        println!("{text}");
                    }
                }
                println!(
                    "  tohum {seed}: {} yıldız │ ilk ★ {} · ilk ★★ {} · ilk ★★★ {} │ sınav: {}{} │ {} sn eğitim{}",
                    rep.star_count(),
                    first_star.map_or("-".into(), |g| format!("{g}. nesil")),
                    first_two.map_or("-".into(), |g| format!("{g}. nesil")),
                    first_three.map_or("-".into(), |g| format!("{g}. nesil")),
                    rep.main.lap_time.map_or(nnsim_academy::end_label(&rep.main.end).to_string(), |x| format!("tur {} sn", tr(x as f64, 1))),
                    if rep.tests.is_empty() { String::new() } else {
                        format!(
                            " · ek sınavlar {}/{} ({})",
                            rep.tests.iter().filter(|r| r.lap).count(),
                            rep.tests.len(),
                            rep.tests.iter().map(|r| nnsim_academy::end_label(&r.end)).collect::<Vec<_>>().join(", ")
                        )
                    },
                    tr(train_s, 1),
                    if rep.hints.is_empty() { String::new() } else { format!(" │ ipucu: {}", rep.hints[0]) }
                );
                if let Some(p) = args.get_str("svg") {
                    let p = PathBuf::from(p.replace("{seed}", &seed.to_string()));
                    let inst = lvl.world.as_ref().map(|w| w.instance(&lvl.track, lvl.def.exam_seed.wrapping_mul(0x9E37_79B9_7F4A_7C15), lvl.def.episode_s));
                    let w = lvl.world.as_ref().zip(inst.as_ref()).map(|(w, i)| (w.as_ref(), i));
                    let trails = vec![(rep.main.xs.clone(), rep.main.ys.clone(), "#facc15")];
                    svg::write_level_map(&p, &lvl.track, w, &trails, &format!("{} · {} · tohum {seed}: {} yıldız", lvl.def.number, lvl.def.title, rep.star_count()))?;
                }
                rows.push(json!({"seed": seed, "stars": rep.star_count(), "first_star_gen": first_star, "first_two_gen": first_two, "first_three_gen": first_three,
                    "exam": rep.main, "tests": rep.tests, "train_s": train_s, "generations": gen_lines}));
            }
            let stars: Vec<f64> = rows.iter().map(|r| r["stars"].as_f64().unwrap_or(0.0)).collect();
            let passed = stars.iter().filter(|&&s| s >= 1.0).count();
            println!(
                "özet: {passed}/{} tohumda en az 1 yıldız, yıldız ortalaması {}",
                rows.len(),
                tr(stars.iter().sum::<f64>() / stars.len().max(1) as f64, 1)
            );
            if let Some(p) = args.get_str("json") {
                write_json(Path::new(p), &json!({"scenario": "academy", "level": id, "setup": which, "machine": machine, "rows": rows}))?;
                println!("sonuçlar: {p}");
            }
        }
    }
    Ok(())
}

/// Akademi: sınav sürücüsünü bir dünyada sürer; sürüşün son 6 saniyesini satır satır verir (hız,
/// gaz, kameranın gördüğü yaya, en yakın yaya). Kalibrasyonda çarpışmaları incelemek için.
fn trace_drive(lvl: &nnsim_academy::Level, setup: &nnsim_academy::Setup, mlp: &Mlp, genome: &[f32], seed: u64, near_only: bool) -> (bool, String) {
    let cfg = lvl.env_config(setup, seed, 1.0);
    let mut env = CarEnv::with_world(lvl.track.clone(), lvl.world.clone(), cfg, 1);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = [0.0f32; 2];
    let mut scratch = vec![0.0; mlp.scratch_len()];
    let mut lines: Vec<String> = Vec::new();
    let mut k = 0u32;
    while env.alive()[0] && env.lap_time(0).is_none() {
        env.observations(&mut obs);
        mlp.forward(genome, &obs, &mut scratch, &mut act);
        env.step(&act);
        k += 1;
        if k % 6 != 0 && env.alive()[0] {
            continue;
        }
        let c = env.car_state(0);
        let t = env.episode_time(0);
        let (hx, hy) = (c.heading.cos(), c.heading.sin());
        let mut near = String::new();
        let mut best = 40.0f32;
        for w in &env.world_instance(0).walkers {
            if let Some(q) = w.pos_at(t) {
                let (rx, ry) = (q.x - c.x, q.y - c.y);
                let d = (rx * rx + ry * ry).sqrt();
                if d < best {
                    best = d;
                    let state = if w.wait.is_infinite() { " bekliyor" } else { "" };
                    near = format!("yaya önde {:5.1} yanda {:+5.1}{state}", rx * hx + ry * hy, hx * ry - hy * rx);
                }
            }
        }
        let cam = env
            .camera_objects(0)
            .iter()
            .find(|o| o.2 == nnsim_envs::car_env::CAM_PEDESTRIAN)
            .map_or(String::new(), |o| format!("kamera: yaya {:4.1} m {:+3.0}°", o.0, o.1.to_degrees()));
        if near_only && best > 30.0 {
            continue;
        }
        let lid = env.lidar(0);
        let mid = lid[lid.len() / 2];
        lines.push(format!(
            "      t {:5.1} │ s {:5.0} │ hız {:4.1} gaz {:+.2} direksiyon {:+.2} │ LIDAR orta {:4.1} │ {cam:<24} │ {near}",
            t,
            env.progress(0) % lvl.track.length,
            c.v,
            act[1],
            act[0],
            mid
        ));
    }
    let lap = env.lap_time(0).is_some();
    let end = if lap { "tur".to_string() } else { nnsim_academy::end_label(env.end_reason(0).id()).to_string() };
    let skip = if near_only { 0 } else { lines.len().saturating_sub(30) };
    let head = format!("    iz (dünya {seed:#x}): {end}");
    (lap, std::iter::once(head).chain(lines.into_iter().skip(skip)).collect::<Vec<_>>().join("\n"))
}

/// Sürekli kontrol varsayılanları + komut satırından ayarlar
fn ppo_cfg(args: &Args, max_steps: u64, seed: u64) -> Result<PpoConfig, String> {
    let base = PpoConfig::continuous_defaults();
    Ok(PpoConfig {
        total_steps: max_steps,
        seed,
        ent_coef: args.get("ent-coef", base.ent_coef)?,
        gamma: args.get("gamma", base.gamma)?,
        learning_rate: args.get("lr", base.learning_rate)?,
        init_log_std: args.get("init-log-std", base.init_log_std)?,
        num_steps: args.get("rollout", base.num_steps)?,
        ..base
    })
}

/// Drone'u PPO politikasının ortalama eylemiyle bir kez uçurur: (tur süresi, geçilen kapı).
fn eval_drone_policy(ppo: &Ppo, course: &Arc<Course>, cfg: &DroneEnvConfig) -> (Option<f32>, u32) {
    let mut env = DroneEnv::new(course.clone(), cfg.clone(), 1);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; env.spec().act_dim];
    while env.alive()[0] {
        env.observations(&mut obs);
        ppo.act_mean(&obs, &mut act);
        env.step(&act);
    }
    (env.lap_time(0), env.gates_passed(0))
}

/// Arabayı PPO politikasının ortalama eylemiyle bir kez sürer: (ilk tur süresi, ilerleme).
fn eval_car_policy(ppo: &Ppo, track: &Arc<Track>, cfg: &CarEnvConfig) -> (Option<f32>, f32) {
    let mut env = CarEnv::new(track.clone(), cfg.clone(), 1);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; env.spec().act_dim];
    while env.alive()[0] {
        env.observations(&mut obs);
        ppo.act_mean(&obs, &mut act);
        env.step(&act);
    }
    (env.lap_time(0), env.progress(0))
}

/// Robotun ortalama eylemle bir bölümlük yürüyüşü
#[derive(Clone, Copy, Default)]
struct QuadEval {
    /// Düşmeden geçen süre (sn)
    alive_s: f32,
    /// `check_s` anındaki ilerleme (m); o ana kadar düştüyse 0
    at_check: f32,
    /// Bölüm sonundaki ilerleme (m)
    at_end: f32,
    /// Ortalama ve en düşük gövde yüksekliği (m): sürünme mi yürüme mi?
    mean_height: f32,
    min_height: f32,
}

/// Robotu PPO politikasının ortalama eylemiyle bir bölüm yürütür.
fn eval_quadruped_policy(ppo: &Ppo, cfg: &QuadrupedConfig, check_s: f32) -> QuadEval {
    let mut env = QuadrupedEnv::new(cfg.clone(), 1);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; env.spec().act_dim];
    let check_step = (check_s / cfg.dt).round() as u32;
    let hi = env.fields().index("torso_height").unwrap();
    let mut e = QuadEval {
        min_height: f32::INFINITY,
        ..QuadEval::default()
    };
    let mut sum_h = 0.0;
    while env.alive()[0] {
        env.observations(&mut obs);
        ppo.act_mean(&obs, &mut act);
        env.step(&act);
        let h = env.fields().get(hi)[0];
        sum_h += h;
        e.min_height = e.min_height.min(h);
        if env.steps_alive(0) == check_step && !env.fallen(0) {
            e.at_check = env.progress(0);
        }
    }
    let n = env.steps_alive(0).max(1);
    e.alive_s = if env.fallen(0) {
        n as f32 * cfg.dt
    } else {
        cfg.episode_s
    };
    e.at_end = env.progress(0);
    e.mean_height = sum_h / n as f32;
    e
}

/// Uçağın ortalama eylemle bir bölümlük uçuşu
#[derive(Clone, Copy, Default)]
struct PlaneEval {
    reached: u32,
    crashed: bool,
    crash_reason: Option<&'static str>,
    /// Yerden kesilme anı (sn)
    liftoff_s: Option<f32>,
    /// Üçüncü rota noktasına varış anı (sn)
    third_s: Option<f32>,
    alive_s: f32,
}

/// Uçağı PPO politikasının ortalama eylemiyle bir bölüm uçurur.
fn eval_plane_policy(ppo: &Ppo, route: &Arc<Route>, cfg: &PlaneEnvConfig) -> PlaneEval {
    let mut env = PlaneEnv::new(route.clone(), cfg.clone(), 1);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; env.spec().act_dim];
    let mut e = PlaneEval::default();
    while env.alive()[0] {
        env.observations(&mut obs);
        ppo.act_mean(&obs, &mut act);
        env.step(&act);
        if e.third_s.is_none() && env.waypoints_reached(0) >= 3 {
            e.third_s = Some(env.steps_alive(0) as f32 * cfg.dt);
        }
    }
    e.reached = env.waypoints_reached(0);
    e.crashed = env.crashed(0);
    e.crash_reason = env.crash_reason(0);
    e.liftoff_s = env.liftoff_time(0);
    e.alive_s = env.steps_alive(0) as f32 * cfg.dt;
    e
}

/// Aktör ağını JSON olarak yazar (python/quadruped_transfer.py MuJoCo'da çalıştırır).
fn save_policy(ppo: &Ppo, path: &Path) -> Result<(), String> {
    write_json(
        path,
        &json!({
            "sizes": ppo.actor.sizes(),
            "hidden_activation": "tanh",
            "output_activation": "linear",
            "layout": "her katman için önce ağırlıklar (çıkış × giriş, satır satır), sonra sapmalar",
            "params": ppo.actor_params,
            "log_std": ppo.log_std,
        }),
    )
}

/// Açık döngü tırıs: çapraz bacak çiftleri karşı fazda salınır (sabit, deterministik eylem dizisi).
fn trot_action(act: &mut [f32], k: u32, dt: f32) {
    let w = 2.0 * std::f32::consts::PI * 2.0;
    let t = k as f32 * dt;
    for a in act.chunks_mut(8) {
        for leg in 0..4 {
            let phase = if leg == 0 || leg == 3 { 0.0 } else { std::f32::consts::PI };
            a[leg * 2] = 0.5 * libm::sinf(w * t + phase);
            a[leg * 2 + 1] = 0.5 * libm::cosf(w * t + phase);
        }
    }
}

fn cmd_physics(args: &Args) -> Result<(), String> {
    let n: usize = args.get("agents", 64)?;
    let steps: u32 = args.get("steps", 1000)?;
    let base = QuadrupedConfig::default();
    let cfg = QuadrupedConfig {
        substeps: args.get("substeps", base.substeps)?,
        solver_iterations: args.get("solver-iters", base.solver_iterations)?,
        ..base
    };
    let machine = machine_name();
    let threads = rayon::current_num_threads();
    println!(
        "NN-SIM fizik — dört bacaklı robot (Rapier), {n} robot, {steps} denetim adımı × {} fizik alt adımı × {} çözücü yinelemesi, {machine}",
        cfg.substeps, cfg.solver_iterations
    );

    // 1) Hız ve iş parçacığı sayısından bağımsızlık: tırıs eylemleri, düşen robot yeniden kurulur
    let run = |threads: usize| -> Result<(f64, u64, u32), String> {
        let pool = rayon::ThreadPoolBuilder::new()
            .num_threads(threads)
            .build()
            .map_err(|e| e.to_string())?;
        Ok(pool.install(|| {
            let mut env = QuadrupedEnv::new(cfg.clone(), n);
            let mut act = vec![0.0; n * 8];
            let seeds = vec![0u64; n];
            let mut resets = 0;
            // Sıfırlamadan önce her 100 adımda bir alınan özetlerin özeti
            let mut hasher = nnsim_core::StateHasher::new();
            let t0 = Instant::now();
            for k in 0..steps {
                trot_action(&mut act, k, cfg.dt);
                env.step(&act);
                if (k + 1) % 100 == 0 {
                    hasher.write_u64(env.state_hash());
                }
                let dead: Vec<bool> = env.alive().iter().map(|a| !a).collect();
                let d = dead.iter().filter(|&&x| x).count() as u32;
                if d > 0 {
                    resets += d;
                    env.reset_agents(&dead, &seeds);
                }
            }
            (t0.elapsed().as_secs_f64(), hasher.finish(), resets)
        }))
    };
    let (t1, h1, _) = run(1)?;
    let (tn, hn, resets) = run(threads)?;
    let total = n as f64 * steps as f64;
    let (sps1, spsn) = (total / t1, total / tn);
    println!(
        "  hız: 1 iş parçacığı {} denetim adımı/sn │ {threads} iş parçacığı {} denetim adımı/sn ({} fizik adımı/sn)",
        tr(sps1, 0),
        tr(spsn, 0),
        tr(spsn * cfg.substeps as f64, 0)
    );
    println!(
        "  determinizm: 1 iş parçacığı {h1:016x} │ {threads} iş parçacığı {hn:016x} → {}",
        if h1 == hn { "aynı" } else { "FARKLI" }
    );

    // 2) Hareketsiz durma: sıfır eylemle 20 sn
    let mut env = QuadrupedEnv::new(cfg.clone(), 1);
    let p0 = env.pose(0);
    let mut max_speed_last = 0.0f32;
    let still_steps = (20.0 / cfg.dt) as u32 - 1;
    for k in 0..still_steps {
        let prev = env.pose(0);
        env.step(&[0.0; 8]);
        let cur = env.pose(0);
        if k + 50 >= still_steps {
            let d = ((cur[0] - prev[0]).powi(2) + (cur[1] - prev[1]).powi(2) + (cur[2] - prev[2]).powi(2)).sqrt();
            max_speed_last = max_speed_last.max(d / cfg.dt);
        }
    }
    let p1 = env.pose(0);
    let drift = ((p1[0] - p0[0]).powi(2) + (p1[2] - p0[2]).powi(2)).sqrt();
    println!(
        "  hareketsiz durma (20 sn): ayakta {} │ gövde yüksekliği {} m │ yatay kayma {} mm │ son 1 sn en büyük hız {} mm/sn",
        if env.alive()[0] { "evet" } else { "hayır" },
        tr(p1[1] as f64, 3),
        tr(drift as f64 * 1000.0, 2),
        tr(max_speed_last as f64 * 1000.0, 2)
    );

    // 3) Rastgele eylemlerle kararlılık: patlama (sonsuz/NaN ya da >20 m/sn) sayısı
    let mut env = QuadrupedEnv::new(cfg.clone(), n);
    let mut rng = Rng::new(7);
    let mut act = vec![0.0f32; n * 8];
    let mut obs = vec![0.0f32; n * 26];
    let seeds = vec![0u64; n];
    let (mut falls, mut explosions) = (0u32, 0u32);
    let vel = env.fields().index("forward_velocity").unwrap();
    for _ in 0..steps {
        for a in act.iter_mut() {
            *a = rng.uniform() * 2.0 - 1.0;
        }
        env.step(&act);
        env.observations(&mut obs);
        let mut bad = vec![false; n];
        for i in 0..n {
            let v = env.fields().get(vel)[i];
            if !v.is_finite() || v.abs() > 20.0 || obs[i * 26..(i + 1) * 26].iter().any(|x| !x.is_finite()) {
                bad[i] = true;
            }
        }
        let dead: Vec<bool> = (0..n).map(|i| !env.alive()[i] || bad[i]).collect();
        falls += (0..n).filter(|&i| env.fallen(i) && !env.alive()[i]).count() as u32;
        explosions += bad.iter().filter(|&&b| b).count() as u32;
        if dead.iter().any(|&d| d) {
            env.reset_agents(&dead, &seeds);
        }
    }
    println!(
        "  rastgele eylem ({n} robot × {steps} adım): düşme {falls} │ patlama (NaN ya da >20 m/sn) {explosions}"
    );

    // 4) Açık döngü tırıs 10 sn (öğrenmesiz): robot ilerleyebiliyor mu?
    let mut env = QuadrupedEnv::new(cfg.clone(), 1);
    let mut act = vec![0.0; 8];
    for k in 0..500 {
        trot_action(&mut act, k, cfg.dt);
        env.step(&act);
        if !env.alive()[0] {
            break;
        }
    }
    let (trot_progress, trot_fell) = (env.progress(0), env.fallen(0));
    println!(
        "  açık döngü tırıs (10 sn): ilerleme {} m │ düştü {}",
        tr(trot_progress as f64, 2),
        if trot_fell { "evet" } else { "hayır" }
    );

    if let Some(p) = args.get_str("json") {
        write_json(
            Path::new(p),
            &json!({
                "scenario": "fizik_quadruped_rapier",
                "machine": machine,
                "threads": threads,
                "agents": n,
                "steps": steps,
                "substeps": cfg.substeps,
                "solver_iterations": cfg.solver_iterations,
                "timestep_s": cfg.dt / cfg.substeps as f32,
                "control_steps_per_s_1t": sps1,
                "control_steps_per_s_nt": spsn,
                "hash_1t": format!("{h1:016x}"),
                "hash_nt": format!("{hn:016x}"),
                "trot_resets": resets,
                "still_height_m": p1[1],
                "still_drift_mm": drift * 1000.0,
                "still_max_speed_last_mm_s": max_speed_last * 1000.0,
                "random_falls": falls,
                "random_explosions": explosions,
                "trot_progress_m": trot_progress,
                "trot_fell": trot_fell,
            }),
        )?;
        println!("sonuçlar: {p}");
    }
    Ok(())
}

fn cmd_ppo(args: &Args) -> Result<(), String> {
    let env_name: String = args.get("env", "cartpole".to_string())?;
    let seeds: u64 = args.get("seeds", 5)?;
    let json_path = args.get_str("json").map(PathBuf::from);
    let machine = machine_name();
    let threads = rayon::current_num_threads();
    let mut rows = Vec::new();

    match env_name.as_str() {
        "cartpole" => {
            let max_steps: u64 = args.get("max-steps", 500_000)?;
            let n_envs: usize = args.get("envs", 4)?;
            println!(
                "NN-SIM PPO — ters sarkaç, {n_envs} ortam, en fazla {max_steps} adım, {machine}, {threads} iş parçacığı"
            );
            for s in 0..seeds {
                let seed = 1000 + s;
                let mut env = CartPoleEnv::new(n_envs);
                let program = load_reward(args, "ayakta_tut.py", env.fields())?;
                let mut reward = ProgramReward::new(program);
                let cfg = PpoConfig {
                    total_steps: max_steps,
                    seed,
                    ..PpoConfig::discrete_defaults()
                };
                let mut ppo = Ppo::new(cfg, env.spec(), n_envs);
                ppo.start(&mut env);
                let t0 = Instant::now();
                let mut solved: Option<(u64, f64)> = None;
                while ppo.stats.global_step < max_steps {
                    ppo.train_update(&mut env, &mut reward);
                    if ppo.stats.episodes >= 20 && ppo.stats.recent_return >= 475.0 {
                        solved = Some((ppo.stats.global_step, t0.elapsed().as_secs_f64()));
                        break;
                    }
                }
                println!(
                    "  tohum {seed}: çözme adımı {} ({} sn) │ son 20 deneme ortalaması {} │ açıklanan varyans {}",
                    solved.map_or("—".to_string(), |(st, _)| st.to_string()),
                    solved.map_or("—".to_string(), |(_, t)| tr(t, 2)),
                    tr(ppo.stats.recent_return as f64, 1),
                    tr(ppo.stats.explained_var as f64, 2)
                );
                rows.push(json!({
                    "seed": seed,
                    "solved_at": solved.map(|x| x.0),
                    "time_s": solved.map(|x| x.1),
                    "steps": ppo.stats.global_step,
                    "recent_return": ppo.stats.recent_return,
                }));
            }
            let solved: Vec<f64> = rows
                .iter()
                .filter_map(|r| r["solved_at"].as_u64().map(|x| x as f64))
                .collect();
            println!(
                "özet: {}/{} tohum çözdü, medyan çözme adımı {}",
                solved.len(),
                rows.len(),
                tr(median(&solved), 0)
            );
        }
        "car" => {
            let track = load_track(args)?;
            let max_steps: u64 = args.get("max-steps", 3_000_000)?;
            let n_envs: usize = args.get("envs", 64)?;
            let reward_name: String = args.get("reward", "ilerleme.py".to_string())?;
            let env_cfg = CarEnvConfig::default();
            println!(
                "NN-SIM PPO — araba, pist {} ({} m), {n_envs} araba, ödül {reward_name}, {machine}, {threads} iş parçacığı",
                track.name,
                tr(track.length as f64, 0)
            );
            let first_seed: u64 = args.get("first-seed", 1000)?;
            for s in 0..seeds {
                let seed = first_seed + s;
                let mut env = CarEnv::new(track.clone(), env_cfg.clone(), n_envs);
                let program = load_reward(args, &reward_name, env.fields())?;
                let mut reward = ProgramReward::new(program);
                let cfg = ppo_cfg(args, max_steps, seed)?;
                let mut ppo = Ppo::new(cfg, env.spec(), n_envs);
                ppo.start(&mut env);
                let mut train_s = 0.0;
                let mut first_lap: Option<(u64, f64, f32)> = None;
                let mut best_progress = 0.0f32;
                while ppo.stats.global_step < max_steps {
                    let t0 = Instant::now();
                    ppo.train_update(&mut env, &mut reward);
                    train_s += t0.elapsed().as_secs_f64();
                    let (lap, progress) = eval_car_policy(&ppo, &track, &env_cfg);
                    best_progress = best_progress.max(progress);
                    if ppo.stats.updates % 10 == 0 || lap.is_some() {
                        println!(
                            "    güncelleme {:>4} │ adım {:>8} │ eğitim {:>6} sn │ ortalama eylemle ilerleme {:>7} m{}",
                            ppo.stats.updates,
                            ppo.stats.global_step,
                            tr(train_s, 1),
                            tr(progress as f64, 0),
                            lap.map_or(String::new(), |t| format!(" │ tam tur {} sn", tr(t as f64, 1)))
                        );
                    }
                    if let Some(t) = lap {
                        first_lap = Some((ppo.stats.global_step, train_s, t));
                        break;
                    }
                }
                println!(
                    "  tohum {seed}: ilk tam tur {} │ en iyi ilerleme {} m",
                    first_lap.map_or("yok".to_string(), |(st, t, lt)| format!(
                        "{st} adımda, {} sn eğitimle (tur {} sn)",
                        tr(t, 1),
                        tr(lt as f64, 1)
                    )),
                    tr(best_progress as f64, 0)
                );
                rows.push(json!({
                    "seed": seed,
                    "first_lap_step": first_lap.map(|x| x.0),
                    "first_lap_train_s": first_lap.map(|x| x.1),
                    "lap_time_s": first_lap.map(|x| x.2),
                    "steps": ppo.stats.global_step,
                    "train_s": train_s,
                    "steps_per_s": ppo.stats.global_step as f64 / train_s.max(1e-9),
                    "best_progress_m": best_progress,
                }));
            }
            let times: Vec<f64> = rows
                .iter()
                .filter_map(|r| r["first_lap_train_s"].as_f64())
                .collect();
            println!(
                "özet: {}/{} tohumda tam tur, medyan eğitim süresi {} sn",
                times.len(),
                rows.len(),
                tr(median(&times), 1)
            );
        }
        "drone" => {
            let course_name: String = args.get("course", "halka_01".to_string())?;
            let path = content_dir(args).join("courses").join(format!("{course_name}.json"));
            let course = Arc::new(Course::load(&path)?);
            let max_steps: u64 = args.get("max-steps", 5_000_000)?;
            let n_envs: usize = args.get("envs", 64)?;
            let reward_name: String = args.get("reward", "drone_kapi.py".to_string())?;
            let env_cfg = DroneEnvConfig::default();
            let first_seed: u64 = args.get("first-seed", 1000)?;
            println!(
                "NN-SIM PPO — drone, parkur {} ({} kapı), {n_envs} drone, ödül {reward_name}, {machine}, {threads} iş parçacığı",
                course.name,
                course.gates.len()
            );
            for s in 0..seeds {
                let seed = first_seed + s;
                let mut env = DroneEnv::new(course.clone(), env_cfg.clone(), n_envs);
                let program = load_reward(args, &reward_name, env.fields())?;
                let mut reward = ProgramReward::new(program);
                let mut ppo = Ppo::new(ppo_cfg(args, max_steps, seed)?, env.spec(), n_envs);
                ppo.start(&mut env);
                let mut train_s = 0.0;
                let mut first_lap: Option<(u64, f64, f32)> = None;
                let mut best_gates = 0u32;
                while ppo.stats.global_step < max_steps {
                    let t0 = Instant::now();
                    ppo.train_update(&mut env, &mut reward);
                    train_s += t0.elapsed().as_secs_f64();
                    let (lap, gates) = eval_drone_policy(&ppo, &course, &env_cfg);
                    best_gates = best_gates.max(gates);
                    if ppo.stats.updates % 20 == 0 || lap.is_some() {
                        println!(
                            "    güncelleme {:>4} │ adım {:>8} │ eğitim {:>6} sn │ ortalama eylemle geçilen kapı {:>3}{}",
                            ppo.stats.updates,
                            ppo.stats.global_step,
                            tr(train_s, 1),
                            gates,
                            lap.map_or(String::new(), |t| format!(" │ tam tur {} sn", tr(t as f64, 1)))
                        );
                    }
                    if let Some(t) = lap {
                        first_lap = Some((ppo.stats.global_step, train_s, t));
                        break;
                    }
                }
                println!(
                    "  tohum {seed}: tam tur {} │ en çok geçilen kapı {best_gates}",
                    first_lap.map_or("yok".to_string(), |(st, t, lt)| format!(
                        "{st} adımda, {} sn eğitimle (tur {} sn)",
                        tr(t, 1),
                        tr(lt as f64, 1)
                    ))
                );
                rows.push(json!({
                    "seed": seed,
                    "first_lap_step": first_lap.map(|x| x.0),
                    "first_lap_train_s": first_lap.map(|x| x.1),
                    "lap_time_s": first_lap.map(|x| x.2),
                    "steps": ppo.stats.global_step,
                    "train_s": train_s,
                    "steps_per_s": ppo.stats.global_step as f64 / train_s.max(1e-9),
                    "best_gates": best_gates,
                }));
            }
            let times: Vec<f64> = rows
                .iter()
                .filter_map(|r| r["first_lap_train_s"].as_f64())
                .collect();
            println!(
                "özet: {}/{} tohumda tam tur, medyan eğitim süresi {} sn",
                times.len(),
                rows.len(),
                tr(median(&times), 1)
            );
        }
        "quadruped" => {
            let max_steps: u64 = args.get("max-steps", 30_000_000)?;
            let n_envs: usize = args.get("envs", 64)?;
            let reward_name: String = args.get("reward", "kopek_yuru.py".to_string())?;
            let env_cfg = QuadrupedConfig::default();
            let first_seed: u64 = args.get("first-seed", 1000)?;
            let eval_every: u32 = args.get("eval-every", 5)?;
            // --until steps: ilk başarıda durmadan --max-steps'e kadar eğitir (kaydedilen politika sonuncusu)
            let until_steps = args.get_str("until") == Some("steps");
            println!(
                "NN-SIM PPO — dört bacaklı robot (Rapier), {n_envs} robot, ödül {reward_name}, {machine}, {threads} iş parçacığı"
            );
            for s in 0..seeds {
                let seed = first_seed + s;
                let mut env = QuadrupedEnv::new(env_cfg.clone(), n_envs);
                let program = load_reward(args, &reward_name, env.fields())?;
                let mut reward = ProgramReward::new(program);
                let mut ppo = Ppo::new(ppo_cfg(args, max_steps, seed)?, env.spec(), n_envs);
                ppo.start(&mut env);
                let mut train_s = 0.0;
                let mut success: Option<(u64, f64, f32)> = None;
                let mut best_10s = 0.0f32;
                let mut last = QuadEval::default();
                while ppo.stats.global_step < max_steps {
                    let t0 = Instant::now();
                    ppo.train_update(&mut env, &mut reward);
                    train_s += t0.elapsed().as_secs_f64();
                    if ppo.stats.updates % eval_every != 0 {
                        continue;
                    }
                    last = eval_quadruped_policy(&ppo, &env_cfg, 10.0);
                    let (alive_s, at10) = (last.alive_s, last.at_check);
                    let ok = alive_s >= 10.0 && at10 >= 5.0;
                    if alive_s >= 10.0 {
                        best_10s = best_10s.max(at10);
                    }
                    if ppo.stats.updates % (eval_every * 10) == 0 || (ok && success.is_none()) {
                        println!(
                            "    güncelleme {:>4} │ adım {:>9} │ eğitim {:>6} sn │ ortalama eylemle ayakta {:>5} sn, 10. sn ilerleme {:>5} m │ getiri {}",
                            ppo.stats.updates,
                            ppo.stats.global_step,
                            tr(train_s, 1),
                            tr(alive_s as f64, 1),
                            tr(at10 as f64, 2),
                            tr(ppo.stats.recent_return as f64, 2)
                        );
                    }
                    if ok && success.is_none() {
                        success = Some((ppo.stats.global_step, train_s, at10));
                        if !until_steps {
                            break;
                        }
                    }
                }
                println!(
                    "  tohum {seed}: başarı {} │ 10 sn'de en iyi ilerleme {} m │ son değerlendirme: ayakta {} sn, bölüm sonu {} m, gövde yüksekliği ortalama {} m / en düşük {} m",
                    success.map_or("yok".to_string(), |(st, t, m)| format!(
                        "{st} adımda, {} sn eğitimle ({} m / 10 sn)",
                        tr(t, 1),
                        tr(m as f64, 2)
                    )),
                    tr(best_10s as f64, 2),
                    tr(last.alive_s as f64, 1),
                    tr(last.at_end as f64, 2),
                    tr(last.mean_height as f64, 3),
                    tr(last.min_height as f64, 3)
                );
                if let Some(t) = args.get_str("save-policy") {
                    let p = PathBuf::from(t.replace("{seed}", &seed.to_string()));
                    save_policy(&ppo, &p)?;
                    println!("    politika: {}", p.display());
                }
                rows.push(json!({
                    "seed": seed,
                    "success_step": success.map(|x| x.0),
                    "success_train_s": success.map(|x| x.1),
                    "progress_10s_m": success.map(|x| x.2),
                    "steps": ppo.stats.global_step,
                    "train_s": train_s,
                    "steps_per_s": ppo.stats.global_step as f64 / train_s.max(1e-9),
                    "best_progress_10s_m": best_10s,
                    "final_eval_alive_s": last.alive_s,
                    "final_eval_progress_m": last.at_end,
                    "final_eval_mean_height_m": last.mean_height,
                    "final_eval_min_height_m": last.min_height,
                }));
            }
            let times: Vec<f64> = rows
                .iter()
                .filter_map(|r| r["success_train_s"].as_f64())
                .collect();
            println!(
                "özet: {}/{} tohumda başarı, medyan eğitim süresi {} sn",
                times.len(),
                rows.len(),
                tr(median(&times), 1)
            );
        }
        "plane" => {
            let route_name: String = args.get("route", "rota_01".to_string())?;
            let path = content_dir(args).join("routes").join(format!("{route_name}.json"));
            let route = Arc::new(Route::load(&path)?);
            let max_steps: u64 = args.get("max-steps", 30_000_000)?;
            let n_envs: usize = args.get("envs", 64)?;
            let reward_name: String = args.get("reward", "ucak_rota_yamali.py".to_string())?;
            // Eğitim ortamı müfredatla (bölümlerin bir kısmı havada başlar), değerlendirme pistten
            let eval_cfg = PlaneEnvConfig::default();
            let env_cfg = PlaneEnvConfig {
                airborne_start: args.get("airborne-start", 0.5)?,
                ..eval_cfg.clone()
            };
            let first_seed: u64 = args.get("first-seed", 1000)?;
            let eval_every: u32 = args.get("eval-every", 2)?;
            let until_steps = args.get_str("until") == Some("steps");
            println!(
                "NN-SIM PPO — pervaneli uçak, rota {} ({} nokta), {n_envs} uçak, ödül {reward_name}, havada başlayan bölüm oranı {}, {machine}, {threads} iş parçacığı",
                route.name,
                route.waypoints.len(),
                tr(env_cfg.airborne_start as f64, 2)
            );
            for s in 0..seeds {
                let seed = first_seed + s;
                let mut env = PlaneEnv::new(route.clone(), env_cfg.clone(), n_envs);
                let program = load_reward(args, &reward_name, env.fields())?;
                let mut reward = ProgramReward::new(program);
                apply_params(args, &mut reward)?;
                let mut pcfg = ppo_cfg(args, max_steps, seed)?;
                if args.get_str("init-log-std").is_none() {
                    // Uçakta başlangıç gürültüsü σ 1 olunca neredeyse her uçuş kanat ucuyla biter
                    // (`nnsim-bench ucak`); σ ≈ 0,5 ile başlanır.
                    pcfg.init_log_std = -0.7;
                }
                let mut ppo = Ppo::new(pcfg, env.spec(), n_envs);
                ppo.start(&mut env);
                let mut train_s = 0.0;
                let mut success: Option<(u64, f64, PlaneEval)> = None;
                let mut best = 0u32;
                let mut first_liftoff: Option<(u64, f64)> = None;
                let mut last = PlaneEval::default();
                while ppo.stats.global_step < max_steps {
                    let t0 = Instant::now();
                    ppo.train_update(&mut env, &mut reward);
                    train_s += t0.elapsed().as_secs_f64();
                    if ppo.stats.updates % eval_every != 0 {
                        continue;
                    }
                    last = eval_plane_policy(&ppo, &route, &eval_cfg);
                    best = best.max(last.reached);
                    if first_liftoff.is_none() && last.liftoff_s.is_some() {
                        first_liftoff = Some((ppo.stats.global_step, train_s));
                    }
                    let ok = last.reached >= 3;
                    if ppo.stats.updates % (eval_every * 20) == 0 || (ok && success.is_none()) {
                        println!(
                            "    güncelleme {:>4} │ adım {:>9} │ eğitim {:>6} sn │ ortalama eylemle: kalkış {}, varılan nokta {}{} │ getiri {}",
                            ppo.stats.updates,
                            ppo.stats.global_step,
                            tr(train_s, 1),
                            last.liftoff_s.map_or("yok".to_string(), |t| format!("{} sn", tr(t as f64, 1))),
                            last.reached,
                            last.crash_reason.map_or(String::new(), |r| format!(" (kaza: {r})")),
                            tr(ppo.stats.recent_return as f64, 2)
                        );
                    }
                    if ok && success.is_none() {
                        success = Some((ppo.stats.global_step, train_s, last));
                        if !until_steps {
                            break;
                        }
                    }
                }
                println!(
                    "  tohum {seed}: başarı {} │ ilk kalkış {} │ en çok varılan nokta {best} │ son değerlendirme: {} nokta{}",
                    success.map_or("yok".to_string(), |(st, t, e)| format!(
                        "{st} adımda, {} sn eğitimle (kalkış {} sn, 3. nokta {} sn)",
                        tr(t, 1),
                        tr(e.liftoff_s.unwrap_or(0.0) as f64, 1),
                        tr(e.third_s.unwrap_or(0.0) as f64, 1)
                    )),
                    first_liftoff.map_or("yok".to_string(), |(st, t)| format!("{st} adımda ({} sn)", tr(t, 1))),
                    last.reached,
                    last.crash_reason.map_or(String::new(), |r| format!(", kaza: {r}"))
                );
                if let Some(t) = args.get_str("save-policy") {
                    let p = PathBuf::from(t.replace("{seed}", &seed.to_string()));
                    save_policy(&ppo, &p)?;
                    println!("    politika: {}", p.display());
                }
                rows.push(json!({
                    "seed": seed,
                    "success_step": success.map(|x| x.0),
                    "success_train_s": success.map(|x| x.1),
                    "liftoff_s": success.and_then(|x| x.2.liftoff_s),
                    "third_waypoint_s": success.and_then(|x| x.2.third_s),
                    "first_liftoff_step": first_liftoff.map(|x| x.0),
                    "first_liftoff_train_s": first_liftoff.map(|x| x.1),
                    "steps": ppo.stats.global_step,
                    "train_s": train_s,
                    "steps_per_s": ppo.stats.global_step as f64 / train_s.max(1e-9),
                    "best_waypoints": best,
                    "final_eval_waypoints": last.reached,
                    "final_eval_crashed": last.crashed,
                    "final_eval_crash_reason": last.crash_reason,
                    "final_eval_alive_s": last.alive_s,
                }));
            }
            let times: Vec<f64> = rows
                .iter()
                .filter_map(|r| r["success_train_s"].as_f64())
                .collect();
            println!(
                "özet: {}/{} tohumda başarı (kalkış ve 3 rota noktası), medyan eğitim süresi {} sn",
                times.len(),
                rows.len(),
                tr(median(&times), 1)
            );
        }
        other => return Err(format!("bilinmeyen ortam: {other} (cartpole, car, drone, plane ya da quadruped)")),
    }
    if let Some(p) = json_path {
        write_json(
            &p,
            &json!({"scenario": format!("ppo_{env_name}"), "machine": machine, "threads": threads, "rows": rows}),
        )?;
        println!("sonuçlar: {}", p.display());
    }
    Ok(())
}

fn cmd_hash(args: &Args) -> Result<(), String> {
    let track = load_track(args)?;
    let agents: usize = args.get("agents", 64)?;
    let steps: usize = args.get("steps", 10_000)?;
    let seed: u64 = args.get("seed", 1)?;

    let mut env = CarEnv::new(track.clone(), CarEnvConfig::default(), agents);
    let od = env.spec().obs_dim;
    let ad = env.spec().act_dim;
    let mlp = Mlp::new(&[od, 16, 16, ad], Activation::Tanh);
    let d = mlp.param_count();
    let mut params = vec![0.0; agents * d];
    for i in 0..agents {
        let mut rng = Rng::derive(seed, i as u64);
        mlp.init(&mut rng, &mut params[i * d..(i + 1) * d]);
    }
    let mut obs = vec![0.0; agents * od];
    let mut act = vec![0.0; agents * ad];
    let mut scratch = vec![0.0; mlp.scratch_len()];
    let mut resets = 0;

    println!(
        "NN-SIM determinizm özeti — pist {}, {} ajan, {} adım, tohum {} ({})",
        track.name,
        agents,
        steps,
        seed,
        machine_name()
    );
    for step in 0..steps {
        if env.alive().iter().all(|a| !a) {
            env.reset(&vec![0; agents]);
            resets += 1;
        }
        env.observations(&mut obs);
        for i in 0..agents {
            if env.alive()[i] {
                mlp.forward(
                    &params[i * d..(i + 1) * d],
                    &obs[i * od..(i + 1) * od],
                    &mut scratch,
                    &mut act[i * ad..(i + 1) * ad],
                );
            }
        }
        env.step(&act);
        if (step + 1) % 2000 == 0 {
            println!("  adım {:>6}: {:016x}", step + 1, env.state_hash());
        }
    }
    println!("  son özet: {:016x} ({} sıfırlama)", env.state_hash(), resets);
    Ok(())
}


/// `robot`: Robot Laboratuvarı seviyelerini ölçer (her tohumda bütçenin tamamı kadar eğitim, en iyi
/// beynin sınavı). Kurulum komut satırından değiştirilebilir; tohumlar paralel eğitilir.
fn cmd_robot(args: &Args) -> Result<(), String> {
    use nnsim_academy::{list_robot_levels, load_robot_reward, robot_exam, walk_robot, RobotLevel, RobotTrainer, Walk};
    use rayon::prelude::*;
    let content = content_dir(args);
    let ids: Vec<String> = match args.get_str("level") {
        None | Some("hepsi") => list_robot_levels(&content),
        Some(id) => vec![id.to_string()],
    };
    let which = args.get_str("setup").unwrap_or("solution").to_string();
    let seeds: u64 = args.get("seeds", 3)?;
    let first: u64 = args.get("first-seed", 1)?;
    let every: u32 = args.get("every", 0)?;
    let stop_at: Option<u32> = args.get_opt("stop-at")?;
    let exam_at = exam_rounds(args)?;
    let serial = args.get_str("serial").is_some();
    let ent: Option<f32> = args.get_opt("ent")?;
    let lr: Option<f32> = args.get_opt("lr")?;
    for id in ids {
        let base = RobotLevel::load(&content, &id)?;
        let mut def = base.def.clone();
        if let Some(r) = args.get_opt::<u32>("rounds")? {
            def.limits.rounds = r;
        }
        let mut setup = if which == "garage" { def.garage.clone() } else { def.solution.clone() };
        let flag = |name: &str| -> Result<Option<bool>, String> { Ok(args.get_opt::<u32>(name)?.map(|v| v == 1)) };
        if let Some(r) = args.get_str("reward") {
            setup.reward = r.to_string();
        }
        if let Some(p) = args.get_str("reward-code") {
            setup.reward_code = Some(std::fs::read_to_string(p).map_err(|e| format!("{p}: {e}"))?);
        }
        if let Some(l) = args.get_str("learning") {
            setup.learning = l.to_string();
        }
        if let Some(l) = args.get_str("explore") {
            setup.exploration = l.to_string();
        }
        if let Some(h) = args.get_str("horizon") {
            setup.horizon = h.to_string();
        }
        if let Some(v) = flag("fall-end")? {
            setup.end_on_fall = v;
        }
        if let Some(v) = flag("terrain")? {
            setup.terrain_training = v;
        }
        if let Some(v) = flag("push")? {
            setup.push_training = v;
        }
        if let Some(v) = flag("payload")? {
            setup.payload_training = v;
        }
        if let Some(v) = flag("scanner")? {
            setup.scanner = v;
            def.limits.scanner_option |= v;
        }
        if let Some(v) = flag("compass")? {
            setup.compass = v;
            def.limits.compass_option |= v;
        }
        if let Some(v) = flag("imu")? {
            setup.imu = v;
        }
        if let Some(v) = flag("joint-speed")? {
            setup.joint_speed = v;
        }
        if let Some(m) = args.get_str("motors") {
            setup.motors = m.to_string();
        }
        if let Some(l) = args.get_str("lessons") {
            setup.lessons = l
                .split(',')
                .map(|h| h.trim().parse().map_err(|_| format!("--lessons: {h}")))
                .collect::<Result<_, _>>()?;
        }
        if let Some(m) = args.get_opt::<f32>("pass-m")? {
            setup.pass_m = m;
        }
        if let Some(n) = args.get_opt::<usize>("robots")? {
            setup.robots = n;
        }
        if let Some(n) = args.get_opt::<usize>("neurons")? {
            setup.brain.neurons = n;
        }
        if let Some(n) = args.get_opt::<usize>("layers")? {
            setup.brain.layers = n;
        }
        if let Some(kv) = args.get_str("param") {
            for part in kv.split(',') {
                if let Some((k, v)) = part.split_once('=') {
                    setup.params.insert(k.to_string(), v.parse().map_err(|_| format!("--param: {part}"))?);
                }
            }
        }
        def.limits.max_neurons = def.limits.max_neurons.max(setup.neurons());
        def.limits.max_robots = def.limits.max_robots.max(setup.robots);
        if let Some(cm) = args.get_opt::<f32>("exam-cm")? {
            // Sınavın tahtalarını ölçekle: en yüksek tahta bu kadar cm
            if let Some(t) = def.exam_terrain.as_mut() {
                let k = 0.01 * cm / t.height[1];
                t.height = [t.height[0] * k, t.height[1] * k];
            }
        }
        if let (Some(n), Some(p)) = (args.get_opt("layouts")?, def.lesson_plan.as_mut()) {
            p.practice_layouts = n;
        }
        if let Some(p) = def.lesson_plan.as_mut() {
            p.stuck_s = args.get_opt("stuck")?.unwrap_or(p.stuck_s);
        }
        def.garage = setup.clone();
        def.solution = setup.clone();
        let lvl = Arc::new(RobotLevel::from_def(def)?);
        let prog = load_robot_reward(&content, &lvl, &setup)?;
        println!(
            "{} · {} — kurulum {which}: beyin {}×{}, {} robot, öğrenme {}, keşif {}, ufuk {}, düşünce bitir {}, engelle eğitim {}, itmeyle {}, yükle {}, tarayıcı {}, IMU {}, eklem hızı {}, motor {}, ödül {} {:?}, bütçe {} tur",
            lvl.def.id,
            lvl.def.title,
            setup.brain.layers,
            setup.brain.neurons,
            setup.robots,
            setup.learning,
            setup.exploration,
            setup.horizon,
            setup.end_on_fall,
            setup.terrain_training,
            setup.push_training,
            setup.payload_training,
            setup.scanner,
            setup.imu,
            setup.joint_speed,
            setup.motors,
            setup.reward,
            setup.params,
            lvl.def.limits.rounds
        );
        if lvl.def.limits.lesson_option {
            println!("  ders planı (cm): {:?}, geçmek için {} m", setup.lessons, tr(setup.pass_m as f64, 1));
        }
        // --exam-scan 0,4,8: aynı beyin, farklı yükseklikte tahtalarla beşer sınav
        let mut scan: Vec<(f32, RobotLevel)> = Vec::new();
        if let Some(l) = args.get_str("exam-scan") {
            for h in l.split(',') {
                let cm: f32 = h.trim().parse().map_err(|_| format!("--exam-scan: {h}"))?;
                let mut d = lvl.def.clone();
                if let Some(t) = d.exam_terrain.as_mut() {
                    let k = 0.01 * cm / t.height[1];
                    t.height = [t.height[0] * k, t.height[1] * k];
                }
                scan.push((cm, RobotLevel::from_def(d)?));
            }
        }
        let run = |seed: u64| -> String {
            let t0 = Instant::now();
            let mut t = RobotTrainer::with_ppo(lvl.clone(), setup.clone(), prog.clone(), seed, |c| {
                if let Some(e) = ent {
                    c.ent_coef = e;
                }
                if let Some(l) = lr {
                    c.learning_rate = l;
                }
            });
            let mut log = String::new();
            while !t.finished() && stop_at.is_none_or(|n| t.rounds_done() < n) {
                t.train_round();
                let r = t.rounds.last().unwrap();
                if every > 0 && r.round % every == 0 {
                    let e = &r.eval;
                    log.push_str(&format!(
                        "      t{seed} tur {:>4}: {} {} sn │ yol {} m │ gövde {} m (en düşük {}) │ {} J/m │ düşüş {} │ getiri {} │ σ {}{}\n",
                        r.round,
                        e.end,
                        tr(e.time_s as f64, 1),
                        tr(e.distance as f64, 2),
                        tr(e.mean_height as f64, 2),
                        tr(e.min_height as f64, 2),
                        tr(e.energy_per_m as f64, 0),
                        e.falls,
                        tr(r.mean_return as f64, 2),
                        tr(t.exploration_sigma() as f64, 2),
                        if r.lessons.is_empty() {
                            String::new()
                        } else {
                            format!(
                                " │ {} dizilişte ort. {} m, {} düştü │ dersler {:?}",
                                r.practice_walks,
                                tr(r.practice_distance as f64, 1),
                                r.practice_falls,
                                r.lessons
                            )
                        },
                    ));
                }
                if exam_at.contains(&t.rounds_done()) {
                    let best = t.best.as_ref().map_or(0, |b| b.1);
                    let rep = robot_exam(&lvl, &setup, &t.ppo.actor, t.exam_params(), best, t.rounds_done());
                    log.push_str(&format!(
                        "      t{seed} {:>4}. turda sınav: {} yıldız │ {} {} sn │ yol {} m │ en iyi tur {best}\n",
                        t.rounds_done(),
                        rep.stars,
                        rep.eval.end,
                        tr(rep.eval.time_s as f64, 1),
                        tr(rep.eval.distance as f64, 2),
                    ));
                }
            }
            let train_s = t0.elapsed().as_secs_f64();
            let best_round = t.best.as_ref().map_or(0, |b| b.1);
            let rep = robot_exam(&lvl, &setup, &t.ppo.actor, t.exam_params(), best_round, t.rounds_done());
            let e = &rep.eval;
            log.push_str(&format!(
                "  tohum {seed}: {} yıldız │ sınav {} {} sn │ yol {} m │ gövde {} m (en düşük {}) │ {} J/m │ hız {} m/s │ yana {} m │ tahta {} │ itme {} │ yük {} kg │ en iyi tur {} │ eğitim {} sn{}",
                rep.stars,
                e.end,
                tr(e.time_s as f64, 1),
                tr(e.distance as f64, 2),
                tr(e.mean_height as f64, 2),
                tr(e.min_height as f64, 2),
                tr(e.energy_per_m as f64, 0),
                tr(e.speed as f64, 2),
                tr(e.drift as f64, 2),
                e.planks,
                e.pushes,
                tr(e.payload as f64, 1),
                best_round,
                tr(train_s, 1),
                rep.hint.as_ref().map_or(String::new(), |h| format!(" │ ipucu ({}): {h}", rep.hint_when))
            ));
            // Ders planında: deneme yürüyüşü ikinci yıldızın yolunu ilk kaçıncı turda yürüdü?
            let goal = lvl.def.goals.stars.get(1).and_then(|c| c.iter().find(|c| c.metric == "distance")).map(|c| c.value);
            if let (Some(m), true) = (goal, lvl.def.limits.lesson_option) {
                let first = t.rounds.iter().find(|r| r.practice_distance >= m).map_or("-".to_string(), |r| r.round.to_string());
                log.push_str(&format!("\n      t{seed} deneme {} m'yi ilk geçtiği tur: {first}", tr(m as f64, 0)));
            }
            for (cm, l) in &scan {
                let mut ds = Vec::new();
                let mut falls = 0;
                for k in 0..5 {
                    let e = walk_robot(l, &setup, &t.ppo.actor, t.exam_params(), Walk::Exam, 9000 + k, false, None);
                    falls += (e.end == "fallen") as u32;
                    ds.push(e.distance);
                }
                ds.sort_by(f32::total_cmp);
                log.push_str(&format!(
                    "\n      t{seed} tarama {} cm: ortanca {} m (en az {}, en çok {}), {falls}/5 düştü",
                    tr(*cm as f64, 0),
                    tr(ds[2] as f64, 1),
                    tr(ds[0] as f64, 1),
                    tr(ds[4] as f64, 1)
                ));
            }
            format!("{}\t{}\t{}", rep.stars, train_s, log)
        };
        let seeds_v: Vec<u64> = (0..seeds).map(|s| first + s).collect();
        let outs: Vec<String> = if serial {
            seeds_v.iter().map(|&s| run(s)).collect()
        } else {
            seeds_v.par_iter().map(|&s| run(s)).collect()
        };
        let mut hist = [0u32; 4];
        let mut times = Vec::new();
        for o in outs {
            let mut it = o.splitn(3, '\t');
            let stars: usize = it.next().unwrap().parse().unwrap();
            let ts: f64 = it.next().unwrap().parse().unwrap();
            hist[stars] += 1;
            times.push(ts);
            println!("{}", it.next().unwrap());
        }
        println!(
            "özet: 0★ {} · 1★ {} · 2★ {} · 3★ {} │ medyan eğitim {} sn\n",
            hist[0],
            hist[1],
            hist[2],
            hist[3],
            tr(median(&times), 1)
        );
    }
    Ok(())
}

/// İniş roketi: örnek otopilotla Ay'a ve Mars'a inişler (eylemlere gürültü eklenerek), rastgele
/// eylemlerle hız ve belirlenimcilik özeti (`roket`; CI özeti Mac'tekiyle karşılaştırır)
fn cmd_rocket(args: &Args) -> Result<(), String> {
    use nnsim_envs::rocket_env::landing_autopilot;
    use nnsim_envs::{RocketEnd, RocketEnv, RocketEnvConfig, MARS, MOON};
    let n: usize = args.get("agents", 64)?;
    let steps: u32 = args.get("steps", 3000)?;
    let trials: usize = args.get("episodes", 64)?;
    let cfg = RocketEnvConfig::default();
    let machine = machine_name();
    println!(
        "NN-SIM iniş roketi — denetim {} Hz × {} fizik alt adımı, {machine}",
        tr(1.0 / cfg.dt as f64, 0),
        cfg.substeps
    );
    // 1) Otopilotla inişler: Ay ve Mars, gürültüsüz ve gürültülü
    for planet in [MOON, MARS] {
        for noise in [0.0f32, 0.1, 0.25, 0.5] {
            let c = RocketEnvConfig {
                planets: vec![planet],
                ..RocketEnvConfig::default()
            };
            let mut env = RocketEnv::new(c, trials);
            env.reset(&(0..trials as u64).collect::<Vec<_>>());
            let mut rng = Rng::new(11);
            let mut act = vec![0.0f32; trials * 3];
            while env.alive().iter().any(|&a| a) {
                for i in 0..trials {
                    let a = landing_autopilot(&env, i);
                    for k in 0..3 {
                        act[i * 3 + k] = (a[k] + noise * rng.normal()).clamp(-1.0, 1.0);
                    }
                }
                env.step(&act);
            }
            let (mut landed, mut pad, mut crash, mut soft) = (0, 0, 0, 0.0f32);
            let (mut t, mut fuel) = (0.0f32, 0.0f32);
            let mut ends: std::collections::BTreeMap<&str, u32> = Default::default();
            for i in 0..trials {
                let e = env.end_reason(i);
                if e != RocketEnd::Landed {
                    *ends.entry(e.id()).or_default() += 1;
                }
                if e == RocketEnd::Landed {
                    landed += 1;
                    pad += env.on_pad(i) as u32;
                    soft += env.log(i).first_impact;
                    t += env.time_s(i);
                    fuel += env.log(i).fuel_used;
                }
                crash += e.is_crash() as u32;
            }
            let k = landed.max(1) as f32;
            println!(
                "  {:<4} otopilot + gürültü σ {:<4}: {landed}/{trials} indi ({pad} alanda), {crash} kaza │ değme {} m/s │ süre {} sn │ yakıt {} kg{}",
                planet.id(),
                tr(noise as f64, 2),
                tr((soft / k) as f64, 2),
                tr((t / k) as f64, 1),
                tr((fuel / k) as f64, 1),
                if ends.is_empty() { String::new() } else { format!(" │ inmeyenler {ends:?}") },
            );
        }
    }
    // 2) Hız ve belirlenimcilik: rastgele eylemler, biten roket yeniden başlar
    let mut env = RocketEnv::new(RocketEnvConfig::default(), n);
    let mut rng = Rng::new(3);
    let mut act = vec![0.0f32; n * 3];
    let seeds: Vec<u64> = (0..n as u64).collect();
    env.reset(&seeds);
    let mut hasher = nnsim_core::StateHasher::new();
    let t0 = Instant::now();
    for k in 0..steps {
        for x in act.iter_mut() {
            *x = rng.range(-1.0, 1.0);
        }
        env.step(&act);
        if k % 100 == 99 {
            hasher.write_u64(env.state_hash());
        }
        let dead: Vec<bool> = env.alive().iter().map(|a| !a).collect();
        if dead.iter().any(|&d| d) {
            env.reset_agents(&dead, &seeds);
        }
    }
    let secs = t0.elapsed().as_secs_f64();
    println!(
        "  hız: {} denetim adımı/sn (tek iş parçacığı) │ özet {:016x}",
        tr((n as f64 * steps as f64) / secs, 0),
        hasher.finish()
    );
    Ok(())
}

/// Uzay Üssü seviyeleri: başlangıç ya da çözüm kurulumuyla PPO eğitimi ve sınav (`uzay --level
/// uzay_01 --setup garage --seeds 8`). Kurulumun her parçası seçenekle değiştirilebilir.
fn cmd_space(args: &Args) -> Result<(), String> {
    use nnsim_academy::uzay::Descent;
    use nnsim_academy::{list_space_levels, load_space_reward, space_exam, SpaceLevel, SpaceTrainer};
    use rayon::prelude::*;
    let content = content_dir(args);
    let ids: Vec<String> = match args.get_str("level") {
        None | Some("hepsi") => list_space_levels(&content),
        Some(id) => vec![id.to_string()],
    };
    let which = args.get_str("setup").unwrap_or("solution").to_string();
    let seeds: u64 = args.get("seeds", 3)?;
    let first: u64 = args.get("first-seed", 1)?;
    let every: u32 = args.get("every", 0)?;
    let serial = args.get_str("serial").is_some();
    let trace = args.get_str("trace").is_some();
    let ent: Option<f32> = args.get_opt("ent")?;
    let lr: Option<f32> = args.get_opt("lr")?;
    // Bütçenin tamamını değil bu kadar turu eğit, sonra sınava gir (oyunda erken "Sınava geç")
    let stop_at: Option<u32> = args.get_opt("stop-at")?;
    for id in ids {
        let base = SpaceLevel::load(&content, &id)?;
        let mut def = base.def.clone();
        if let Some(r) = args.get_opt::<u32>("rounds")? {
            def.limits.rounds = r;
        }
        let mut setup = if which == "garage" { def.garage.clone() } else { def.solution.clone() };
        let flag = |name: &str| -> Result<Option<bool>, String> { Ok(args.get_opt::<u32>(name)?.map(|v| v == 1)) };
        if let Some(r) = args.get_str("reward") {
            setup.reward = r.to_string();
        }
        if let Some(p) = args.get_str("reward-code") {
            setup.reward_code = Some(std::fs::read_to_string(p).map_err(|e| format!("{p}: {e}"))?);
        }
        if let Some(l) = args.get_str("learning") {
            setup.learning = l.to_string();
        }
        if let Some(l) = args.get_str("explore") {
            setup.exploration = l.to_string();
        }
        if let Some(h) = args.get_str("horizon") {
            setup.horizon = h.to_string();
        }
        if let Some(c) = args.get_str("control") {
            setup.control = c.to_string();
            def.limits.control_option = true;
        }
        if let Some(v) = flag("velocity")? {
            setup.velocity_sensor = v;
            def.limits.sensor_option = true;
        }
        if let Some(v) = flag("gravity")? {
            setup.gravity_sensor = v;
            def.limits.gravity_option = true;
        }
        if let Some(p) = args.get_str("planets") {
            setup.planets = p.to_string();
            def.limits.planet_option = true;
        }
        if let Some(a) = args.get_str("also") {
            def.also = Some(nnsim_academy::uzay::AlsoExam {
                planet: a.to_string(),
                start: None,
            });
        }
        if let Some(n) = args.get_opt::<usize>("rockets")? {
            setup.rockets = n;
        }
        if let Some(n) = args.get_opt::<usize>("neurons")? {
            setup.brain.neurons = n;
        }
        if let Some(n) = args.get_opt::<usize>("layers")? {
            setup.brain.layers = n;
        }
        if let Some(kv) = args.get_str("param") {
            for part in kv.split(',') {
                if let Some((k, v)) = part.split_once('=') {
                    setup.params.insert(k.to_string(), v.parse().map_err(|_| format!("--param: {part}"))?);
                }
            }
        }
        def.limits.max_neurons = def.limits.max_neurons.max(setup.neurons());
        def.limits.max_rockets = def.limits.max_rockets.max(setup.rockets);
        def.garage = setup.clone();
        def.solution = setup.clone();
        let lvl = Arc::new(SpaceLevel::from_def(def)?);
        let prog = load_space_reward(&content, &lvl, &setup)?;
        println!(
            "{} · {} — kurulum {which}: beyin {}×{}, {} roket, öğrenme {}, keşif {}, ufuk {}, denetim {}, hız sensörü {}, yerçekimi sensörü {}, eğitim {}, sınav {}, ödül {} {:?}, bütçe {} tur",
            lvl.def.id,
            lvl.def.title,
            setup.brain.layers,
            setup.brain.neurons,
            setup.rockets,
            setup.learning,
            setup.exploration,
            setup.horizon,
            lvl.control_of(&setup),
            lvl.env_config(&setup, Descent::Training).velocity_sensor,
            lvl.env_config(&setup, Descent::Training).gravity_sensor,
            lvl.training_planets_id(&setup),
            lvl.def.exam_planet,
            setup.reward,
            setup.params,
            lvl.def.limits.rounds
        );
        let run = |seed: u64| -> String {
            let t0 = Instant::now();
            let mut t = SpaceTrainer::with_ppo(lvl.clone(), setup.clone(), prog.clone(), seed, |c| {
                if let Some(e) = ent {
                    c.ent_coef = e;
                }
                if let Some(l) = lr {
                    c.learning_rate = l;
                }
            });
            let mut log = String::new();
            while !t.finished() && stop_at.is_none_or(|n| t.rounds_done() < n) {
                t.train_round();
                let r = t.rounds.last().unwrap();
                if every > 0 && r.round % every == 0 {
                    let e = &r.eval;
                    log.push_str(&format!(
                        "      t{seed} tur {:>4}: {} {} sn │ indi {}/{} alanda {} │ değme {} m/s ×{} │ alan {} m │ yakıt %{} │ asılı {} sn │ ödül {} │ getiri {} │ σ {}\n",
                        r.round,
                        e.end,
                        tr(e.time_s as f64, 1),
                        r.landed,
                        r.practice_flights,
                        r.on_pad,
                        tr(e.touchdown_speed as f64, 2),
                        e.touchdowns,
                        tr(e.pad_distance as f64, 1),
                        tr(e.fuel_left as f64, 0),
                        tr(e.hover_s as f64, 1),
                        tr(r.practice_reward as f64, 1),
                        tr(r.mean_return as f64, 2),
                        tr(t.exploration_sigma() as f64, 2),
                    ));
                }
            }
            let train_s = t0.elapsed().as_secs_f64();
            let best_round = t.best.as_ref().map_or(0, |b| b.1);
            let rep = space_exam(&lvl, &setup, &t.ppo.actor, t.exam_params(), best_round, t.rounds_done());
            let e = &rep.eval;
            let also = e.also_planet.as_ref().map_or(String::new(), |p| {
                format!(
                    " │ {p}'da da: {} {} m/s alan {} m",
                    e.also_end,
                    tr(e.also_touchdown_speed as f64, 2),
                    tr(e.also_pad_distance as f64, 1)
                )
            });
            log.push_str(&format!(
                "  tohum {seed}: {} yıldız │ sınav ({}) {} {} sn │ değme {} m/s ×{} │ alan {} m │ yakıt %{}{} │ asılı {} sn{also} │ en iyi tur {} │ eğitim {} sn{}",
                rep.stars,
                e.planet,
                e.end,
                tr(e.time_s as f64, 1),
                tr(e.touchdown_speed as f64, 2),
                e.touchdowns,
                tr(e.pad_distance as f64, 1),
                tr(e.fuel_left as f64, 1),
                if e.fuel_out { " (bitti)" } else { "" },
                tr(e.hover_s as f64, 1),
                best_round,
                tr(train_s, 1),
                rep.hint.as_ref().map_or(String::new(), |h| format!(" │ ipucu ({}): {h}", rep.hint_when))
            ));
            if trace {
                log.push('\n');
                log.push_str(&trace_rocket(&lvl, &setup, &t.ppo.actor, t.exam_params()));
            }
            format!("{}\t{}\t{}", rep.stars, train_s, log)
        };
        let seeds_v: Vec<u64> = (0..seeds).map(|s| first + s).collect();
        let outs: Vec<String> = if serial {
            seeds_v.iter().map(|&s| run(s)).collect()
        } else {
            seeds_v.par_iter().map(|&s| run(s)).collect()
        };
        let mut hist = [0u32; 4];
        let mut times = Vec::new();
        for o in outs {
            let mut it = o.splitn(3, '\t');
            let stars: usize = it.next().unwrap().parse().unwrap();
            let ts: f64 = it.next().unwrap().parse().unwrap();
            hist[stars] += 1;
            times.push(ts);
            println!("{}", it.next().unwrap());
        }
        println!(
            "özet: 0★ {} · 1★ {} · 2★ {} · 3★ {} │ medyan eğitim {} sn\n",
            hist[0],
            hist[1],
            hist[2],
            hist[3],
            tr(median(&times), 1)
        );
    }
    Ok(())
}

/// Sınav inişinin saniye saniye dökümü (`uzay --trace`)
fn trace_rocket(lvl: &nnsim_academy::SpaceLevel, setup: &nnsim_academy::SpaceSetup, actor: &nnsim_nn::Mlp, params: &[f32]) -> String {
    use nnsim_academy::uzay::Descent;
    use nnsim_envs::RocketEnv;
    let mut env = RocketEnv::new(lvl.env_config(setup, Descent::Exam), 1);
    env.reset(&[lvl.def.exam_seed]);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; 3];
    let mut scratch = vec![0.0; actor.scratch_len()];
    let mut out = String::new();
    let mut k = 0u32;
    while env.alive()[0] {
        env.observations(&mut obs);
        actor.forward(params, &obs, &mut scratch, &mut act);
        if k % 10 == 0 {
            let s = env.rocket(0);
            out.push_str(&format!(
                "      {:>5} sn │ yük {:>6} m │ vz {:>6} │ yatay {:>5} m/s │ alan {:>5} m │ eğim {:>5}° │ gaz {:>4} │ yakıt %{:>3} │ eylem [{}, {}, {}]\n",
                tr(env.time_s(0) as f64, 1),
                tr(env.altitude(0) as f64, 1),
                tr(s.vel.z as f64, 2),
                tr((s.vel.x * s.vel.x + s.vel.y * s.vel.y).sqrt() as f64, 2),
                tr(env.pad_distance(0) as f64, 1),
                tr(s.tilt().to_degrees() as f64, 1),
                tr(s.engine as f64, 2),
                tr(100.0 * env.fuel_fraction(0) as f64, 0),
                tr(act[0] as f64, 2),
                tr(act[1] as f64, 2),
                tr(act[2] as f64, 2),
            ));
        }
        env.step(&act);
        k += 1;
    }
    out.push_str(&format!("      bitiş: {} ({} sn)\n", env.end_reason(0).id(), tr(env.time_s(0) as f64, 1)));
    out
}

/// Sınav uçuşunun saniye saniye dökümü (`pilot --trace`): pist eksenine göre konum, irtifa, hız,
/// eylemler, tekerlekler
fn trace_plane(lvl: &nnsim_academy::PlaneLevel, setup: &nnsim_academy::PlaneSetup, actor: &nnsim_nn::Mlp, params: &[f32]) -> String {
    use nnsim_academy::Flight;
    let mut env = PlaneEnv::new(lvl.exam_route.clone(), lvl.env_config_for(setup, Flight::Exam), 1);
    env.reset(&[lvl.def.exam_seed]);
    let mut obs = vec![0.0; env.spec().obs_dim];
    let mut act = vec![0.0; 4];
    let mut scratch = vec![0.0; actor.scratch_len()];
    let mut out = String::new();
    let mut k = 0u32;
    while env.alive()[0] {
        env.observations(&mut obs);
        actor.forward(params, &obs, &mut scratch, &mut act);
        if k % 25 == 0 {
            let s = env.plane(0);
            let (along, across) = env.route().runway_coords(s.pos.x, s.pos.y);
            out.push_str(&format!(
                "        {:>5.1} sn │ ileri {:>7.0} yan {:>6.1} irtifa {:>6.1} │ hız {:>5.1} dikey {:>5.1} │ yunuslama {:>5.1}° yatış {:>5.1}° │ eylem {:>5.2} {:>5.2} {:>5.2} {:>5.2} │ teker {}\n",
                env.time_s(0),
                along,
                across,
                s.pos.z - env.config().plane.rest_height,
                s.vel.length(),
                s.vel.z,
                s.rot.pitch().to_degrees(),
                s.rot.roll().to_degrees(),
                act[0],
                act[1],
                act[2],
                act[3],
                env.wheels_on_ground(0)
            ));
        }
        env.step(&act);
        k += 1;
    }
    out.push_str(&format!("        bitiş: {} ({} sn)\n", env.end_reason(0).id(), tr(env.time_s(0) as f64, 1)));
    out
}

/// `pilot`: Uçak Akademisi seviyelerini ölçer. Her tohumda kurulumla eğitir (bütçenin tamamı), en iyi
/// beyni sınava sokar; yıldızları, sınav ölçülerini ve ipucunu yazar. Kurulum komut satırından
/// değiştirilebilir (`--reward`, `--learning`, `--explore az|orta|cok`, `--curriculum 0.5`,
/// `--wind 1`, `--planes`, `--neurons`, `--layers`, `--param K=V,…`, `--rounds`). `--every N` her N
/// turda bir deneme uçuşunun özetini yazar; `--exam-at 250,300` o turlarda da (eğitimi durdurmadan)
/// sınava sokar: "en çok N tur" yıldızı için. Tohumlar paralel eğitilir (`--serial` ile sırayla).
fn cmd_pilot(args: &Args) -> Result<(), String> {
    use nnsim_academy::{list_plane_levels, load_plane_reward, plane_exam, PlaneLevel, PlaneTrainer};
    use rayon::prelude::*;
    let content = content_dir(args);
    let ids: Vec<String> = match args.get_str("level") {
        None | Some("hepsi") => list_plane_levels(&content),
        Some(id) => vec![id.to_string()],
    };
    let which = args.get_str("setup").unwrap_or("solution").to_string();
    let seeds: u64 = args.get("seeds", 3)?;
    let first: u64 = args.get("first-seed", 1)?;
    let every: u32 = args.get("every", 0)?;
    let stop_at: Option<u32> = args.get_opt("stop-at")?;
    let serial = args.get_str("serial").is_some();
    let ent: Option<f32> = args.get_opt("ent")?;
    let gamma: Option<f32> = args.get_opt("gamma")?;
    let rollout: Option<usize> = args.get_opt("rollout")?;
    let no_anneal = args.get_str("no-anneal").is_some();
    let trace = args.get_str("trace").is_some();
    let exam_at = exam_rounds(args)?;
    for id in ids {
        let base = PlaneLevel::load(&content, &id)?;
        let mut def = base.def.clone();
        if let Some(r) = args.get_opt::<u32>("rounds")? {
            def.limits.rounds = r;
        }
        let mut setup = if which == "garage" { def.garage.clone() } else { def.solution.clone() };
        if let Some(w) = args.get_opt::<u32>("wind")? {
            setup.wind_training = w == 1;
        }
        if let Some(r) = args.get_str("reward") {
            setup.reward = r.to_string();
        }
        if let Some(p) = args.get_str("reward-code") {
            setup.reward_code = Some(std::fs::read_to_string(p).map_err(|e| format!("{p}: {e}"))?);
        }
        if let Some(l) = args.get_str("learning") {
            setup.learning = l.to_string();
        }
        if let Some(l) = args.get_str("explore") {
            setup.exploration = l.to_string();
        }
        if let Some(c) = args.get_opt::<f32>("curriculum")? {
            setup.curriculum = c;
        }
        if let Some(v) = args.get_opt::<u32>("variety")? {
            setup.variety = v == 1;
        }
        if let Some(s) = args.get_str("starts") {
            // Meydan turunda başlangıç payları: pist başı, rota, son yaklaşma
            let v: Vec<f32> = s.split(',').map(|x| x.parse()).collect::<Result<_, _>>().map_err(|_| format!("--starts: {s}"))?;
            setup.starts = v.try_into().map_err(|_| "--starts üç pay ister: pist,rota,yaklaşma")?;
        }
        if let Some(n) = args.get_opt::<usize>("planes")? {
            setup.planes = n;
        }
        if let Some(n) = args.get_opt::<usize>("neurons")? {
            setup.brain.neurons = n;
        }
        if let Some(n) = args.get_opt::<usize>("layers")? {
            setup.brain.layers = n;
        }
        if let Some(kv) = args.get_str("param") {
            for part in kv.split(',') {
                if let Some((k, v)) = part.split_once('=') {
                    setup.params.insert(k.to_string(), v.parse().map_err(|_| format!("--param: {part}"))?);
                }
            }
        }
        // Kalibrasyonda sınırlar gevşek: yalnızca kurulumu ölçmek istiyoruz
        def.limits.max_neurons = def.limits.max_neurons.max(setup.neurons());
        def.limits.max_planes = def.limits.max_planes.max(setup.planes);
        def.garage = setup.clone();
        def.solution = setup.clone();
        let lvl = Arc::new(PlaneLevel::from_def(&content, def)?);
        let prog = load_plane_reward(&content, &lvl, &setup)?;
        println!(
            "{} · {} — kurulum {which}: beyin {}×{}, {} uçak, öğrenme {}, keşif {}, müfredat {}, rüzgârla eğitim {}, çeşitli yaklaşma {}, başlangıçlar {:?}, ödül {} {:?}, bütçe {} tur",
            lvl.def.id,
            lvl.def.title,
            setup.brain.layers,
            setup.brain.neurons,
            setup.planes,
            setup.learning,
            setup.exploration,
            tr(setup.curriculum as f64, 2),
            if setup.wind_training { "açık" } else { "kapalı" },
            if setup.variety { "açık" } else { "kapalı" },
            setup.starts,
            setup.reward,
            setup.params,
            lvl.def.limits.rounds
        );
        let run = |seed: u64| -> String {
            let t0 = Instant::now();
            let mut t = PlaneTrainer::with_ppo(lvl.clone(), setup.clone(), prog.clone(), seed, |c| {
                if let Some(e) = ent {
                    c.ent_coef = e;
                }
                if let Some(g) = gamma {
                    c.gamma = g;
                }
                if let Some(r) = rollout {
                    c.num_steps = r;
                    c.total_steps = lvl.def.limits.rounds as u64 * (r * setup.planes) as u64;
                }
                if no_anneal {
                    c.anneal_lr = false;
                }
            });
            let mut log = String::new();
            while !t.finished() && stop_at.is_none_or(|n| t.rounds_done() < n) {
                t.train_round();
                let r = t.rounds.last().unwrap();
                if every > 0 && r.round % every == 0 {
                    let e = &r.eval;
                    log.push_str(&format!(
                        "      t{seed} tur {:>4}: {} {} sn │ kalkış {} │ nokta {} │ en yüksek {} m │ yol {} m │ teker {} │ getiri {} │ σ {}{}\n",
                        r.round,
                        if e.end.is_empty() { "-" } else { e.end.as_str() },
                        tr(e.time_s as f64, 1),
                        e.liftoff_s.map_or("-".to_string(), |x| format!("{} sn {} m", tr(x as f64, 1), tr(e.liftoff_along.unwrap_or(0.0) as f64, 0))),
                        e.waypoints,
                        tr(e.max_alt as f64, 0),
                        tr(e.travel_m as f64, 0),
                        e.touchdown_sink.map_or("-".to_string(), |s| format!(
                            "{} m/s, {} m, eksen {} m",
                            tr(s as f64, 2),
                            tr(e.touchdown_along.unwrap_or(0.0) as f64, 0),
                            tr(e.touchdown_offset.unwrap_or(0.0) as f64, 1)
                        )),
                        tr(r.mean_return as f64, 2),
                        tr(t.exploration_sigma() as f64, 2),
                        experience(&r.legs),
                    ));
                }
                if exam_at.contains(&t.rounds_done()) {
                    let best = t.best.as_ref().map_or(0, |b| b.1);
                    let rep = plane_exam(&lvl, &setup, &t.ppo.actor, t.exam_params(), best, t.rounds_done());
                    let e = &rep.eval;
                    log.push_str(&format!(
                        "      t{seed} {:>4}. turda sınav: {} yıldız │ {} {} sn │ nokta {} │ teker {} │ en iyi tur {best}\n",
                        t.rounds_done(),
                        rep.stars,
                        if e.end.is_empty() { "-" } else { e.end.as_str() },
                        tr(e.time_s as f64, 1),
                        e.waypoints,
                        e.touchdown_sink.map_or("-".to_string(), |s| format!(
                            "{} m/s, {} m, eksen {} m",
                            tr(s as f64, 2),
                            tr(e.touchdown_along.unwrap_or(0.0) as f64, 0),
                            tr(e.touchdown_offset.unwrap_or(0.0) as f64, 1)
                        )),
                    ));
                }
            }
            let train_s = t0.elapsed().as_secs_f64();
            let best_round = t.best.as_ref().map_or(0, |b| b.1);
            let rep = plane_exam(&lvl, &setup, &t.ppo.actor, t.exam_params(), best_round, t.rounds_done());
            if trace {
                log.push_str(&trace_plane(&lvl, &setup, &t.ppo.actor, t.exam_params()));
            }
            let e = &rep.eval;
            let legs = t.rounds.last().map_or(&[][..], |r| &r.legs[..]);
            let legs = if legs.is_empty() {
                String::new()
            } else {
                let landed: Vec<u32> = t.rounds.iter().filter(|r| r.eval.end == "landed").map(|r| r.round).collect();
                let first = landed.first().map_or("-".to_string(), |r| r.to_string());
                format!("{} │ inen deneme {}, ilki tur {first}", experience(legs), landed.len())
            };
            log.push_str(&format!(
                "  tohum {seed}: {} yıldız │ sınav {} {} sn │ kalkış {} │ nokta {} │ en yüksek {} m │ yol {} m │ teker {} │ en iyi tur {} │ eğitim {} sn{legs}{}",
                rep.stars,
                if e.end.is_empty() { "-" } else { e.end.as_str() },
                tr(e.time_s as f64, 1),
                e.liftoff_s.map_or("-".to_string(), |x| format!("{} sn {} m", tr(x as f64, 1), tr(e.liftoff_along.unwrap_or(0.0) as f64, 0))),
                e.waypoints,
                tr(e.max_alt as f64, 0),
                tr(e.travel_m as f64, 0),
                e.touchdown_sink.map_or("-".to_string(), |s| format!(
                    "{} m/s, {} m, eksen {} m{}",
                    tr(s as f64, 2),
                    tr(e.touchdown_along.unwrap_or(0.0) as f64, 0),
                    tr(e.touchdown_offset.unwrap_or(0.0) as f64, 1),
                    e.stop_along.map_or(String::new(), |x| format!(", durdu {} m", tr(x as f64, 0)))
                )),
                best_round,
                tr(train_s, 1),
                rep.hint.as_ref().map_or(String::new(), |h| format!(" │ ipucu ({}): {h}", rep.hint_when))
            ));
            format!("{}\t{}\t{}", rep.stars, train_s, log)
        };
        let seeds_v: Vec<u64> = (0..seeds).map(|s| first + s).collect();
        let outs: Vec<String> = if serial {
            seeds_v.iter().map(|&s| run(s)).collect()
        } else {
            seeds_v.par_iter().map(|&s| run(s)).collect()
        };
        let mut hist = [0u32; 4];
        let mut times = Vec::new();
        for o in outs {
            let mut it = o.splitn(3, '\t');
            let stars: usize = it.next().unwrap().parse().unwrap();
            let ts: f64 = it.next().unwrap().parse().unwrap();
            hist[stars] += 1;
            times.push(ts);
            println!("{}", it.next().unwrap());
        }
        println!(
            "özet: 0★ {} · 1★ {} · 2★ {} · 3★ {} │ medyan eğitim {} sn\n",
            hist[0],
            hist[1],
            hist[2],
            hist[3],
            tr(median(&times), 1)
        );
    }
    Ok(())
}


/// Uçuş Akademisi: seviyeyi kurulumla (garaj ya da çözüm, isteğe bağlı değişikliklerle) her tohumda
/// eğitir ve sınava sokar; yıldızları, sınav ölçülerini ve eğitim süresini yazar. Kalibrasyon için.
fn cmd_flight(args: &Args) -> Result<(), String> {
    use nnsim_academy::ucus::{fly_forest, trailing_score, ForestRun};
    use nnsim_academy::{list_flight_levels, load_flight_reward, FlightLevel, FlightTrainer};
    use rayon::prelude::*;
    let content = content_dir(args);
    let ids: Vec<String> = match args.get_str("level") {
        None | Some("hepsi") => list_flight_levels(&content),
        Some(id) => vec![id.to_string()],
    };
    let which = args.get_str("setup").unwrap_or("solution").to_string();
    let seeds: u64 = args.get("seeds", 3)?;
    let first: u64 = args.get("first-seed", 1)?;
    let stop_at: Option<u32> = args.get_opt("stop-at")?;
    // Orman: kaç yeni ormanda sınanacak (genelleme oranı) ve kaç turda bir ara satır
    let scan: u64 = args.get("exam-scan", 40)?;
    let every: u32 = args.get("every", 0)?;
    for id in ids {
        let base = FlightLevel::load(&content, &id)?;
        let mut def = base.def.clone();
        if let Some(r) = args.get_opt::<u32>("rounds")? {
            def.limits.rounds = r;
        }
        let mut setup = if which == "garage" { def.garage.clone() } else { def.solution.clone() };
        if let Some(n) = args.get_opt::<usize>("rays")? {
            setup.rays = n;
        }
        if let Some(r) = args.get_opt::<f32>("range")? {
            setup.ray_range_m = r;
        }
        if let Some(w) = args.get_opt::<u32>("wind")? {
            setup.wind_training = w == 1;
        }
        if let Some(r) = args.get_str("reward") {
            setup.reward = r.to_string();
        }
        if let Some(p) = args.get_str("reward-code") {
            setup.reward_code = Some(std::fs::read_to_string(p).map_err(|e| format!("{p}: {e}"))?);
        }
        if let Some(l) = args.get_str("learning") {
            setup.learning = l.to_string();
        }
        if let Some(n) = args.get_opt::<usize>("drones")? {
            setup.drones = n;
        }
        if let Some(n) = args.get_opt::<usize>("neurons")? {
            setup.brain.neurons = n;
        }
        if let Some(n) = args.get_opt::<usize>("layers")? {
            setup.brain.layers = n;
        }
        if let Some(kv) = args.get_str("param") {
            for part in kv.split(',') {
                if let Some((k, v)) = part.split_once('=') {
                    setup.params.insert(k.to_string(), v.parse().map_err(|_| format!("--param: {part}"))?);
                }
            }
        }
        if let Some(n) = args.get_opt::<usize>("forests")? {
            setup.forests = n;
        }
        if let Some(f) = def.forest.as_mut() {
            f.trees = args.get("trees", f.trees)?;
            f.nose_gain = args.get("nose", f.nose_gain)?;
            f.init_sigma = args.get("init-sigma", f.init_sigma)?;
            f.max_sigma = args.get("max-sigma", f.max_sigma)?;
            f.ent_coef = args.get_opt("ent")?.or(f.ent_coef);
            f.gamma = args.get_opt("gamma")?.or(f.gamma);
            f.practice_forests = args.get("practice", f.practice_forests)?;
            f.gap_m = args.get("gap", f.gap_m)?;
        }
        // Kalibrasyonda sınırlar gevşek: yalnızca kurulumu ölçmek istiyoruz
        def.limits.max_rays = def.limits.max_rays.max(setup.rays);
        def.limits.sensor_points = def.limits.sensor_points.max(setup.sensor_points());
        def.limits.max_neurons = def.limits.max_neurons.max(setup.neurons());
        def.limits.max_drones = def.limits.max_drones.max(setup.drones);
        def.garage = setup.clone();
        def.solution = setup.clone();
        let lvl = Arc::new(FlightLevel::from_def(&content, def)?);
        let prog = load_flight_reward(&content, &lvl, &setup)?;
        println!(
            "{} · {} — kurulum {which}: ışın {}×{} m, beyin {}×{}, {} drone, öğrenme {}, rüzgârla eğitim {}, ödül {} {:?}, bütçe {} tur",
            lvl.def.id,
            lvl.def.title,
            setup.rays,
            setup.ray_range_m,
            setup.brain.layers,
            setup.brain.neurons,
            setup.drones,
            setup.learning,
            if setup.wind_training { "açık" } else { "kapalı" },
            setup.reward,
            setup.params,
            lvl.def.limits.rounds
        );
        let mut hist = [0u32; 4];
        let mut times = Vec::new();
        for s in 0..seeds {
            let seed = first + s;
            let t0 = Instant::now();
            let mut t = FlightTrainer::new(lvl.clone(), setup.clone(), prog.clone(), seed);
            // Ormanda: (eğitimin ormanlarında, yeni ormanlarda) parkuru bitirme oranı
            let rate = |t: &FlightTrainer, params: &[f32], run: ForestRun| -> (f32, f32, String) {
                let runs: Vec<_> = (0..scan).into_par_iter().map(|k| fly_forest(&lvl, &setup, &t.ppo.actor, params, run, k, false)).collect();
                let done: Vec<f32> = runs.iter().filter(|e| e.end == "finished").map(|e| e.time_s).collect();
                let mut ends: std::collections::BTreeMap<&str, u32> = Default::default();
                for e in runs.iter().filter(|e| e.end != "finished") {
                    *ends.entry(e.end.as_str()).or_default() += 1;
                }
                let why = ends.iter().map(|(k, v)| format!("{k} {v}")).collect::<Vec<_>>().join(", ");
                (done.len() as f32 / scan.max(1) as f32, done.iter().sum::<f32>() / done.len().max(1) as f32, why)
            };
            // Ormanda en iyi beyni seçme kuralları: son 1, 5, 9, 15, 25 turun ortalama deneme puanı
            let mut picks: Vec<(usize, f32, u32, Vec<f32>)> = if args.get_str("pick-scan").is_some() {
                [1, 5, 9, 15, 25].into_iter().map(|w| (w, f32::MIN, 0, Vec::new())).collect()
            } else {
                Vec::new()
            };
            while !t.finished() && stop_at.is_none_or(|n| t.rounds_done() < n) {
                t.train_round();
                for (w, top, round, params) in picks.iter_mut() {
                    let (now, done) = t.rounds.split_last().unwrap();
                    let m = trailing_score(done, now.eval.score, *w);
                    if m > *top {
                        (*top, *round, *params) = (m, now.round, t.ppo.actor_params.clone());
                    }
                }
                if every > 0 && t.rounds_done() % every == 0 && lvl.def.forest.is_some() {
                    let (tr_, _, _) = rate(&t, &t.ppo.actor_params, ForestRun::Train);
                    let (ex, et, why) = rate(&t, &t.ppo.actor_params, ForestRun::Exam);
                    let r = t.rounds.last().unwrap();
                    println!(
                        "      t{seed} tur {:>4}: deneme {}/{} │ eğitim ormanı %{:.0} │ yeni orman %{:.0} ({} sn; {why}) │ getiri {} │ σ {}",
                        r.round,
                        r.eval.forests_passed,
                        r.eval.forests,
                        tr_ * 100.0,
                        ex * 100.0,
                        tr(et as f64, 1),
                        tr(r.mean_return as f64, 1),
                        tr(t.ppo.log_std.iter().map(|x| x.exp()).sum::<f32>() as f64 / 4.0, 2)
                    );
                }
            }
            let train_s = t0.elapsed().as_secs_f64();
            times.push(train_s);
            let best_round = t.best.as_ref().map_or(0, |b| b.1);
            let rep = t.exam();
            let e = &rep.eval;
            hist[rep.stars as usize] += 1;
            if lvl.def.forest.is_some() {
                let (a, _, _) = rate(&t, t.exam_params(), ForestRun::Train);
                let (b, bt, why) = rate(&t, t.exam_params(), ForestRun::Exam);
                let (c, _, _) = rate(&t, &t.ppo.actor_params, ForestRun::Exam);
                println!(
                    "  T{seed}: en iyi beyin: eğitim ormanı %{:.0} │ YENİ ORMAN %{:.0} ({} sn; {why}) │ son beyin: yeni orman %{:.0}",
                    a * 100.0,
                    b * 100.0,
                    tr(bt as f64, 1),
                    c * 100.0
                );
                let fails: Vec<String> = rep.flights.iter().enumerate().filter(|(_, f)| f.end != "finished").map(|(k, _)| (k + 1).to_string()).collect();
                println!(
                    "  E{seed}: SINAV {}/{} orman (kalanlar: {}) │ eğitim ormanı {}/{} │ {} yıldız",
                    e.forests_passed,
                    e.forests,
                    fails.join(" "),
                    e.seen_passed,
                    e.seen,
                    rep.stars
                );
                if !picks.is_empty() {
                    // Kuralın seçtiği beyin: yeni ormanlarda başarı, sınavda geçtiği orman, seçildiği tur
                    let exam = |p: &[f32]| (0..e.forests as u64).into_par_iter().filter(|&k| fly_forest(&lvl, &setup, &t.ppo.actor, p, ForestRun::Exam, k, false).end == "finished").count();
                    let line: Vec<String> = picks.iter().map(|(w, _, r, p)| format!("{w}:%{:.0} {}/{} ({r}. tur)", rate(&t, p, ForestRun::Exam).0 * 100.0, exam(p), e.forests)).collect();
                    println!("  S{seed}: seçme kuralı (son kaç tur): {}", line.join(" │ "));
                }
            }
            println!(
                "  tohum {seed}: {} yıldız │ sınav {} {} sn │ kapı {} tur {}{} │ pil %{:.0} │ asılı {:.1} sn sapma {} │ en iyi tur {} │ eğitim {} sn{}",
                rep.stars,
                if e.end.is_empty() { "-" } else { e.end.as_str() },
                tr(e.time_s as f64, 1),
                e.gates,
                e.laps,
                e.lap_time.map_or(String::new(), |l| format!(" ({} sn)", tr(l as f64, 1))),
                e.battery_left * 100.0,
                e.hover_inside_s,
                e.hover_err.map_or("-".to_string(), |x| tr(x as f64, 2)),
                best_round,
                tr(train_s, 1),
                rep.hint.as_ref().map_or(String::new(), |h| format!(" │ ipucu ({}): {h}", rep.hint_when))
            );
        }
        println!(
            "özet: 0★ {} · 1★ {} · 2★ {} · 3★ {} │ medyan eğitim {} sn\n",
            hist[0],
            hist[1],
            hist[2],
            hist[3],
            tr(median(&times), 1)
        );
    }
    Ok(())
}
