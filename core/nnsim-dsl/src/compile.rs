//! Derleyici: anlam denetimi ve toplu çalıştırılacak ara temsilin (IR) üretimi.
//!
//! Her ifade yeni bir "yazmaca" (N ajanlık bir sütun) yazılır; hiçbir komut var olan bir
//! yazmacın üzerine yazmaz. Koşullar maskeye dönüşür: maskeli atama `seç(maske, yeni, eski)`
//! olur. `return` ve `end_episode()` da maskelerle çalışır.

use crate::ast::*;
use crate::diag::{suggest, Diagnostic};
use crate::lexer::lex;
use crate::parser::Parser;
use nnsim_core::{FieldTable, TermInfo};
use std::collections::HashMap;

/// Bir kaydırıcıya dönüşen parametre
#[derive(Clone, Debug)]
pub struct ParamInfo {
    pub name: String,
    pub default: f32,
    pub min: f32,
    pub max: f32,
    pub label: String,
    pub line: u32,
}

#[derive(Clone, Copy, Debug)]
pub(crate) enum Un {
    Neg,
    Abs,
    Sqrt,
    Exp,
    Log,
    Tanh,
    Sin,
    Cos,
    Sign,
    Not,
    Truthy,
}

#[derive(Clone, Copy, Debug)]
pub(crate) enum Bin {
    Add,
    Sub,
    Mul,
    Div,
    Mod,
    Pow,
    Min,
    Max,
    Lt,
    Le,
    Gt,
    Ge,
    Eq,
    Ne,
    /// Mantıksal ve (iki taraf da sıfırdan farklıysa 1)
    And,
    /// Mantıksal veya
    Or,
}

#[derive(Clone, Copy, Debug)]
pub(crate) enum Agg {
    Min,
    Max,
    Sum,
    Mean,
}

#[derive(Clone, Debug)]
pub(crate) enum Op {
    Field { dst: u32, field: u32, k: u32 },
    Param { dst: u32, param: u32 },
    Un { dst: u32, op: Un, a: u32 },
    Bin { dst: u32, op: Bin, a: u32, b: u32 },
    Select { dst: u32, m: u32, a: u32, b: u32 },
    Clamp { dst: u32, x: u32, lo: u32, hi: u32 },
    Agg { dst: u32, field: u32, agg: Agg },
    Term { term: u32, value: u32, mask: u32, neg: bool },
    End { mask: u32 },
}

/// Derlenmiş ödül programı
#[derive(Clone, Debug)]
pub struct RewardProgram {
    pub source: String,
    pub params: Vec<ParamInfo>,
    pub terms: Vec<TermInfo>,
    pub(crate) consts: Vec<(u32, f32)>,
    pub(crate) ops: Vec<Op>,
    pub(crate) num_regs: u32,
    pub(crate) ret: u32,
    pub(crate) field_names: Vec<String>,
}

const MAX_OPS: usize = 20_000;
const MAX_LOOP: i64 = 256;

impl RewardProgram {
    /// Kaynağı, ortamın alan tablosuna göre derler.
    pub fn compile(source: &str, schema: &FieldTable) -> Result<RewardProgram, Diagnostic> {
        let toks = lex(source)?;
        let module = Parser::new(toks).parse_module()?;
        let mut c = Compiler::new(schema, source);
        c.top(&module)?;
        let func = module.func.as_ref().ok_or_else(|| {
            Diagnostic::new(1, 1, "'def reward(s):' fonksiyonu bulunamadı")
        })?;
        c.arg = func.arg.clone();
        c.function(func)?;
        Ok(RewardProgram {
            source: source.to_string(),
            params: c.params,
            terms: c.terms,
            consts: c.const_regs,
            ops: c.ops,
            num_regs: c.num_regs,
            ret: c.ret,
            field_names: schema.names().iter().map(|s| s.to_string()).collect(),
        })
    }

    /// Bu program için uygun alan tablosu mu? (aynı alan adları, aynı sırada)
    pub fn matches_schema(&self, schema: &FieldTable) -> bool {
        self.field_names.len() == schema.names().len()
            && self
                .field_names
                .iter()
                .zip(schema.names())
                .all(|(a, b)| a == b)
    }

