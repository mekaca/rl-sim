//! Pist: kapalı bir orta çizgi, sabit genişlik ve iki duvar çizgisi.
//! Pistler `content/tracks/*.json` dosyalarından yüklenir; yeni pist eklemek kod değil veri işidir.

use nnsim_core::math;
use nnsim_physics::geom::{ray_segment, V2};
use serde::Deserialize;
use std::path::Path;

pub const TRACK_FORMAT: &str = "nnsim.track/0.1";

#[derive(Deserialize, Debug, Clone)]
pub struct TrackDef {
    pub format: String,
    pub name: String,
    pub width_m: f32,
    #[serde(default = "default_spacing")]
    pub spacing_m: f32,
    pub shape: Shape,
}

fn default_spacing() -> f32 {
    2.0
}

#[derive(Deserialize, Debug, Clone)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum Shape {
    /// Stadyum: iki düzlük ve iki yarım çember
    Stadium { straight_m: f32, radius_m: f32 },
    /// Kontrol noktalarından geçen kapalı eğri (merkezcil Catmull–Rom)
    Spline {
        points: Vec<[f32; 2]>,
        /// Kontrol noktası başına pist genişliği (m); verilmezse her yerde `width_m`
        #[serde(default)]
        widths: Option<Vec<f32>>,
    },
}

/// Bir noktanın piste göre konumu
#[derive(Clone, Copy, Debug)]
pub struct Projection {
    /// En yakın orta çizgi parçası
    pub seg: usize,
    /// Orta çizgi boyunca konum (m), [0, length]
    pub s: f32,
    /// Orta çizgiye işaretli uzaklık (m); pozitif = sürüş yönüne göre sol
    pub lateral: f32,
}

pub struct Track {
    pub name: String,
    pub width: f32,
    /// Gerçek parça uzunluğu (m)
    pub spacing: f32,
    /// Orta çizgi noktaları (kapalı: son noktadan ilkine bir parça daha var)
    pub center: Vec<V2>,
    /// Her noktaya kadarki yay uzunluğu
    pub cum: Vec<f32>,
    pub seg_len: Vec<f32>,
    /// Her parçanın birim teğeti (sürüş yönü)
    pub tangent: Vec<V2>,
    pub left: Vec<V2>,
    pub right: Vec<V2>,
    /// Her noktadaki yarı genişlik (m)
    pub half_w: Vec<f32>,
    pub length: f32,
}

impl Track {
    pub fn load(path: &Path) -> Result<Track, String> {
        let text =
            std::fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
        let def: TrackDef =
            serde_json::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        Track::build(&def)
    }

    pub fn build(def: &TrackDef) -> Result<Track, String> {
        if def.format != TRACK_FORMAT {
            return Err(format!("bilinmeyen pist biçimi: {}", def.format));
        }
        if def.width_m <= 2.0 || def.spacing_m <= 0.1 {
            return Err("pist genişliği ya da nokta aralığı geçersiz".into());
        }
        let (dense, dense_w) = match &def.shape {
            Shape::Stadium {
                straight_m,
                radius_m,
            } => {
                let p = stadium(*straight_m, *radius_m);
                let w = vec![def.width_m; p.len()];
                (p, w)
            }
            Shape::Spline { points, widths } => {
                if points.len() < 4 {
                    return Err("spline için en az 4 kontrol noktası gerekli".into());
                }
                let ws = match widths {
                    Some(w) if w.len() != points.len() => {
                        return Err("widths, points ile aynı sayıda olmalı".into())
                    }
                    Some(w) if w.iter().any(|&x| x <= 2.0) => {
                        return Err("pist genişlikleri 2 m'den büyük olmalı".into())
                    }
                    Some(w) => w.clone(),
                    None => vec![def.width_m; points.len()],
                };
                let pts: Vec<V2> = points.iter().map(|p| V2::new(p[0], p[1])).collect();
                let samples = 64;
                let p = catmull_rom_closed(&pts, samples);
                let mut w = Vec::with_capacity(p.len());
                for i in 0..pts.len() {
                    let (a, b) = (ws[i], ws[(i + 1) % pts.len()]);
                    for s in 0..samples {
                        w.push(a + (b - a) * s as f32 / samples as f32);
                    }
                }
                (p, w)
            }
        };
        let (center, widths) = resample_closed(&dense, &dense_w, def.spacing_m);
        let m = center.len();
        if m < 8 {
            return Err("pist çok kısa".into());
        }

        let mut seg_len = Vec::with_capacity(m);
        let mut tangent = Vec::with_capacity(m);
        let mut cum = Vec::with_capacity(m);
        let mut acc = 0.0f32;
        for i in 0..m {
            let d = center[(i + 1) % m].sub(center[i]);
            let l = d.length();
            cum.push(acc);
            acc += l;
            seg_len.push(l);
            tangent.push(d.normalized());
        }

        let mut left = Vec::with_capacity(m);
        let mut right = Vec::with_capacity(m);
        let mut half_w = Vec::with_capacity(m);
        for i in 0..m {
            let half = widths[i] * 0.5;
            let n = tangent[(i + m - 1) % m]
                .add(tangent[i])
                .normalized()
                .perp_left();
            left.push(center[i].add(n.scale(half)));
            right.push(center[i].sub(n.scale(half)));
            half_w.push(half);
        }

        Ok(Track {
            name: def.name.clone(),
            width: def.width_m,
            spacing: acc / m as f32,
            center,
            cum,
            seg_len,
            tangent,
            left,
            right,
            half_w,
            length: acc,
        })
    }

