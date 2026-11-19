extends RefCounted
## Uçuş Akademisi'nin çizim bileşenleri: parkur haritası (brifing ve sonuç ekranı), turlara göre deneme
## uçuşları grafiği, beynin kararı (dört eylem çubuğu ve canlı ağ), drone'un gözü (mesafe sensörü,
## pusula, yükseklik, pil, rüzgâr) ve garajdaki sensör önizlemesi.
##
## Parkur verisi `NnsimHangar.course_json` biçiminde ve Godot ekseninde gelir; haritalar üstten bakar:
## Godot (x, y, z) → harita düzlemi (x, −z), yani çekirdeğin (x, y) düzlemi.

const UI := preload("res://academy/ui.gd")

## Uçuşun bitiş nedenleri (çekirdekteki `end_label` ile aynı)
const END_TEXT := {
	"ground": "yere çarptı", "obstacle": "ağaca çarptı", "frame": "kapının çerçevesine çarptı",
	"lost": "parkurdan uzaklaştı", "battery": "pili bitti", "timeout": "süre doldu",
	"finished": "parkuru bitirdi", "": "sürüyor",
}
const END_SHORT := {
	"ground": "yere çarptı", "obstacle": "ağaca çarptı", "frame": "çerçeveye çarptı",
	"lost": "kayboldu", "battery": "pil bitti", "timeout": "süre doldu", "finished": "bitirdi",
}


static func end_text(id: String) -> String:
	return Yardim.end_text(id)


static func end_color(id: String) -> Color:
	return Yardim.end_color(id)


static func crashed(id: String) -> bool:
	return Yardim.crashed(id)


static func flat(v) -> Vector2:
	return Yardim.flat(v)


static func course_length(course: Dictionary) -> float:
	return Yardim.course_length(course)


## Ortak yardımcılar (iç sınıflar dış sınıfın statik işlevlerini göremez; bu sınıfı görürler)
class Yardim:
	static func end_text(id: String) -> String:
		return END_TEXT.get(id, id)

	static func end_color(id: String) -> Color:
		match id:
			"finished":
				return UI.GREEN
			"timeout":
				return UI.SKY
			"frame":
				return UI.ORANGE
			"obstacle":
				return UI.PURPLE
			"battery":
				return UI.CONE
			"lost":
				return UI.MUTED
		return UI.RED

	static func crashed(id: String) -> bool:
		return id in ["ground", "obstacle", "frame", "lost", "battery"]

	## Godot eksenindeki nokta (dizi ya da Vector3) → harita düzlemi (çekirdeğin x, y düzlemi)
	static func flat(v) -> Vector2:
		if v is Vector3:
			return Vector2(v.x, -v.z)
		return Vector2(float(v[0]), -float(v[2]))

	## Parkurun uzunluğu: halka parkurda bir turun (kapıdan kapıya, son kapıdan ilk kapıya dahil),
	## düz parkurda başlangıçtan son kapıya
	static func course_length(course: Dictionary) -> float:
		var gates: Array = course.get("gates", [])
		if gates.is_empty():
			return 0.0
		var lap := 0.0
		for i in range(1, gates.size()):
			lap += flat(gates[i - 1]["pos"]).distance_to(flat(gates[i]["pos"]))
		if is_loop(course):
			return lap + flat(gates[-1]["pos"]).distance_to(flat(gates[0]["pos"]))
		return lap + flat(course["start"]["pos"]).distance_to(flat(gates[0]["pos"]))

	## Kapılar bir halka mı (son kapıdan ilk kapıya kapılar arası kadar yol)
	static func is_loop(course: Dictionary) -> bool:
		var gates: Array = course.get("gates", [])
		if gates.size() < 4:
			return false
		var spacing := flat(gates[-1]["pos"]).distance_to(flat(gates[-2]["pos"]))
		return flat(gates[-1]["pos"]).distance_to(flat(gates[0]["pos"])) < spacing * 1.6


# ------------------------------------------------------------------ parkur haritası

