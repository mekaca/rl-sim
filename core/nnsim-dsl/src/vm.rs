//! Toplu yorumlayıcı: her komut N ajanın tamamı için bir dizi işlemi olarak çalışır.

use crate::compile::{Agg, Bin, Op, RewardProgram, Un};
use nnsim_core::{FieldTable, RewardFn, TermInfo};
use std::sync::Arc;

/// Derlenmiş bir ödül programını çalıştıran ödül fonksiyonu.
pub struct ProgramReward {
    prog: Arc<RewardProgram>,
    params: Vec<f32>,
    regs: Vec<Vec<f32>>,
    n: usize,
    ends: Vec<bool>,
    term_vals: Vec<f32>,
    /// NaN ya da sonsuz üretip düzeltilen ödül sayısı (tanılama için)
    pub nonfinite: u64,
}

#[inline]
fn truthy(x: f32) -> bool {
    x != 0.0
}

#[inline]
fn b2f(b: bool) -> f32 {
    if b {
        1.0
    } else {
        0.0
    }
}

impl ProgramReward {
    pub fn new(prog: Arc<RewardProgram>) -> Self {
        let params = prog.params.iter().map(|p| p.default).collect();
        ProgramReward {
            prog,
            params,
            regs: Vec::new(),
            n: 0,
            ends: Vec::new(),
            term_vals: Vec::new(),
            nonfinite: 0,
        }
    }

    pub fn program(&self) -> &RewardProgram {
        &self.prog
    }

    pub fn param_values(&self) -> &[f32] {
        &self.params
    }

    /// Kaydırıcıdan gelen değeri uygular (min–max aralığına kırpılır). Parametre yoksa `false`.
    pub fn set_param(&mut self, name: &str, value: f32) -> bool {
        match self.prog.param_index(name) {
            Some(i) => {
                let p = &self.prog.params[i];
                self.params[i] = value.clamp(p.min, p.max);
                true
            }
            None => false,
        }
    }

    /// Tüm parametre değerlerini sırayla uygular (kaydırıcı durumunu başka bir kopyaya taşımak için).
    pub fn set_param_values(&mut self, values: &[f32]) {
        for (i, &v) in values.iter().enumerate().take(self.params.len()) {
            let p = &self.prog.params[i];
            self.params[i] = v.clamp(p.min, p.max);
        }
    }

    fn ensure(&mut self, n: usize) {
        if self.n == n && !self.regs.is_empty() {
            return;
        }
        self.n = n;
        self.regs = vec![vec![0.0; n]; self.prog.num_regs as usize];
        for &(r, v) in &self.prog.consts {
            self.regs[r as usize].fill(v);
        }
        self.ends = vec![false; n];
        self.term_vals = vec![0.0; n * self.prog.terms.len()];
    }
}

impl RewardFn for ProgramReward {
    fn name(&self) -> &str {
        "ödül programı"
    }

