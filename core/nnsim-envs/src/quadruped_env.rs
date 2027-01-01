//! Dört bacaklı robot (Rapier, çok gövdeli eklemler).
//!
//! Gövde + her bacakta kalça ve diz: 8 eklem. Her eklemde PD konum motoru vardır; ajan hedef
//! açıları belirler. Her robot kendi fizik dünyasında, paralel olarak simüle edilir.
//! Fizik ekseni: x ileri, y yukarı, z yan.
//!
//! Varsayılan duruşta kalça −0,4, diz 0,8 rad'dır: ayaklar kalçaların tam altına gelir.
//!
//! Ödül alanları: forward_velocity, lateral_velocity, torso_height, upright (gövdenin dikliği,
//! 1 = dik), action_sq_sum, foot_contacts (4 ayak, 1 = yerde), torso_contact, fallen, progress,
//! time_alive, dt; ayrıca power (motorların o anki mekanik gücü, W), down (gövde yerde ya da
//! devrik), pushed (o adımda itildi), planks_crossed (geçilen tahta sayısı).
//!
//! Gözlem (26): gövde yüksekliği, gövde ekseninde yerçekimi yönü, gövde ekseninde doğrusal ve
//! açısal hız, 8 eklemin varsayılan duruştan sapması, 8 eklem hızı. Yükseklik tarayıcısı açıksa 31:
//! gövdenin 0,2–1,0 m önündeki beş noktada zeminin yüksekliği. Pusula açıksa sona iki girdi daha:
//! gövdenin yola göre yönü. Eylem (8, [-1, 1]): eklem hedef açılarının varsayılan duruştan sapması.
//!
//! İsteğe bağlı (varsayılanda kapalı; kapalıyken sonuç eskisiyle bit düzeyinde aynı): düşünce
//! denemeyi bitirmemek (robot yerde sürünebilir), yolun üstüne dizilen tahtalar (engel), rastgele
//! itmeler, gövdeye yük, yükseklik tarayıcısı, pusula. Rastgele olanlar denemenin tohumundan çekilir.

use nnsim_core::{BatchEnv, EnvSpec, FieldTable, RenderFrame, Rng, StateHasher};
use rapier3d::prelude::*;
use rayon::prelude::*;

const TORSO_HALF: [f32; 3] = [0.25, 0.06, 0.12];
const LEG_X: f32 = 0.2;
const LEG_Z: f32 = 0.14;
const THIGH_HALF: f32 = 0.09;
const THIGH_R: f32 = 0.03;
const SHIN_HALF: f32 = 0.09;
const SHIN_R: f32 = 0.025;

/// Varsayılan duruşta ayakları yere değen gövde merkezi yüksekliği
fn start_height(hip: f32, knee: f32) -> f32 {
    TORSO_HALF[1]
        + 2.0 * THIGH_HALF * libm::cosf(hip)
        + 2.0 * SHIN_HALF * libm::cosf(hip + knee)
        + SHIN_R
        + 0.005
}

impl QuadrupedConfig {
    fn default_angle(&self, j: usize) -> f32 {
        if j % 2 == 0 {
            self.hip_default
        } else {
            self.knee_default
        }
    }

    fn range(&self, j: usize) -> f32 {
        if j % 2 == 0 {
            self.hip_range
        } else {
            self.knee_range
        }
    }
}

#[derive(Clone, Debug)]
pub struct QuadrupedConfig {
    /// Denetim adımı (s)
    pub dt: f32,
    /// Denetim adımı başına fizik alt adımı
    pub substeps: u32,
    /// Rapier'in her fizik adımında yaptığı çözücü alt adımı (Rapier varsayılanı 4)
    pub solver_iterations: usize,
    pub episode_s: f32,
    /// Motor sertliği (Nm/rad) ve sönümü (Nm·s/rad)
    pub kp: f32,
    pub kd: f32,
    /// En büyük motor torku (Nm)
    pub max_torque: f32,
    pub hip_default: f32,
    pub hip_range: f32,
    pub knee_default: f32,
    pub knee_range: f32,
    /// Gövde bu yüksekliğin altına inerse ya da bu kadar devrilirse robot düştü sayılır
    pub fall_height: f32,
    pub min_upright: f32,
    /// Düşünce deneme biter mi. Kapalıysa robot yerde devam eder; her düşüş bir kez `fallen` olur.
    pub end_on_fall: bool,
    /// Yolun üstüne dizilen tahtalar (yoksa düz zemin)
    pub terrain: Option<TerrainConfig>,
    /// Ders planı (varsa `terrain` yerine her robotun dersindeki engeller)
    pub lessons: Option<LessonPlan>,
    /// Rastgele itmeler
    pub pushes: Option<PushConfig>,
    /// Gövdeye eklenen yük (kg) ve her denemede rastgele eklenen en çok yük (kg)
    pub payload_kg: f32,
    pub payload_jitter_kg: f32,
    /// Yükseklik tarayıcısı (gözleme 5 öğe)
    pub scanner: bool,
    /// Pusula: gövdenin önü yola göre nereye bakıyor (2 girdi: yana ve ileri bileşeni; yolun yönünde
    /// 0 ve 1). Kapalıyken robot döndüğünü bilmez, yalnızca dönme hızını hisseder (IMU)
    pub compass: bool,
    /// Denge sensörü (IMU: gövdenin yerçekimine göre duruşu ve dönüş hızı); kapalıysa bu gözlemler 0
    pub imu: bool,
    /// Eklem hızı sensörleri; kapalıysa bu gözlemler 0
    pub joint_speed_sensors: bool,
}

/// Engel tahtaları: yolun enine uzanan alçak kutular
#[derive(Clone, Debug)]
pub struct TerrainConfig {
    /// İlk tahtanın gövdenin başladığı yerden uzaklığı (m)
    pub start_x: f32,
    /// Ardışık tahtaların ön kenarları arası [en az, en çok] (m)
    pub spacing: [f32; 2],
    /// Tahta yüksekliği [en az, en çok] (m)
    pub height: [f32; 2],
    /// Tahtanın ileri doğru derinliği [en az, en çok] (m)
    pub depth: [f32; 2],
    /// Bu uzaklığa kadar tahta dizilir (m)
    pub length: f32,
}

/// Ders planı (müfredat): eğitimde her robot kendi dersinde yürür. Dersi geçen robot bir sonraki
/// denemesine bir üst dersle, kalan robot bir alt dersle başlar; son dersi geçen orada kalır.
#[derive(Clone, Debug)]
pub struct LessonPlan {
    /// Dersler kolaydan zora: her dersin engelleri (`None` = düz zemin)
    pub lessons: Vec<Option<TerrainConfig>>,
    /// Dersi geçmek için gidilecek yol (m); robot sonra düşse de ders geçilmiştir
    pub pass_m: f32,
    /// Bundan az giden robot dersten kalır (m)
    pub fail_m: f32,
    /// Bu kadar saniye ilerleyemeyen (`STUCK_M`'den az) robotun denemesi biter; 0 ise kapalı
    pub stuck_s: f32,
}

