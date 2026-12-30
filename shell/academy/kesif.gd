extends RefCounted
## Önce keşif: oyun cevabı söylemeden önce oyuncu denesin, gözlesin, teşhis etsin. Beş akademinin
## ekranlarının ortak parçaları (denetim: docs/ogrenme-denetimi.md, öneri 1–3):
## - Kavram seviye geçilince açılır: haritada ve brifingde o zamana dek "Kavram: seviyeyi geçince
##   açılır"; geçen sınavın sonucunda "Öğrendiğin kavram".
## - Önce tahmin, açıklama sonra: brifingdeki tahmin kaydedilir; doğru cevap ve açıklaması seviyenin
##   ilk sınavından sonra sonuç ekranındaki "Tahminin" kartında.
## - İlk eğitim olduğu gibi: seviye hiç sınanmadıysa garajın bütün denetimleri kapalı, hazır kurulum
##   eğitilir; garaj ilk sınavdan sonra açılır.
## - Kademeli ipucu: üç yıldıza ulaşmayan her sınav bir kademe açar: 1 gözlem, 2 soru, 3 çözüm.
##   "İpucunun devamını göster" sonraki kademeyi hemen açar.
## - Ödül hackleme uyarısı: eğitimde ödül belirgin biçimde artarken hedefin ölçüsü artmıyorsa.
## - Ustalık yıldızları (Uçuş, Uçak, Robot, Uzay): seviyenin `goals.histogram`ı varsa sonuçta öteki
##   eğitimlerin sonuçlarının histogramı ve oyuncunun yeri; bir yıldız "en çok N turda" ise eğitim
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


# ------------------------------------------------------------------ kavram

## Haritanın seviye kartında ve brifingde: seviye geçildiyse kavram, geçilmediyse nötr bir not
static func concept_chip(app, id: String) -> Control:
	var d: Dictionary = app.level_def(id)
	if app.stars_of(id) >= 1:
		return UI.chip(String(d.get("concept", "")), UI.SKY_L, Color("10304F"))
	var c := UI.chip(NEUTRAL_CONCEPT, UI.DIM, UI.PANEL2)
	c.tooltip_text = "Seviyenin öğrettiği kavram, seviyeyi geçince (en az bir yıldız) burada görünür."
	return c


