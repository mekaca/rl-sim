//! WGSL hesaplama çekirdekleri.

/// Genel matris çarpımı C[M×N] = A[M×K] · B[K×N]. A ve B adım (stride) değerleriyle okunur;
/// böylece aynı çekirdek devrik matrislerle de çalışır (ileri geçiş: X·Wᵀ, ağırlık gradyanı:
/// dZᵀ·X, giriş gradyanı: dZ·W). Her iş grubu 64×64'lük bir çıkış karesini, her iş parçacığı
/// 4×4 çıkışı hesaplar (paylaşılan bellek + yazmaç bloklama).
/// `mode`: 0 düz çarpım, 1 sapma + tanh, 2 sapma + ReLU, 3 yalnızca sapma.
pub const MATMUL: &str = r#"
struct Dims {
    m: u32, n: u32, k: u32,
    a_rs: u32, a_cs: u32,
    b_rs: u32, b_cs: u32,
    mode: u32,
};
@group(0) @binding(0) var<uniform> d: Dims;
@group(0) @binding(1) var<storage, read> a: array<f32>;
@group(0) @binding(2) var<storage, read> b: array<f32>;
@group(0) @binding(3) var<storage, read> bias: array<f32>;
@group(0) @binding(4) var<storage, read_write> c: array<f32>;

const BM: u32 = 64u;
const BN: u32 = 64u;
const BK: u32 = 16u;
var<workgroup> sa: array<f32, 1024>;
var<workgroup> sb: array<f32, 1024>;

fn emit(r: u32, col: u32, v0: f32) {
    if (r >= d.m || col >= d.n) {
        return;
    }
    var v = v0;
    if (d.mode >= 1u) {
        v += bias[col];
    }
    if (d.mode == 1u) {
        v = tanh(v);
    } else if (d.mode == 2u) {
        v = max(v, 0.0);
    }
    c[r * d.n + col] = v;
}

fn emit_row(r: u32, col: u32, v: vec4<f32>) {
    emit(r, col, v.x);
    emit(r, col + 16u, v.y);
    emit(r, col + 32u, v.z);
    emit(r, col + 48u, v.w);
}

@compute @workgroup_size(16, 16)
fn main(@builtin(workgroup_id) wg: vec3<u32>, @builtin(local_invocation_id) lid: vec3<u32>) {
    let tx = lid.x;
    let ty = lid.y;
    let tid = ty * 16u + tx;
    let row0 = wg.y * BM;
    let col0 = wg.x * BN;
    // 4×4 çıkış: satırlar ty + 16i, sütunlar tx + 16j; yazmaçlarda vec4 olarak
    var acc0 = vec4<f32>(0.0);
    var acc1 = vec4<f32>(0.0);
    var acc2 = vec4<f32>(0.0);
    var acc3 = vec4<f32>(0.0);
    let a_rowmajor = d.a_cs == 1u;
    let b_rowmajor = d.b_cs == 1u;
    for (var k0 = 0u; k0 < d.k; k0 += BK) {
        // Komşu iş parçacıkları bellekte komşu elemanları okusun (birleştirilmiş okuma)
        for (var l = 0u; l < 4u; l++) {
            let e = tid + l * 256u;
            var r = e / BK;
            var kk = e % BK;
            if (!a_rowmajor) {
                r = e % BM;
                kk = e / BM;
            }
            let gr = row0 + r;
            let gk = k0 + kk;
            var v = 0.0;
            if (gr < d.m && gk < d.k) {
                v = a[gr * d.a_rs + gk * d.a_cs];
            }
            sa[r * BK + kk] = v;
        }
        for (var l = 0u; l < 4u; l++) {
            let e = tid + l * 256u;
            var kk = e / BN;
            var cc = e % BN;
            if (!b_rowmajor) {
                kk = e % BK;
                cc = e / BK;
            }
            let gk = k0 + kk;
            let gc = col0 + cc;
            var v = 0.0;
            if (gk < d.k && gc < d.n) {
                v = b[gk * d.b_rs + gc * d.b_cs];
            }
            sb[kk * BN + cc] = v;
        }
        workgroupBarrier();
        for (var kk = 0u; kk < BK; kk++) {
            let a4 = vec4<f32>(
                sa[ty * BK + kk],
                sa[(ty + 16u) * BK + kk],
                sa[(ty + 32u) * BK + kk],
                sa[(ty + 48u) * BK + kk]
            );
            let o = kk * BN + tx;
            let b4 = vec4<f32>(sb[o], sb[o + 16u], sb[o + 32u], sb[o + 48u]);
            acc0 += a4.x * b4;
            acc1 += a4.y * b4;
            acc2 += a4.z * b4;
            acc3 += a4.w * b4;
        }
        workgroupBarrier();
    }
    let col = col0 + tx;
    emit_row(row0 + ty, col, acc0);
    emit_row(row0 + ty + 16u, col, acc1);
    emit_row(row0 + ty + 32u, col, acc2);
    emit_row(row0 + ty + 48u, col, acc3);
}
"#;