/// Yerinde sayma: denemenin en ileri yerini bu kadar geçemeyen robot ilerlememiş sayılır (m)
const STUCK_M: f32 = 0.3;

/// Rastgele itmeler: gövdeye kısa bir itiş (çarpan bir top gibi; bir denetim adımı süren kuvvet)
#[derive(Clone, Debug)]
pub struct PushConfig {
    /// İlk itmenin anı (s) ve itmeler arası süre [en az, en çok] (s)
    pub first_s: f32,
    pub interval: [f32; 2],
    /// İtmenin büyüklüğü [en az, en çok] (N·s)
    pub impulse: [f32; 2],
    /// Yana itmenin payı (0 = yalnızca ileri ya da geri, 1 = yalnızca yana)
    pub lateral: f32,
}

/// Bir tahta: ön kenarı (m), derinliği (m), yüksekliği (m)
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Plank {
    pub x: f32,
    pub depth: f32,
    pub height: f32,
}

/// Tahtanın yana doğru yarı genişliği (m): salonu boydan boya keser, yana kayan robot tahtaların
/// yanından dolaşamaz
pub const PLANK_HALF_WIDTH: f32 = 20.0;

/// Ders planında `lesson` dersinin tahtalarının tohumu: aynı dersteki bütün robotlar aynı tahtalarda
/// yürür (izlenen robotun çevresindekiler de ekrandaki tahtalara basar)
fn lesson_seed(lesson: usize) -> u64 {
    0x1e55_0000 + lesson as u64
}

/// Tahta dizisini tohumdan üretir
pub fn make_planks(t: &TerrainConfig, seed: u64) -> Vec<Plank> {
    let mut rng = Rng::derive(seed, 0x7a51_ab1e);
    let mut out = Vec::new();
    let mut x = t.start_x;
    while x < t.length {
        let h = rng.range(t.height[0], t.height[1]);
        let d = rng.range(t.depth[0], t.depth[1]);
        if h > 0.003 {
            out.push(Plank { x, depth: d, height: h });
        }
        x += rng.range(t.spacing[0], t.spacing[1]).max(d + 0.1);
    }
    out
}

/// `x`'te zeminin yüksekliği (tahtanın üstü ya da 0)
pub fn ground_height(planks: &[Plank], x: f32) -> f32 {
    planks
        .iter()
        .filter(|p| x >= p.x && x <= p.x + p.depth)
        .map(|p| p.height)
        .fold(0.0, f32::max)
}

impl Default for QuadrupedConfig {
    fn default() -> Self {
        QuadrupedConfig {
            dt: 1.0 / 50.0,
            substeps: 2,
            solver_iterations: 4,
            episode_s: 20.0,
            kp: 40.0,
            kd: 2.0,
            max_torque: 25.0,
            hip_default: -0.4,
            hip_range: 0.8,
            knee_default: 0.8,
            knee_range: 0.8,
            fall_height: 0.2,
            min_upright: 0.3,
            end_on_fall: true,
            terrain: None,
            lessons: None,
            pushes: None,
            payload_kg: 0.0,
            payload_jitter_kg: 0.0,
            scanner: false,
            compass: false,
            imu: true,
            joint_speed_sensors: true,
        }
    }
}

impl QuadrupedConfig {
    /// Gözlemin boyu
    pub fn obs_dim(&self) -> usize {
        26 + if self.scanner { 5 } else { 0 } + if self.compass { 2 } else { 0 }
    }
}

struct Robot {
    world: PhysicsWorld,
    torso: RigidBodyHandle,
    ground: ColliderHandle,
    torso_col: ColliderHandle,
    /// Baldır çarpıştırıcıları (ayaklar) ve son adımdaki yer temasları
    feet: [ColliderHandle; 4],
    contacts: [bool; 4],
    torso_contact: bool,
    /// Her eklemin (ebeveyn, çocuk) gövdeleri
    pairs: [(RigidBodyHandle, RigidBodyHandle); 8],
    joints: [MultibodyJointHandle; 8],
    defs: [RevoluteJoint; 8],
    t: u32,
    alive: bool,
    fallen: bool,
    ended_now: bool,
    start_x: f32,
    action_sq: f32,
    /// Tahtalar ve çarpıştırıcıları (zeminle birlikte temas sayılır)
    planks: Vec<Plank>,
    terrain_cols: Vec<ColliderHandle>,
    /// İtme takvimi: (adım, itme) ve sıradaki itmenin sırası
    pushes: Vec<(u32, Vector)>,
    next_push: usize,
    pushed_now: bool,
    last_push: Option<(u32, Vector)>,
    /// Eklemlerin hedef açıları (güç hesabı için)
    targets: [f32; 8],
    /// Gövde yerde ya da devrik; bu adımda düştü (düşünce bitmeyen denemede bir kez)
    down: bool,
    fell_now: bool,
    falls: u32,
    payload: f32,
    /// Bu denemenin dersi (ders planında)
    lesson: usize,
    /// Yerinde sayma: denemede varılan en ileri yer (m) ve oraya varıldığı adım
    mark_x: f32,
    mark_t: u32,
    /// Deneme yerinde sayınca bitti
    stuck: bool,
}

