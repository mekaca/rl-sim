extends RefCounted
## Arayüz sesleri: dosya yok, her ses ilk çalındığında kodla üretilir (kısa, yumuşak sentez sesleri)
## ve saklanır. Kullanım: `Ses.play("tik")`. Ses düzeyi Ayarlar'dan gelir (`set_volume`, 0–1; ana
## veri yoluna uygulanır). Başsız koşularda (testler) hiçbir şey çalmaz.
##
## Sesler:
##   uzerinde  fare bir düğmenin üstüne gelince (çok kısa, çok kısık)
##   tik       sıradan düğme
##   secim     seçenek ya da sekme seçimi
##   onay      ana düğme (ilerle)
##   geri      geri dönüş
##   hata      devre dışı düğmeye basma
##   nesil     eğitimde bir nesil (tur) bitti
##   yildiz    yıldız kazanıldı (perde: kaçıncı yıldız)
##   basari    seviye geçildi, kilit açıldı (arpej)
##   gecis     ekran değişimi (yumuşak hışırtı)

const RATE := 22050
const POOL := 6
## Üst üste gelme sesleri arasındaki en kısa süre (ms)
const HOVER_GAP_MS := 45

static var _streams := {}
static var _players: Array = []
static var _next := 0
static var _last_hover := 0
static var volume := 0.8


static func _silent() -> bool:
	return DisplayServer.get_name() == "headless" or volume <= 0.001


## Ana veri yolunun ses düzeyi (0 = sessiz)
static func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_mute(0, volume <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))


## Çalarları açılışta hazırlar (ilk ses kaybolmasın). Kök düğüm o anda kurulduğu için ekleme ertelenir.
static func prepare() -> void:
	if not _players.is_empty() or DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.name = "ArayuzSesi%d" % i
		tree.root.add_child.call_deferred(p)
		_players.append(p)


static func play(name: String, pitch: float = 1.0) -> void:
	if _silent():
		return
	if name == "uzerinde":
		var now := Time.get_ticks_msec()
		if now - _last_hover < HOVER_GAP_MS:
			return
		_last_hover = now
	prepare()
	if _players.is_empty():
		return
	var s := _stream(name)
	if s == null:
		return
	var pl: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	if not pl.is_inside_tree():
		return
	pl.stream = s
	pl.pitch_scale = pitch
	pl.play()


static func _stream(name: String) -> AudioStreamWAV:
	if _streams.has(name):
		return _streams[name]
	var samples := PackedFloat32Array()
	match name:
		"uzerinde":
			samples = _tone(2200.0, 2000.0, 0.035, 0.002, 0.010, 0.05, 0.0)
		"tik":
			samples = _mix([_tone(1250.0, 820.0, 0.07, 0.002, 0.022, 0.22, 0.0), _noise(0.012, 0.004, 0.06)])
		"secim":
			samples = _seq([[1180.0, 0.045, 0.16], [1580.0, 0.07, 0.14]], 0.0)
		"onay":
			samples = _seq([[660.0, 0.075, 0.2], [990.0, 0.16, 0.2]], 0.25)
		"geri":
			samples = _seq([[780.0, 0.07, 0.17], [520.0, 0.13, 0.17]], 0.2)
		"hata":
			samples = _tone(196.0, 180.0, 0.14, 0.003, 0.06, 0.16, 0.55)
		"nesil":
			samples = _seq([[523.25, 0.08, 0.12], [783.99, 0.2, 0.12]], 0.3)
		"yildiz":
			samples = _bell(1318.5, 0.9, 0.24)
		"basari":
			samples = _arp([523.25, 659.25, 783.99, 1046.5], 0.085, 0.9, 0.2)
		"gecis":
			samples = _noise(0.2, 0.06, 0.035)
		_:
			return null
	var s := _to_wav(samples)
	_streams[name] = s
	return s


## Perdesi kayan, zarflı sinüs (biraz üçgen karışımı). `grit`: kare dalga oranı (0–1)
static func _tone(f0: float, f1: float, dur: float, attack: float, tau: float, amp: float, grit: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(f0, f1, t / dur)
		ph += TAU * f / RATE
		var s := sin(ph) * 0.8 + sin(ph * 2.0) * 0.12
		if grit > 0.0:
			s = lerpf(s, signf(sin(ph)) * 0.6, grit)
		var env := minf(t / attack, 1.0) * exp(-t / tau)
		# Son 5 ms: tıkırtısız kapanış
		env *= clampf((dur - t) / 0.005, 0.0, 1.0)
		out[i] = s * env * amp
	return out


## Sıralı notalar: [[frekans, süre, genlik], …]; `tail`: son notanın uzaması (sn)
static func _seq(notes: Array, tail: float) -> PackedFloat32Array:
	var parts: Array = []
	for k in notes.size():
		var nt: Array = notes[k]
		var dur: float = float(nt[1]) + (tail if k == notes.size() - 1 else 0.0)
		parts.append(_tone(float(nt[0]), float(nt[0]) * 1.003, dur, 0.004, dur * 0.45, float(nt[2]), 0.0))
	var out := PackedFloat32Array()
	for p: PackedFloat32Array in parts:
		out.append_array(p)
	return out


## Çan: temel ve iki üst kısmi, uzun sönüm
static func _bell(f: float, dur: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var s := sin(TAU * f * t) * exp(-t / 0.32) \
			+ 0.45 * sin(TAU * f * 2.756 * t) * exp(-t / 0.12) \
			+ 0.25 * sin(TAU * f * 5.404 * t) * exp(-t / 0.05)
		var env := minf(t / 0.003, 1.0) * clampf((dur - t) / 0.01, 0.0, 1.0)
		out[i] = s * env * amp * 0.6
	return out


## Arpej: notalar üst üste biner (her biri çan gibi söner)
static func _arp(freqs: Array, step: float, dur: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in freqs.size():
		var start := int(k * step * RATE)
		var b := _bell(float(freqs[k]), dur - k * step, amp * (0.85 if k < freqs.size() - 1 else 1.0))
		for i in b.size():
			if start + i < n:
				out[start + i] += b[i]
	return out


## Yumuşatılmış gürültü (hışırtı): `fade` sn içinde yükselip söner
static func _noise(dur: float, fade: float, amp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.18)
		var env := minf(t / fade, 1.0) * clampf((dur - t) / maxf(dur * 0.6, 0.001), 0.0, 1.0)
		out[i] = lp * env * amp * 2.5
	return out


static func _mix(parts: Array) -> PackedFloat32Array:
	var n := 0
	for p: PackedFloat32Array in parts:
		n = maxi(n, p.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for p: PackedFloat32Array in parts:
		for i in p.size():
			out[i] += p[i]
	return out


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		# Yumuşak kırpma
		var v := samples[i]
		v = v / (1.0 + absf(v) * 0.35)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s
