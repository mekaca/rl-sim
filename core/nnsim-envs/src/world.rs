//! Pistteki nesneler: engeller (koni, bariyer, park etmiş araç) ve yaya geçitlerinde karşıya
//! geçen yayalar.
//!
//! Nesneler pist koordinatlarıyla tanımlanır: orta çizgi boyunca konum `s` (m) ve orta çizgiye
//! yanal uzaklık `d` (m, sürüş yönüne göre sol pozitif). Rastgele bölgeli engeller ve yayaların
//! zamanlaması her denemede bir tohumdan üretilir (`World::instance`): aynı tohum aynı dünyayı
//! verir. Evrimde bir nesildeki bütün arabalar aynı tohumu kullanır; karşılaştırma adil olur.

use crate::track::Track;
use nnsim_core::{math, Rng};
use nnsim_physics::geom::V2;
use serde::{Deserialize, Serialize};

#[derive(Deserialize, Serialize, Clone, Copy, Debug, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum ObstacleKind {
    Cone,
    /// Varil: koniden büyük, dairesel
    Barrel,
    Barrier,
    ParkedCar,
}

impl ObstacleKind {
    /// Yarı boyutlar: (yol boyunca, yola dik) m. Koni dairedir (yarıçap ilk değer).
    pub fn half_extents(self) -> (f32, f32) {
        match self {
            ObstacleKind::Cone => (0.3, 0.3),
            ObstacleKind::Barrel => (0.5, 0.5),
            ObstacleKind::Barrier => (0.3, 1.5),
            ObstacleKind::ParkedCar => (2.2, 0.95),
        }
    }

    /// Yükseklik (m): kamera görüntüsünde ne kadar yer kapladığı
    pub fn height(self) -> f32 {
        match self {
            ObstacleKind::Cone => 0.7,
            ObstacleKind::Barrel => 0.9,
            ObstacleKind::Barrier => 1.0,
            ObstacleKind::ParkedCar => 1.5,
        }
    }

    pub fn id(self) -> &'static str {
        match self {
            ObstacleKind::Cone => "cone",
            ObstacleKind::Barrel => "barrel",
            ObstacleKind::Barrier => "barrier",
            ObstacleKind::ParkedCar => "parked_car",
        }
    }
}