impl Robot {
    fn build(cfg: &QuadrupedConfig, seed: u64, lesson: usize) -> Robot {
        let start_h = start_height(cfg.hip_default, cfg.knee_default);
        let mut w = PhysicsWorld::default();
        w.integration_parameters.dt = cfg.dt / cfg.substeps as f32;
        w.integration_parameters.num_solver_iterations = cfg.solver_iterations;
        let robot_groups = InteractionGroups::new(Group::GROUP_1, Group::GROUP_2, InteractionTestMode::And);
        let ground_groups = InteractionGroups::new(Group::GROUP_2, Group::GROUP_1, InteractionTestMode::And);
        let (_, ground) = w.insert(
            RigidBodyBuilder::fixed().translation(Vector::new(0.0, -0.1, 0.0)),
            ColliderBuilder::cuboid(1000.0, 0.1, 100.0)
                .friction(1.0)
                .collision_groups(ground_groups),
        );
        // Engel tahtaları zeminle aynı grupta
        let terrain = match &cfg.lessons {
            Some(p) => p.lessons.get(lesson).and_then(|t| t.as_ref()),
            None => cfg.terrain.as_ref(),
        };
        let planks = match terrain {
            Some(t) => make_planks(t, if cfg.lessons.is_some() { lesson_seed(lesson) } else { seed }),
            None => Vec::new(),
        };
        let mut terrain_cols = Vec::with_capacity(planks.len());
        for p in &planks {
            let (_, c) = w.insert(
                RigidBodyBuilder::fixed().translation(Vector::new(p.x + 0.5 * p.depth, 0.5 * p.height, 0.0)),
                ColliderBuilder::cuboid(0.5 * p.depth, 0.5 * p.height, PLANK_HALF_WIDTH)
                    .friction(1.0)
                    .collision_groups(ground_groups),
            );
            terrain_cols.push(c);
        }
        let payload = if cfg.payload_kg > 0.0 || cfg.payload_jitter_kg > 0.0 {
            let extra = if cfg.payload_jitter_kg > 0.0 {
                Rng::derive(seed, 0x9a71_0ad5).range(0.0, cfg.payload_jitter_kg)
            } else {
                0.0
            };
            cfg.payload_kg + extra
        } else {
            0.0
        };
        let mut torso_body = RigidBodyBuilder::dynamic().translation(Vector::new(0.0, start_h, 0.0));
        if payload > 0.0 {
            torso_body = torso_body.additional_mass(payload);
        }
        let (torso, torso_col) = w.insert(
            torso_body,
            ColliderBuilder::cuboid(TORSO_HALF[0], TORSO_HALF[1], TORSO_HALF[2])
                .density(350.0)
                .collision_groups(robot_groups),
        );
        let mut pairs = Vec::with_capacity(8);
        let mut joints = Vec::with_capacity(8);
        let mut defs = Vec::with_capacity(8);
        let mut feet = Vec::with_capacity(4);
        for (sx, sz) in [(1.0f32, 1.0f32), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)] {
            let hip = Vector::new(sx * LEG_X, start_h - TORSO_HALF[1], sz * LEG_Z);
            let (thigh, _) = w.insert(
                RigidBodyBuilder::dynamic().translation(hip - Vector::new(0.0, THIGH_HALF, 0.0)),
                ColliderBuilder::capsule_y(THIGH_HALF, THIGH_R)
                    .density(800.0)
                    .friction(1.0)
                    .collision_groups(robot_groups),
            );
            let knee = hip - Vector::new(0.0, 2.0 * THIGH_HALF, 0.0);
            let (shin, shin_col) = w.insert(
                RigidBodyBuilder::dynamic().translation(knee - Vector::new(0.0, SHIN_HALF, 0.0)),
                ColliderBuilder::capsule_y(SHIN_HALF, SHIN_R)
                    .density(700.0)
                    .friction(1.0)
                    .collision_groups(robot_groups),
            );
            let hip_joint = RevoluteJointBuilder::new(Vector::Z)
                .local_anchor1(Vector::new(sx * LEG_X, -TORSO_HALF[1], sz * LEG_Z))
                .local_anchor2(Vector::new(0.0, THIGH_HALF, 0.0))
                .limits([-1.2, 1.2])
                .motor_model(MotorModel::ForceBased)
                .motor_position(cfg.hip_default, cfg.kp, cfg.kd)
                .motor_max_force(cfg.max_torque)
                .contacts_enabled(false)
                .build();
            let knee_joint = RevoluteJointBuilder::new(Vector::Z)
                .local_anchor1(Vector::new(0.0, -THIGH_HALF, 0.0))
                .local_anchor2(Vector::new(0.0, SHIN_HALF, 0.0))
                .limits([-0.2, 2.2])
                .motor_model(MotorModel::ForceBased)
                .motor_position(cfg.knee_default, cfg.kp, cfg.kd)
                .motor_max_force(cfg.max_torque)
                .contacts_enabled(false)
                .build();
            let hj = w
                .insert_multibody_joint(torso, thigh, hip_joint)
                .expect("kalça eklemi eklenemedi");
            let kj = w
                .insert_multibody_joint(thigh, shin, knee_joint)
                .expect("diz eklemi eklenemedi");
            pairs.push((torso, thigh));
            joints.push(hj);
            defs.push(hip_joint);
            pairs.push((thigh, shin));
            joints.push(kj);
            defs.push(knee_joint);
            feet.push(shin_col);
        }
        // Eklemleri varsayılan açılara getir: robot başlangıçta sarsılmadan kendi duruşunda başlasın
        for (j, &h) in joints.iter().enumerate() {
            if let Some((mb, link)) = w.multibody_joints.get_mut(h) {
                if let Some(l) = mb.link_mut(link) {
                    l.joint.apply_displacement(&[cfg.default_angle(j)]);
                }
            }
        }
        if let Some((mb, _)) = w.multibody_joints.get_mut(joints[0]) {
            mb.forward_kinematics(&w.bodies, true);
            mb.update_rigid_bodies(&mut w.bodies, true);
        }
        // İtme takvimi
        let pushes = match &cfg.pushes {
            Some(pc) => {
                let mut rng = Rng::derive(seed, 0x9055_ba11);
                let mut v = Vec::new();
                let mut t = pc.first_s;
                while t < cfg.episode_s {
                    let mag = rng.range(pc.impulse[0], pc.impulse[1]);
                    let fwd = if rng.uniform() < 0.5 { -1.0 } else { 1.0 };
                    let side = if rng.uniform() < 0.5 { -1.0 } else { 1.0 };
                    let (a, b) = (1.0 - pc.lateral, pc.lateral);
                    let n = libm::sqrtf(a * a + b * b).max(1e-6);
                    v.push(((t / cfg.dt).round() as u32, Vector::new(fwd * mag * a / n, 0.0, side * mag * b / n)));
                    t += rng.range(pc.interval[0], pc.interval[1]);
                }
                v
            }
            None => Vec::new(),
        };
        let mut targets = [0.0; 8];
        for (j, x) in targets.iter_mut().enumerate() {
            *x = cfg.default_angle(j);
        }
        Robot {
            world: w,
            torso,
            ground,
            torso_col,
            feet: feet.try_into().unwrap(),
            contacts: [true; 4],
            torso_contact: false,
            pairs: pairs.try_into().unwrap(),
            joints: joints.try_into().unwrap(),
            defs: defs.try_into().unwrap(),
            t: 0,
            alive: true,
            fallen: false,
            ended_now: false,
            start_x: 0.0,
            action_sq: 0.0,
            planks,
            terrain_cols,
            pushes,
            next_push: 0,
            pushed_now: false,
            last_push: None,
            targets,
            down: false,
            fell_now: false,
            falls: 0,
            payload,
            lesson,
            mark_x: 0.0,
            mark_t: 0,
            stuck: false,
        }
    }

    /// Bu denemeden sonra başlanacak ders
    fn next_lesson(&self, cfg: &QuadrupedConfig) -> usize {
        let Some(p) = &cfg.lessons else { return 0 };
        let walked = self.torso_x() - self.start_x;
        if walked >= p.pass_m {
            (self.lesson + 1).min(p.lessons.len().saturating_sub(1))
        } else if walked < p.fail_m {
            self.lesson.saturating_sub(1)
        } else {
            self.lesson
        }
    }

    fn step(&mut self, cfg: &QuadrupedConfig, action: &[f32], episode_steps: u32) {
        self.ended_now = false;
        self.pushed_now = false;
        self.fell_now = false;
        if !self.alive {
            return;
        }
        let mut sq = 0.0;
        for j in 0..8 {
            let a = action[j].clamp(-1.0, 1.0);
            sq += a * a;
            let target = cfg.default_angle(j) + a * cfg.range(j);
            self.targets[j] = target;
            if let Some((mb, link)) = self.world.multibody_joints.get_mut(self.joints[j]) {
                if let Some(l) = mb.link_mut(link) {
                    l.joint
                        .data
                        .set_motor_position(JointAxis::AngX, target, cfg.kp, cfg.kd);
                }
            }
        }
        self.action_sq = sq;
        // İtme: çok gövdeli eklem zincirinde anlık hız değişimi işlenmez; itiş, bir denetim adımı
        // boyunca gövdeye uygulanan kuvvetle verilir (kuvvet × süre = itme)
        let mut pushing = false;
        if let Some(&(at, imp)) = self.pushes.get(self.next_push) {
            if self.t == at {
                self.world.bodies[self.torso].add_force(imp / cfg.dt, true);
                pushing = true;
                self.next_push += 1;
                self.pushed_now = true;
                self.last_push = Some((self.t, imp));
            }
        }
        for _ in 0..cfg.substeps {
            self.world.step();
        }
        if pushing {
            self.world.bodies[self.torso].reset_forces(true);
        }
        self.t += 1;
        for (k, &c) in self.feet.iter().enumerate() {
            self.contacts[k] = self.touching(c);
        }
        self.torso_contact = self.touching(self.torso_col);
        let (h, up) = self.height_upright();
        let down = h < cfg.fall_height || up < cfg.min_upright;
        self.fell_now = down && !self.down;
        if self.fell_now {
            self.falls += 1;
        }
        self.down = down;
        let fallen = down && cfg.end_on_fall;
        let mut stuck = false;
        if let Some(p) = &cfg.lessons {
            let x = self.torso_x() - self.start_x;
            if x >= self.mark_x + STUCK_M {
                self.mark_x = x;
                self.mark_t = self.t;
            }
            stuck = p.stuck_s > 0.0 && self.t - self.mark_t >= (p.stuck_s / cfg.dt).round() as u32;
        }
        if fallen || stuck || self.t >= episode_steps {
            self.alive = false;
            self.fallen = fallen;
            self.stuck = stuck && !fallen;
            self.ended_now = true;
        }
    }

    fn touching(&self, c: ColliderHandle) -> bool {
        let hit = |g: ColliderHandle| self.world.contact_pair(c, g).is_some_and(|p| p.has_any_active_contact());
        hit(self.ground) || self.terrain_cols.iter().any(|&g| hit(g))
    }

    /// Motorların o anki mekanik gücü (W): her eklemde PD torku × eklem hızı
    fn power(&self, cfg: &QuadrupedConfig) -> f32 {
        let mut p = 0.0;
        for j in 0..8 {
            let (a, v) = (self.joint_angle(j), self.joint_velocity(j));
            let tau = (cfg.kp * (self.targets[j] - a) - cfg.kd * v).clamp(-cfg.max_torque, cfg.max_torque);
            p += (tau * v).abs();
        }
        p
    }

    fn torso_x(&self) -> f32 {
        self.world.bodies[self.torso].translation().x
    }

    fn height_upright(&self) -> (f32, f32) {
        let b = &self.world.bodies[self.torso];
        let up = *b.rotation() * Vector::Y;
        (b.translation().y, up.y)
    }

    fn joint_angle(&self, j: usize) -> f32 {
        let (p, c) = self.pairs[j];
        self.defs[j].angle(
            self.world.bodies[p].rotation(),
            self.world.bodies[c].rotation(),
        )
    }

    fn joint_velocity(&self, j: usize) -> f32 {
        let (p, c) = self.pairs[j];
        let bp = &self.world.bodies[p];
        let bc = &self.world.bodies[c];
        let axis = *bp.rotation() * Vector::Z;
        (bc.angvel() - bp.angvel()).dot(axis)
    }

    fn observe(&self, cfg: &QuadrupedConfig, o: &mut [f32]) {
        let b = &self.world.bodies[self.torso];
        let rot = *b.rotation();
        let inv = rot.inverse();
        let g = inv * Vector::new(0.0, -1.0, 0.0);
        let v = inv * b.linvel();
        let w = inv * b.angvel();
        o[0] = b.translation().y;
        o[1..4].copy_from_slice(&[g.x, g.y, g.z]);
        o[4..7].copy_from_slice(&[0.3 * v.x, 0.3 * v.y, 0.3 * v.z]);
        o[7..10].copy_from_slice(&[0.2 * w.x, 0.2 * w.y, 0.2 * w.z]);
        for j in 0..8 {
            o[10 + j] = self.joint_angle(j) - cfg.default_angle(j);
            o[18 + j] = 0.1 * self.joint_velocity(j);
        }
        if !cfg.imu {
            o[1..4].fill(0.0);
            o[7..10].fill(0.0);
        }
        if !cfg.joint_speed_sensors {
            o[18..26].fill(0.0);
        }
        if cfg.scanner {
            let x = b.translation().x;
            for k in 0..5 {
                o[26 + k] = ground_height(&self.planks, x + 0.2 * (k + 1) as f32) / 0.1;
            }
        }
        if cfg.compass {
            let f = rot * Vector::X;
            let k = cfg.obs_dim() - 2;
            o[k] = f.z;
            o[k + 1] = f.x;
        }
    }
}

