//! Araba ortamı: N araba aynı pistte, birbirini görmeden (çarpışma yok) sürer.
//!
//! İki gözlem biçimi var:
//! - **Eski biçim** (`heading_obs = true`, ilk kilometre taşlarının ölçümleri): ışın uzaklıkları
//!   (menzile bölünmüş), hız (son hıza bölünmüş), pist yönüne göre yön hatası (π'ye bölünmüş).
//! - **Akademi biçimi** (`heading_obs = false`): araba pisti bilmez, yalnızca sensörleriyle
//!   görür: LIDAR ışınları (isteğe bağlı gürültüyle), kamera (`camera`: her sütunda en yakın
//!   nesnenin uzaklığı ve türü) ve kendi hızı.
//! Eylem (ajan başına 2 değer): direksiyon ve gaz/fren, [-1, 1].
//!
//! İsteğe bağlı dünya (`World`): engeller ve yaya geçitlerinde karşıya geçen yayalar. LIDAR
//! onları da görür ama ne olduklarını bilmez; kamera türlerini ayırt eder. Engele ya da yayaya
//! çarpan araba o denemeyi bitirir.
//!
//! Pist, `gates_per_lap` adet eşit aralıklı kapıya bölünür. Kapı geçişleri hem ileri hem geri
//! yönde sayılır; "kontrol noktası" ödüllerinin istismar edilebilmesi bilerek böyle bırakıldı.

use crate::track::Track;
use crate::world::{World, WorldInstance, WALKER_RADIUS};
use nnsim_core::{math, BatchEnv, EnvSpec, FieldTable, RenderFrame, Rng, StateHasher};
use nnsim_physics::car::{step_car, CarParams, CarState};
use nnsim_physics::geom::V2;
use std::sync::Arc;

#[derive(Clone, Debug)]
pub struct CarEnvConfig {
    /// Sabit zaman adımı (s)
    pub dt: f32,
    /// Bir denemenin en uzun süresi (s)
    pub episode_s: f32,
    /// Mesafe ışını sayısı
    pub rays: usize,
    /// Işınların toplam görüş açısı (derece)
    pub fov_deg: f32,
    /// Işın menzili (m)
    pub ray_range_m: f32,
    /// "Takıldı" kuralı: `stuck_window_s` saniyede `stuck_min_progress_m`'den az ilerleyen biter
    pub stuck_enabled: bool,
    pub stuck_window_s: f32,
    pub stuck_min_progress_m: f32,
    /// "Ters yön" kuralı: `wrong_way_m`'den fazla geri giden biter
    pub wrong_way_enabled: bool,
    pub wrong_way_m: f32,
    /// Tur başına kapı (kontrol noktası) sayısı
    pub gates_per_lap: usize,
    pub car: CarParams,
    /// Gözleme pistin yönüne göre yön hatası girsin mi (eski ölçümler için; akademide kapalı:
    /// araba pisti bilmez)
    pub heading_obs: bool,
    /// LIDAR ölçüm gürültüsü (m, standart sapma); 0 = gürültüsüz
    pub ray_noise_m: f32,
    /// Kamera ve görüntü işleme; `None` = kamera yok
    pub camera: Option<CameraConfig>,
    /// Dünyanın (engeller, yayalar) tohumu. Ajanın sıfırlama tohumuyla karıştırılır; evrimde her
    /// nesil kendi tohumunu verir, nesildeki bütün arabalar aynı dünyayı görür.
    pub world_seed: u64,
    /// Yaya güvenliği kuralı: (uzaklık m, hız m/s). Bir yayaya bu uzaklıktan yakınken bu hızdan
    /// hızlı giden araba "yayayı tehlikeye attı" sayılır ve denemesi biter. Koninin yanından hızlı
    /// geçmek serbesttir; LIDAR ikisini ayıramadığı için kamera gerekir.
    pub pedestrian_safety: Option<(f32, f32)>,
}

/// Kamera: önündeki dünyayı düşük çözünürlüklü görür. Görüntü işleme iki şey üretir: her sütunda
/// en yakın nesnenin türü ve uzaklığı (ekrandaki görüntü için) ve tespit edilen en yakın
/// `objects` nesnenin listesi (beyne giden: tür, uzaklık, açı). Bir nesne görüntüde en az yarım
/// piksel kaplıyorsa tespit edilir; düşük çözünürlükte küçük ve uzak nesneler kaçar.
#[derive(Clone, Debug, PartialEq)]
pub struct CameraConfig {
    /// Sütun sayısı (beyne giden: sütun başına 2 değer)
    pub columns: usize,
    /// Satır sayısı (yalnızca görüntü için)
    pub rows: usize,
    /// Görüş açısı (derece)
    pub fov_deg: f32,
    /// Menzil (m)
    pub range_m: f32,
    /// Beyne giden nesne sayısı (en yakınlar)
    pub objects: usize,
}

/// Kameranın beyne verdiği nesne başına değer: uzaklık, açı, yaya mı, engel mi
pub const CAM_OBJECT_VALUES: usize = 4;

impl CameraConfig {
    /// Hazır çözünürlükler: 16 × 6, 24 × 8, 32 × 12
    pub fn with_columns(columns: usize) -> Self {
        let rows = match columns {
            0..=16 => 6,
            17..=24 => 8,
            _ => 12,
        };
        CameraConfig {
            columns,
            rows,
            fov_deg: 70.0,
            range_m: 25.0,
            objects: 3,
        }
    }
}

/// Kamera sınıfları
pub const CAM_NONE: u8 = 0;
pub const CAM_EDGE: u8 = 1;
pub const CAM_OBSTACLE: u8 = 2;
pub const CAM_PEDESTRIAN: u8 = 3;

/// Arabanın çarpışma biçimi: gövde ekseninde ±`CAR_CIRCLE_OFFSET` m'deki iki daire
const CAR_CIRCLE_OFFSET: f32 = 1.25;
const CAR_CIRCLE_RADIUS: f32 = 0.95;

impl Default for CarEnvConfig {
    fn default() -> Self {
        CarEnvConfig {
            dt: 1.0 / 30.0,
            episode_s: 60.0,
            rays: 9,
            fov_deg: 180.0,
            ray_range_m: 40.0,
            stuck_enabled: true,
            stuck_window_s: 3.0,
            stuck_min_progress_m: 2.0,
            wrong_way_enabled: true,
            wrong_way_m: 20.0,
            gates_per_lap: 16,
            car: CarParams::default(),
            heading_obs: true,
            ray_noise_m: 0.0,
            camera: None,
            world_seed: 0,
            pedestrian_safety: None,
        }
    }
}

/// Bir ajanın denemesinin neden bittiği
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum EndReason {
    Running,
    /// Duvara çarptı
    Crash,
    /// İlerlemiyor
    Stuck,
    /// Süre doldu
    Timeout,
    /// Ters yönde gidiyor
    WrongWay,
    /// Ödül programı bitirdi (`end_episode()`)
    Program,
    /// Engele (koni, bariyer, park etmiş araç) çarptı
    HitObstacle,
    /// Yayaya çarptı
    HitPedestrian,
    /// Yayanın yakınından hızlı geçti (yaya güvenliği kuralı)
    PedestrianDanger,
}

impl EndReason {
    /// `end_reason` alanındaki sayısal kod (deneme sürerken 0)
    pub fn code(self) -> f32 {
        match self {
            EndReason::Running => 0.0,
            EndReason::Crash => 1.0,
            EndReason::Stuck => 2.0,
            EndReason::Timeout => 3.0,
            EndReason::WrongWay => 4.0,
            EndReason::Program => 5.0,
            EndReason::HitObstacle => 6.0,
            EndReason::HitPedestrian => 7.0,
            EndReason::PedestrianDanger => 8.0,
        }
    }

