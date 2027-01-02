extends RefCounted
## Önce keşif: oyun cevabı söylemeden önce oyuncu denesin, gözlesin, teşhis etsin. Beş akademinin
## ekranlarının ortak parçaları (denetim: docs/ogrenme-denetimi.md, öneri 1–3):
## - Kavram seviye geçilince açılır: haritanın seviye kartında o zamana dek "Kavram: seviyeyi geçince
##   açılır"; geçen sınavın sonucunda "Kavram açıldı".
## - Önce tahmin, açıklama sonra: brifingdeki tahmin kaydedilir; doğru cevap ve açıklaması seviyenin
##   ilk sınavından sonra sonuç ekranındaki "Tahminin" kartında.
## - İlk eğitim olduğu gibi: seviye hiç sınanmadıysa garajın bütün denetimleri kapalı, hazır kurulum
##   eğitilir; garaj ilk sınavdan sonra açılır.
## - Kademeli ipucu: üç yıldıza ulaşmayan her sınav bir kademe açar: 1 gözlem, 2 soru, 3 çözüm.
##   "İpucunun devamını göster" sonraki kademeyi hemen açar.
## - Ödül hackleme uyarısı: eğitimde ödül belirgin biçimde artarken hedefin ölçüsü artmıyorsa.
## - Ustalık yıldızları (Uçuş, Uçak, Robot, Uzay): seviyenin `goals.histogram`ı varsa sonuçta öteki
##   eğitimlerin sonuçlarının histogramı, eşik ve oyuncunun yeri; bir yıldız "en çok N turda" ise eğitim
##   ekranının tur yazısında N; "Ne oldu?"nun sonunda sıradaki yıldızın koşulu.

const UI := preload("res://academy/ui.gd")

const NEUTRAL_CONCEPT := "Kavram: seviyeyi geçince açılır"
const SAVED_PREDICTION := "Tahminin kaydedildi; ilk eğitiminden sonra konuşacağız."
const FIRST_TITLE := "İlk eğitim hazır kurulumla: önce ne olduğunu gör."
const FIRST_TEXT := "Garaj ilk sınavdan sonra açılır. Bu kurulumu eğit ve sınava sok; eğitimde ve sınavda ne olduğuna bak, tahminin doğru muydu?"
const LOCK_TIP := "Garaj ilk sınavdan sonra açılır."
const HACK_TEXT := "Ödül artıyor ama hedefe yaklaşmıyor: ödül hackleniyor olabilir. Ödül terimlerine bak."
const LOOK_TEXT := "Eğitim ekranındaki ödül terimlerine ve deneme grafiğine bak."
const MORE_HINT := "İpucunun devamını göster"
const TIER_NAMES := ["Gözlem", "Soru", "Çözüm"]
## Sınavın kaza ya da başarısızlık sayılan bitişleri (çekirdekteki `failed()` ve `crashed()`)
const FAIL_ENDS := ["fallen", "nose", "wing_tip", "hard_landing", "lost", "off_runway", "ground", "obstacle", "frame", "battery"]


# ------------------------------------------------------------------ kavram

## Haritanın seviye kartında: seviye geçildiyse kavram, geçilmediyse nötr bir not
static func concept_chip(app, id: String) -> Control:
	var d: Dictionary = app.level_def(id)
	if app.stars_of(id) >= 1:
		return UI.chip(String(d.get("concept", "")), UI.SKY_L, Color("10304F"))
	var c := UI.chip(NEUTRAL_CONCEPT, UI.DIM, UI.PANEL2)
	c.tooltip_text = "Seviyenin öğrettiği kavram, seviyeyi geçince (en az bir yıldız) burada görünür."
	return c


## Sonuç ekranının kavram kartı: bu sınav geçtiyse "Kavram açıldı"; seviye daha önce geçildiyse "Bu
## seviyenin kavramı"; hiç geçilmediyse yok (null). Altında tahmin sorusunun açıklaması (dersin
## kendisi); "Tahminin" kartı da görünüyorsa (seviyenin ilk sınavı) açıklama orada, burada yalnızca başlık.
static func concept_card(app, id: String, def: Dictionary, stars: int) -> Control:
	if stars < 1 and app.stars_of(id) < 1:
		return null
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0.19, 0.13, 0.12, 0.75), UI.ORANGE, 14, 1, 16))
	var v := UI.vbox(4)
	p.add_child(v)
	v.add_child(UI.caps_label("Kavram açıldı" if stars >= 1 else "Bu seviyenin kavramı", UI.ORANGE_L))
	var title := UI.title(String(def.get("concept", "")), 22)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 60
	v.add_child(title)
	var pred = def.get("prediction", null)
	if pred is Dictionary and String(pred.get("explain", "")) != "" and not shows_prediction(app, id, def):
		v.add_child(UI.para(String(pred["explain"]), 16, UI.TEXT))
	return p


# ------------------------------------------------------------------ tahmin

