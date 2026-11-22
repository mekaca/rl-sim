//! Sınav: eğitilen arabanın eğitimde görmediği bir dünyada tek başına sürüşü, yıldızlar ve
//! ipuçları.

use crate::level::{Level, Setup, ThirdStar};
use nnsim_core::BatchEnv;
use nnsim_envs::{CarEnv, Track, World};
use nnsim_nn::Mlp;
use serde::Serialize;
use std::sync::Arc;

#[derive(Clone, Debug, Serialize)]
pub struct ExamResult {
    pub name: String,
    pub track: String,
    /// Bir tur tamamlandı mı
    pub lap: bool,
    pub lap_time: Option<f32>,
    /// Tur tamamlanmadıysa denemenin bitiş nedeni (`EndReason::id`)
    pub end: String,
    /// Pistin ne kadarı gidildi (1 = tur)
    pub progress: f32,
    /// Yaya yakınındaki en yüksek hız (m/s)
    pub max_speed_near_pedestrian: f32,
    /// En uzun kesintisiz duruş (s)
    pub longest_stop_s: f32,
    pub time_s: f32,
    /// Yol (görüntü için, her 3 adımda bir)
    pub xs: Vec<f32>,
    pub ys: Vec<f32>,
}

/// Tek bir sınav sürüşü: tur tamamlanınca ya da deneme bitince durur.
pub fn exam_run(
    level: &Level,
    setup: &Setup,
    mlp: &Mlp,
    genome: &[f32],
    name: &str,
    track: &Arc<Track>,
    world: &Option<Arc<World>>,
    seed: u64,
    noise_scale: f32,
) -> ExamResult {
    let cfg = level.env_config(setup, seed, noise_scale);
    let mut env = CarEnv::with_world(track.clone(), world.clone(), cfg, 1);
    let od = env.spec().obs_dim;
    let mut obs = vec![0.0; od];
    let mut act = [0.0f32; 2];
    let mut scratch = vec![0.0; mlp.scratch_len()];
    let speed_idx = env.fields().index("speed_near_pedestrian").unwrap();
    let stop_idx = env.fields().index("stopped_time").unwrap();
    let (mut xs, mut ys) = (Vec::new(), Vec::new());
    let (mut max_v, mut longest) = (0.0f32, 0.0f32);
    let mut k = 0u32;
    while env.alive()[0] && env.lap_time(0).is_none() {
        if k % 3 == 0 {
            let c = env.car_state(0);
            xs.push(c.x);
            ys.push(c.y);
        }
        env.observations(&mut obs);
        mlp.forward(genome, &obs, &mut scratch, &mut act);
        env.step(&act);
        max_v = max_v.max(env.fields().get(speed_idx)[0]);
        longest = longest.max(env.fields().get(stop_idx)[0]);
        k += 1;
    }
    let c = env.car_state(0);
    xs.push(c.x);
    ys.push(c.y);
    let lap = env.lap_time(0);
    ExamResult {
        name: name.to_string(),
        track: track.name.clone(),
        lap: lap.is_some(),
        lap_time: lap,
        end: if lap.is_some() { "lap".into() } else { env.end_reason(0).id().into() },
        progress: env.progress(0) / track.length,
        max_speed_near_pedestrian: max_v,
        longest_stop_s: longest,
        time_s: env.episode_time(0),
        xs,
        ys,
    }
}

#[derive(Clone, Debug, Serialize)]
pub struct ExamReport {
    /// Seviyenin pistinde, eğitimde görülmemiş dünyada
    pub main: ExamResult,
    /// Üçüncü yıldızın sınavları (varsa)
    pub tests: Vec<ExamResult>,
    pub stars: [bool; 3],
    pub generations: u32,
    /// Ne olduğuna göre seviyenin ipuçları (açık çözüm) ve her birinin gözlem ve soru kademesi
    /// (yoksa boş metin; diziler aynı sırada)
    pub hints: Vec<String>,
    pub hints_observe: Vec<String>,
    pub hints_question: Vec<String>,
}

impl ExamReport {
    pub fn star_count(&self) -> u32 {
        self.stars.iter().take_while(|&&s| s).count() as u32
    }
}

/// Bütün sınav: ana sürüş, gerekiyorsa üçüncü yıldızın sınavları, yıldızlar ve ipuçları.
pub fn full_exam(level: &Level, setup: &Setup, mlp: &Mlp, genome: &[f32], generations: u32) -> ExamReport {
    let d = &level.def;
    let main = exam_run(level, setup, mlp, genome, "Sınav", &level.track, &level.world, d.exam_seed, 1.0);
    let s1 = main.lap;
    let s2 = s1 && main.lap_time.is_some_and(|t| t <= d.goals.lap_time_s);
    let mut tests = Vec::new();
    let s3 = s2
        && match &d.goals.third {
            ThirdStar::MaxGenerations { value } => generations <= *value,
            ThirdStar::MaxRays { value } => setup.lidar.rays <= *value,
            ThirdStar::MaxSpeedNearPedestrian { value } => main.max_speed_near_pedestrian <= *value,
            ThirdStar::Tests => {
                for t in &level.tests {
                    tests.push(exam_run(level, setup, mlp, genome, &t.name, &t.track, &t.world, t.seed, t.noise_scale));
                }
                tests.iter().all(|r| r.lap)
            }
        };
    // İpucu: önce ana sürüşün sorunu, sonra yavaşlık, sonra üçüncü yıldız
    let when = if !main.lap {
        main.end.clone()
    } else if !s2 {
        "slow".to_string()
    } else if !s3 {
        "third".to_string()
    } else {
        "done".to_string()
    };
    let matched: Vec<_> = d.hints.iter().filter(|h| h.applies(&when, setup)).collect();
    ExamReport {
        main,
        tests,
        stars: [s1, s2, s3],
        generations,
        hints: matched.iter().map(|h| h.text.clone()).collect(),
        hints_observe: matched.iter().map(|h| h.observe.clone().unwrap_or_default()).collect(),
        hints_question: matched.iter().map(|h| h.question.clone().unwrap_or_default()).collect(),
    }
}

/// Bitiş nedeninin Türkçe adı
pub fn end_label(id: &str) -> &'static str {
    match id {
        "lap" => "tur tamamlandı",
        "wall" => "kenara çarptı",
        "obstacle" => "engele çarptı",
        "pedestrian" => "yayaya çarptı",
        "pedestrian_danger" => "yayanın yakınından hızlı geçti",
        "stuck" => "takıldı (ilerlemedi)",
        "timeout" => "süre doldu",
        "wrong_way" => "ters yöne gitti",
        "program" => "ödül programı bitirdi",
        _ => "bilinmiyor",
    }
}