struct FieldIdx {
    forward_velocity: usize,
    lateral_velocity: usize,
    torso_height: usize,
    upright: usize,
    action_sq_sum: usize,
    foot_contacts: usize,
    torso_contact: usize,
    fallen: usize,
    progress: usize,
    time_alive: usize,
    dt: usize,
    power: usize,
    down: usize,
    pushed: usize,
    planks_crossed: usize,
}

/// Bir robotun en son biten denemesi: düştü mü, dersini geçti mi, yerinde mi saydı, o ana kadar biten
/// deneme sayısı, gövdenin son yeri
#[derive(Clone, Copy, Debug, Default)]
pub struct RobotLastEnd {
    pub fallen: bool,
    /// Ders planında: geçme yolunu yürüdü (sonra düşse de)
    pub passed: bool,
    /// Ders planında: deneme robot yerinde saydığı için bitti
    pub stuck: bool,
    /// Denemenin dersi (ders planında)
    pub lesson: usize,
    pub count: u32,
    pub pos: [f32; 3],
}

pub struct QuadrupedEnv {
    spec: EnvSpec,
    cfg: QuadrupedConfig,
    robots: Vec<Robot>,
    /// Her robotun son biten denemesi (yeni deneme başlasa da kalır; görünüm için)
    last_ends: Vec<RobotLastEnd>,
    episode_steps: u32,
    steps: u64,
    fields: FieldTable,
    f: FieldIdx,
    alive: Vec<bool>,
}

