//! NN-SIM GPU denemesi: tam bağlantılı ağın ileri ve geri geçişi ile Adam adımı wgpu üzerinde.
//!
//! Amaç bir karar vermek: "GPU'da sinir ağı eğitimi değer mi?" Parametre düzeni `nnsim-nn` ile
//! aynıdır (katman başına önce ağırlıklar çıkış × giriş, satır öncelikli; sonra sapmalar). Böylece
//! aynı başlangıç ağırlıklarından CPU ve GPU sonuçları karşılaştırılabilir. GPU'da toplama sırası
//! ve donanım farklı olduğundan sonuçlar bit düzeyinde aynı değildir; puanlanan değerlendirme bu
//! yüzden her zaman CPU'da kalır.
//!
//! Ağ sabit bir toplu boyut için kurulur: tamponlar ve bağlama grupları baştan hazırlanır, her
//! eğitim adımı tek bir komut kodlayıcısına yazılıp tek seferde gönderilir.

pub mod shaders;

use wgpu::util::DeviceExt;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Act {
    Tanh,
    Relu,
    Linear,
}

impl Act {
    fn mode(self) -> u32 {
        match self {
            Act::Tanh => 1,
            Act::Relu => 2,
            Act::Linear => 3,
        }
    }
}

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
struct Dims {
    m: u32,
    n: u32,
    k: u32,
    a_rs: u32,
    a_cs: u32,
    b_rs: u32,
    b_cs: u32,
    mode: u32,
}

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
struct P4 {
    a: u32,
    b: u32,
    c: u32,
    d: u32,
}

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
struct AdamP {
    len: u32,
    _a: u32,
    _b: u32,
    _c: u32,
    step: f32,
    inv_sqrt_bc2: f32,
    beta1: f32,
    beta2: f32,
    eps: f32,
    _d: f32,
    _e: f32,
    _f: f32,
}

/// GPU aygıtı ve derlenmiş çekirdekler
pub struct Gpu {
    pub device: wgpu::Device,
    pub queue: wgpu::Queue,
    /// Ekran kartının adı ve arka uç (ör. "Apple M4 Pro (Metal)")
    pub name: String,
    matmul: wgpu::ComputePipeline,
    act_grad: wgpu::ComputePipeline,
    bias_grad: wgpu::ComputePipeline,
    mse_grad: wgpu::ComputePipeline,
    adam: wgpu::ComputePipeline,
}

fn pipeline(device: &wgpu::Device, src: &str, label: &str) -> wgpu::ComputePipeline {
    let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some(label),
        source: wgpu::ShaderSource::Wgsl(src.into()),
    });
    device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some(label),
        layout: None,
        module: &module,
        entry_point: Some("main"),
        compilation_options: Default::default(),
        cache: None,
    })
}