#[derive(Deserialize, Serialize, Clone, Copy, Debug)]
pub struct Zone {
    /// Orta çizgi boyunca aralık (m)
    pub s: [f32; 2],
    /// Yanal aralık (m)
    pub d: [f32; 2],
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct ObstacleDef {
    pub kind: ObstacleKind,
    /// Sabit konum (zone verilmediyse)
    #[serde(default)]
    pub s: f32,
    #[serde(default)]
    pub d: f32,
    /// Rastgele bölge: her denemede `count` engel bu aralıkta, birbirinden en az 3 m uzakta
    #[serde(default)]
    pub zone: Option<Zone>,
    /// Bölgedeki yanal konum rastgele olarak sağa ya da sola aynalanır (şerit kapatma: bariyer
    /// bazen sol, bazen sağ şeridi kapatır)
    #[serde(default)]
    pub mirror: bool,
    #[serde(default = "one")]
    pub count: u32,
}

fn one() -> u32 {
    1
}

fn default_first() -> [f32; 2] {
    [1.0, 6.0]
}

fn default_walk_speed() -> [f32; 2] {
    [1.0, 1.6]
}

#[derive(Deserialize, Serialize, Clone, Debug)]
pub struct CrosswalkDef {
    /// Geçidin orta çizgi boyunca konumu (m)
    pub s: f32,
    /// İlk yayanın çıkış zamanı aralığı (s)
    #[serde(default = "default_first")]
    pub first_s: [f32; 2],
    /// İki yayanın çıkışı arasındaki süre aralığı (s)
    pub gap_s: [f32; 2],
    /// Yürüme hızı aralığı (m/s)
    #[serde(default = "default_walk_speed")]
    pub speed: [f32; 2],
    /// Tepkili yaya: araba geçide yaklaşırken kaldırımın kenarındaki bir yaya, arabanın o anki
    /// hızıyla gelirse tam önüne çıkacağı anda yola adım atar (her yaklaşmada bir kez). Bu
    /// aralık [en az, en çok] uzaklık penceresidir (m, pist boyunca): araba daha uzaktayken yaya
    /// çıkmaz; araba en az uzaklığa kadar gelmişse (çok yavaş ya da duruyorsa) hemen çıkar.
    /// Verilmezse tepkili yaya yok.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub react_m: Option<[f32; 2]>,
    /// Tepkili yayanın her yaklaşmada çıkma olasılığı
    #[serde(default = "default_react_p")]
    pub react_p: f32,
    /// Yayanın arabanın önüne (çarpışma uzaklığına) arabadan kaç saniye önce varacağı (aralıktan
    /// seçilir). Yaya bu şeritte yaklaşık 2 sn kalır; 0,5–1,2 sn ile hızını ve şeridini koruyan
    /// araba, hızlansa da yavaşlasa da yayaya çarpar.
    #[serde(default = "default_react_lead")]
    pub react_lead_s: [f32; 2],
    /// Tepkili yayalar tek değil grup hâlinde çıkabilir (okul çıkışı): grup büyüklüğü aralığı.
    /// Grup peş peşe yürür; grubun ortası arabanın önüne gelecek şekilde çıkar.
    #[serde(default = "default_react_group")]
    pub react_group: [u32; 2],
    /// Gruptaki iki yaya arasındaki uzaklık (m)
    #[serde(default = "default_react_spacing")]
    pub react_spacing_m: f32,
    /// Tepkili yayaların hızı (m/s; koşan çocuklar için yüksek); verilmezse yürüme hızı
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub react_speed: Option<[f32; 2]>,
    /// Bekleyen çocuk: araba geçide bu kadar yaklaşınca (m) yaya kaldırımın kenarında belirip
    /// bekler; araba önüne çıkacağı ana gelince fırlar. Verilmezse yaya hemen yürüyerek çıkar.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub react_wait_m: Option<f32>,
}

fn default_react_group() -> [u32; 2] {
    [1, 1]
}

fn default_react_spacing() -> f32 {
    1.3
}

fn default_react_p() -> f32 {
    1.0
}

fn default_react_lead() -> [f32; 2] {
    [0.5, 1.2]
}

/// Tepkili yayanın bir yaklaşmadaki olayı. Aynı dünya tohumunda her araba aynı olayları görür
/// (aynı yandan, aynı hızla, aynı öncelikle); yaya her arabanın önüne kendi yaklaşmasında çıkar.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ReactEvent {
    /// Yaya arabanın şeridine arabadan bu kadar saniye önce varır
    pub lead_s: f32,
    /// Bu yaklaşmada yaya çıkıyor mu
    pub happens: bool,
    /// Sol kaldırımdan mı
    pub from_left: bool,
    pub speed: f32,
    /// Grup büyüklüğü (1: tek yaya)
    pub group: u32,
}

#[derive(Deserialize, Serialize, Clone, Debug, Default)]
pub struct WorldDef {
    #[serde(default)]
    pub obstacles: Vec<ObstacleDef>,
    #[serde(default)]
    pub crosswalks: Vec<CrosswalkDef>,
}

impl WorldDef {
    pub fn is_empty(&self) -> bool {
        self.obstacles.is_empty() && self.crosswalks.is_empty()
    }
}

/// Bir denemedeki somut engel
#[derive(Clone, Copy, Debug)]
pub struct Obstacle {
    pub kind: ObstacleKind,
    pub pos: V2,
    /// Yol boyunca birim yön
    pub along: V2,
    pub half_len: f32,
    pub half_wid: f32,
    /// Orta çizgi boyunca konumu (m)
    pub s: f32,
}

impl Obstacle {
    fn is_round(&self) -> bool {
        matches!(self.kind, ObstacleKind::Cone | ObstacleKind::Barrel)
    }

    /// Işının engele uzaklığı (`max`'tan yakınsa)
    pub fn raycast(&self, o: V2, d: V2) -> Option<f32> {
        if self.is_round() {
            return ray_circle(o, d, self.pos, self.half_len);
        }
        ray_box(o, d, self.pos, self.along, self.half_len, self.half_wid)
    }

