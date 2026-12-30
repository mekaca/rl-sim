extends VBoxContainer
## Ödül editörü (kullan → değiştir → yarat; docs/odul-editoru.md): beş garajın ödül sütununun ortak
## parçası. Kartların altında ödülün kaydırıcıları, "Kodu göster / düzenle" ve kod paneli:
## - Garaj açıksa (ilk eğitimden sonra) kod düzenlenir; yazdıkça (0,3 sn sonra) çekirdeğin
##   `compile_reward_json`ıyla derlenir: "✓ Kod derlendi" ya da kırmızı "N. satır, M. sütun: …"; hatalı
##   satırın arka planı işaretlenir (imleç yerinden oynamaz). Çekirdek kodu garajdaki kuruluma göre
##   derler (sensörler alanları değiştirir): derlemeden önce kurulum çekirdeğe yazılır.
## - Kod kartın dosyasındakinden farklıysa kurulumda `reward_code`, değilse anahtar silinir. Seçili kart
##   "(düzenlendi)" olur; "Kartın koduna dön" kartın koduna döndürür. Başka bir karta geçmek düzenlemeyi
##   atar (garajın `_set_reward`ı `reward_code`u siler; kartların ipucu bunu söyler).
## - Kaydırıcılar koddan gelir: kod derlenince `param(...)`larından (var olanların değeri korunur,
##   silinenler kurulumun `params`ından da silinir).
## - Kod derlenmezken eğitim başlamaz: garaj `blocking_error()`u hata satırına yazar, düğmeyi kapatır.
## - "Alanlar": ödül dilinin fonksiyonları ve söz dizimi, ödülün okuyabileceği alanlar
##   (`reward_fields_json`; açıklamalar content/rewards/alanlar.json'dan, yoksa yalnızca ad); tıklanan alan
##   imlecin yerine `s.ad` olarak yazılır.
## - "Ödülü Sen Yaz" seviyesinde (`free_garage`) garaj `expand()` der: kod paneli ve alanlar açık gelir.
## Garaj: `garage` (kendisi: `setup` sözlüğü ve `_changed(rebuild_params)`), `core`, `to_json`
## (kurulumu çekirdeğin JSON'una çeviren), `step_mode` ("span": aralığın yüzde biri, "surus"), sonra
## `build()`; kart değişince `load_from_setup()`, kartları işaretlemek için `mark_cards()`, eğitimden önce
## `flush()` ve `blocking_error()`. Eğitim ekranları `setup_source()` ve `setup_params()`ı kullanır.

const UI := preload("res://academy/ui.gd")

const DEBOUNCE := 0.3
const SHOW_TEXT := "Kodu göster / düzenle"
const HIDE_TEXT := "Kodu gizle"
const OK_TEXT := "✓ Kod derlendi"
const EDITED := " (düzenlendi)"
const SWITCH_TIP := "Başka bir karta geçersen kodda yaptığın değişiklikler atılır."
## Ödül dilinin yerleşik fonksiyonları ve söz dizimi (alanların başında bir kez)
const BUILTINS := "Fonksiyonlar: abs, min, max, clamp, sqrt, exp, log, sign; end_episode() denemeyi bitirir."
const SYNTAX := "Söz dizimi: if / elif / else, and / or / not, for i in range(n)"

var garage: Node
var core
var to_json: Callable
var step_mode := "span"

var params_box: VBoxContainer
var code_btn: Button
var code_panel: VBoxContainer
var code_view: CodeEdit
var status_label: Label
var revert_btn: Button
var fields_btn: Button
var fields_box: VBoxContainer
var _timer: Timer
var _card_source := ""
## Son derlemenin hatası ({} = derlendi): {line, col, message}
var _error: Dictionary = {}
## Kaydırıcıların kaynağı: son başarılı derlemenin ya da kartın parametreleri
var _params: Array = []
var _params_key := ""
var _last_text := ""
var _loading := false


