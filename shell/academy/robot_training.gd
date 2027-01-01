extends Control
## Robot Laboratuvarı'nın eğitim ekranı (iki kip):
## - "train": pekiştirmeli öğrenme turları gerçek zamanlı (1× = gerçek zaman: saniyede 50 ortam adımı,
##   bir adım 0,02 sn; 2×, 4×, 8×) ya da Hızlı ileri (arka planda; ekran donmaz: izlenen robot en yeni
##   deneme yürüyüşünü kayıttan, bütün eklemleriyle tekrar yürür, kalabalık gizlenir). Bir tur her robot
##   için 128 adımdır (2,56 sn); turun sonunda beyin güncellenir ve gürültüsüz bir deneme yürüyüşü
##   yapılır. Güncelleme arka planda yapılır (Hızlı ileri'nin iş parçacığıyla); görüntü bu sırada
##   önceden hesaplanmış adımlardan akmaya devam eder. Adımlar ana iş parçacığında hesaplanır: bir
##   karede en çok ~9 ms; bilgisayar istenen hıza yetişemezse görüntü yavaşlar ve üst çubuk gerçek hızı
##   yazar. Biten denemeler çekirdeğin bitiş kayıtlarından (`last_ends`): düşen robot bir an yerde
##   yatar. Anlatıcı her turun deneme yürüyüşünü, sürünün o turdaki bitişlerini ve dikkat çeken
##   davranışları (olduğu yerde dikilen, adım atmadan sallanan, birkaç adımda devrilen robotlar, çöken
##   gövdeler, yerde yatıp denemesi süren düşmüş robotlar, ilk adımlar) anlatır: nedenini değil,
##   davranışı (teşhis oyuncunun). Ortalama ödül belirgin biçimde artıp deneme yürüyüşünün yolu
##   artmıyorsa bir kez "ödül hackleniyor olabilir" der (kesif.gd). Bütçe bitince en iyi beyin deneme
##   yürüyüşlerini tekrar tekrar yapar.
## - "exam": en iyi beynin sınav yürüyüşü (gerçek zamanlı), sonra sonuç ekranı. "replay": aynı
##   yürüyüşü yeniden izlemek (sonuç ekranından).
## Her kipte: 3D görünüm (robot_view.gd), robotun göstergeleri (hız, gövde yüksekliği, diklik, motor
## gücü, ayaklar), beynin kararı (8 eklemin hedef açısı ve canlı ağ) ve keşif gürültüsü σ.
##
## Geliştirme kısayolları: --speed-index=0..4, --cam=0..4 (takip, yandan, robot gözü, genel,
## başlangıç çizgisi), --fps (kare hızını yazar), --kamera-turu=/klasör (ısınmadan sonra her
## kameradan bir ekran görüntüsü alıp kapanır; --tur-bekle=6). --tur-hizli ile turun sonunda Hızlı
## ileriye basıp kayıttan tekrarın da görüntüsünü alır; --sinav-goruntusu=/dosya.png verilmişse
## kapanmak yerine sınava geçer, sınav yürüyüşünün görüntüsünü alır (sonuç ekranı da
## --sonuc-goruntusu=/dosya.png ile kendi görüntüsünü alıp kapanır).

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")
const Egitim := preload("res://academy/egitim.gd")
const RobotView := preload("res://academy/robot_view.gd")
const RobotCharts := preload("res://academy/robot_charts.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")

const SPEEDS := [[0.0, "Duraklat"], [1.0, "1×"], [2.0, "2×"], [4.0, "4×"], [8.0, "8×"]]
const STEPS_PER_S := 50.0
const DT := 0.02
## PPO: robot başına tur başına adım (çekirdekteki ROBOT_ROLLOUT_STEPS)
const ROLLOUT := 128
const FF_ROUNDS := 20
const POSE := 63
## Önceden hesaplanan görüntünün süresi (sn): turun sonundaki güncellemeyi örter
const BUFFER_S := 0.5
## Bir karede adım hesaplamaya ayrılan en çok süre (µs)
const BUDGET_US := 9000
## Hızlı ileride tekrar en az bu kadar (gerçek saniye) oynar, sonra daha yeni deneme yürüyüşüne geçer
const REPLAY_MIN_S := 6.0

var app
var lab
var mode := "train"
var args: Dictionary = {}
var def: Dictionary = {}
var layout: Dictionary = {}
var episode_s := 20.0
var speed := 1.0
var acc := 0.0
var _alpha := 0.0
## Önceden hesaplanmış adımlar: her biri [pozlar, durumlar, olaylar, izlenenin eylemi, ağın etkinlikleri]
var queue: Array = []
var shown_prev := PackedFloat32Array()
var shown_cur := PackedFloat32Array()
var shown_states := PackedFloat32Array()
var shown_act := PackedFloat32Array()
var shown_acts := PackedFloat32Array()
var head := PackedFloat32Array()
## Her robotun bu denemesinde gösterilen adım sayısı
var ep_steps := PackedInt32Array()
var step_in_round := 0
var updating := false
var user_ff := false
var _ff_pending := false
var solo_done := false
var _solo_alive := true
var _walk_steps := 0
var sel := 0
var follow_leader := true
var _sel_reset := false
var lines: Array = []
var _frame := 0
var practice := false
var _practice_wait := 0.0
var _walk_over := false
var _end_wait := 0.0
var _ghost_t := 0.0
var _best_score := -INF
var _fps_t := 0.0
var _reward_file := ""
var _observe_t := 0.0
var _remark_cool := {}
var _first_said := false
## Ödül hackleme uyarısı söylendi mi (eğitim başına bir kez)
var _hack_said := false
var hack_note: Label
## Yıldız koşulu "en çok N turda" ise N ve o yıldızın sırası (1–3); yoksa 0 (üst çubukta bütçenin yanında;
## oyuncu botu da okur)
var _round_goal := 0
var _round_goal_star := 0
var _setup: Dictionary = {}
var _cost: Dictionary = {}
var _speed_s := 0.0
## Gerçekleşen hız (bilgisayar yetişemezse istenenden düşük)
var _eff_sim := 0.0
var _eff_real := 0.0
var _eff_speed := -1.0
## Çekirdeğin her robot için son bitişleri (`last_ends`: 1 düştü + 2 dersini geçti + 4 yerinde saydı,
## biten deneme sayısı, x, y, z)
var ends_prev := PackedFloat32Array()
## Bu turda sürüde biten denemeler: "passed"/"fallen"/"stuck"/"timeout" → sayı (dersini geçip sonra
## düşen, geçti sayılır); son gözlemden beri: "fallen" düşenler, "ended" bitenlerin hepsi
var _round_ends := {}
var _obs_ends := {}
var _obs_fall_t := 0.0
## İtmeler: her robotun son itmeden beri geçen adımı (önceki adım; −1 itme yok), bu turdaki itme sayısı,
## izlenen robotun son itmesinin büyüklüğü (N·s)
var _push_prev := PackedFloat32Array()
var _round_pushes := 0
var _last_push_mag := 0.0
## Hızlı ileride en yeni deneme yürüyüşünün tekrarı (izlenen robotla, gerçek zamanlı)
var replay := PackedFloat32Array()
var replay_dt := 0.04
var replay_round := 0
var replay_eval: Dictionary = {}
var replay_path := PackedVector3Array()
var replay_t := 0.0
## Tekrarın başından beri geçen gerçek süre (yeniye geçmek için: hız düğmesinden bağımsız)
var replay_wall := 0.0
var replay_hold := 0.0
var replay_over := false
var _pending := PackedFloat32Array()
var _pending_dt := 0.04
var _pending_round := 0
var _pending_eval: Dictionary = {}
var _pending_path := PackedVector3Array()

var view
var gauges
var brain
var chart
var sel_label: Label
var sel_info: Label
var banner: PanelContainer
var banner_title: Label
var banner_text: Label
var ff_btn: Button
var exam_btn: Button
var speed_buttons: Array = []
var cam_btn: Button
var reward_rows: VBoxContainer
var term_info: Array = []
var term_names: Array = []
var ff_panel: PanelContainer
var ff_label: Label
var ff_bar: ProgressBar
var ff_note: Label
## Ortak çerçeve (egitim.gd), ağın etkinliği ve sınavda anlatılan olaylar için son durum
var ui
var net
var _said := {}
var infl_label: Label
var gauge_note: Label
## Ders planı (seviye izin veriyorsa): derslerin tahta yüksekliği (cm), merdiven, başlığındaki not,
## robotların dersleri (canlı eğitimde)
var lesson_cm: Array = []
var ladder
var ladder_note: Label
var _lessons := PackedInt32Array()
## Görüntüdeki tahtaların dersi (−1: yenilenecek)
var _planks_lesson := -1