    /// Arabadan görünen açı aralığı ve uzaklık: (en küçük açı, en büyük açı, uzaklık). Açılar
    /// arabanın burnuna göre (rad, sol pozitif); engel arkada kalıyorsa `None`.
    pub fn angular_extent(&self, p: V2, heading: V2) -> Option<(f32, f32, f32)> {
        let side = heading.perp_left();
        if self.is_round() {
            return circle_extent(p, heading, self.pos, self.half_len);
        }
        let ax = self.along.scale(self.half_len);
        let ay = self.along.perp_left().scale(self.half_wid);
        let mut lo = f32::INFINITY;
        let mut hi = f32::NEG_INFINITY;
        for (sx, sy) in [(1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)] {
            let q = self.pos.add(ax.scale(sx)).add(ay.scale(sy)).sub(p);
            let x = q.dot(heading);
            if x <= 0.05 {
                return None;
            }
            let a = math::atan2(q.dot(side), x);
            lo = lo.min(a);
            hi = hi.max(a);
        }
        Some((lo, hi, self.distance(p)))
    }

    /// Noktanın engel yüzeyine uzaklığı (içerdeyse 0)
    pub fn distance(&self, p: V2) -> f32 {
        let q = p.sub(self.pos);
        if self.is_round() {
            return (q.length() - self.half_len).max(0.0);
        }
        let x = q.dot(self.along).abs() - self.half_len;
        let y = q.dot(self.along.perp_left()).abs() - self.half_wid;
        let ox = x.max(0.0);
        let oy = y.max(0.0);
        math::sqrt(ox * ox + oy * oy)
    }
}

/// Karşıdan karşıya geçen bir yaya
#[derive(Clone, Copy, Debug)]
pub struct Walker {
    pub start: V2,
    /// Yürüme yönü (birim)
    pub dir: V2,
    pub speed: f32,
    /// Kaldırımdan çıkış ve karşı kaldırıma varış zamanı (s, denemenin başından)
    pub t0: f32,
    pub t1: f32,
    pub crosswalk: u16,
    /// Yürümeye başlamadan önce `start` noktasında bekleme süresi (s; kaldırımda bekleyen çocuk)
    pub wait: f32,
}

/// Yayanın çarpışma yarıçapı (m) ve boyu (m)
pub const WALKER_RADIUS: f32 = 0.35;
pub const WALKER_HEIGHT: f32 = 1.7;

impl Walker {
    /// `t` anındaki konumu; o anda geçmiyorsa `None`
    #[inline]
    pub fn pos_at(&self, t: f32) -> Option<V2> {
        if t < self.t0 || t > self.t1 {
            return None;
        }
        Some(self.start.add(self.dir.scale(self.speed * (t - self.t0 - self.wait).max(0.0))))
    }
}

/// Bir yaya geçidinin geometrisi
#[derive(Clone, Copy, Debug)]
pub struct Crosswalk {
    pub s: f32,
    pub center: V2,
    /// Yola dik birim yön (sol kaldırıma doğru)
    pub across: V2,
    /// Geçidin yolun ortasından kaldırımın ucuna kadarki uzunluğu (m)
    pub half_len: f32,
}

/// Bir denemenin somut nesneleri
#[derive(Clone, Debug, Default)]
pub struct WorldInstance {
    pub obstacles: Vec<Obstacle>,
    pub walkers: Vec<Walker>,
}

/// Seviye dünyası: tanım ve pistteki sabit geometri
pub struct World {
    pub def: WorldDef,
    pub crosswalks: Vec<Crosswalk>,
    /// Kaldırım genişliği (m): yayalar yolun kenarından bu kadar dışarıdan çıkar
    pub sidewalk_m: f32,
}

impl World {
    pub fn new(def: WorldDef, track: &Track) -> Result<World, String> {
        let sidewalk_m = 2.0;
        let mut crosswalks = Vec::with_capacity(def.crosswalks.len());
        for c in &def.crosswalks {
            if !(0.0..=track.length).contains(&c.s) {
                return Err(format!("yaya geçidi pistin dışında: s = {}", c.s));
            }
            if c.gap_s[0] <= 0.0 || c.gap_s[1] < c.gap_s[0] || c.speed[0] <= 0.0 || c.speed[1] < c.speed[0] {
                return Err("yaya geçidi aralıkları geçersiz".into());
            }
            if let Some(r) = c.react_m {
                if r[0] <= 0.0
                    || r[1] < r[0]
                    || !(0.0..=1.0).contains(&c.react_p)
                    || c.react_lead_s[1] < c.react_lead_s[0]
                    || c.react_group[0] == 0
                    || c.react_group[1] < c.react_group[0]
                    || c.react_spacing_m <= 0.0
                {
                    return Err("tepkili yaya aralıkları geçersiz".into());
                }
            }
            let (p, t, half) = track.pose_at(c.s);
            crosswalks.push(Crosswalk {
                s: c.s,
                center: p,
                across: t.perp_left(),
                half_len: half + sidewalk_m,
            });
        }
        for o in &def.obstacles {
            if let Some(z) = o.zone {
                if z.s[1] < z.s[0] || z.d[1] < z.d[0] {
                    return Err("engel bölgesi aralıkları geçersiz".into());
                }
            }
        }
        Ok(World {
            def,
            crosswalks,
            sidewalk_m,
        })
    }