## Brifingin tahmin kartı. Oyuncunun seçimi seviye başına kaydedilir; açıklama ve doğru cevap ilk
## sınava dek gizli (seçim o zamana dek değiştirilebilir). İlk sınavdan sonra (ya da seviye geçildiyse)
## kart cevabı ve açıklamayı da gösterir.
static func prediction_card(app, id: String, pred: Dictionary, title: String) -> Control:
	# Atölye: brifingin asıl etkileşimi; camgöbeği çerçeve, büyük soru ve seçenekler
	var qc: Array = UI.card(title, "", 12)
	qc[0].add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 14, 2, 20))
	(qc[1].get_child(0) as Label).add_theme_color_override("font_color", UI.LINE)
	var q := UI.para(String(pred["question"]), 22, Color.WHITE)
	q.add_theme_font_override("font", UI.bold())
	qc[1].add_child(q)
	var note := UI.para("", 14, UI.MUTED)
	var buttons: Array = []
	var opts: Array = pred["options"]
	for k in opts.size():
		var b := UI.button(String(opts[k]), "Toggle")
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 56
		b.add_theme_font_size_override("font_size", UI.sz(18))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buttons.append(b)
		qc[1].add_child(b)
	qc[1].add_child(note)
	for k in buttons.size():
		(buttons[k] as Button).pressed.connect(_on_predict.bind(app, id, k, buttons, pred, note))
	_show_prediction(app, id, buttons, pred, note)
	return qc[0]


static func _on_predict(app, id: String, k: int, buttons: Array, pred: Dictionary, note: Label) -> void:
	app.record_prediction(id, k)
	_show_prediction(app, id, buttons, pred, note)


static func _show_prediction(app, id: String, buttons: Array, pred: Dictionary, note: Label) -> void:
	var k: int = app.prediction_of(id)
	if not app.prediction_revealed(id):
		for j in buttons.size():
			(buttons[j] as Button).set_pressed_no_signal(j == k)
		note.text = SAVED_PREDICTION if k >= 0 else ""
		return
	# İlk sınavdan sonra: cevap ve açıklama (sonuç ekranındaki "Tahminin" kartında da)
	var right := int(pred["answer"])
	var opts: Array = pred["options"]
	for j in buttons.size():
		var bj: Button = buttons[j]
		bj.set_pressed_no_signal(false)
		bj.disabled = true
		if j == right:
			bj.add_theme_color_override("font_disabled_color", UI.GREEN)
		elif j == k:
			bj.add_theme_color_override("font_disabled_color", UI.RED)
	var head := ""
	if k < 0:
		head = "Doğru cevap: %s. " % String(opts[right])
	elif k == right:
		head = "Tahminin doğruydu! "
	else:
		head = "Tahminin: %s. Aslında: %s. " % [String(opts[k]), String(opts[right])]
	note.text = head + String(pred["explain"])


## Sonuç ekranında "Tahminin" kartı görünür mü: seviyenin ilk sınavından sonra, seviyede tahmin sorusu varsa
static func shows_prediction(app, id: String, def: Dictionary) -> bool:
	return def.get("prediction", null) is Dictionary and app.exams_of(id) == 1


## Sonuç ekranında, seviyenin ilk sınavından sonra (sonuç ne olursa olsun): oyuncunun tahmini, doğru
## muydu, açıklaması. Tahmin etmediyse doğru cevap ve açıklaması. Yoksa null.
static func prediction_result_card(app, id: String, def: Dictionary) -> Control:
	if not shows_prediction(app, id, def):
		return null
	var pred: Dictionary = def["prediction"]
	var right := int(pred["answer"])
	var opts: Array = pred["options"]
	var k: int = app.prediction_of(id)
	var c: Array = UI.card("Tahminin", "", 6)
	c[1].add_child(UI.para(String(pred["question"]), 14, UI.MUTED))
	if k < 0 or k >= opts.size():
		c[1].add_child(_answer("Doğrusu:", String(opts[right]), UI.GREEN))
	elif k == right:
		c[1].add_child(_answer("✓ Doğru tahmin:", String(opts[k]), UI.GREEN))
	else:
		c[1].add_child(_answer("✗ Sen:", String(opts[k]), Color("FCA5A5")))
		c[1].add_child(_answer("Doğrusu:", String(opts[right]), UI.GREEN))
	c[1].add_child(UI.para(String(pred["explain"]), 16, UI.TEXT))
	return c[0]


## "Doğrusu: …": renkli kısa başlık ve seçenek
static func _answer(head: String, text: String, color: Color) -> RichTextLabel:
	var r := UI.rich("[b][color=#%s]%s[/color][/b] %s" % [color.to_html(false), head, text.replace("[", "[lb]")], 16)
	r.add_theme_color_override("default_color", Color.WHITE)
	return r


# ------------------------------------------------------------------ ilk eğitim

## Garajın başındaki not: ilk eğitim hazır kurulumla
static func first_training_banner() -> Control:
	var c: Array = UI.card("", "Callout", 4)
	c[1].add_child(UI.label(FIRST_TITLE, 16, UI.ORANGE_L, true))
	c[1].add_child(UI.para(FIRST_TEXT, 14, Color("DCEBFA")))
	return c[0]


