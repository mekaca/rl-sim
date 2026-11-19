//! Sözdizim ağacı.

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Pos {
    pub line: u32,
    pub col: u32,
}

#[derive(Clone, Debug)]
pub enum Expr {
    Num(f64, Pos),
    Bool(bool, Pos),
    Str(String, Pos),
    Name(String, Pos),
    /// `s.alan` ya da `s.alan[i]`
    Attr {
        base: String,
        attr: String,
        index: Option<Box<Expr>>,
        pos: Pos,
    },
    /// `-x`, `+x`
    Unary {
        neg: bool,
        e: Box<Expr>,
        pos: Pos,
    },
    Not(Box<Expr>, Pos),
    /// `+ - * / % **`
    Bin {
        op: &'static str,
        l: Box<Expr>,
        r: Box<Expr>,
        pos: Pos,
    },
    /// Zincirlenebilir karşılaştırma: `a < b <= c`
    Cmp {
        first: Box<Expr>,
        rest: Vec<(&'static str, Expr)>,
        pos: Pos,
    },
    /// `and` / `or`
    BoolOp {
        and: bool,
        l: Box<Expr>,
        r: Box<Expr>,
        pos: Pos,
    },
    Call {
        name: String,
        args: Vec<Expr>,
        kwargs: Vec<(String, Expr)>,
        pos: Pos,
    },
}

impl Expr {
    pub fn pos(&self) -> Pos {
        match self {
            Expr::Num(_, p)
            | Expr::Bool(_, p)
            | Expr::Str(_, p)
            | Expr::Name(_, p)
            | Expr::Not(_, p) => *p,
            Expr::Attr { pos, .. }
            | Expr::Unary { pos, .. }
            | Expr::Bin { pos, .. }
            | Expr::Cmp { pos, .. }
            | Expr::BoolOp { pos, .. }
            | Expr::Call { pos, .. } => *pos,
        }
    }
}

#[derive(Clone, Debug)]
pub enum Stmt {
    Assign {
        name: String,
        value: Expr,
        pos: Pos,
    },
    /// `+= -= *= /=`
    AugAssign {
        name: String,
        op: &'static str,
        value: Expr,
        pos: Pos,
    },
    If {
        branches: Vec<(Expr, Vec<Stmt>)>,
        orelse: Vec<Stmt>,
    },
    For {
        var: String,
        args: Vec<Expr>,
        body: Vec<Stmt>,
        pos: Pos,
    },
    Return {
        value: Expr,
        pos: Pos,
    },
    ExprStmt {
        e: Expr,
        pos: Pos,
    },
    Pass,
}

/// Dosyanın en üstündeki atama: `param(...)` ya da sayı sabiti
#[derive(Clone, Debug)]
pub struct TopAssign {
    pub name: String,
    pub value: Expr,
    pub pos: Pos,
}

#[derive(Clone, Debug)]
pub struct FuncDef {
    pub arg: String,
    pub body: Vec<Stmt>,
}

#[derive(Clone, Debug)]
pub struct Module {
    pub top: Vec<TopAssign>,
    pub func: Option<FuncDef>,
}