func open(a: Dictionary) -> void:
	args = a
	mode = a.get("mode", "train")
	lab = app.robotlab
	def = app.level_def(app.level_id)
	_find_round_goal()
	var lim: Dictionary = def["limits"]
	var lj = JSON.parse_string(lab.lab_json(mode == "exam"))
	layout = lj if lj is Dictionary else {}
	episode_s = float(def.get("episode_s", 20.0))
	var su = JSON.parse_string(lab.setup_json())
	_setup = su if su is Dictionary else {}
	_reward_file = String(_setup.get("reward", ""))
	var co = JSON.parse_string(lab.cost_json(lab.setup_json()))
	_cost = co if co is Dictionary else {}

	ui = Egitim.build(self, app, {
		"mode": mode,
		"back": _back,
		"back_text": "←  Garaj" if mode == "train" else "←  Geri",
		"speeds": SPEEDS,
		"set_speed": _set_speed,
		"watch": [_prev_robot, _toggle_follow, _next_robot],
		"curve": "Öğrenme eğrisi · deneme yürüyüşleri",
		"exam_note": "Ödül yok, öğrenme yok. Hakem yalnızca yolu, süreyi ve düşüp düşmediğini ölçer.",
	})
	speed_buttons = ui.speed_buttons
	sel_label = ui.sel_label
	sel_info = ui.sel_info
	banner = ui.banner
	banner_title = ui.banner_title
	banner_text = ui.banner_text
	ff_panel = ui.ff_panel
	ff_label = ui.ff_label
	ff_bar = ui.ff_bar
	ff_note = ui.ff_note
	view = RobotView.new()
	ui.set_view(view)

	# Görünümün düğmeleri
	cam_btn = Egitim.view_button("Kamera: takip", _cycle_cam)
	ui.tools.add_child(cam_btn)
	var gh := Egitim.view_button("Hayalet", _toggle_ghost, true)
	gh.button_pressed = true
	gh.tooltip_text = "Son deneme yürüyüşünün yolu" if mode == "train" else "Yürüyüşün yolu"
	ui.tools.add_child(gh)

	# Alt çubuk
	if mode == "train":
		ff_btn = UI.button("Hızlı ileri: %d tur" % FF_ROUNDS, "", _fast_forward)
		ff_btn.tooltip_text = "Görüntüsüz eğitir; tur bütçesinden düşer."
		ui.controls.add_child(ff_btn)
		exam_btn = UI.button("Sınava geç  →", "Primary", _go_exam)
		exam_btn.custom_minimum_size.x = 150
		ui.controls.add_child(exam_btn)
		chart = RobotCharts.RoundChart.new()
		chart.budget = int(lim["rounds"])
		chart.goals = def.get("goals", {})
		chart.setup = _setup
		Egitim.put_chart(ui, chart)
		if bool(lim.get("lesson_option", false)):
			lesson_cm = _setup.get("lessons", [])
		if not lesson_cm.is_empty():
			var side: Array = Egitim.beside_chart(ui, "Dersler · her nokta bir robot", 340.0)
			ladder = RobotCharts.LessonLadder.new()
			ladder.heights = lesson_cm
			ladder.max_cm = float(def.get("lesson_plan", {}).get("max_cm", 12.0))
			ladder.size_flags_vertical = Control.SIZE_EXPAND_FILL
			ladder.tooltip_text = "Basamağın yüksekliği o dersin tahtası kadar. Dersini geçen robot bir üst derse çıkar, kalan bir alt derse iner. İzlenen robot turuncu; 3B görünümde onun dersindeki robotlar ve o dersin tahtaları var."
			(side[0] as VBoxContainer).add_child(ladder)
			ladder_note = side[1]
		ui.set_legend([[UI.GREEN, "yürüdü"], [UI.RED, "düştü"], [UI.SKY, "yerinde durdu"], [UI.TEXT2, "ortalama ödül", "cizgi"]])
	else:
		ui.controls.add_child(UI.button("Sonuca dön  →" if args.get("replay", false) else "Sonucu göster  →", "Primary", _finish_exam))

	# Sağ sütun: canlı şema ya da hakem kaydı ve göstergeler
	var sv: VBoxContainer = ui.block("sensors", "Sensörler" if mode == "train" else "Robotun göstergeleri")
	gauges = RobotCharts.Gauges.new()
	gauges.custom_minimum_size = Vector2(360, 196)
	sv.add_child(gauges)
	if mode == "train":
		gauge_note = UI.para("", 14, UI.MUTED)
		sv.add_child(gauge_note)
		var bv: VBoxContainer = ui.block("brain", "Beyin", "%d giriş" % int(_cost.get("inputs", 0)))
		net = Egitim.Ag.new()
		bv.add_child(net)
		infl_label = UI.para("", 14, UI.TEXT)
		bv.add_child(infl_label)
	var mv: VBoxContainer = ui.block("motors", "Motorlar" if mode == "train" else "Beynin komutları", "8 komut")
	brain = Egitim.Komutlar.new()
	brain.cols = 2
	brain.name_w = 98.0
	brain.value_w = 0.0
	ui.note("motors", "← geri, uzat · ileri, bük →")
	mv.add_child(brain)
	if mode == "train":
		var rv: VBoxContainer = ui.block("reward", "Hakem · ödül" + (" · düzenlenmiş kod" if OdulEditoru.edited(_setup) else ""), "dünya · olaylar")
		# Ödül hackleme uyarısı burada kalıcı (anlatıcıda bir kez söylenir)
		hack_note = Kesif.hack_note()
		rv.add_child(hack_note)
		reward_rows = Egitim.scroll_rows(rv)
	else:
		ui.hakem.event(0.0, "Sınav başladı: robot ayakta" + (", sırtında %s kg yük" % UI.num(float(layout.get("payload_kg", 0.0)), 0) if float(layout.get("payload_kg", 0.0)) > 0.0 else ""))

	view.build(def)
	view.set_robot_options(bool(_cost.get("imu", true)), float(layout.get("payload_kg", 0.0)) if mode == "exam" else 0.0, bool(_cost.get("compass", false)))
	_set_speed(clampi(int(app.opts.get("speed-index", Ayarlar.speed_index(SPEEDS, mode != "train"))), 0, SPEEDS.size() - 1))
	view.set_camera(clampi(int(app.opts.get("cam", "0")), 0, RobotView.CAM_NAMES.size() - 1))
	cam_btn.text = "Kamera: " + view.camera_name()
	match mode:
		"train":
			_after_rounds(0)
			if int(args.get("warmup", 0)) > 0 and lab.fast_forward(int(args["warmup"])):
				user_ff = true
				ff_panel.visible = true
				view.drift = true
			elif lab.training_finished():
				_start_practice()
			else:
				_reset_display()
		_:
			lab.exam_begin(0)
			_reset_display()
	ff_panel_text(false)
	_refresh_top()
	if app.opts.has("kamera-turu") and mode == "train":
		_camera_tour(String(app.opts["kamera-turu"]))
	elif app.opts.has("sinav-goruntusu") and mode == "exam" and not args.get("replay", false):
		_exam_shot(String(app.opts["sinav-goruntusu"]))


# ------------------------------------------------------------------ düğmeler

## Başka ekrana geçerken: bu ekran kare sonunda silinene dek bir kez daha işlenmesin (yoksa turun
## sonundaki güncellemeyi arka planda yeniden başlatabilir)
func _leave() -> void:
	set_process(false)
	_stop_background()


func _back() -> void:
	_leave()
	lab.solo_end()
	if mode == "exam" and args.get("replay", false):
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
	else:
		app.go("garage")


func _stop_background() -> void:
	lab.ff_cancel()
	while lab.ff_running():
		lab.ff_poll()
		OS.delay_msec(5)


func _set_speed(i: int) -> void:
	speed = SPEEDS[i][0]
	_eff_sim = 0.0
	_eff_real = 0.0
	_eff_speed = -1.0
	for k in speed_buttons.size():
		(speed_buttons[k] as Button).button_pressed = k == i


func _cycle_cam() -> void:
	view.cycle_camera()
	cam_btn.text = "Kamera: " + view.camera_name()


func _toggle_ghost() -> void:
	view.set_show_ghost(not view.show_ghost)


func _toggle_follow() -> void:
	follow_leader = not follow_leader


func _robot_count() -> int:
	return shown_cur.size() / POSE


func _prev_robot() -> void:
	follow_leader = false
	var n := _robot_count()
	if n > 0:
		sel = (sel - 1 + n) % n