impl QuadrupedEnv {
    pub fn new(cfg: QuadrupedConfig, n: usize) -> Self {
        let mut fields = FieldTable::new(n);
        let f = FieldIdx {
            forward_velocity: fields.define("forward_velocity", 1),
            lateral_velocity: fields.define("lateral_velocity", 1),
            torso_height: fields.define("torso_height", 1),
            upright: fields.define("upright", 1),
            action_sq_sum: fields.define("action_sq_sum", 1),
            foot_contacts: fields.define("foot_contacts", 4),
            torso_contact: fields.define("torso_contact", 1),
            fallen: fields.define("fallen", 1),
            progress: fields.define("progress", 1),
            time_alive: fields.define("time_alive", 1),
            dt: fields.define("dt", 1),
            power: fields.define("power", 1),
            down: fields.define("down", 1),
            pushed: fields.define("pushed", 1),
            planks_crossed: fields.define("planks_crossed", 1),
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let robots = (0..n).map(|_| Robot::build(&cfg, 0, 0)).collect();
        let obs_dim = cfg.obs_dim();
        let mut env = QuadrupedEnv {
            spec: EnvSpec {
                name: "quadruped".into(),
                obs_dim,
                act_dim: 8,
                discrete_actions: 0,
                dt: cfg.dt,
            },
            cfg,
            robots,
            last_ends: vec![RobotLastEnd::default(); n],
            episode_steps,
            steps: 0,
            fields,
            f,
            alive: vec![true; n],
        };
        for i in 0..n {
            env.write_fields(i);
        }
        env
    }

    /// Başlangıçtan bu yana ileri gidilen yol (m)
    pub fn progress(&self, i: usize) -> f32 {
        self.robots[i].world.bodies[self.robots[i].torso].translation().x - self.robots[i].start_x
    }

    pub fn fallen(&self, i: usize) -> bool {
        self.robots[i].fallen
    }

    pub fn steps_alive(&self, i: usize) -> u32 {
        self.robots[i].t
    }

    pub fn episode_steps(&self) -> u32 {
        self.episode_steps
    }

    pub fn config(&self) -> &QuadrupedConfig {
        &self.cfg
    }

    /// `i`. robotun şu anki dersi (ders planı yoksa 0)
    pub fn lesson(&self, i: usize) -> usize {
        self.robots[i].lesson
    }

    /// Ders planında `lesson` dersinin tahtaları (o dersteki bütün robotlar için aynı; plan yoksa ya da
    /// ders düzse boş)
    pub fn lesson_planks(&self, lesson: usize) -> Vec<Plank> {
        match self.cfg.lessons.as_ref().and_then(|p| p.lessons.get(lesson)) {
            Some(Some(t)) => make_planks(t, lesson_seed(lesson)),
            _ => Vec::new(),
        }
    }

    /// Bu denemenin tahtaları
    pub fn planks(&self, i: usize) -> &[Plank] {
        &self.robots[i].planks
    }

    /// Son itme: (adım, itme N·s; fizik ekseninde x ileri, y yukarı, z yan) ve şimdiye kadarki itme sayısı
    pub fn last_push(&self, i: usize) -> (Option<(u32, [f32; 3])>, usize) {
        let r = &self.robots[i];
        (r.last_push.map(|(t, v)| (t, [v.x, v.y, v.z])), r.next_push)
    }

    /// Bu denemedeki düşüş sayısı (düşünce bitmeyen denemede birden çok olabilir)
    pub fn falls(&self, i: usize) -> u32 {
        self.robots[i].falls
    }

    /// Gövde şu an yerde ya da devrik mi
    pub fn is_down(&self, i: usize) -> bool {
        self.robots[i].down
    }

    /// `i`. robotun en son biten denemesi
    pub fn last_end(&self, i: usize) -> RobotLastEnd {
        self.last_ends[i]
    }

    /// Robot şu an yaşıyor mu (deneme sürüyor mu)
    pub fn is_alive(&self, i: usize) -> bool {
        self.robots[i].alive
    }

    /// Bölümün geçen süresi (s)
    pub fn time_s(&self, i: usize) -> f32 {
        self.robots[i].t as f32 * self.cfg.dt
    }

    /// Gövdenin dikliği (1 = dik)
    pub fn upright(&self, i: usize) -> f32 {
        self.robots[i].height_upright().1
    }

    /// Eklem açıları (varsayılan duruştan sapma, rad)
    pub fn joint_offsets(&self, i: usize) -> [f32; 8] {
        let r = &self.robots[i];
        let mut out = [0.0; 8];
        for (j, x) in out.iter_mut().enumerate() {
            *x = r.joint_angle(j) - self.cfg.default_angle(j);
        }
        out
    }

    /// Gövdeye eklenen yük (kg)
    pub fn payload(&self, i: usize) -> f32 {
        self.robots[i].payload
    }

    /// Motorların o anki gücü (W)
    pub fn power(&self, i: usize) -> f32 {
        self.robots[i].power(&self.cfg)
    }

    /// Gövdenin yana kayması (m; fizik ekseninde z)
    pub fn lateral(&self, i: usize) -> f32 {
        self.robots[i].world.bodies[self.robots[i].torso].translation().z
    }

    /// Ayakların yere değip değmediği
    pub fn foot_contacts(&self, i: usize) -> [bool; 4] {
        self.robots[i].contacts
    }

    /// Gövde ve 8 bacak parçasının dünya konumları ve dönüşleri (görüntü için):
    /// [x, y, z, qx, qy, qz, qw] × 9
    pub fn pose(&self, i: usize) -> Vec<f32> {
        let r = &self.robots[i];
        let mut handles = vec![r.torso];
        for (_, c) in r.pairs {
            handles.push(c);
        }
        let mut v = Vec::with_capacity(handles.len() * 7);
        for h in handles {
            let b = &r.world.bodies[h];
            let t = b.translation();
            let q = *b.rotation();
            v.extend_from_slice(&[t.x, t.y, t.z, q.x, q.y, q.z, q.w]);
        }
        v
    }

    fn write_fields(&mut self, i: usize) {
        let r = &self.robots[i];
        let b = &r.world.bodies[r.torso];
        let v = b.linvel();
        let (h, up) = r.height_upright();
        let progress = b.translation().x - r.start_x;
        let fallen = if self.cfg.end_on_fall { r.fallen && r.ended_now } else { r.fell_now };
        let (t, aq) = (r.t, r.action_sq);
        let power = if r.alive || r.ended_now { r.power(&self.cfg) } else { 0.0 };
        let (down, pushed) = (r.down, r.pushed_now);
        let rx = r.torso_x();
        let crossed = r.planks.iter().filter(|p| rx > p.x + p.depth).count() as f32;
        let (contacts, torso_contact) = (r.contacts, r.torso_contact);
        let fl = &mut self.fields;
        for (k, &c) in contacts.iter().enumerate() {
            fl.get_mut(self.f.foot_contacts)[i * 4 + k] = if c { 1.0 } else { 0.0 };
        }
        fl.get_mut(self.f.torso_contact)[i] = if torso_contact { 1.0 } else { 0.0 };
        fl.get_mut(self.f.forward_velocity)[i] = v.x;
        fl.get_mut(self.f.lateral_velocity)[i] = v.z;
        fl.get_mut(self.f.torso_height)[i] = h;
        fl.get_mut(self.f.upright)[i] = up;
        fl.get_mut(self.f.action_sq_sum)[i] = aq;
        fl.get_mut(self.f.fallen)[i] = if fallen { 1.0 } else { 0.0 };
        fl.get_mut(self.f.progress)[i] = progress;
        fl.get_mut(self.f.time_alive)[i] = t as f32 * self.cfg.dt;
        fl.get_mut(self.f.power)[i] = power;
        fl.get_mut(self.f.down)[i] = if down { 1.0 } else { 0.0 };
        fl.get_mut(self.f.pushed)[i] = if pushed { 1.0 } else { 0.0 };
        fl.get_mut(self.f.planks_crossed)[i] = crossed;
        self.alive[i] = self.robots[i].alive;
    }
}

impl BatchEnv for QuadrupedEnv {
    fn spec(&self) -> &EnvSpec {
        &self.spec
    }

