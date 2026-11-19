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
//! time_alive, dt.
//!
//! Gözlem (26): gövde yüksekliği, gövde ekseninde yerçekimi yönü, gövde ekseninde doğrusal ve
//! açısal hız, 8 eklemin varsayılan duruştan sapması, 8 eklem hızı. Eylem (8, [-1, 1]): eklem
//! hedef açılarının varsayılan duruştan sapması.

use nnsim_core::{BatchEnv, EnvSpec, FieldTable, RenderFrame, StateHasher};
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
        }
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
}

impl Robot {
    fn build(cfg: &QuadrupedConfig) -> Robot {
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
        let (torso, torso_col) = w.insert(
            RigidBodyBuilder::dynamic().translation(Vector::new(0.0, start_h, 0.0)),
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
        }
    }

    fn step(&mut self, cfg: &QuadrupedConfig, action: &[f32], episode_steps: u32) {
        self.ended_now = false;
        if !self.alive {
            return;
        }
        let mut sq = 0.0;
        for j in 0..8 {
            let a = action[j].clamp(-1.0, 1.0);
            sq += a * a;
            let target = cfg.default_angle(j) + a * cfg.range(j);
            if let Some((mb, link)) = self.world.multibody_joints.get_mut(self.joints[j]) {
                if let Some(l) = mb.link_mut(link) {
                    l.joint
                        .data
                        .set_motor_position(JointAxis::AngX, target, cfg.kp, cfg.kd);
                }
            }
        }
        self.action_sq = sq;
        for _ in 0..cfg.substeps {
            self.world.step();
        }
        self.t += 1;
        for (k, &c) in self.feet.iter().enumerate() {
            self.contacts[k] = self.touching(c);
        }
        self.torso_contact = self.touching(self.torso_col);
        let (h, up) = self.height_upright();
        let fallen = h < cfg.fall_height || up < cfg.min_upright;
        if fallen || self.t >= episode_steps {
            self.alive = false;
            self.fallen = fallen;
            self.ended_now = true;
        }
    }

    fn touching(&self, c: ColliderHandle) -> bool {
        self.world
            .contact_pair(c, self.ground)
            .is_some_and(|p| p.has_any_active_contact())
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
}

pub struct QuadrupedEnv {
    spec: EnvSpec,
    cfg: QuadrupedConfig,
    robots: Vec<Robot>,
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
        };
        fields.get_mut(f.dt).fill(cfg.dt);
        let episode_steps = (cfg.episode_s / cfg.dt).round() as u32;
        let robots = (0..n).map(|_| Robot::build(&cfg)).collect();
        let mut env = QuadrupedEnv {
            spec: EnvSpec {
                name: "quadruped".into(),
                obs_dim: 26,
                act_dim: 8,
                discrete_actions: 0,
                dt: cfg.dt,
            },
            cfg,
            robots,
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
        let fallen = r.fallen && r.ended_now;
        let (t, aq) = (r.t, r.action_sq);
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

    fn reset(&mut self, _seeds: &[u64]) {
        let cfg = self.cfg.clone();
        self.robots.par_iter_mut().for_each(|r| *r = Robot::build(&cfg));
        for i in 0..self.robots.len() {
            self.write_fields(i);
        }
        self.steps = 0;
    }

    fn reset_agents(&mut self, mask: &[bool], _seeds: &[u64]) {
        let cfg = self.cfg.clone();
        self.robots
            .par_iter_mut()
            .zip(mask.par_iter())
            .for_each(|(r, &m)| {
                if m {
                    *r = Robot::build(&cfg);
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
        for i in 0..self.robots.len() {
            self.write_fields(i);
        }
        self.steps += 1;
    }

    fn fields(&self) -> &FieldTable {
        &self.fields
    }

    fn observations(&self, out: &mut [f32]) {
        for (i, r) in self.robots.iter().enumerate() {
            r.observe(&self.cfg, &mut out[i * 26..(i + 1) * 26]);
        }
    }

    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]) {
        for (i, r) in self.robots.iter().enumerate() {
            terminated[i] = r.ended_now && r.fallen;
            truncated[i] = r.ended_now && !r.fallen;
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
}