    pub fn op_count(&self) -> usize {
        self.ops.len()
    }

    pub fn param_index(&self, name: &str) -> Option<usize> {
        self.params.iter().position(|p| p.name == name)
    }
}

struct Compiler<'a> {
    schema: &'a FieldTable,
    lines: Vec<&'a str>,
    params: Vec<ParamInfo>,
    param_regs: HashMap<usize, u32>,
    consts: HashMap<String, f64>,
    arg: String,
    ops: Vec<Op>,
    const_regs: Vec<(u32, f32)>,
    const_cache: HashMap<u32, u32>,
    num_regs: u32,
    vars: HashMap<String, u32>,
    loop_consts: HashMap<String, f64>,
    active: u32,
    returned: u32,
    ret: u32,
    one: u32,
    zero: u32,
    terms: Vec<TermInfo>,
}

fn d(pos: Pos, msg: impl Into<String>) -> Diagnostic {
    Diagnostic::new(pos.line, pos.col, msg)
}

impl<'a> Compiler<'a> {
    fn new(schema: &'a FieldTable, source: &'a str) -> Self {
        let mut c = Compiler {
            schema,
            lines: source.lines().collect(),
            params: Vec::new(),
            param_regs: HashMap::new(),
            consts: HashMap::new(),
            arg: String::new(),
            ops: Vec::new(),
            const_regs: Vec::new(),
            const_cache: HashMap::new(),
            num_regs: 0,
            vars: HashMap::new(),
            loop_consts: HashMap::new(),
            active: 0,
            returned: 0,
            ret: 0,
            one: 0,
            zero: 0,
            terms: Vec::new(),
        };
        c.one = c.konst(1.0);
        c.zero = c.konst(0.0);
        c.active = c.one;
        c.returned = c.zero;
        c.ret = c.zero;
        c
    }

    fn reg(&mut self) -> u32 {
        self.num_regs += 1;
        self.num_regs - 1
    }

    fn konst(&mut self, v: f32) -> u32 {
        if let Some(&r) = self.const_cache.get(&v.to_bits()) {
            return r;
        }
        let r = self.reg();
        self.const_regs.push((r, v));
        self.const_cache.insert(v.to_bits(), r);
        r
    }

    fn emit(&mut self, op: Op, pos: Pos) -> Result<(), Diagnostic> {
        if self.ops.len() >= MAX_OPS {
            return Err(d(pos, "ödül programı çok büyük (döngüleri kısaltın)"));
        }
        self.ops.push(op);
        Ok(())
    }

    fn un(&mut self, op: Un, a: u32, pos: Pos) -> Result<u32, Diagnostic> {
        let dst = self.reg();
        self.emit(Op::Un { dst, op, a }, pos)?;
        Ok(dst)
    }

    fn bin(&mut self, op: Bin, a: u32, b: u32, pos: Pos) -> Result<u32, Diagnostic> {
        let dst = self.reg();
        self.emit(Op::Bin { dst, op, a, b }, pos)?;
        Ok(dst)
    }

    fn select(&mut self, m: u32, a: u32, b: u32, pos: Pos) -> Result<u32, Diagnostic> {
        if m == self.one {
            return Ok(a);
        }
        let dst = self.reg();
        self.emit(Op::Select { dst, m, a, b }, pos)?;
        Ok(dst)
    }

    fn and_mask(&mut self, a: u32, b: u32, pos: Pos) -> Result<u32, Diagnostic> {
        if a == self.one {
            return Ok(b);
        }
        if b == self.one {
            return Ok(a);
        }
        self.bin(Bin::And, a, b, pos)
    }

    // ---- en üst düzey: parametreler ve sabitler ----

