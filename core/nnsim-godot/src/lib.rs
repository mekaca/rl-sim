//! Godot kabuğu için eklenti: çekirdeği `NnsimSession` sınıfı olarak sunar.
//!
//! İki öğrenme motoru var:
//! - **Evrim (GA):** Her nesilde popülasyonun her bireyi kendi ağıyla bir deneme sürer.
//! - **PPO:** Tüm arabalar aynı politikayı paylaşır; deneyim toplanır, sonra ağ güncellenir.
//!
//! İki kip var:
//! - **İzle:** Deneme kare kare ilerler (`step`), arabalar ekranda sürer.
//! - **Hızlı:** Bir nesil (GA) ya da bir güncelleme (PPO) tek çağrıda yapılır (`fast_generation`).
//!
//! Karmaşık veriler GDScript'e JSON metni olarak, sayı dizileri paketli dizi olarak gider.
//!
//! Drone, dört bacaklı robot ve uçak `arena` modülündeki `NnsimArena` sınıfındadır. Akademilerin
//! sınıfları: `NnsimAcademy` (sürüş), `NnsimHangar` (uçuş), `NnsimAirfield` (uçak), `NnsimRobotLab`
//! (robot), `NnsimSpaceport` (uzay üssü).

mod academy;
mod airfield;
mod arena;
mod hangar;
mod robotlab;
mod spaceport;

use godot::prelude::*;
use nnsim_algos::{evaluate_population, rollout_single, Ga, GaConfig, Ppo, PpoConfig};
use nnsim_core::{BatchEnv, RewardFn};
use nnsim_dsl::{ProgramReward, RewardProgram};
use nnsim_envs::{classify, Behavior, BehaviorStats, CarEnv, CarEnvConfig, Track};
use nnsim_nn::{Activation, Mlp};
use serde_json::json;
use std::path::PathBuf;
use std::sync::Arc;

struct NnsimExtension;

#[gdextension]
unsafe impl ExtensionLibrary for NnsimExtension {}

pub(crate) fn gs(s: &str) -> GString {
    GString::from(s)
}

pub(crate) fn pf32(v: &[f32]) -> PackedFloat32Array {
    let mut a = PackedFloat32Array::new();
    for &x in v {
        a.push(x);
    }
    a
}

pub(crate) fn pi32(v: &[i32]) -> PackedInt32Array {
    let mut a = PackedInt32Array::new();
    for &x in v {
        a.push(x);
    }
    a
}

/// Ödül derlemesinin sonucu kabuk için: {ok, params, terms} ya da {ok: false, line, col, message}
/// (ödül dilinin hata metni "3. satır, 9. sütun: …")
pub(crate) fn reward_compile_json(r: Result<Arc<RewardProgram>, String>) -> String {
    match r {
        Ok(p) => json!({
            "ok": true,
            "params": p.params.iter()
                .map(|q| json!({"name": q.name, "label": q.label, "default": q.default, "min": q.min, "max": q.max}))
                .collect::<Vec<_>>(),
            "terms": p.terms.iter()
                .map(|t| json!({"label": t.label, "line": t.line, "negative": t.negative}))
                .collect::<Vec<_>>(),
        })
        .to_string(),
        Err(e) => {
            let (mut line, mut col, mut msg) = (0u32, 0u32, e.clone());
            if let Some((a, rest)) = e.split_once(". satır, ") {
                if let Some((b, m)) = rest.split_once(". sütun: ") {
                    line = a.trim().parse().unwrap_or(0);
                    col = b.trim().parse().unwrap_or(0);
                    msg = m.to_string();
                }
            }
            json!({"ok": false, "line": line, "col": col, "message": msg}).to_string()
        }
    }
}