## Üstten parkur haritası: kapılar (açıklık, geçiş yönü, sıra ve yükseklik), asılı kalma hedefi,
## ağaçlar (yeri değişenlerin bölgesi taralı), kalkış pisti, önerilen sıra ve uçuş yolları.
class CourseMap extends Control:
	var course: Dictionary = {}
	## [{points: PackedVector3Array (Godot ekseninde), color, end}]
	var trails: Array = []
	var show_heights := true
	var _lo := Vector2.ZERO
	var _hi := Vector2.ONE
	var _sc := 1.0
	var _off := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(220, 180)

	func set_course(c: Dictionary) -> void:
		course = c
		queue_redraw()

	func _fit() -> void:
		_lo = Vector2(INF, INF)
		_hi = Vector2(-INF, -INF)
		var pts: Array = []
		var half := float(course.get("half", 1.0))
		for g in course.get("gates", []):
			var c := Yardim.flat(g["pos"])
			pts.append(c + Vector2(half + 1.0, half + 1.0))
			pts.append(c - Vector2(half + 1.0, half + 1.0))
		if course.has("start"):
			var s := Yardim.flat(course["start"]["pos"])
			pts.append(s + Vector2(2, 2))
			pts.append(s - Vector2(2, 2))
		var hv = course.get("hover", null)
		if hv is Dictionary:
			var h := Yardim.flat(hv["pos"])
			pts.append(h + Vector2(3, 3))
			pts.append(h - Vector2(3, 3))
		for o in course.get("obstacles", []):
			var q := Yardim.flat(o["pos"])
			var r := float(o["r"]) + float(o.get("jitter", 0.0))
			pts.append(q + Vector2(r, r))
			pts.append(q - Vector2(r, r))
		for t in trails:
			for p in t["points"]:
				pts.append(Yardim.flat(p))
		for p: Vector2 in pts:
			_lo = Vector2(minf(_lo.x, p.x), minf(_lo.y, p.y))
			_hi = Vector2(maxf(_hi.x, p.x), maxf(_hi.y, p.y))
		if pts.is_empty():
			_lo = Vector2(-10, -10)
			_hi = Vector2(10, 10)
		var ext := (_hi - _lo).max(Vector2(8, 8))
		var mid := (_lo + _hi) * 0.5
		_lo = mid - ext * 0.5
		_hi = mid + ext * 0.5
		var pad := 18.0
		_sc = minf((size.x - 2 * pad) / ext.x, (size.y - 2 * pad - 14) / ext.y)
		_off = Vector2(size.x - ext.x * _sc, size.y - 14 - ext.y * _sc) * 0.5

	func to_screen(p: Vector2) -> Vector2:
		return _off + Vector2(p.x - _lo.x, _hi.y - p.y) * _sc

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0a1017"))
		if course.is_empty():
			return
		_fit()
		var font := UI.font()
		var bold := UI.bold()
		# Izgara: 5 m
		var step := 5.0 if (_hi - _lo).x < 60.0 else 10.0
		var gx := ceilf(_lo.x / step) * step
		while gx <= _hi.x:
			draw_line(to_screen(Vector2(gx, _lo.y)), to_screen(Vector2(gx, _hi.y)), Color("131d28"), 1.0)
			gx += step
		var gy := ceilf(_lo.y / step) * step
		while gy <= _hi.y:
			draw_line(to_screen(Vector2(_lo.x, gy)), to_screen(Vector2(_hi.x, gy)), Color("131d28"), 1.0)
			gy += step
		# Ağaçlar: yeri değişenlerin bölgesi taralı
		for o in course.get("obstacles", []):
			var q := Yardim.flat(o["pos"])
			var r := float(o["r"])
			var j := float(o.get("jitter", 0.0))
			if j > 0.0:
				var a := to_screen(q + Vector2(-j - r, j * 0.5 + r))
				var b := to_screen(q + Vector2(j + r, -j * 0.5 - r))
				draw_rect(Rect2(a, b - a), Color(0.98, 0.75, 0.14, 0.12))
				draw_rect(Rect2(a, b - a), Color(0.98, 0.75, 0.14, 0.5), false, 1.0)
			draw_circle(to_screen(q), maxf(r * _sc, 3.0), Color("2f6b3a"))
			draw_arc(to_screen(q), maxf(r * _sc, 3.0), 0, TAU, 20, Color("4ade80"), 1.0)
		# Önerilen sıra: başlangıçtan kapılara kesik çizgi
		var gates: Array = course.get("gates", [])
		var route := PackedVector2Array()
		if course.has("start"):
			route.append(to_screen(Yardim.flat(course["start"]["pos"])))
		for g in gates:
			route.append(to_screen(Yardim.flat(g["pos"])))
		if int(course.get("finish_laps", 0)) > 1 and gates.size() > 2:
			route.append(to_screen(Yardim.flat(gates[0]["pos"])))
		for i in route.size() - 1:
			draw_dashed_line(route[i], route[i + 1], Color(0.49, 0.83, 0.99, 0.35), 1.5, 6.0)
		# Asılı kalma hedefi
		var hv = course.get("hover", null)
		if hv is Dictionary:
			var hc := to_screen(Yardim.flat(hv["pos"]))
			var hr := maxf(float(hv["radius"]) * _sc, 6.0)
			draw_circle(hc, hr, Color(0.22, 0.74, 0.97, 0.25))
			draw_arc(hc, hr, 0, TAU, 32, UI.SKY, 2.0)
			draw_string(font, hc + Vector2(hr + 6, 4), "hedef · %s m yükseklikte" % UI.num(float(hv["pos"][1])), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.SKY_L)
		# Kalkış pisti
		if course.has("start"):
			var s := to_screen(Yardim.flat(course["start"]["pos"]))
			var w := maxf(2.2 * _sc, 10.0)
			draw_rect(Rect2(s - Vector2(w, w) * 0.5, Vector2(w, w)), Color("2a3542"))
			draw_rect(Rect2(s - Vector2(w, w) * 0.5, Vector2(w, w)), UI.GREEN, false, 1.5)
			draw_string(font, s + Vector2(-60, w * 0.5 + 14), "kalkış", HORIZONTAL_ALIGNMENT_CENTER, 120, 11, UI.MUTED)
		# Kapılar: açıklık (kalın çizgi), geçiş yönü (ok), sıra ve yükseklik
		var half := float(course.get("half", 1.0))
		for k in gates.size():
			var g: Dictionary = gates[k]
			var c := Yardim.flat(g["pos"])
			var d := Yardim.flat(g["dir"]).normalized()
			var u := Vector2(-d.y, d.x)
			var a := to_screen(c + u * half)
			var b := to_screen(c - u * half)
			draw_line(a, b, Color("e7edf4"), 4.0)
			draw_line(a, b, UI.ORANGE, 2.0)
			var cs := to_screen(c)
			var tip := to_screen(c + d * 1.6)
			draw_line(cs, tip, UI.ORANGE_L, 1.5)
			var side := (tip - cs).normalized()
			var nrm := Vector2(-side.y, side.x)
			draw_colored_polygon(PackedVector2Array([tip + side * 4, tip - side * 3 + nrm * 4, tip - side * 3 - nrm * 4]), UI.ORANGE_L)
			var lab := to_screen(c - d * 1.5 + u * (half + 1.2))
			draw_circle(lab, 9.0, Color("1c2734"))
			draw_string(bold, lab + Vector2(-9, 4), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, 18, 12, UI.TEXT)
			if show_heights:
				draw_string(font, lab + Vector2(-30, 21), "%s m" % UI.num(float(g["pos"][1])), HORIZONTAL_ALIGNMENT_CENTER, 60, 10, UI.MUTED)
		# Uçuş yolları
		for t in trails:
			var pts := PackedVector2Array()
			for p in t["points"]:
				pts.append(to_screen(Yardim.flat(p)))
			if pts.size() >= 2:
				draw_polyline(pts, t.get("color", UI.ORANGE), 2.0, true)
			if pts.size() >= 1:
				var e := pts[pts.size() - 1]
				var end: String = t.get("end", "")
				if end == "finished":
					draw_circle(e, 5.0, UI.GREEN)
				elif Yardim.crashed(end):
					draw_line(e + Vector2(-5, -5), e + Vector2(5, 5), UI.RED, 2.5)
					draw_line(e + Vector2(-5, 5), e + Vector2(5, -5), UI.RED, 2.5)
				else:
					draw_circle(e, 4.0, UI.SKY)
		# Ölçek
		var bar := step * _sc
		var y := size.y - 6
		draw_line(Vector2(10, y), Vector2(10 + bar, y), UI.MUTED, 2.0)
		draw_string(font, Vector2(16 + bar, y + 4), "%d m" % int(step), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)


