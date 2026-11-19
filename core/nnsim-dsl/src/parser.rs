//! Özyinelemeli iniş ayrıştırıcısı. Desteklenmeyen Python yapıları için açıklayıcı hatalar verir.

use crate::ast::*;
use crate::diag::Diagnostic;
use crate::lexer::{Tok, Token};

pub struct Parser {
    toks: Vec<Token>,
    i: usize,
}

fn unsupported(kw: &str) -> String {
    match kw {
        "while" => "'while' döngüsü desteklenmiyor; sabit sınırlı 'for i in range(n):' kullanın".into(),
        "import" | "from" => "'import' kullanılamaz; ödül kodu dış kütüphanelere erişemez".into(),
        "class" => "sınıf tanımı desteklenmiyor".into(),
        "lambda" => "'lambda' desteklenmiyor".into(),
        "None" => "'None' desteklenmiyor; sayı ya da True/False kullanın".into(),
        "break" | "continue" => format!("'{kw}' desteklenmiyor; döngü her zaman sonuna kadar çalışır"),
        _ => format!("'{kw}' bu dilde desteklenmiyor"),
    }
}

impl Parser {
    pub fn new(toks: Vec<Token>) -> Self {
        Parser { toks, i: 0 }
    }

    fn peek(&self) -> &Tok {
        &self.toks[self.i].tok
    }

    fn peek_at(&self, k: usize) -> &Tok {
        &self.toks[(self.i + k).min(self.toks.len() - 1)].tok
    }

    fn pos(&self) -> Pos {
        let t = &self.toks[self.i];
        Pos {
            line: t.line,
            col: t.col,
        }
    }

    fn advance(&mut self) -> Token {
        let t = self.toks[self.i].clone();
        if self.i < self.toks.len() - 1 {
            self.i += 1;
        }
        t
    }

    fn is_op(&self, op: &str) -> bool {
        matches!(self.peek(), Tok::Op(o) if *o == op)
    }

    fn is_kw(&self, kw: &str) -> bool {
        matches!(self.peek(), Tok::Kw(k) if *k == kw)
    }

    fn err(&self, msg: impl Into<String>) -> Diagnostic {
        let p = self.pos();
        Diagnostic::new(p.line, p.col, msg)
    }

    fn describe(&self) -> String {
        match self.peek() {
            Tok::Name(n) => format!("'{n}'"),
            Tok::Num(v) => format!("{v}"),
            Tok::Str(_) => "bir metin".into(),
            Tok::Newline => "satır sonu".into(),
            Tok::Indent => "girinti".into(),
            Tok::Dedent => "girinti sonu".into(),
            Tok::Eof => "dosya sonu".into(),
            Tok::Op(o) => format!("'{o}'"),
            Tok::Kw(k) => format!("'{k}'"),
        }
    }

    fn expect_op(&mut self, op: &str) -> Result<(), Diagnostic> {
        if self.is_op(op) {
            self.advance();
            Ok(())
        } else {
            Err(self.err(format!("'{op}' bekleniyordu, {} bulundu", self.describe())))
        }
    }

    fn expect_name(&mut self) -> Result<String, Diagnostic> {
        match self.peek().clone() {
            Tok::Name(n) => {
                self.advance();
                Ok(n)
            }
            _ => Err(self.err(format!("bir isim bekleniyordu, {} bulundu", self.describe()))),
        }
    }

    fn expect_newline(&mut self) -> Result<(), Diagnostic> {
        match self.peek() {
            Tok::Newline => {
                self.advance();
                Ok(())
            }
            Tok::Eof => Ok(()),
            _ => Err(self.err(format!(
                "satır burada bitmeliydi, {} bulundu",
                self.describe()
            ))),
        }
    }