func build() -> void:
	add_theme_constant_override("separation", 8)
	params_box = UI.vbox(8)
	add_child(params_box)
	code_btn = UI.button(SHOW_TEXT, "", _toggle_code)
	code_btn.tooltip_text = "Ödülün kodu. Garaj açıksa düzenleyebilirsin: kod yazdıkça derlenir."
	add_child(code_btn)
	code_panel = UI.vbox(6)
	code_panel.visible = false
	add_child(code_panel)
	var row := UI.hbox(8)
	status_label = UI.label("", 13, UI.MUTED)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size.x = 60
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(status_label)
	revert_btn = UI.button("Kartın koduna dön", "", _revert)
	revert_btn.tooltip_text = "Düzenlemeyi atar: kartın dosyasındaki koda ve kaydırıcılarına döner."
	revert_btn.visible = false
	row.add_child(revert_btn)
	code_panel.add_child(row)
	code_view = CodeEdit.new()
	code_view.custom_minimum_size = Vector2(0, 300)
	code_view.gutters_draw_line_numbers = true
	code_view.add_theme_font_size_override("font_size", UI.sz(14))
	# Dar sütunda uzun satırlar (yorumlar) kaydırılmadan okunsun
	code_view.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	code_view.indent_wrapped_lines = true
	code_view.text_changed.connect(_on_text_changed)
	code_panel.add_child(code_view)
	fields_btn = UI.button("Alanlar  ▸", "", _toggle_fields)
	fields_btn.tooltip_text = "Ödülün okuyabileceği alanlar; tıklanan alan imlecin yerine yazılır."
	fields_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	code_panel.add_child(fields_btn)
	fields_box = UI.vbox(2)
	fields_box.visible = false
	code_panel.add_child(fields_box)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = DEBOUNCE
	_timer.timeout.connect(compile_now)
	add_child(_timer)


## Kod panelini ve alanları açar ("Ödülü Sen Yaz" seviyesinde garaj açılırken)
func expand() -> void:
	if not code_panel.visible:
		_toggle_code()
	if not fields_box.visible:
		_toggle_fields()


## İlk eğitim kilidinde de açık kalacak düğmeler (kodu ve alanları okumak için)
func keep_controls() -> Array:
	return [code_btn, fields_btn]


func _setup() -> Dictionary:
	var s = garage.get("setup") if garage != null else null
	return s if s is Dictionary else {}


## Kurulumun kartından ya da düzenlenmiş kodundan yükler (garaj açılınca ve kart değişince)
func load_from_setup() -> void:
	var su := _setup()
	_card_source = String(core.reward_source(String(su.get("reward", ""))))
	var code = su.get("reward_code", null)
	var src: String = String(code) if code is String and String(code) != "" else _card_source
	_loading = true
	code_view.text = src
	code_view.clear_undo_history()
	_loading = false
	_timer.stop()
	_compile(false)


func _on_text_changed() -> void:
	if _loading or code_view.text == _last_text:
		return
	_timer.start()


## Bekleyen derlemeyi hemen yapar (eğitime başlamadan önce)
func flush() -> void:
	if not _timer.is_stopped():
		_timer.stop()
		_compile(true)


## Kodu hemen derler ve garaja haber verir (zamanlayıcı ya da bot)
func compile_now() -> void:
	_timer.stop()
	_compile(true)


func _compile(notify: bool) -> void:
	var su := _setup()
	var src := code_view.text
	_last_text = src
	if src == _card_source:
		su.erase("reward_code")
	else:
		su["reward_code"] = src
	# Çekirdek kodu kendi kurulumunun alanlarına göre derler: garajdaki kurulumu (sensörler) yaz. Bütçeye
	# uymayan kurulum yazılmaz; o zaman son geçerli kurulumun alanları kullanılır.
	if to_json.is_valid():
		core.set_setup_json(to_json.call(su))
	var r = JSON.parse_string(String(core.compile_reward_json(src)))
	if r is Dictionary and bool(r.get("ok", false)):
		_error = {}
		var params: Array = r.get("params", []) if r.get("params", []) is Array else []
		_use_params(params)
		status_label.text = OK_TEXT
		status_label.add_theme_color_override("font_color", UI.GREEN)
	else:
		_error = r if r is Dictionary else {"line": 0, "col": 0, "message": "kod derlenemedi"}
		status_label.text = error_text()
		status_label.add_theme_color_override("font_color", UI.RED)
		# Hiç derlenmediyse kaydırıcılar kartınkiler
		if _params_key == "":
			var cp = JSON.parse_string(String(core.reward_params_json(String(su.get("reward", "")))))
			_use_params(cp if cp is Array else [])
	_highlight()
	revert_btn.visible = su.has("reward_code")
	if notify and garage != null:
		garage.call("_changed", false)