/// dZ = dA ⊙ f'(A) (yerinde). `mode`: 1 tanh, 2 ReLU, 3 doğrusal.
pub const ACT_GRAD: &str = r#"
struct P { len: u32, mode: u32, _a: u32, _b: u32 };
@group(0) @binding(0) var<uniform> p: P;
@group(0) @binding(1) var<storage, read> act: array<f32>;
@group(0) @binding(2) var<storage, read_write> delta: array<f32>;

@compute @workgroup_size(256)
fn main(@builtin(global_invocation_id) gid: vec3<u32>, @builtin(num_workgroups) nw: vec3<u32>) {
    for (var i = gid.x; i < p.len; i += nw.x * 256u) {
        let a = act[i];
        var g = 1.0;
        if (p.mode == 1u) {
            g = 1.0 - a * a;
        } else if (p.mode == 2u) {
            g = select(0.0, 1.0, a > 0.0);
        }
        delta[i] = delta[i] * g;
    }
}
"#;

/// Sapma gradyanı: dZ'nin (B×N) sütun toplamları.
pub const BIAS_GRAD: &str = r#"
struct P { rows: u32, cols: u32, _a: u32, _b: u32 };
@group(0) @binding(0) var<uniform> p: P;
@group(0) @binding(1) var<storage, read> dz: array<f32>;
@group(0) @binding(2) var<storage, read_write> gb: array<f32>;

@compute @workgroup_size(64)
fn main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let j = gid.x;
    if (j >= p.cols) {
        return;
    }
    var s = 0.0;
    for (var r = 0u; r < p.rows; r++) {
        s += dz[r * p.cols + j];
    }
    gb[j] = s;
}
"#;

/// Ölçüm kaybı: L = 0,5 · Σ (y − t)² / B → dL/dy = (y − t) / B
pub const MSE_GRAD: &str = r#"
struct P { len: u32, batch: u32, _a: u32, _b: u32 };
@group(0) @binding(0) var<uniform> p: P;
@group(0) @binding(1) var<storage, read> y: array<f32>;
@group(0) @binding(2) var<storage, read> t: array<f32>;
@group(0) @binding(3) var<storage, read_write> dy: array<f32>;

@compute @workgroup_size(256)
fn main(@builtin(global_invocation_id) gid: vec3<u32>, @builtin(num_workgroups) nw: vec3<u32>) {
    for (var i = gid.x; i < p.len; i += nw.x * 256u) {
        dy[i] = (y[i] - t[i]) / f32(p.batch);
    }
}
"#;

/// Adam (yanlılık düzeltmeli); `step` = lr / (1 − β1ᵗ), `inv_sqrt_bc2` = 1 / √(1 − β2ᵗ)
pub const ADAM: &str = r#"
struct P { len: u32, _a: u32, _b: u32, _c: u32, step: f32, inv_sqrt_bc2: f32, beta1: f32, beta2: f32, eps: f32, _d: f32, _e: f32, _f: f32 };
@group(0) @binding(0) var<uniform> p: P;
@group(0) @binding(1) var<storage, read> g: array<f32>;
@group(0) @binding(2) var<storage, read_write> w: array<f32>;
@group(0) @binding(3) var<storage, read_write> m: array<f32>;
@group(0) @binding(4) var<storage, read_write> v: array<f32>;

@compute @workgroup_size(256)
fn main(@builtin(global_invocation_id) gid: vec3<u32>, @builtin(num_workgroups) nw: vec3<u32>) {
    for (var i = gid.x; i < p.len; i += nw.x * 256u) {
        let gi = g[i];
        let mi = p.beta1 * m[i] + (1.0 - p.beta1) * gi;
        let vi = p.beta2 * v[i] + (1.0 - p.beta2) * gi * gi;
        m[i] = mi;
        v[i] = vi;
        w[i] = w[i] - p.step * mi / (sqrt(vi) * p.inv_sqrt_bc2 + p.eps);
    }
}
"#;