/// Ödülün alanları açıklamalarıyla: [{name, width, text}]; açıklamalar `content/rewards/alanlar.json`
/// dosyasında, önce akademinin bölümünde, sonra "ortak" bölümde aranır
pub(crate) fn reward_fields_json(content: &std::path::Path, academy: &str, fields: Vec<(String, usize)>) -> String {
    let docs: serde_json::Value = std::fs::read_to_string(content.join("rewards").join("alanlar.json"))
        .ok()
        .and_then(|t| serde_json::from_str(&t).ok())
        .unwrap_or(serde_json::Value::Null);
    let out: Vec<serde_json::Value> = fields
        .into_iter()
        .map(|(n, w)| {
            let text = docs
                .get(academy)
                .and_then(|d| d.get(&n))
                .or_else(|| docs.get("ortak").and_then(|d| d.get(&n)))
                .and_then(|v| v.as_str())
                .unwrap_or("");
            json!({"name": n, "width": w, "text": text})
        })
        .collect();
    serde_json::Value::Array(out).to_string()
}

fn pv2(xs: &[f32], ys: &[f32]) -> PackedVector2Array {
    let mut a = PackedVector2Array::new();
    for (&x, &y) in xs.iter().zip(ys) {
        a.push(Vector2::new(x, y));
    }
    a
}