## Hatanın metni: "3. satır, 9. sütun: bilinmeyen alan …"
func error_text() -> String:
	if _error.is_empty():
		return ""
	var line := int(_error.get("line", 0))
	var msg := String(_error.get("message", ""))
	if line > 0:
		return "%d. satır, %d. sütun: %s" % [line, int(_error.get("col", 0)), msg]
	return msg


## Eğitimi engelleyen hata (garajın hata satırı için); yoksa ""
func blocking_error() -> String:
	return "" if _error.is_empty() else "Ödül kodu derlenmiyor: " + error_text()


func has_error() -> bool:
	return not _error.is_empty()


func _highlight() -> void:
	# İşaret satırla birlikte kayar (üste satır eklenince): hepsini temizle
	for i in code_view.get_line_count():
		if code_view.get_line_background_color(i).a > 0.0:
			code_view.set_line_background_color(i, Color(0, 0, 0, 0))
	var line := int(_error.get("line", 0)) - 1
	if not _error.is_empty() and line >= 0 and line < code_view.get_line_count():
		code_view.set_line_background_color(line, Color(UI.RED, 0.28))


# ------------------------------------------------------------------ kaydırıcılar

func _use_params(params: Array) -> void:
	var key := JSON.stringify(params)
	_params = params
	if key == _params_key and params_box.get_child_count() > 0:
		return
	_params_key = key
	_rebuild_sliders()


## Kaydırıcıları kodun parametrelerinden kurar; kurulumdaki değerler korunur, koddan silinenler silinir
func _rebuild_sliders() -> void:
	for c in params_box.get_children():
		params_box.remove_child(c)
		c.queue_free()
	var su := _setup()
	if not su.get("params", null) is Dictionary:
		su["params"] = {}
	var cur: Dictionary = su["params"]
	var names: Array = []
	for p in _params:
		names.append(String(p.get("name", "")))
	for k in cur.keys():
		if not names.has(String(k)):
			cur.erase(k)
	if _params.size() > 0:
		params_box.add_child(UI.label("Kaydırıcılar", 14, UI.TEXT2))
	for p in _params:
		var name := String(p.get("name", ""))
		var lo := float(p.get("min", 0.0))
		var hi := float(p.get("max", 1.0))
		var val := float(cur.get(name, p.get("default", lo)))
		var title: String = String(p.get("label", "")) if String(p.get("label", "")) != "" else name
		var step := 0.1
		var fmt: Callable
		if step_mode == "surus":
			# Sürüş Akademisi'nin adımları: 0,1 · 1 · 10
			step = 0.1 if hi - lo <= 10.0 else (1.0 if hi - lo <= 300.0 else 10.0)
			fmt = _fmt_fine if step < 1.0 else _fmt_int
		else:
			# Adım aralığın yüzde biri ile binde biri arasında "yuvarlak" bir sayı (0,001 · 0,01 · 0,1 · 1)
			var span := maxf(hi - lo, 1e-6)
			var e := floori(log(span) / log(10.0) + 1e-4) - 2
			step = pow(10.0, e)
			var digits := clampi(-e, 0, 4)
			fmt = func(x: float) -> String: return UI.num(x, digits)
		params_box.add_child(UI.slider_row(title, lo, hi, step, val, fmt, _set_param.bind(name))[0])


func _set_param(x: float, name: String) -> void:
	var su := _setup()
	if not su.get("params", null) is Dictionary:
		su["params"] = {}
	su["params"][name] = x
	if garage != null:
		garage.call("_changed", false)


func _fmt_fine(x: float) -> String:
	return UI.num(x, 1)


func _fmt_int(x: float) -> String:
	return UI.num(x, 0)


# ------------------------------------------------------------------ kartlar, düğmeler

## Kartları işaretler: seçili kart basılı; düzenlendiyse başlığında "(düzenlendi)", öteki kartların
## ipucunda başka karta geçmenin düzenlemeyi atacağı
func mark_cards(reward_cards: Array) -> void:
	var su := _setup()
	var edited := su.has("reward_code")
	for rc in reward_cards:
		var b: Button = rc[1]
		if not b.has_meta("base_text"):
			b.set_meta("base_text", b.text)
		var base := String(b.get_meta("base_text"))
		var sel := String(rc[0]) == String(su.get("reward", ""))
		b.button_pressed = sel
		if sel and edited:
			var i := base.find(" — ")
			b.text = (base.substr(0, i) + EDITED + base.substr(i)) if i > 0 else base + EDITED
		else:
			b.text = base
		if not b.disabled:
			b.tooltip_text = SWITCH_TIP if edited and not sel else ""