func _next_robot() -> void:
	follow_leader = false
	var n := _robot_count()
	if n > 0:
		sel = (sel + 1) % n


func _fast_forward() -> void:
	if user_ff or practice or lab.training_finished():
		return
	if updating:
		# Tur sonundaki güncelleme bitince başlar
		_ff_pending = true
		return
	banner.visible = false
	if lab.fast_forward(FF_ROUNDS):
		user_ff = true
		ff_panel.visible = true
		view.drift = true
		_refresh_top()


func _go_exam() -> void:
	_stop_background()
	if lab.generation() < 1:
		return
	_leave()
	lab.solo_end()
	app.go("training", {"mode": "exam"})


## Sınavın sonucu: yürüyüş sürüyorsa görüntüsüz bitirilir; tekrar izlemede sonuca geri dönülür
func _finish_exam() -> void:
	if args.get("replay", false):
		_leave()
		lab.solo_end()
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
		return
	_leave()
	var guard := 0
	while lab.solo_step(250) and guard < 400:
		guard += 1
	var path: PackedVector3Array = lab.ghost()
	var rep = JSON.parse_string(lab.exam_report_json())
	lab.solo_end()
	if rep is Dictionary and rep.has("stars"):
		app.record_result(app.level_id, rep)
		app.go("result", {"report": rep, "path": path})


# ------------------------------------------------------------------ adımlar ve görüntü

func _reset_display() -> void:
	queue.clear()
	head = lab.poses()
	shown_prev = head
	shown_cur = head
	shown_states = lab.robot_states()
	shown_act = PackedFloat32Array()
	shown_acts = PackedFloat32Array()
	acc = 0.0
	solo_done = false
	_solo_alive = true
	_walk_steps = 0
	_walk_over = false
	var n := head.size() / POSE
	ep_steps.resize(n)
	for i in n:
		var st = JSON.parse_string(lab.robot_state_json(i))
		ep_steps[i] = int(round(float(st.get("time", 0.0)) / DT)) if st is Dictionary else 0
	view.hero_hidden = false
	view.clear_fallen()
	view.clear_pushes()
	_push_prev = PackedFloat32Array()
	# Tahtalar (engel varsa): izlenen robotun bu denemesindekiler
	view.set_planks(lab.planks(clampi(sel, 0, maxi(n - 1, 0))))
	_lessons = lab.lessons() if ladder != null else PackedInt32Array()
	_planks_lesson = -1
	ends_prev = _last_ends()
	if mode == "exam" or practice:
		view.set_ghost(PackedVector3Array(), Color(0.98, 0.57, 0.24, 0.85))


func _last_ends() -> PackedFloat32Array:
	if mode != "train" or practice:
		return PackedFloat32Array()
	return lab.last_ends()


func _push_current() -> void:
	var p: PackedFloat32Array = lab.poses()
	if p.is_empty():
		return
	var s: PackedFloat32Array = lab.robot_states()
	var events := _detect(head, p, s, _last_ends())
	_detect_pushes(s, events)
	head = p
	var i := clampi(sel, 0, maxi(p.size() / POSE - 1, 0))
	queue.push_back([p, s, events, lab.action(i), lab.brain_activations(i), lab.lessons() if ladder != null else PackedInt32Array()])


## İki ardışık adım arasında: biten denemeler (çekirdeğin `last_ends`'inden: düştü ya da süre doldu;
## düşen robotun son pozu bir önceki adımdan) ve tek robotlu yürüyüşün bitişi
func _detect(a: PackedFloat32Array, b: PackedFloat32Array, states: PackedFloat32Array, ends: PackedFloat32Array) -> Array:
	var events: Array = []
	var n := b.size() / POSE
	if mode == "exam" or practice:
		if states.size() >= 1 and states[0] < 0.5 and _solo_alive:
			_solo_alive = false
			events.append(["end", 0])
		return events
	if a.size() != b.size():
		ends_prev = ends
		return events
	var have_ends := ends.size() == n * 5 and ends_prev.size() == ends.size()
	if have_ends:
		for i in n:
			if int(ends[i * 5 + 1]) <= int(ends_prev[i * 5 + 1]):
				continue
			var bits := int(ends[i * 5])
			var fell := bits & 1 != 0
			var key := "passed" if bits & 2 != 0 else ("fallen" if fell else ("stuck" if bits & 4 != 0 else "timeout"))
			if fell:
				events.append(["fallen", i, a.slice(i * POSE, (i + 1) * POSE)])
				_obs_ends["fallen"] = int(_obs_ends.get("fallen", 0)) + 1
			_round_ends[key] = int(_round_ends.get(key, 0)) + 1
			_obs_ends["ended"] = int(_obs_ends.get("ended", 0)) + 1
			events.append(["reset", i])
	ends_prev = ends
	return events


## Yeni itmeler (durumdaki "son itmeden beri geçen adım" küçülünce ya da −1'den başlayınca): izlenen
## robotun itmesinin vektörü çekirdekten (`robot_state_json`'daki `last_push`)
func _detect_pushes(states: PackedFloat32Array, events: Array) -> void:
	var n := states.size() / 6
	if _push_prev.size() != n:
		# İlk bakış (ekran yeni açıldı ya da sıfırlandı): eski itmeler yeni sayılmasın
		_push_prev.resize(n)
		for i in n:
			_push_prev[i] = states[i * 6 + 5]
		return
	var sel_i := clampi(sel, 0, maxi(n - 1, 0))
	for i in n:
		var since := states[i * 6 + 5]
		var prev := _push_prev[i]
		_push_prev[i] = since
		if since < 0.0 or (prev >= 0.0 and since >= prev):
			continue
		var imp := Vector3.ZERO
		if i == sel_i:
			var st = JSON.parse_string(lab.robot_state_json(i))
			if st is Dictionary and st.get("last_push", null) is Dictionary:
				var v = st["last_push"].get("impulse", null)
				if v is Array and v.size() >= 3:
					imp = Vector3(float(v[0]), float(v[1]), float(v[2]))
		events.append(["push", i, imp])


## Kuyruğu dolu tutar: eğitimde canlı adım (turun son adımı ve güncelleme arka planda), sınavda ve
## denemede tek robotun adımı. Bir karede en çok BUDGET_US.
func _produce() -> void:
	if lab.ff_running() or _walk_over:
		return
	var target := int(ceil(maxf(10.0, speed * STEPS_PER_S * BUFFER_S)))
	var t0 := Time.get_ticks_usec()
	var guard := 400
	while queue.size() < target and guard > 0 and Time.get_ticks_usec() - t0 < BUDGET_US:
		guard -= 1
		if mode == "train" and not practice:
			if lab.training_finished():
				_budget_done()
				return
			if step_in_round >= ROLLOUT - 1:
				if lab.fast_forward(1):
					updating = true
				return
			var got: int = lab.live_step(1)
			step_in_round += 1
			if got > 0:
				step_in_round = 0
				_after_rounds(got)
		else:
			if solo_done:
				return
			if not lab.solo_step(1):
				solo_done = true
		_push_current()


func _consume(delta: float) -> float:
	acc += delta * speed * STEPS_PER_S
	var popped := 0
	while acc >= 1.0 and not queue.is_empty():
		var item: Array = queue.pop_front()
		shown_prev = shown_cur
		shown_cur = item[0]
		shown_states = item[1]
		shown_act = item[3]
		shown_acts = item[4]
		var before := _lessons
		_lessons = item[5]
		var n := shown_cur.size() / POSE
		if ep_steps.size() != n:
			ep_steps.resize(n)
			ep_steps.fill(0)
		for i in n:
			ep_steps[i] += 1
		_walk_steps += 1
		for ev in item[2]:
			# Ders planında görüntüde yalnızca izlenen robotun dersi var: başka derste düşen çizilmez
			if String(ev[0]) == "fallen" and not _same_lesson(before, int(ev[1])):
				continue
			_event(ev)
		acc -= 1.0
		popped += 1
	if queue.is_empty() and acc > 1.0:
		acc = 1.0
	_alpha = clampf(acc, 0.0, 1.0)
	return delta * speed if popped > 0 or acc < 1.0 else 0.0


## Öndeki robot (görüntü için): denemesi süren, yerde olmayan robotlar içinde en çok ilerleyen
func _score(i: int) -> float:
	if shown_states.size() < (i + 1) * 6:
		return 0.0
	if shown_states[i * 6] < 0.5:
		return -1e6
	return shown_states[i * 6 + 2] - (100.0 if shown_states[i * 6 + 1] > 0.5 else 0.0)


func _leader(n: int) -> int:
	var best := 0
	var best_s := -INF
	for i in n:
		var sc := _score(i)
		if sc > best_s:
			best_s = sc
			best = i
	return best