impl Gpu {
    /// Varsayılan (yüksek başarımlı) ekran kartını açar.
    pub fn new() -> Result<Gpu, String> {
        pollster::block_on(async {
            let instance =
                wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle());
            let adapter = instance
                .request_adapter(&wgpu::RequestAdapterOptions {
                    power_preference: wgpu::PowerPreference::HighPerformance,
                    ..Default::default()
                })
                .await
                .map_err(|e| format!("GPU bulunamadı: {e}"))?;
            let info = adapter.get_info();
            let (device, queue) = adapter
                .request_device(&wgpu::DeviceDescriptor {
                    label: Some("nnsim"),
                    required_features: wgpu::Features::empty(),
                    required_limits: adapter.limits(),
                    experimental_features: wgpu::ExperimentalFeatures::disabled(),
                    memory_hints: wgpu::MemoryHints::Performance,
                    trace: wgpu::Trace::Off,
                })
                .await
                .map_err(|e| format!("GPU aygıtı açılamadı: {e}"))?;
            let gpu = Gpu {
                matmul: pipeline(&device, shaders::MATMUL, "matmul"),
                act_grad: pipeline(&device, shaders::ACT_GRAD, "act_grad"),
                bias_grad: pipeline(&device, shaders::BIAS_GRAD, "bias_grad"),
                mse_grad: pipeline(&device, shaders::MSE_GRAD, "mse_grad"),
                adam: pipeline(&device, shaders::ADAM, "adam"),
                device,
                queue,
                name: format!("{} ({:?})", info.name, info.backend),
            };
            Ok(gpu)
        })
    }

    /// Gönderilen tüm işlerin bitmesini bekler.
    pub fn wait(&self) {
        let _ = self.device.poll(wgpu::PollType::wait_indefinitely());
    }

    fn storage(&self, label: &str, data: &[f32]) -> wgpu::Buffer {
        self.device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some(label),
            contents: bytemuck::cast_slice(data),
            usage: wgpu::BufferUsages::STORAGE
                | wgpu::BufferUsages::COPY_DST
                | wgpu::BufferUsages::COPY_SRC,
        })
    }

    fn zeros(&self, label: &str, len: usize) -> wgpu::Buffer {
        self.storage(label, &vec![0.0f32; len.max(1)])
    }

    fn uniform<T: bytemuck::Pod>(&self, label: &str, v: &T) -> wgpu::Buffer {
        self.device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some(label),
            contents: bytemuck::bytes_of(v),
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
        })
    }

    fn bind(&self, pipe: &wgpu::ComputePipeline, bufs: &[&wgpu::Buffer]) -> wgpu::BindGroup {
        let layout = pipe.get_bind_group_layout(0);
        let entries: Vec<wgpu::BindGroupEntry> = bufs
            .iter()
            .enumerate()
            .map(|(i, b)| wgpu::BindGroupEntry {
                binding: i as u32,
                resource: b.as_entire_binding(),
            })
            .collect();
        self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &layout,
            entries: &entries,
        })
    }

    /// Bir tamponu CPU'ya okur.
    pub fn read(&self, buf: &wgpu::Buffer, len: usize) -> Vec<f32> {
        let size = (len * 4) as u64;
        let staging = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("okuma"),
            size,
            usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let mut enc = self.device.create_command_encoder(&Default::default());
        enc.copy_buffer_to_buffer(buf, 0, &staging, 0, size);
        self.queue.submit([enc.finish()]);
        staging.map_async(wgpu::MapMode::Read, .., |_| {});
        self.wait();
        let out = {
            let view = staging.get_mapped_range(..).expect("okuma tamponu eşlenemedi");
            bytemuck::cast_slice::<u8, f32>(&view).to_vec()
        };
        staging.unmap();
        out
    }
}

/// Bir hesaplama çağrısı: çekirdek, bağlama grubu, iş grubu sayısı
struct Dispatch {
    kind: Kernel,
    bind: wgpu::BindGroup,
    groups: [u32; 3],
}

#[derive(Clone, Copy)]
enum Kernel {
    MatMul,
    ActGrad,
    BiasGrad,
    MseGrad,
    Adam,
}

/// Elemanlar üzerinde gezen çekirdeklerin iş grubu sayısı (ızgara adımlı döngü)
fn elem_groups(len: usize) -> [u32; 3] {
    [((len + 255) / 256).clamp(1, 4096) as u32, 1, 1]
}

/// GPU'da yaşayan tam bağlantılı ağ, sabit toplu boyut için
pub struct GpuMlp {
    sizes: Vec<usize>,
    batch: usize,
    w: Vec<wgpu::Buffer>,
    b: Vec<wgpu::Buffer>,
    input: wgpu::Buffer,
    output: wgpu::Buffer,
    target: wgpu::Buffer,
    adam_u: Vec<(wgpu::Buffer, u32)>,
    forward: Vec<Dispatch>,
    backward: Vec<Dispatch>,
    adam: Vec<Dispatch>,
    t: u32,
    pub lr: f32,
    pub beta1: f32,
    pub beta2: f32,
    pub eps: f32,
    // tamponlar bağlama gruplarında kullanılıyor; yaşam süreleri için tutulur
    _keep: Vec<wgpu::Buffer>,
}

