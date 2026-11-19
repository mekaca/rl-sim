//! Nesil hayaletleri: her neslin en iyi arabasının yörüngesini pist üzerine çizen SVG.
//! Godot kabuğu gelene kadar öğrenmeyi görmenin en hızlı yolu.

use nnsim_envs::Track;
use std::fmt::Write as _;
use std::path::Path;

pub struct Ghost {
    pub gen: u32,
    pub xs: Vec<f32>,
    pub ys: Vec<f32>,
    /// Bu deneme bir tam turu tamamladı mı
    pub lap: bool,
}

/// Erken nesiller soğuk ve soluk, geç nesiller sıcak ve parlak.
fn color(frac: f32) -> String {
    const STOPS: [(f32, f32, f32); 4] = [
        (100.0, 116.0, 139.0), // arduvaz
        (56.0, 189.0, 248.0),  // gök mavisi
        (250.0, 204.0, 21.0),  // sarı
        (249.0, 115.0, 22.0),  // turuncu
    ];
    let f = frac.clamp(0.0, 1.0) * (STOPS.len() - 1) as f32;
    let i = (f.floor() as usize).min(STOPS.len() - 2);
    let u = f - i as f32;
    let (a, b) = (STOPS[i], STOPS[i + 1]);
    format!(
        "rgb({:.0},{:.0},{:.0})",
        a.0 + (b.0 - a.0) * u,
        a.1 + (b.1 - a.1) * u,
        a.2 + (b.2 - a.2) * u
    )
}

fn esc(s: &str) -> String {
    s.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;")
}

pub fn write_ghosts(
    path: &Path,
    track: &Track,
    ghosts: &[Ghost],
    first_lap_gen: Option<u32>,
    title: &str,
    subtitle: &str,
) -> Result<(), String> {
    let (minx, miny, maxx, maxy) = track.bounds();
    let margin = 10.0f32;
    let width = 1000.0f32;
    let scale = width / (maxx - minx + 2.0 * margin);
    let map_h = (maxy - miny + 2.0 * margin) * scale;
    let header = 86.0f32;
    let per_row = 4usize;
    let rows = ghosts.len().div_ceil(per_row).max(1);
    let legend_h = 24.0 + 24.0 * rows as f32;
    let height = header + map_h + legend_h;
    let tx = |x: f32| (x - minx + margin) * scale;
    let ty = |y: f32| header + (maxy - y + margin) * scale;
    let pts = |xs: &mut dyn Iterator<Item = (f32, f32)>| {
        let mut s = String::new();
        for (x, y) in xs {
            let _ = write!(s, "{:.1},{:.1} ", tx(x), ty(y));
        }
        s
    };

    let mut s = String::new();
    let _ = writeln!(
        s,
        r#"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:.0} {h:.0}" width="{w:.0}" height="{h:.0}" font-family="Inter, -apple-system, 'Segoe UI', sans-serif">"#,
        w = width,
        h = height
    );
    let _ = writeln!(s, r##"<rect width="100%" height="100%" fill="#0F172A"/>"##);
    let _ = writeln!(
        s,
        r##"<text x="24" y="38" fill="#F8FAFC" font-size="22" font-weight="700">{}</text>"##,
        esc(title)
    );
    let _ = writeln!(
        s,
        r##"<text x="24" y="64" fill="#94A3B8" font-size="13.5">{}</text>"##,
        esc(subtitle)
    );

    // Pist yüzeyi: iki duvar çizgisi arasındaki halka
    let mut d = String::new();
    for wall in [&track.left, &track.right] {
        for (k, p) in wall.iter().enumerate() {
            let _ = write!(d, "{}{:.1},{:.1} ", if k == 0 { "M" } else { "L" }, tx(p.x), ty(p.y));
        }
        d.push_str("Z ");
    }
    let _ = writeln!(
        s,
        r##"<path d="{d}" fill="#1E293B" fill-rule="evenodd" stroke="#CBD5E1" stroke-width="2" stroke-linejoin="round"/>"##
    );
    let _ = writeln!(
        s,
        r##"<polygon points="{}" fill="none" stroke="#334155" stroke-width="1.2" stroke-dasharray="6 6"/>"##,
        pts(&mut track.center.iter().map(|p| (p.x, p.y)))
    );
    // Başlangıç çizgisi
    let (l0, r0) = (track.left[0], track.right[0]);
    let _ = writeln!(
        s,
        r##"<line x1="{:.1}" y1="{:.1}" x2="{:.1}" y2="{:.1}" stroke="#F8FAFC" stroke-width="3"/>"##,
        tx(l0.x),
        ty(l0.y),
        tx(r0.x),
        ty(r0.y)
    );

    // Hayaletler
    let n = ghosts.len().max(2) - 1;
    for (k, g) in ghosts.iter().enumerate() {
        let frac = k as f32 / n as f32;
        let c = color(frac);
        let last = k + 1 == ghosts.len();
        let width = if last { 3.4 } else { 1.4 + 1.2 * frac };
        let opacity = if last { 1.0 } else { 0.45 + 0.45 * frac };
        let _ = writeln!(
            s,
            r#"<polyline points="{}" fill="none" stroke="{c}" stroke-width="{width:.1}" stroke-opacity="{opacity:.2}" stroke-linejoin="round" stroke-linecap="round"/>"#,
            pts(&mut g.xs.iter().copied().zip(g.ys.iter().copied()))
        );
        if !g.lap {
            if let (Some(&x), Some(&y)) = (g.xs.last(), g.ys.last()) {
                let _ = writeln!(
                    s,
                    r#"<circle cx="{:.1}" cy="{:.1}" r="3.5" fill="{c}" fill-opacity="{opacity:.2}"/>"#,
                    tx(x),
                    ty(y)
                );
            }
        }
    }

    // Açıklama
    let ly = header + map_h + 10.0;
    for (k, g) in ghosts.iter().enumerate() {
        let frac = k as f32 / n as f32;
        let col = (k % per_row) as f32;
        let row = (k / per_row) as f32;
        let x = 24.0 + col * 240.0;
        let y = ly + 18.0 + row * 24.0;
        let mut label = format!("Nesil {}", g.gen);
        if Some(g.gen) == first_lap_gen {
            label.push_str(" · ilk tam tur");
        } else if !g.lap {
            label.push_str(" · çarptı ya da takıldı");
        }
        let _ = writeln!(
            s,
            r#"<line x1="{x:.0}" y1="{:.0}" x2="{:.0}" y2="{:.0}" stroke="{}" stroke-width="4" stroke-linecap="round"/>"#,
            y - 4.0,
            x + 22.0,
            y - 4.0,
            color(frac)
        );
        let _ = writeln!(
            s,
            r##"<text x="{:.0}" y="{:.0}" fill="#CBD5E1" font-size="13">{}</text>"##,
            x + 30.0,
            y,
            esc(&label)
        );
    }
    s.push_str("</svg>\n");

    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir).map_err(|e| e.to_string())?;
    }
    std::fs::write(path, s).map_err(|e| format!("{}: {e}", path.display()))
}