# ------------------------------------------------------------------ deneme uçuşları grafiği

## Turlara göre deneme uçuşu: her tur bir çubuk (kapı yarışında geçilen kapı, asılı kalmada hedefin
## içinde geçen saniye), rengi uçuşun nasıl bittiği; ince çizgi eğitimdeki ortalama ödül.
class RoundChart extends Control:
	## FlightRound sözlükleri (history_json)
	var rounds: Array = []
	var budget := 40
	var hover := false
	## Kapı yarışında parkurun bütün kapıları (kapı × tur)
	var full := 3

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 120)

	func _value(r: Dictionary) -> float:
		var e: Dictionary = r.get("eval", {})
		return float(e.get("hover_inside_s", 0.0)) if hover else float(e.get("gates", 0))

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var h := size.y
		var left := 30.0
		var bottom := h - 16.0
		var top := 8.0
		var ymax := float(full) if not hover else 15.0
		for r in rounds:
			ymax = maxf(ymax, _value(r))
		ymax = maxf(ymax, 1.0)
		var marks := [0.0, ymax * 0.5 if hover else float(roundi(ymax * 0.5)), ymax]
		for g: float in marks:
			var y := bottom - (bottom - top) * g / ymax
			draw_line(Vector2(left, y), Vector2(w, y), Color("1f2b3a"), 1.0)
			var txt := ("%d sn" % int(round(g))) if hover else ("%d" % int(round(g)))
			draw_string(font, Vector2(0, y + 4), txt, HORIZONTAL_ALIGNMENT_RIGHT, left - 5, 10, UI.DIM)
		var n := maxi(budget, rounds.size())
		var slot := (w - left - 4) / float(maxi(n, 1))
		var bw := clampf(slot * 0.72, 1.5, 14.0)
		for i in rounds.size():
			var r: Dictionary = rounds[i]
			var e: Dictionary = r.get("eval", {})
			var v := _value(r)
			var x := left + slot * (i + 0.5)
			var y := bottom - (bottom - top) * clampf(v, 0.0, ymax) / ymax
			var col := Yardim.end_color(String(e.get("end", "")))
			draw_rect(Rect2(x - bw * 0.5, y, bw, maxf(bottom - y, 1.5)), col)
		# Ortalama ödül (eğitim): kendi ölçeğinde ince çizgi
		if rounds.size() >= 2:
			var lo := INF
			var hi := -INF
			for r in rounds:
				var m := float(r.get("mean_return", 0.0))
				lo = minf(lo, m)
				hi = maxf(hi, m)
			var span := maxf(hi - lo, 1e-3)
			var pts := PackedVector2Array()
			for i in rounds.size():
				var m := float(rounds[i].get("mean_return", 0.0))
				pts.append(Vector2(left + slot * (i + 0.5), bottom - (bottom - top) * (0.08 + 0.84 * (m - lo) / span)))
			draw_polyline(pts, Color(0.88, 0.92, 0.97, 0.55), 1.2, true)
		draw_string(font, Vector2(left, h - 2), "1. tur", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)
		draw_string(font, Vector2(w - 70, h - 2), "%d. tur" % n, HORIZONTAL_ALIGNMENT_RIGHT, 70, 10, UI.DIM)