## Sonuç ekranının kavram kartı: bu sınav geçtiyse "Öğrendiğin kavram"; seviye daha önce geçildiyse
## "Bu seviyenin kavramı"; hiç geçilmediyse yok (null). Altında tahmin sorusunun açıklaması (dersin
## kendisi); "Tahminin" kartı da görünüyorsa (seviyenin ilk sınavı) açıklama orada, burada yalnızca başlık.
static func concept_card(app, id: String, def: Dictionary, stars: int) -> Control:
	var head := ""
	if stars >= 1:
		head = "Öğrendiğin kavram: "
	elif app.stars_of(id) >= 1:
		head = "Bu seviyenin kavramı: "
	else:
		return null
	var lc: Array = UI.card("", "Callout", 6)
	var title := UI.label(head + String(def.get("concept", "")).to_lower(), 16, UI.ORANGE_L, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 60
	lc[1].add_child(title)
	var pred = def.get("prediction", null)
	if pred is Dictionary and String(pred.get("explain", "")) != "" and not shows_prediction(app, id, def):
		lc[1].add_child(UI.para(String(pred["explain"]), 14, Color("DCEBFA")))
	return lc[0]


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
		b.add_theme_font_size_override("font_size", 18)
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
	var c: Array = UI.card("TAHMİNİN", "", 6)
	c[1].add_child(UI.para(String(pred["question"]), 14, UI.TEXT2))
	if k < 0 or k >= opts.size():
		c[1].add_child(UI.para("Tahmin etmedin. Doğru cevap: %s" % String(opts[right]), 15, UI.GREEN))
	elif k == right:
		c[1].add_child(UI.para("Tahminin: %s · doğru!" % String(opts[k]), 15, UI.GREEN))
	else:
		c[1].add_child(UI.para("Tahminin: %s · olmadı" % String(opts[k]), 15, UI.RED))
		c[1].add_child(UI.para("Aslında: %s" % String(opts[right]), 15, UI.GREEN))
	c[1].add_child(UI.para(String(pred["explain"]), 14, UI.TEXT))
	return c[0]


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


## "NE OLDU?" kartının altındaki kademeli ipucu (üç yıldızlı sınavda ya da ipucu yoksa boş kutu).
## `what`: "Ne oldu?" özeti; gözlem kademesinin metni yoksa genel gözlem ondan kurulur.
static func hint_box(app, id: String, entries: Array, what: String, stars: int) -> VBoxContainer:
	var box := UI.vbox(6)
	if entries.is_empty() or stars >= 3:
		return box
	_fill_hints(box, app, id, entries, what, _shown_tier(app.hint_tier(id), entries))
	return box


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


static func _fill_hints(box: VBoxContainer, app, id: String, entries: Array, what: String, tier: int) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	box.add_child(UI.label("İpucu · %d. kademe: %s" % [tier, TIER_NAMES[tier - 1]], 14, UI.ORANGE_L, true))
	var obs := _lines(entries, "observe")
	if obs.is_empty():
		obs = [_first_sentence(what) + " " + LOOK_TEXT]
	for t in obs:
		box.add_child(code_para("Gözlem: " + String(t), 15, UI.TEXT2))
	if tier >= 2:
		for t in _lines(entries, "question"):
			box.add_child(code_para("Soru: " + String(t), 15, UI.SKY_L))
	if tier >= 3:
		for t in _lines(entries, "text"):
			# Çözüm satırları "→" ile başlar (oyuncu botu ipucunu buradan okur)
			box.add_child(code_para("→  " + String(t), 15, UI.TEXT))
	if tier < 3:
		var more := UI.button(MORE_HINT, "", Callable())
		more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		more.tooltip_text = "Sonraki kademe: " + TIER_NAMES[tier]
		more.pressed.connect(func() -> void:
			var next := _shown_tier(tier + 1, entries)
			app.reveal_hint(id, next)
			_fill_hints(box, app, id, entries, what, next))
		box.add_child(more)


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
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("mono_font_size", size)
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


## Eğitim ekranının üst çubuğundaki tur yazısı ("Tur 37 / 300") yıldızın tur hedefiyle: " · ★★★ için en
## çok 100" (`g`, eğitilen tur, hedefi aşınca kırmızı ve "(aşıldı)") ve ipucu. Hedef yoksa dokunmaz.
static func round_goal_label(l: Label, g: int, goal: int, star: int) -> void:
	if l == null or goal <= 0:
		return
	# Yıldız "en çok N turda": oyuncu o turdan önce de sınava geçebilir
	l.text += " · %s için en çok %d%s" % ["★".repeat(star), goal, " (aşıldı)" if g > goal else ""]
	l.add_theme_color_override("font_color", UI.RED if g > goal else UI.TEXT)
	l.tooltip_text = "%s yıldız için sınava en çok %d turluk eğitimle girmelisin: \"Sınava geç\" her an basılabilir." % ["★".repeat(star), goal]


## Tur hedefinin kısa yazısı (eğitim ekranının tur sayacının altında): "★★★ için en çok 45 tur"
static func round_goal_text(g: int, goal: int, star: int) -> String:
	return "%s için en çok %d tur%s" % ["★".repeat(star), goal, " · aşıldı" if g > goal else ""]


## Bir yıldız koşulunun ölçüsü sınavın raporundan (`ev`) ve kurulumdan (çekirdekteki `metric()`lerin
## kabuktaki karşılığı; histogramda oyuncunun yeri için). Sınavda olmayan ölçü (ör. bitirmeyen uçuşun
## bitirme süresi, yere değmeyen roketin değme hızı) null.
static func metric_value(metric: String, ev: Dictionary, setup: Dictionary = {}):
	match metric:
		"rounds":
			return _number(ev.get("rounds_used", null))
		"neurons":
			var br = setup.get("brain", null)
			return float(int(br.get("layers", 0)) * int(br.get("neurons", 0))) if br is Dictionary else null
		"drones", "planes", "robots", "rockets", "rays", "curriculum":
			return _number(setup.get(metric, null))
		"finish_time":
			return _number(ev.get("time_s", null)) if String(ev.get("end", "")) == "finished" else null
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
## scale, abs}) ve sınavın ölçüsü: öteki eğitimlerin dağılımı ve oyuncunun yeri. Veri yoksa null.
## Oyuncunun değeri sınavın raporundan (`ev`; "rounds", sınava girilene dek eğitilen tur, raporda
## rounds_used) ya da kurulumdan (`setup`: "neurons" gibi) okunur (`metric_value`); `abs` doğruysa mutlak
## değeri alınır (ör. yana kayma eksi olabilir), sonra `scale` ile çarpılır (ör. 0–1 kesir olan
## battery_left için 100: `values` ve `unit` gösterilen birimde, "%").
static func histogram_card(hd, ev: Dictionary, setup: Dictionary = {}) -> Control:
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
	var mine = metric_value(metric, ev, setup)
	if mine != null:
		if bool(hd.get("abs", false)):
			mine = absf(float(mine))
		var scale = hd.get("scale", 1.0)
		mine = float(mine) * (float(scale) if scale is float or scale is int else 1.0)
	var has_mine: bool = mine != null
	var c: Array = UI.card("USTALIK · ÖTEKİ EĞİTİMLER", "Card2", 4)
	c[1].add_child(UI.para(label, 12, UI.TEXT2))
	var hg := Histogram.new()
	hg.values = vals
	hg.mine = float(mine) if has_mine else NAN
	hg.better = better
	hg.unit = unit
	hg.custom_minimum_size = Vector2(200, 84)
	c[1].add_child(hg)
	c[1].add_child(UI.para(histogram_text(vals, float(mine) if has_mine else NAN, better, unit), 13, UI.TEXT))
	return c[0]


## "Eğitimlerin çoğu …; seninki …" cümlesi
static func histogram_text(vals: Array, mine: float, better: String, unit: String) -> String:
	var s := vals.duplicate()
	s.sort()
	var lo := _quantile(s, 0.1)
	var hi := _quantile(s, 0.9)
	var digits := _digits(s)
	var u := (" " + unit) if unit != "" else ""
	var out := "Eğitimlerin çoğu (%%80'i) %s–%s%s arasında" % [UI.num(lo, digits), UI.num(hi, digits), u]
	if is_nan(mine):
		return out + "; senin sınavında bu ölçü yok."
	var worse := 0
	for v in s:
		if (better == "lower" and float(v) > mine) or (better != "lower" and float(v) < mine):
			worse += 1
	var mtxt := "seninki %s%s" % [UI.num(mine, digits), u]
	if worse == 0:
		return out + "; %s: eğitimlerin hiçbirinden daha iyi değil." % mtxt
	if worse == s.size():
		return out + "; %s: eğitimlerin hepsinden daha iyi!" % mtxt
	var pct := int(round(100.0 * worse / float(s.size())))
	return out + "; %s: eğitimlerin %%%d'%s daha iyi." % [mtxt, pct, _ek_sinden(pct)]


## Sayıdan sonra iyelik ve ayrılma eki: %10'undan, %40'ından, %62'sinden, %100'ünden
static func _ek_sinden(n: int) -> String:
	var p := ""
	if n == 0:
		p = "ı"
	elif n % 10 != 0:
		p = ["", "i", "si", "ü", "ü", "i", "sı", "si", "i", "u"][n % 10]
	elif n % 100 != 0:
		p = ["", "u", "si", "u", "ı", "si", "ı", "i", "i", "ı"][(n / 10) % 10]
	else:
		p = "ü"
	return p + ("ndan" if p.ends_with("ı") or p.ends_with("u") else "nden")


static func _quantile(sorted: Array, q: float) -> float:
	if sorted.is_empty():
		return 0.0
	var x := q * (sorted.size() - 1)
	var i := int(floor(x))
	var j := mini(i + 1, sorted.size() - 1)
	return lerpf(float(sorted[i]), float(sorted[j]), x - i)


## Değerlerin aralığına göre ondalık basamak
static func _digits(sorted: Array) -> int:
	var span := float(sorted[sorted.size() - 1]) - float(sorted[0])
	if span >= 20.0:
		return 0
	if span >= 2.0:
		return 1
	return 2


## Öteki eğitimlerin sonuçlarının histogramı; oyuncunun değeri turuncu çizgi
class Histogram extends Control:
	var values: Array = []
	var mine := NAN
	var better := "higher"
	var unit := ""

	func _draw() -> void:
		var r := Rect2(Vector2(8, 6), size - Vector2(16, 28))
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		if values.is_empty() or r.size.x < 20 or r.size.y < 10:
			return
		var lo := INF
		var hi := -INF
		for v in values:
			lo = minf(lo, float(v))
			hi = maxf(hi, float(v))
		if not is_nan(mine):
			lo = minf(lo, mine)
			hi = maxf(hi, mine)
		if hi - lo < 1e-6:
			hi = lo + 1.0
		var pad := (hi - lo) * 0.04
		lo -= pad
		hi += pad
		var bins := clampi(int(round(sqrt(float(values.size())) * 2.0)), 6, 16)
		var counts := PackedInt32Array()
		counts.resize(bins)
		counts.fill(0)
		for v in values:
			var b := clampi(int((float(v) - lo) / (hi - lo) * bins), 0, bins - 1)
			counts[b] += 1
		var top := 1
		for k in counts:
			top = maxi(top, k)
		var bw := r.size.x / bins
		for b in bins:
			var hgt := r.size.y * counts[b] / float(top)
			draw_rect(Rect2(r.position.x + b * bw + 1.0, r.end.y - hgt, bw - 2.0, hgt), Color(UI.SKY, 0.55))
		draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), UI.BORDER2, 1.0)
		var f := UI.font()
		var digits := 0 if hi - lo >= 20.0 else (1 if hi - lo >= 2.0 else 2)
		draw_string(f, Vector2(r.position.x, size.y - 6), UI.num(lo + pad, digits) + (" " + unit if unit != "" else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.DIM)
		draw_string(f, Vector2(r.end.x - 120, size.y - 6), UI.num(hi - pad, digits) + (" " + unit if unit != "" else ""), HORIZONTAL_ALIGNMENT_RIGHT, 120, 11, UI.DIM)
		var arrow := "daha iyi →" if better != "lower" else "← daha iyi"
		draw_string(f, Vector2(r.position.x + r.size.x * 0.5 - 40, size.y - 6), arrow, HORIZONTAL_ALIGNMENT_CENTER, 80, 11, UI.MUTED)
		if not is_nan(mine):
			var x := r.position.x + (mine - lo) / (hi - lo) * r.size.x
			draw_line(Vector2(x, r.position.y - 2), Vector2(x, r.end.y + 2), UI.ORANGE, 2.5)
			var tx := clampf(x + 4.0, r.position.x, r.end.x - 30.0)
			draw_string(f, Vector2(tx, r.position.y + 10), "sen", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.ORANGE_L)