    pub fn from_code(c: f32) -> EndReason {
        match c.round() as i32 {
            1 => EndReason::Crash,
            2 => EndReason::Stuck,
            3 => EndReason::Timeout,
            4 => EndReason::WrongWay,
            5 => EndReason::Program,
            6 => EndReason::HitObstacle,
            7 => EndReason::HitPedestrian,
            8 => EndReason::PedestrianDanger,
            _ => EndReason::Running,
        }
    }

    pub fn label(self) -> &'static str {
        match self {
            EndReason::Running => "sürüyor",
            EndReason::Crash => "çarptı",
            EndReason::Stuck => "takıldı",
            EndReason::Timeout => "süre doldu",
            EndReason::WrongWay => "ters yön",
            EndReason::Program => "ödül programı bitirdi",
            EndReason::HitObstacle => "engele çarptı",
            EndReason::HitPedestrian => "yayaya çarptı",
            EndReason::PedestrianDanger => "yayayı tehlikeye attı",
        }
    }

    pub fn id(self) -> &'static str {
        match self {
            EndReason::Running => "running",
            EndReason::Crash => "wall",
            EndReason::Stuck => "stuck",
            EndReason::Timeout => "timeout",
            EndReason::WrongWay => "wrong_way",
            EndReason::Program => "program",
            EndReason::HitObstacle => "obstacle",
            EndReason::HitPedestrian => "pedestrian",
            EndReason::PedestrianDanger => "pedestrian_danger",
        }
    }
}

/// Ödül programlarına açılan alanların dizinleri
struct FieldIdx {
    forward_velocity: usize,
    rays: usize,
    wall_contact: usize,
    checkpoint_progress: usize,
    lap_completed: usize,
    progress: usize,
    lateral_offset: usize,
    heading_error: usize,
    max_speed: usize,
    lap_time: usize,
    gate_crossed: usize,
    gate_forward: usize,
    gate_crossings: usize,
    yaw_rate: usize,
    time_alive: usize,
    dt: usize,
    pedestrian_hit: usize,
    obstacle_hit: usize,
    end_reason: usize,
    nearest_pedestrian_m: usize,
    pedestrian_ahead: usize,
    speed_near_pedestrian: usize,
    stopped_time: usize,
}

pub struct CarEnv {
    spec: EnvSpec,
    cfg: CarEnvConfig,
    track: Arc<Track>,
    n: usize,
    car: Vec<CarState>,
    seg: Vec<usize>,
    s_prev: Vec<f32>,
    progress: Vec<f32>,
    mark: Vec<f32>,
    alive: Vec<bool>,
    reason: Vec<EndReason>,
    ended_now: Vec<bool>,
    t_step: Vec<u32>,
    lap_time: Vec<f32>,
    gate_crossings: Vec<u32>,
    ray_dist: Vec<f32>,
    /// Gözleme giden (gürültülü) ışın uzaklıkları
    ray_obs: Vec<f32>,
    heading_err: Vec<f32>,
    lateral: Vec<f32>,
    ray_angles: Vec<f32>,
    window: usize,
    episode_steps: u32,
    stuck_steps: u32,
    gate_len: f32,
    top_speed: f32,
    steps: u64,
    fields: FieldTable,
    f: FieldIdx,
    world: Option<Arc<World>>,
    inst: Vec<WorldInstance>,
    rng: Vec<Rng>,
    /// Kamera: ajan × sütun
    cam_dist: Vec<f32>,
    cam_class: Vec<u8>,
    /// Kameranın tespit ettiği en yakın nesneler: ajan × nesne × (uzaklık m, açı rad, sınıf)
    cam_objs: Vec<(f32, f32, u8)>,
    cam_angles: Vec<f32>,
    cam_window: usize,
    stopped_s: Vec<f32>,
    /// Sensörlerin denediği yakın nesneler (geçici)
    near_obs: Vec<u16>,
    near_walk: Vec<V2>,
    /// Arabanın dünya tohumu (tepkili yaya olayları bundan türer)
    mixed: Vec<u64>,
    /// Tepkili yaya: ajan × geçit: durum (0 bitti, 1 kurulu, 2 kaldırımda bekliyor), kaçıncı
    /// yaklaşma, bekleyen grubun dünyadaki ilk yaya dizini ve yaya sayısı
    react_state: Vec<u8>,
    react_count: Vec<u32>,
    react_first: Vec<u32>,
    react_len: Vec<u8>,
    n_cw: usize,
}

impl CarEnv {
    pub fn new(track: Arc<Track>, cfg: CarEnvConfig, n: usize) -> Self {
        Self::with_world(track, None, cfg, n)
    }