# ------------------------------------------------------------------ beynin kararı

## Beynin kararı: itki (askıda kalma çizgisiyle), yatış, yunuslama, sapma; altında canlı ağ.
## Eylemler −1…1; itki oranı 0,5 (eylem + 1) ve yaklaşık %33'te drone havada asılı kalır.
class DroneBrain extends Control:
	var action := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	## Motorların gerçekten verdiği itki (pil bitince sınırlanır); < 0 ise eylemden
	var thrust_now := -1.0
	var layers := PackedInt32Array()
	var acts := PackedFloat32Array()

	func _ready() -> void:
		custom_minimum_size = Vector2(300, 200)

	func _bar(y: float, title: String, v: float, lo_text: String, hi_text: String) -> void:
		var font := UI.font()
		var w := size.x
		var lw := 86.0
		draw_string(font, Vector2(0, y + 11), title, HORIZONTAL_ALIGNMENT_LEFT, lw, 12, UI.MUTED)
		var r := Rect2(lw, y + 2, w - lw, 10)
		draw_rect(r, Color("1c2734"))
		var mid := lw + (w - lw) * 0.5
		var x1 := mid + clampf(v, -1.0, 1.0) * (w - lw) * 0.5
		var col := UI.ORANGE if v >= 0.0 else UI.SKY
		draw_rect(Rect2(minf(mid, x1), y + 2, absf(x1 - mid), 10), col)
		draw_line(Vector2(mid, y), Vector2(mid, y + 14), UI.TEXT2, 1.0)
		draw_string(font, Vector2(lw, y + 26), lo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)
		draw_string(font, Vector2(w - 110, y + 26), hi_text, HORIZONTAL_ALIGNMENT_RIGHT, 110, 10, UI.DIM)

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var lw := 86.0
		var a := action if action.size() >= 4 else PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		# İtki: 0–%100, askıda kalma (%33) çizgisi
		var thr := clampf(0.5 * (a[0] + 1.0), 0.0, 1.0)
		if thrust_now >= 0.0:
			thr = clampf(thrust_now, 0.0, 1.0)
		draw_string(font, Vector2(0, 11), "İtki", HORIZONTAL_ALIGNMENT_LEFT, lw, 12, UI.MUTED)
		draw_rect(Rect2(lw, 2, w - lw - 44, 10), Color("1c2734"))
		draw_rect(Rect2(lw, 2, (w - lw - 44) * thr, 10), UI.ORANGE)
		var hx := lw + (w - lw - 44) / 3.0
		draw_line(Vector2(hx, 0), Vector2(hx, 14), UI.TEXT2, 1.0)
		draw_string(font, Vector2(hx - 40, 26), "asılı kalma", HORIZONTAL_ALIGNMENT_CENTER, 80, 10, UI.DIM)
		draw_string(UI.bold(), Vector2(w - 40, 12), "%%%d" % int(round(thr * 100)), HORIZONTAL_ALIGNMENT_RIGHT, 40, 12, UI.TEXT)
		# Dönüş hızları (gövde ekseninde): + yatış sağa, + yunuslama burun aşağı, + sapma sola
		_bar(34, "Yatış", a[1], "sola yat", "sağa yat")
		_bar(66, "Yunuslama", a[2], "burun yukarı", "burun aşağı")
		_bar(98, "Sapma", -a[3], "sola dön", "sağa dön")
		var top := 132.0
		if layers.size() < 2 or acts.size() == 0:
			return
		var h := size.y - top - 4
		if h < 24:
			return
		var starts := []
		var acc := 0
		for l in layers.size():
			starts.append(acc)
			acc += layers[l]
		var nl := layers.size()
		var pos := []
		for l in nl:
			var shown := mini(layers[l], 24)
			var col := []
			for i in shown:
				var x := 10.0 + (w - 20.0) * l / float(nl - 1)
				var y := top + h * (i + 0.5) / float(shown)
				col.append(Vector2(x, y))
			pos.append(col)
		var link := Color(0.3, 0.4, 0.55, 0.05)
		for l in nl - 1:
			for p0 in pos[l]:
				for p1 in pos[l + 1]:
					draw_line(p0, p1, link, 1.0)
		for l in nl:
			var shown: int = pos[l].size()
			for i in shown:
				var idx := int(i * layers[l] / float(shown))
				var v := acts[starts[l] + idx] if starts[l] + idx < acts.size() else 0.0
				var c := UI.ORANGE if v > 0.0 else UI.SKY
				c.a = clampf(absf(v), 0.12, 1.0)
				var p: Vector2 = pos[l][i]
				var rad := 3.4 if l > 0 else 2.6
				draw_circle(p, rad + 0.8, Color("0b1118"))
				draw_circle(p, rad, c)