    fn top(&mut self, m: &Module) -> Result<(), Diagnostic> {
        for t in &m.top {
            if self.consts.contains_key(&t.name) || self.params.iter().any(|p| p.name == t.name) {
                return Err(d(t.pos, format!("'{}' iki kez tanımlanmış", t.name)));
            }
            if crate::BUILTINS.contains(&t.name.as_str()) {
                return Err(d(t.pos, format!("'{}' yerleşik bir fonksiyonun adı", t.name)));
            }
            match &t.value {
                Expr::Call {
                    name,
                    args,
                    kwargs,
                    pos,
                } if name == "param" => {
                    let p = self.param_decl(&t.name, args, kwargs, *pos)?;
                    self.params.push(p);
                }
                e => {
                    let v = self.const_eval(e).ok_or_else(|| {
                        d(
                            t.pos,
                            "dosyanın en üstünde yalnızca sayı sabitleri ve param(...) tanımlanabilir",
                        )
                    })?;
                    self.consts.insert(t.name.clone(), v);
                }
            }
        }
        Ok(())
    }

    fn param_decl(
        &mut self,
        name: &str,
        args: &[Expr],
        kwargs: &[(String, Expr)],
        pos: Pos,
    ) -> Result<ParamInfo, Diagnostic> {
        if args.len() != 1 {
            return Err(d(pos, "param(...) bir başlangıç değeri almalı: param(1.0, min=0, max=5)"));
        }
        let default = self
            .const_eval(&args[0])
            .ok_or_else(|| d(args[0].pos(), "param başlangıç değeri bir sayı olmalı"))?
            as f32;
        let mut min = if default < 0.0 { 2.0 * default } else { 0.0 };
        let mut max = if default > 0.0 { 2.0 * default } else { 1.0 };
        let mut label = name.to_string();
        for (k, v) in kwargs {
            match k.as_str() {
                "min" | "max" => {
                    let x = self
                        .const_eval(v)
                        .ok_or_else(|| d(v.pos(), format!("{k} bir sayı olmalı")))?
                        as f32;
                    if k == "min" {
                        min = x;
                    } else {
                        max = x;
                    }
                }
                "label" => match v {
                    Expr::Str(s, _) => label = s.clone(),
                    _ => return Err(d(v.pos(), "label bir metin olmalı: label=\"Hız\"")),
                },
                other => {
                    return Err(d(
                        v.pos(),
                        format!("param için bilinmeyen ayar '{other}' (min, max, label kullanılabilir)"),
                    ))
                }
            }
        }
        if min > max {
            return Err(d(pos, "min, max'tan büyük olamaz"));
        }
        if default < min || default > max {
            return Err(d(pos, "başlangıç değeri min ile max arasında olmalı"));
        }
        Ok(ParamInfo {
            name: name.to_string(),
            default,
            min,
            max,
            label,
            line: pos.line,
        })
    }

    /// Derleme anında bilinen sayısal değer (sabitler, döngü değişkenleri, aritmetik)
    fn const_eval(&self, e: &Expr) -> Option<f64> {
        match e {
            Expr::Num(v, _) => Some(*v),
            Expr::Bool(b, _) => Some(if *b { 1.0 } else { 0.0 }),
            Expr::Name(n, _) => self
                .loop_consts
                .get(n)
                .or_else(|| {
                    if self.vars.contains_key(n) {
                        None
                    } else {
                        self.consts.get(n)
                    }
                })
                .copied(),
            Expr::Unary { neg, e, .. } => self.const_eval(e).map(|v| if *neg { -v } else { v }),
            Expr::Bin { op, l, r, .. } => {
                let (a, b) = (self.const_eval(l)?, self.const_eval(r)?);
                Some(match *op {
                    "+" => a + b,
                    "-" => a - b,
                    "*" => a * b,
                    "/" => {
                        if b == 0.0 {
                            return None;
                        }
                        a / b
                    }
                    "%" => {
                        if b == 0.0 {
                            return None;
                        }
                        a - b * (a / b).floor()
                    }
                    "**" => a.powf(b),
                    _ => return None,
                })
            }
            Expr::Call { name, args, .. } if name == "len" && args.len() == 1 => match &args[0] {
                Expr::Attr {
                    base,
                    attr,
                    index: None,
                    ..
                } if *base == self.arg => {
                    let idx = self.schema.index(attr)?;
                    Some(self.schema.width(idx) as f64)
                }
                _ => None,
            },
            _ => None,
        }
    }

    // ---- fonksiyon gövdesi ----