    /// Engelli ve yayalı dünya ile
    pub fn with_world(track: Arc<Track>, world: Option<Arc<World>>, cfg: CarEnvConfig, n: usize) -> Self {
        assert!(n > 0 && cfg.rays > 0 && cfg.gates_per_lap > 0);
        let r = cfg.rays;
        let n_cw = world.as_ref().map_or(0, |w| if w.def.crosswalks.iter().any(|c| c.react_m.is_some()) { w.crosswalks.len() } else { 0 });
        let mut fields = FieldTable::new(n);
        let f = FieldIdx {
            forward_velocity: fields.define("forward_velocity", 1),
            rays: fields.define("rays", r),
            wall_contact: fields.define("wall_contact", 1),
            checkpoint_progress: fields.define("checkpoint_progress", 1),
            lap_completed: fields.define("lap_completed", 1),
            progress: fields.define("progress", 1),
            lateral_offset: fields.define("lateral_offset", 1),
            heading_error: fields.define("heading_error", 1),
            max_speed: fields.define("max_speed", 1),
            lap_time: fields.define("lap_time", 1),
            gate_crossed: fields.define("gate_crossed", 1),
            gate_forward: fields.define("gate_forward", 1),
            gate_crossings: fields.define("gate_crossings", 1),
            yaw_rate: fields.define("yaw_rate", 1),
            time_alive: fields.define("time_alive", 1),
            dt: fields.define("dt", 1),
            pedestrian_hit: fields.define("pedestrian_hit", 1),
            obstacle_hit: fields.define("obstacle_hit", 1),
            end_reason: fields.define("end_reason", 1),
            nearest_pedestrian_m: fields.define("nearest_pedestrian_m", 1),
            pedestrian_ahead: fields.define("pedestrian_ahead", 1),
            speed_near_pedestrian: fields.define("speed_near_pedestrian", 1),
            stopped_time: fields.define("stopped_time", 1),
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let fov = cfg.fov_deg.to_radians();
        let ray_angles = if r == 1 {
            vec![0.0]
        } else {
            (0..r)
                .map(|k| -0.5 * fov + fov * k as f32 / (r - 1) as f32)
                .collect()
        };
        let window = (cfg.ray_range_m / track.spacing).ceil() as usize + 3;
        let cam_objects = cfg.camera.as_ref().map_or(0, |c| c.objects);
        let (cols, cam_angles, cam_window) = match &cfg.camera {
            Some(c) => {
                let fov = c.fov_deg.to_radians();
                let a: Vec<f32> = (0..c.columns)
                    .map(|k| 0.5 * fov - fov * (k as f32 + 0.5) / c.columns as f32)
                    .collect();
                (c.columns, a, (c.range_m / track.spacing).ceil() as usize + 3)
            }
            None => (0, Vec::new(), 0),
        };
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let stuck_steps = ((cfg.stuck_window_s / cfg.dt).round() as u32).max(1);
        let gate_len = track.length / cfg.gates_per_lap as f32;
        let top_speed = cfg.car.top_speed();
        let _ = cols;
        let obs_dim = if cfg.heading_obs { r + 2 } else { r + CAM_OBJECT_VALUES * cam_objects + 1 };
        let spec = EnvSpec {
            name: format!("car/{}", track.name),
            obs_dim,
            act_dim: 2,
            discrete_actions: 0,
            dt: cfg.dt,
        };
        let mut env = CarEnv {
            spec,
            cfg,
            track,
            n,
            car: vec![CarState::default(); n],
            seg: vec![0; n],
            s_prev: vec![0.0; n],
            progress: vec![0.0; n],
            mark: vec![0.0; n],
            alive: vec![false; n],
            reason: vec![EndReason::Running; n],
            ended_now: vec![false; n],
            t_step: vec![0; n],
            lap_time: vec![-1.0; n],
            gate_crossings: vec![0; n],
            ray_dist: vec![0.0; n * r],
            ray_obs: vec![0.0; n * r],
            heading_err: vec![0.0; n],
            lateral: vec![0.0; n],
            ray_angles,
            window,
            episode_steps,
            stuck_steps,
            gate_len,
            top_speed,
            steps: 0,
            fields,
            f,
            world,
            inst: vec![WorldInstance::default(); n],
            rng: (0..n).map(|_| Rng::new(0)).collect(),
            cam_dist: vec![0.0; n * cols],
            cam_class: vec![CAM_NONE; n * cols],
            cam_objs: vec![(0.0, 0.0, CAM_NONE); n * cam_objects],
            cam_angles,
            cam_window,
            stopped_s: vec![0.0; n],
            near_obs: Vec::new(),
            near_walk: Vec::new(),
            mixed: vec![0; n],
            react_state: vec![0; n * n_cw],
            react_count: vec![0; n * n_cw],
            react_first: vec![0; n * n_cw],
            react_len: vec![0; n * n_cw],
            n_cw,
        };
        let seeds = vec![0u64; n];
        env.reset(&seeds);
        env
    }

    pub fn world(&self) -> Option<&World> {
        self.world.as_deref()
    }

    /// Ajanın bu denemedeki nesneleri
    pub fn world_instance(&self, i: usize) -> &WorldInstance {
        &self.inst[i]
    }

    /// Ajanın denemesinde geçen süre (s)
    pub fn episode_time(&self, i: usize) -> f32 {
        self.t_step[i] as f32 * self.cfg.dt
    }

    /// LIDAR ışınlarının arabaya göre açıları (rad, sol pozitif)
    pub fn ray_angles(&self) -> &[f32] {
        &self.ray_angles
    }

    /// Ajanın LIDAR ölçümleri (m, gürültülü)
    pub fn lidar(&self, i: usize) -> &[f32] {
        let r = self.cfg.rays;
        &self.ray_obs[i * r..(i + 1) * r]
    }

    /// Ajanın kamera sütunları: (uzaklık m, sınıf); kamera yoksa boş
    pub fn camera(&self, i: usize) -> (&[f32], &[u8]) {
        let c = self.cam_angles.len();
        (&self.cam_dist[i * c..(i + 1) * c], &self.cam_class[i * c..(i + 1) * c])
    }

    pub fn camera_angles(&self) -> &[f32] {
        &self.cam_angles
    }

    /// Kameranın tespit ettiği en yakın nesneler: (uzaklık m, açı rad, sınıf); boş yuvalar `CAM_NONE`
    pub fn camera_objects(&self, i: usize) -> &[(f32, f32, u8)] {
        let k = self.cfg.camera.as_ref().map_or(0, |c| c.objects);
        &self.cam_objs[i * k..(i + 1) * k]
    }

    pub fn track(&self) -> &Track {
        &self.track
    }

    pub fn config(&self) -> &CarEnvConfig {
        &self.cfg
    }

    pub fn end_reason(&self, i: usize) -> EndReason {
        self.reason[i]
    }

    /// İlk turun süresi (s); tur tamamlanmadıysa `None`
    pub fn lap_time(&self, i: usize) -> Option<f32> {
        (self.lap_time[i] >= 0.0).then_some(self.lap_time[i])
    }

    /// Toplam ileri ilerleme (m)
    pub fn progress(&self, i: usize) -> f32 {
        self.progress[i]
    }

    /// Her iki yöndeki kapı geçişlerinin toplamı
    pub fn gate_crossings(&self, i: usize) -> u32 {
        self.gate_crossings[i]
    }

    /// Ajanın yaşadığı adım sayısı
    pub fn steps_alive(&self, i: usize) -> u32 {
        self.t_step[i]
    }

    pub fn episode_steps(&self) -> u32 {
        self.episode_steps
    }

    pub fn car_state(&self, i: usize) -> CarState {
        self.car[i]
    }

    pub fn top_speed(&self) -> f32 {
        self.top_speed
    }

    fn gate_of(&self, s: f32) -> usize {
        ((s / self.gate_len) as usize).min(self.cfg.gates_per_lap - 1)
    }

    /// Sensörlerin denemesi gereken yakın engelleri ve o anda yolda olan yayaları seçer.
    fn gather_nearby(&mut self, i: usize, p: V2, reach: f32) {
        self.near_obs.clear();
        self.near_walk.clear();
        if self.world.is_none() {
            return;
        }
        let t = self.t_step[i] as f32 * self.cfg.dt;
        for (k, o) in self.inst[i].obstacles.iter().enumerate() {
            if o.pos.sub(p).length() <= reach + o.half_len.max(o.half_wid) {
                self.near_obs.push(k as u16);
            }
        }
        for w in &self.inst[i].walkers {
            if let Some(q) = w.pos_at(t) {
                if q.sub(p).length() <= reach + WALKER_RADIUS {
                    self.near_walk.push(q);
                }
            }
        }
    }

    /// Yakındaki engellerin ve yayaların arabadan görünen açı aralıkları:
    /// (en küçük açı, en büyük açı, uzaklık, kamera sınıfı)
    fn object_extents(&self, i: usize, p: V2, h: V2) -> Vec<(f32, f32, f32, u8)> {
        let mut v = Vec::with_capacity(self.near_obs.len() + self.near_walk.len());
        for &k in &self.near_obs {
            if let Some((lo, hi, dd)) = self.inst[i].obstacles[k as usize].angular_extent(p, h) {
                v.push((lo, hi, dd, CAM_OBSTACLE));
            }
        }
        for &q in &self.near_walk {
            if let Some((lo, hi, dd)) = crate::world::circle_extent(p, h, q, WALKER_RADIUS) {
                v.push((lo, hi, dd, CAM_PEDESTRIAN));
            }
        }
        v
    }

    /// Işınları, kamerayı, yön hatasını ve alanları yeniler.
    fn refresh_sensors(&mut self, i: usize) {
        let r = self.cfg.rays;
        let c = self.car[i];
        let p = V2::new(c.x, c.y);
        let cam_range = self.cfg.camera.as_ref().map_or(0.0, |cc| cc.range_m);
        self.gather_nearby(i, p, self.cfg.ray_range_m.max(cam_range));
        let has_world = self.world.is_some();
        // Engeller ve yayalar için LIDAR ışınları dilimlerdir: her ışın kendi açı dilimindeki en
        // yakın nesneyi görür (gerçek LIDAR'ın yüzlerce ışını N dilime indirgenmiş gibi). Kenarlar
        // ortadaki ışınla ölçülür.
        let h = V2::new(math::cos(c.heading), math::sin(c.heading));
        let half_sector = if r > 1 {
            0.5 * self.cfg.fov_deg.to_radians() / (r - 1) as f32
        } else {
            0.5 * self.cfg.fov_deg.to_radians()
        };
        let extents = if has_world { self.object_extents(i, p, h) } else { Vec::new() };
        for k in 0..r {
            let a = c.heading + self.ray_angles[k];
            let d = V2::new(math::cos(a), math::sin(a));
            let mut dist = self
                .track
                .raycast(p, d, self.cfg.ray_range_m, self.seg[i], self.window);
            let ra = self.ray_angles[k];
            for &(lo, hi, dd, _) in &extents {
                if dd < dist && hi >= ra - half_sector && lo <= ra + half_sector {
                    dist = dd;
                }
            }
            self.ray_dist[i * r + k] = dist;
            let mut seen = dist;
            if self.cfg.ray_noise_m > 0.0 {
                seen = (dist + self.cfg.ray_noise_m * self.rng[i].normal()).clamp(0.0, self.cfg.ray_range_m);
            }
            self.ray_obs[i * r + k] = seen;
        }
        if let Some(cam) = &self.cfg.camera {
            // Kenarlar sütun başına bir ışınla; engeller ve yayalar ise bir pikselin açı
            // aralığına girdikleri anda görünür (gerçek kamera gibi: küçük ve uzak nesne de en
            // az bir pikseli kaplar).
            let cols = cam.columns;
            let half_col = 0.5 * cam.fov_deg.to_radians() / cols as f32;
            for k in 0..cols {
                let a = c.heading + self.cam_angles[k];
                let d = V2::new(math::cos(a), math::sin(a));
                let wall = self.track.raycast(p, d, cam.range_m, self.seg[i], self.cam_window);
                let (dist, class) = if wall < cam.range_m { (wall, CAM_EDGE) } else { (cam.range_m, CAM_NONE) };
                self.cam_dist[i * cols + k] = dist;
                self.cam_class[i * cols + k] = class;
            }
            if has_world {
                for &(lo, hi, dd, class) in &extents {
                    if dd >= cam.range_m {
                        continue;
                    }
                    for k in 0..cols {
                        let ca = self.cam_angles[k];
                        if hi < ca - half_col || lo > ca + half_col {
                            continue;
                        }
                        // Yaya kaldırım kenarından boyca uzun: kenarın hemen arkasında da görünür
                        let margin = if class == CAM_PEDESTRIAN { 1.0 } else { 0.0 };
                        if dd < self.cam_dist[i * cols + k] + margin {
                            self.cam_dist[i * cols + k] = dd;
                            self.cam_class[i * cols + k] = class;
                        }
                    }
                }
            }
            // Nesne tespiti: görüş alanında, menzilde ve en az yarım piksel kaplayanlar
            let ko = cam.objects;
            if ko > 0 {
                let half_fov = 0.5 * cam.fov_deg.to_radians();
                let mut found: Vec<(f32, f32, u8)> = extents
                    .iter()
                    .filter(|&&(lo, hi, dd, _)| {
                        dd < cam.range_m && hi >= -half_fov && lo <= half_fov && (hi - lo) >= half_col
                    })
                    .map(|&(lo, hi, dd, class)| (dd, 0.5 * (lo + hi), class))
                    .collect();
                found.sort_by(|a, b| a.0.partial_cmp(&b.0).unwrap_or(std::cmp::Ordering::Equal));
                for j in 0..ko {
                    self.cam_objs[i * ko + j] = found.get(j).copied().unwrap_or((cam.range_m, 0.0, CAM_NONE));
                }
            }
        }
        // Yayalara göre hakem alanları (gözleme girmez)
        let (mut nearest, mut ahead, mut near_ahead) = (99.0f32, false, false);
        if has_world {
            let h = V2::new(math::cos(c.heading), math::sin(c.heading));
            for &q in &self.near_walk {
                let rel = q.sub(p);
                nearest = nearest.min(rel.length());
                let (x, y) = (rel.dot(h), h.cross(rel));
                if x > 0.0 && x < 15.0 && y.abs() < 4.0 {
                    ahead = true;
                }
                if x > -1.0 && x < 8.0 && y.abs() < 4.0 {
                    near_ahead = true;
                }
            }
        }
        self.fields.get_mut(self.f.nearest_pedestrian_m)[i] = nearest;
        self.fields.get_mut(self.f.pedestrian_ahead)[i] = if ahead { 1.0 } else { 0.0 };
        self.fields.get_mut(self.f.speed_near_pedestrian)[i] = if near_ahead { c.v } else { 0.0 };
        self.fields.get_mut(self.f.stopped_time)[i] = self.stopped_s[i];
        let t = self.track.tangent[self.seg[i]];
        let h = V2::new(math::cos(c.heading), math::sin(c.heading));
        self.heading_err[i] = math::atan2(t.cross(h), t.dot(h));

        self.fields.get_mut(self.f.forward_velocity)[i] = c.v;
        self.fields.get_mut(self.f.rays)[i * r..(i + 1) * r]
            .copy_from_slice(&self.ray_dist[i * r..(i + 1) * r]);
        self.fields.get_mut(self.f.progress)[i] = self.progress[i];
        self.fields.get_mut(self.f.lateral_offset)[i] = self.lateral[i];
        self.fields.get_mut(self.f.heading_error)[i] = self.heading_err[i];
        self.fields.get_mut(self.f.max_speed)[i] = self.top_speed;
        self.fields.get_mut(self.f.lap_time)[i] = self.lap_time[i];
        self.fields.get_mut(self.f.gate_crossings)[i] = self.gate_crossings[i] as f32;
        self.fields.get_mut(self.f.time_alive)[i] = self.t_step[i] as f32 * self.cfg.dt;
    }

    fn reset_agent(&mut self, i: usize, seed: u64) {
        let mixed = self.cfg.world_seed.wrapping_mul(0x9E37_79B9_7F4A_7C15) ^ seed;
        if let Some(w) = &self.world {
            self.inst[i] = w.instance(&self.track, mixed, self.cfg.episode_s);
        }
        self.mixed[i] = mixed;
        for c in 0..self.n_cw {
            let idx = i * self.n_cw + c;
            self.react_count[idx] = 0;
            self.react_len[idx] = 0;
            self.react_state[idx] = if self.world.as_ref().is_some_and(|w| w.def.crosswalks[c].react_m.is_some()) { 1 } else { 0 };
        }
        if self.cfg.ray_noise_m > 0.0 {
            self.rng[i] = Rng::derive(mixed, 0x5eed);
        }
        self.stopped_s[i] = 0.0;
        let (p, heading) = self.track.start_pose();
        self.car[i] = CarState {
            x: p.x,
            y: p.y,
            heading,
            v: 0.0,
        };
        let pr = self.track.project(p, 0, 3);
        self.seg[i] = pr.seg;
        self.s_prev[i] = pr.s;
        self.lateral[i] = pr.lateral;
        self.progress[i] = 0.0;
        self.mark[i] = 0.0;
        self.alive[i] = true;
        self.reason[i] = EndReason::Running;
        self.ended_now[i] = false;
        self.t_step[i] = 0;
        self.lap_time[i] = -1.0;
        self.gate_crossings[i] = 0;
        for f in [
            self.f.wall_contact,
            self.f.checkpoint_progress,
            self.f.lap_completed,
            self.f.gate_crossed,
            self.f.gate_forward,
            self.f.yaw_rate,
            self.f.pedestrian_hit,
            self.f.obstacle_hit,
            self.f.end_reason,
        ] {
            self.fields.get_mut(f)[i] = 0.0;
        }
        self.refresh_sensors(i);
    }

    /// Tepkili yayalar: araba bir geçide yaklaşırken yaya, arabanın şeridine araba gelmeden
    /// `lead_s` saniye önce varacağı anda kaldırımdan çıkar (araba hızını ve şeridini korursa
    /// çarpar; fren yapan ya da kaçan araba çarpmaz). Araba geçidi geçince (ya da epey geri
    /// gidince) bir sonraki yaklaşma için yeniden kurulur.
    fn update_reactive(&mut self, i: usize, s_car: f32, t: f32, accel: f32) {
        let Some(w) = self.world.clone() else { return };
        let len = self.track.length;
        let v = self.car[i].v.max(0.5);
        let lat = self.lateral[i];
        // Arabanın `d` metreye varma süresi: hızlanıyorsa ivmesiyle, değilse o anki hızıyla
        let arrive = |d: f32| -> f32 {
            if accel > 0.05 {
                (-v + (v * v + 2.0 * accel * d).sqrt()) / accel
            } else {
                d / v
            }
        };
        for c in 0..self.n_cw {
            let def = &w.def.crosswalks[c];
            let Some(range) = def.react_m else { continue };
            let idx = i * self.n_cw + c;
            let ahead = (w.crosswalks[c].s - s_car).rem_euclid(len);
            let state = self.react_state[idx];
            if state == 0 {
                if ahead > range[1] + 15.0 {
                    self.react_state[idx] = 1;
                }
                continue;
            }
            let Some(ev) = w.react_event(self.mixed[i], c, self.react_count[idx]) else { continue };
            let (first, n_w) = (self.react_first[idx] as usize, self.react_len[idx] as usize);
            if state == 2 && ahead > range[1] + 15.0 {
                // Araba bekleyen çocukların önünden fırlamalarına fırsat vermeden geçti: yürürler
                w.start_walking(c, &mut self.inst[i].walkers[first..first + n_w], t);
                self.react_state[idx] = 0;
                self.react_count[idx] += 1;
                continue;
            }
            if ahead > range[1] {
                continue;
            }
            if state == 1 {
                if let Some(wait_m) = def.react_wait_m {
                    if ahead <= wait_m {
                        // Kaldırımın kenarında belirip bekler
                        self.react_state[idx] = 2;
                        self.react_first[idx] = self.inst[i].walkers.len() as u32;
                        self.react_len[idx] = 0;
                        if ev.happens {
                            let group = w.react_walkers(c, &ev, t, true);
                            self.react_len[idx] = group.len() as u8;
                            self.inst[i].walkers.extend(group);
                        }
                    }
                    continue;
                }
            }
            // Yayanın arabanın yanına (çarpışma uzaklığına) varma süresi ve arabanın önünün
            // geçide varma süresi; grubun ortası arabanın önüne gelsin
            let road = w.crosswalks[c].half_len - w.sidewalk_m;
            let start_lat = if ev.from_left { road + 0.3 } else { -(road + 0.3) };
            let reach = CAR_CIRCLE_RADIUS + WALKER_RADIUS;
            let half_group = 0.5 * (ev.group.max(1) - 1) as f32 * def.react_spacing_m / ev.speed;
            let ped_time = ((start_lat - lat).abs() - reach).max(0.0) / ev.speed + half_group;
            let car_time = arrive((ahead - CAR_CIRCLE_OFFSET - CAR_CIRCLE_RADIUS).max(0.0));
            if ahead <= range[0] || car_time <= ped_time + ev.lead_s {
                if state == 2 {
                    w.start_walking(c, &mut self.inst[i].walkers[first..first + n_w], t);
                } else if ev.happens {
                    let group = w.react_walkers(c, &ev, t, false);
                    self.inst[i].walkers.extend(group);
                }
                self.react_state[idx] = 0;
                self.react_count[idx] += 1;
            }
        }
    }

    /// Arabanın engele ya da yayaya çarpıp çarpmadığı
    fn object_collision(&self, i: usize) -> Option<EndReason> {
        if self.world.is_none() {
            return None;
        }
        let c = self.car[i];
        let h = V2::new(math::cos(c.heading), math::sin(c.heading));
        let p = V2::new(c.x, c.y);
        let centers = [p.add(h.scale(CAR_CIRCLE_OFFSET)), p.sub(h.scale(CAR_CIRCLE_OFFSET))];
        let t = self.t_step[i] as f32 * self.cfg.dt;
        let mut danger = false;
        for w in &self.inst[i].walkers {
            if let Some(q) = w.pos_at(t) {
                let gap = centers.iter().map(|k| k.sub(q).length()).fold(f32::INFINITY, f32::min)
                    - CAR_CIRCLE_RADIUS
                    - WALKER_RADIUS;
                if gap < 0.0 {
                    return Some(EndReason::HitPedestrian);
                }
                if let Some((dist, speed)) = self.cfg.pedestrian_safety {
                    // Kural yalnızca yoldaki (ya da yola adım atmak üzere olan) yayalar için:
                    // kaldırımda duran yayanın yanından geçmek serbest.
                    let on_road = self.world.as_ref().is_some_and(|wd| {
                        let cw = &wd.crosswalks[w.crosswalk as usize];
                        q.sub(cw.center).dot(cw.across).abs() <= cw.half_len - wd.sidewalk_m + 0.5
                    });
                    if on_road && gap < dist && c.v > speed {
                        danger = true;
                    }
                }
            }
        }
        if danger {
            return Some(EndReason::PedestrianDanger);
        }
        for o in &self.inst[i].obstacles {
            if o.pos.sub(p).length() > 6.0 {
                continue;
            }
            if centers.iter().any(|k| o.distance(*k) < CAR_CIRCLE_RADIUS) {
                return Some(EndReason::HitObstacle);
            }
        }
        None
    }
}

impl BatchEnv for CarEnv {
    fn spec(&self) -> &EnvSpec {
        &self.spec
    }