    pub fn num_segments(&self) -> usize {
        self.center.len()
    }

    /// Başlangıç noktası: ilk parçanın ortası, sürüş yönüne bakarak.
    pub fn start_pose(&self) -> (V2, f32) {
        let t = self.tangent[0];
        let p = self.center[0].add(t.scale(self.seg_len[0] * 0.5));
        (p, math::atan2(t.y, t.x))
    }

    /// Noktayı, `hint` parçasının çevresindeki ±`search` parça içinde orta çizgiye izdüşürür.
    pub fn project(&self, p: V2, hint: usize, search: usize) -> Projection {
        let m = self.center.len();
        let search = search.min(m / 2);
        let mut best = Projection {
            seg: hint,
            s: self.cum[hint],
            lateral: 0.0,
        };
        let mut best_d2 = f32::INFINITY;
        let mut best_side = 0.0f32;
        for k in 0..(2 * search + 1) {
            let i = (hint + m + k - search) % m;
            let a = self.center[i];
            let t = self.tangent[i];
            let ap = p.sub(a);
            let u = ap.dot(t).clamp(0.0, self.seg_len[i]);
            let dq = p.sub(a.add(t.scale(u)));
            let d2 = dq.dot(dq);
            if d2 < best_d2 {
                best_d2 = d2;
                best_side = t.cross(ap);
                best.seg = i;
                best.s = self.cum[i] + u;
            }
        }
        let dist = math::sqrt(best_d2);
        best.lateral = if best_side < 0.0 { -dist } else { dist };
        best
    }

    /// Işının duvarlara uzaklığı (en fazla `max`). Yalnızca `seg` çevresindeki ±`window`
    /// parçanın duvarları denenir; araba pistin içinde olduğu sürece ışın önce bu duvarlara çarpar.
    pub fn raycast(&self, o: V2, d: V2, max: f32, seg: usize, window: usize) -> f32 {
        let m = self.center.len();
        let window = window.min(m / 2);
        let mut best = max;
        for k in 0..(2 * window + 1) {
            let i = (seg + m + k - window) % m;
            let j = (i + 1) % m;
            if let Some(t) = ray_segment(o, d, self.left[i], self.left[j]) {
                if t < best {
                    best = t;
                }
            }
            if let Some(t) = ray_segment(o, d, self.right[i], self.right[j]) {
                if t < best {
                    best = t;
                }
            }
        }
        best
    }

    /// Pistin sürülebilir olduğunu denetler: duvarlar kendini ya da birbirini kesmemeli (dar
    /// virajda iç duvar katlanırsa keser), pist her yerde bir arabadan geniş olmalı.
    pub fn validate(&self) -> Result<(), String> {
        let m = self.center.len();
        if let Some(i) = (0..m).find(|&i| self.half_w[i] < 2.5) {
            return Err(format!("{}: pist {:.0}. m'de 5 m'den dar", self.name, self.cum[i]));
        }
        let seg = |w: &[V2], i: usize| (w[i], w[(i + 1) % m]);
        let walls = [(&self.left, "sol"), (&self.right, "sağ")];
        for (a, (wa, na)) in walls.iter().enumerate() {
            for (b, (wb, nb)) in walls.iter().enumerate().skip(a) {
                for i in 0..m {
                    let (p1, p2) = seg(wa, i);
                    let j0 = if a == b { i + 2 } else { 0 };
                    for j in j0..m {
                        if a == b && (j + 1) % m == i {
                            continue;
                        }
                        let (q1, q2) = seg(wb, j);
                        if segments_cross(p1, p2, q1, q2) {
                            return Err(format!(
                                "{}: {} duvar ({:.0}. m) ile {} duvar ({:.0}. m) kesişiyor; viraj çok dar ya da pist kendini kesiyor",
                                self.name, na, self.cum[i], nb, self.cum[j]
                            ));
                        }
                    }
                }
            }
        }
        Ok(())
    }