    fn num_agents(&self) -> usize {
        self.robots.len()
    }

    fn reset(&mut self, seeds: &[u64]) {
        let cfg = self.cfg.clone();
        self.robots
            .par_iter_mut()
            .zip(seeds.par_iter())
            .for_each(|(r, &s)| *r = Robot::build(&cfg, s, 0));
        for i in 0..self.robots.len() {
            self.write_fields(i);
        }
        self.steps = 0;
    }

    fn reset_agents(&mut self, mask: &[bool], seeds: &[u64]) {
        let cfg = self.cfg.clone();
        self.robots
            .par_iter_mut()
            .zip(mask.par_iter().zip(seeds.par_iter()))
            .for_each(|(r, (&m, &s))| {
                if m {
                    let lesson = r.next_lesson(&cfg);
                    *r = Robot::build(&cfg, s, lesson);
                }
            });
        for i in 0..self.robots.len() {
            if mask[i] {
                self.write_fields(i);
            }
        }
    }

    fn step(&mut self, actions: &[f32]) {
        let cfg = &self.cfg;
        let es = self.episode_steps;
        self.robots
            .par_iter_mut()
            .zip(actions.par_chunks(8))
            .for_each(|(r, a)| r.step(cfg, a, es));
        let pass_m = cfg.lessons.as_ref().map(|p| p.pass_m);
        for i in 0..self.robots.len() {
            self.write_fields(i);
            let r = &self.robots[i];
            if r.ended_now {
                let t = r.world.bodies[r.torso].translation();
                let e = &mut self.last_ends[i];
                e.fallen = r.fallen;
                e.passed = pass_m.is_some_and(|m| t.x - r.start_x >= m);
                e.stuck = r.stuck;
                e.lesson = r.lesson;
                e.count += 1;
                e.pos = [t.x, t.y, t.z];
            }
        }
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        let d = self.spec.obs_dim;
        for (i, r) in self.robots.iter().enumerate() {
            r.observe(&self.cfg, &mut out[i * d..(i + 1) * d]);
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for (i, r) in self.robots.iter().enumerate() {
            let over = r.fallen || r.stuck;
            terminated[i] = r.ended_now && over;
            truncated[i] = r.ended_now && !over;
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
            let r = &self.robots[id as usize];
            let b = &r.world.bodies[r.torso];
            let fwd = *b.rotation() * Vector::X;
            out.ids.push(id);
            out.x.push(b.translation().x);
            out.y.push(-b.translation().z);
            out.heading.push(libm::atan2f(-fwd.z, fwd.x));
            out.alive.push(r.alive);
        }
    }

    fn end_agents(&mut self, mask: &[bool]) {
        for (i, r) in self.robots.iter_mut().enumerate() {
            if mask[i] && r.alive {
                r.alive = false;
                r.ended_now = true;
                self.alive[i] = false;
            }
        }
    }

    fn state_hash(&self) -> u64 {
        let mut h = StateHasher::new();
        h.write_u64(self.steps);
        for i in 0..self.robots.len() {
            for v in self.pose(i) {
                h.write_f32(v);
            }
        }
        h.finish()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn robot_stands_with_default_pose() {
        let mut env = QuadrupedEnv::new(QuadrupedConfig::default(), 1);
        for _ in 0..500 {
            env.step(&[0.0; 8]);
        }
        assert!(env.alive()[0], "robot 10 sn içinde düştü");
        let f = env.fields();
        let h = f.get(f.index("torso_height").unwrap())[0];
        let up = f.get(f.index("upright").unwrap())[0];
        assert!(h > 0.35 && h < 0.45, "gövde yüksekliği {h}");
        assert!(up > 0.99, "gövde devrildi: {up}");
        assert!(env.progress(0).abs() < 0.01, "robot kaydı: {} m", env.progress(0));
    }

    #[test]
    fn joints_follow_motor_targets() {
        let mut env = QuadrupedEnv::new(QuadrupedConfig::default(), 1);
        for _ in 0..100 {
            env.step(&[0.0; 8]);
        }
        let mut obs = vec![0.0; 26];
        env.observations(&mut obs);
        // Eklemler varsayılan duruşta kalmalı (gözlem = varsayılandan sapma)
        for j in 0..8 {
            assert!(obs[10 + j].abs() < 0.1, "eklem {j}: {}", obs[10 + j]);
        }
    }

    #[test]
    fn feet_touch_ground_when_standing() {
        let mut env = QuadrupedEnv::new(QuadrupedConfig::default(), 1);
        for _ in 0..50 {
            env.step(&[0.0; 8]);
        }
        let f = env.fields();
        let feet = f.get(f.index("foot_contacts").unwrap());
        assert_eq!(feet, &[1.0; 4], "ayakta duran robotun dört ayağı da yerde olmalı");
        assert_eq!(f.get(f.index("torso_contact").unwrap())[0], 0.0);
    }

    #[test]
    fn same_actions_same_state() {
        let mut a = QuadrupedEnv::new(QuadrupedConfig::default(), 2);
        let mut b = QuadrupedEnv::new(QuadrupedConfig::default(), 2);
        for k in 0..100 {
            let act: Vec<f32> = (0..16).map(|j| libm::sinf(k as f32 * 0.1 + j as f32)).collect();
            a.step(&act);
            b.step(&act);
        }
        assert_eq!(a.state_hash(), b.state_hash());
    }

    #[test]
    fn options_off_by_default_keep_the_old_robot() {
        let cfg = QuadrupedConfig::default();
        assert!(cfg.end_on_fall && cfg.terrain.is_none() && cfg.pushes.is_none());
        assert!(cfg.imu && cfg.joint_speed_sensors && !cfg.scanner && !cfg.compass);
        assert_eq!(cfg.obs_dim(), 26);
    }

    #[test]
    fn robot_stands_on_a_plank() {
        // Robotun ayaklarının altına 5 cm'lik geniş bir tahta: ayaklar tahtaya basar ve temas sayılır
        let cfg = QuadrupedConfig {
            terrain: Some(TerrainConfig {
                start_x: -0.6,
                spacing: [3.0, 3.0],
                height: [0.05, 0.05],
                depth: [1.2, 1.2],
                length: 0.0,
            }),
            ..QuadrupedConfig::default()
        };
        let mut env = QuadrupedEnv::new(cfg, 1);
        env.reset(&[3]);
        assert_eq!(env.planks(0).len(), 1);
        for _ in 0..100 {
            env.step(&[0.0; 8]);
        }
        assert!(env.alive()[0]);
        assert_eq!(env.foot_contacts(0), [true; 4], "dört ayak da tahtada olmalı");
        let h = env.pose(0)[1];
        assert!(h > 0.44 && h < 0.48, "gövde tahtanın üstünde: {h}");
        assert!((ground_height(env.planks(0), 0.0) - 0.05).abs() < 1e-6);
    }

    fn boards(h: f32) -> Option<TerrainConfig> {
        Some(TerrainConfig {
            start_x: 1.5,
            spacing: [0.9, 1.4],
            height: [0.8 * h, h],
            depth: [0.12, 0.3],
            length: 10.0,
        })
    }

    #[test]
    fn classmates_walk_on_the_same_planks() {
        let cfg = QuadrupedConfig {
            lessons: Some(LessonPlan {
                lessons: vec![boards(0.05), boards(0.1), None],
                pass_m: 4.0,
                fail_m: 2.0,
                stuck_s: 0.0,
            }),
            ..QuadrupedConfig::default()
        };
        let mut env = QuadrupedEnv::new(cfg, 3);
        env.reset(&[1, 2, 3]);
        let first = env.lesson_planks(0);
        assert!(!first.is_empty());
        for i in 0..3 {
            assert_eq!(env.planks(i), &first[..], "aynı dersteki robotlar aynı tahtalarda");
        }
        assert_ne!(env.lesson_planks(1), first);
        assert!(env.lesson_planks(2).is_empty() && env.lesson_planks(9).is_empty());
    }

    #[test]
    fn nobody_walks_around_a_plank() {
        // Robot 20 saniyede 15 m yana kayabiliyor: tahtalar bundan geniş, salonu boydan boya keser
        let cfg = QuadrupedConfig {
            terrain: boards(0.1),
            ..QuadrupedConfig::default()
        };
        let r = Robot::build(&cfg, 1, 0);
        assert_eq!(r.terrain_cols.len(), r.planks.len());
        for (c, p) in r.terrain_cols.iter().zip(&r.planks) {
            let half = r.world.colliders[*c].shape().as_cuboid().unwrap().half_extents;
            assert!((half.y - 0.5 * p.height).abs() < 1e-6 && half.z > 15.0);
        }
    }

    #[test]
    fn lessons_go_up_on_a_pass_and_down_on_a_fail() {
        // Duran robot 1 saniyelik denemede yerinden kıpırdamaz: geçme yolu 0'ın altındaysa her
        // denemede bir ders çıkar, 5 m ise hep kalır
        let plan = |pass_m: f32, fail_m: f32| QuadrupedConfig {
            episode_s: 1.0,
            lessons: Some(LessonPlan {
                lessons: vec![None, boards(0.05), boards(0.1)],
                pass_m,
                fail_m,
                stuck_s: 0.0,
            }),
            ..QuadrupedConfig::default()
        };
        let walk = |env: &mut QuadrupedEnv, seed: u64| {
            while env.alive()[0] {
                env.step(&[0.0; 8]);
            }
            env.reset_agents(&[true], &[seed]);
        };
        let mut env = QuadrupedEnv::new(plan(-0.5, -1.0), 1);
        assert_eq!((env.lesson(0), env.planks(0).len()), (0, 0), "ilk ders düz zemin");
        walk(&mut env, 1);
        assert_eq!(env.lesson(0), 1);
        assert!(!env.planks(0).is_empty() && env.planks(0).iter().all(|p| p.height >= 0.04 - 1e-6 && p.height <= 0.05));
        walk(&mut env, 2);
        walk(&mut env, 3);
        assert_eq!(env.lesson(0), 2, "son dersi geçen orada kalır");
        assert_eq!(env.last_end(0).lesson, 2);
        assert!(env.planks(0).iter().all(|p| p.height > 0.05));
        // Kalan robot bir ders iner, ilk dersin altına inmez; arada kalan aynı dersi yineler
        let cfg = plan(5.0, 1.0);
        let mut r = Robot::build(&cfg, 1, 2);
        assert_eq!(r.next_lesson(&cfg), 1);
        r.lesson = 0;
        assert_eq!(r.next_lesson(&cfg), 0);
        let cfg = plan(5.0, -1.0);
        r.lesson = 1;
        assert_eq!(r.next_lesson(&cfg), 1);
        r.fallen = true;
        assert_eq!(r.next_lesson(&cfg), 1, "yolu ölçülür: düşmek tek başına dersten bırakmaz");
        // Baştan başlatınca herkes ilk derste
        env.reset(&[4]);
        assert_eq!(env.lesson(0), 0);
    }

    /// Bir robotlu ortamı deneme bitene kadar durur hâlde yürüt: kaç adım sürdü, nasıl bitti
    /// (düştü/yerinde saydı, süre doldu/ders geçti)
    fn stand(env: &mut QuadrupedEnv) -> (u32, bool, bool) {
        let mut steps = 0;
        while env.alive()[0] {
            env.step(&[0.0; 8]);
            steps += 1;
        }
        let (mut over, mut cut) = ([false], [false]);
        env.terminations(&mut over, &mut cut);
        (steps, over[0], cut[0])
    }

    #[test]
    fn a_robot_that_gets_nowhere_is_stopped_only_when_asked() {
        let cfg = |stuck_s: f32| QuadrupedConfig {
            episode_s: 1.0,
            lessons: Some(LessonPlan {
                lessons: vec![None, None],
                pass_m: 5.0,
                fail_m: 2.0,
                stuck_s,
            }),
            ..QuadrupedConfig::default()
        };
        let steps = |s: f32| (s / QuadrupedConfig::default().dt).round() as u32;
        let mut env = QuadrupedEnv::new(cfg(0.4), 1);
        env.reset(&[1]);
        assert_eq!(stand(&mut env), (steps(0.4), true, false));
        assert!(env.last_end(0).stuck && !env.last_end(0).passed);
        let mut env = QuadrupedEnv::new(cfg(0.0), 1);
        env.reset(&[1]);
        assert_eq!(stand(&mut env), (steps(1.0), false, true));
        assert!(!env.last_end(0).stuck);
    }

    #[test]
    fn planks_follow_the_seed_and_ranges() {
        let t = TerrainConfig {
            start_x: 1.0,
            spacing: [0.8, 1.6],
            height: [0.02, 0.07],
            depth: [0.1, 0.3],
            length: 20.0,
        };
        let a = make_planks(&t, 1);
        assert_eq!(a, make_planks(&t, 1));
        assert_ne!(a, make_planks(&t, 2));
        assert!(a.len() > 10);
        for w in a.windows(2) {
            assert!(w[1].x - w[0].x >= 0.8 - 1e-4);
        }
        assert!(a.iter().all(|p| p.height >= 0.02 && p.height <= 0.07 && p.depth >= 0.1 && p.depth <= 0.3));
    }

    #[test]
    fn a_push_moves_a_standing_robot() {
        let cfg = QuadrupedConfig {
            pushes: Some(PushConfig {
                first_s: 0.5,
                interval: [100.0, 100.0],
                impulse: [15.0, 15.0],
                lateral: 0.0,
            }),
            ..QuadrupedConfig::default()
        };
        let mut env = QuadrupedEnv::new(cfg, 1);
        env.reset(&[9]);
        let mut pushed_at = None;
        for k in 0..100 {
            env.step(&[0.0; 8]);
            let f = env.fields();
            if f.get(f.index("pushed").unwrap())[0] > 0.5 {
                pushed_at = Some(k);
            }
        }
        assert_eq!(pushed_at, Some(25), "itme 0,5 sn'de (25. adım)");
        assert_eq!(env.last_push(0).1, 1);
        assert!(env.progress(0).abs() > 0.05, "itilen robot yerinden oynamalı: {}", env.progress(0));
    }

    #[test]
    fn payload_makes_the_robot_heavier() {
        let mut light = QuadrupedEnv::new(QuadrupedConfig::default(), 1);
        let mut heavy = QuadrupedEnv::new(
            QuadrupedConfig {
                payload_kg: 4.0,
                ..QuadrupedConfig::default()
            },
            1,
        );
        for _ in 0..200 {
            light.step(&[0.0; 8]);
            heavy.step(&[0.0; 8]);
        }
        assert_eq!(heavy.payload(0), 4.0);
        assert!(heavy.alive()[0]);
        assert!(heavy.pose(0)[1] < light.pose(0)[1] - 0.002, "yüklü gövde biraz çöker");
    }

    #[test]
    fn without_fall_end_the_episode_continues_and_counts_falls() {
        let cfg = QuadrupedConfig {
            end_on_fall: false,
            episode_s: 6.0,
            ..QuadrupedConfig::default()
        };
        let mut env = QuadrupedEnv::new(cfg, 1);
        let mut fall_events = 0;
        let mut k = 0u32;
        while env.alive()[0] {
            // Bacakları sert ve düzensiz oynat: robot devrilir
            let a: Vec<f32> = (0..8).map(|j| if (k / 10 + j) % 2 == 0 { 1.0 } else { -1.0 }).collect();
            env.step(&a);
            let f = env.fields();
            fall_events += f.get(f.index("fallen").unwrap())[0] as u32;
            k += 1;
        }
        assert_eq!(env.steps_alive(0), 300, "deneme süre dolana kadar sürmeli");
        assert!(!env.fallen(0));
        assert_eq!(fall_events, env.falls(0));
        let mut term = [false];
        let mut trunc = [false];
        env.terminations(&mut term, &mut trunc);
        assert!(trunc[0] && !term[0]);
    }

    #[test]
    fn sensors_can_be_switched_off_and_scanner_adds_inputs() {
        let mut full = QuadrupedEnv::new(QuadrupedConfig::default(), 1);
        let cfg = QuadrupedConfig {
            imu: false,
            joint_speed_sensors: false,
            scanner: true,
            ..QuadrupedConfig::default()
        };
        let mut blind = QuadrupedEnv::new(cfg, 1);
        assert_eq!(blind.spec().obs_dim, 31);
        let act: Vec<f32> = (0..8).map(|j| 0.3 * (j as f32 - 3.5) / 3.5).collect();
        for _ in 0..30 {
            full.step(&act);
            blind.step(&act);
        }
        let mut o1 = vec![0.0; 26];
        let mut o2 = vec![0.0; 31];
        full.observations(&mut o1);
        blind.observations(&mut o2);
        assert!(o1[1..4].iter().any(|x| x.abs() > 0.1));
        assert!(o2[1..4].iter().chain(&o2[7..10]).chain(&o2[18..26]).all(|&x| x == 0.0));
        assert_eq!(&o1[10..18], &o2[10..18], "eklem açıları her zaman görünür");
        assert!(o2[26..31].iter().all(|&x| x == 0.0), "tahtasız zeminde tarayıcı 0");
    }

    #[test]
    fn compass_tells_which_way_the_robot_faces() {
        let cfg = QuadrupedConfig { compass: true, ..QuadrupedConfig::default() };
        let mut env = QuadrupedEnv::new(cfg, 1);
        assert_eq!(env.spec().obs_dim, 28);
        let mut o = vec![0.0; 28];
        env.observations(&mut o);
        assert!(o[26].abs() < 1e-5 && (o[27] - 1.0).abs() < 1e-5, "başta yolun yönünde: {:?}", &o[26..]);
        // Sağ ve sol bacaklar ters yöne: robot kendi çevresinde döner
        let mut most = 0.0f32;
        for k in 0..200 {
            let swing = libm::sinf(k as f32 * 0.4);
            let act: Vec<f32> = (0..8)
                .map(|j| {
                    let side = if (j / 2) % 2 == 0 { 1.0 } else { -1.0 };
                    if j % 2 == 0 { side * swing } else { -0.6 * side * libm::cosf(k as f32 * 0.4) }
                })
                .collect();
            env.step(&act);
            if !env.alive()[0] {
                break;
            }
            env.observations(&mut o);
            let p = env.pose(0);
            let ahead = Rotation::from_xyzw(p[3], p[4], p[5], p[6]) * Vector::X;
            assert!((o[26] - ahead.z).abs() < 1e-4 && (o[27] - ahead.x).abs() < 1e-4);
            most = most.max(o[26].abs());
        }
        assert!(most > 0.05, "robot dönünce pusula değişmeli: {most}");
    }

    #[test]
    fn last_end_and_power_are_reported() {
        let mut env = QuadrupedEnv::new(QuadrupedConfig::default(), 1);
        let mut k = 0u32;
        while env.alive()[0] {
            let a: Vec<f32> = (0..8).map(|j| if (k / 10 + j) % 2 == 0 { 1.0 } else { -1.0 }).collect();
            env.step(&a);
            if k == 5 {
                assert!(env.power(0) > 1.0, "motorlar çalışırken güç: {}", env.power(0));
            }
            k += 1;
        }
        let e = env.last_end(0);
        assert_eq!(e.count, 1);
        assert_eq!(e.fallen, env.fallen(0));
        env.reset_agents(&[true], &[1]);
        assert_eq!(env.last_end(0).count, 1, "yeni deneme başlasa da son bitiş kalır");
    }
}