impl GpuMlp {
    /// `params`: `nnsim-nn::Mlp` ile aynı düzende başlangıç parametreleri
    pub fn new(
        gpu: &Gpu,
        sizes: &[usize],
        hidden: Act,
        out: Act,
        batch: usize,
        params: &[f32],
        lr: f32,
    ) -> GpuMlp {
        let nl = sizes.len() - 1;
        let mut keep = Vec::new();
        let mut w = Vec::new();
        let mut b = Vec::new();
        let mut gw = Vec::new();
        let mut gb = Vec::new();
        let mut off = 0;
        for l in 0..nl {
            let (fi, fo) = (sizes[l], sizes[l + 1]);
            w.push(gpu.storage("w", &params[off..off + fi * fo]));
            off += fi * fo;
            b.push(gpu.storage("b", &params[off..off + fo]));
            off += fo;
            gw.push(gpu.zeros("gw", fi * fo));
            gb.push(gpu.zeros("gb", fo));
        }
        assert_eq!(off, params.len(), "parametre sayısı katmanlarla uyuşmuyor");
        let acts: Vec<wgpu::Buffer> = sizes.iter().map(|&s| gpu.zeros("act", batch * s)).collect();
        let deltas: Vec<wgpu::Buffer> = sizes.iter().map(|&s| gpu.zeros("delta", batch * s)).collect();
        let target = gpu.zeros("target", batch * sizes[nl]);
        let dummy = gpu.zeros("dummy", 1);

        let act_of = |l: usize| if l == nl - 1 { out } else { hidden };
        let mm = |m: usize, n: usize, k: usize, a_rs: usize, a_cs: usize, b_rs: usize, b_cs: usize, mode: u32| Dims {
            m: m as u32,
            n: n as u32,
            k: k as u32,
            a_rs: a_rs as u32,
            a_cs: a_cs as u32,
            b_rs: b_rs as u32,
            b_cs: b_cs as u32,
            mode,
        };
        let mm_groups = |m: usize, n: usize| [((n + 63) / 64) as u32, ((m + 63) / 64) as u32, 1];

        // İleri geçiş: A[l+1] = f(A[l] · Wᵀ + b)
        let mut forward = Vec::new();
        for l in 0..nl {
            let (fi, fo) = (sizes[l], sizes[l + 1]);
            let u = gpu.uniform("dims", &mm(batch, fo, fi, fi, 1, 1, fi, act_of(l).mode()));
            forward.push(Dispatch {
                kind: Kernel::MatMul,
                bind: gpu.bind(&gpu.matmul, &[&u, &acts[l], &w[l], &b[l], &acts[l + 1]]),
                groups: mm_groups(batch, fo),
            });
            keep.push(u);
        }

        // Kayıp gradyanı ve geri yayılım
        let mut backward = Vec::new();
        let out_len = batch * sizes[nl];
        let u = gpu.uniform("mse", &P4 { a: out_len as u32, b: batch as u32, c: 0, d: 0 });
        backward.push(Dispatch {
            kind: Kernel::MseGrad,
            bind: gpu.bind(&gpu.mse_grad, &[&u, &acts[nl], &target, &deltas[nl]]),
            groups: elem_groups(out_len),
        });
        keep.push(u);
        for l in (0..nl).rev() {
            let (fi, fo) = (sizes[l], sizes[l + 1]);
            // dZ = dA ⊙ f'(A)
            let len = batch * fo;
            let u = gpu.uniform("actg", &P4 { a: len as u32, b: act_of(l).mode(), c: 0, d: 0 });
            backward.push(Dispatch {
                kind: Kernel::ActGrad,
                bind: gpu.bind(&gpu.act_grad, &[&u, &acts[l + 1], &deltas[l + 1]]),
                groups: elem_groups(len),
            });
            keep.push(u);
            // gW = dZᵀ · A[l]   (çıkış × giriş)
            let u = gpu.uniform("gw", &mm(fo, fi, batch, 1, fo, fi, 1, 0));
            backward.push(Dispatch {
                kind: Kernel::MatMul,
                bind: gpu.bind(&gpu.matmul, &[&u, &deltas[l + 1], &acts[l], &dummy, &gw[l]]),
                groups: mm_groups(fo, fi),
            });
            keep.push(u);
            // gb = Σ_satır dZ
            let u = gpu.uniform("gb", &P4 { a: batch as u32, b: fo as u32, c: 0, d: 0 });
            backward.push(Dispatch {
                kind: Kernel::BiasGrad,
                bind: gpu.bind(&gpu.bias_grad, &[&u, &deltas[l + 1], &gb[l]]),
                groups: [((fo + 63) / 64) as u32, 1, 1],
            });
            keep.push(u);
            // dA[l] = dZ · W   (toplu × giriş)
            if l > 0 {
                let u = gpu.uniform("dx", &mm(batch, fi, fo, fo, 1, fi, 1, 0));
                backward.push(Dispatch {
                    kind: Kernel::MatMul,
                    bind: gpu.bind(&gpu.matmul, &[&u, &deltas[l + 1], &w[l], &dummy, &deltas[l]]),
                    groups: mm_groups(batch, fi),
                });
                keep.push(u);
            }
        }

        // Adam: her ağırlık ve sapma tamponu için
        let mut adam = Vec::new();
        let mut adam_u = Vec::new();
        for l in 0..nl {
            for (p, g) in [(&w[l], &gw[l]), (&b[l], &gb[l])] {
                let len = (p.size() / 4) as usize;
                let m = gpu.zeros("m", len);
                let v = gpu.zeros("v", len);
                let u = gpu.uniform("adam", &AdamP::zeroed_len(len as u32));
                adam.push(Dispatch {
                    kind: Kernel::Adam,
                    bind: gpu.bind(&gpu.adam, &[&u, g, p, &m, &v]),
                    groups: elem_groups(len),
                });
                adam_u.push((u, len as u32));
                keep.push(m);
                keep.push(v);
            }
        }
        keep.extend(gw);
        keep.extend(gb);
        let input = acts[0].clone();
        let output = acts[nl].clone();
        keep.extend(acts);
        keep.extend(deltas);
        keep.push(dummy);

        GpuMlp {
            sizes: sizes.to_vec(),
            batch,
            w,
            b,
            input,
            output,
            target,
            adam_u,
            forward,
            backward,
            adam,
            t: 0,
            lr,
            beta1: 0.9,
            beta2: 0.999,
            eps: 1e-5,
            _keep: keep,
        }
    }