    fn compute(&mut self, fields: &FieldTable, out: &mut [f32]) {
        let n = fields.num_agents();
        self.ensure(n);
        let prog = self.prog.clone();
        let nt = prog.terms.len();
        self.ends.fill(false);
        self.term_vals.fill(0.0);

        for op in &prog.ops {
            match *op {
                Op::Field { dst, field, k } => {
                    let w = fields.width(field as usize);
                    let data = fields.get(field as usize);
                    let dv = &mut self.regs[dst as usize];
                    for i in 0..n {
                        dv[i] = data[i * w + k as usize];
                    }
                }
                Op::Param { dst, param } => {
                    let v = self.params[param as usize];
                    self.regs[dst as usize].fill(v);
                }
                Op::Un { dst, op, a } => {
                    let mut dv = std::mem::take(&mut self.regs[dst as usize]);
                    let av = &self.regs[a as usize];
                    for i in 0..n {
                        let x = av[i];
                        dv[i] = match op {
                            Un::Neg => -x,
                            Un::Abs => x.abs(),
                            Un::Sqrt => libm::sqrtf(x),
                            Un::Exp => libm::expf(x),
                            Un::Log => libm::logf(x),
                            Un::Tanh => libm::tanhf(x),
                            Un::Sin => libm::sinf(x),
                            Un::Cos => libm::cosf(x),
                            Un::Sign => {
                                if x > 0.0 {
                                    1.0
                                } else if x < 0.0 {
                                    -1.0
                                } else {
                                    0.0
                                }
                            }
                            Un::Not => b2f(!truthy(x)),
                            Un::Truthy => b2f(truthy(x)),
                        };
                    }
                    self.regs[dst as usize] = dv;
                }
                Op::Bin { dst, op, a, b } => {
                    let mut dv = std::mem::take(&mut self.regs[dst as usize]);
                    let av = &self.regs[a as usize];
                    let bv = &self.regs[b as usize];
                    match op {
                        Bin::Add => (0..n).for_each(|i| dv[i] = av[i] + bv[i]),
                        Bin::Sub => (0..n).for_each(|i| dv[i] = av[i] - bv[i]),
                        Bin::Mul => (0..n).for_each(|i| dv[i] = av[i] * bv[i]),
                        Bin::Div => (0..n).for_each(|i| dv[i] = av[i] / bv[i]),
                        Bin::Mod => (0..n).for_each(|i| {
                            // Python: sonuç bölenin işaretini taşır
                            dv[i] = av[i] - bv[i] * libm::floorf(av[i] / bv[i])
                        }),
                        Bin::Pow => (0..n).for_each(|i| dv[i] = libm::powf(av[i], bv[i])),
                        Bin::Min => (0..n).for_each(|i| dv[i] = av[i].min(bv[i])),
                        Bin::Max => (0..n).for_each(|i| dv[i] = av[i].max(bv[i])),
                        Bin::Lt => (0..n).for_each(|i| dv[i] = b2f(av[i] < bv[i])),
                        Bin::Le => (0..n).for_each(|i| dv[i] = b2f(av[i] <= bv[i])),
                        Bin::Gt => (0..n).for_each(|i| dv[i] = b2f(av[i] > bv[i])),
                        Bin::Ge => (0..n).for_each(|i| dv[i] = b2f(av[i] >= bv[i])),
                        Bin::Eq => (0..n).for_each(|i| dv[i] = b2f(av[i] == bv[i])),
                        Bin::Ne => (0..n).for_each(|i| dv[i] = b2f(av[i] != bv[i])),
                        Bin::And => {
                            (0..n).for_each(|i| dv[i] = b2f(truthy(av[i]) && truthy(bv[i])))
                        }
                        Bin::Or => {
                            (0..n).for_each(|i| dv[i] = b2f(truthy(av[i]) || truthy(bv[i])))
                        }
                    }
                    self.regs[dst as usize] = dv;
                }
                Op::Select { dst, m, a, b } => {
                    let mut dv = std::mem::take(&mut self.regs[dst as usize]);
                    let (mv, av, bv) = (
                        &self.regs[m as usize],
                        &self.regs[a as usize],
                        &self.regs[b as usize],
                    );
                    for i in 0..n {
                        dv[i] = if truthy(mv[i]) { av[i] } else { bv[i] };
                    }
                    self.regs[dst as usize] = dv;
                }
                Op::Clamp { dst, x, lo, hi } => {
                    let mut dv = std::mem::take(&mut self.regs[dst as usize]);
                    let (xv, lv, hv) = (
                        &self.regs[x as usize],
                        &self.regs[lo as usize],
                        &self.regs[hi as usize],
                    );
                    for i in 0..n {
                        dv[i] = xv[i].max(lv[i]).min(hv[i]);
                    }
                    self.regs[dst as usize] = dv;
                }
                Op::Agg { dst, field, agg } => {
                    let w = fields.width(field as usize);
                    let data = fields.get(field as usize);
                    let dv = &mut self.regs[dst as usize];
                    for i in 0..n {
                        let row = &data[i * w..(i + 1) * w];
                        dv[i] = match agg {
                            Agg::Min => row.iter().copied().fold(f32::INFINITY, f32::min),
                            Agg::Max => row.iter().copied().fold(f32::NEG_INFINITY, f32::max),
                            Agg::Sum => row.iter().sum(),
                            Agg::Mean => row.iter().sum::<f32>() / w as f32,
                        };
                    }
                }
                Op::Term {
                    term,
                    value,
                    mask,
                    neg,
                } => {
                    let (vv, mv) = (&self.regs[value as usize], &self.regs[mask as usize]);
                    let t = term as usize;
                    for i in 0..n {
                        if truthy(mv[i]) {
                            let x = if neg { -vv[i] } else { vv[i] };
                            self.term_vals[i * nt + t] += x;
                        }
                    }
                }
                Op::End { mask } => {
                    let mv = &self.regs[mask as usize];
                    for i in 0..n {
                        if truthy(mv[i]) {
                            self.ends[i] = true;
                        }
                    }
                }
            }
        }

        let ret = &self.regs[prog.ret as usize];
        for i in 0..n {
            let v = ret[i];
            out[i] = if v.is_finite() {
                v
            } else {
                self.nonfinite += 1;
                if v.is_nan() {
                    0.0
                } else {
                    v.signum() * 1e6
                }
            };
        }
    }

    fn end_requests(&self) -> Option<&[bool]> {
        Some(&self.ends)
    }

    fn terms(&self) -> &[TermInfo] {
        &self.prog.terms
    }

    fn term_values(&self) -> &[f32] {
        &self.term_vals
    }
}