/// Seviye haritası: pist, başlangıç, yaya geçitleri, engeller ve isteğe bağlı sürüş yolları.
pub fn write_level_map(
    path: &Path,
    track: &Track,
    world: Option<(&nnsim_envs::World, &nnsim_envs::WorldInstance)>,
    trails: &[(Vec<f32>, Vec<f32>, &str)],
    title: &str,
) -> Result<(), String> {
    let (minx, miny, maxx, maxy) = track.bounds();
    let margin = 12.0f32;
    let width = 900.0f32;
    let scale = width / (maxx - minx + 2.0 * margin);
    let header = 40.0f32;
    let height = header + (maxy - miny + 2.0 * margin) * scale;
    let tx = |x: f32| (x - minx + margin) * scale;
    let ty = |y: f32| header + (maxy - y + margin) * scale;
    let mut s = String::new();
    let _ = writeln!(
        s,
        r##"<svg xmlns="http://www.w3.org/2000/svg" width="{width:.0}" height="{height:.0}" viewBox="0 0 {width:.0} {height:.0}" font-family="sans-serif"><rect width="100%" height="100%" fill="#0f1720"/>"##
    );
    let _ = writeln!(s, r##"<text x="12" y="26" fill="#e7edf4" font-size="18">{}</text>"##, esc(title));
    let poly = |pts: &[nnsim_physics::geom::V2]| -> String {
        pts.iter().map(|p| format!("{:.1},{:.1}", tx(p.x), ty(p.y))).collect::<Vec<_>>().join(" ")
    };
    let _ = writeln!(s, r##"<polygon points="{}" fill="#2a3542" stroke="none"/>"##, poly(&track.left));
    let _ = writeln!(s, r##"<polygon points="{}" fill="#0f1720" stroke="none"/>"##, poly(&track.right));
    let _ = writeln!(s, r##"<polygon points="{}" fill="none" stroke="#94a3b8" stroke-width="1.5"/>"##, poly(&track.left));
    let _ = writeln!(s, r##"<polygon points="{}" fill="none" stroke="#94a3b8" stroke-width="1.5"/>"##, poly(&track.right));
    let (p0, h0) = track.start_pose();
    let _ = writeln!(s, r##"<circle cx="{:.1}" cy="{:.1}" r="5" fill="#fb923c"/>"##, tx(p0.x), ty(p0.y));
    let _ = writeln!(
        s,
        r##"<line x1="{:.1}" y1="{:.1}" x2="{:.1}" y2="{:.1}" stroke="#fb923c" stroke-width="2"/>"##,
        tx(p0.x),
        ty(p0.y),
        tx(p0.x + 12.0 * h0.cos()),
        ty(p0.y + 12.0 * h0.sin())
    );
    if let Some((w, inst)) = world {
        for c in &w.crosswalks {
            let a = c.center.add(c.across.scale(c.half_len));
            let b = c.center.sub(c.across.scale(c.half_len));
            let _ = writeln!(
                s,
                r##"<line x1="{:.1}" y1="{:.1}" x2="{:.1}" y2="{:.1}" stroke="#e7edf4" stroke-width="5" stroke-dasharray="3 3"/>"##,
                tx(a.x), ty(a.y), tx(b.x), ty(b.y)
            );
        }
        for o in &inst.obstacles {
            let color = match o.kind {
                nnsim_envs::ObstacleKind::Cone => "#fbbf24",
                nnsim_envs::ObstacleKind::Barrel => "#fb7185",
                nnsim_envs::ObstacleKind::Barrier => "#f87171",
                nnsim_envs::ObstacleKind::ParkedCar => "#a78bfa",
            };
            let r = (o.half_len.max(o.half_wid) * scale).max(2.5);
            let _ = writeln!(s, r##"<circle cx="{:.1}" cy="{:.1}" r="{r:.1}" fill="{color}"/>"##, tx(o.pos.x), ty(o.pos.y));
        }
    }
    for (xs, ys, color) in trails {
        let pts: Vec<String> = xs.iter().zip(ys).map(|(x, y)| format!("{:.1},{:.1}", tx(*x), ty(*y))).collect();
        let _ = writeln!(s, r##"<polyline points="{}" fill="none" stroke="{color}" stroke-width="2"/>"##, pts.join(" "));
    }
    s.push_str("</svg>\n");
    std::fs::write(path, s).map_err(|e| format!("{}: {e}", path.display()))
}
