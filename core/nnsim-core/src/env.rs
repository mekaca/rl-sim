//! Toplu ortam arayüzü. Bir ortam aynı anda N ajanı simüle eder; tüm durum
//! "diziler yapısı" (SoA) biçiminde tutulur.

/// Ortamın sabit tanımı.
#[derive(Clone, Debug)]
pub struct EnvSpec {
    pub name: String,
    /// Ajan başına gözlem boyutu
    pub obs_dim: usize,
    /// Ajan başına eylem boyutu. Sürekli eylemler [-1, 1] aralığındadır.
    pub act_dim: usize,
    /// 0 ise eylemler süreklidir; değilse tek bir ayrık eylem vardır (`act_dim` = 1) ve
    /// değeri 0..`discrete_actions` arasında bir tam sayıdır (kayan nokta olarak verilir).
    pub discrete_actions: usize,
    /// Sabit zaman adımı (saniye)
    pub dt: f32,
}

/// Ödül programlarının okuduğu adlandırılmış durum alanları.
/// Her alan N ajan × `width` değer tutar (sensör dizileri için width > 1).
#[derive(Clone, Debug, Default)]
pub struct FieldTable {
    names: Vec<&'static str>,
    widths: Vec<usize>,
    data: Vec<Vec<f32>>,
    n: usize,
}

impl FieldTable {
    pub fn new(n: usize) -> Self {
        FieldTable {
            n,
            ..Default::default()
        }
    }

    /// Yeni bir alan tanımlar ve dizinini döndürür.
    pub fn define(&mut self, name: &'static str, width: usize) -> usize {
        assert!(self.index(name).is_none(), "alan iki kez tanımlandı: {name}");
        self.names.push(name);
        self.widths.push(width);
        self.data.push(vec![0.0; self.n * width]);
        self.names.len() - 1
    }

    pub fn index(&self, name: &str) -> Option<usize> {
        self.names.iter().position(|n| *n == name)
    }

    pub fn names(&self) -> &[&'static str] {
        &self.names
    }

    pub fn width(&self, idx: usize) -> usize {
        self.widths[idx]
    }

    pub fn get(&self, idx: usize) -> &[f32] {
        &self.data[idx]
    }

    pub fn get_mut(&mut self, idx: usize) -> &mut [f32] {
        &mut self.data[idx]
    }

    /// Ajan sayısı
    pub fn num_agents(&self) -> usize {
        self.n
    }
}

/// Görüntü için seçilmiş ajanların pozları. Faz 1'deki ortamlar düzlemsel olduğundan
/// 2D konum ve yön yeterli; 3D kabuk ajanları yere oturtur.
#[derive(Clone, Debug, Default)]
pub struct RenderFrame {
    pub ids: Vec<u32>,
    pub x: Vec<f32>,
    pub y: Vec<f32>,
    pub heading: Vec<f32>,
    pub alive: Vec<bool>,
}

/// Toplu ortam. Ödül ortamın içinde hesaplanmaz: ortam yalnızca alanları yayınlar,
/// ödül programı (`RewardFn`, ileride ödül dili) bu alanlardan ödülü hesaplar.
pub trait BatchEnv {
    fn spec(&self) -> &EnvSpec;

    fn num_agents(&self) -> usize;

    /// Tüm ajanları sıfırlar. Tohumlar ajan başına başlangıç rastgeleliğini belirler.
    fn reset(&mut self, seeds: &[u64]);

    /// Yalnızca `mask` ile seçilen ajanları sıfırlar (PPO'nun kesintisiz deneyim toplaması için).
    fn reset_agents(&mut self, mask: &[bool], seeds: &[u64]);

    /// N × act_dim eylemi uygular ve fiziği bir adım ilerletir. Bitmiş ajanlar donmuş kalır.
    fn step(&mut self, actions: &[f32]);

    fn fields(&self) -> &FieldTable;

    /// N × obs_dim gözlem yazar.
    fn observations(&self, out: &mut [f32]);

    /// Son adımda biten ajanlar: başarısızlık (`terminated`) ya da süre dolumu (`truncated`).
    fn terminations(&self, terminated: &mut [bool], truncated: &mut [bool]);

    /// Hâlâ devam eden ajanlar
    fn alive(&self) -> &[bool];

    fn render_state(&self, ids: &[u32], out: &mut RenderFrame);

    /// Ödül programının isteğiyle (`end_episode()`) ajanların denemesini bitirir.
    fn end_agents(&mut self, mask: &[bool]);

    /// Determinizm testi için tüm durumun özeti
    fn state_hash(&self) -> u64;
}

/// Ödül programındaki bir terim: kaynakta `r += …` ya da `r -= …` satırı
#[derive(Clone, Debug, PartialEq)]
pub struct TermInfo {
    /// Terimin kaynak metni (ör. `W * s.forward_velocity`)
    pub label: String,
    /// Kaynak satır numarası (Canlı Kod'da değerin yazılacağı satır)
    pub line: u32,
    /// `-=` ile mi eklendi
    pub negative: bool,
}

/// Ödül programı: alanlardan ajan başına adım ödülü hesaplar.
pub trait RewardFn: Send {
    /// Ödülün okunabilir adı (Canlı Kod ve raporlar için)
    fn name(&self) -> &str;

    fn compute(&mut self, fields: &FieldTable, out: &mut [f32]);

    /// Son `compute` çağrısında denemesi bitirilmek istenen ajanlar (`end_episode()`)
    fn end_requests(&self) -> Option<&[bool]> {
        None
    }

    /// Ödülün terimleri (Canlı Kod'un ödül çubukları için)
    fn terms(&self) -> &[TermInfo] {
        &[]
    }

    /// Son `compute` çağrısındaki terim katkıları: ajan × terim
    fn term_values(&self) -> &[f32] {
        &[]
    }
}