# ------------------------------------------------------------------ drone'un gözü

## Drone'un gözü: dünyayı yalnızca bunlarla bilir. Solda uçuş bilgisayarı (yapay ufuk: ne kadar
## yatık ve eğik; gövdeye göre hız) ya da mesafe sensörü varsa onun ışınları (üstten, burun yukarıda),
## sağda pusula (sıradaki hedefin yönü, uzaklığı ve yükseklik farkı; soluk ok ondan sonraki hedef),
## altta pil ve rüzgâr (rüzgârı drone ölçmez: savrulunca anlar).
class DroneEye extends Control:
	## Işınlar (menzile bölünmüş) ve sonda yükseklik; mesafe sensörü yoksa boş
	var rays := PackedFloat32Array()
	var ray_range := 10.0
	## Yelpazenin genişliği (çekirdekte burnun önünde 120°)
	var fan_deg := 120.0
	## [x ileri, y sol, z yukarı, uzaklık]: sıradaki hedef; `beacon2` ondan sonraki (gövde ekseninde)
	var beacon := PackedFloat32Array()
	var beacon2 := Vector3.ZERO
	var has_second := false
	var target_name := ""
	## Gövde eksenindeki dünya "yukarı"sı (x ileri, y sol, z yukarı) ve hız (m/s)
	var up_body := Vector3(0, 0, 1)
	var vel_body := Vector3.ZERO
	## Pil (0–1); pilsiz seviyede < 0
	var battery := -1.0
	## Rüzgâr drone'un burnuna göre (x ileri, y sol), m/s; rüzgârsız seviyede gösterilmez
	var wind := Vector2.ZERO
	var windy := false

	func _ready() -> void:
		custom_minimum_size = Vector2(320, 210)

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var bars_h := 0.0
		if battery >= 0.0:
			bars_h += 20.0
		if windy:
			bars_h += 20.0
		var h := size.y - bars_h
		var left := Rect2(0, 18, w * 0.5 - 6, h - 18)
		var comp := Rect2(w * 0.5 + 6, 18, w * 0.5 - 6, h - 18)
		if rays.size() > 1:
			_rangefinder(left)
		else:
			_horizon(left)
		_compass(comp)
		# ------------------------------------------------ alt satırlar
		var bold := UI.bold()
		var y := h + 4
		if battery >= 0.0:
			draw_string(font, Vector2(0, y + 11), "pil", HORIZONTAL_ALIGNMENT_LEFT, 60, 12, UI.MUTED)
			var r := Rect2(60, y + 3, w - 110, 9)
			draw_rect(r, Color("1c2734"))
			var col := UI.GREEN if battery > 0.3 else (UI.CONE if battery > 0.15 else UI.RED)
			draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(battery, 0.0, 1.0), r.size.y)), col)
			draw_string(bold, Vector2(w - 44, y + 12), "%%%d" % int(round(battery * 100)), HORIZONTAL_ALIGNMENT_RIGHT, 44, 12, UI.TEXT)
			y += 20
		if windy:
			draw_string(font, Vector2(0, y + 11), "rüzgâr", HORIZONTAL_ALIGNMENT_LEFT, 60, 12, UI.MUTED)
			var sp := wind.length()
			var ac := Vector2(72, y + 7)
			if sp > 0.05:
				# Rüzgârın estiği yön, burun yukarıdayken
				var dir := Vector2(-wind.y, -wind.x).normalized()
				draw_line(ac - dir * 9, ac + dir * 9, UI.SKY_L, 2.0)
				var nrm := Vector2(-dir.y, dir.x)
				draw_colored_polygon(PackedVector2Array([ac + dir * 12, ac + dir * 5 + nrm * 4, ac + dir * 5 - nrm * 4]), UI.SKY_L)
			draw_string(font, Vector2(90, y + 12), "%s m/s · drone ölçmez, savrulunca anlar" % UI.num(sp), HORIZONTAL_ALIGNMENT_LEFT, w - 90, 12, UI.TEXT2)

	## Yapay ufuk: gökyüzü ve toprak, drone yatınca ufuk döner, burun inince ufuk yukarı kayar
	func _horizon(r: Rect2) -> void:
		var font := UI.font()
		draw_string(font, Vector2(r.position.x, 13), "uçuş bilgisayarı", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 12, UI.MUTED)
		draw_rect(r, Color("0a1017"))
		var c := r.get_center() + Vector2(0, -10)
		var rad := minf(r.size.x * 0.5 - 10, r.size.y * 0.5 - 22)
		var u := up_body.normalized() if up_body.length() > 0.01 else Vector3(0, 0, 1)
		# Sağa yatış: dünyanın yukarısı gövdenin soluna kayar; burun aşağı: yukarısı gövdenin arkasına
		var roll := atan2(u.y, u.z)
		var nose_down := asin(clampf(-u.x, -1.0, 1.0))
		var shift := clampf(nose_down / deg_to_rad(45.0), -1.0, 1.0) * rad
		# Sağa yatınca ufuk ekranda saat yönünün tersine döner; burun inince yukarı kayar
		var along := Vector2(cos(roll), -sin(roll))
		var down := Vector2(sin(roll), cos(roll))
		var hz := c - down * shift
		draw_circle(c, rad, Color("1d4f7a"))
		var poly := PackedVector2Array()
		for k in 96:
			var a := TAU * k / 96.0
			var p := c + Vector2(cos(a), sin(a)) * rad
			if (p - hz).dot(down) >= 0.0:
				poly.append(p)
		var chord := _chord(c, rad, hz, along)
		if poly.size() + chord.size() >= 3:
			draw_colored_polygon(Geometry2D.convex_hull(poly + chord), Color("5a4630"))
		if chord.size() == 2:
			draw_line(chord[0], chord[1], Color("e7edf4"), 1.5)
		draw_arc(c, rad, 0, TAU, 48, Color("2e3d50"), 1.5)
		# Sabit drone simgesi
		draw_line(c + Vector2(-rad * 0.5, 0), c + Vector2(-8, 0), UI.STAR, 3.0)
		draw_line(c + Vector2(8, 0), c + Vector2(rad * 0.5, 0), UI.STAR, 3.0)
		draw_circle(c, 3.0, UI.STAR)
		var tilt := rad_to_deg(acos(clampf(u.z, -1.0, 1.0)))
		draw_string(font, Vector2(r.position.x + 6, r.end.y - 24), "eğim %d° · hız %s m/s" % [int(round(tilt)), UI.num(vel_body.length())], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, 12, UI.TEXT2)
		var climb := vel_body.z
		draw_string(font, Vector2(r.position.x + 6, r.end.y - 8), "%s %s m/s · yüksekliği bilmez" % ["tırmanma" if climb >= 0.0 else "alçalma", UI.num(absf(climb))], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, 11, UI.DIM)

	## Ufuk çizgisinin çemberi kestiği iki nokta (toprak çokgenini kapatmak için)
	func _chord(c: Vector2, rad: float, hz: Vector2, along: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		var d := hz - c
		var b := d.dot(along)
		var cc := d.length_squared() - rad * rad
		var disc := b * b - cc
		if disc >= 0.0:
			var s := sqrt(disc)
			out.append(hz + along * (-b - s))
			out.append(hz + along * (-b + s))
		return out

	## Mesafe sensörü: burnun önündeki yelpaze; çarpan ışın turuncu
	func _rangefinder(r: Rect2) -> void:
		var font := UI.font()
		var n := rays.size() - 1
		draw_string(font, Vector2(r.position.x, 13), "mesafe sensörü · %d ışın · %d m" % [n, int(ray_range)], HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 12, UI.MUTED)
		draw_rect(r, Color("0a1017"))
		var c := Vector2(r.get_center().x, r.end.y - 22)
		var rad := minf(r.size.x * 0.5 - 8, r.size.y - 34)
		var fov := deg_to_rad(fan_deg)
		for q in [0.5, 1.0]:
			draw_arc(c, rad * q, -PI * 0.5 - fov * 0.5, -PI * 0.5 + fov * 0.5, 24, Color("1f2b3a"), 1.0)
		for k in n:
			# Işın 0 sağda (−60°), sonuncusu solda (+60°)
			var a := 0.0 if n == 1 else -fov * 0.5 + fov * k / float(n - 1)
			var dir := Vector2(-sin(a), -cos(a))
			var d := clampf(rays[k], 0.0, 1.0)
			draw_line(c, c + dir * rad, Color("16212c"), 1.0)
			var near := d < 0.35
			var col := Color("fb7a4a") if near else UI.SKY
			draw_line(c, c + dir * rad * d, col, 2.0)
			if d < 0.999:
				draw_circle(c + dir * rad * d, 3.2, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(-6, 5), c + Vector2(6, 5)]), UI.STAR)
		var alt := rays[n] * ray_range
		draw_string(font, Vector2(r.position.x + 6, r.end.y - 6), "yükseklik %s%s m" % ["≥ " if rays[n] >= 0.999 else "", UI.num(alt)], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, 12, UI.TEXT2)

	## Pusula: sıradaki hedefin yönü (burun yukarıda), uzaklığı ve yükseklik farkı
	func _compass(comp: Rect2) -> void:
		var font := UI.font()
		var bold := UI.bold()
		draw_string(font, Vector2(comp.position.x, 13), "pusula · " + target_name, HORIZONTAL_ALIGNMENT_LEFT, comp.size.x, 12, UI.MUTED)
		draw_rect(comp, Color("0a1017"))
		var cc := comp.get_center() + Vector2(-14, -6)
		var cr := minf(comp.size.x - 48, comp.size.y - 34) * 0.5
		draw_arc(cc, cr, 0, TAU, 48, Color("2e3d50"), 1.5)
		for k in 8:
			var a := TAU * k / 8.0
			var p := cc + Vector2(sin(a), -cos(a)) * cr
			draw_line(p, p - (p - cc).normalized() * (6.0 if k % 2 == 0 else 3.0), Color("3b4a5e"), 1.0)
		draw_string(font, cc + Vector2(-20, -cr - 4), "burun", HORIZONTAL_ALIGNMENT_CENTER, 40, 10, UI.DIM)
		if has_second and Vector2(beacon2.x, beacon2.y).length() > 0.05:
			var a2 := atan2(beacon2.y, beacon2.x)
			var d2 := Vector2(-sin(a2), -cos(a2))
			draw_line(cc, cc + d2 * (cr - 10), Color(0.29, 0.87, 0.5, 0.3), 2.0)
		if beacon.size() >= 4:
			var bx := beacon[0]
			var by := beacon[1]
			var bz := beacon[2]
			var dist := beacon[3]
			if Vector2(bx, by).length() > 0.05:
				var ang := atan2(by, bx)
				var dir := Vector2(-sin(ang), -cos(ang))
				var tip := cc + dir * (cr - 6)
				draw_line(cc, tip, UI.GREEN, 3.0)
				var nrm := Vector2(-dir.y, dir.x)
				draw_colored_polygon(PackedVector2Array([tip + dir * 6, tip + nrm * 5, tip - nrm * 5]), UI.GREEN)
			draw_circle(cc, 3.0, UI.TEXT2)
			draw_string(bold, Vector2(comp.position.x + 6, comp.end.y - 8), "%s m" % UI.num(dist), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.TEXT)
			# Yükseklik farkı: sağdaki dikey çubuk
			var bx0 := comp.end.x - 18
			var top := comp.position.y + 10
			var bot := comp.end.y - 26
			var mid := (top + bot) * 0.5
			draw_line(Vector2(bx0, top), Vector2(bx0, bot), Color("2e3d50"), 6.0)
			var dz := clampf(bz / 4.0, -1.0, 1.0) * (bot - top) * 0.5
			draw_line(Vector2(bx0, mid), Vector2(bx0, mid - dz), UI.GREEN if absf(bz) < 0.5 else UI.CONE, 6.0)
			draw_line(Vector2(bx0 - 6, mid), Vector2(bx0 + 6, mid), UI.TEXT2, 1.0)
			var arrow := "▲" if bz > 0.15 else ("▼" if bz < -0.15 else "•")
			draw_string(font, Vector2(comp.end.x - 80, comp.end.y - 8), "%s %s m" % [arrow, UI.num(absf(bz))], HORIZONTAL_ALIGNMENT_RIGHT, 74, 12, UI.TEXT2)