func _toggle_code() -> void:
	code_panel.visible = not code_panel.visible
	code_btn.text = HIDE_TEXT if code_panel.visible else SHOW_TEXT
	if code_panel.visible and fields_box.visible:
		_build_fields()
	if code_panel.visible:
		_reveal_panel.call_deferred()


## Kod paneli kartların ve kaydırıcıların altında: açılınca garajın sütunu panelin başına kayar
func _reveal_panel() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var p := get_parent()
	while p != null and not p is ScrollContainer:
		p = p.get_parent()
	if p is ScrollContainer and code_panel.visible:
		var sc := p as ScrollContainer
		# Konum kayan içeriğe göre ölçülür: garaj açılırken şema da aynı karede bu sütunu kaydırır
		# (garaj.gd `_focus_task`); o karede ekrandaki konum eski, kayma değeri yenidir
		var top := code_panel.global_position.y - (sc.get_child(0) as Control).global_position.y
		sc.scroll_vertical = int(maxf(0.0, top - 8.0))


func _revert() -> void:
	if not code_view.editable:
		return
	_loading = true
	code_view.text = _card_source
	_loading = false
	compile_now()


# ------------------------------------------------------------------ alanlar

func _toggle_fields() -> void:
	fields_box.visible = not fields_box.visible
	fields_btn.text = "Alanlar  ▾" if fields_box.visible else "Alanlar  ▸"
	if fields_box.visible:
		_build_fields()


func _build_fields() -> void:
	for c in fields_box.get_children():
		fields_box.remove_child(c)
		c.queue_free()
	fields_box.add_child(UI.para(BUILTINS, 12, UI.TEXT2))
	fields_box.add_child(UI.para(SYNTAX, 12, UI.TEXT2))
	var fl = JSON.parse_string(String(core.reward_fields_json()))
	if not fl is Array or (fl as Array).is_empty():
		fields_box.add_child(UI.para("Alan listesi yok.", 12, UI.DIM))
		return
	for f in fl:
		if not f is Dictionary:
			continue
		var name := String(f.get("name", ""))
		var w := int(f.get("width", 1))
		var txt := String(f.get("text", "")).strip_edges()
		var shown := "s.%s" % name if w <= 1 else "s.%s[0…%d]" % [name, w - 1]
		var insert := "s.%s" % name if w <= 1 else "s.%s[0]" % name
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.sz(14))
		b.text = shown + (("  —  " + txt) if txt != "" else "")
		b.tooltip_text = "İmlecin yerine yaz: " + insert
		b.disabled = not code_view.editable
		b.pressed.connect(_insert.bind(insert))
		fields_box.add_child(b)


func _insert(text: String) -> void:
	if not code_view.editable:
		return
	code_view.insert_text_at_caret(text)
	code_view.grab_focus()


# ------------------------------------------------------------------ eğitim ekranları için

## Kurulumun ödül kodu: oyuncunun düzenlediği (`reward_code`) varsa o, yoksa kartın dosyası
static func setup_source(c, setup: Dictionary) -> String:
	var code = setup.get("reward_code", null)
	if code is String and String(code) != "":
		return String(code)
	return String(c.reward_source(String(setup.get("reward", ""))))


## Kurulumun ödülünün kaydırıcıları: düzenlenmiş kodun derlemesinden ya da kartın dosyasından
static func setup_params(c, setup: Dictionary) -> Array:
	var code = setup.get("reward_code", null)
	if code is String and String(code) != "":
		var r = JSON.parse_string(String(c.compile_reward_json(String(code))))
		return r.get("params", []) if r is Dictionary and bool(r.get("ok", false)) and r.get("params", []) is Array else []
	var p = JSON.parse_string(String(c.reward_params_json(String(setup.get("reward", "")))))
	return p if p is Array else []


## Kurulumun ödülü düzenlenmiş mi
static func edited(setup: Dictionary) -> bool:
	var code = setup.get("reward_code", null)
	return code is String and String(code) != ""