## `i`. robot izlenen robotla aynı derste mi (ders planı yoksa hep doğru)
func _same_lesson(lessons: PackedInt32Array, i: int) -> bool:
	return i >= lessons.size() or sel >= lessons.size() or lessons[i] == lessons[sel]


func _event(ev: Array) -> void:
	match String(ev[0]):
		"fallen":
			view.spawn_fallen(ev[2], int(ev[1]))
		"push":
			var i := int(ev[1])
			if (i + 1) * POSE <= shown_cur.size():
				var at := Vector3(shown_cur[i * POSE], shown_cur[i * POSE + 1], shown_cur[i * POSE + 2])
				var imp: Vector3 = ev[2]
				view.push_fx(at, imp, i == sel)
				if i == sel and imp != Vector3.ZERO:
					_last_push_mag = imp.length()
			_round_pushes += 1
		"reset":
			if int(ev[1]) < ep_steps.size():
				ep_steps[int(ev[1])] = 0
			if int(ev[1]) == sel:
				_sel_reset = true
		"end":
			_walk_end()


## Tek robotlu yürüyüşün sonu (sınav ya da bütçe sonrası deneme)
func _walk_end() -> void:
	_walk_over = true
	var st = JSON.parse_string(lab.robot_state_json(0))
	if not st is Dictionary:
		st = {}
	view.set_ghost(lab.ghost(), Color(0.98, 0.57, 0.24, 0.85))
	if practice:
		_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. En iyi beyin deneme yürüyüşünde: %s. Hazırsan sınava geç." % [lab.budget(), _walk_summary(st)])
		_practice_wait = 2.5
		return
	if String(st.get("end", "")) == "fallen":
		_show_banner("Sınav bitti: robot düştü", _walk_summary(st) + ".")
		_exam_verdict("Robot düştü")
	else:
		_show_banner("Sınav bitti: %d saniye ayakta" % int(round(float(st.get("time", 0.0)))), _walk_summary(st) + ".")
		_exam_verdict("Süre doldu, robot ayakta")
	_end_wait = 2.5 if not args.get("replay", false) else 1e9


func _walk_summary(st: Dictionary) -> String:
	var end := String(st.get("end", ""))
	var t := float(st.get("time", 0.0))
	var d := float(st.get("progress", 0.0))
	if end == "fallen":
		return "%s sn sonra düştü, %s m yürüdü" % [UI.num(t), UI.num(d, 1)]
	if absf(d) < 0.5:
		return "%s sn ayakta kaldı, ama yerinden kıpırdamadı (%s m)" % [UI.num(t, 0), UI.num(d, 2)]
	if d < 0.0:
		return "%s sn ayakta kaldı, ama geri geri gitti (%s m)" % [UI.num(t, 0), UI.num(d, 1)]
	return "%s sn'de %s m yürüdü, düşmedi" % [UI.num(t, 0), UI.num(d, 1)]


func _budget_done() -> void:
	if practice:
		return
	_start_practice()


## Bütçe bitince en iyi beyin eğitim koşullarında deneme yürüyüşü yapar (tekrar tekrar)
func _start_practice() -> void:
	practice = true
	updating = false
	view.drift = false
	lab.exam_begin(1)
	_reset_display()
	_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. Şimdi en iyi beyin bir deneme yürüyüşü yapıyor. Hazırsan sınava geç." % lab.budget())
	_refresh_top()


func _show_banner(title: String, text: String) -> void:
	banner_title.text = title
	banner_text.text = text
	banner.visible = true


# ------------------------------------------------------------------ her kare

func _process(delta: float) -> void:
	_frame += 1
	if app.opts.has("fps"):
		_fps_t += delta
		if _fps_t >= 2.0:
			_fps_t = 0.0
			print("FPS %d · %d robot · kalite %s · kamera %s · hız %s" % [Engine.get_frames_per_second(), _robot_count(), Ayarlar.quality, view.camera_name(), UI.num(_eff_speed, 2) if _eff_speed >= 0.0 else "-"])
	var sim_dt := 0.0
	if mode == "train":
		sim_dt = _process_train(delta)
	else:
		sim_dt = _process_walk(delta)
	_render(delta, sim_dt)
	if _frame % 2 == 0:
		_update_panels()


## Gerçekleşen hızı ölçer (beyin güncellenirken ve Hızlı ileride sayılmaz)
func _measure(delta: float, sim_dt: float) -> void:
	if speed <= 0.0 or updating or lab.ff_running():
		return
	_eff_sim += sim_dt
	_eff_real += delta
	if _eff_real >= 1.5:
		_eff_speed = _eff_sim / _eff_real
		_eff_sim = 0.0
		_eff_real = 0.0


func _process_train(delta: float) -> float:
	if lab.ff_running():
		var got: int = lab.ff_poll()
		if user_ff:
			var st: PackedInt32Array = lab.ff_status()
			if st.size() == 2:
				ff_label.text = "Hızlı ileri: %d / %d tur" % [st[0], st[1]]
				ff_bar.max_value = st[1]
				ff_bar.value = st[0]
		if got > 0:
			_after_rounds(got)
			if user_ff:
				_offer_replay()
		if not lab.ff_running():
			step_in_round = 0
			if user_ff:
				user_ff = false
				ff_panel.visible = false
				view.drift = false
				_end_replay()
				if args.has("then"):
					var then: String = args["then"]
					args.erase("then")
					if then == "result":
						# Test kısayolu: sınav yürüyüşünü izlemeden doğrudan sonuç
						lab.exam_begin(0)
						_finish_exam()
						return 0.0
					if then == "exam":
						_go_exam()
						return 0.0
				if lab.training_finished():
					_start_practice()
				else:
					_reset_display()
			else:
				updating = false
				_push_current()
				if _ff_pending:
					_ff_pending = false
					_fast_forward()
		if user_ff:
			return _process_replay(delta)
	var sim_dt := 0.0
	if practice:
		sim_dt = _process_walk(delta)
	else:
		sim_dt = _consume(delta)
		_produce()
		_measure(delta, sim_dt)
		_observe_t += sim_dt
		if _observe_t >= 4.0:
			_observe_t = 0.0
			_observe()
	return sim_dt


# ------------------------------------------------------------------ Hızlı ileride tekrar

## Hızlı ileride yeni bir tur bitti: en yeni deneme yürüyüşünün kaydı (bütün eklemleriyle) sıradaki
## tekrar olur. Tekrar en az REPLAY_MIN_S sürmüşse ya da bittiyse hemen ona geçilir.
func _offer_replay() -> void:
	var r: PackedFloat32Array = lab.replay()
	if r.size() < POSE * 2:
		return
	var lr = JSON.parse_string(lab.last_round_json())
	_pending = r
	_pending_dt = maxf(float(lab.replay_dt()), 0.005)
	_pending_round = int(lr.get("round", 0)) if lr is Dictionary else 0
	_pending_eval = lr.get("eval", {}) if lr is Dictionary else {}
	_pending_path = lab.ghost()
	if replay.size() < POSE * 2 or replay_wall >= REPLAY_MIN_S or replay_over:
		_start_replay()


func _start_replay() -> void:
	if _pending.size() < POSE * 2:
		return
	replay = _pending
	replay_dt = _pending_dt
	replay_round = _pending_round
	replay_eval = _pending_eval
	replay_path = _pending_path
	_pending = PackedFloat32Array()
	replay_t = 0.0
	replay_wall = 0.0
	replay_hold = 0.0
	replay_over = false
	view.hero_hidden = false
	view.drift = false
	view._cam_ready = false
	view.clear_fallen()
	view.set_planks(lab.practice_planks())
	view.set_ghost(replay_path)
	sel = 0
	shown_cur = _replay_frame(0)
	shown_prev = shown_cur
	shown_states = _replay_states(shown_cur, false)
	_speed_s = 0.0


## Hızlı ileri bitti: tekrar biter, eğitimin robotları geri gelir
func _end_replay() -> void:
	replay = PackedFloat32Array()
	_pending = PackedFloat32Array()
	replay_over = false
	view.hero_hidden = false
	view._cam_ready = false
	_sel_reset = true
	ff_panel_text(false)


func _replay_frame(i: int) -> PackedFloat32Array:
	var n := replay.size() / POSE
	var k := clampi(i, 0, n - 1)
	return replay.slice(k * POSE, (k + 1) * POSE)


