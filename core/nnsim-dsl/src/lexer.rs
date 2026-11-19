//! Sözcük çözümleyici: Python'daki gibi girinti tabanlı (INDENT / DEDENT / NEWLINE).

use crate::diag::Diagnostic;

#[derive(Clone, Debug, PartialEq)]
pub enum Tok {
    Name(String),
    Num(f64),
    Str(String),
    Newline,
    Indent,
    Dedent,
    Eof,
    Op(&'static str),
    Kw(&'static str),
}

#[derive(Clone, Debug)]
pub struct Token {
    pub tok: Tok,
    pub line: u32,
    pub col: u32,
}

/// Python anahtar kelimeleri. Desteklenmeyenler ayrıştırıcıda açıklayıcı bir hatayla reddedilir.
const KEYWORDS: &[&str] = &[
    "def", "return", "if", "elif", "else", "for", "in", "and", "or", "not", "True", "False",
    "pass", "None", "while", "import", "from", "class", "lambda", "global", "nonlocal", "with",
    "try", "except", "finally", "raise", "yield", "assert", "del", "break", "continue", "is",
    "async", "await",
];

/// İki karakterli operatörler önce gelir.
const OPS: &[&str] = &[
    "**", "//", "==", "!=", "<=", ">=", "+=", "-=", "*=", "/=", "+", "-", "*", "/", "%", "<",
    ">", "=", "(", ")", "[", "]", ",", ":", ".",
];

pub fn lex(src: &str) -> Result<Vec<Token>, Diagnostic> {
    let mut out = Vec::new();
    let mut indents = vec![0usize];
    let mut depth = 0i32;
    let mut last_line = 1u32;

    for (li, raw) in src.lines().enumerate() {
        let line = li as u32 + 1;
        last_line = line;
        let chars: Vec<char> = raw.chars().collect();
        let mut i = 0;

        if depth == 0 {
            let mut width = 0usize;
            while i < chars.len() && (chars[i] == ' ' || chars[i] == '\t') {
                width += if chars[i] == '\t' { 4 - width % 4 } else { 1 };
                i += 1;
            }
            if i >= chars.len() || chars[i] == '#' {
                continue; // boş ya da yalnızca yorum olan satır
            }
            let top = *indents.last().unwrap();
            if width > top {
                indents.push(width);
                out.push(Token {
                    tok: Tok::Indent,
                    line,
                    col: 1,
                });
            } else if width < top {
                while width < *indents.last().unwrap() {
                    indents.pop();
                    out.push(Token {
                        tok: Tok::Dedent,
                        line,
                        col: 1,
                    });
                }
                if width != *indents.last().unwrap() {
                    return Err(Diagnostic::new(
                        line,
                        i as u32 + 1,
                        "girinti, önceki satırların hiçbiriyle hizalı değil",
                    ));
                }
            }
        }

        while i < chars.len() {
            let c = chars[i];
            let col = i as u32 + 1;
            if c == ' ' || c == '\t' {
                i += 1;
                continue;
            }
            if c == '#' {
                break;
            }
            if c.is_ascii_digit() || (c == '.' && i + 1 < chars.len() && chars[i + 1].is_ascii_digit())
            {
                let start = i;
                while i < chars.len() && (chars[i].is_ascii_digit() || chars[i] == '_') {
                    i += 1;
                }
                if i < chars.len() && chars[i] == '.' {
                    i += 1;
                    while i < chars.len() && (chars[i].is_ascii_digit() || chars[i] == '_') {
                        i += 1;
                    }
                }
                if i < chars.len() && (chars[i] == 'e' || chars[i] == 'E') {
                    let save = i;
                    i += 1;
                    if i < chars.len() && (chars[i] == '+' || chars[i] == '-') {
                        i += 1;
                    }
                    if i < chars.len() && chars[i].is_ascii_digit() {
                        while i < chars.len() && chars[i].is_ascii_digit() {
                            i += 1;
                        }
                    } else {
                        i = save;
                    }
                }
                let text: String = chars[start..i].iter().filter(|&&ch| ch != '_').collect();
                let v: f64 = text
                    .parse()
                    .map_err(|_| Diagnostic::new(line, col, format!("geçersiz sayı: {text}")))?;
                out.push(Token {
                    tok: Tok::Num(v),
                    line,
                    col,
                });
                continue;
            }
            if c.is_alphabetic() || c == '_' {
                let start = i;
                while i < chars.len() && (chars[i].is_alphanumeric() || chars[i] == '_') {
                    i += 1;
                }
                let word: String = chars[start..i].iter().collect();
                let tok = match KEYWORDS.iter().find(|k| **k == word) {
                    Some(k) => Tok::Kw(k),
                    None => Tok::Name(word),
                };
                out.push(Token { tok, line, col });
                continue;
            }
            if c == '"' || c == '\'' {
                let quote = c;
                i += 1;
                let mut s = String::new();
                loop {
                    if i >= chars.len() {
                        return Err(Diagnostic::new(line, col, "metin kapanmamış: tırnak eksik"));
                    }
                    let ch = chars[i];
                    if ch == quote {
                        i += 1;
                        break;
                    }
                    if ch == '\\' && i + 1 < chars.len() {
                        s.push(match chars[i + 1] {
                            'n' => '\n',
                            't' => '\t',
                            other => other,
                        });
                        i += 2;
                        continue;
                    }
                    s.push(ch);
                    i += 1;
                }
                out.push(Token {
                    tok: Tok::Str(s),
                    line,
                    col,
                });
                continue;
            }
            let rest: String = chars[i..chars.len().min(i + 2)].iter().collect();
            if let Some(op) = OPS.iter().find(|op| rest.starts_with(**op)) {
                match *op {
                    "(" | "[" => depth += 1,
                    ")" | "]" => {
                        depth -= 1;
                        if depth < 0 {
                            return Err(Diagnostic::new(line, col, "fazladan kapanış parantezi"));
                        }
                    }
                    _ => {}
                }
                out.push(Token {
                    tok: Tok::Op(op),
                    line,
                    col,
                });
                i += op.len();
                continue;
            }
            return Err(Diagnostic::new(
                line,
                col,
                format!("beklenmeyen karakter: '{c}'"),
            ));
        }
        if depth == 0 {
            out.push(Token {
                tok: Tok::Newline,
                line,
                col: chars.len() as u32 + 1,
            });
        }
    }
    if depth > 0 {
        return Err(Diagnostic::new(last_line, 1, "kapanmamış parantez var"));
    }
    let end = last_line + 1;
    while indents.len() > 1 {
        indents.pop();
        out.push(Token {
            tok: Tok::Dedent,
            line: end,
            col: 1,
        });
    }
    out.push(Token {
        tok: Tok::Eof,
        line: end,
        col: 1,
    });
    Ok(out)
}