## İlk eğitim: garajın bütün denetimleri kapalı (`keep`teki düğmeler hariç: geri, eğitime başla, kodu
## göster gibi kurulumu değiştirmeyenler). Seçili seçenekler kapalıyken de seçili görünür. Not
## `root`un ikinci satırına (üst çubuğun altına) girer.
static func lock_garage(root: Control, keep: Array) -> void:
	var banner := first_training_banner()
	root.add_child(banner)
	root.move_child(banner, mini(1, root.get_child_count() - 1))
	_lock(root, keep)


static func _lock(n: Node, keep: Array) -> void:
	for c in n.get_children():
		if c is BaseButton and not keep.has(c):
			var b: BaseButton = c
			if b.toggle_mode and b.button_pressed and b is Button:
				# Kapalı düğme Godot'da hep aynı görünür: seçili olan seçili kalsın
				(b as Button).add_theme_stylebox_override("disabled", UI.box(Color("10304F"), Color(UI.SKY, 0.55), 8, 2, 8))
				(b as Button).add_theme_color_override("font_disabled_color", Color(UI.SKY_L, 0.8))
			b.disabled = true
			b.tooltip_text = LOCK_TIP
		elif c is Slider and not keep.has(c):
			(c as Slider).editable = false
			(c as Control).tooltip_text = LOCK_TIP
		elif c is LineEdit or c is TextEdit:
			c.set("editable", false)
		_lock(c, keep)


# ------------------------------------------------------------------ kademeli ipucu

## Sınav raporundaki ipuçları ve kademeleri: [{text, observe, question}]. Sürüş Akademisi'nin raporu
## `report.hints` (ve aynı sırada `hints_observe`, `hints_question`), öteki akademilerinki `hint`,
## `hint_observe`, `hint_question`. Rapor kademeleri vermiyorsa seviyenin aynı metinli ipucundaki
## `observe` ve `question` kullanılır.
static func hint_entries(res: Dictionary, def: Dictionary) -> Array:
	var out: Array = []
	var rep = res.get("report", null)
	if rep is Dictionary and rep.has("hints"):
		var hs: Array = rep.get("hints", []) if rep.get("hints", []) is Array else []
		var ho: Array = rep.get("hints_observe", []) if rep.get("hints_observe", []) is Array else []
		var hq: Array = rep.get("hints_question", []) if rep.get("hints_question", []) is Array else []
		for i in hs.size():
			out.append(_entry(String(hs[i]), _at(ho, i), _at(hq, i), def))
		return out
	var h = res.get("hint", null)
	if h != null and String(h) != "":
		out.append(_entry(String(h), _text(res.get("hint_observe", null)), _text(res.get("hint_question", null)), def))
	return out


static func _entry(text: String, observe: String, question: String, def: Dictionary) -> Dictionary:
	if observe == "" or question == "":
		for lh in def.get("hints", []):
			if lh is Dictionary and String(lh.get("text", "")) == text:
				if observe == "":
					observe = _text(lh.get("observe", null))
				if question == "":
					question = _text(lh.get("question", null))
				break
	return {"text": text, "observe": observe, "question": question}


static func _at(a: Array, i: int) -> String:
	return _text(a[i]) if i < a.size() else ""


static func _text(x) -> String:
	return "" if x == null else String(x).strip_edges()


## Kademeli ipucu kartı: sağ üstte kademeler (açılanlar dolu), içinde açılan kademelerin metni, altta
## `garage` düğmesi ve "İpucunun devamını göster". Üç yıldızlı sınavda ya da ipucu yoksa null.
## `what`: "Ne oldu?" özeti; gözlem kademesinin metni yoksa genel gözlem ondan kurulur.
static func hint_card(app, id: String, entries: Array, what: String, stars: int, garage: Button) -> PanelContainer:
	if entries.is_empty() or stars >= 3:
		return null
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL2, UI.LINE, 14, 1, 16))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(12)
	p.add_child(v)
	var h := UI.hbox(6)
	v.add_child(h)
	h.add_child(UI.caps_label("İpucu" if stars < 2 else "İpucu · ustalık için", UI.LINE))
	h.add_child(UI.spacer())
	var steps := UI.hbox(6)
	h.add_child(steps)
	# Uzun ipucu kartı büyütmez, kendi içinde kayar
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size.y = 150
	v.add_child(sc)
	var rows := UI.vbox(4)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(rows)
	var buttons := UI.hbox(10)
	v.add_child(buttons)
	buttons.add_child(garage)
	var more := UI.button(MORE_HINT)
	buttons.add_child(more)
	var st := {"tier": _shown_tier(app.hint_tier(id), entries)}
	_show_hints(steps, rows, more, entries, what, st["tier"])
	more.pressed.connect(func() -> void:
		st["tier"] = _shown_tier(int(st["tier"]) + 1, entries)
		app.reveal_hint(id, st["tier"])
		_show_hints(steps, rows, more, entries, what, st["tier"])
		# Yeni açılan kademe görünür kalsın
		await sc.get_tree().process_frame
		await sc.get_tree().process_frame
		if is_instance_valid(sc):
			sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value))
	return p


## Gösterilecek kademe: soru kademesinin metni yoksa çözüme geçilir
static func _shown_tier(tier: int, entries: Array) -> int:
	if tier == 2 and _lines(entries, "question").is_empty():
		return 3
	return clampi(tier, 1, 3)