    fn function(&mut self, f: &FuncDef) -> Result<(), Diagnostic> {
        if self.consts.contains_key(&f.arg) || self.params.iter().any(|p| p.name == f.arg) {
            return Err(Diagnostic::new(1, 1, format!("'{}' hem sabit hem parametre adı olamaz", f.arg)));
        }
        match f.body.last() {
            Some(Stmt::Return { .. }) => {}
            Some(_) | None => {
                return Err(Diagnostic::new(
                    self.lines.len() as u32,
                    1,
                    "reward fonksiyonu her durumda bir değer döndürmeli: sonuna 'return r' gibi bir satır ekleyin",
                ))
            }
        }
        self.block(&f.body)
    }

    fn block(&mut self, body: &[Stmt]) -> Result<(), Diagnostic> {
        let base = self.active;
        let mut seen_returned = self.returned;
        for s in body {
            self.stmt(s)?;
            if self.returned != seen_returned {
                seen_returned = self.returned;
                let pos = Pos { line: 0, col: 0 };
                let not_ret = self.un(Un::Not, self.returned, pos)?;
                self.active = self.and_mask(base, not_ret, pos)?;
            }
        }
        Ok(())
    }

    fn check_assignable(&self, name: &str, pos: Pos) -> Result<(), Diagnostic> {
        if name == self.arg {
            return Err(d(pos, format!("'{name}' durumun kendisi; üzerine yazılamaz")));
        }
        if self.params.iter().any(|p| p.name == name) {
            return Err(d(
                pos,
                format!("'{name}' bir parametre; fonksiyon içinde değiştirilemez (kaydırıcıdan değiştirin)"),
            ));
        }
        if self.consts.contains_key(name) {
            return Err(d(pos, format!("'{name}' bir sabit; fonksiyon içinde değiştirilemez")));
        }
        if self.loop_consts.contains_key(name) {
            return Err(d(pos, format!("'{name}' döngü değişkeni; değiştirilemez")));
        }
        if crate::BUILTINS.contains(&name) {
            return Err(d(pos, format!("'{name}' yerleşik bir fonksiyonun adı")));
        }
        Ok(())
    }

    fn assign(&mut self, name: &str, v: u32, pos: Pos) -> Result<(), Diagnostic> {
        let old = self.vars.get(name).copied().unwrap_or(self.zero);
        let new = self.select(self.active, v, old, pos)?;
        self.vars.insert(name.to_string(), new);
        Ok(())
    }

    fn term_label(&self, line: u32, op: &str) -> String {
        let text = self.lines.get(line as usize - 1).copied().unwrap_or("");
        let code = text.split('#').next().unwrap_or("");
        match code.split_once(op) {
            Some((_, rhs)) => rhs.trim().to_string(),
            None => code.trim().to_string(),
        }
    }