    pub fn parse_module(&mut self) -> Result<Module, Diagnostic> {
        let mut top = Vec::new();
        let mut func: Option<FuncDef> = None;
        loop {
            match self.peek().clone() {
                Tok::Eof => break,
                Tok::Newline => {
                    self.advance();
                }
                Tok::Kw(k) if k == "def" => {
                    if func.is_some() {
                        return Err(self.err("yalnızca tek bir 'def reward(s):' fonksiyonu olabilir"));
                    }
                    func = Some(self.parse_def()?);
                }
                Tok::Name(name) => {
                    let pos = self.pos();
                    self.advance();
                    if !self.is_op("=") {
                        return Err(self.err(
                            "dosyanın en üstünde yalnızca 'İSİM = param(...)' ya da 'İSİM = sayı' satırları olabilir",
                        ));
                    }
                    self.advance();
                    let value = self.parse_expr()?;
                    self.expect_newline()?;
                    top.push(TopAssign { name, value, pos });
                }
                Tok::Kw(k) => return Err(self.err(unsupported(k))),
                Tok::Indent => return Err(self.err("beklenmeyen girinti")),
                _ => {
                    return Err(self.err(format!("burada {} beklenmiyordu", self.describe())));
                }
            }
        }
        Ok(Module { top, func })
    }

    fn parse_def(&mut self) -> Result<FuncDef, Diagnostic> {
        self.advance(); // def
        let name_pos = self.pos();
        let name = self.expect_name()?;
        if name != "reward" {
            return Err(Diagnostic::new(
                name_pos.line,
                name_pos.col,
                format!("fonksiyonun adı 'reward' olmalı ('{name}' yazılmış)"),
            ));
        }
        self.expect_op("(")?;
        let arg = self.expect_name()?;
        if self.is_op(",") {
            return Err(self.err("reward fonksiyonu tek bir parametre alır: def reward(s):"));
        }
        self.expect_op(")")?;
        self.expect_op(":")?;
        let body = self.parse_suite()?;
        Ok(FuncDef { arg, body })
    }

    /// `:` sonrasındaki blok: ya aynı satırda tek bir basit ifade ya da girintili blok
    fn parse_suite(&mut self) -> Result<Vec<Stmt>, Diagnostic> {
        if !matches!(self.peek(), Tok::Newline) {
            return Ok(vec![self.parse_simple_stmt()?]);
        }
        self.advance();
        if !matches!(self.peek(), Tok::Indent) {
            return Err(self.err("':' işaretinden sonra girintili bir blok bekleniyordu"));
        }
        self.advance();
        let mut body = Vec::new();
        loop {
            match self.peek() {
                Tok::Dedent => {
                    self.advance();
                    break;
                }
                Tok::Eof => break,
                Tok::Newline => {
                    self.advance();
                }
                _ => body.push(self.parse_stmt()?),
            }
        }
        Ok(body)
    }

    fn parse_stmt(&mut self) -> Result<Stmt, Diagnostic> {
        if self.is_kw("if") {
            return self.parse_if();
        }
        if self.is_kw("for") {
            return self.parse_for();
        }
        if self.is_kw("def") {
            return Err(self.err("fonksiyon içinde başka fonksiyon tanımlanamaz"));
        }
        self.parse_simple_stmt()
    }

    fn parse_simple_stmt(&mut self) -> Result<Stmt, Diagnostic> {
        let pos = self.pos();
        match self.peek().clone() {
            Tok::Kw(k) if k == "return" => {
                self.advance();
                let value = self.parse_expr()?;
                self.expect_newline()?;
                Ok(Stmt::Return { value, pos })
            }
            Tok::Kw(k) if k == "pass" => {
                self.advance();
                self.expect_newline()?;
                Ok(Stmt::Pass)
            }
            Tok::Kw(k) if !matches!(k, "not" | "True" | "False") => Err(self.err(unsupported(k))),
            Tok::Name(name) if matches!(self.peek_at(1), Tok::Op("=")) => {
                self.advance();
                self.advance();
                let value = self.parse_expr()?;
                self.expect_newline()?;
                Ok(Stmt::Assign { name, value, pos })
            }
            Tok::Name(name) => {
                if let Tok::Op(op) = self.peek_at(1).clone() {
                    if matches!(op, "+=" | "-=" | "*=" | "/=") {
                        self.advance();
                        self.advance();
                        let value = self.parse_expr()?;
                        self.expect_newline()?;
                        return Ok(Stmt::AugAssign {
                            name,
                            op,
                            value,
                            pos,
                        });
                    }
                }
                let e = self.parse_expr()?;
                self.expect_newline()?;
                Ok(Stmt::ExprStmt { e, pos })
            }
            _ => {
                let e = self.parse_expr()?;
                self.expect_newline()?;
                Ok(Stmt::ExprStmt { e, pos })
            }
        }
    }