    pub fn batch(&self) -> usize {
        self.batch
    }

    /// Toplu girişi (toplu × giriş) yükler.
    pub fn upload_input(&self, gpu: &Gpu, x: &[f32]) {
        assert_eq!(x.len(), self.batch * self.sizes[0]);
        gpu.queue.write_buffer(&self.input, 0, bytemuck::cast_slice(x));
    }

    /// Ölçüm kaybının hedeflerini (toplu × çıkış) yükler.
    pub fn upload_target(&self, gpu: &Gpu, t: &[f32]) {
        assert_eq!(t.len(), self.batch * self.sizes[self.sizes.len() - 1]);
        gpu.queue.write_buffer(&self.target, 0, bytemuck::cast_slice(t));
    }

    fn encode(gpu: &Gpu, enc: &mut wgpu::CommandEncoder, list: &[Dispatch]) {
        let mut pass = enc.begin_compute_pass(&wgpu::ComputePassDescriptor {
            label: None,
            timestamp_writes: None,
        });
        for d in list {
            let pipe = match d.kind {
                Kernel::MatMul => &gpu.matmul,
                Kernel::ActGrad => &gpu.act_grad,
                Kernel::BiasGrad => &gpu.bias_grad,
                Kernel::MseGrad => &gpu.mse_grad,
                Kernel::Adam => &gpu.adam,
            };
            pass.set_pipeline(pipe);
            pass.set_bind_group(0, &d.bind, &[]);
            pass.dispatch_workgroups(d.groups[0], d.groups[1], d.groups[2]);
        }
    }

    /// İleri geçiş; çıktı GPU'da kalır.
    pub fn forward(&self, gpu: &Gpu) {
        let mut enc = gpu.device.create_command_encoder(&Default::default());
        Self::encode(gpu, &mut enc, &self.forward);
        gpu.queue.submit([enc.finish()]);
    }

    /// İleri geçiş ve çıktının CPU'ya okunması (eylem seçimi için gidiş-dönüş)
    pub fn forward_read(&self, gpu: &Gpu) -> Vec<f32> {
        self.forward(gpu);
        gpu.read(&self.output, self.batch * self.sizes[self.sizes.len() - 1])
    }

    /// Bir eğitim adımını kuyruğa yazar: ileri geçiş, kayıp gradyanı (0,5·Σ(y−t)²/toplu),
    /// geri yayılım ve Adam. Beklemez; `Gpu::wait` ile beklenir.
    pub fn train_step(&mut self, gpu: &Gpu) {
        self.t += 1;
        let bc1 = 1.0 - self.beta1.powi(self.t as i32);
        let bc2 = 1.0 - self.beta2.powi(self.t as i32);
        for (u, len) in &self.adam_u {
            let p = AdamP {
                len: *len,
                step: self.lr / bc1,
                inv_sqrt_bc2: 1.0 / bc2.sqrt(),
                beta1: self.beta1,
                beta2: self.beta2,
                eps: self.eps,
                ..AdamP::zeroed_len(*len)
            };
            gpu.queue.write_buffer(u, 0, bytemuck::bytes_of(&p));
        }
        let mut enc = gpu.device.create_command_encoder(&Default::default());
        Self::encode(gpu, &mut enc, &self.forward);
        Self::encode(gpu, &mut enc, &self.backward);
        Self::encode(gpu, &mut enc, &self.adam);
        gpu.queue.submit([enc.finish()]);
    }