static func _lines(entries: Array, key: String) -> Array:
	var out: Array = []
	for e in entries:
		var t := String(e.get(key, ""))
		if t != "" and not out.has(t):
			out.append(t)
	return out


static func _show_hints(steps: HBoxContainer, rows: VBoxContainer, more: Button, entries: Array, what: String, tier: int) -> void:
	for box in [steps, rows]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var no := 0
	for k in 3:
		if k != 1 or not _lines(entries, "question").is_empty():
			no += 1
			steps.add_child(_tier_chip(no, TIER_NAMES[k], k < tier))
	var obs := _lines(entries, "observe")
	if obs.is_empty():
		obs = [_first_sentence(what) + " " + LOOK_TEXT]
	rows.add_child(UI.caps_label(TIER_NAMES[0], UI.MUTED, 14))
	for t in obs:
		rows.add_child(code_para(String(t), 16, UI.TEXT))
	if tier >= 2 and not _lines(entries, "question").is_empty():
		rows.add_child(_gap(6))
		rows.add_child(UI.caps_label(TIER_NAMES[1], UI.MUTED, 14))
		for t in _lines(entries, "question"):
			var q := code_para(String(t), 16, Color.WHITE)
			if q is Label:
				q.add_theme_font_override("font", UI.semi())
			rows.add_child(q)
	if tier >= 3:
		rows.add_child(_gap(6))
		rows.add_child(UI.caps_label(TIER_NAMES[2], UI.ORANGE_L, 14))
		for t in _lines(entries, "text"):
			# Çözüm satırları "→" ile başlar (oyuncu botu ipucunu buradan okur)
			rows.add_child(code_para("→  " + String(t), 16, Color.WHITE))
	var next: String = TIER_NAMES[_shown_tier(tier + 1, entries) - 1] if tier < 3 else ""
	if tier < 3:
		rows.add_child(_gap(6))
		rows.add_child(UI.caps_label("%s · kapalı" % next, UI.DIM, 14))
		rows.add_child(UI.para("Üç yıldıza ulaşmayan her sınav bir kademe açar. Önce kendin dene; istersen hemen de açabilirsin.", 14, UI.DIM))
	more.visible = tier < 3
	if tier < 3:
		more.tooltip_text = "Sonraki kademe: " + next


static func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