    fn stmt(&mut self, s: &Stmt) -> Result<(), Diagnostic> {
        match s {
            Stmt::Pass => Ok(()),
            Stmt::Assign { name, value, pos } => {
                self.check_assignable(name, *pos)?;
                let v = self.expr(value)?;
                self.assign(name, v, *pos)
            }
            Stmt::AugAssign {
                name,
                op,
                value,
                pos,
            } => {
                self.check_assignable(name, *pos)?;
                let old = *self.vars.get(name).ok_or_else(|| {
                    d(
                        *pos,
                        format!("'{name}' önce tanımlanmalı (örneğin '{name} = 0.0')"),
                    )
                })?;
                let e = self.expr(value)?;
                let new = match *op {
                    "+=" | "-=" => {
                        let term = self.terms.len() as u32;
                        let label = self.term_label(pos.line, op);
                        self.terms.push(TermInfo {
                            label,
                            line: pos.line,
                            negative: *op == "-=",
                        });
                        self.emit(
                            Op::Term {
                                term,
                                value: e,
                                mask: self.active,
                                neg: *op == "-=",
                            },
                            *pos,
                        )?;
                        let b = if *op == "+=" { Bin::Add } else { Bin::Sub };
                        self.bin(b, old, e, *pos)?
                    }
                    "*=" => self.bin(Bin::Mul, old, e, *pos)?,
                    _ => self.bin(Bin::Div, old, e, *pos)?,
                };
                self.assign(name, new, *pos)
            }
            Stmt::If { branches, orelse } => {
                let base = self.active;
                let mut remaining = base;
                for (cond, body) in branches {
                    let pos = cond.pos();
                    let c = self.expr(cond)?;
                    let c = self.un(Un::Truthy, c, pos)?;
                    let m = self.and_mask(remaining, c, pos)?;
                    self.active = m;
                    self.block(body)?;
                    let not_c = self.un(Un::Not, c, pos)?;
                    remaining = self.and_mask(remaining, not_c, pos)?;
                }
                if !orelse.is_empty() {
                    self.active = remaining;
                    self.block(orelse)?;
                }
                self.active = base;
                Ok(())
            }
            Stmt::For {
                var,
                args,
                body,
                pos,
            } => {
                let vals: Vec<f64> = args
                    .iter()
                    .map(|a| {
                        self.const_eval(a)
                            .ok_or_else(|| d(a.pos(), "range(...) sınırları sabit olmalı"))
                    })
                    .collect::<Result<_, _>>()?;
                let (start, end) = match vals.as_slice() {
                    [n] => (0i64, *n as i64),
                    [a, b] => (*a as i64, *b as i64),
                    _ => return Err(d(*pos, "range(n) ya da range(a, b) kullanın")),
                };
                if end - start > MAX_LOOP {
                    return Err(d(*pos, format!("döngü en fazla {MAX_LOOP} kez dönebilir")));
                }
                if self.vars.contains_key(var) || self.consts.contains_key(var) {
                    return Err(d(*pos, format!("'{var}' adı zaten kullanılıyor")));
                }
                for v in start..end {
                    self.loop_consts.insert(var.clone(), v as f64);
                    self.block(body)?;
                }
                self.loop_consts.remove(var);
                Ok(())
            }
            Stmt::Return { value, pos } => {
                let v = self.expr(value)?;
                self.ret = self.select(self.active, v, self.ret, *pos)?;
                self.returned = if self.active == self.one {
                    self.one
                } else {
                    self.bin(Bin::Or, self.returned, self.active, *pos)?
                };
                Ok(())
            }
            Stmt::ExprStmt { e, pos } => match e {
                Expr::Call { name, args, .. } if name == "end_episode" => {
                    if !args.is_empty() {
                        return Err(d(*pos, "end_episode() argüman almaz"));
                    }
                    self.emit(Op::End { mask: self.active }, *pos)
                }
                _ => Err(d(
                    *pos,
                    "bu satırın bir etkisi yok (bir atama, if, return ya da end_episode() bekleniyordu)",
                )),
            },
        }
    }

    // ---- ifadeler ----

    fn field_index(&self, attr: &str, pos: Pos) -> Result<usize, Diagnostic> {
        self.schema.index(attr).ok_or_else(|| {
            let mut msg = format!("'{}.{attr}' diye bir alan yok", self.arg);
            if let Some(s) = suggest(attr, self.schema.names().iter().copied()) {
                msg.push_str(&format!(". Bunu mu demek istediniz: {}.{s}?", self.arg));
            } else {
                msg.push_str(&format!(
                    ". Kullanılabilir alanlar: {}",
                    self.schema.names().join(", ")
                ));
            }
            d(pos, msg)
        })
    }

