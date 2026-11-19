use crate::{ProgramReward, RewardProgram};
use nnsim_core::{FieldTable, RewardFn};
use std::sync::Arc;

/// 3 ajanlık deneme alan tablosu
fn fields() -> FieldTable {
    let mut f = FieldTable::new(3);
    let v = f.define("forward_velocity", 1);
    let r = f.define("rays", 3);
    let w = f.define("wall_contact", 1);
    let m = f.define("max_speed", 1);
    f.get_mut(v).copy_from_slice(&[10.0, 0.0, -2.0]);
    f.get_mut(r)
        .copy_from_slice(&[1.0, 2.0, 3.0, 4.0, 0.5, 6.0, 7.0, 8.0, 9.0]);
    f.get_mut(w).copy_from_slice(&[0.0, 1.0, 0.0]);
    f.get_mut(m).copy_from_slice(&[20.0, 20.0, 20.0]);
    f
}

fn run(src: &str) -> (Vec<f32>, ProgramReward) {
    let f = fields();
    let prog = RewardProgram::compile(src, &f).unwrap_or_else(|e| panic!("{e}"));
    let mut r = ProgramReward::new(Arc::new(prog));
    let mut out = vec![0.0; 3];
    r.compute(&f, &mut out);
    (out, r)
}

fn err(src: &str) -> String {
    RewardProgram::compile(src, &fields()).unwrap_err().to_string()
}

#[test]
fn simple_expression() {
    let (out, _) = run("def reward(s):\n    return s.forward_velocity * 2 + 1\n");
    assert_eq!(out, vec![21.0, 1.0, -3.0]);
}

#[test]
fn params_terms_and_sliders() {
    let src = r#"
W = param(1.0, min=0.0, max=5.0, label="İleri hız")
CEZA = param(10.0, min=0, max=50)

def reward(s):
    r = 0.0
    r += W * s.forward_velocity / s.max_speed   # hız terimi
    r -= CEZA * s.wall_contact
    return r
"#;
    let (out, mut r) = run(src);
    assert_eq!(out, vec![0.5, -10.0, -0.1]);
    let p = r.program();
    assert_eq!(p.params.len(), 2);
    assert_eq!(p.params[0].label, "İleri hız");
    assert_eq!(p.params[1].label, "CEZA");
    assert_eq!(p.terms.len(), 2);
    assert_eq!(p.terms[0].label, "W * s.forward_velocity / s.max_speed");
    assert!(p.terms[1].negative);
    // terim katkıları: ajan × terim
    assert_eq!(r.term_values(), &[0.5, -0.0, 0.0, -10.0, -0.1, -0.0]);
    // kaydırıcı
    assert!(r.set_param("W", 2.0));
    assert!(r.set_param("CEZA", 999.0)); // max'a kırpılır
    let mut out2 = vec![0.0; 3];
    r.compute(&fields(), &mut out2);
    assert_eq!(out2, vec![1.0, -50.0, -0.2]);
}

#[test]
fn if_elif_else_uses_masks() {
    let src = "
def reward(s):
    if s.forward_velocity > 5:
        r = 1.0
    elif s.forward_velocity > -1:
        r = 2.0
    else:
        r = 3.0
    return r
";
    let (out, _) = run(src);
    assert_eq!(out, vec![1.0, 2.0, 3.0]);
}

#[test]
fn early_return_masks_rest_and_end_episode() {
    let src = "
def reward(s):
    if s.wall_contact:
        end_episode()
        return -100
    r = 0
    r += 1
    return r
";
    let (out, r) = run(src);
    assert_eq!(out, vec![1.0, -100.0, 1.0]);
    assert_eq!(r.end_requests().unwrap(), &[false, true, false]);
    // dönüş yapan ajanda terim kaydedilmez
    assert_eq!(r.term_values(), &[1.0, 0.0, 1.0]);
}

#[test]
fn loops_indices_and_aggregates() {
    let src = "
def reward(s):
    total = 0
    for i in range(len(s.rays)):
        total += s.rays[i]
    return total + min(s.rays) * 100 + s.rays[-1] * 1000 + mean(s.rays) * 0
";
    let (out, _) = run(src);
    // ajan 0: 1+2+3 + 1*100 + 3*1000
    assert_eq!(out[0], 6.0 + 100.0 + 3000.0);
    assert_eq!(out[1], 10.5 + 50.0 + 6000.0);
}

#[test]
fn python_semantics() {
    let (out, _) = run("def reward(s):\n    return (s.forward_velocity and 7) + (0 or 3) + (-7 % 3) + (1 < 2 < 3) + 2 ** 3\n");
    // ajan 0: (10 and 7)=7; ajan 1: (0 and 7)=0; 0 or 3=3; -7%3=2; True=1; 8
    assert_eq!(out[0], 7.0 + 3.0 + 2.0 + 1.0 + 8.0);
    assert_eq!(out[1], 0.0 + 3.0 + 2.0 + 1.0 + 8.0);
}

#[test]
fn constants_and_single_line_if() {
    let src = "
DT = 1 / 30
BONUS = 2 * 3

def reward(s):
    r = 0.0
    if s.wall_contact: r -= BONUS
    r += s.forward_velocity * DT
    return r
";
    let (out, _) = run(src);
    assert!((out[0] - 10.0 / 30.0).abs() < 1e-6);
    assert!((out[1] - (-6.0)).abs() < 1e-6);
}

#[test]
fn nonfinite_rewards_are_sanitized() {
    let (out, r) = run("def reward(s):\n    return 1 / s.forward_velocity - 1 / s.forward_velocity\n");
    assert_eq!(out[0], 0.0);
    assert_eq!(out[1], 0.0); // inf - inf = NaN → 0
    assert!(r.nonfinite >= 1);
}

#[test]
fn helpful_errors() {
    assert!(err("def reward(s):\n    return s.forwrd_velocity\n").contains("forward_velocity"));
    assert!(err("def reward(s):\n    r = 1\n").contains("return"));
    assert!(err("def reward(s):\n    x = param(1.0)\n    return x\n").contains("en üstünde"));
    assert!(err("def reward(s):\n    while True:\n        pass\n    return 0\n").contains("while"));
    assert!(err("def reward(s):\n    return s.rays\n").contains("3 elemanlı"));
    assert!(err("def reward(s):\n    return s.rays[3]\n").contains("0 ile 2"));
    assert!(err("def reward(s):\n    return mn(1, 2)\n").contains("min"));
    assert!(err("def reward(s):\n  r = 1\n    return r\n").contains("girinti"));
    assert!(err("W = param(1.0)\ndef reward(s):\n    W = 2\n    return W\n").contains("kaydırıcı"));
    assert!(err("def reward(s):\n    r += 1\n    return r\n").contains("önce tanımlanmalı"));
    assert!(err("import math\ndef reward(s):\n    return 0\n").contains("import"));
    assert!(err("def odul(s):\n    return 0\n").contains("'reward'"));
}

#[test]
fn error_positions_point_at_the_problem() {
    let e = RewardProgram::compile("def reward(s):\n    r = 0\n    return r + s.hiz\n", &fields())
        .unwrap_err();
    assert_eq!((e.line, e.col), (3, 16));
}
