extends Control
## Uçuş Akademisi'nin eğitim ekranı (iki kip):
## - "train": pekiştirmeli öğrenme turları gerçek zamanlı (1× = gerçek zaman: saniyede 50 ortam
##   adımı, bir adım 0,02 sn) ya da Hızlı ileri; anlatıcı (ortalama ödül belirgin biçimde artıp deneme
##   uçuşu hedefe yaklaşmıyorsa bir kez "ödül hackleniyor olabilir" der; kesif.gd), deneme uçuşları
##   grafiği. Bir tur her drone için 128 adımdır (2,56 sn); turun sonunda beyin güncellenir ve
##   gürültüsüz bir deneme uçuşu yapılır.
##   Güncelleme arka planda yapılır (Hızlı ileri'nin iş parçacığıyla); görüntü bu sırada önceden
##   hesaplanmış adımlardan akmaya devam eder, böylece ekran takılmaz. Bütçe bitince en iyi beyin
##   deneme uçuşlarını tekrar tekrar uçar.
## - "exam": en iyi beynin sınav uçuşu (gerçek zamanlı), sonra sonuç ekranı. "replay": aynı uçuşu
##   yeniden izlemek (sonuç ekranından).
## Her kipte: 3D görünüm, drone'un gözü (uçuş bilgisayarı, pusula, pil, rüzgâr), beynin kararı.
## Rüzgâr: parkurun `wind`i sınavın rüzgârıdır; eğitimde rüzgâr, seviyenin eğitim rüzgârı varsa
## (`training_wind`) ve kurulumda "Eğitimde rüzgâr" açıksa esler. Gözdeki rüzgâr göstergesi ve sınavın
## alt başlığı ("sert rüzgârda") buna göre.
## Geliştirme kısayolu: --sinav-goruntusu=/dosya.png sınavın --tur-bekle (6) saniyesinde ve karar anında
## (dosya_son.png) görüntü alır; --sonuc-goruntusu da verilmemişse sonra kapanır.

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const OdulEditoru := preload("res://academy/odul_editoru.gd")
const Egitim := preload("res://academy/egitim.gd")
const UcusView := preload("res://academy/ucus_view.gd")
const UcusCharts := preload("res://academy/ucus_charts.gd")
const Ayarlar := preload("res://academy/ayarlar.gd")

const SPEEDS := [[0.0, "Duraklat"], [0.5, "0,5×"], [1.0, "1×"], [2.0, "2×"], [4.0, "4×"]]
const STEPS_PER_S := 50.0
const DT := 0.02
## PPO: drone başına tur başına adım (çekirdekteki ROLLOUT_STEPS)
const ROLLOUT := 128
## Hızlı ileri'nin tur sayısı; uzun bütçede (200 turdan çok) LONG_FF_ROUNDS
const FF_ROUNDS := 5
## İzlenen drone düşünce kameranın enkazda kaldığı süre (simülasyon saniyesi)
const HOLD_S := 0.8
## Son kapının ortasına bu kadar yakında biten uçuş parkuru bitirmiştir (m)
const FINISH_M := 3.0
const LONG_FF_ROUNDS := 20
const POSE := 12

var app
var hangar
var mode := "train"
var args: Dictionary = {}
var def: Dictionary = {}
var course: Dictionary = {}
var speed := 1.0
var acc := 0.0
## Önceden hesaplanmış adımlar: her biri [pozlar, olaylar]
var queue: Array = []
var shown_prev := PackedFloat32Array()
var shown_cur := PackedFloat32Array()
## Üreticinin son iki pozu (kuyruğun sonu)
var head := PackedFloat32Array()
var head_prev := PackedFloat32Array()
## Her drone'un bu denemesinde geçen adım (zaman aşımını kazadan ayırmak için)
var ep_steps := PackedInt32Array()
var step_in_round := 0
## Turun sonu: beyin arka planda güncelleniyor
var updating := false
## Oyuncunun Hızlı ileri'si sürüyor
var user_ff := false
var _ff_pending := false
## Hızlı ileri'ye bir basışta eğitilen tur (oyuncu botu da okur)
var ff_rounds := FF_ROUNDS
var solo_done := false
var sel := 0
var follow_leader := true
## İzlenen drone'un uçuşu bitti (parkuru bitirerek mi)
var _sel_reset := false
var _sel_done := false
## İzlenen drone düştü: kamera bu kadar süre daha (simülasyon saniyesi) enkazda kalır
var _hold_t := 0.0
## Her drone'un yavaş (takılmış) geçirdiği süre: öndekini seçerken takılan drone geride sayılır
var slow_t := PackedFloat32Array()
var lines: Array = []
var _frame := 0
## Bütçe bitti: en iyi beyin deneme uçuşunda (tekrar tekrar)
var practice := false
var _practice_wait := 0.0
## Uçuş bitti (sınav ya da deneme): sonuç bandı ve bekleme
var _flight_over := false
var _end_wait := 0.0
var _ghost_t := 0.0
var _best_score := -INF
## Ödül hackleme uyarısı söylendi mi (eğitim başına bir kez)
var _hack_said := false
var hack_note: Label
## Yıldız koşulu "en çok N turda" ise N ve o yıldızın sırası (1–3); yoksa 0 (üst çubukta bütçenin yanında;
## oyuncu botu da okur)
var _round_goal := 0
var _round_goal_star := 0
var _fps_t := 0.0
var _gates_total := 0
var _finish_gates := 0
var _reward_file := ""
## Eğitilen kurulum (ödülün düzenlenmiş kodu `reward_code` dahil)
var _setup: Dictionary = {}
## Eğitim uçuşları rüzgârlı mı (seviyenin eğitim rüzgârı ve kurulumda "Eğitimde rüzgâr"; bütçe bitince
## deneme uçuşu da bu havada)
var _train_wind := false
## Sık orman seviyesi: her drone kendi ormanında uçabilir. Ekranda izlenenin ormanı ve orada uçanlar
## vardır; eğitimde, denemede ve sınavda ayrı ormanlar kullanılır.
var _forest := false
## Burnu uçuş bilgisayarı çeviriyor (beynin sapma komutu kullanılmaz)
var _nose := false
var _forest_sel := -1
var _forest_dirty := true
var _mask_dirty := true
## Sınavda uçulan ormanlar: bitiş nedenleri, ekrandaki sıra ve kalanların tek tek açılışı
var exam_row
var _ends: Array = []
var _reveal: Array = []
var _reveal_t := 0.0

var view
var eye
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
## Ortak çerçeve (egitim.gd), ağın etkinliği ve sınavda anlatılan olaylar için son durum
var ui
var net
var _said := {}
var _exam_t := 0.0
var infl_label: Label