## Tekrarın durum satırı (çekirdeğin `robot_states` biçiminde): ayakta mı, yerde mi, yol, güç
## (bilinmiyor), ayaklar (pozdan kestirilen)
func _replay_states(p: PackedFloat32Array, over: bool) -> PackedFloat32Array:
	var fell := String(replay_eval.get("end", "")) == "fallen"
	var bits := 0
	var feet := RobotCharts.Yardim.feet_from_pose(p, 0)
	for k in 4:
		if bool(feet[k]):
			bits += 1 << k
	var down := over and fell
	return PackedFloat32Array([0.0 if down else 1.0, 1.0 if down else 0.0, p[0], -1.0, float(bits), -1.0])


## Tekrarın bir karesi: kayıt boyunca gerçek zamanlı (hız düğmeleriyle), sonunda kısa bir bekleme,
## sonra en yeni deneme yürüyüşü (yoksa aynısı) baştan
func _process_replay(delta: float) -> float:
	if replay.size() < POSE * 2:
		# Henüz deneme yürüyüşü yok: robotlar durur, kamera yavaşça döner
		view.drift = true
		return 0.0
	ff_panel_text(true)
	var dt := delta * speed
	var frames := replay.size() / POSE
	var dur := (frames - 1) * replay_dt
	replay_wall += delta
	if not replay_over:
		replay_t = minf(replay_t + dt, dur)
		var f := replay_t / replay_dt
		var i := int(f)
		shown_prev = _replay_frame(i)
		shown_cur = _replay_frame(i + 1)
		_alpha = clampf(f - float(i), 0.0, 1.0)
		shown_states = _replay_states(shown_cur, false)
		if replay_t >= dur - 1e-4:
			replay_over = true
			replay_hold = 2.0
			shown_states = _replay_states(shown_cur, true)
		elif _pending.size() >= POSE * 2 and replay_wall >= REPLAY_MIN_S:
			_start_replay()
	else:
		replay_hold -= delta
		_alpha = 1.0
		if replay_hold <= 0.0:
			if _pending.size() < POSE * 2:
				_pending = replay
				_pending_dt = replay_dt
				_pending_round = replay_round
				_pending_eval = replay_eval
				_pending_path = replay_path
			_start_replay()
		return 0.0
	return dt


## Hızlı ileri panelinin metni: tekrar oynarken panel altta, robotu kapatmaz
func ff_panel_text(replaying: bool) -> void:
	if ff_note == null:
		return
	if replaying:
		ff_note.text = "Robotlar arka planda yürüyor, beyin her turda güncelleniyor. Görüntüde en yeni deneme yürüyüşü (%d. tur) kayıttan tekrar oynatılıyor." % replay_round
	else:
		ff_note.text = "Görüntüsüz eğitiliyor: robotlar arka planda yürüyor, beyin her turda güncelleniyor. Her tur bütçeden düşer."


## Tek robotlu yürüyüş (sınav, tekrar izleme ya da bütçe sonrası deneme)
func _process_walk(delta: float) -> float:
	# Arka planda kalmış bir güncelleme varsa bitmesini al (yoksa adım üretilemez)
	if lab.ff_running():
		lab.ff_poll()
		return 0.0
	if _walk_over and queue.is_empty():
		if practice:
			_practice_wait -= delta
			if _practice_wait <= 0.0:
				lab.exam_begin(1)
				_reset_display()
			return 0.0
		if _end_wait > 0.0:
			_end_wait -= delta
			if _end_wait <= 0.0:
				_finish_exam()
		return 0.0
	var sim_dt := _consume(delta)
	_produce()
	_ghost_t += delta
	if _ghost_t > 0.25 and not _walk_over:
		_ghost_t = 0.0
		view.set_ghost(lab.ghost(), Color(0.98, 0.57, 0.24, 0.85))
	return sim_dt


func _render(delta: float, sim_dt: float) -> void:
	var n := _robot_count()
	if n == 0:
		return
	_pick_sel(n)
	view.update_view(shown_prev, shown_cur, shown_states, _alpha, sel, sim_dt, delta)


func _pick_sel(n: int) -> void:
	if mode != "train" or practice or user_ff:
		sel = 0
		return
	sel = clampi(sel, 0, n - 1)
	if follow_leader:
		var lead := _leader(n)
		if lead != sel and (_sel_reset or _score(lead) > _score(sel) + 1.0):
			sel = lead
	_sel_reset = false


# ------------------------------------------------------------------ paneller

## İzlenen robotun göstergeleri, gösterilen pozlardan (3D görünümle aynı an)
func _instrument_values(i: int) -> Dictionary:
	var k := i * POSE
	var tf := RobotCharts.Yardim.body_tf(shown_cur, k)
	var fwd := tf.basis.x.normalized()
	var up := tf.basis.y.normalized()
	var right := tf.basis.z.normalized()
	var raw := 0.0
	if shown_prev.size() == shown_cur.size():
		var pv := Vector3(shown_prev[k], shown_prev[k + 1], shown_prev[k + 2])
		if pv.distance_to(tf.origin) < 0.5:
			var step := replay_dt if user_ff else DT
			raw = (tf.origin.x - pv.x) / step
	_speed_s = lerpf(_speed_s, raw, 0.2)
	var has := shown_states.size() >= (i + 1) * 6
	var feet: Array = []
	if has and shown_states[i * 6 + 4] >= 0.0:
		var bits := int(shown_states[i * 6 + 4])
		for b in 4:
			feet.append((bits >> b) & 1 == 1)
	var t := 0.0
	if mode == "train" and not practice and not user_ff:
		t = float(ep_steps[i]) * DT if i < ep_steps.size() else 0.0
	elif user_ff:
		t = replay_t
	else:
		t = _walk_steps * DT
	var iv := {
		"speed": _speed_s,
		"height": tf.origin.y,
		"upright": up.y,
		"pitch": rad_to_deg(asin(clampf(fwd.y, -1.0, 1.0))),
		"roll": rad_to_deg(atan2(-right.y, up.y)),
		"power": shown_states[i * 6 + 3] if has else -1.0,
		"max_power": 16.0 * float(_cost.get("max_torque", 25.0)),
		"feet": feet,
		"down": has and shown_states[i * 6 + 1] > 0.5,
		"alive": not has or shown_states[i * 6] > 0.5,
		"distance": shown_states[i * 6 + 2] if has else tf.origin.x,
		"time": t,
		"drift": tf.origin.z,
	}
	# Pusula: gövdenin önü yola göre kaç derece sağa (+) ya da sola (−) bakıyor
	if bool(_cost.get("compass", false)):
		iv["heading"] = rad_to_deg(atan2(fwd.z, fwd.x))
	return iv


func _update_panels() -> void:
	var n := _robot_count()
	if n == 0:
		return
	if ladder != null and _frame % 6 == 0:
		_update_ladder()
	if lab.ff_running():
		_lessons = PackedInt32Array()
		if user_ff and replay.size() >= POSE * 2:
			_update_replay_panels()
		return
	if ladder != null and mode == "train" and not practice:
		_show_lesson()
	var iv := _instrument_values(sel)
	var spd := float(iv["speed"])
	var line := "%s m · %s m/s · %s sn" % [UI.num(float(iv["distance"]), 2), UI.num(spd, 2), UI.num(float(iv["time"]), 1)]
	if bool(iv["down"]):
		line += " · yerde"
	if mode == "train" and not practice:
		sel_label.text = "Canlı · robot %d%s" % [sel + 1, " · öndeki" if sel == _leader(n) else ""]
		ui.watch_label.text = "izlenen: robot %d" % (sel + 1)
		ui.info(line + (" · %d robot" % n if sel >= _lessons.size() else " · %d. ders: %s" % [_lessons[sel] + 1, RobotCharts.lesson_name(float(lesson_cm[_lessons[sel]]))]))
	elif practice:
		sel_label.text = "Deneme yürüyüşü · en iyi beyin"
		ui.info(line)
	else:
		sel_label.text = "Sınav yürüyüşü" if not args.get("replay", false) else "Sınav yürüyüşü · tekrar"
		ui.info(line)
	if _walk_over:
		var st = JSON.parse_string(lab.robot_state_json(0))
		if st is Dictionary:
			ui.info(_walk_summary(st))
	gauges.values = iv
	gauges.queue_redraw()
	var tilt := "dik" if float(iv["upright"]) > 0.97 else ("%s° eğik" % UI.num(rad_to_deg(acos(clampf(float(iv["upright"]), -1.0, 1.0))), 0))
	if mode != "train":
		brain.recorded = false
		brain.rows = _commands(shown_act)
		_exam_watch(iv)
		return
	gauge_note.text = "Gövde %s m yüksekte, %s; motorlar en çok %s Nm." % [UI.num(float(iv["height"]), 2), tilt, UI.num(float(_cost.get("max_torque", 25.0)), 0)]
	if shown_states.size() >= (sel + 1) * 6 and shown_states[sel * 6 + 5] >= 0.0 and _last_push_mag > 0.0:
		gauge_note.text += " Son itme: %s N·s, %s sn önce." % [UI.num(_last_push_mag, 0), UI.num(shown_states[sel * 6 + 5] * DT, 1)]
	# Beynin kararı (gösterilen adımın kararı)
	brain.recorded = false
	brain.rows = _commands(shown_act)
	net.layers = lab.brain_layers()
	net.acts = shown_acts
	net.queue_redraw()
	infl_label.text = _describe(shown_act)
	if _frame % 10 == 0:
		ui.note("brain", "keşif σ %s" % UI.num(lab.exploration(), 2) if not practice else "keşif yok",
			"Keşif gürültüsü: eğitimde beyin her eklemin kararına bu kadar rastgelelik katar, öğrendikçe azaltır. Deneme yürüyüşlerinde ve sınavda gürültü yoktur.")
	if mode == "train" and reward_rows != null and _frame % 6 == 0 and not practice:
		_update_reward()
	if _frame % 30 == 0 and mode == "train" and not practice and ladder == null:
		view.set_planks(lab.planks(sel))
	if mode == "train":
		_refresh_top()