# ------------------------------------------------------------------ garajdaki sensör önizlemesi

## Drone üstten; mesafe sensörünün burnun önündeki yelpazesi (120°) ve menzili. Örnek üç ağaç:
## ışınların onları nasıl gördüğü (huzme 0,35 m kalınlığında).
class SensorPreview extends Control:
	var rays := 0
	var rng := 10.0
	const TREES := [[Vector2(1.2, 6.0), 0.8], [Vector2(-5.5, 9.0), 0.8], [Vector2(6.5, 3.0), 0.8]]
	const BEAM := 0.35
	const FAN := 2.0944

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 200)

	func _hit(dir: Vector2) -> float:
		var best := rng
		for t in TREES:
			var o: Vector2 = t[0]
			var rr: float = t[1] + BEAM
			var along := o.dot(dir)
			if along < -rr:
				continue
			var perp2 := o.length_squared() - along * along
			if perp2 > rr * rr:
				continue
			var hit := along - sqrt(rr * rr - perp2)
			if hit >= 0.0:
				best = minf(best, hit)
		return best

	func _draw() -> void:
		var font := UI.font()
		draw_rect(Rect2(Vector2.ZERO, size), Color("0a1017"))
		var c := Vector2(size.x * 0.5, size.y - 26)
		var scale := (size.y - 60) / 20.0
		for r in [5, 10, 15, 20]:
			draw_arc(c, r * scale, PI, TAU, 40, Color("16212c"), 1.0)
		for t in TREES:
			var p: Vector2 = t[0]
			var q := c + Vector2(p.x, -p.y) * scale
			draw_circle(q, float(t[1]) * scale, Color("2f6b3a"))
			draw_arc(q, float(t[1]) * scale, 0, TAU, 20, Color("4ade80"), 1.0)
		if rays > 0:
			for k in rays:
				var a := 0.0 if rays == 1 else -FAN * 0.5 + FAN * k / float(rays - 1)
				# Çekirdek düzleminde: burun +y, açı soldan pozitif
				var dir := Vector2(-sin(a), cos(a))
				var d := _hit(dir)
				var end := c + Vector2(dir.x, -dir.y) * d * scale
				var near := d < rng * 0.999
				draw_line(c, end, Color(0.98, 0.48, 0.29, 0.95) if near else Color(0.22, 0.74, 0.97, 0.8), 1.6)
				draw_circle(end, 2.5, UI.ORANGE if near else UI.SKY)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(-8, 7), c + Vector2(8, 7)]), UI.STAR)
		draw_string(font, Vector2(8, 16), "üstten görünüş · halkalar 5 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.DIM)
		if rays == 0:
			draw_string(font, Vector2(8, 34), "Sensör kapalı: drone ağaçları göremez", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.MUTED)