    /// Parametreleri `nnsim-nn` düzeninde CPU'ya okur.
    pub fn download_params(&self, gpu: &Gpu) -> Vec<f32> {
        let mut out = Vec::new();
        for l in 0..self.sizes.len() - 1 {
            let (fi, fo) = (self.sizes[l], self.sizes[l + 1]);
            out.extend(gpu.read(&self.w[l], fi * fo));
            out.extend(gpu.read(&self.b[l], fo));
        }
        out
    }
}

impl AdamP {
    fn zeroed_len(len: u32) -> AdamP {
        AdamP {
            len,
            _a: 0,
            _b: 0,
            _c: 0,
            step: 0.0,
            inv_sqrt_bc2: 1.0,
            beta1: 0.9,
            beta2: 0.999,
            eps: 1e-5,
            _d: 0.0,
            _e: 0.0,
            _f: 0.0,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use nnsim_core::Rng;
    use nnsim_nn::{Activation, Adam, Cache, Mlp};

    /// GPU'daki bir eğitim adımı, `nnsim-nn` ile CPU'da yapılan adımla (toplama sırası farkı dışında)
    /// aynı sonucu vermeli. Ekran kartı yoksa test atlanır.
    #[test]
    fn one_train_step_matches_cpu() {
        let Ok(gpu) = Gpu::new() else {
            eprintln!("GPU yok, test atlandı");
            return;
        };
        let sizes = [5usize, 70, 66, 3];
        let batch = 37;
        let cpu = Mlp::with_output(&sizes, Activation::Tanh, Activation::Linear);
        let mut rng = Rng::new(5);
        let mut params = vec![0.0; cpu.param_count()];
        cpu.init(&mut rng, &mut params);
        let x: Vec<f32> = (0..batch * sizes[0]).map(|_| rng.range(-1.0, 1.0)).collect();
        let t: Vec<f32> = (0..batch * 3).map(|_| rng.range(-1.0, 1.0)).collect();
        let lr = 1e-2;

        // CPU
        let mut p_cpu = params.clone();
        let mut opt = Adam::new(p_cpu.len(), lr);
        let mut cache = Cache::default();
        for _ in 0..3 {
            cpu.forward_batch(&p_cpu, &x, batch, &mut cache);
            let dout: Vec<f32> = cache.acts.last().unwrap().iter().zip(&t).map(|(y, t)| (y - t) / batch as f32).collect();
            let mut grad = vec![0.0; p_cpu.len()];
            cpu.backward_batch(&p_cpu, &mut cache, batch, &dout, &mut grad);
            opt.step(&mut p_cpu, &grad);
        }

        // GPU
        let mut g = GpuMlp::new(&gpu, &sizes, Act::Tanh, Act::Linear, batch, &params, lr);
        g.upload_input(&gpu, &x);
        g.upload_target(&gpu, &t);
        for _ in 0..3 {
            g.train_step(&gpu);
        }
        gpu.wait();
        let p_gpu = g.download_params(&gpu);
        let mut worst = 0.0f32;
        for (a, b) in p_cpu.iter().zip(&p_gpu) {
            worst = worst.max((a - b).abs());
        }
        assert!(worst < 1e-4, "en büyük fark {worst}");
        // İleri geçiş de aynı olmalı
        cpu.forward_batch(&p_cpu, &x, batch, &mut cache);
        let y = g.forward_read(&gpu);
        let mut worst_y = 0.0f32;
        for (a, b) in cache.acts.last().unwrap().iter().zip(&y) {
            worst_y = worst_y.max((a - b).abs());
        }
        assert!(worst_y < 1e-4, "çıktı farkı {worst_y}");
        eprintln!("{}: parametre farkı {worst:e}, çıktı farkı {worst_y:e}", gpu.name);
    }
}