## Ders planında görüntü izlenen robotun dersidir: o dersin tahtaları ve o dersteki robotlar
func _show_lesson() -> void:
	view.crowd_lessons = _lessons
	if sel >= _lessons.size() or _lessons[sel] == _planks_lesson:
		return
	_planks_lesson = _lessons[sel]
	view.set_planks(lab.lesson_planks(_planks_lesson))


## Ders merdiveni: canlı eğitimde her robotun dersi, Hızlı ileride ve denemede son biten turun sayıları
func _update_ladder() -> void:
	var c: Array = []
	c.resize(lesson_cm.size())
	c.fill(0)
	if _lessons.is_empty():
		var lr = JSON.parse_string(lab.last_round_json())
		if lr is Dictionary and lr.get("lessons", null) is Array:
			c = lr["lessons"]
		else:
			c[0] = int(_setup.get("robots", 64))
	else:
		for k in _lessons:
			c[k] += 1
	ladder.counts = c
	ladder.mine = _lessons[sel] if sel < _lessons.size() else -1
	ladder.queue_redraw()
	ladder_note.text = "son derste %d" % int(c[c.size() - 1])


## Hızlı ileride tekrar oynatılan deneme yürüyüşünün göstergeleri (kayıttaki pozlardan; motor gücü
## kayıtlı değil, eklem çubukları beynin kararı değil kayıttaki eklem açıları)
func _update_replay_panels() -> void:
	var iv := _instrument_values(0)
	gauges.values = iv
	gauges.queue_redraw()
	sel_label.text = "Hızlı ileri · en yeni deneme yürüyüşü (%d. tur) · tekrar" % replay_round
	var line := "%s m · %s m/s · %s sn" % [UI.num(float(iv["distance"]), 2), UI.num(float(iv["speed"]), 2), UI.num(replay_t, 1)]
	if replay_over:
		line += "\n" + ("düştü" if String(replay_eval.get("end", "")) == "fallen" else "süre doldu, ayakta")
	ui.info(line)
	gauge_note.text = "Göstergeler deneme yürüyüşünün kaydından hesaplanıyor (motor gücü kayıtlı değil)."
	var offs := RobotCharts.Yardim.joint_offsets(shown_cur, 0)
	var a := PackedFloat32Array()
	for x in offs:
		a.append(clampf(x / 0.8, -1.0, 1.0))
	brain.recorded = true
	brain.rows = _commands(a)
	net.acts = PackedFloat32Array()
	net.queue_redraw()
	ui.watch_label.text = "kayıt: %d. turun denemesi" % replay_round
	infl_label.text = "Hızlı ileri: beyin arka planda eğitiliyor. Çubuklar kayıttaki eklem açıları."


## Komut çubukları: her bacakta kalçanın (geri, ileri) ve dizin (uzat, bük) hedef açısı
func _commands(a: PackedFloat32Array) -> Array:
	var out: Array = []
	for leg in 4:
		for j in 2:
			var v := a[leg * 2 + j] if a.size() >= 8 else 0.0
			out.append({"ad": "%s %s" % [String(RobotCharts.LEGS[leg]), "kalça" if j == 0 else "diz"], "v": v, "orta": true})
	return out


# ------------------------------------------------------------------ sınavda hakem

## Yıldız ölçülerinin hakem kaydındaki yazılışı: [metin (# yerine değer), ondalık, çarpan]
const METRICS := {
	"survived": ["ayakta kaldı", 0, 1, "düştü"], "distance": ["# m yürüdü", 1], "rounds": ["# tur eğitim", 0],
	"neurons": ["# nöron", 0], "sensors": ["# sensör", 0], "torque": ["# Nm motor", 0],
}


## Sınav yürüyüşü sürerken: hedeflerin canlı durumu ve olaylar (her iki metrede bir hız ve geçilen
## tahtalar, itmeler)
func _exam_watch(iv: Dictionary) -> void:
	var t := float(iv["time"])
	ui.progress("%s / %d sn" % [UI.num(t, 1), int(episode_s)], t, episode_s, "en iyi beyin")
	if ui.hakem.closed or _walk_over:
		return
	var d := float(iv["distance"])
	var upright := float(iv["upright"])
	for k in 3:
		var parts: Array = []
		for m in _goal_metrics(k):
			match m:
				"survived":
					parts.append("ayakta" if upright > 0.8 else "sendeliyor")
				"distance":
					parts.append("%s m" % UI.num(maxf(d, 0.0), 1))
				"rounds":
					parts.append("%d tur eğitildi" % lab.generation())
				"torque":
					parts.append("%s Nm motor" % UI.num(float(_cost.get("max_torque", 25.0)), 0))
		ui.hakem.goal(k, "izleniyor", " · ".join(PackedStringArray(parts)))
	var step := int(d / 2.0) * 2
	if step >= 2 and step > int(_said.get("yol", 0)):
		_said["yol"] = step
		var crossed := 0
		for q in layout.get("planks", []):
			if d > float(q[0]) + float(q[1]):
				crossed += 1
		ui.hakem.event(t, "%d m: hız %s m/s%s" % [step, UI.num(float(iv["speed"]), 1), ", %d tahta geçti" % crossed if crossed > 0 else ""])
	if _last_push_mag > 0.0 and shown_states.size() >= 6 and shown_states[5] >= 0.0 and shown_states[5] <= 2.0 and t - float(_said.get("itme", -5.0)) > 1.0:
		_said["itme"] = t
		ui.hakem.event(t, "İtildi: %s N·s" % UI.num(_last_push_mag, 0))


## `k`. yıldızın ölçü adları
func _goal_metrics(k: int) -> Array:
	var out: Array = []
	var stars = def.get("goals", {}).get("stars", [])
	if stars is Array and k < stars.size() and stars[k] is Array:
		for c in stars[k]:
			out.append(String(c.get("metric", "")))
	return out


## Sınav bitti: hakem kaydı raporun gerçek sonucuyla kapanır
func _exam_verdict(text: String) -> void:
	var rep = args.get("report", {}) if args.get("replay", false) else JSON.parse_string(lab.exam_report_json())
	ui.hakem.event(_walk_steps * DT, text)
	if rep is Dictionary and rep.has("stars"):
		ui.hakem.finish(Egitim.flags_of(rep), Egitim.goal_details(def, rep.get("eval", {}), _setup, METRICS))




## Beynin şu anki kararını sözle anlatır (eylem: her bacakta kalça, diz; −1…1)
func _describe(a: PackedFloat32Array) -> String:
	if a.size() < 8:
		return ""
	var big := 0.0
	for x in a:
		big = maxf(big, absf(x))
	if big < 0.15:
		return "Şu an: bacaklar neredeyse kıpırdamıyor, robot duruşunu koruyor."
	var parts: Array = []
	var front := (a[0] + a[2]) * 0.5
	var rear := (a[4] + a[6]) * 0.5
	var d1 := (a[0] + a[6]) * 0.5
	var d2 := (a[2] + a[4]) * 0.5
	if d1 * d2 < -0.04 and absf(d1 - d2) > 0.5:
		parts.append("çapraz bacak çiftlerini sırayla atıyor (tırıs gibi)")
	else:
		if front > 0.25:
			parts.append("ön bacakları ileri uzatıyor")
		elif front < -0.25:
			parts.append("ön bacakları geri çekiyor")
		if rear > 0.25:
			parts.append("arka bacakları ileri getiriyor")
		elif rear < -0.25:
			parts.append("arka bacaklarıyla geri itiyor")
	var knees := (a[1] + a[3] + a[5] + a[7]) * 0.25
	if knees > 0.3:
		parts.append("dizleri büküyor")
	elif knees < -0.3:
		parts.append("dizleri açıyor")
	if parts.is_empty():
		parts.append("bacakları küçük adımlarla oynatıyor")
	return "Şu an: " + ", ".join(parts) + "."