    /// Orta çizgi boyunca `s` metredeki nokta, sürüş yönündeki birim teğet ve yarı genişlik.
    /// `s` pist uzunluğuna göre sarılır.
    pub fn pose_at(&self, s: f32) -> (V2, V2, f32) {
        let s = s.rem_euclid(self.length);
        let m = self.center.len();
        // cum artan sıralı: s'yi içeren parçayı ikili aramayla bul
        let i = match self.cum.binary_search_by(|c| c.partial_cmp(&s).unwrap()) {
            Ok(i) => i,
            Err(i) => i.saturating_sub(1),
        }
        .min(m - 1);
        let u = s - self.cum[i];
        let j = (i + 1) % m;
        let f = (u / self.seg_len[i].max(1e-6)).clamp(0.0, 1.0);
        let half = self.half_w[i] + (self.half_w[j] - self.half_w[i]) * f;
        (self.center[i].add(self.tangent[i].scale(u)), self.tangent[i], half)
    }

    /// Pistin sınır kutusu (min x, min y, max x, max y), duvarlar dahil
    pub fn bounds(&self) -> (f32, f32, f32, f32) {
        let mut b = (f32::INFINITY, f32::INFINITY, f32::NEG_INFINITY, f32::NEG_INFINITY);
        for p in self.left.iter().chain(self.right.iter()) {
            b.0 = b.0.min(p.x);
            b.1 = b.1.min(p.y);
            b.2 = b.2.max(p.x);
            b.3 = b.3.max(p.y);
        }
        b
    }
}

/// İki doğru parçası birbirini (uç noktalar dışında) kesiyor mu
fn segments_cross(p1: V2, p2: V2, q1: V2, q2: V2) -> bool {
    let d1 = p2.sub(p1);
    let d2 = q2.sub(q1);
    let den = d1.cross(d2);
    if den.abs() < 1e-9 {
        return false;
    }
    let w = q1.sub(p1);
    let t = w.cross(d2) / den;
    let u = w.cross(d1) / den;
    t > 1e-4 && t < 1.0 - 1e-4 && u > 1e-4 && u < 1.0 - 1e-4
}

#[inline]
fn lerp2(a: V2, b: V2, u: f32) -> V2 {
    a.add(b.sub(a).scale(u))
}

/// Saat yönünün tersine stadyum: alt düzlük (+x yönünde), sağ yarım çember,
/// üst düzlük (−x yönünde), sol yarım çember.
fn stadium(straight: f32, r: f32) -> Vec<V2> {
    let step = 0.25;
    let half = straight * 0.5;
    let n_straight = ((straight / step).ceil() as usize).max(1);
    let n_arc = ((math::PI * r / step).ceil() as usize).max(4);
    let mut pts = Vec::with_capacity(2 * (n_straight + n_arc));
    for i in 0..n_straight {
        let x = -half + straight * i as f32 / n_straight as f32;
        pts.push(V2::new(x, -r));
    }
    for i in 0..n_arc {
        let a = -0.5 * math::PI + math::PI * i as f32 / n_arc as f32;
        pts.push(V2::new(half + r * math::cos(a), r * math::sin(a)));
    }
    for i in 0..n_straight {
        let x = half - straight * i as f32 / n_straight as f32;
        pts.push(V2::new(x, r));
    }
    for i in 0..n_arc {
        let a = 0.5 * math::PI + math::PI * i as f32 / n_arc as f32;
        pts.push(V2::new(-half + r * math::cos(a), r * math::sin(a)));
    }
    pts
}

/// Kapalı merkezcil Catmull–Rom eğrisi (Barry–Goldman biçimi). Kontrol noktalarının
/// hepsinden geçer ve keskin dönüşlerde ilmek atmaz.
fn catmull_rom_closed(p: &[V2], samples: usize) -> Vec<V2> {
    let n = p.len();
    let mut out = Vec::with_capacity(n * samples);
    for i in 0..n {
        let p0 = p[(i + n - 1) % n];
        let p1 = p[i];
        let p2 = p[(i + 1) % n];
        let p3 = p[(i + 2) % n];
        let t0 = 0.0f32;
        let t1 = t0 + math::sqrt(p1.sub(p0).length()).max(1e-4);
        let t2 = t1 + math::sqrt(p2.sub(p1).length()).max(1e-4);
        let t3 = t2 + math::sqrt(p3.sub(p2).length()).max(1e-4);
        for s in 0..samples {
            let t = t1 + (t2 - t1) * s as f32 / samples as f32;
            let a1 = lerp2(p0, p1, (t - t0) / (t1 - t0));
            let a2 = lerp2(p1, p2, (t - t1) / (t2 - t1));
            let a3 = lerp2(p2, p3, (t - t2) / (t3 - t2));
            let b1 = lerp2(a1, a2, (t - t0) / (t2 - t0));
            let b2 = lerp2(a2, a3, (t - t1) / (t3 - t1));
            out.push(lerp2(b1, b2, (t - t1) / (t2 - t1)));
        }
    }
    out
}