    /// Bir denemenin nesnelerini üretir: aynı tohum aynı dünyayı verir.
    pub fn instance(&self, track: &Track, seed: u64, episode_s: f32) -> WorldInstance {
        let mut rng = Rng::derive(seed, 0x9e37_79b9);
        let mut inst = WorldInstance::default();
        for def in &self.def.obstacles {
            match def.zone {
                None => inst.obstacles.push(make_obstacle(track, def.kind, def.s, def.d)),
                Some(z) => {
                    let mut placed: Vec<V2> = Vec::new();
                    let mut tries = 0;
                    while placed.len() < def.count as usize && tries < 200 {
                        tries += 1;
                        let s = pick(&mut rng, z.s);
                        let mut d = pick(&mut rng, z.d);
                        if def.mirror && rng.uniform() < 0.5 {
                            d = -d;
                        }
                        let o = make_obstacle(track, def.kind, s, d);
                        if placed.iter().all(|p| p.sub(o.pos).length() >= 3.0) {
                            placed.push(o.pos);
                            inst.obstacles.push(o);
                        }
                    }
                }
            }
        }
        for (k, (def, cw)) in self.def.crosswalks.iter().zip(&self.crosswalks).enumerate() {
            let mut t = pick(&mut rng, def.first_s);
            while t < episode_s {
                let speed = pick(&mut rng, def.speed);
                let left_to_right = rng.uniform() < 0.5;
                let (start, dir) = if left_to_right {
                    (cw.center.add(cw.across.scale(cw.half_len)), cw.across.scale(-1.0))
                } else {
                    (cw.center.sub(cw.across.scale(cw.half_len)), cw.across)
                };
                let dur = 2.0 * cw.half_len / speed;
                inst.walkers.push(Walker {
                    start,
                    dir,
                    speed,
                    t0: t,
                    t1: t + dur,
                    crosswalk: k as u16,
                    wait: 0.0,
                });
                t += pick(&mut rng, def.gap_s);
            }
        }
        inst
    }
}

impl World {
    /// `c`. geçitteki `k`. yaklaşmanın tepkili yaya olayı (geçitte tepkili yaya yoksa `None`).
    /// `mixed`: arabanın dünya tohumu (`CarEnv` içindeki karışık tohum).
    pub fn react_event(&self, mixed: u64, c: usize, k: u32) -> Option<ReactEvent> {
        let def = self.def.crosswalks.get(c)?;
        def.react_m?;
        let key = mixed
            ^ (c as u64 + 1).wrapping_mul(0xA076_1D64_78BD_642F)
            ^ (k as u64 + 1).wrapping_mul(0xE703_7ED1_A0B4_28DB);
        let mut rng = Rng::derive(key, 0x7ea7);
        let lead_s = pick(&mut rng, def.react_lead_s);
        let happens = rng.uniform() < def.react_p;
        let from_left = rng.uniform() < 0.5;
        let speed = pick(&mut rng, def.react_speed.unwrap_or(def.speed));
        let [g0, g1] = def.react_group;
        let group = if g1 > g0 { g0 + ((rng.uniform() * (g1 - g0 + 1) as f32) as u32).min(g1 - g0) } else { g0 };
        Some(ReactEvent {
            lead_s,
            happens,
            from_left,
            speed,
            group,
        })
    }