    fn parse_if(&mut self) -> Result<Stmt, Diagnostic> {
        self.advance(); // if
        let mut branches = Vec::new();
        let cond = self.parse_expr()?;
        self.expect_op(":")?;
        let body = self.parse_suite()?;
        branches.push((cond, body));
        let mut orelse = Vec::new();
        loop {
            if self.is_kw("elif") {
                self.advance();
                let c = self.parse_expr()?;
                self.expect_op(":")?;
                let b = self.parse_suite()?;
                branches.push((c, b));
            } else if self.is_kw("else") {
                self.advance();
                self.expect_op(":")?;
                orelse = self.parse_suite()?;
                break;
            } else {
                break;
            }
        }
        Ok(Stmt::If { branches, orelse })
    }

    fn parse_for(&mut self) -> Result<Stmt, Diagnostic> {
        let pos = self.pos();
        self.advance(); // for
        let var = self.expect_name()?;
        if !self.is_kw("in") {
            return Err(self.err("'for' döngüsünde 'in' bekleniyordu"));
        }
        self.advance();
        let range_pos = self.pos();
        let f = self.expect_name()?;
        if f != "range" {
            return Err(Diagnostic::new(
                range_pos.line,
                range_pos.col,
                "döngüler yalnızca range(...) üzerinde olabilir: for i in range(4):",
            ));
        }
        self.expect_op("(")?;
        let mut args = Vec::new();
        if !self.is_op(")") {
            loop {
                args.push(self.parse_expr()?);
                if self.is_op(",") {
                    self.advance();
                } else {
                    break;
                }
            }
        }
        self.expect_op(")")?;
        self.expect_op(":")?;
        let body = self.parse_suite()?;
        Ok(Stmt::For {
            var,
            args,
            body,
            pos,
        })
    }

    pub fn parse_expr(&mut self) -> Result<Expr, Diagnostic> {
        self.parse_or()
    }

    fn parse_or(&mut self) -> Result<Expr, Diagnostic> {
        let mut l = self.parse_and()?;
        while self.is_kw("or") {
            let pos = self.pos();
            self.advance();
            let r = self.parse_and()?;
            l = Expr::BoolOp {
                and: false,
                l: Box::new(l),
                r: Box::new(r),
                pos,
            };
        }
        Ok(l)
    }

    fn parse_and(&mut self) -> Result<Expr, Diagnostic> {
        let mut l = self.parse_not()?;
        while self.is_kw("and") {
            let pos = self.pos();
            self.advance();
            let r = self.parse_not()?;
            l = Expr::BoolOp {
                and: true,
                l: Box::new(l),
                r: Box::new(r),
                pos,
            };
        }
        Ok(l)
    }

    fn parse_not(&mut self) -> Result<Expr, Diagnostic> {
        if self.is_kw("not") {
            let pos = self.pos();
            self.advance();
            let e = self.parse_not()?;
            return Ok(Expr::Not(Box::new(e), pos));
        }
        self.parse_cmp()
    }

    fn parse_cmp(&mut self) -> Result<Expr, Diagnostic> {
        let pos = self.pos();
        let first = self.parse_arith()?;
        let mut rest = Vec::new();
        loop {
            let op = match self.peek() {
                Tok::Op(o) if matches!(*o, "<" | "<=" | ">" | ">=" | "==" | "!=") => *o,
                Tok::Kw(k) if *k == "is" => {
                    return Err(self.err("'is' yerine '==' kullanın"));
                }
                _ => break,
            };
            self.advance();
            rest.push((op, self.parse_arith()?));
        }
        if rest.is_empty() {
            Ok(first)
        } else {
            Ok(Expr::Cmp {
                first: Box::new(first),
                rest,
                pos,
            })
        }
    }

    fn parse_arith(&mut self) -> Result<Expr, Diagnostic> {
        let mut l = self.parse_term()?;
        loop {
            let op = match self.peek() {
                Tok::Op(o) if matches!(*o, "+" | "-") => *o,
                _ => break,
            };
            let pos = self.pos();
            self.advance();
            let r = self.parse_term()?;
            l = Expr::Bin {
                op,
                l: Box::new(l),
                r: Box::new(r),
                pos,
            };
        }
        Ok(l)
    }