    fn expr(&mut self, e: &Expr) -> Result<u32, Diagnostic> {
        if let Some(v) = self.const_eval(e) {
            return Ok(self.konst(v as f32));
        }
        match e {
            Expr::Num(..) | Expr::Bool(..) => unreachable!("sabitler yukarıda katlandı"),
            Expr::Str(_, pos) => Err(d(*pos, "metinler yalnızca param(label=...) içinde kullanılabilir")),
            Expr::Name(n, pos) => {
                if let Some(&r) = self.vars.get(n) {
                    return Ok(r);
                }
                if let Some(pi) = self.params.iter().position(|p| p.name == *n) {
                    if let Some(&r) = self.param_regs.get(&pi) {
                        return Ok(r);
                    }
                    let dst = self.reg();
                    self.emit(
                        Op::Param {
                            dst,
                            param: pi as u32,
                        },
                        *pos,
                    )?;
                    self.param_regs.insert(pi, dst);
                    return Ok(dst);
                }
                if *n == self.arg {
                    return Err(d(*pos, format!("'{n}' tek başına kullanılamaz; {n}.alan biçiminde yazın")));
                }
                if crate::BUILTINS.contains(&n.as_str()) {
                    return Err(d(*pos, format!("'{n}' bir fonksiyon; çağırmak için {n}(...) yazın")));
                }
                let mut names: Vec<&str> = self.vars.keys().map(|s| s.as_str()).collect();
                names.extend(self.params.iter().map(|p| p.name.as_str()));
                names.extend(self.consts.keys().map(|s| s.as_str()));
                let mut msg = format!("'{n}' tanımlı değil");
                if let Some(s) = suggest(n, names) {
                    msg.push_str(&format!(". Bunu mu demek istediniz: {s}?"));
                }
                Err(d(*pos, msg))
            }
            Expr::Attr {
                base,
                attr,
                index,
                pos,
            } => {
                if *base != self.arg {
                    return Err(d(
                        *pos,
                        format!("'{base}' tanımlı değil; durum alanlarına {}.alan diye erişilir", self.arg),
                    ));
                }
                let fi = self.field_index(attr, *pos)?;
                let w = self.schema.width(fi);
                let k = match index {
                    Some(ix) => {
                        let v = self.const_eval(ix).ok_or_else(|| {
                            d(ix.pos(), "dizin sabit olmalı (bir sayı ya da döngü değişkeni)")
                        })?;
                        let k = if v < 0.0 { v + w as f64 } else { v };
                        if k.fract() != 0.0 || k < 0.0 || k >= w as f64 {
                            return Err(d(
                                ix.pos(),
                                format!("'{}.{attr}' {w} elemanlı; dizin 0 ile {} arasında olmalı", self.arg, w - 1),
                            ));
                        }
                        k as u32
                    }
                    None => {
                        if w != 1 {
                            return Err(d(
                                *pos,
                                format!(
                                    "'{0}.{attr}' {w} elemanlı bir dizi; {0}.{attr}[0] gibi bir eleman seçin ya da min({0}.{attr}) gibi bir toplama kullanın",
                                    self.arg
                                ),
                            ));
                        }
                        0
                    }
                };
                let dst = self.reg();
                self.emit(
                    Op::Field {
                        dst,
                        field: fi as u32,
                        k,
                    },
                    *pos,
                )?;
                Ok(dst)
            }
            Expr::Unary { neg, e, pos } => {
                let a = self.expr(e)?;
                if *neg {
                    self.un(Un::Neg, a, *pos)
                } else {
                    Ok(a)
                }
            }
            Expr::Not(e, pos) => {
                let a = self.expr(e)?;
                self.un(Un::Not, a, *pos)
            }
            Expr::Bin { op, l, r, pos } => {
                let a = self.expr(l)?;
                let b = self.expr(r)?;
                let bop = match *op {
                    "+" => Bin::Add,
                    "-" => Bin::Sub,
                    "*" => Bin::Mul,
                    "/" => Bin::Div,
                    "%" => Bin::Mod,
                    _ => Bin::Pow,
                };
                self.bin(bop, a, b, *pos)
            }
            Expr::Cmp { first, rest, pos } => {
                let mut left = self.expr(first)?;
                let mut acc: Option<u32> = None;
                for (op, rhs) in rest {
                    let right = self.expr(rhs)?;
                    let bop = match *op {
                        "<" => Bin::Lt,
                        "<=" => Bin::Le,
                        ">" => Bin::Gt,
                        ">=" => Bin::Ge,
                        "==" => Bin::Eq,
                        _ => Bin::Ne,
                    };
                    let c = self.bin(bop, left, right, *pos)?;
                    acc = Some(match acc {
                        None => c,
                        Some(prev) => self.bin(Bin::And, prev, c, *pos)?,
                    });
                    left = right;
                }
                Ok(acc.unwrap())
            }
            Expr::BoolOp { and, l, r, pos } => {
                // Python: `a and b` → a doğruysa b, değilse a; `a or b` → a doğruysa a, değilse b
                let a = self.expr(l)?;
                let b = self.expr(r)?;
                let ta = self.un(Un::Truthy, a, *pos)?;
                let dst = self.reg();
                let (x, y) = if *and { (b, a) } else { (a, b) };
                self.emit(Op::Select { dst, m: ta, a: x, b: y }, *pos)?;
                Ok(dst)
            }
            Expr::Call {
                name,
                args,
                kwargs,
                pos,
            } => self.call(name, args, kwargs, *pos),
        }
    }