    /// Tepkili yaya (ya da grup): ilki `t` anında kaldırımın kenarından yola çıkar, karşı
    /// kaldırıma yürür; grubun diğerleri aynı yerden aralıklı olarak peşinden gelir. `standing`
    /// doğruysa yayalar kaldırımın kenarında belirip bekler (`start_walking` yürütür).
    pub fn react_walkers(&self, c: usize, ev: &ReactEvent, t: f32, standing: bool) -> Vec<Walker> {
        let cw = &self.crosswalks[c];
        let road = cw.half_len - self.sidewalk_m;
        let edge = road + 0.3;
        let (start, dir) = if ev.from_left {
            (cw.center.add(cw.across.scale(edge)), cw.across.scale(-1.0))
        } else {
            (cw.center.sub(cw.across.scale(edge)), cw.across)
        };
        let dist = edge + road + self.sidewalk_m;
        let spacing = self.def.crosswalks[c].react_spacing_m;
        let side = cw.across.perp_left();
        (0..ev.group.max(1))
            .map(|j| {
                if standing {
                    // Kaldırımın kenarında, geçit boyunca yan yana bekler
                    let off = (j as f32 - 0.5 * (ev.group.max(1) - 1) as f32) * 0.8;
                    Walker {
                        start: start.add(side.scale(off)),
                        dir,
                        speed: ev.speed,
                        t0: t,
                        t1: f32::INFINITY,
                        crosswalk: c as u16,
                        wait: f32::INFINITY,
                    }
                } else {
                    let t0 = t + j as f32 * spacing / ev.speed;
                    Walker {
                        start,
                        dir,
                        speed: ev.speed,
                        t0,
                        t1: t0 + dist / ev.speed,
                        crosswalk: c as u16,
                        wait: 0.0,
                    }
                }
            })
            .collect()
    }

    /// Kaldırımda bekleyen yayaları `t` anında yürütür (grubun diğerleri aralıklı peşinden).
    pub fn start_walking(&self, c: usize, walkers: &mut [Walker], t: f32) {
        let cw = &self.crosswalks[c];
        let road = cw.half_len - self.sidewalk_m;
        let dist = 2.0 * road + 0.3 + self.sidewalk_m;
        let spacing = self.def.crosswalks[c].react_spacing_m;
        for (j, w) in walkers.iter_mut().enumerate() {
            w.wait = (t - w.t0) + j as f32 * spacing / w.speed;
            w.t1 = w.t0 + w.wait + dist / w.speed;
        }
    }
}

/// [alt, üst] aralığından tekdüze seçim; sınırlar eşitse alt sınır
fn pick(rng: &mut Rng, r: [f32; 2]) -> f32 {
    if r[1] > r[0] {
        rng.range(r[0], r[1])
    } else {
        r[0]
    }
}

fn make_obstacle(track: &Track, kind: ObstacleKind, s: f32, d: f32) -> Obstacle {
    let (p, t, _) = track.pose_at(s);
    let (hl, hw) = kind.half_extents();
    Obstacle {
        kind,
        pos: p.add(t.perp_left().scale(d)),
        along: t,
        half_len: hl,
        half_wid: hw,
        s,
    }
}

/// Dairenin arabadan görünen açı aralığı ve yüzeyine uzaklığı (arkada kalıyorsa `None`)
pub fn circle_extent(p: V2, heading: V2, c: V2, r: f32) -> Option<(f32, f32, f32)> {
    let q = c.sub(p);
    let x = q.dot(heading);
    let dist = q.length();
    if x <= 0.0 || dist <= r {
        return None;
    }
    let a = math::atan2(q.dot(heading.perp_left()), x);
    let s = (r / dist).min(1.0);
    let half = math::atan2(s, math::sqrt(1.0 - s * s));
    Some((a - half, a + half, dist - r))
}

/// Işın–daire kesişimi: ışın `o + t·d` (`d` birim), daire `c` merkezli `r` yarıçaplı.
#[inline]
pub fn ray_circle(o: V2, d: V2, c: V2, r: f32) -> Option<f32> {
    let oc = o.sub(c);
    let b = oc.dot(d);
    let cc = oc.dot(oc) - r * r;
    if cc <= 0.0 {
        return Some(0.0);
    }
    let disc = b * b - cc;
    if disc < 0.0 || b > 0.0 {
        return None;
    }
    let t = -b - math::sqrt(disc);
    (t >= 0.0).then_some(t)
}