pub(crate) fn argmax(v: &[f32]) -> usize {
    let mut best = 0;
    for i in 1..v.len() {
        if v[i] > v[best] {
            best = i;
        }
    }
    best
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Engine {
    Ga,
    Ppo,
}

struct GenRecord {
    gen: u32,
    best_reward: f32,
    laps: f32,
    lap_time: Option<f32>,
    behavior: Behavior,
}

struct Ghost {
    gen: u32,
    xs: Vec<f32>,
    ys: Vec<f32>,
}

/// Evrim (GA) motorunun izle kipindeki canlı denemesi
struct Live {
    env: CarEnv,
    reward: ProgramReward,
    fitness: Vec<f32>,
    terms: Vec<f32>,
    obs: Vec<f32>,
    act: Vec<f32>,
    rew: Vec<f32>,
    scratch: Vec<f32>,
    alive_before: Vec<bool>,
    tx: Vec<Vec<f32>>,
    ty: Vec<Vec<f32>>,
    th: Vec<Vec<f32>>,
    step: u32,
}

/// PPO motorunun durumu
struct PpoLive {
    ppo: Ppo,
    env: CarEnv,
    reward: ProgramReward,
    /// Ajan başına bu denemedeki terim toplamları
    terms: Vec<f32>,
}

#[derive(GodotClass)]
#[class(base = RefCounted)]
pub struct NnsimSession {
    base: Base<RefCounted>,
    content: PathBuf,
    cfg: CarEnvConfig,
    engine: Engine,
    track: Option<Arc<Track>>,
    program: Option<Arc<RewardProgram>>,
    params: Vec<f32>,
    mlp: Option<Mlp>,
    ga: Option<Ga>,
    live: Option<Live>,
    ppo: Option<PpoLive>,
    pop: usize,
    history: Vec<GenRecord>,
    ghosts: Vec<Ghost>,
    last_error: String,
}

#[godot_api]
impl IRefCounted for NnsimSession {
    fn init(base: Base<RefCounted>) -> Self {
        NnsimSession {
            base,
            content: PathBuf::from("."),
            cfg: CarEnvConfig::default(),
            engine: Engine::Ga,
            track: None,
            program: None,
            params: Vec::new(),
            mlp: None,
            ga: None,
            live: None,
            ppo: None,
            pop: 200,
            history: Vec::new(),
            ghosts: Vec::new(),
            last_error: String::new(),
        }
    }
}

impl NnsimSession {
    fn make_reward(&self) -> Option<ProgramReward> {
        let prog = self.program.as_ref()?;
        let mut r = ProgramReward::new(prog.clone());
        r.set_param_values(&self.params);
        Some(r)
    }

    fn new_live(&self) -> Option<Live> {
        let track = self.track.as_ref()?;
        let mlp = self.mlp.as_ref()?;
        let env = CarEnv::new(track.clone(), self.cfg.clone(), self.pop);
        let reward = self.make_reward()?;
        let n = self.pop;
        let nt = reward.terms().len();
        let od = env.spec().obs_dim;
        let ad = env.spec().act_dim;
        let mut live = Live {
            fitness: vec![0.0; n],
            terms: vec![0.0; n * nt],
            obs: vec![0.0; n * od],
            act: vec![0.0; n * ad],
            rew: vec![0.0; n],
            scratch: vec![0.0; mlp.scratch_len()],
            alive_before: vec![false; n],
            tx: vec![Vec::new(); n],
            ty: vec![Vec::new(); n],
            th: vec![Vec::new(); n],
            step: 0,
            env,
            reward,
        };
        for i in 0..n {
            let c = live.env.car_state(i);
            live.tx[i].push(c.x);
            live.ty[i].push(c.y);
            live.th[i].push(c.heading);
        }
        Some(live)
    }

    /// GA'nın canlı denemesini bir adım ilerletir. Deneme bittiyse `true`.
    fn live_step(&mut self) -> bool {
        let (Some(live), Some(ga), Some(mlp)) = (self.live.as_mut(), self.ga.as_ref(), self.mlp.as_ref())
        else {
            return false;
        };
        let n = live.env.num_agents();
        live.alive_before.copy_from_slice(live.env.alive());
        if !live.alive_before.iter().any(|&a| a) || live.step >= live.env.episode_steps() {
            return true;
        }
        let od = live.env.spec().obs_dim;
        let ad = live.env.spec().act_dim;
        let d = mlp.param_count();
        live.env.observations(&mut live.obs);
        let genomes = ga.genomes();
        for i in 0..n {
            if live.alive_before[i] {
                mlp.forward(
                    &genomes[i * d..(i + 1) * d],
                    &live.obs[i * od..(i + 1) * od],
                    &mut live.scratch,
                    &mut live.act[i * ad..(i + 1) * ad],
                );
            }
        }
        live.env.step(&live.act);
        live.reward.compute(live.env.fields(), &mut live.rew);
        if let Some(ends) = live.reward.end_requests() {
            if ends.iter().any(|&e| e) {
                live.env.end_agents(ends);
            }
        }
        let nt = live.reward.terms().len();
        let tv = live.reward.term_values();
        for i in 0..n {
            if live.alive_before[i] {
                live.fitness[i] += live.rew[i];
                for k in 0..nt {
                    live.terms[i * nt + k] += tv[i * nt + k];
                }
                let c = live.env.car_state(i);
                live.tx[i].push(c.x);
                live.ty[i].push(c.y);
                live.th[i].push(c.heading);
            }
        }
        live.step += 1;
        false
    }

    fn record_generation(&mut self, reward: f32, xs: Vec<f32>, ys: Vec<f32>, hs: &[f32], env: &CarEnv, agent: usize) {
        let track = self.track.as_ref().unwrap();
        let stats = BehaviorStats::from_trajectory(
            &xs,
            &ys,
            hs,
            self.cfg.dt,
            env.episode_steps(),
            env.progress(agent),
            track.length,
            env.gate_crossings(agent),
        );
        let lap = env.lap_time(agent);
        let gen = self.history.len() as u32;
        let (mut gx, mut gy) = (xs, ys);
        if let Some(lt) = lap {
            let keep = (lt / self.cfg.dt).round() as usize + 1;
            gx.truncate(keep);
            gy.truncate(keep);
        }
        self.ghosts.push(Ghost { gen, xs: gx, ys: gy });
        self.history.push(GenRecord {
            gen,
            best_reward: reward,
            laps: stats.progress_laps,
            lap_time: lap,
            behavior: classify(&stats),
        });
    }

    fn end_generation(&mut self) {
        let Some(live) = self.live.take() else { return };
        let best = argmax(&live.fitness);
        let hs = live.th[best].clone();
        self.record_generation(
            live.fitness[best],
            live.tx[best].clone(),
            live.ty[best].clone(),
            &hs,
            &live.env,
            best,
        );
        if let Some(ga) = self.ga.as_mut() {
            ga.evolve(&live.fitness);
        }
        self.live = self.new_live();
    }

    /// PPO politikasını ortalama eylemle bir kez sürer ve sonucu bir "nesil" olarak kaydeder.
    fn record_ppo_eval(&mut self) {
        let (Some(track), Some(pl)) = (self.track.clone(), self.ppo.as_ref()) else { return };
        let Some(mut reward) = self.make_reward() else { return };
        let mut env = CarEnv::new(track, self.cfg.clone(), 1);
        let mut obs = vec![0.0; env.spec().obs_dim];
        let mut act = vec![0.0; env.spec().act_dim];
        let mut rew = [0.0f32];
        let (mut xs, mut ys, mut hs) = (Vec::new(), Vec::new(), Vec::new());
        let mut total = 0.0;
        let c = env.car_state(0);
        xs.push(c.x);
        ys.push(c.y);
        hs.push(c.heading);
        while env.alive()[0] {
            env.observations(&mut obs);
            pl.ppo.act_mean(&obs, &mut act);
            env.step(&act);
            reward.compute(env.fields(), &mut rew);
            if let Some(ends) = reward.end_requests() {
                if ends[0] {
                    env.end_agents(ends);
                }
            }
            total += rew[0];
            let c = env.car_state(0);
            xs.push(c.x);
            ys.push(c.y);
            hs.push(c.heading);
        }
        self.record_generation(total, xs, ys, &hs, &env, 0);
    }

    /// PPO'da bir ortam adımı; güncelleme olduysa `true`.
    fn ppo_step(&mut self) -> bool {
        let Some(pl) = self.ppo.as_mut() else { return false };
        let full = pl.ppo.collect_step(&mut pl.env, &mut pl.reward);
        let nt = pl.reward.terms().len();
        let tv = pl.reward.term_values();
        let n = pl.env.num_agents();
        let dones = pl.ppo.last_dones();
        for i in 0..n {
            for k in 0..nt {
                pl.terms[i * nt + k] += tv[i * nt + k];
            }
            if dones[i] > 0.5 {
                pl.terms[i * nt..(i + 1) * nt].fill(0.0);
            }
        }
        if full {
            pl.ppo.compute_advantages();
            pl.ppo.update();
            self.record_ppo_eval();
        }
        full
    }

    fn cars_env(&self) -> Option<&CarEnv> {
        match self.engine {
            Engine::Ga => self.live.as_ref().map(|l| &l.env),
            Engine::Ppo => self.ppo.as_ref().map(|p| &p.env),
        }
    }

    /// Gösterilen beyin: (ağ, parametreler, ajanın gözlemi)
    fn brain_for(&self, agent: usize) -> Option<(Mlp, Vec<f32>, Vec<f32>)> {
        let env = self.cars_env()?;
        let od = env.spec().obs_dim;
        let n = env.num_agents();
        let i = agent.min(n.saturating_sub(1));
        let mut obs = vec![0.0; n * od];
        env.observations(&mut obs);
        let o = obs[i * od..(i + 1) * od].to_vec();
        match self.engine {
            Engine::Ga => {
                let mlp = self.mlp.as_ref()?;
                let ga = self.ga.as_ref()?;
                Some((mlp.clone(), ga.genome(i).to_vec(), o))
            }
            Engine::Ppo => {
                let pl = self.ppo.as_ref()?;
                Some((pl.ppo.actor.clone(), pl.ppo.actor_params.clone(), o))
            }
        }
    }
}

#[godot_api]
impl NnsimSession {
    /// İçerik klasörü (tracks/, rewards/, challenges/); Python referansları ../python altında
    #[func]
    fn set_content_dir(&mut self, path: GString) {
        self.content = PathBuf::from(path.to_string());
    }

    #[func]
    fn last_error(&self) -> GString {
        gs(&self.last_error)
    }

    /// "ga" ya da "ppo"; eğitim sıfırlanır.
    #[func]
    fn set_engine(&mut self, name: GString) {
        self.engine = if name.to_string() == "ppo" { Engine::Ppo } else { Engine::Ga };
        self.live = None;
        self.ppo = None;
        self.ga = None;
    }

    #[func]
    fn engine(&self) -> GString {
        gs(match self.engine {
            Engine::Ga => "ga",
            Engine::Ppo => "ppo",
        })
    }

    #[func]
    fn load_track(&mut self, name: GString) -> bool {
        let path = self.content.join("tracks").join(format!("{name}.json"));
        match Track::load(&path) {
            Ok(t) => {
                self.track = Some(Arc::new(t));
                self.live = None;
                self.ppo = None;
                self.ga = None;
                true
            }
            Err(e) => {
                self.last_error = e;
                false
            }
        }
    }

    #[func]
    fn read_reward_file(&self, file: GString) -> GString {
        let path = self.content.join("rewards").join(file.to_string());
        gs(&std::fs::read_to_string(path).unwrap_or_default())
    }

    /// Görev kuralları: takıldı kuralı, ters yön kuralı, tur başına kapı, deneme süresi
    #[func]
    fn set_rules(&mut self, stuck: bool, wrong_way: bool, gates: i64, episode_s: f64) {
        self.cfg.stuck_enabled = stuck;
        self.cfg.wrong_way_enabled = wrong_way;
        self.cfg.gates_per_lap = gates.max(1) as usize;
        self.cfg.episode_s = episode_s as f32;
    }

    /// Ödül kodunu derler. Dönüş JSON: `{ok, params, terms}` ya da `{ok:false, line, col, message}`.
    #[func]
    fn set_reward_source(&mut self, source: GString) -> GString {
        let Some(track) = self.track.clone() else {
            return gs(&json!({"ok": false, "line": 1, "col": 1, "message": "önce bir pist yükleyin"}).to_string());
        };
        let probe = CarEnv::new(track, self.cfg.clone(), 1);
        match RewardProgram::compile(&source.to_string(), probe.fields()) {
            Ok(p) => {
                self.params = p.params.iter().map(|x| x.default).collect();
                let params: Vec<_> = p
                    .params
                    .iter()
                    .map(|x| json!({"name": x.name, "label": x.label, "value": x.default, "min": x.min, "max": x.max, "line": x.line}))
                    .collect();
                let terms: Vec<_> = p
                    .terms
                    .iter()
                    .map(|t| json!({"label": t.label, "line": t.line}))
                    .collect();
                let nt = p.terms.len();
                self.program = Some(Arc::new(p));
                if self.live.is_some() {
                    self.live = self.new_live();
                }
                if let Some(r) = self.make_reward() {
                    if let Some(pl) = self.ppo.as_mut() {
                        pl.reward = r;
                        pl.terms = vec![0.0; pl.env.num_agents() * nt];
                    }
                }
                gs(&json!({"ok": true, "params": params, "terms": terms}).to_string())
            }
            Err(e) => gs(&json!({"ok": false, "line": e.line, "col": e.col, "message": e.message}).to_string()),
        }
    }

    /// Kaydırıcı değeri (anında etkili)
    #[func]
    fn set_param(&mut self, name: GString, value: f64) {
        let Some(prog) = self.program.as_ref() else { return };
        if let Some(i) = prog.param_index(&name.to_string()) {
            let p = &prog.params[i];
            self.params[i] = (value as f32).clamp(p.min, p.max);
            let values = self.params.clone();
            if let Some(live) = self.live.as_mut() {
                live.reward.set_param_values(&values);
            }
            if let Some(pl) = self.ppo.as_mut() {
                pl.reward.set_param_values(&values);
            }
        }
    }

    /// Eğitimi baştan başlatır. GA'da `pop` popülasyon, PPO'da paralel araba sayısıdır (en çok 64).
    #[func]
    fn reset_training(&mut self, pop: i64, seed: i64) -> bool {
        let Some(track) = self.track.clone() else { return false };
        if self.program.is_none() {
            return false;
        }
        self.history.clear();
        self.ghosts.clear();
        self.live = None;
        self.ppo = None;
        match self.engine {
            Engine::Ga => {
                self.pop = pop.clamp(2, 5000) as usize;
                let probe = CarEnv::new(track, self.cfg.clone(), 1);
                let mlp = Mlp::new(&[probe.spec().obs_dim, 16, 16, probe.spec().act_dim], Activation::Tanh);
                let ga = Ga::new(
                    GaConfig {
                        population: self.pop,
                        elite: (self.pop / 20).max(1),
                        parent_frac: 0.2,
                        mutation_std: 0.1,
                        seed: seed as u64,
                    },
                    mlp.param_count(),
                    |rng, g| mlp.init(rng, g),
                );
                self.mlp = Some(mlp);
                self.ga = Some(ga);
                self.live = self.new_live();
                self.live.is_some()
            }
            Engine::Ppo => {
                self.pop = pop.clamp(2, 64) as usize;
                let mut env = CarEnv::new(track, self.cfg.clone(), self.pop);
                let Some(reward) = self.make_reward() else { return false };
                let nt = reward.terms().len();
                let cfg = PpoConfig {
                    seed: seed as u64,
                    ..PpoConfig::continuous_defaults()
                };
                let mut ppo = Ppo::new(cfg, env.spec(), self.pop);
                ppo.start(&mut env);
                self.ppo = Some(PpoLive {
                    ppo,
                    env,
                    reward,
                    terms: vec![0.0; self.pop * nt],
                });
                true
            }
        }
    }

    #[func]
    fn has_training(&self) -> bool {
        self.live.is_some() || self.ppo.is_some()
    }

    /// İzle kipi: `n` adım ilerletir. Dönüş: biten nesil (GA) ya da güncelleme (PPO) sayısı.
    #[func]
    fn step(&mut self, n: i64) -> i64 {
        let mut done = 0;
        for _ in 0..n.max(0) {
            match self.engine {
                Engine::Ga => {
                    if self.live.is_none() {
                        break;
                    }
                    if self.live_step() {
                        self.end_generation();
                        done += 1;
                    }
                }
                Engine::Ppo => {
                    if self.ppo.is_none() {
                        break;
                    }
                    if self.ppo_step() {
                        done += 1;
                    }
                }
            }
        }
        done
    }

    /// Hızlı kip: GA'da bir neslin tamamı tüm çekirdeklerde değerlendirilir; PPO'da bir güncelleme yapılır.
    #[func]
    fn fast_generation(&mut self) {
        if self.engine == Engine::Ppo {
            while self.ppo.is_some() && !self.ppo_step() {}
            return;
        }
        let (Some(track), Some(prog), Some(mlp)) = (self.track.clone(), self.program.clone(), self.mlp.clone())
        else {
            return;
        };
        let Some(ga) = self.ga.as_ref() else { return };
        let cfg = self.cfg.clone();
        let params = self.params.clone();
        let make_env = |n: usize| CarEnv::new(track.clone(), cfg.clone(), n);
        let make_reward = |_e: &CarEnv| {
            let mut r = ProgramReward::new(prog.clone());
            r.set_param_values(&params);
            r
        };
        let max_steps = (cfg.episode_s / cfg.dt).round() as usize;
        let chunk = (self.pop / (rayon::current_num_threads() * 2)).max(8);
        let eval = evaluate_population(ga.genomes(), &mlp, chunk, max_steps, &make_env, &make_reward, &[]);
        let best = argmax(&eval.fitness);
        let genome = ga.genome(best).to_vec();
        let mut env = make_env(1);
        let mut reward = make_reward(&env);
        let ro = rollout_single(&genome, &mlp, &mut env, &mut reward, max_steps);
        self.record_generation(eval.fitness[best], ro.xs, ro.ys, &ro.headings, &env, 0);
        if let Some(ga) = self.ga.as_mut() {
            ga.evolve(&eval.fitness);
        }
        self.live = self.new_live();
    }

    #[func]
    fn generation(&self) -> i64 {
        self.history.len() as i64
    }

    #[func]
    fn episode_step(&self) -> i64 {
        match self.engine {
            Engine::Ga => self.live.as_ref().map_or(0, |l| l.step as i64),
            Engine::Ppo => self
                .ppo
                .as_ref()
                .map_or(0, |p| (p.ppo.rollout_progress() * p.ppo.cfg.num_steps as f32).round() as i64),
        }
    }

    #[func]
    fn alive_count(&self) -> i64 {
        self.cars_env()
            .map_or(0, |e| e.alive().iter().filter(|&&a| a).count() as i64)
    }

    /// Öne çıkan ajan: GA'da en çok ödül toplayan, PPO'da bu denemede en çok ilerleyen
    #[func]
    fn leader(&self) -> i64 {
        match self.engine {
            Engine::Ga => self.live.as_ref().map_or(0, |l| argmax(&l.fitness) as i64),
            Engine::Ppo => self.ppo.as_ref().map_or(0, |p| {
                let prog: Vec<f32> = (0..p.env.num_agents()).map(|i| p.env.progress(i)).collect();
                argmax(&prog) as i64
            }),
        }
    }

    /// Arabalar: [x, y, yön, hayatta(0/1)] × N
    #[func]
    fn cars(&self) -> PackedFloat32Array {
        let Some(env) = self.cars_env() else { return PackedFloat32Array::new() };
        let n = env.num_agents();
        let mut v = Vec::with_capacity(n * 4);
        for i in 0..n {
            let c = env.car_state(i);
            v.extend_from_slice(&[c.x, c.y, c.heading, if env.alive()[i] { 1.0 } else { 0.0 }]);
        }
        pf32(&v)
    }

    /// Bir ajanın bu denemedeki terim toplamları (Canlı Kod'daki satır içi değerler)
    #[func]
    fn term_values(&self, agent: i64) -> PackedFloat32Array {
        let (terms, nt) = match self.engine {
            Engine::Ga => match self.live.as_ref() {
                Some(l) => (&l.terms, l.reward.terms().len()),
                None => return PackedFloat32Array::new(),
            },
            Engine::Ppo => match self.ppo.as_ref() {
                Some(p) => (&p.terms, p.reward.terms().len()),
                None => return PackedFloat32Array::new(),
            },
        };
        if nt == 0 {
            return PackedFloat32Array::new();
        }
        let n = terms.len() / nt;
        let i = (agent.max(0) as usize).min(n.saturating_sub(1));
        pf32(&terms[i * nt..(i + 1) * nt])
    }

    #[func]
    fn agent_reward(&self, agent: i64) -> f64 {
        let t = self.term_values(agent);
        let mut s = 0.0f64;
        for i in 0..t.len() {
            s += t.get(i).unwrap_or(0.0) as f64;
        }
        s
    }

    /// Durum özeti (JSON)
    #[func]
    fn stats_json(&self) -> GString {
        let last = self.history.last().map(|h| {
            json!({
                "gen": h.gen,
                "best_reward": h.best_reward,
                "laps": h.laps,
                "lap_time": h.lap_time,
                "behavior": h.behavior.label(),
                "exploit": h.behavior.is_exploit(),
            })
        });
        let ppo = self.ppo.as_ref().map(|p| {
            let s = &p.ppo.stats;
            json!({
                "updates": s.updates,
                "global_step": s.global_step,
                "policy_loss": s.policy_loss,
                "value_loss": s.value_loss,
                "entropy": s.entropy,
                "approx_kl": s.approx_kl,
                "clip_frac": s.clip_frac,
                "explained_var": if s.explained_var.is_finite() { s.explained_var } else { 0.0 },
                "learning_rate": s.learning_rate,
                "recent_return": s.recent_return,
                "rollout": p.ppo.rollout_progress(),
                "phase": p.ppo.phase.id(),
                "log_std": p.ppo.log_std,
            })
        });
        let best_laps = self.history.iter().map(|h| h.laps).fold(0.0f32, f32::max);
        let best_lap_time = self
            .history
            .iter()
            .filter_map(|h| h.lap_time)
            .fold(None, |acc: Option<f32>, t| Some(acc.map_or(t, |a| a.min(t))));
        gs(&json!({
            "engine": match self.engine { Engine::Ga => "ga", Engine::Ppo => "ppo" },
            "best_laps": best_laps,
            "best_lap_time": best_lap_time,
            "generation": self.history.len(),
            "step": self.episode_step(),
            "alive": self.alive_count(),
            "pop": self.pop,
            "last": last,
            "ppo": ppo,
        })
        .to_string())
    }

    #[func]
    fn ghost_count(&self) -> i64 {
        self.ghosts.len() as i64
    }

    #[func]
    fn ghost_gen(&self, i: i64) -> i64 {
        self.ghosts.get(i.max(0) as usize).map_or(-1, |g| g.gen as i64)
    }

    #[func]
    fn ghost(&self, i: i64) -> PackedVector2Array {
        match self.ghosts.get(i.max(0) as usize) {
            Some(g) => pv2(&g.xs, &g.ys),
            None => PackedVector2Array::new(),
        }
    }

    #[func]
    fn track_left(&self) -> PackedVector2Array {
        self.track.as_ref().map_or_else(PackedVector2Array::new, |t| {
            let (xs, ys): (Vec<f32>, Vec<f32>) = t.left.iter().map(|p| (p.x, p.y)).unzip();
            pv2(&xs, &ys)
        })
    }

    #[func]
    fn track_right(&self) -> PackedVector2Array {
        self.track.as_ref().map_or_else(PackedVector2Array::new, |t| {
            let (xs, ys): (Vec<f32>, Vec<f32>) = t.right.iter().map(|p| (p.x, p.y)).unzip();
            pv2(&xs, &ys)
        })
    }

    /// Beyin kodu (PyTorch benzeri görünüm)
    #[func]
    fn brain_text(&self) -> GString {
        match self.engine {
            Engine::Ga => self.mlp.as_ref().map_or_else(GString::new, |m| {
                gs(&format!("# Her araba bu ağın kendi ağırlıklarına sahip ({} parametre)\n{}", m.param_count(), m.describe()))
            }),
            Engine::Ppo => self.ppo.as_ref().map_or_else(GString::new, |p| {
                gs(&format!(
                    "# Tüm arabalar aynı politikayı paylaşır\n{}\n\n{}\n\nlog_std = {:?}",
                    p.ppo.actor.describe_named("actor"),
                    p.ppo.critic.describe_named("critic"),
                    p.ppo.log_std.iter().map(|x| (x * 100.0).round() / 100.0).collect::<Vec<_>>()
                ))
            }),
        }
    }

    /// Gösterilen ağın katman genişlikleri
    #[func]
    fn brain_layers(&self) -> PackedInt32Array {
        match self.brain_for(0) {
            Some((mlp, _, _)) => pi32(&mlp.sizes().iter().map(|&s| s as i32).collect::<Vec<_>>()),
            None => PackedInt32Array::new(),
        }
    }

    /// Bir ajanın şu anki gözlemiyle tüm katmanların çıktıları (art arda)
    #[func]
    fn brain_activations(&self, agent: i64) -> PackedFloat32Array {
        match self.brain_for(agent.max(0) as usize) {
            Some((mlp, params, obs)) => {
                let layers = mlp.forward_trace(&params, &obs);
                pf32(&layers.concat())
            }
            None => PackedFloat32Array::new(),
        }
    }

    /// En güçlü `k` bağlantı: [katman, kaynak, hedef, ağırlık] × k
    #[func]
    fn brain_top_weights(&self, agent: i64, k: i64) -> PackedFloat32Array {
        let Some((mlp, params, _)) = self.brain_for(agent.max(0) as usize) else {
            return PackedFloat32Array::new();
        };
        let mut all: Vec<(f32, usize, usize, usize)> = Vec::new();
        let mut off = 0;
        for (l, w) in mlp.sizes().windows(2).enumerate() {
            let (fi, fo) = (w[0], w[1]);
            for j in 0..fo {
                for i in 0..fi {
                    all.push((params[off + j * fi + i], l, i, j));
                }
            }
            off += fi * fo + fo;
        }
        all.sort_by(|a, b| b.0.abs().partial_cmp(&a.0.abs()).unwrap_or(std::cmp::Ordering::Equal));
        let mut v = Vec::new();
        for &(w, l, i, j) in all.iter().take(k.max(0) as usize) {
            v.extend_from_slice(&[l as f32, i as f32, j as f32, w]);
        }
        pf32(&v)
    }

    /// Algoritma panelinde gösterilecek Python referans kodu
    #[func]
    fn algo_source(&self) -> GString {
        let file = match self.engine {
            Engine::Ga => "ga.py",
            Engine::Ppo => "ppo.py",
        };
        let path = self.content.join("..").join("python").join(file);
        gs(&std::fs::read_to_string(path).unwrap_or_default())
    }

    /// Algoritmanın şu anki aşaması (`# @phase` adlarıyla aynı)
    #[func]
    fn algo_phase(&self) -> GString {
        match self.engine {
            Engine::Ga => gs("evaluate_population"),
            Engine::Ppo => self.ppo.as_ref().map_or_else(GString::new, |p| gs(p.ppo.phase.id())),
        }
    }
}