## Seviyenin yıldız koşullarında "rounds" (sınava girilene dek eğitilen tur, en çok N): N ve yıldızın sırası
## (kesif.gd; Uzay Üssü'ndeki gibi)
func _find_round_goal() -> void:
	var rg := Kesif.round_goal(def)
	_round_goal = int(rg[0])
	_round_goal_star = int(rg[1])


func _refresh_top() -> void:
	if mode != "train":
		return
	var g: int = lab.generation()
	var b: int = lab.budget()
	var note := "bu tur: %s / 2,56 sn" % UI.num(step_in_round * DT, 1)
	if practice or lab.training_finished():
		note = "bütçe bitti"
	elif _round_goal > 0:
		note = Kesif.round_goal_text(g, _round_goal, _round_goal_star)
	elif user_ff:
		note = "hızlı ileri"
	elif updating:
		note = "beyin güncelleniyor…"
	elif _eff_speed >= 0.0 and speed > 0.0 and _eff_speed < speed * 0.85:
		note = "gerçek hız %s×" % UI.num(_eff_speed, 1)
	ui.progress("Tur %d / %d" % [mini(g + (0 if lab.training_finished() else 1), b), b], g, b, note, _round_goal > 0 and g > _round_goal)
	if exam_btn != null:
		exam_btn.disabled = g < 1
		exam_btn.tooltip_text = "" if g >= 1 else "Önce en az bir tur eğit."
	if ff_btn != null:
		ff_btn.disabled = g >= b or user_ff or practice


func _reward_labels() -> void:
	var ti = JSON.parse_string(lab.term_info_json())
	term_info = ti if ti is Array else []
	term_names.clear()
	var labels := {}
	# Düzenlenmiş kodun kaydırıcıları ve satırları (odul_editoru.gd); yoksa kartın dosyası
	var params = OdulEditoru.setup_params(lab, _setup)
	if params is Array:
		for p in params:
			labels[String(p["name"])] = String(p["label"])
	var src: PackedStringArray = OdulEditoru.setup_source(lab, _setup).split("\n")
	for t in term_info:
		var lab_text := String(t["label"]).strip_edges()
		var key := lab_text.split(" ")[0]
		var name := ""
		if labels.has(key):
			name = labels[key]
		else:
			var line := int(t.get("line", 0))
			var ctx := src[line - 2].to_lower() if line >= 2 and line - 2 < src.size() else ""
			if ctx.contains("fallen"):
				name = "Düşme cezası"
			elif ctx.contains("down"):
				name = "Yerde olma"
			else:
				name = lab_text
		var cut := name.find(" (")
		if cut > 0:
			name = name.substr(0, cut)
		term_names.append(name)


func _update_reward() -> void:
	if term_info.is_empty():
		_reward_labels()
	var vals: PackedFloat32Array = lab.term_values(sel)
	for c in reward_rows.get_children():
		c.queue_free()
	var total := 0.0
	var merged := {}
	var order: Array = []
	for i in mini(vals.size(), term_names.size()):
		var name: String = term_names[i]
		if not merged.has(name):
			merged[name] = 0.0
			order.append(name)
		merged[name] += vals[i]
		total += vals[i]
	for name in order:
		var row := UI.hbox(8)
		var l := UI.label(name, 14, UI.TEXT2)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var v: float = merged[name]
		var digits := 2 if absf(v) < 1.0 else 1
		row.add_child(UI.label(("+" if v > 0.0 else "") + UI.num(v, digits), 15, UI.GREEN if v > 0.0 else (UI.RED if v < 0.0 else UI.MUTED), true))
		reward_rows.add_child(row)
	ui.note("reward", "bu deneme %s" % ("+" if total > 0.0 else "") + UI.num(total, 1), "Beyin, toplam ödülü artıran hareketleri güçlendirir.")


# ------------------------------------------------------------------ anlatıcı

## Biten turlar: grafik, anlatıcı, hayalet ve bildirim
func _after_rounds(count: int) -> void:
	var hist = JSON.parse_string(lab.history_json())
	if not hist is Array:
		return
	if chart != null:
		chart.rounds = hist
		chart.queue_redraw()
		if not hist.is_empty():
			ui.chart_stat.text = "%d. tur: %s" % [int(hist[hist.size() - 1]["round"]), _short(hist[hist.size() - 1])]
	for j in range(maxi(0, hist.size() - count), hist.size()):
		var r: Dictionary = hist[j]
		var text := _narrate(r)
		var sc := float(r.get("practice_reward", r.get("eval", {}).get("reward_sum", 0.0)))
		if sc > _best_score + 0.01 and j > 0:
			text += " [color=#facc15]Yeni en iyi![/color]"
		_best_score = maxf(_best_score, sc)
		if j == hist.size() - 1 and not user_ff and not _round_ends.is_empty():
			text += " " + _swarm_text(_round_ends)
		lines.append("[b]%d. tur:[/b] %s" % [int(r["round"]), text])
		if j == hist.size() - 1 and count > 0 and not user_ff:
			ui.round_done("%d. tur: %s" % [int(r["round"]), _short(r)])
		var e: Dictionary = r.get("eval", {})
		if not _first_said and String(e.get("end", "")) != "fallen" and float(e.get("distance", 0.0)) >= 1.0:
			_first_said = true
			lines.append("[color=#4ade80]İlk adımlar![/color] Deneme yürüyüşünde robot %s m yürüdü: beyin bacaklarını sırayla oynatmayı buldu." % UI.num(float(e["distance"]), 1))
		_lesson_lines(r)
	_hack_check(hist)
	if count > 0:
		_round_ends.clear()
		_round_pushes = 0
	_show_lines()
	if count > 0 or hist.size() > 0:
		if not user_ff:
			view.set_ghost(lab.ghost())
	_refresh_top()


## Ders planında dönüm noktaları (her biri bir kez): yeni bir derse çıkan ilk robotlar, robotların
## yarısının son derse varması
func _lesson_lines(r: Dictionary) -> void:
	var c = r.get("lessons", null)
	if not c is Array or lesson_cm.size() != c.size():
		return
	var total := 0
	for x in c:
		total += int(x)
	for k in range(1, c.size()):
		if int(c[k]) > 0 and not _said.has("ders%d" % k):
			_said["ders%d" % k] = true
			lines.append("[color=#4ade80]%d. ders:[/color] ilk robotlar çıktı (%d robot), zemin: %s." % [k + 1, int(c[k]), RobotCharts.lesson_name(float(lesson_cm[k]))])
	if int(c[c.size() - 1]) * 2 >= total and not _said.has("yari"):
		_said["yari"] = true
		lines.append("[color=#4ade80]Son ders:[/color] robotların yarısı burada (%d / %d)." % [int(c[c.size() - 1]), total])


## Ödül hackleme uyarısı (bir kez): son ~10 turun ortalama ödülü eğitimin başındakinden belirgin
## biçimde yüksek ama deneme yürüyüşünün yolu artmadı
func _hack_check(hist: Array) -> void:
	if _hack_said or mode != "train" or hist.size() < 10:
		return
	var rw: Array = []
	var gl: Array = []
	for r in hist:
		rw.append(float(r.get("mean_return", 0.0)))
		gl.append(float(RobotCharts.round_walk(r).get("distance", 0.0)))
	# Robot yürümeyi geç öğrenir (doğru kurulumda da yol bütçenin ~%60'ına dek küçük): uyarı daha geç
	if Kesif.reward_hacking(rw, gl, Kesif.goal_value(def, "distance", 8.0), int(lab.budget()), 0.65):
		_hack_said = true
		lines.append(Kesif.hack_line())
		if hack_note != null:
			hack_note.visible = true


func _show_lines() -> void:
	ui.say(lines)