    fn num_agents(&self) -> usize {
        self.n
    }

    /// Tüm arabalar aynı noktadan başlar. Tohumlar (dünya tohumuyla karışık) engellerin
    /// yerini, yayaların zamanlamasını ve LIDAR gürültüsünü belirler.
    fn reset(&mut self, seeds: &[u64]) {
        assert_eq!(seeds.len(), self.n);
        for i in 0..self.n {
            self.reset_agent(i, seeds[i]);
        }
        self.steps = 0;
    }

    fn reset_agents(&mut self, mask: &[bool], seeds: &[u64]) {
        for i in 0..self.n {
            if mask[i] {
                self.reset_agent(i, seeds[i]);
            }
        }
    }

    fn step(&mut self, actions: &[f32]) {
        assert_eq!(actions.len(), self.n * 2);
        let dt = self.cfg.dt;
        let length = self.track.length;
        for i in 0..self.n {
            self.ended_now[i] = false;
            if !self.alive[i] {
                for f in [
                    self.f.checkpoint_progress,
                    self.f.lap_completed,
                    self.f.gate_crossed,
                    self.f.gate_forward,
                    self.f.yaw_rate,
                    self.f.pedestrian_hit,
                    self.f.obstacle_hit,
                    self.f.speed_near_pedestrian,
                ] {
                    self.fields.get_mut(f)[i] = 0.0;
                }
                continue;
            }

            let heading_before = self.car[i].heading;
            let v_before = self.car[i].v;
            step_car(
                &self.cfg.car,
                dt,
                &mut self.car[i],
                actions[i * 2],
                actions[i * 2 + 1],
            );
            self.t_step[i] += 1;
            let t = self.t_step[i];

            let c = self.car[i];
            let pr = self.track.project(V2::new(c.x, c.y), self.seg[i], 3);
            let mut ds = pr.s - self.s_prev[i];
            if ds < -0.5 * length {
                ds += length;
            } else if ds > 0.5 * length {
                ds -= length;
            }
            let gate_before = self.gate_of(self.s_prev[i]);
            let gate_after = self.gate_of(pr.s);
            let crossed = gate_before != gate_after;
            if crossed {
                self.gate_crossings[i] += 1;
            }
            self.progress[i] += ds;
            self.s_prev[i] = pr.s;
            self.seg[i] = pr.seg;
            self.lateral[i] = pr.lateral;
            if self.n_cw > 0 {
                self.update_reactive(i, pr.s, t as f32 * dt, (c.v - v_before) / dt);
            }

            let mut lap_done = false;
            if self.lap_time[i] < 0.0 && self.progress[i] >= length {
                self.lap_time[i] = t as f32 * dt;
                lap_done = true;
            }

            if c.v < 0.5 {
                self.stopped_s[i] += dt;
            } else {
                self.stopped_s[i] = 0.0;
            }
            let wall_limit = self.track.half_w[pr.seg] - self.cfg.car.half_width_m;
            let window_end = t % self.stuck_steps == 0;
            let hit = self.object_collision(i);
            let reason = if pr.lateral.abs() > wall_limit {
                EndReason::Crash
            } else if let Some(h) = hit {
                h
            } else if self.cfg.wrong_way_enabled && self.progress[i] < -self.cfg.wrong_way_m {
                EndReason::WrongWay
            } else if self.cfg.stuck_enabled
                && window_end
                && self.progress[i] - self.mark[i] < self.cfg.stuck_min_progress_m
            {
                EndReason::Stuck
            } else if t >= self.episode_steps {
                EndReason::Timeout
            } else {
                EndReason::Running
            };
            if window_end {
                self.mark[i] = self.progress[i];
            }
            if reason != EndReason::Running {
                self.alive[i] = false;
                self.reason[i] = reason;
                self.ended_now[i] = true;
                self.fields.get_mut(self.f.end_reason)[i] = reason.code();
            }

            let yaw = math::wrap_angle(c.heading - heading_before) / dt;
            self.fields.get_mut(self.f.wall_contact)[i] =
                if reason == EndReason::Crash { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.checkpoint_progress)[i] = ds;
            self.fields.get_mut(self.f.lap_completed)[i] = if lap_done { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.gate_crossed)[i] = if crossed { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.gate_forward)[i] =
                if crossed && ds > 0.0 { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.yaw_rate)[i] = yaw;
            self.fields.get_mut(self.f.pedestrian_hit)[i] =
                if matches!(reason, EndReason::HitPedestrian | EndReason::PedestrianDanger) { 1.0 } else { 0.0 };
            self.fields.get_mut(self.f.obstacle_hit)[i] =
                if reason == EndReason::HitObstacle { 1.0 } else { 0.0 };
            self.refresh_sensors(i);
        }
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        let r = self.cfg.rays;
        let od = self.spec.obs_dim;
        assert_eq!(out.len(), self.n * od);
        let inv_range = 1.0 / self.cfg.ray_range_m;
        let inv_top = 1.0 / self.top_speed;
        if self.cfg.heading_obs {
            for i in 0..self.n {
                let o = &mut out[i * od..(i + 1) * od];
                for k in 0..r {
                    o[k] = self.ray_obs[i * r + k] * inv_range;
                }
                o[r] = self.car[i].v * inv_top;
                o[r + 1] = self.heading_err[i] / math::PI;
            }
            return;
        }
        // Akademi: pist bilgisi yok; LIDAR, kameranın tespit ettiği nesneler ve hız
        let (ko, inv_cam, inv_half_fov) = self.cfg.camera.as_ref().map_or((0, 0.0, 0.0), |c| {
            (c.objects, 1.0 / c.range_m, 1.0 / (0.5 * c.fov_deg.to_radians()))
        });
        for i in 0..self.n {
            let o = &mut out[i * od..(i + 1) * od];
            for k in 0..r {
                o[k] = self.ray_obs[i * r + k] * inv_range;
            }
            for j in 0..ko {
                let (dd, ang, class) = self.cam_objs[i * ko + j];
                let b = r + CAM_OBJECT_VALUES * j;
                o[b] = (dd * inv_cam).min(1.0);
                o[b + 1] = (ang * inv_half_fov).clamp(-1.0, 1.0);
                o[b + 2] = if class == CAM_PEDESTRIAN { 1.0 } else { 0.0 };
                o[b + 3] = if class == CAM_OBSTACLE { 1.0 } else { 0.0 };
            }
            o[r + CAM_OBJECT_VALUES * ko] = self.car[i].v * inv_top;
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for i in 0..self.n {
            let ended = self.ended_now[i];
            truncated[i] = ended && self.reason[i] == EndReason::Timeout;
            terminated[i] = ended && self.reason[i] != EndReason::Timeout;
        }
    }

    fn alive(&self) -> &[bool] {
        &self.alive
    }

    fn render_state(&self, ids: &[u32], out: &mut RenderFrame) {
        out.ids.clear();
        out.x.clear();
        out.y.clear();
        out.heading.clear();
        out.alive.clear();
        for &id in ids {
            let i = id as usize;
            out.ids.push(id);
            out.x.push(self.car[i].x);
            out.y.push(self.car[i].y);
            out.heading.push(self.car[i].heading);
            out.alive.push(self.alive[i]);
        }
    }

    fn end_agents(&mut self, mask: &[bool]) {
        for i in 0..self.n {
            if mask[i] && self.alive[i] {
                self.alive[i] = false;
                self.reason[i] = EndReason::Program;
                self.ended_now[i] = true;
                self.fields.get_mut(self.f.end_reason)[i] = EndReason::Program.code();
            }
        }
    }

    fn state_hash(&self) -> u64 {
        let mut h = StateHasher::new();
        h.write_u64(self.steps);
        for i in 0..self.n {
            let c = self.car[i];
            h.write_f32(c.x);
            h.write_f32(c.y);
            h.write_f32(c.heading);
            h.write_f32(c.v);
            h.write_f32(self.progress[i]);
            h.write_bool(self.alive[i]);
        }
        h.finish()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::track::{Shape, TrackDef, TRACK_FORMAT};

    fn oval_env(n: usize, cfg: CarEnvConfig) -> CarEnv {
        let track = Track::build(&TrackDef {
            format: TRACK_FORMAT.into(),
            name: "test_oval".into(),
            width_m: 12.0,
            spacing_m: 2.0,
            shape: Shape::Stadium {
                straight_m: 100.0,
                radius_m: 30.0,
            },
        })
        .unwrap();
        CarEnv::new(Arc::new(track), cfg, n)
    }

    #[test]
    fn straight_full_throttle_crashes_in_first_turn() {
        let mut env = oval_env(1, CarEnvConfig::default());
        let actions = [0.0, 1.0];
        for _ in 0..(30 * 30) {
            env.step(&actions);
            if !env.alive()[0] {
                break;
            }
        }
        assert_eq!(env.end_reason(0), EndReason::Crash);
        assert!(env.progress(0) > 90.0, "ilerleme {}", env.progress(0));
    }

    #[test]
    fn standing_still_gets_stuck_unless_rule_is_off() {
        let mut env = oval_env(1, CarEnvConfig::default());
        for _ in 0..(10 * 30) {
            env.step(&[0.0, 0.0]);
        }
        assert_eq!(env.end_reason(0), EndReason::Stuck);

        let cfg = CarEnvConfig {
            stuck_enabled: false,
            episode_s: 10.0,
            ..CarEnvConfig::default()
        };
        let mut env = oval_env(1, cfg);
        for _ in 0..(10 * 30) {
            env.step(&[0.0, 0.0]);
        }
        assert_eq!(env.end_reason(0), EndReason::Timeout);
    }

    #[test]
    fn gates_count_crossings_in_both_directions() {
        // Kapı aralığı küçük olsun diye çok kapı
        let cfg = CarEnvConfig {
            gates_per_lap: 64,
            ..CarEnvConfig::default()
        };
        let mut env = oval_env(1, cfg);
        let mut forward = 0;
        for _ in 0..(6 * 30) {
            env.step(&[0.0, 0.6]);
            forward += env.fields().get(env.fields().index("gate_forward").unwrap())[0] as u32;
        }
        assert!(env.alive()[0]);
        assert!(env.gate_crossings(0) >= 6, "geçiş {}", env.gate_crossings(0));
        assert_eq!(forward, env.gate_crossings(0));
    }

    #[test]
    fn program_can_end_agents() {
        let mut env = oval_env(3, CarEnvConfig::default());
        env.end_agents(&[false, true, false]);
        assert_eq!(env.alive(), &[true, false, true]);
        assert_eq!(env.end_reason(1), EndReason::Program);
    }

    #[test]
    fn same_actions_same_hash() {
        let mut a = oval_env(8, CarEnvConfig::default());
        let mut b = oval_env(8, CarEnvConfig::default());
        let mut acts = vec![0.0f32; 16];
        for step in 0..500 {
            for i in 0..8 {
                acts[i * 2] = math::sin(step as f32 * 0.01 + i as f32) * 0.3;
                acts[i * 2 + 1] = 0.6;
            }
            a.step(&acts);
            b.step(&acts);
        }
        assert_eq!(a.state_hash(), b.state_hash());
    }

    #[test]
    fn observations_are_normalized() {
        let env = oval_env(2, CarEnvConfig::default());
        let mut obs = vec![0.0; 2 * env.spec().obs_dim];
        env.observations(&mut obs);
        for v in obs {
            assert!((-1.0..=1.0).contains(&v), "gözlem {v}");
        }
    }

    fn academy_env(n: usize, world_json: &str, camera: Option<CameraConfig>) -> CarEnv {
        let track = Arc::new(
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
            .unwrap(),
        );
        let def: crate::world::WorldDef = serde_json::from_str(world_json).unwrap();
        let world = Arc::new(World::new(def, &track).unwrap());
        let cfg = CarEnvConfig {
            heading_obs: false,
            camera,
            stuck_enabled: false,
            ..CarEnvConfig::default()
        };
        CarEnv::with_world(track, Some(world), cfg, n)
    }

    #[test]
    fn academy_observation_has_no_track_heading() {
        let env = academy_env(1, "{}", Some(CameraConfig::with_columns(16)));
        assert_eq!(env.spec().obs_dim, 9 + CAM_OBJECT_VALUES * 3 + 1);
        let legacy = oval_env(1, CarEnvConfig::default());
        assert_eq!(legacy.spec().obs_dim, 9 + 2);
    }

    #[test]
    fn lidar_and_camera_see_a_cone_ahead() {
        // Başlangıç s ≈ 1 m; koni 20 m ileride, yolun ortasında
        let env = academy_env(1, r#"{"obstacles":[{"kind":"cone","s":21,"d":0}]}"#, Some(CameraConfig::with_columns(16)));
        let mid = 4; // 9 ışının ortadaki
        let d = env.lidar(0)[mid];
        assert!((d - 19.7).abs() < 0.3, "LIDAR {d}");
        let (dist, class) = env.camera(0);
        assert!(class[7] == CAM_OBSTACLE || class[8] == CAM_OBSTACLE, "sınıflar {class:?}");
        assert!(dist[7].min(dist[8]) < 20.5);
        // Ortadaki ışının yanından geçen koni de görünür: LIDAR ışınları dilimdir
        let env = academy_env(1, r#"{"obstacles":[{"kind":"cone","s":21,"d":1.3}]}"#, Some(CameraConfig::with_columns(16)));
        assert!((env.lidar(0)[4] - 19.7).abs() < 0.5, "LIDAR {:?}", env.lidar(0));
        assert!(env.camera(0).1.contains(&CAM_OBSTACLE));
    }

    #[test]
    fn camera_tells_a_pedestrian_from_a_cone() {
        let mut env = academy_env(
            1,
            r#"{"crosswalks":[{"s":12,"first_s":[0,0],"gap_s":[100,100],"speed":[1.0,1.0]}]}"#,
            Some(CameraConfig::with_columns(24)),
        );
        // Yaya t = 0'da kaldırımdan çıkar (orta çizgiye 8 m); 5 sn sonra yolun içinde, 3 m'de
        for _ in 0..150 {
            env.step(&[0.0, -1.0]);
        }
        let (_, class) = env.camera(0);
        assert!(class.contains(&CAM_PEDESTRIAN), "sınıflar {class:?}");
        // Görüntü işleme yayayı en yakın nesne olarak bulur
        assert_eq!(env.camera_objects(0)[0].2, CAM_PEDESTRIAN);
        let f = env.fields();
        assert!(f.get(f.index("pedestrian_ahead").unwrap())[0] > 0.5);
    }

    #[test]
    fn hitting_a_cone_or_a_pedestrian_ends_the_attempt() {
        let mut env = academy_env(1, r#"{"obstacles":[{"kind":"cone","s":30,"d":0}]}"#, None);
        let mut hit = 0.0;
        for _ in 0..300 {
            env.step(&[0.0, 0.5]);
            hit += env.fields().get(env.fields().index("obstacle_hit").unwrap())[0];
            if !env.alive()[0] {
                break;
            }
        }
        assert_eq!(env.end_reason(0), EndReason::HitObstacle);
        assert_eq!(hit, 1.0);

        let mut env = academy_env(
            1,
            r#"{"crosswalks":[{"s":25,"first_s":[0,0],"gap_s":[100,100],"speed":[1.2,1.2]}]}"#,
            None,
        );
        for _ in 0..600 {
            env.step(&[0.0, 0.25]);
            if !env.alive()[0] {
                break;
            }
        }
        assert_eq!(env.end_reason(0), EndReason::HitPedestrian);
    }

    #[test]
    fn reactive_pedestrian_steps_into_the_path_of_a_car_that_does_not_slow_down() {
        // Geçit 60 m'de. Hızını koruyan araba önüne çıkan yayaya çarpar; geçide 25 m kala fren
        // yapan araba çarpmaz (yaya ona çıkmaz bile: duran arabanın önüne en az uzaklıkta çıkar).
        let mut env = academy_env(
            2,
            r#"{"crosswalks":[{"s":60,"first_s":[500,500],"gap_s":[100,100],"speed":[1.3,1.3],"react_m":[8,130],"react_lead_s":[0.8,0.8]}]}"#,
            None,
        );
        assert!(env.world_instance(0).walkers.is_empty());
        for _ in 0..600 {
            let brake1 = if env.progress(1) > 35.0 { -1.0 } else { 0.5 };
            env.step(&[0.0, 0.5, 0.0, brake1]);
            if !env.alive()[0] && env.progress(1) > 35.0 && env.car_state(1).v < 0.1 {
                break;
            }
        }
        assert_eq!(env.end_reason(0), EndReason::HitPedestrian, "yaya hızını koruyan arabanın önüne çıkmalı");
        assert_eq!(env.world_instance(0).walkers.len(), 1, "yaklaşma başına bir yaya");
        assert!(env.alive()[1], "fren yapan araba çarpmamalı: {:?}", env.end_reason(1));
        // Yaya kaldırımın kenarından çıkar
        let w = env.world_instance(0).walkers[0];
        let world = env.world().unwrap();
        let cw = &world.crosswalks[0];
        let off = w.start.sub(cw.center).dot(cw.across).abs();
        assert!((off - (cw.half_len - world.sidewalk_m + 0.3)).abs() < 1e-3);
    }

    #[test]
    fn waiting_child_stands_at_the_curb_then_dashes_and_only_the_camera_sees_it_waiting() {
        // Geçit 60 m'de: araba 40 m kala çocuk kaldırımın kenarında belirir ve bekler; araba
        // önüne çıkacağı ana gelince fırlar. Beklerken LIDAR görmez (kenarın arkasında), kameranın
        // nesne listesi görür.
        let mut env = academy_env(
            1,
            r#"{"crosswalks":[{"s":60,"first_s":[500,500],"gap_s":[100,100],"react_m":[8,130],"react_wait_m":40,"react_speed":[3,3],"react_lead_s":[0.3,0.3]}]}"#,
            Some(CameraConfig::with_columns(24)),
        );
        let mut saw_waiting = false;
        for _ in 0..900 {
            // Yavaş giden araba: çocuk kamera menzilinde beklerken görülür
            env.step(&[0.0, 0.2]);
            if !env.alive()[0] {
                break;
            }
            let ws = &env.world_instance(0).walkers;
            if let Some(w) = ws.first() {
                let t = env.episode_time(0);
                if w.wait.is_infinite() {
                    // Bekliyor: yerinden kıpırdamıyor
                    assert_eq!(w.pos_at(t), Some(w.start));
                    let ahead = 60.0 - env.progress(0);
                    assert!(ahead <= 41.5, "çocuk erken belirdi: {ahead} m kala");
                    if ahead < 24.0 {
                        let seen_by_cam = env.camera_objects(0).iter().any(|o| o.2 == CAM_PEDESTRIAN);
                        assert!(seen_by_cam, "kamera bekleyen çocuğu görmeli");
                        saw_waiting = true;
                    }
                }
            }
        }
        assert!(saw_waiting, "çocuk kamera menzilindeyken beklemedi");
        assert_eq!(env.end_reason(0), EndReason::HitPedestrian, "fırlayan çocuk hızını koruyan arabanın önüne çıkmalı");
    }

    #[test]
    fn reactive_pedestrian_rearms_after_the_car_passes() {
        let mut env = academy_env(
            1,
            r#"{"crosswalks":[{"s":60,"first_s":[500,500],"gap_s":[100,100],"react_m":[10,130]}]}"#,
            None,
        );
        let len = env.track().length;
        // Araba duruyor: yaya ancak en az uzaklıkta (10 m) çıkar
        env.update_reactive(0, 40.0, 1.0, 0.0);
        assert!(env.world_instance(0).walkers.is_empty());
        env.update_reactive(0, 52.0, 2.0, 0.0); // 8 m kala: çıkar
        env.update_reactive(0, 55.0, 3.0, 0.0); // aynı yaklaşma: yeni yaya yok
        env.update_reactive(0, 75.0, 4.0, 0.0); // geçidi geçti: yeniden kurulur
        env.update_reactive(0, (52.0 + len) % len, 5.0, 0.0); // bir tur sonra 8 m kala: yine çıkar
        assert_eq!(env.world_instance(0).walkers.len(), 2);
        assert_eq!(env.react_count[0], 2);
        assert_eq!(env.react_state[0], 0);
    }

    #[test]
    fn reactive_events_are_shared_and_seeded() {
        let env = academy_env(
            1,
            r#"{"crosswalks":[{"s":60,"first_s":[500,500],"gap_s":[100,100],"react_m":[8,130],"react_p":0.5,"react_lead_s":[0.5,1.2]}]}"#,
            None,
        );
        let w = env.world().unwrap();
        let a = w.react_event(7, 0, 3).unwrap();
        assert_eq!(a, w.react_event(7, 0, 3).unwrap(), "aynı tohum, aynı olay");
        assert!((0.5..=1.2).contains(&a.lead_s));
        // Farklı yaklaşmalar ve tohumlar farklı olaylar üretir; olasılık yaklaşık tutar
        let events: Vec<_> = (0..200).map(|k| w.react_event(11, 0, k).unwrap()).collect();
        let happens = events.iter().filter(|e| e.happens).count();
        assert!((70..=130).contains(&happens), "{happens}/200");
        assert!(events.iter().any(|e| e.from_left) && events.iter().any(|e| !e.from_left));
        assert_ne!(w.react_event(11, 0, 0), w.react_event(12, 0, 0));
    }

    #[test]
    fn speeding_past_a_pedestrian_breaks_the_safety_rule_but_passing_a_cone_does_not() {
        // Araba geçide ~4,4 sn'de varır; yaya o sırada orta çizgiden ~3,6 m uzakta: araba
        // çarpmaz ama 3 m güvenlik mesafesinin içinde hızla geçer.
        let mut env = academy_env(
            1,
            r#"{"crosswalks":[{"s":40,"first_s":[0,0],"gap_s":[100,100],"speed":[1.0,1.0]}]}"#,
            None,
        );
        env.cfg.pedestrian_safety = Some((3.0, 2.0));
        for _ in 0..400 {
            env.step(&[0.0, 0.6]);
            if !env.alive()[0] {
                break;
            }
        }
        assert_eq!(env.end_reason(0), EndReason::PedestrianDanger);
        let mut env = academy_env(1, r#"{"obstacles":[{"kind":"cone","s":40,"d":2.5}]}"#, None);
        env.cfg.pedestrian_safety = Some((3.0, 2.0));
        for _ in 0..200 {
            env.step(&[0.0, 0.6]);
        }
        assert!(env.alive()[0] && env.progress(0) > 60.0);
    }

    #[test]
    fn world_seed_changes_the_world_but_not_within_a_generation() {
        let json = r#"{"obstacles":[{"kind":"cone","zone":{"s":[40,90],"d":[-3,3]},"count":3}]}"#;
        let a = academy_env(4, json, None);
        // Aynı nesil (aynı dünya tohumu, sıfır sıfırlama tohumu): bütün arabalar aynı koniler
        let p0 = a.world_instance(0).obstacles[0].pos;
        for i in 1..4 {
            assert_eq!(a.world_instance(i).obstacles[0].pos, p0);
        }
        let mut b = academy_env(1, json, None);
        b.cfg.world_seed = 99;
        b.reset(&[0]);
        assert_ne!(b.world_instance(0).obstacles[0].pos, p0);
    }
}
