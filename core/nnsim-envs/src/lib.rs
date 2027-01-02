//! NN-SIM ortamları: araba, ters sarkaç, drone, pervaneli uçak, dört bacaklı robot ve iniş roketi.

pub mod behavior;
pub mod car_env;
pub mod cartpole;
pub mod drone_env;
pub mod plane_env;
pub mod quadruped_env;
pub mod rewards;
pub mod rocket_env;
pub mod track;
pub mod world;

pub use behavior::{classify, Behavior, BehaviorStats};
pub use car_env::{CameraConfig, CarEnv, CarEnvConfig, EndReason};
pub use cartpole::CartPoleEnv;
pub use drone_env::{make_forest, Course, DroneEnv, DroneEnvConfig, CourseDef, DroneEnd, ForestConfig, HoverDef, Obstacle, ObstacleDef, Wind};
pub use plane_env::{LandingConfig, LastEnd, PlaneEnd, PlaneEnv, PlaneEnvConfig, Route};
pub use quadruped_env::{QuadrupedConfig, QuadrupedEnv};
pub use rewards::{ProgressReward, SpeedReward};
pub use rocket_env::{FixedStart, Planet, RocketEnd, RocketEnv, RocketEnvConfig, RocketLastEnd, RocketLog, MARS, MOON};
pub use track::{Projection, Track, TrackDef};
pub use world::{ObstacleKind, ReactEvent, World, WorldDef, WorldInstance};
