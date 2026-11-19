//! NN-SIM öğrenme motorları. İlk kilometre taşı: genetik algoritma ve popülasyon değerlendirme.

pub mod evaluate;
pub mod ga;
pub mod ppo;

pub use evaluate::{evaluate_population, rollout_single, Evaluation, Rollout};
pub use ga::{Ga, GaConfig};
pub use ppo::{Phase, Ppo, PpoConfig, PpoStats};
