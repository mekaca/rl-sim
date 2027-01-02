//! Sürüş Akademisi: seviye dosyaları (`content/levels/*.json`), garaj kurulumu (sensörler,
//! beyin, ödül) ve bütçesi, evrimle eğitim (her nesil kendi dünyasında), sınav ve yıldızlar.
//! Ölçüm aracı (`nnsim-bench akademi`) ve Godot kabuğu aynı kodu kullanır.

pub mod exam;
pub mod level;
pub mod robot;
pub mod trainer;
pub mod ucak;
pub mod ucus;
pub mod uzay;

pub use exam::{end_label, exam_run, full_exam, ExamReport, ExamResult};
pub use level::{BrainSetup, Level, LevelDef, LidarSetup, Limits, Prediction, Setup, ThirdStar, LEVEL_FORMAT};
pub use trainer::{BestAgent, EndCounts, GenSummary, LiveGen, Practice, Trainer, PRACTICE_DRIVES};
pub use ucus::{
    compile_flight_reward, flight_reward_fields, flight_exam, fly, forest_env, forest_exam, grade, list_flight_levels, load_flight_reward, FlightEval,
    FlightExamReport, FlightLevel, FlightLevelDef, FlightRound, FlightSetup, FlightTrainer, ForestFlight, ForestRun, FLIGHT_FORMAT,
};

pub use ucak::{
    compile_plane_reward, plane_reward_fields, fly_plane, grade_plane, Flight, list_plane_levels, load_plane_reward, plane_exam, PlaneEval, PlaneExamReport,
    PlaneLevel, PlaneLevelDef, PlaneRound, PlaneSetup, PlaneTrainer, PLANE_FORMAT,
};

pub use uzay::{
    add_also_exam, compile_space_reward, space_reward_fields, fly_rocket, grade_space, list_space_levels, load_space_reward, space_exam, Descent, SpaceEval, SpaceExamReport,
    SpaceLevel, SpaceLevelDef, SpaceRound, SpaceSetup, SpaceTrainer, SPACE_FORMAT,
};

pub use robot::{
    compile_robot_reward, robot_reward_fields, grade_robot, list_robot_levels, load_robot_reward, robot_exam, walk_robot, RobotEval, RobotExamReport,
    RobotLevel, RobotLevelDef, RobotRound, RobotSetup, RobotTrainer, Walk, ROBOT_FORMAT,
};

use nnsim_dsl::RewardProgram;
use std::path::Path;
use std::sync::Arc;

/// Seviyenin ortamına göre bir ödül dosyasını derler.
pub fn load_reward(content: &Path, level: &Level, file: &str) -> Result<Arc<RewardProgram>, String> {
    let path = content.join("rewards").join(file);
    let src = std::fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
    compile_reward(level, &src).map_err(|e| format!("{file}: {e}"))
}

/// Kurulumun ödülü: oyuncunun kodu (`reward_code`) varsa o, yoksa kartın dosyası
pub fn load_setup_reward(content: &Path, level: &Level, setup: &Setup) -> Result<Arc<RewardProgram>, String> {
    match &setup.reward_code {
        Some(code) => compile_reward(level, code).map_err(|e| format!("ödül kodu: {e}")),
        None => load_reward(content, level, &setup.reward),
    }
}

/// Bir ortamın ödüle açık alanları: (ad, genişlik); genişlik 1'den büyükse alan bir dizidir (`s.ad[i]`)
pub fn field_list(t: &nnsim_core::FieldTable) -> Vec<(String, usize)> {
    t.names().iter().enumerate().map(|(i, n)| (n.to_string(), t.width(i))).collect()
}

/// Sürüş seviyesinin ödüle açık alanları
pub fn reward_fields(level: &Level) -> Vec<(String, usize)> {
    let setup = &level.def.garage;
    let probe = nnsim_envs::CarEnv::with_world(level.track.clone(), level.world.clone(), level.env_config(setup, 0, 1.0), 1);
    use nnsim_core::BatchEnv;
    field_list(probe.fields())
}

/// Ödül kaynağını seviyenin alanlarına göre derler.
pub fn compile_reward(level: &Level, src: &str) -> Result<Arc<RewardProgram>, String> {
    let setup = &level.def.garage;
    let probe = nnsim_envs::CarEnv::with_world(
        level.track.clone(),
        level.world.clone(),
        level.env_config(setup, 0, 1.0),
        1,
    );
    use nnsim_core::BatchEnv;
    RewardProgram::compile(src, probe.fields())
        .map(Arc::new)
        .map_err(|e| e.to_string())
}

/// `content/levels` altındaki seviyelerin kimlikleri, numara sırasıyla
pub fn list_levels(content: &Path) -> Vec<String> {
    let mut v: Vec<(u32, String)> = Vec::new();
    if let Ok(rd) = std::fs::read_dir(content.join("levels")) {
        for e in rd.flatten() {
            let p = e.path();
            if p.extension().is_some_and(|x| x == "json") {
                if let Ok(text) = std::fs::read_to_string(&p) {
                    if let Ok(d) = serde_json::from_str::<LevelDef>(&text) {
                        v.push((d.number, d.id));
                    }
                }
            }
        }
    }
    v.sort();
    v.into_iter().map(|x| x.1).collect()
}