    fn call(
        &mut self,
        name: &str,
        args: &[Expr],
        kwargs: &[(String, Expr)],
        pos: Pos,
    ) -> Result<u32, Diagnostic> {
        if !kwargs.is_empty() {
            return Err(d(pos, format!("{name}(...) isimli argüman almaz")));
        }
        let arity = |n: usize| -> Result<(), Diagnostic> {
            if args.len() == n {
                Ok(())
            } else {
                Err(d(pos, format!("{name}(...) {n} argüman alır, {} verilmiş", args.len())))
            }
        };
        let unary = match name {
            "abs" => Some(Un::Abs),
            "sqrt" => Some(Un::Sqrt),
            "exp" => Some(Un::Exp),
            "log" => Some(Un::Log),
            "tanh" => Some(Un::Tanh),
            "sin" => Some(Un::Sin),
            "cos" => Some(Un::Cos),
            "sign" => Some(Un::Sign),
            _ => None,
        };
        if let Some(u) = unary {
            arity(1)?;
            let a = self.expr(&args[0])?;
            return self.un(u, a, pos);
        }
        // Dizi alanı üzerinde toplama: min(s.rays), sum(s.rays)…
        let array_field = |c: &Self| -> Option<usize> {
            match args {
                [Expr::Attr {
                    base,
                    attr,
                    index: None,
                    ..
                }] if *base == c.arg => c.schema.index(attr),
                _ => None,
            }
        };
        match name {
            "min" | "max" | "sum" | "mean" if args.len() == 1 => {
                let fi = array_field(self).ok_or_else(|| {
                    d(pos, format!("{name}(...) tek argümanla yalnızca bir dizi alanı alır: {name}({}.rays)", self.arg))
                })?;
                let agg = match name {
                    "min" => Agg::Min,
                    "max" => Agg::Max,
                    "sum" => Agg::Sum,
                    _ => Agg::Mean,
                };
                let dst = self.reg();
                self.emit(
                    Op::Agg {
                        dst,
                        field: fi as u32,
                        agg,
                    },
                    pos,
                )?;
                Ok(dst)
            }
            "min" | "max" => {
                if args.len() < 2 {
                    return Err(d(pos, format!("{name}(...) en az iki değer alır")));
                }
                let b = if name == "min" { Bin::Min } else { Bin::Max };
                let mut acc = self.expr(&args[0])?;
                for a in &args[1..] {
                    let r = self.expr(a)?;
                    acc = self.bin(b, acc, r, pos)?;
                }
                Ok(acc)
            }
            "clamp" => {
                arity(3)?;
                let x = self.expr(&args[0])?;
                let lo = self.expr(&args[1])?;
                let hi = self.expr(&args[2])?;
                let dst = self.reg();
                self.emit(Op::Clamp { dst, x, lo, hi }, pos)?;
                Ok(dst)
            }
            "len" => Err(d(pos, format!("len(...) yalnızca bir dizi alanı alır: len({}.rays)", self.arg))),
            "sum" | "mean" => Err(d(pos, format!("{name}(...) tek bir dizi alanı alır"))),
            "param" => Err(d(
                pos,
                "param(...) yalnızca dosyanın en üstünde, 'def reward' satırından önce kullanılabilir",
            )),
            "end_episode" => Err(d(pos, "end_episode() bir ifadenin parçası olamaz; tek başına bir satır olmalı")),
            other => {
                let mut msg = format!("'{other}' diye bir fonksiyon yok");
                if let Some(s) = suggest(other, crate::BUILTINS.iter().copied()) {
                    msg.push_str(&format!(". Bunu mu demek istediniz: {s}?"));
                }
                Err(d(pos, msg))
            }
        }
    }
}