## İpucunun kademesi: "1 GÖZLEM"; açılan dolu, açılmayan yalnızca çerçeve
static func _tier_chip(n: int, name: String, open: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UI.box(UI.RAISED if open else Color(0, 0, 0, 0), UI.RAISED if open else UI.BORDER2, 8, 1, 0)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.add_child(UI.caps_label("%d %s" % [n, name], Color.WHITE if open else UI.DIM, 14))
	return p


## Paragraf. Metinde ters tırnaklı kod varsa (kod düzeltme ipucu: "`if s.landed:` altında `r += 50.0`")
## kod eş aralıklı yazıyla; ters tırnaklar kalır (oyuncu botu metni okur). Tırnaklar eşleşmiyorsa düz metin.
static func code_para(text: String, size: int = 15, color: Color = UI.TEXT2) -> Control:
	if text.count("`") < 2 or text.count("`") % 2 == 1:
		return UI.para(text, size, color)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = 60
	r.add_theme_font_override("normal_font", UI.font())
	r.add_theme_font_override("mono_font", UI.mono())
	r.add_theme_font_size_override("normal_font_size", UI.sz(size))
	r.add_theme_font_size_override("mono_font_size", UI.sz(size) - 1)
	r.add_theme_color_override("default_color", color)
	var parts := text.split("`")
	var out := ""
	for i in parts.size():
		var p := parts[i].replace("[", "[lb]")
		out += ("[code][color=#%s]`%s`[/color][/code]" % [UI.ORANGE_L.to_html(false), p]) if i % 2 == 1 else p
	r.text = out
	return r


## Metnin ilk cümlesi ("." ve boşlukla biter; sayılardaki virgül ve nokta bölmez)
static func _first_sentence(s: String) -> String:
	var i := s.find(". ")
	return s if i < 0 else s.substr(0, i + 1)


# ------------------------------------------------------------------ ödül hackleme

## Ödül hackleme: ödül belirgin biçimde arttı ama hedefin ölçüsü artmadı. Son ~10 turun (neslin)
## ortalaması eğitimin başındakiyle karşılaştırılır: ödül arttı, hedefin ölçüsü yerinde saydı ya da düştü,
## hedefe hiç yaklaşılmadı (hiçbir 10 turluk dilimde "tamam"ın yarısına varmadı) ya da ölçü düştü.
## Doğru kurulumda da hedef eğitimin başında sıfırdır (önce ara beceriler öğrenilir); yanlış alarm
## vermesin diye uyarı ancak bütçenin `frac`ı (çoğunda yarısı) kullanıldıktan sonra verilir. Eşikler
## beş akademinin başlangıç ve çözüm kurulumlarıyla yapılan eğitimlerden (bütçe boyunca turların özeti)
## ayarlandı. `rewards`, `goals`: tur başına değerler; `goal_full`: hedefin "tamam" sayıldığı ölçü.
static func reward_hacking(rewards: Array, goals: Array, goal_full: float, budget: int, frac: float = 0.5) -> bool:
	var n := mini(rewards.size(), goals.size())
	if n < maxi(10, ceili(frac * budget)):
		return false
	var e := maxi(2, roundi(0.1 * n))
	var w := mini(10, n / 2)
	var r_early := _mean(rewards, 0, e)
	var r_now := _mean(rewards, n - w, n)
	var g_early := _mean(goals, 0, e)
	var g_now := _mean(goals, n - w, n)
	var lo := INF
	var hi := -INF
	for i in n:
		lo = minf(lo, float(rewards[i]))
		hi = maxf(hi, float(rewards[i]))
	var scale := maxf(maxf(absf(r_early), absf(r_now)), maxf(hi - lo, 1e-3))
	var tol := maxf(0.05 * absf(goal_full), 1e-3)
	if r_now < _mean(rewards, 0, n) or g_now > g_early + tol or g_now >= 0.5 * goal_full:
		return false
	# Hedefin ölçüsü düştüyse ödüldeki küçük bir artış da yeter (en güçlü belirti)
	if g_now < g_early - tol:
		return r_now - r_early >= 0.1 * scale
	# Yerinde saydıysa: hedefe hiç yaklaşılmamış olmalı (en iyi 10 turluk dilim "tamam"ın yarısından az) ve
	# ödül açıkça artmış olmalı
	var m := mini(10, n)
	var best := -INF
	for i in range(0, n - m + 1):
		best = maxf(best, _mean(goals, i, i + m))
	return best < 0.5 * goal_full and r_now - r_early >= 0.3 * scale


static func _mean(a: Array, from: int, to: int) -> float:
	var s := 0.0
	var k := 0
	for i in range(maxi(from, 0), mini(to, a.size())):
		s += float(a[i])
		k += 1
	return s / k if k > 0 else 0.0


## Anlatıcının uyarı satırı
static func hack_line() -> String:
	return "[color=#facc15]Uyarı:[/color] " + HACK_TEXT


## Eğitim ekranının ödül kartında kalıcı uyarı (Hızlı ileride anlatıcının satırı hemen yukarı kayar):
## başta gizli, uyarı verilince görünür
static func hack_note() -> Label:
	var l := UI.para("Uyarı: " + HACK_TEXT, 13, UI.STAR)
	l.visible = false
	return l


## Seviyenin yıldız koşullarında bir ölçünün en büyük eşiği (ör. "distance" için üçüncü yıldızın yolu);
## yoksa `fallback`
static func goal_value(def: Dictionary, metric: String, fallback: float) -> float:
	var best := -INF
	var stars = def.get("goals", {}).get("stars", [])
	if stars is Array:
		for conds in stars:
			if not conds is Array:
				continue
			for cnd in conds:
				if cnd is Dictionary and String(cnd.get("metric", "")) == metric:
					best = maxf(best, float(cnd.get("value", 0.0)))
	return best if best > -INF else fallback


# ------------------------------------------------------------------ sonuç ekranı düzeni

## Sonuç ekranının kaydırılabilir sütunu (küçük pencerede kartlar alt çubuğu taşırmasın): içindeki
## kutu, sütunun yüksekliğini doldurur; içerik sığmazsa kayar
static func column(body: Control, ratio: float = 1.0, sep: int = 14) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = ratio
	body.add_child(sc)
	var v := UI.vbox(sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


# ------------------------------------------------------------------ ustalık yıldızları

## Seviyenin yıldız koşullarında "rounds" (sınava girilene dek eğitilen tur, en çok N): [N, yıldızın
## sırası 1–3]; yoksa [0, 0]. Birden çok yıldızda varsa sonuncusu.
static func round_goal(def: Dictionary) -> Array:
	var goal := 0
	var star := 0
	var stars = def.get("goals", {}).get("stars", [])
	if not stars is Array:
		return [0, 0]
	for k in stars.size():
		if not stars[k] is Array:
			continue
		for cnd in stars[k]:
			if cnd is Dictionary and String(cnd.get("metric", "")) == "rounds" and String(cnd.get("op", "<=")) in ["<=", "<"]:
				goal = int(cnd.get("value", 0)) - (1 if String(cnd.get("op", "<=")) == "<" else 0)
				star = k + 1
	return [goal, star]


## Tur hedefinin kısa yazısı (eğitim ekranının tur sayacının altında): "★★★ için en çok 45 tur"
static func round_goal_text(g: int, goal: int, star: int) -> String:
	return "%s için en çok %d tur%s" % ["★".repeat(star), goal, " · aşıldı" if g > goal else ""]


## Bir yıldız koşulunun ölçüsü sınavın raporundan (`ev`) ve kurulumdan (çekirdekteki `metric()`lerin
## kabuktaki karşılığı; histogramda oyuncunun yeri için). Sınavda olmayan ölçü (ör. bitirmeyen uçuşun
## bitirme süresi, yere değmeyen roketin değme hızı) null.
static func metric_value(metric: String, ev: Dictionary, setup: Dictionary = {}):
	var end := String(ev.get("end", ""))
	match metric:
		"survived":
			return null if end == "" else (0.0 if FAIL_ENDS.has(end) else 1.0)
		"finished":
			return 1.0 if end == "finished" else 0.0
		"landed":
			return _number(ev.get("landed", end == "landed"))
		"on_pad":
			return 1.0 if bool(ev.get("landed", end == "landed")) and bool(ev.get("on_pad", false)) else 0.0
		"liftoff_on_runway":
			var la = _number(ev.get("liftoff_along", null))
			return 1.0 if la != null and la <= float(ev.get("runway_m", 0.0)) else 0.0
		"torque":
			return {"zayif": 8.0, "orta": 15.0}.get(String(setup.get("motors", "")), 25.0)
		"sensors":
			return float(int(bool(setup.get("imu", true))) + int(bool(setup.get("joint_speed", true))))
		"rounds":
			return _number(ev.get("rounds_used", null))
		"neurons":
			var br = setup.get("brain", null)
			return float(int(br.get("layers", 0)) * int(br.get("neurons", 0))) if br is Dictionary else null
		"drones", "planes", "robots", "rockets", "rays", "curriculum":
			return _number(setup.get(metric, null))
		"start_places":
			return float((setup.get("starts", [1, 0, 0]) as Array).filter(func(x) -> bool: return float(x) > 0.0).size())
		"finish_time":
			return _number(ev.get("time_s", null)) if String(ev.get("end", "")) == "finished" else null
		"forest_time":
			return _number(ev.get("time_s", null)) if float(ev.get("forests_passed", 0)) > 0.0 else null
		"train_forests":
			# 0 = her uçuşta yeni orman: sayısı yok
			var nf := int(setup.get("forests", 0))
			return float(nf) if nf > 0 else null
		"landing_time":
			return _number(ev.get("time_s", null)) if String(ev.get("end", "")) == "landed" else null
		"touchdown_error":
			var ta = _number(ev.get("touchdown_along", null))
			var am = _number(ev.get("aim_m", null))
			return absf(ta - am) if ta != null and am != null else null
		"centerline":
			return _number(ev.get("touchdown_offset", null))
		"liftoff_time":
			return _number(ev.get("liftoff_s", null))
		"max_altitude":
			return _number(ev.get("max_alt", null))
		"drift":
			var dr = _number(ev.get("drift", null))
			return absf(dr) if dr != null else null
		"energy_per_m":
			return _number(ev.get("energy_per_m", null)) if float(ev.get("distance", 0.0)) > 0.5 else null
		"touchdown_speed":
			var ts = _number(ev.get("touchdown_speed", null))
			return ts if ts != null and ts >= 0.0 else null
	# Çoğu ölçü raporda aynı adla; bazıları birimiyle ("hover_inside" → hover_inside_s, "time" → time_s)
	return _number(ev.get(metric, ev.get(metric + "_used", ev.get(metric + "_s", null))))


static func _number(x):
	if x is float or x is int:
		return float(x)
	if x is bool:
		return 1.0 if x else 0.0
	return null


## "Ne oldu?" özetinin sonundaki satır: sıradaki (ilk tutmayan) yıldızın koşulu. Ustalık yıldızının
## hedefi "Ustalık: …" diye başlar: "Ustalık yıldızı için: …". Hepsi tuttuysa "".
static func next_star_line(texts: Array, flags: Array) -> String:
	for k in mini(3, texts.size()):
		if k < flags.size() and not bool(flags[k]):
			var t := String(texts[k]).strip_edges().trim_suffix(".")
			if t.begins_with("Ustalık:"):
				return " Ustalık yıldızı için: %s." % _lower_first(t.substr(8).strip_edges())
			return " Sıradaki yıldızın koşulu: %s." % _lower_first(t)
	return ""


## Türkçe küçük harfle başlat (yalnızca ilk harf: "İniş" → "iniş", "Işık" → "ışık"; "IMU" gibi
## kısaltmalar bozulmasın diye ilk harf büyük olan iki harfli başlangıçlar olduğu gibi kalır)
static func _lower_first(s: String) -> String:
	if s.length() >= 2 and s.substr(1, 1) == s.substr(1, 1).to_upper() and s.substr(1, 1) != s.substr(1, 1).to_lower():
		return s
	var f := s.substr(0, 1)
	if f == "İ":
		f = "i"
	elif f == "I":
		f = "ı"
	else:
		f = f.to_lower()
	return f + s.substr(1)


## Seviyenin `goals.histogram`ı ({metric, label, unit, better: "higher"|"lower", values; isteğe bağlı
## scale, abs}) ve sınavın ölçüsü: öteki eğitimlerin dağılımı, oyuncunun yeri ve ustalık yıldızının
## eşiği. Veri yoksa null. Oyuncunun değeri sınavın raporundan (`ev`; "rounds", sınava girilene dek
## eğitilen tur, raporda rounds_used) ya da kurulumdan (`setup`: "neurons" gibi) okunur (`metric_value`);
## `abs` doğruysa mutlak değeri alınır (ör. yana kayma eksi olabilir), sonra `scale` ile çarpılır (ör.
## 0–1 kesir olan battery_left için 100: `values` ve `unit` gösterilen birimde, "%").
static func histogram_card(def: Dictionary, ev: Dictionary, setup: Dictionary = {}) -> Control:
	var hd = def.get("goals", {}).get("histogram", null)
	if not hd is Dictionary:
		return null
	var vals: Array = []
	for v in hd.get("values", []):
		if v is float or v is int:
			vals.append(float(v))
	if vals.size() < 3:
		return null
	var metric := String(hd.get("metric", ""))
	var unit := String(hd.get("unit", ""))
	var label := String(hd.get("label", metric))
	var better := String(hd.get("better", "higher"))
	var sc = hd.get("scale", 1.0)
	var scale := float(sc) if sc is float or sc is int else 1.0
	var mine = metric_value(metric, ev, setup)
	if mine != null:
		mine = (absf(float(mine)) if bool(hd.get("abs", false)) else float(mine)) * scale
	var my := float(mine) if mine != null else NAN
	var limit := mastery_limit(def, metric) * scale
	var c: Array = UI.card("Ustalık · öteki eğitimler", "", 6)
	c[1].add_child(UI.para(label, 14, UI.MUTED))
	var hg := Histogram.new()
	hg.values = vals
	hg.mine = my
	hg.limit = limit
	hg.better = better
	hg.unit = unit
	hg.custom_minimum_size = Vector2(200, 128)
	hg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c[0].size_flags_vertical = Control.SIZE_EXPAND_FILL
	c[1].add_child(hg)
	c[1].add_child(UI.para(histogram_text(vals, my, better, unit, limit), 14, UI.TEXT))
	return c[0]


## Ustalık yıldızının (üçüncü) bu ölçüdeki eşiği; koşulda yoksa NAN
static func mastery_limit(def: Dictionary, metric: String) -> float:
	var stars = def.get("goals", {}).get("stars", [])
	if stars is Array and stars.size() > 2 and stars[2] is Array:
		for c in stars[2]:
			if c is Dictionary and String(c.get("metric", "")) == metric:
				return float(c.get("value", NAN))
	return NAN


## Değer eşiği tutturuyor mu
static func _meets(x: float, limit: float, better: String) -> bool:
	return x <= limit + 1e-6 if better == "lower" else x >= limit - 1e-6


## "Seninki 4,7 m: 15 eğitimin 6'sından iyi. 2'si ustalık sınırını geçti: mümkün." Öteki eğitimlerin
## çoğunun aralığı histogramda görünür.
static func histogram_text(vals: Array, mine: float, better: String, unit: String, limit: float = NAN) -> String:
	var n := vals.size()
	var u := (" " + unit) if unit != "" and unit != "%" else ""
	var pre := "%" if unit == "%" else ""
	var s := vals.duplicate()
	s.sort()
	var out := ""
	if is_nan(mine):
		out = "Senin sınavında bu ölçü yok."
	else:
		var worse := 0
		for v in vals:
			if (better == "lower" and float(v) > mine) or (better != "lower" and float(v) < mine):
				worse += 1
		var mtxt := "Seninki %s%s%s" % [pre, UI.num(mine, my_digits(s, mine)), u]
		if worse == 0:
			out = "%s: %d eğitimin hiçbirinden iyi değil." % [mtxt, n]
		elif worse == n:
			out = "%s: %d eğitimin hepsinden iyi!" % [mtxt, n]
		else:
			out = "%s: %d eğitimin %d'%s iyi." % [mtxt, n, worse, ek_sinden(worse)]
	if is_nan(limit):
		return out
	var ok := 0
	for v in vals:
		if _meets(float(v), limit, better):
			ok += 1
	if ok == 0:
		return out + " Hiçbiri ustalık sınırına ulaşmadı: zor bir yıldız."
	if ok == n:
		return out + " Hepsi ustalık sınırının içinde."
	return out + " %d'%s ustalık sınırına ulaştı: mümkün." % [ok, ek_si(ok)]


## Sayıdan sonra iyelik eki: 10'u, 40'ı, 62'si, 100'ü
static func ek_si(n: int) -> String:
	if n == 0:
		return "ı"
	if n % 10 != 0:
		return ["", "i", "si", "ü", "ü", "i", "sı", "si", "i", "u"][n % 10]
	if n % 100 != 0:
		return ["", "u", "si", "u", "ı", "si", "ı", "i", "i", "ı"][(n / 10) % 10]
	return "ü"


## İyelik ve ayrılma eki: 10'undan, 40'ından, 62'sinden, 100'ünden
static func ek_sinden(n: int) -> String:
	var p := ek_si(n)
	return p + ("ndan" if p.ends_with("ı") or p.ends_with("u") else "nden")


## Değerlerin gösterileceği ondalık basamak: hepsi tam sayıysa 0, değilse aralığa göre
static func _digits(vals: Array) -> int:
	var lo := INF
	var hi := -INF
	var whole := true
	for v in vals:
		lo = minf(lo, float(v))
		hi = maxf(hi, float(v))
		whole = whole and absf(float(v) - roundf(float(v))) < 1e-4
	return 0 if whole or hi - lo >= 20.0 else (1 if hi - lo >= 2.0 else 2)


## Oyuncunun değeri: tam sayı değilse en az bir basamak ("0,4 m" "0 m" yazılmasın)
static func my_digits(vals: Array, mine: float) -> int:
	return _digits(vals) if absf(mine - roundf(mine)) < 1e-4 else maxi(1, _digits(vals))


## Öteki eğitimlerin sonuçlarının histogramı: eşiği tutturan sütunlar yeşil, oyuncunun sütunu açık;
## eşik kesik yeşil çizgi, oyuncunun değeri turuncu çizgi. Eşik hep iki sütunun arasına düşer: bir
## sütundaki değerlerin ya hepsi tutar ya hiçbiri.
class Histogram extends Control:
	const Kesif := preload("res://academy/kesif.gd")

	var values: Array = []
	var mine := NAN
	var limit := NAN
	var better := "higher"
	var unit := ""

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _amount(x: float, digits: int) -> String:
		return "%" + UI.num(x, digits) if unit == "%" else UI.num(x, digits) + (" " + unit if unit != "" else "")

	func _draw() -> void:
		var r := Rect2(Vector2(2, 40), size - Vector2(4, 62))
		if values.is_empty() or r.size.x < 20 or r.size.y < 10:
			return
		var lo := INF
		var hi := -INF
		for v in values + ([] if is_nan(mine) else [mine]) + ([] if is_nan(limit) else [limit]):
			lo = minf(lo, float(v))
			hi = maxf(hi, float(v))
		if hi - lo < 1e-6:
			hi = lo + 1.0
		var pad := (hi - lo) * 0.06
		lo -= pad
		hi += pad
		var axis := [lo + pad, hi - pad]
		var bins := clampi(int(round(sqrt(float(values.size())) * 2.6)), 7, 14)
		var step := (hi - lo) / bins
		if not is_nan(limit):
			lo = limit - ceilf((limit - lo) / step) * step
			bins = int(ceilf((hi - lo) / step - 1e-6))
			hi = lo + bins * step
		var counts := PackedInt32Array()
		counts.resize(bins)
		counts.fill(0)
		for v in values:
			counts[_bin(float(v), lo, step, bins)] += 1
		var top := 1
		for k in counts:
			top = maxi(top, k)
		var at := func(x: float) -> float: return r.position.x + (x - lo) / (hi - lo) * r.size.x
		var bw := r.size.x / bins
		var my_bin := -1 if is_nan(mine) else _bin(mine, lo, step, bins)
		for b in bins:
			if counts[b] == 0:
				continue
			var hgt := r.size.y * counts[b] / float(top)
			var mid := lo + (b + 0.5) / bins * (hi - lo)
			var col := UI.BORDER2
			if b == my_bin:
				col = UI.LINE
			elif not is_nan(limit) and (mid <= limit if better == "lower" else mid >= limit):
				col = Color("2F8F5B")
			draw_rect(Rect2(r.position.x + b * bw + 2.0, r.end.y - hgt, bw - 4.0, hgt), col)
		draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), UI.BORDER2, 1.5)
		var f := UI.font()
		var digits := Kesif._digits(values)
		draw_string(f, Vector2(r.position.x, size.y - 4), _amount(axis[0], digits), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14), UI.MUTED)
		draw_string(f, Vector2(r.end.x - 140, size.y - 4), _amount(axis[1], digits), HORIZONTAL_ALIGNMENT_RIGHT, 140, UI.dz(14), UI.MUTED)
		draw_string(f, Vector2(r.position.x + r.size.x * 0.5 - 60, size.y - 4), "daha iyi →" if better != "lower" else "← daha iyi", HORIZONTAL_ALIGNMENT_CENTER, 120, UI.dz(14), UI.DIM)
		if not is_nan(limit):
			var x: float = at.call(limit)
			# Oyuncunun değeri yakındaysa çizgi onun yazısının altından başlar
			var near := not is_nan(mine) and absf(x - float(at.call(mine))) < 60.0
			draw_dashed_line(Vector2(x, 36.0 if near else 18.0), Vector2(x, r.end.y), UI.GREEN, 1.5, 4.0)
			_tag("ustalık %s %s" % ["≤" if better == "lower" else "≥", _amount(limit, _short(limit))], x, 14.0, UI.GREEN)
		if not is_nan(mine):
			var x: float = at.call(mine)
			draw_line(Vector2(x, 36), Vector2(x, r.end.y + 3), UI.ORANGE, 3.0)
			_tag("sen · %s" % _amount(mine, Kesif.my_digits(values, mine)), x, 32.0, UI.ORANGE_L)

	## Değerin sütunu; eşiğe tam eşit değer tutan yanda kalır
	func _bin(x: float, lo: float, step: float, bins: int) -> int:
		var q := (x - lo) / step
		return clampi(int(ceilf(q - 1e-5)) - 1 if better == "lower" else int(floorf(q + 1e-5)), 0, bins - 1)

	func _short(x: float) -> int:
		return 0 if absf(x - roundf(x)) < 1e-6 else 1

	## Çizginin üstünde ortalanan yazı; kenardan taşmaz
	func _tag(text: String, x: float, y: float, col: Color) -> void:
		var w := UI.semi().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14)).x
		draw_string(UI.semi(), Vector2(clampf(x - w * 0.5, 0.0, maxf(0.0, size.x - w)), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14), col)