func open(a: Dictionary) -> void:
	args = a
	mode = a.get("mode", "train")
	hangar = app.hangar
	def = app.level_def(app.level_id)
	_find_round_goal()
	var lim: Dictionary = def["limits"]
	course = JSON.parse_string(hangar.course_json(mode == "exam"))
	_gates_total = course.get("gates", []).size()
	_finish_gates = _gates_total * maxi(int(def.get("finish_laps", 1)), 1)
	ff_rounds = LONG_FF_ROUNDS if int(lim["rounds"]) > 200 else FF_ROUNDS
	var su = JSON.parse_string(hangar.setup_json())
	_reward_file = String(su.get("reward", "")) if su is Dictionary else ""
	_setup = su if su is Dictionary else {}
	_forest = def.get("forest", null) is Dictionary
	_nose = _forest and float(def["forest"].get("nose_gain", 0.0)) > 0.0
	_train_wind = bool(course.get("training_wind", false)) and su is Dictionary and (bool(su.get("wind_training", false)) or bool(def.get("always_wind", false)))
	# Drone'un gözünde rüzgâr: sınavda sınavın rüzgârı; eğitimde o ya da eğitimin rüzgârı
	var windy := bool(course.get("wind", false)) or (mode == "train" and _train_wind)

	ui = Egitim.build(self, app, {
		"mode": mode,
		"back": _back,
		"back_text": "←  Garaj" if mode == "train" else "←  Geri",
		"speeds": SPEEDS,
		"set_speed": _set_speed,
		"watch": [_prev_drone, _toggle_follow, _next_drone],
		"curve": "Öğrenme eğrisi · deneme uçuşları",
		"exam_note": "Ödül yok, öğrenme yok. Hakem yalnızca kapıları, süreyi ve kuralları izler.",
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
	ui.ff_note.text = "Görüntüsüz eğitiliyor. Her tur bütçeden düşer."
	view = UcusView.new()
	ui.set_view(view)

	# Görünümün düğmeleri
	cam_btn = Egitim.view_button("Kamera: takip", _cycle_cam)
	if _forest:
		cam_btn.tooltip_text = "Genel görünümde ağaçların yalnızca alt gövdesi çizilir."
	ui.tools.add_child(cam_btn)
	# Ormanda son denemenin yolu başka bir ormandan geçer: eğitimde çizilmez
	if not (_forest and mode == "train"):
		var gh := Egitim.view_button("Hayalet", _toggle_ghost, true)
		gh.button_pressed = true
		gh.tooltip_text = "Son deneme uçuşunun yolu" if mode == "train" else "Uçuşun yolu"
		ui.tools.add_child(gh)
	if int(lim.get("max_rays", 0)) > 0:
		var rb := Egitim.view_button("Işınlar", _toggle_rays, true)
		rb.button_pressed = true
		ui.tools.add_child(rb)

	# Alt çubuk
	if mode == "train":
		ff_btn = UI.button("Hızlı ileri: %d tur" % ff_rounds, "", _fast_forward)
		ff_btn.tooltip_text = "Görüntüsüz eğitir; tur bütçesinden düşer."
		ui.controls.add_child(ff_btn)
		exam_btn = UI.button("Sınava geç  →", "Primary", _go_exam)
		exam_btn.custom_minimum_size.x = 150
		ui.controls.add_child(exam_btn)
		var hover := _gates_total == 0
		ui.chart_title.text = UI.upper("Öğrenme eğrisi · " + ("parkuru bitirme oranı" if _forest else ("hedefte geçen süre" if hover else "geçilen kapı")))
		if _forest:
			chart = UcusCharts.ForestChart.new()
			chart.tooltip_text = "Her turdan sonra beyin %d eğitim ve %d yeni orman uçuşunda denenir." % [_practice_forests(), _practice_forests()]
		else:
			chart = UcusCharts.RoundChart.new()
			chart.hover = hover
			chart.full = maxi(_finish_gates, 1)
		chart.budget = int(lim["rounds"])
		Egitim.put_chart(ui, chart)
		ui.set_legend(UcusCharts.forest_legend() if _forest else [[UI.TEXT2, "ortalama ödül", "cizgi"]])
	else:
		ui.controls.add_child(UI.button("Sonuca dön  →" if args.get("replay", false) else "Sonucu göster  →", "Primary", _finish_exam))

	# Sağ sütun: canlı şema ya da hakem kaydı ve göstergeler
	if _forest and mode != "train":
		var wv: VBoxContainer = ui.block("world", "Sınav ormanları", "")
		exam_row = UcusCharts.ForestRow.new()
		exam_row.total = int(def["forest"].get("exam_forests", 20))
		wv.add_child(exam_row)
	var sv: VBoxContainer = ui.block("sensors", "Sensörler" if mode == "train" else "Drone'un gözü")
	eye = UcusCharts.DroneEye.new()
	eye.windy = windy
	sv.add_child(eye)
	eye.custom_minimum_size = Vector2(320, 170)
	if mode == "train":
		var bv: VBoxContainer = ui.block("brain", "Beyin", "%d giriş" % Egitim.inputs_of(hangar))
		net = Egitim.Ag.new()
		bv.add_child(net)
		infl_label = UI.para("", 14, UI.TEXT)
		bv.add_child(infl_label)
	var mv: VBoxContainer = ui.block("motors", "Motorlar" if mode == "train" else "Beynin komutları", "4 komut")
	brain = Egitim.Komutlar.new()
	mv.add_child(brain)
	if mode == "train":
		var rv: VBoxContainer = ui.block("reward", "Hakem · ödül" + (" · düzenlenmiş kod" if OdulEditoru.edited(_setup) else ""), "dünya · olaylar")
		# Ödül hackleme uyarısı burada kalıcı (anlatıcıda bir kez söylenir)
		hack_note = Kesif.hack_note()
		rv.add_child(hack_note)
		reward_rows = Egitim.scroll_rows(rv)
	else:
		ui.hakem.event(0.0, "Sınav başladı" + (": %d yeni orman" % int(exam_row.total) if _forest else (": sert rüzgâr" if bool(course.get("wind", false)) else ": kalkış")))

	view.build(def, course)
	_set_speed(clampi(int(app.opts.get("speed-index", Ayarlar.speed_index(SPEEDS, mode != "train"))), 0, SPEEDS.size() - 1))
	for k in int(app.opts.get("cam", "0")):
		_cycle_cam()
	match mode:
		"train":
			_after_rounds(0)
			if int(args.get("warmup", 0)) > 0 and hangar.fast_forward(int(args["warmup"])):
				user_ff = true
				ff_panel.visible = true
			elif hangar.training_finished():
				_start_practice()
			else:
				_reset_display()
		_:
			hangar.exam_begin(0)
			_reset_display()
			if app.opts.has("sinav-goruntusu") and not args.get("replay", false):
				_exam_shot(String(app.opts["sinav-goruntusu"]))
	_refresh_top()


# ------------------------------------------------------------------ düğmeler

## Başka ekrana geçerken: bu ekran kare sonunda silinene dek bir kez daha işlenmesin (yoksa turun
## sonundaki güncellemeyi arka planda yeniden başlatabilir; sınav ekranı onu beklerken takılırdı)
func _leave() -> void:
	set_process(false)
	_stop_background()


func _back() -> void:
	_leave()
	hangar.solo_end()
	if mode == "exam" and args.get("replay", false):
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
	else:
		app.go("garage")


func _stop_background() -> void:
	hangar.ff_cancel()
	while hangar.ff_running():
		hangar.ff_poll()
		OS.delay_msec(5)


func _set_speed(i: int) -> void:
	speed = SPEEDS[i][0]
	for k in speed_buttons.size():
		(speed_buttons[k] as Button).button_pressed = k == i


func _cycle_cam() -> void:
	view.cycle_camera()
	cam_btn.text = "Kamera: " + view.camera_name()


func _toggle_rays() -> void:
	view.show_rays = not view.show_rays


func _toggle_ghost() -> void:
	view.set_show_ghost(not view.show_ghost)


func _toggle_follow() -> void:
	follow_leader = not follow_leader


func _drone_count() -> int:
	return shown_cur.size() / POSE


func _prev_drone() -> void:
	follow_leader = false
	if _hold_t > 0.0:
		_end_hold()
	var n := _drone_count()
	if n > 0:
		sel = (sel - 1 + n) % n


func _next_drone() -> void:
	follow_leader = false
	if _hold_t > 0.0:
		_end_hold()
	var n := _drone_count()
	if n > 0:
		sel = (sel + 1) % n


func _fast_forward() -> void:
	if user_ff or practice or hangar.training_finished():
		return
	if updating:
		# Tur sonundaki güncelleme bitince başlar
		_ff_pending = true
		return
	banner.visible = false
	if hangar.fast_forward(ff_rounds):
		user_ff = true
		ff_panel.visible = true
		_refresh_top()


func _go_exam() -> void:
	_stop_background()
	if hangar.generation() < 1:
		return
	_leave()
	hangar.solo_end()
	app.go("training", {"mode": "exam"})


## Sınavın sonucu: uçuş sürüyorsa görüntüsüz bitirilir; tekrar izlemede sonuca geri dönülür
func _finish_exam() -> void:
	if args.get("replay", false):
		_leave()
		hangar.solo_end()
		app.go("result", {"report": args.get("report", {}), "path": args.get("path", PackedVector3Array()), "replay": true})
		return
	var guard := 0
	while hangar.solo_step(250) and guard < 400:
		guard += 1
	var path: PackedVector3Array = hangar.ghost()
	var rep = JSON.parse_string(hangar.exam_report_json())
	hangar.solo_end()
	if rep is Dictionary and rep.has("stars"):
		app.record_result(app.level_id, rep)
		_leave()
		app.go("result", {"report": rep, "path": path})


# ------------------------------------------------------------------ adımlar ve görüntü

## Görüntüyü çekirdeğin şimdiki durumuna getirir (kuyruk boşalır)
func _reset_display() -> void:
	queue.clear()
	head = hangar.poses()
	head_prev = head
	shown_prev = head
	shown_cur = head
	acc = 0.0
	solo_done = false
	_flight_over = false
	var n := head.size() / POSE
	ep_steps.resize(n)
	for i in n:
		var st = JSON.parse_string(hangar.drone_state_json(i))
		ep_steps[i] = int(round(float(st.get("time", 0.0)) / DT)) if st is Dictionary else 0
	view.hero_hidden = false
	view.focus_wreck = {}
	view.settle = false
	_hold_t = 0.0
	_forest_dirty = true
	if exam_row != null:
		exam_row.ends = _ends
		exam_row.now = _ends.size()
		exam_row.queue_redraw()
	if mode == "exam" or practice:
		view.set_ghost(PackedVector3Array(), Color(0.98, 0.57, 0.24, 0.75))


## Kuyruğa çekirdeğin son adımını ekler (sıçrayan drone'lar için olaylarla)
func _push_current() -> void:
	var p: PackedFloat32Array = hangar.poses()
	if p.is_empty():
		return
	var events := _detect(head, p)
	head_prev = head
	head = p
	queue.push_back([p, events])


## İki ardışık adım arasında: yeniden başlayan drone (kaza, zaman aşımı ya da bitiş) ve tek drone'lu
## uçuşun bitişi
func _detect(a: PackedFloat32Array, b: PackedFloat32Array) -> Array:
	var events: Array = []
	var n := b.size() / POSE
	if ep_steps.size() != n:
		ep_steps.resize(n)
		ep_steps.fill(0)
	if a.size() != b.size():
		return events
	var solo := mode == "exam" or practice
	var episode_s := float(def.get("episode_s", 30.0))
	for i in n:
		var k := i * POSE
		ep_steps[i] += 1
		if solo:
			if a[k + 9] > 0.5 and b[k + 9] < 0.5:
				events.append(["end", i])
			continue
		var pa := Vector3(a[k], a[k + 1], a[k + 2])
		var pb := Vector3(b[k], b[k + 1], b[k + 2])
		if pa.distance_to(pb) < 0.55 and b[k + 11] >= a[k + 11]:
			continue
		# Deneme bitti, drone başa döndü
		var t := (ep_steps[i] - 1) * DT
		# Bitişin kendisi pozlarda görünmez (drone o adımda başa döner): son kapının önünde biten uçuş
		var done := _finish_gates > 0 and int(a[k + 11]) >= _finish_gates - 1 and pa.distance_to(UcusView._v3(course["gates"][-1]["pos"])) < FINISH_M
		var timeout := t >= episode_s - 0.05
		if not done and not timeout:
			var vel := Vector3.ZERO
			if head_prev.size() == a.size():
				vel = (pa - Vector3(head_prev[k], head_prev[k + 1], head_prev[k + 2])) / DT
				if vel.length() > 30.0:
					vel = Vector3.ZERO
			events.append(["wreck", i, UcusView.pose_tf(a, k), vel])
		events.append(["reset", i, done])
		ep_steps[i] = 1
	return events


## Kuyruğu dolu tutar: eğitimde canlı adım (turun son adımı ve güncelleme arka planda), sınavda ve
## denemede tek drone'un adımı
func _produce() -> void:
	if hangar.ff_running() or _flight_over:
		return
	var target := int(ceil(maxf(6.0, speed * STEPS_PER_S * 0.16)))
	var guard := 24
	while queue.size() < target and guard > 0:
		guard -= 1
		if mode == "train" and not practice:
			if hangar.training_finished():
				_budget_done()
				return
			if step_in_round >= ROLLOUT - 1:
				if hangar.fast_forward(1):
					updating = true
				return
			var got: int = hangar.live_step(1)
			step_in_round += 1
			if got > 0:
				step_in_round = 0
				_after_rounds(got)
		else:
			if solo_done:
				return
			if not hangar.solo_step(1):
				solo_done = true
		_push_current()


func _consume(delta: float) -> float:
	acc += delta * speed * STEPS_PER_S
	var popped := 0
	while acc >= 1.0 and not queue.is_empty():
		var item: Array = queue.pop_front()
		shown_prev = shown_cur
		shown_cur = item[0]
		_track_slow()
		for ev in item[1]:
			_event(ev)
		if _hold_t > 0.0:
			_hold_t -= DT
			if _hold_t <= 0.0:
				_end_hold()
		acc -= 1.0
		popped += 1
	if queue.is_empty() and acc > 1.0:
		acc = 1.0
	return delta * speed if popped > 0 or acc < 1.0 else 0.0


## Yavaş drone'ların süresi (bir adımda 1,6 cm'den az giden: 0,8 m/s'den yavaş)
func _track_slow() -> void:
	var n := shown_cur.size() / POSE
	if slow_t.size() != n:
		slow_t.resize(n)
		slow_t.fill(0.0)
	if shown_prev.size() != shown_cur.size():
		return
	for i in n:
		var k := i * POSE
		var d := Vector3(shown_cur[k], shown_cur[k + 1], shown_cur[k + 2]).distance_to(Vector3(shown_prev[k], shown_prev[k + 1], shown_prev[k + 2]))
		if d > 0.55:
			slow_t[i] = 0.0
		elif d < 0.016:
			slow_t[i] += DT
		else:
			slow_t[i] = 0.0


## Öndeki drone (görüntü için): en çok kapı geçen, eşitlikte sıradaki hedefe en yakın olan; uzun
## süredir takılı duran geride sayılır. Asılı kalmada hedefe en yakın olan.
func _score(i: int) -> float:
	var k := i * POSE
	var p := Vector3(shown_cur[k], shown_cur[k + 1], shown_cur[k + 2])
	if _gates_total == 0:
		return -p.distance_to(UcusView._v3(course["hover"]["pos"]))
	var g := int(shown_cur[k + 11])
	var target := UcusView._v3(course["gates"][g % _gates_total]["pos"])
	return g * 100.0 - p.distance_to(target) - (40.0 if _stuck(i) else 0.0)


func _stuck(i: int) -> bool:
	return i < slow_t.size() and slow_t[i] > 2.0


func _leader(n: int) -> int:
	var best := 0
	var best_s := -INF
	for i in n:
		var sc := _score(i)
		if sc > best_s:
			best_s = sc
			best = i
	return best


## İzlenecek sıradaki drone: parkurun ilk yarısındakilerin en öndekisi. En öndekine geçilseydi, herkes
## bitirmeye başlayınca o hep bitmek üzere olan uçuş olurdu: görüntü saniyede birkaç kez atlardı.
func _next_to_watch(n: int) -> int:
	var best := sel
	var best_s := -INF
	for i in n:
		if _finish_gates > 0 and int(shown_cur[i * POSE + 11]) * 2 >= _finish_gates:
			continue
		var sc := _score(i)
		if sc > best_s:
			best_s = sc
			best = i
	return best


func _event(ev: Array) -> void:
	match String(ev[0]):
		"wreck":
			if _wreck_here(int(ev[1])):
				var w: Dictionary = view.spawn_wreck(ev[2], ev[3])
				if int(ev[1]) == sel and _hold_t <= 0.0:
					view.focus_wreck = w
					_hold_t = HOLD_S
					sel_label.text = "Canlı · drone %d · düştü" % (sel + 1)
		"reset":
			_mask_dirty = true
			if _hold_t > 0.0:
				# Ekranda düşenin ormanı duruyor; yeni uçuşlar başka ormanda
				if not _one_world() and int(ev[1]) < view.crowd_mask.size():
					view.crowd_mask[int(ev[1])] = 0
			elif int(ev[1]) == sel:
				_sel_reset = true
				_sel_done = bool(ev[2])
				_forest_dirty = true
		"end":
			_flight_end()


## Düşeni gösterme süresi bitti: sıradaki drone'a (elle seçildiyse aynı drone'un yeni uçuşuna) geçilir
func _end_hold() -> void:
	_hold_t = 0.0
	view.focus_wreck = {}
	_sel_reset = true
	_sel_done = false
	_forest_dirty = true


## Bütün drone'lar ekrandaki ormanda mı uçuyor? (Ormansız seviyeler ve tek ormanlı eğitim)
func _one_world() -> bool:
	return not _forest or (mode == "train" and not practice and int(_setup.get("forests", 0)) == 1)


## Düşen drone ekrandaki ormanda mı? (Başka ormandakiler çizilmez.)
func _wreck_here(i: int) -> bool:
	return _one_world() or (i < view.crowd_mask.size() and view.crowd_mask[i] == 1)


func _practice_forests() -> int:
	return int(def["forest"].get("practice_forests", 1)) if _forest else 1


## Tek drone'lu uçuşun sonu (sınav ya da bütçe sonrası deneme): kazaysa drone düşer
func _flight_end() -> void:
	_flight_over = true
	var st = JSON.parse_string(hangar.drone_state_json(0))
	if not st is Dictionary:
		st = {}
	var end := String(st.get("end", ""))
	if UcusCharts.crashed(end) and shown_cur.size() >= POSE:
		var vel := Vector3.ZERO
		if shown_prev.size() == shown_cur.size():
			vel = (Vector3(shown_cur[0], shown_cur[1], shown_cur[2]) - Vector3(shown_prev[0], shown_prev[1], shown_prev[2])) / DT
		view.focus_wreck = view.spawn_wreck(UcusView.pose_tf(shown_cur, 0), vel)
		view.hero_hidden = true
	else:
		view.settle = true
		view._settle_t = 0.0
	view.set_ghost(hangar.ghost(), Color(0.98, 0.57, 0.24, 0.75))
	var t := float(st.get("time", 0.0))
	var gates := int(st.get("gates", 0))
	if _forest:
		_forest_flight_end(end, t, gates)
		return
	if practice:
		_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. En iyi beyin deneme uçuşunda: %s (%s sn). Hazırsan sınava geç." % [hangar.budget(), _flight_summary(end, t, gates, st), UI.num(t)])
		_practice_wait = 2.5
		return
	if end == "finished":
		_show_banner("Parkur bitti", "%s sn." % UI.num(t))
	elif _gates_total == 0:
		_show_banner("Sınav bitti: %s" % UcusCharts.end_text(end), "%s sn havada; hedefin içinde %s sn." % [UI.num(t), UI.num(float(st.get("hover", 0.0)))])
	else:
		_show_banner("Sınav bitti: %s" % UcusCharts.end_text(end), "%d kapıdan geçti, %s sn." % [gates, UI.num(t)])
	_exam_t = t
	_exam_verdict("Bitti: " + UcusCharts.end_text(end))
	_end_wait = 2.5 if not args.get("replay", false) else 1e9


## Ormanda uçuşun sonu. Denemede sıradaki deneme ormanına geçilir; sınavda ekranda uçulacak orman
## kaldıysa ona, yoksa kalan sınav ormanları ekransız uçulur ve sonuçları tek tek açılır.
func _forest_flight_end(end: String, t: float, gates: int) -> void:
	var ok := end == "finished"
	var what := "parkuru %s sn'de bitirdi" % UI.num(t) if ok else "%d. kapıya giderken %s (%s sn)" % [gates + 1, UcusCharts.end_text(end), UI.num(t)]
	if practice:
		_show_banner("Eğitim bütçesi bitti", "En iyi beyin, eğitimde görmediği bir ormanda: %s. Hazırsan sınava geç." % what)
		_practice_wait = 2.5
		return
	_ends.append(end)
	exam_row.ends = _ends
	exam_row.now = -1
	exam_row.queue_redraw()
	_forest_goals()
	ui.hakem.event(t, "%d. orman: %s" % [_ends.size(), "bitirdi" if ok else UcusCharts.end_text(end)])
	var fx = JSON.parse_string(hangar.forest_exam_json())
	var total := int(exam_row.total)
	var live: int = mini(int(fx.get("live", 1)) if fx is Dictionary else 1, total)
	_show_banner("%d. orman: %s" % [_ends.size(), "geçti" if ok else "geçemedi"], "Drone %s." % what)
	if _ends.size() < live:
		_end_wait = 1.8
		return
	# Kalan ormanlar: aynı beyin, görüntüsüz
	var rep = args.get("report", {}) if args.get("replay", false) else JSON.parse_string(hangar.exam_report_json())
	_reveal = []
	if rep is Dictionary:
		for f in (rep.get("flights", []) as Array).slice(_ends.size()):
			_reveal.append(String(f.get("end", "")))
	_reveal_t = -1.6 if not _reveal.is_empty() else 0.4
	_exam_t = t
	_end_wait = 1e9


## Ekransız uçulan sınav ormanlarının sonuçları tek tek açılır, sonra hakem kararını verir
func _reveal_forests(delta: float) -> void:
	if _reveal.is_empty() and _reveal_t == 0.0:
		return
	var before := _reveal_t
	_reveal_t += delta
	if before < 0.0 and _reveal_t >= 0.0:
		_show_banner("Kalan %d orman" % _reveal.size(), "Aynı beyin bu ormanları görüntüsüz uçuyor.")
	if _reveal_t < 0.1:
		return
	if not _reveal.is_empty():
		_reveal_t = 0.0001
		_ends.append(_reveal.pop_front())
		exam_row.ends = _ends
		exam_row.queue_redraw()
		_forest_goals()
		return
	if _reveal_t < 0.5:
		return
	_reveal_t = 0.0
	var passed := _ends.count("finished")
	_show_banner("Sınav bitti", ("Drone %d yeni ormanın hiçbirinde parkuru bitiremedi." % _ends.size()) if passed == 0
		else "Drone %d yeni ormandan %d tanesinde parkuru bitirdi." % [_ends.size(), passed])
	_exam_verdict(("%d ormanın hiçbiri geçilemedi" % _ends.size()) if passed == 0 else "%d ormanın %d tanesi geçildi" % [_ends.size(), passed])
	if app.opts.has("sinav-goruntusu"):
		_save_shot(String(app.opts["sinav-goruntusu"]).replace(".png", "_son.png"), not app.opts.has("sonuc-goruntusu"))
	_end_wait = 3.0 if not args.get("replay", false) else 1e9


func _flight_summary(end: String, t: float, gates: int, st: Dictionary) -> String:
	if _gates_total == 0:
		return "%s; hedefin içinde %s sn" % [UcusCharts.end_text(end), UI.num(float(st.get("hover", 0.0)))]
	return "%d kapı, %s" % [gates, UcusCharts.end_text(end)]


func _budget_done() -> void:
	if practice:
		return
	_start_practice()


## Bütçe bitince en iyi beyin eğitim parkurunda deneme uçuşu yapar (eğitimin havasında: "Eğitimde
## rüzgâr" açıksa rüzgârlı, değilse sakin), tekrar tekrar
func _start_practice() -> void:
	practice = true
	updating = false
	hangar.exam_begin(1)
	_reset_display()
	_show_banner("Eğitim bütçesi bitti", "%d turun hepsi kullanıldı. Şimdi en iyi beyin %s. Hazırsan sınava geç." % [hangar.budget(),
		"görmediği ormanlarda deneniyor" if _forest else "bir deneme uçuşu yapıyor"])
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
			print("FPS %d · %d drone · kalite %s" % [Engine.get_frames_per_second(), _drone_count(), Ayarlar.quality])
	var sim_dt := 0.0
	if mode == "train":
		sim_dt = _process_train(delta)
	else:
		sim_dt = _process_flight(delta)
	_render(delta, sim_dt)
	if _frame % 2 == 0:
		_update_panels()


func _process_train(delta: float) -> float:
	if hangar.ff_running():
		var got: int = hangar.ff_poll()
		if user_ff:
			var st: PackedInt32Array = hangar.ff_status()
			if st.size() == 2:
				ff_label.text = "Hızlı ileri: %d / %d tur" % [st[0], st[1]]
				ff_bar.max_value = st[1]
				ff_bar.value = st[0]
		if got > 0:
			_after_rounds(got)
		if not hangar.ff_running():
			step_in_round = 0
			if user_ff:
				user_ff = false
				ff_panel.visible = false
				if args.has("then"):
					var then: String = args["then"]
					args.erase("then")
					if then == "result":
						# Test kısayolu: sınav uçuşunu izlemeden doğrudan sonuç
						hangar.exam_begin(0)
						_finish_exam()
						return 0.0
					if then == "exam":
						_go_exam()
						return 0.0
				if hangar.training_finished():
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
			return 0.0
	var sim_dt := 0.0
	if practice:
		sim_dt = _process_flight(delta)
	else:
		sim_dt = _consume(delta)
		_produce()
	return sim_dt


## Tek drone'lu uçuş (sınav, tekrar izleme ya da bütçe sonrası deneme)
func _process_flight(delta: float) -> float:
	# Sınavda arka planda kalmış bir güncelleme varsa bitmesini al (yoksa adım üretilemez); eğitimde ve
	# bütçe sonrası denemede bunu _process_train yapar
	if mode != "train" and hangar.ff_running():
		hangar.ff_poll()
		return 0.0
	if _flight_over and queue.is_empty():
		if practice:
			_practice_wait -= delta
			if _practice_wait <= 0.0:
				hangar.exam_begin(1)
				_reset_display()
			return 0.0
		if _forest:
			_reveal_forests(delta)
		if _end_wait > 0.0:
			_end_wait -= delta
			if _end_wait <= 0.0:
				# Ormanda: ekranda uçulacak orman kaldıysa sıradakine geçilir
				if _forest and hangar.exam_next():
					banner.visible = false
					_reset_display()
				else:
					_finish_exam()
		# Düşen drone yine de yere insin
		return delta * maxf(speed, 1.0)
	var sim_dt := _consume(delta)
	_produce()
	_ghost_t += delta
	if _ghost_t > 0.25 and not _flight_over:
		_ghost_t = 0.0
		view.set_ghost(hangar.ghost(), Color(0.98, 0.57, 0.24, 0.75))
	return sim_dt


func _render(delta: float, sim_dt: float) -> void:
	var n := _drone_count()
	if n == 0:
		return
	_pick_sel(n)
	if _forest and not hangar.ff_running() and _hold_t <= 0.0:
		_show_forest()
	var alpha := clampf(acc, 0.0, 1.0)
	if _hold_t > 0.0:
		# Drone'un kendisi yeni uçuşunda: enkazın başında izlenen drone yok
		view.update_view(shown_prev, shown_cur, alpha, -1, -1, PackedFloat32Array(), 10.0, Vector3.ZERO, sim_dt, delta)
		return
	var sensors := PackedFloat32Array()
	var info: PackedFloat32Array = hangar.sensor_info() if not hangar.ff_running() else PackedFloat32Array()
	var wind := Vector3.ZERO
	if not hangar.ff_running():
		sensors = hangar.sensors(sel)
		var w: PackedFloat32Array = hangar.wind(sel)
		if w.size() == 3:
			wind = Vector3(w[0], w[1], w[2])
	var next := int(hangar.next_gate(sel)) if not hangar.ff_running() and _gates_total > 0 else -1
	view.update_view(shown_prev, shown_cur, alpha, sel, next, sensors, info[1] if info.size() >= 2 else 10.0, wind, sim_dt, delta)
	if not _forest and not hangar.ff_running() and _frame % 15 == 0:
		view.set_obstacles(hangar.obstacles(sel))


## İzlenen drone'un ormanı ve orada uçan öteki drone'lar (yalnızca değişince)
func _show_forest() -> void:
	if not (_forest_dirty or _mask_dirty or sel != _forest_sel):
		return
	var mask: PackedByteArray = hangar.same_forest(sel) if mode == "train" and not practice else PackedByteArray()
	if _forest_dirty or sel != _forest_sel:
		if not _one_world():
			# Başka bir orman: öncekinin enkazı kalmaz, kamera süzülmez
			view.clear_wrecks()
			view.cut()
		view.set_forest(hangar.obstacles(sel), mask)
	else:
		view.crowd_mask = mask
	_forest_sel = sel
	_forest_dirty = false
	_mask_dirty = false


func _pick_sel(n: int) -> void:
	if mode != "train" or practice:
		sel = 0
		return
	sel = clampi(sel, 0, n - 1)
	if _hold_t > 0.0:
		return
	# Parkuru bitiren drone'un yeni uçuşu da baştan izlenir
	if follow_leader and not (_sel_reset and _sel_done):
		var lead := _next_to_watch(n)
		# Eşik: kapı yarışında aşağı yukarı bir kapı ya da takılma, asılı kalmada 1 m
		var margin := 1.0 if _gates_total == 0 else 30.0
		# Uçuş sürerken ancak izlenen takılırsa ya da sonradan kalkan biri onu geçerse geçilir; başka
		# ormandakine hiç geçilmez: orman her an değişmesin
		var better: bool = _gates_total == 0 or ep_steps[lead] <= ep_steps[sel] or _stuck(sel)
		if lead != sel and (_sel_reset or (_one_world() and better and _score(lead) > _score(sel) + margin)):
			sel = lead
	_sel_reset = false


# ------------------------------------------------------------------ paneller

func _update_panels() -> void:
	var n := _drone_count()
	# Düşen drone'un başında göstergeler son değerlerinde durur
	if n == 0 or hangar.ff_running() or _hold_t > 0.0:
		return
	var k := sel * POSE
	var pos := Vector3(shown_cur[k], shown_cur[k + 1], shown_cur[k + 2])
	var fwd := Vector3(shown_cur[k + 3], shown_cur[k + 4], shown_cur[k + 5])
	var up := Vector3(shown_cur[k + 6], shown_cur[k + 7], shown_cur[k + 8])
	var left := up.cross(fwd)
	var vel := Vector3.ZERO
	if shown_prev.size() == shown_cur.size():
		var pv := Vector3(shown_prev[k], shown_prev[k + 1], shown_prev[k + 2])
		if pv.distance_to(pos) < 0.55:
			vel = (pos - pv) / DT
	var st = JSON.parse_string(hangar.drone_state_json(sel))
	if not st is Dictionary:
		st = {}
	var next := int(hangar.next_gate(sel)) if _gates_total > 0 else 0
	var gates := int(shown_cur[k + 11])
	var t := float(st.get("time", 0.0))
	var where := "hedefe" if _gates_total == 0 else "%d. kapıya" % (next + 1)
	var line := "%s gidiyor · %d kapı · %s sn · %s m/s · %s m yükseklik" % [where, gates, UI.num(t, 1), UI.num(vel.length(), 1), UI.num(pos.y, 1)]
	if _gates_total == 0:
		line = "hedefe %s m · hedefte %s sn · %s sn · %s m yükseklik" % [UI.num(pos.distance_to(UcusView._v3(course["hover"]["pos"])), 1), UI.num(float(st.get("hover", 0.0)), 1), UI.num(t, 1), UI.num(pos.y, 1)]
	if _flight_over and String(st.get("end", "")) != "":
		line = "%s · %d kapı · %s sn" % [UcusCharts.end_text(String(st["end"])), gates, UI.num(t, 1)]
		if _gates_total == 0:
			line = "%s · hedefte %s sn · %s sn" % [UcusCharts.end_text(String(st["end"])), UI.num(float(st.get("hover", 0.0)), 1), UI.num(t, 1)]
	if mode == "train" and not practice:
		sel_label.text = "Canlı · drone %d%s" % [sel + 1, " · öndeki" if sel == _leader(n) else ""]
		ui.watch_label.text = "izlenen: drone %d" % (sel + 1)
		if _forest:
			ui.info(line + " · bu ormanda %d drone" % maxi(view.crowd_mask.count(1), 1))
		else:
			ui.info(line + " · %d drone" % n)
	elif practice:
		sel_label.text = "Deneme uçuşu · en iyi beyin (%s)" % ("yeni orman" if _forest else ("rüzgârlı hava" if _train_wind else "sakin hava"))
		ui.info(line)
	else:
		sel_label.text = "Sınav uçuşu" if not args.get("replay", false) else "Sınav uçuşu · tekrar"
		if _forest and exam_row.now >= 0:
			sel_label.text += " · %d. orman" % (int(exam_row.now) + 1)
		ui.info(line)
	# Drone'un gözü
	eye.rays = hangar.sensors(sel)
	var si: PackedFloat32Array = hangar.sensor_info()
	eye.ray_range = si[1] if si.size() >= 2 else 10.0
	eye.beacon = hangar.beacon(sel)
	eye.up_body = Vector3(fwd.y, left.y, up.y)
	eye.vel_body = Vector3(vel.dot(fwd), vel.dot(left), vel.y)
	eye.target_name = "hedef" if _gates_total == 0 else "%d. kapı" % (next + 1)
	eye.has_second = _gates_total > 1
	if eye.has_second:
		var g2 := UcusView._v3(course["gates"][(next + 1) % _gates_total]["pos"]) - pos
		eye.beacon2 = Vector3(g2.dot(fwd), g2.dot(left), g2.dot(up))
	eye.battery = float(st.get("battery", 1.0)) if bool(course.get("battery", false)) else -1.0
	if eye.windy:
		var w: PackedFloat32Array = hangar.wind(sel)
		if w.size() == 3:
			var wv := Vector3(w[0], 0.0, w[2])
			var fh := Vector3(fwd.x, 0, fwd.z).normalized()
			var lh := Vector3(fh.z, 0, -fh.x)
			eye.wind = Vector2(wv.dot(fh), wv.dot(lh))
	eye.queue_redraw()
	# Beynin kararı
	var act: PackedFloat32Array = hangar.action(sel)
	brain.rows = _commands(act, shown_cur[k + 10])
	if mode != "train":
		_exam_watch(st, gates, t, pos)
		return
	net.layers = hangar.brain_layers()
	net.acts = hangar.brain_activations(sel)
	net.queue_redraw()
	infl_label.text = _describe(act, shown_cur[k + 10])
	if mode == "train" and reward_rows != null and _frame % 6 == 0 and not practice:
		_update_reward()
	if mode == "train":
		_refresh_top()


## Komut çubukları: itki (beyaz çizgi: asılı kalma itkisi) ve üç dönüş hızı
func _commands(a: PackedFloat32Array, thrust: float) -> Array:
	if a.size() < 4:
		a = PackedFloat32Array([-1, 0, 0, 0])
	var thr := clampf(thrust if thrust >= 0.0 else 0.5 * (a[0] + 1.0), 0.0, 1.0)
	return [
		{"ad": "İtki", "v": thr, "yazi": "%%%d" % int(round(thr * 100.0)), "isaret": 1.0 / 3.0},
		{"ad": "Yatış", "v": a[1], "orta": true, "yazi": _word(a[1], "sola", "sağa")},
		{"ad": "Yunuslama", "v": a[2], "orta": true, "yazi": _word(a[2], "burun yukarı", "burun aşağı")},
		{"ad": "Sapma", "v": 0.0 if _nose else -a[3], "orta": true, "yazi": "bilgisayar" if _nose else _word(-a[3], "sola dönüş", "sağa dönüş")},
	]


# ------------------------------------------------------------------ sınavda hakem

## Yıldız ölçülerinin hakem kaydındaki yazılışı: [metin (# yerine değer), ondalık, çarpan]
const METRICS := {
	"survived": ["havada kaldı", 0, 1, "havada kalamadı"], "hover_inside": ["hedefte # sn", 1], "gates": ["# kapı", 0],
	"finish_time": ["# sn", 1, 1, "bitirmedi"], "laps": ["# tur attı", 0], "lap_time": ["tur # sn", 1, 1, "tur tamamlanmadı"],
	"battery_left": ["pil %#", 0, 100], "rounds": ["# tur eğitim", 0], "neurons": ["# nöron", 0],
	"forests_passed": ["# orman", 0], "forest_time": ["ortalama # sn", 1, 1, "orman geçilmedi"],
	"train_forests": ["# eğitim ormanı", 0, 1, "her uçuşta yeni orman"],
}


## Sınav uçuşu sürerken: hedeflerin canlı durumu ve olaylar (geçilen kapılar, hedefte kalınan süre)
func _exam_watch(st: Dictionary, gates: int, t: float, pos: Vector3) -> void:
	var total := float(def.get("episode_s", 30.0))
	var head := "%d. orman · " % (int(exam_row.now) + 1) if _forest and exam_row.now >= 0 else ""
	ui.progress(head + "%s / %d sn" % [UI.num(t, 1), int(total)], t, total, "en iyi beyin")
	if ui.hakem.closed or _flight_over:
		return
	var hov := float(st.get("hover", 0.0))
	for k in 3:
		var parts: Array = []
		for m in _goal_metrics(k):
			match m:
				"survived":
					parts.append("havada · %s m" % UI.num(pos.y, 1))
				"hover_inside":
					parts.append("hedefte %s sn" % UI.num(hov, 1))
				"gates", "laps":
					parts.append("%d / %d kapı" % [gates, _finish_gates])
				"finish_time", "lap_time":
					parts.append("%s sn" % UI.num(t, 1))
				"battery_left":
					parts.append("pil %%%d" % int(round(float(st.get("battery", 1.0)) * 100.0)))
				"rounds":
					parts.append("%d tur eğitildi" % hangar.generation())
				"forests_passed":
					parts.append(_forests_so_far())
				"train_forests":
					parts.append(UcusCharts.forest_count_text(int(_setup.get("forests", 0))))
		ui.hakem.goal(k, "izleniyor", " · ".join(PackedStringArray(parts)))
	if not _forest and gates > int(_said.get("kapi", 0)):
		_said["kapi"] = gates
		ui.hakem.event(t, "%d. kapıdan geçti" % gates)
	var hs := int(hov / 2.0) * 2
	if _gates_total == 0 and hs >= 2 and hs > int(_said.get("hedef", 0)):
		_said["hedef"] = hs
		ui.hakem.event(t, "%d sn'dir hedefin içinde" % hs)


## Sınavda şimdiye kadar geçilen ve uçulan orman
func _forests_so_far() -> String:
	return "henüz orman geçilmedi" if _ends.is_empty() else "%d / %d orman" % [_ends.count("finished"), _ends.size()]


## Orman sınavında iki uçuş arasında ve sonuçlar açılırken: hedeflerin canlı durumu
func _forest_goals() -> void:
	if ui.hakem.closed:
		return
	for k in 3:
		var parts: Array = []
		for m in _goal_metrics(k):
			if m == "forests_passed":
				parts.append(_forests_so_far())
			elif m == "train_forests":
				parts.append(UcusCharts.forest_count_text(int(_setup.get("forests", 0))))
		ui.hakem.goal(k, "izleniyor", " · ".join(PackedStringArray(parts)))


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
	var rep = args.get("report", {}) if args.get("replay", false) else JSON.parse_string(hangar.exam_report_json())
	ui.hakem.event(_exam_t, text)
	if rep is Dictionary and rep.has("stars"):
		ui.hakem.finish(Egitim.flags_of(rep), Egitim.goal_details(def, rep.get("eval", {}), _setup, METRICS))


static func _word(x: float, neg: String, pos: String) -> String:
	return pos if x > 0.12 else (neg if x < -0.12 else "düz")


## Beynin şu anki kararını sözle anlatır
func _describe(act: PackedFloat32Array, thrust: float) -> String:
	if act.size() < 4:
		return ""
	var parts: Array = []
	if thrust < 0.24:
		parts.append("itkiyi kısmış: alçalıyor")
	elif thrust > 0.45:
		parts.append("tam gaza yakın: tırmanıyor ya da hızlanıyor")
	else:
		parts.append("itki asılı kalmaya yakın")
	if act[2] > 0.25:
		parts.append("burnu indiriyor (ileri)")
	elif act[2] < -0.25:
		parts.append("burnu kaldırıyor (fren)")
	if act[1] > 0.25:
		parts.append("sağa yatıyor")
	elif act[1] < -0.25:
		parts.append("sola yatıyor")
	if _nose:
		pass
	elif act[3] > 0.25:
		parts.append("sola dönüyor")
	elif act[3] < -0.25:
		parts.append("sağa dönüyor")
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
	var g: int = hangar.generation()
	var b: int = hangar.budget()
	var note := "bu tur: %s / 2,6 sn" % UI.num(step_in_round * DT, 1)
	if practice or hangar.training_finished():
		note = "bütçe bitti"
	elif _round_goal > 0:
		note = Kesif.round_goal_text(g, _round_goal, _round_goal_star)
	elif user_ff:
		note = "hızlı ileri"
	elif updating:
		note = "beyin güncelleniyor…"
	ui.progress("Tur %d / %d" % [mini(g + (0 if hangar.training_finished() else 1), b), b], g, b, note, _round_goal > 0 and g > _round_goal)
	if exam_btn != null:
		exam_btn.disabled = g < 1
		exam_btn.tooltip_text = "" if g >= 1 else "Önce en az bir tur eğit."
	if ff_btn != null:
		ff_btn.disabled = g >= b or user_ff or practice


func _reward_labels() -> void:
	var ti = JSON.parse_string(hangar.term_info_json())
	term_info = ti if ti is Array else []
	term_names.clear()
	var labels := {}
	# Düzenlenmiş kodun kaydırıcıları ve satırları (odul_editoru.gd); yoksa kartın dosyası
	var params = OdulEditoru.setup_params(hangar, _setup)
	if params is Array:
		for p in params:
			labels[String(p["name"])] = String(p["label"])
	var src: PackedStringArray = OdulEditoru.setup_source(hangar, _setup).split("\n")
	for t in term_info:
		var lab := String(t["label"]).strip_edges()
		var key := lab.split(" ")[0]
		var name := ""
		if labels.has(key):
			name = labels[key]
		else:
			var line := int(t.get("line", 0))
			var ctx := src[line - 2].to_lower() if line >= 2 and line - 2 < src.size() else ""
			if ctx.contains("crashed"):
				name = "Çarpma cezası"
			elif ctx.contains("finished"):
				name = "Parkuru bitirme"
			elif ctx.contains("gate_passed"):
				name = "Kapıdan geçiş"
			elif ctx.contains("inside"):
				name = "Hedefin içinde"
			else:
				name = lab
		var cut := name.find(" (")
		if cut > 0:
			name = name.substr(0, cut)
		term_names.append(name)


func _update_reward() -> void:
	if term_info.is_empty():
		_reward_labels()
	var vals: PackedFloat32Array = hangar.term_values(sel)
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
		var digits := 1 if absf(v) < 10.0 else 0
		row.add_child(UI.label(("+" if v > 0.0 else "") + UI.num(v, digits), 15, UI.GREEN if v > 0.0 else (UI.RED if v < 0.0 else UI.MUTED), true))
		reward_rows.add_child(row)
	ui.note("reward", "bu deneme %s" % ("+" if total > 0.0 else "") + UI.num(total, 1), "Beyin, toplam ödülü artıran hareketleri güçlendirir.")


## Biten turlar: grafik, anlatıcı, hayalet ve bildirim
func _after_rounds(count: int) -> void:
	var hist = JSON.parse_string(hangar.history_json())
	if not hist is Array:
		return
	if chart != null:
		chart.rounds = hist
		if _forest:
			chart.best = _best_round(hist)
		else:
			ui.set_legend(UcusCharts.legend(hist, _gates_total == 0) + [[UI.TEXT2, "ortalama ödül", "cizgi"]])
		chart.queue_redraw()
		if not hist.is_empty():
			ui.chart_stat.text = "%d. tur: %s" % [int(hist[hist.size() - 1]["round"]), _short(hist[hist.size() - 1])]
	for j in range(maxi(0, hist.size() - count), hist.size()):
		var r: Dictionary = hist[j]
		var text := _narrate(r)
		var sc := float(r.get("best_score", 0.0))
		if sc > _best_score + 0.01 and j > 0 and not _forest:
			text += " [color=#facc15]Yeni en iyi![/color]"
		_best_score = maxf(_best_score, sc)
		lines.append("[b]%d. tur:[/b] %s" % [int(r["round"]), text])
		if j == hist.size() - 1 and count > 0 and not user_ff:
			ui.round_done("%d. tur: %s" % [int(r["round"]), _short(r)])
	_hack_check(hist)
	ui.say(lines)
	if (count > 0 or hist.size() > 0) and not _forest:
		view.set_ghost(hangar.ghost())
	_refresh_top()


## En iyi beynin seçildiği tur: en iyi puanın (ormanda son turların ortalaması) son kez arttığı tur.
## Hiçbir yeni orman geçilmediyse 0.
static func _best_round(hist: Array) -> int:
	var best := 0
	var top := -INF
	var any := false
	for r in hist:
		any = any or int(r.get("eval", {}).get("forests_passed", 0)) > 0
		var sc := float(r.get("best_score", 0.0))
		if sc > top:
			top = sc
			best = int(r.get("round", 0))
	return best if any else 0


## Ödül hackleme uyarısı (bir kez): son ~10 turun ortalama ödülü eğitimin başındakinden belirgin
## biçimde yüksek ama deneme uçuşu hedefe yaklaşmadı (geçilen kapı ve bitirilen tur; havada durmada
## hedefin içinde geçen süre; ormanda eğitim ormanlarında biten parkur: yeni ormanda başarısız olmak
## ödülü hacklemek değil, ezberdir)
func _hack_check(hist: Array) -> void:
	if _hack_said or mode != "train" or hist.size() < 10:
		return
	var rw: Array = []
	var gl: Array = []
	for r in hist:
		var e: Dictionary = r.get("eval", {})
		rw.append(float(r.get("mean_return", 0.0)))
		if _forest:
			gl.append(float(e.get("seen_passed", 0)))
		elif _gates_total == 0:
			gl.append(float(e.get("hover_inside_s", 0.0)))
		else:
			gl.append(float(e.get("gates", 0)) + (1.0 if String(e.get("end", "")) == "finished" else 0.0))
	var full := Kesif.goal_value(def, "hover_inside", 8.0) if _gates_total == 0 else float(_finish_gates) + 1.0
	if _forest:
		full = float(_practice_forests())
	if Kesif.reward_hacking(rw, gl, full, int(hangar.budget())):
		_hack_said = true
		lines.append(Kesif.hack_line())
		if hack_note != null:
			hack_note.visible = true


func _short(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	if _forest:
		return "eğitim ormanları %d / %d, yeni ormanlar %d / %d" % [int(e.get("seen_passed", 0)), int(e.get("seen", 0)), int(e.get("forests_passed", 0)), int(e.get("forests", 0))]
	if _gates_total == 0:
		return "hedefte %s sn, %s" % [UI.num(float(e.get("hover_inside_s", 0.0))), UcusCharts.END_SHORT.get(end, end)]
	if end == "finished":
		return "bitirdi, %s sn" % UI.num(float(e.get("time_s", 0.0)))
	return "%d kapı, %s" % [int(e.get("gates", 0)), UcusCharts.END_SHORT.get(end, end)]


## Bir turun deneme uçuşu için anlatıcı cümlesi
func _narrate(r: Dictionary) -> String:
	var e: Dictionary = r.get("eval", {})
	var end := String(e.get("end", ""))
	var t := float(e.get("time_s", 0.0))
	var out := ""
	if _forest:
		var seen := int(e.get("seen_passed", 0))
		var fresh := int(e.get("forests_passed", 0))
		if seen + fresh == 0:
			out = "Deneme uçuşlarının hiçbiri parkuru bitiremedi."
		else:
			out = "Parkuru eğitim ormanlarında %d uçuştan %d tanesinde, görmediği ormanlarda %d uçuştan %d tanesinde bitirdi." % [
				int(e.get("seen", 0)), seen, int(e.get("forests", 0)), fresh]
	elif _gates_total == 0:
		if UcusCharts.crashed(end):
			out = "Deneme uçuşu %s sn sonra %s." % [UI.num(t), UcusCharts.end_text(end)]
		else:
			out = "Deneme uçuşu %s sn havada kaldı." % UI.num(t)
		var inside := float(e.get("hover_inside_s", 0.0))
		if inside > 0.05:
			out += " Hedefin içinde %s sn" % UI.num(inside)
			var err = e.get("hover_err", null)
			if err != null:
				out += ", ortalama sapma %s m." % UI.num(float(err), 2)
			else:
				out += "."
		else:
			out += " Hedefe hiç girmedi."
	else:
		var gates := int(e.get("gates", 0))
		if end == "finished":
			out = "Deneme uçuşu parkuru %s sn'de bitirdi!" % UI.num(t)
		elif gates == 0:
			out = "Deneme uçuşu hiçbir kapıdan geçemedi; %s sn sonra %s." % [UI.num(t), UcusCharts.end_text(end)]
		else:
			out = "Deneme uçuşu %d kapıdan geçti, sonra %s (%s sn)." % [gates, UcusCharts.end_text(end), UI.num(t)]
		if bool(course.get("battery", false)):
			out += " Pilin %%%d'i kaldı." % int(round(float(e.get("battery_left", 0.0)) * 100))
	out += " Ortalama ödül %s." % UI.num(float(r.get("mean_return", 0.0)))
	return out


# ------------------------------------------------------------------ geliştirme kısayolu

func _exam_shot(path: String) -> void:
	await get_tree().create_timer(float(app.opts.get("tur-bekle", "6"))).timeout
	if is_inside_tree():
		await _save_shot(path, not _forest and not app.opts.has("sonuc-goruntusu"))


func _save_shot(path: String, quit: bool) -> void:
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("ekran görüntüsü: ", path)
	if quit:
		get_tree().quit()
