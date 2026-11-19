//! Ödül dili.
//!
//! Python'un katı bir alt kümesidir: oyunda yazılan ödül kodu, `nnsim` Python paketiyle gerçek
//! Python'da da aynen çalışır. Kaynak → sözcük çözümleyici → ayrıştırıcı → derleyici (ara temsil)
//! → toplu yorumlayıcı. Yorumlayıcı her komutu N ajanın tamamı için bir dizi işlemi olarak
//! çalıştırır; `if` blokları maskelerle hesaplanır.
//!
//! ```python
//! W_SPEED = param(1.0, min=0.0, max=5.0, label="İleri hız")
//!
//! def reward(s):
//!     r = 0.0
//!     r += W_SPEED * s.forward_velocity / s.max_speed
//!     if s.wall_contact:
//!         r -= 10.0
//!         end_episode()
//!     return r
//! ```
//!
//! - Her `param(...)` bildirimi arayüzde bir kaydırıcıdır.
//! - Her `r += …` / `r -= …` satırı bir **terimdir**; katkısı ayrı ayrı kaydedilir.

mod ast;
mod compile;
mod diag;
mod lexer;
mod parser;
mod vm;

pub use compile::{ParamInfo, RewardProgram};
pub use diag::Diagnostic;
pub use vm::ProgramReward;

/// Yerleşik fonksiyonlar (arayüzdeki otomatik tamamlama ve hata önerileri için)
pub const BUILTINS: &[&str] = &[
    "abs",
    "min",
    "max",
    "clamp",
    "sqrt",
    "exp",
    "log",
    "tanh",
    "sin",
    "cos",
    "sign",
    "sum",
    "mean",
    "len",
    "end_episode",
    "param",
];

#[cfg(test)]
mod tests;