    fn parse_term(&mut self) -> Result<Expr, Diagnostic> {
        let mut l = self.parse_factor()?;
        loop {
            let op = match self.peek() {
                Tok::Op(o) if matches!(*o, "*" | "/" | "%") => *o,
                Tok::Op(o) if *o == "//" => {
                    return Err(self.err("tam bölme ('//') desteklenmiyor; '/' kullanın"));
                }
                _ => break,
            };
            let pos = self.pos();
            self.advance();
            let r = self.parse_factor()?;
            l = Expr::Bin {
                op,
                l: Box::new(l),
                r: Box::new(r),
                pos,
            };
        }
        Ok(l)
    }

    fn parse_factor(&mut self) -> Result<Expr, Diagnostic> {
        if self.is_op("-") || self.is_op("+") {
            let pos = self.pos();
            let neg = self.is_op("-");
            self.advance();
            let e = self.parse_factor()?;
            return Ok(Expr::Unary {
                neg,
                e: Box::new(e),
                pos,
            });
        }
        self.parse_power()
    }

    fn parse_power(&mut self) -> Result<Expr, Diagnostic> {
        let base = self.parse_atom()?;
        if self.is_op("**") {
            let pos = self.pos();
            self.advance();
            let exp = self.parse_factor()?;
            return Ok(Expr::Bin {
                op: "**",
                l: Box::new(base),
                r: Box::new(exp),
                pos,
            });
        }
        Ok(base)
    }

    fn parse_atom(&mut self) -> Result<Expr, Diagnostic> {
        let pos = self.pos();
        match self.peek().clone() {
            Tok::Num(v) => {
                self.advance();
                Ok(Expr::Num(v, pos))
            }
            Tok::Str(s) => {
                self.advance();
                Ok(Expr::Str(s, pos))
            }
            Tok::Kw(k) if k == "True" || k == "False" => {
                self.advance();
                Ok(Expr::Bool(k == "True", pos))
            }
            Tok::Kw(k) => Err(self.err(unsupported(k))),
            Tok::Op(o) if o == "(" => {
                self.advance();
                let e = self.parse_expr()?;
                if self.is_op(",") {
                    return Err(self.err("demetler (tuple) desteklenmiyor"));
                }
                self.expect_op(")")?;
                Ok(e)
            }
            Tok::Op(o) if o == "[" => Err(self.err("listeler desteklenmiyor")),
            Tok::Name(name) => {
                self.advance();
                if self.is_op("(") {
                    self.advance();
                    let mut args = Vec::new();
                    let mut kwargs = Vec::new();
                    if !self.is_op(")") {
                        loop {
                            if let (Tok::Name(k), Tok::Op("=")) =
                                (self.peek().clone(), self.peek_at(1).clone())
                            {
                                self.advance();
                                self.advance();
                                kwargs.push((k, self.parse_expr()?));
                            } else {
                                if !kwargs.is_empty() {
                                    return Err(self.err(
                                        "isimli argümanlardan sonra isimsiz argüman gelemez",
                                    ));
                                }
                                args.push(self.parse_expr()?);
                            }
                            if self.is_op(",") {
                                self.advance();
                                if self.is_op(")") {
                                    break;
                                }
                            } else {
                                break;
                            }
                        }
                    }
                    self.expect_op(")")?;
                    return Ok(Expr::Call {
                        name,
                        args,
                        kwargs,
                        pos,
                    });
                }
                if self.is_op(".") {
                    self.advance();
                    let attr = self.expect_name()?;
                    let mut index = None;
                    if self.is_op("[") {
                        self.advance();
                        index = Some(Box::new(self.parse_expr()?));
                        self.expect_op("]")?;
                    }
                    if self.is_op(".") || self.is_op("(") {
                        return Err(self.err("yalnızca s.alan ya da s.alan[i] biçimi desteklenir"));
                    }
                    return Ok(Expr::Attr {
                        base: name,
                        attr,
                        index,
                        pos,
                    });
                }
                if self.is_op("[") {
                    return Err(self.err("dizinleme yalnızca s.alan[i] biçiminde yapılabilir"));
                }
                Ok(Expr::Name(name, pos))
            }
            _ => Err(self.err(format!("bir değer bekleniyordu, {} bulundu", self.describe()))),
        }
    }
}