## Sürünün bu turdaki bitişleri (çekirdeğin bitiş kayıtlarından)
func _swarm_text(ends: Dictionary) -> String:
	var parts: Array = []
	if _round_pushes > 0:
		parts.append("%d itme" % _round_pushes)
	var p := int(ends.get("passed", 0))
	var f := int(ends.get("fallen", 0))
	var s := int(ends.get("stuck", 0))
	var t := int(ends.get("timeout", 0))
	if p > 0:
		parts.append("%d robot dersini geçti" % p)
	if f > 0:
		parts.append("%d robot düştü" % f)
	if s > 0:
		parts.append("%d robot yerinde saydı" % s)
	if t > 0:
		parts.append("%d robot %d sn ayakta kaldı" % [t, int(episode_s)])
	if parts.is_empty():
		return ""
	return "[color=#9fb0c2]Sürüde bu tur: %s.[/color]" % ", ".join(parts)


func _short(r: Dictionary) -> String:
	var e := RobotCharts.round_walk(r)
	var stars := RobotCharts.stars_of(e, def.get("goals", {}), _setup)
	var st := " · " + "★".repeat(stars) if stars > 0 else ""
	var walks := int(r.get("practice_walks", 1))
	if walks > 1:
		return "ortalama %s m, %d/%d düştü%s" % [UI.num(float(e.get("distance", 0.0)), 1), int(r.get("practice_falls", 0)), walks, st]
	if String(e.get("end", "")) == "fallen":
		return "%s sn'de düştü, %s m%s" % [UI.num(float(e.get("time_s", 0.0))), UI.num(float(e.get("distance", 0.0)), 1), st]
	return "%s m, ayakta%s" % [UI.num(float(e.get("distance", 0.0)), 1), st]


## Bir turun deneme yürüyüşü için anlatıcı cümlesi
func _narrate(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	var t := float(e.get("time_s", 0.0))
	var d := float(e.get("distance", 0.0))
	var out := ""
	if end == "fallen":
		out = "Deneme yürüyüşünde robot %s sn sonra düştü (%s m ilerledi)." % [UI.num(t), UI.num(d, 1)]
	elif absf(d) < 0.5:
		out = "Deneme yürüyüşünde robot %d sn boyunca olduğu yerde dikildi." % int(round(t))
	elif d < 0.0:
		out = "Deneme yürüyüşünde robot %d sn boyunca geri geri gitti (%s m)." % [int(round(t)), UI.num(d, 1)]
	else:
		out = "Deneme yürüyüşü: %d sn'de %s m yürüdü (%s m/s)." % [int(round(t)), UI.num(d, 1), UI.num(float(e.get("speed", 0.0)), 2)]
	var falls := int(e.get("falls", 0))
	if falls > 0 and end != "fallen":
		out += " %d kez düştü, yerde devam etti." % falls
	if float(e.get("mean_height", 0.4)) < 0.3 and end != "fallen":
		out += " Gövdesi alçakta (ortalama %s m)." % UI.num(float(e.get("mean_height", 0.0)), 2)
	var walks := int(r.get("practice_walks", 1))
	if walks > 1:
		out += " %d ayrı dizilişte ortalama %s m, %d düşüş." % [walks, UI.num(float(r.get("practice_distance", 0.0)), 1), int(r.get("practice_falls", 0))]
	var stars := RobotCharts.stars_of(RobotCharts.round_walk(r), def.get("goals", {}), _setup)
	if stars > 0:
		out += " " + "★".repeat(stars)
	out += " Ortalama ödül %s." % UI.num(float(r.get("mean_return", 0.0)))
	return out


## Sürüye bakıp dikkat çeken bir davranışı anlatır (aynı gözlem en erken 40 sn sonra tekrarlanır).
## Anlatıcı davranışı söyler, nedenini değil: teşhis oyuncunun (kesif.gd).
func _observe() -> void:
	var n := _robot_count()
	if n == 0 or shown_states.size() != n * 6:
		return
	# Bacaklar kıpırdıyor sayılan motor gücü: en yüksek gücün %6'sı (güç = eklemlerde |tork · açısal hız|)
	var busy := 0.06 * 16.0 * float(_cost.get("max_torque", 25.0))
	var c := {"still": 0, "jitter": 0, "down": 0, "low": 0, "walk": 0, "alive": 0}
	for i in n:
		if shown_states[i * 6] < 0.5:
			continue
		c["alive"] += 1
		if shown_states[i * 6 + 1] > 0.5:
			c["down"] += 1
			continue
		var prog := shown_states[i * 6 + 2]
		if i < ep_steps.size() and ep_steps[i] > 150 and absf(prog) < 0.3:
			if shown_states[i * 6 + 3] > busy:
				c["jitter"] += 1
			else:
				c["still"] += 1
		if shown_cur[i * POSE + 1] < 0.3:
			c["low"] += 1
		if prog > 1.0:
			c["walk"] += 1
	var fallen := int(_obs_ends.get("fallen", 0))
	var ended := int(_obs_ends.get("ended", 0))
	_obs_ends.clear()
	# Düşüş oranı yalnızca yeterince deneme bittiyse anlamlı (çoğu robot yürüyorsa az deneme biter)
	var fall_ratio := float(fallen) / float(ended) if ended >= maxi(6, int(n * 0.15)) else 0.0
	var many := func(k: int, frac: float) -> bool: return k >= maxi(3, int(n * frac))
	var cands: Array = []
	if not _first_said and many.call(c["walk"], 0.05):
		_first_said = true
		cands.append(["first", "[color=#4ade80]İlk adımlar![/color] %d robot bir metreden fazla yürüdü: beyin bacaklarını sırayla oynatmayı buluyor." % c["walk"]])
	if fall_ratio >= 0.5:
		cands.append(["topple", "Robotlar birkaç adımda devriliyor: %d / %d deneme düşüşle bitti." % [fallen, ended]])
	if many.call(c["jitter"], 0.3):
		cands.append(["jitter", "Robotlar adım atmadan sallanıyor (%d / %d): bacaklar kıpırdıyor, gövde ilerlemiyor." % [c["jitter"], n]])
	if many.call(c["low"], 0.2):
		cands.append(["low", "Robotların gövdesi çöküyor: %d / %d robotun gövdesi 0,3 m'nin altında." % [c["low"], n]])
	if many.call(c["down"], 0.2):
		cands.append(["down", "Düşen robotlar yerde yatıyor ama denemeleri sürüyor (%d / %d)." % [c["down"], n]])
	if many.call(c["still"], 0.35):
		cands.append(["still", "Robotlar olduğu yerde dikiliyor (%d / %d)." % [c["still"], n]])
	for cand in cands:
		var key: String = cand[0]
		if key != "first" and float(_remark_cool.get(key, -1e9)) > _sim_clock() - 40.0:
			continue
		_remark_cool[key] = _sim_clock()
		lines.append(("" if key == "first" else "[color=#7dd3fc]Gözlem:[/color] ") + String(cand[1]))
		_show_lines()
		return


func _sim_clock() -> float:
	return lab.generation() * ROLLOUT * DT + step_in_round * DT


# ------------------------------------------------------------------ ekran görüntüleri

## --kamera-turu=/klasör: ısınma bittikten sonra her kameradan bir görüntü alır ve kapanır
func _camera_tour(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	while user_ff or lab.ff_running():
		await get_tree().process_frame
	await get_tree().create_timer(float(app.opts.get("tur-bekle", "6"))).timeout
	for i in RobotView.CAM_NAMES.size():
		view.set_camera(i)
		cam_btn.text = "Kamera: " + view.camera_name()
		await get_tree().create_timer(3.0).timeout
		var cname := String(view.camera_name()).replace(" ", "_").replace("ö", "o").replace("ü", "u").replace("ç", "c").replace("ş", "s").replace("ı", "i").replace("ğ", "g")
		await _save_shot(dir.path_join("%s_%d_%s.png" % [app.level_id, i, cname]))
	if app.opts.has("tur-hizli"):
		# Hızlı ileri: kayıttan tekrar (genel kameradan önce takip kamerasına dön)
		view.set_camera(0)
		cam_btn.text = "Kamera: " + view.camera_name()
		_fast_forward()
		while not (user_ff and replay.size() >= POSE * 2 and replay_wall > 3.0):
			await get_tree().process_frame
		await _save_shot(dir.path_join("%s_hizli_ileri.png" % app.level_id))
	if app.opts.has("sinav-goruntusu"):
		_go_exam()
		return
	get_tree().quit()


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("ekran görüntüsü: ", path)


## --sinav-goruntusu: sınav yürüyüşünün ortasında bir görüntü. --sonuc-goruntusu da verilmişse sınav
## sürer ve sonuç ekranı kendi görüntüsünü alır; verilmemişse burada kapanır.
func _exam_shot(path: String) -> void:
	await get_tree().create_timer(float(app.opts.get("tur-bekle", "6"))).timeout
	if is_inside_tree():
		await _save_shot(path)
		if not app.opts.has("sonuc-goruntusu"):
			get_tree().quit()