/// Kapalı bir çizgiyi (ve her noktadaki genişliği) eşit aralıklı noktalarla yeniden örnekler.
fn resample_closed(pts: &[V2], ws: &[f32], spacing: f32) -> (Vec<V2>, Vec<f32>) {
    let n = pts.len();
    let mut cum = Vec::with_capacity(n + 1);
    let mut acc = 0.0f32;
    cum.push(0.0);
    for i in 0..n {
        acc += pts[(i + 1) % n].sub(pts[i]).length();
        cum.push(acc);
    }
    let m = ((acc / spacing).round() as usize).max(8);
    let step = acc / m as f32;
    let mut out = Vec::with_capacity(m);
    let mut out_w = Vec::with_capacity(m);
    let mut j = 0usize;
    for k in 0..m {
        let target = k as f32 * step;
        while j < n - 1 && cum[j + 1] < target {
            j += 1;
        }
        let seg = cum[j + 1] - cum[j];
        let u = if seg > 0.0 { (target - cum[j]) / seg } else { 0.0 };
        out.push(lerp2(pts[j], pts[(j + 1) % n], u));
        out_w.push(ws[j] + (ws[(j + 1) % n] - ws[j]) * u);
    }
    (out, out_w)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn oval() -> Track {
        Track::build(&TrackDef {
            format: TRACK_FORMAT.into(),
            name: "test_oval".into(),
            width_m: 12.0,
            spacing_m: 2.0,
            shape: Shape::Stadium {
                straight_m: 100.0,
                radius_m: 30.0,
            },
        })
        .unwrap()
    }

    #[test]
    fn oval_length_matches_formula() {
        let t = oval();
        let expected = 2.0 * 100.0 + 2.0 * math::PI * 30.0;
        assert!(
            (t.length - expected).abs() / expected < 0.01,
            "uzunluk {} beklenen {}",
            t.length,
            expected
        );
    }

    #[test]
    fn center_points_project_onto_centerline() {
        let t = oval();
        for i in (0..t.num_segments()).step_by(7) {
            let p = t.center[i].add(t.tangent[i].scale(0.3));
            let pr = t.project(p, i, 3);
            assert!(pr.lateral.abs() < 0.05, "parça {i}: yanal {}", pr.lateral);
        }
    }

    #[test]
    fn walls_are_half_width_away() {
        let t = oval();
        for i in (0..t.num_segments()).step_by(5) {
            let pl = t.project(t.left[i], i, 3);
            let pr = t.project(t.right[i], i, 3);
            assert!((pl.lateral - 6.0).abs() < 0.2, "sol duvar {}", pl.lateral);
            assert!((pr.lateral + 6.0).abs() < 0.2, "sağ duvar {}", pr.lateral);
        }
    }

    #[test]
    fn ray_from_start_sees_side_walls() {
        let t = oval();
        let (p, h) = t.start_pose();
        let left = V2::new(math::cos(h + 0.5 * math::PI), math::sin(h + 0.5 * math::PI));
        let d = t.raycast(p, left, 40.0, 0, 25);
        assert!((d - 6.0).abs() < 0.2, "sol duvara uzaklık {d}");
    }

    #[test]
    fn spline_track_builds() {
        let t = Track::build(&TrackDef {
            format: TRACK_FORMAT.into(),
            name: "test_spline".into(),
            width_m: 10.0,
            spacing_m: 2.0,
            shape: Shape::Spline {
                points: vec![[0.0, 0.0], [60.0, 0.0], [80.0, 40.0], [30.0, 60.0], [-10.0, 30.0]],
                widths: None,
            },
        })
        .unwrap();
        assert!(t.length > 150.0);
        assert!((t.spacing - 2.0).abs() < 0.1);
    }

    #[test]
    fn variable_width_follows_control_points() {
        let t = Track::build(&TrackDef {
            format: TRACK_FORMAT.into(),
            name: "test_genis".into(),
            width_m: 10.0,
            spacing_m: 2.0,
            shape: Shape::Spline {
                points: vec![[0.0, 0.0], [60.0, 0.0], [80.0, 40.0], [30.0, 60.0], [-10.0, 30.0]],
                widths: Some(vec![30.0, 10.0, 10.0, 10.0, 10.0]),
            },
        })
        .unwrap();
        assert!((t.half_w[0] - 15.0).abs() < 0.01, "başlangıç {}", t.half_w[0]);
        let narrow = t.half_w.iter().cloned().fold(f32::INFINITY, f32::min);
        assert!((narrow - 5.0).abs() < 0.01);
    }
}
