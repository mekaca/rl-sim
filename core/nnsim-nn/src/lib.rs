//! NN-SIM sinir ağı kütüphanesi: tam bağlantılı ağ (ileri geçiş, toplu ileri geçiş,
//! geri yayılım) ve eniyileyiciler (Adam, gradyan kırpma).

pub mod mlp;
pub mod optim;

pub use mlp::{Activation, Cache, Mlp};
pub use optim::{clip_grad_norm, Adam};