/// Işın–dönük dikdörtgen kesişimi (dilim yöntemi). `along` dikdörtgenin uzun eksenidir.
#[inline]
pub fn ray_box(o: V2, d: V2, c: V2, along: V2, half_len: f32, half_wid: f32) -> Option<f32> {
    let side = along.perp_left();
    let q = o.sub(c);
    let (ox, oy) = (q.dot(along), q.dot(side));
    let (dx, dy) = (d.dot(along), d.dot(side));
    let mut t_min = 0.0f32;
    let mut t_max = f32::INFINITY;
    for (oc, dc, h) in [(ox, dx, half_len), (oy, dy, half_wid)] {
        if dc.abs() < 1e-9 {
            if oc.abs() > h {
                return None;
            }
        } else {
            let mut t1 = (-h - oc) / dc;
            let mut t2 = (h - oc) / dc;
            if t1 > t2 {
                std::mem::swap(&mut t1, &mut t2);
            }
            t_min = t_min.max(t1);
            t_max = t_max.min(t2);
            if t_min > t_max {
                return None;
            }
        }
    }
    Some(t_min)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::track::{Shape, TrackDef, TRACK_FORMAT};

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
    fn rays_hit_circles_and_boxes() {
        let o = V2::new(0.0, 0.0);
        let d = V2::new(1.0, 0.0);
        let t = ray_circle(o, d, V2::new(10.0, 0.2), 0.5).unwrap();
        assert!((t - 9.54).abs() < 0.05, "{t}");
        assert!(ray_circle(o, d, V2::new(10.0, 2.0), 0.5).is_none());
        assert!(ray_circle(o, d, V2::new(-10.0, 0.0), 0.5).is_none());
        let t = ray_box(o, d, V2::new(10.0, 0.0), V2::new(0.0, 1.0), 1.5, 0.3).unwrap();
        assert!((t - 9.7).abs() < 1e-4, "{t}");
        assert!(ray_box(o, d, V2::new(10.0, 3.0), V2::new(0.0, 1.0), 1.5, 0.3).is_none());
    }

    #[test]
    fn same_seed_same_world_different_seed_different_world() {
        let track = oval();
        let def: WorldDef = serde_json::from_str(
            r#"{"obstacles":[{"kind":"cone","zone":{"s":[20,80],"d":[-3,3]},"count":4},
                             {"kind":"barrier","s":150,"d":2}],
                "crosswalks":[{"s":60,"gap_s":[5,9]}]}"#,
        )
        .unwrap();
        let w = World::new(def, &track).unwrap();
        let a = w.instance(&track, 7, 60.0);
        let b = w.instance(&track, 7, 60.0);
        let c = w.instance(&track, 8, 60.0);
        assert_eq!(a.obstacles.len(), 5);
        assert!(!a.walkers.is_empty());
        assert_eq!(a.obstacles[0].pos, b.obstacles[0].pos);
        assert_eq!(a.walkers[0].t0, b.walkers[0].t0);
        assert_ne!(a.obstacles[0].pos, c.obstacles[0].pos);
        // Koniler birbirinden en az 3 m uzakta
        for i in 0..4 {
            for j in i + 1..4 {
                assert!(a.obstacles[i].pos.sub(a.obstacles[j].pos).length() >= 3.0);
            }
        }
    }

    #[test]
    fn walker_crosses_the_road() {
        let track = oval();
        let def: WorldDef =
            serde_json::from_str(r#"{"crosswalks":[{"s":50,"first_s":[2,2],"gap_s":[100,100],"speed":[1.2,1.2]}]}"#)
                .unwrap();
        let w = World::new(def, &track).unwrap();
        let inst = w.instance(&track, 1, 60.0);
        let wk = inst.walkers[0];
        assert!(wk.pos_at(1.0).is_none());
        let mid = wk.pos_at(0.5 * (wk.t0 + wk.t1)).unwrap();
        // Ortada orta çizginin üstünde
        let pr = track.project(mid, 0, track.num_segments() / 2);
        assert!(pr.lateral.abs() < 0.2, "yanal {}", pr.lateral);
        assert!((pr.s - 50.0).abs() < 0.5);
        // Kaldırımdan kaldırıma: 2 × (6 + 2) m, 1,2 m/s
        assert!(((wk.t1 - wk.t0) - 16.0 / 1.2).abs() < 1e-3);
    }
}
