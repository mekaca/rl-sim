extends RefCounted
## Uçak Akademisi'nin çizim bileşenleri: rota haritası (üstten; brifing ve sonuç ekranı), yan kesit
## (irtifa profili: inişte süzülüş yolu, rotada noktaların yüksekliği), turlara göre deneme uçuşları
## grafiği (hedeflere göre yıldız), beynin kararı (gaz, irtifa dümeni, kanatçık, istikamet dümeni ve
## canlı ağ) ve uçağın göstergeleri (birincil uçuş ekranı gibi: yapay ufuk, hız ve irtifa şeritleri,
## dikey hız, pusula, gaz; inişte süzülüş yolu ve pist ekseni sapması).
##
## Rota verisi `NnsimAirfield.route_json` biçiminde ve Godot ekseninde gelir; haritalar üstten bakar:
## Godot (x, y, z) → harita düzlemi (x, −z), yani çekirdeğin (x, y) düzlemi (kuzey yukarıda).

const UI := preload("res://academy/ui.gd")

## Uçuşun bitiş nedenleri (çekirdekteki `plane_end_label` ile aynı)
const END_TEXT := {
	"nose": "burnu yere vurdu", "wing_tip": "kanat ucu yere değdi", "hard_landing": "sert indi",
	"lost": "rotadan uzaklaştı", "off_runway": "pistin dışına çıktı", "timeout": "süre doldu",
	"finished": "rotayı bitirdi", "landed": "piste indi ve durdu", "": "sürüyor",
}
const END_SHORT := {
	"nose": "burun yere", "wing_tip": "kanat ucu yere", "hard_landing": "sert iniş", "lost": "kayboldu",
	"off_runway": "pist dışı", "timeout": "süre doldu", "finished": "bitirdi", "landed": "indi, durdu",
}
## Stall hızı (m/s; fizikteki eğitim uçağı) ve süzülüşteki yaklaşma hızı
const STALL_SPEED := 27.0


static func end_text(id: String) -> String:
	return Yardim.end_text(id)


static func end_color(id: String) -> Color:
	return Yardim.end_color(id)


static func failed(id: String) -> bool:
	return Yardim.failed(id)


## Deneme grafiğinin renk açıklaması
static func legend(rounds: Array) -> Array:
	return load("res://academy/egitim.gd").end_legend(rounds, Yardim, END_SHORT)


static func flat(v) -> Vector2:
	return Yardim.flat(v)


static func stars_of(e: Dictionary, goals: Dictionary, setup: Dictionary) -> int:
	return Yardim.stars_of(e, goals, setup)


## Bir turun deneme uçuşu, sınava o turda girilmiş gibi
static func round_flight(r: Dictionary) -> Dictionary:
	return Yardim.round_flight(r)


static func metric(e: Dictionary, name: String, setup: Dictionary) -> float:
	return Yardim.metric(e, name, setup)


static func designator(heading_rad: float) -> String:
	return Yardim.designator(heading_rad)


## Bir payın yazısı: "%38", çok azsa "<%1"
static func share_text(x: float) -> String:
	return Yardim.share_text(x)


## Ortak yardımcılar (iç sınıflar dış sınıfın statik işlevlerini göremez; bu sınıfı görürler)
class Yardim:
	static func share_text(x: float) -> String:
		return "<%1" if x > 0.0 and x < 0.01 else "%" + str(roundi(x * 100.0))

	static func end_text(id: String) -> String:
		return END_TEXT.get(id, id)

	static func end_color(id: String) -> Color:
		match id:
			"finished", "landed":
				return UI.GREEN
			"timeout":
				return UI.SKY
			"lost":
				return UI.MUTED
			"off_runway":
				return UI.ORANGE
			"hard_landing":
				return UI.CONE
		return UI.RED

	## Kaza ya da başarısızlık (kayboldu, pistten çıktı dahil; çekirdekteki `PlaneEval::failed`)
	static func failed(id: String) -> bool:
		return id in ["nose", "wing_tip", "hard_landing", "lost", "off_runway"]

	## Godot eksenindeki nokta (dizi ya da Vector3) → harita düzlemi (çekirdeğin x, y düzlemi)
	static func flat(v) -> Vector2:
		if v is Vector3:
			return Vector2(v.x, -v.z)
		return Vector2(float(v[0]), -float(v[2]))

	static func v3(a) -> Vector3:
		if a is Vector3:
			return a
		return Vector3(float(a[0]), float(a[1]), float(a[2]))

	## Pistin numarası: pusula yönünün onda biri, iki hane ("09"); 0 → 36
	static func designator(heading_rad: float) -> String:
		var compass := fposmod(90.0 - rad_to_deg(heading_rad), 360.0)
		var n := int(round(compass / 10.0)) % 36
		if n == 0:
			n = 36
		return "%02d" % n

	## Yıldız koşullarındaki ölçü (çekirdekteki `PlaneEval::metric` ile aynı)
	static func metric(e: Dictionary, name: String, setup: Dictionary) -> float:
		var end := String(e.get("end", ""))
		var b := func(x: bool) -> float: return 1.0 if x else 0.0
		match name:
			"survived":
				return b.call(not failed(end))
			"liftoff":
				return b.call(e.get("liftoff_s", null) != null)
			"liftoff_on_runway":
				var la = e.get("liftoff_along", null)
				return b.call(la != null and float(la) <= float(e.get("runway_m", 800.0)))
			"liftoff_time":
				var ls = e.get("liftoff_s", null)
				return float(ls) if ls != null else 999.0
			"waypoints":
				return float(e.get("waypoints", 0))
			"finished":
				return b.call(end == "finished")
			"finish_time":
				return float(e.get("time_s", 0.0)) if end == "finished" else 999.0
			"max_altitude":
				return float(e.get("max_alt", 0.0))
			"landed":
				return b.call(end == "landed")
			"landing_time":
				return float(e.get("time_s", 0.0)) if end == "landed" else 999.0
			"touchdown_sink":
				var s = e.get("touchdown_sink", null)
				return float(s) if s != null else 999.0
			"touchdown_error":
				var ta = e.get("touchdown_along", null)
				var am = e.get("aim_m", null)
				return absf(float(ta) - float(am)) if ta != null and am != null else 999.0
			"centerline":
				var o = e.get("touchdown_offset", null)
				return float(o) if o != null else 999.0
			"planes":
				return float(setup.get("planes", 0))
			"neurons":
				var br: Dictionary = setup.get("brain", {})
				return float(int(br.get("layers", 0)) * int(br.get("neurons", 0)))
			"curriculum":
				return float(setup.get("curriculum", 0.0))
			"start_places":
				return float((setup.get("starts", [1, 0, 0]) as Array).filter(func(x) -> bool: return float(x) > 0.0).size())
			"rounds":
				return float(e.get("rounds_used", 0))
		return 0.0

	## Bir turun deneme uçuşu; `rounds_used` turun kendisi: sınava o turda girilseydi ("en çok N tur"
	## yıldızı sınırdan sonraki denemelerde görünmesin)
	static func round_flight(r: Dictionary) -> Dictionary:
		var out: Dictionary = (r.get("eval", {}) as Dictionary).duplicate()
		out["rounds_used"] = int(r.get("round", 0))
		return out

	## Uçuşun seviyenin hedeflerine göre yıldızı (çekirdekteki `grade_plane` gibi: sırayla)
	static func stars_of(e: Dictionary, goals: Dictionary, setup: Dictionary) -> int:
		var stars := 0
		for conds in goals.get("stars", []):
			var ok := true
			for c in conds:
				var v := metric(e, String(c["metric"]), setup)
				if String(c.get("op", ">=")) == "<=":
					ok = ok and v <= float(c["value"]) + 1e-4
				else:
					ok = ok and v >= float(c["value"]) - 1e-4
			if not ok:
				break
			stars += 1
		return stars

	## Pistin çerçevesi: başı, yönü, sol yanı (Godot ekseninde), uzunluğu, genişliği
	static func runway(route: Dictionary) -> Dictionary:
		var rw: Dictionary = route.get("runway", {})
		var s := v3(rw.get("start", [0, 0, 0]))
		var e := v3(rw.get("end", [800, 0, 0]))
		var d := Vector3(e.x - s.x, 0.0, e.z - s.z)
		d = d.normalized() if d.length() > 0.01 else Vector3(1, 0, 0)
		return {"start": Vector3(s.x, 0.0, s.z), "dir": d, "left": Vector3.UP.cross(d),
			"length": float(rw.get("length", 800.0)), "width": float(rw.get("width", 30.0)),
			"heading": float(rw.get("heading", 0.0))}

	## Planlanan rotanın noktaları (Godot): pist başı, pistin sonu (kalkış), rota noktaları
	## (bitirmek için gereken sayıda, döngüyle), meydan turunda en sonda nişan noktası
	static func planned(route: Dictionary) -> Array:
		var r := runway(route)
		var pts: Array = [r["start"], (r["start"] as Vector3) + (r["dir"] as Vector3) * float(r["length"]) * 0.45]
		var wps: Array = route.get("waypoints", [])
		var need := int(route.get("finish_waypoints", 0))
		if need <= 0:
			need = wps.size()
		for k in need:
			if wps.is_empty():
				break
			pts.append(v3(wps[k % wps.size()]))
		# Meydan turu pistte biter
		if circuit(route):
			pts.append(v3(route["landing"]["aim"]))
		return pts

	## Meydan turu mu: önce rota noktaları, sonra aynı piste iniş
	static func circuit(route: Dictionary) -> bool:
		return bool(route.get("circuit", false)) and route.get("landing", null) is Dictionary


# ------------------------------------------------------------------ rota haritası

## Üstten rota haritası: pist (numaraları ve ekseniyle), rota noktaları (yarıçap, sıra, yükseklik),
## önerilen yol, inişte yaklaşmanın başı ve nişan noktası; uçuş yolları.
class RouteMap extends Control:
	var route: Dictionary = {}
	## [{points: PackedVector3Array (Godot ekseninde), color, end}]
	var trails: Array = []
	var show_heights := true
	var _lo := Vector2.ZERO
	var _hi := Vector2.ONE
	var _sc := 1.0
	var _off := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(220, 180)
		clip_contents = true

	func set_route(r: Dictionary) -> void:
		route = r
		queue_redraw()

	func _fit() -> void:
		var pts: Array = []
		var r := Yardim.runway(route)
		var s: Vector3 = r["start"]
		var d: Vector3 = r["dir"]
		var lf: Vector3 = r["left"]
		var hw := float(r["width"]) * 0.5
		# Pistin iki ucunda numaraların yeri de sığsın
		for a: float in [-95.0, float(r["length"]) + 95.0]:
			for side: float in [-1.0, 1.0]:
				pts.append(Yardim.flat(s + d * a + lf * side * (hw + 20.0)))
		var rad := float(route.get("radius", 40.0))
		for w in route.get("waypoints", []):
			var q := Yardim.flat(w)
			pts.append(q + Vector2(rad + 30, rad + 30))
			pts.append(q - Vector2(rad + 30, rad + 30))
		var ld = route.get("landing", null)
		if ld is Dictionary:
			pts.append(Yardim.flat(ld["start"]) - Vector2(170, 60))
			pts.append(Yardim.flat(ld["start"]) + Vector2(40, 60))
		for t in trails:
			for p in t["points"]:
				pts.append(Yardim.flat(p))
		_lo = Vector2(INF, INF)
		_hi = Vector2(-INF, -INF)
		for p: Vector2 in pts:
			_lo = Vector2(minf(_lo.x, p.x), minf(_lo.y, p.y))
			_hi = Vector2(maxf(_hi.x, p.x), maxf(_hi.y, p.y))
		var ext := (_hi - _lo).max(Vector2(200, 200))
		var mid := (_lo + _hi) * 0.5
		_lo = mid - ext * 0.5
		_hi = mid + ext * 0.5
		var pad := 18.0
		_sc = minf((size.x - 2 * pad) / ext.x, (size.y - 2 * pad - 14) / ext.y)
		_off = Vector2(size.x - ext.x * _sc, size.y - 14 - ext.y * _sc) * 0.5

	func to_screen(p: Vector2) -> Vector2:
		return _off + Vector2(p.x - _lo.x, _hi.y - p.y) * _sc

	func _g(v: Vector3) -> Vector2:
		return to_screen(Yardim.flat(v))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		if route.is_empty():
			return
		_fit()
		var font := UI.font()
		var bold := UI.bold()
		# Izgara: 100 m (büyük haritada 500 m)
		var span := (_hi - _lo).x
		var step := 100.0 if span < 1600.0 else (250.0 if span < 3500.0 else 500.0)
		var gx := ceilf(_lo.x / step) * step
		while gx <= _hi.x:
			draw_line(to_screen(Vector2(gx, _lo.y)), to_screen(Vector2(gx, _hi.y)), Color("0B1528"), 1.0)
			gx += step
		var gy := ceilf(_lo.y / step) * step
		while gy <= _hi.y:
			draw_line(to_screen(Vector2(_lo.x, gy)), to_screen(Vector2(_hi.x, gy)), Color("0B1528"), 1.0)
			gy += step
		var r := Yardim.runway(route)
		var s: Vector3 = r["start"]
		var d: Vector3 = r["dir"]
		var lf: Vector3 = r["left"]
		var L := float(r["length"])
		var hw := float(r["width"]) * 0.5
		var ld = route.get("landing", null)
		# İnişte: uzatılmış pist ekseni ve yaklaşma
		if ld is Dictionary:
			var st := Yardim.v3(ld["start"])
			var aim := Yardim.v3(ld["aim"])
			draw_dashed_line(_g(s - d * 1300.0), _g(s), Color(0.49, 0.83, 0.99, 0.25), 1.0, 6.0)
			draw_dashed_line(_g(st), _g(aim), Color(0.49, 0.83, 0.99, 0.6), 1.5, 8.0)
			if not Yardim.circuit(route):
				var sp := _g(st)
				draw_circle(sp, 4.0, UI.SKY_L)
				draw_string(font, sp + Vector2(-60, -10), "yaklaşmanın başı", HORIZONTAL_ALIGNMENT_CENTER, 120, UI.dz(12), UI.SKY_L)
		# Pist: asfalt, eşik çizgileri, eksen ve numaralar
		var poly := PackedVector2Array([_g(s - d * 10.0 + lf * hw), _g(s + d * L + lf * hw), _g(s + d * L - lf * hw), _g(s - d * 10.0 - lf * hw)])
		draw_colored_polygon(poly, Color("3a434e"))
		draw_polyline(poly + PackedVector2Array([poly[0]]), Color("9CC0E4"), 1.0, true)
		draw_dashed_line(_g(s + d * 40.0), _g(s + d * (L - 40.0)), Color(0.9, 0.92, 0.95, 0.8), 1.0, 5.0)
		var ds := Yardim.designator(float(r["heading"]))
		var de := Yardim.designator(float(r["heading"]) + PI)
		draw_string(bold, _g(s - d * 60.0) + Vector2(-20, 4), ds, HORIZONTAL_ALIGNMENT_CENTER, 40, UI.dz(12), UI.TEXT)
		# Meydan turunda ilk nokta pistin ucuna yakın: numara pistin altına iner
		var at_end := _g(s + d * (L - 40.0)) + Vector2(-20, 18) if Yardim.circuit(route) else _g(s + d * (L + 60.0)) + Vector2(-20, 4)
		draw_string(bold, at_end, de, HORIZONTAL_ALIGNMENT_CENTER, 40, UI.dz(12), UI.TEXT)
		if ld is Dictionary:
			# Nişan noktası
			var aim := _g(Yardim.v3(ld["aim"]))
			var nrm := (_g(s + lf * hw) - _g(s)).normalized()
			draw_line(aim - nrm * maxf(hw * _sc, 6.0), aim + nrm * maxf(hw * _sc, 6.0), UI.ORANGE, 3.0)
			draw_string(font, aim + Vector2(-60, -10 - maxf(hw * _sc, 6.0)), "nişan noktası", HORIZONTAL_ALIGNMENT_CENTER, 120, UI.dz(12), UI.ORANGE_L)
		if not ld is Dictionary or Yardim.circuit(route):
			draw_string(font, _g(s) + Vector2(-60, 18), "kalkış", HORIZONTAL_ALIGNMENT_CENTER, 120, UI.dz(12), UI.MUTED)
		# Önerilen yol: kalkıştan rota noktalarına kesik çizgi
		var plan := Yardim.planned(route)
		if not route.get("waypoints", []).is_empty():
			for i in range(1, plan.size() - 1):
				draw_dashed_line(_g(plan[i]), _g(plan[i + 1]), Color(0.49, 0.83, 0.99, 0.35), 1.5, 8.0)
		# Rota noktaları
		var rad := float(route.get("radius", 40.0))
		var wps: Array = route.get("waypoints", [])
		for k in wps.size():
			var c := _g(Yardim.v3(wps[k]))
			var rr := maxf(rad * _sc, 7.0)
			draw_circle(c, rr, Color(0.22, 0.74, 0.97, 0.18))
			draw_arc(c, rr, 0, TAU, 40, UI.SKY, 2.0)
			var lab := c + Vector2(rr + 10, -rr * 0.4 - 4)
			draw_circle(lab, 9.0, Color("0E2140"))
			draw_string(bold, lab + Vector2(-9, 4), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, 18, UI.dz(12), UI.TEXT)
			if show_heights:
				draw_string(font, lab + Vector2(-30, 21), "%d m" % int(round(float(wps[k][1]))), HORIZONTAL_ALIGNMENT_CENTER, 60, UI.dz(12), UI.MUTED)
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
				if end == "finished" or end == "landed":
					draw_circle(e, 5.0, UI.GREEN)
				elif Yardim.failed(end) and end != "lost":
					draw_line(e + Vector2(-5, -5), e + Vector2(5, 5), UI.RED, 2.5)
					draw_line(e + Vector2(-5, 5), e + Vector2(5, -5), UI.RED, 2.5)
				else:
					draw_circle(e, 4.0, UI.SKY)
		# Kuzey ve ölçek
		var nc := Vector2(size.x - 18, 22)
		draw_colored_polygon(PackedVector2Array([nc + Vector2(0, -10), nc + Vector2(-5, 4), nc + Vector2(5, 4)]), UI.TEXT2)
		draw_string(font, nc + Vector2(-10, 18), "K", HORIZONTAL_ALIGNMENT_CENTER, 20, UI.dz(12), UI.MUTED)
		var bar := step * _sc
		var y := size.y - 6
		draw_line(Vector2(10, y), Vector2(10 + bar, y), UI.MUTED, 2.0)
		draw_string(font, Vector2(16 + bar, y + 4), "%d m" % int(step), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.MUTED)


# ------------------------------------------------------------------ yan kesit

## İrtifa profili (yandan). İnişte: pist başına göre uzaklık ve irtifa; süzülüş yolu, pist ve nişan
## noktası. Rotada (meydan turunda da): planlanan yol boyunca uzaklık ve rota noktalarının yüksekliği.
## Uçuş yolları aynı eksende çizilir.
class Profile extends Control:
	var route: Dictionary = {}
	var trails: Array = []
	var _x0 := 0.0
	var _x1 := 1.0
	var _h := 100.0
	var _r: Dictionary = {}
	var _plot := Rect2()

	func _ready() -> void:
		custom_minimum_size = Vector2(220, 110)
		clip_contents = true

	func set_route(r: Dictionary) -> void:
		route = r
		queue_redraw()

	func _landing() -> bool:
		return route.get("landing", null) is Dictionary and not Yardim.circuit(route)

	## Yolun noktalarını (Godot) kesitin eksenine çevirir: (yatay, irtifa)
	func _project(path) -> PackedVector2Array:
		var out := PackedVector2Array()
		var rest := float(route.get("rest_height", 1.0))
		if _landing():
			var s: Vector3 = _r["start"]
			var d: Vector3 = _r["dir"]
			for p in path:
				var q := Yardim.v3(p)
				out.append(Vector2((q - s).dot(d), q.y - rest))
		else:
			var acc := 0.0
			var prev := Vector3.INF
			for p in path:
				var q := Yardim.v3(p)
				if prev != Vector3.INF:
					acc += Vector2(q.x - prev.x, q.z - prev.z).length()
				prev = q
				out.append(Vector2(acc, q.y - rest))
		return out

	func _fit() -> void:
		_r = Yardim.runway(route)
		var xs: Array = []
		var top := 30.0
		if _landing():
			var ld: Dictionary = route["landing"]
			var st := Yardim.v3(ld["start"])
			var s: Vector3 = _r["start"]
			xs.append((st - s).dot(_r["dir"]) - 60.0)
			xs.append(float(_r["length"]) + 20.0)
			top = maxf(top, st.y * 1.25)
		else:
			var plan := Yardim.planned(route)
			var acc := 0.0
			for i in range(1, plan.size()):
				acc += Vector2((plan[i] as Vector3).x - (plan[i - 1] as Vector3).x, (plan[i] as Vector3).z - (plan[i - 1] as Vector3).z).length()
				top = maxf(top, (plan[i] as Vector3).y + float(route.get("radius", 40.0)) + 20.0)
			xs.append(0.0)
			xs.append(acc + 150.0)
		for t in trails:
			for q in _project(t["points"]):
				xs.append(q.x)
				top = maxf(top, q.y * 1.1)
		_x0 = INF
		_x1 = -INF
		for x in xs:
			_x0 = minf(_x0, float(x))
			_x1 = maxf(_x1, float(x))
		if _x1 - _x0 < 100.0:
			_x1 = _x0 + 100.0
		_h = top
		var gutter := 42.0 + UI.grow * 2.0
		_plot = Rect2(gutter, 8, size.x - gutter - 8, size.y - 26)

	func to_screen(q: Vector2) -> Vector2:
		var u := (q.x - _x0) / (_x1 - _x0)
		var v := clampf(q.y, -2.0, _h * 1.5) / _h
		return Vector2(_plot.position.x + u * _plot.size.x, _plot.end.y - v * _plot.size.y)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		if route.is_empty():
			return
		_fit()
		var font := UI.font()
		# İrtifa ızgarası
		var step := 10.0 if _h < 60.0 else (25.0 if _h < 150.0 else 50.0)
		var a := 0.0
		while a <= _h:
			var y := to_screen(Vector2(_x0, a)).y
			draw_line(Vector2(_plot.position.x, y), Vector2(_plot.end.x, y), Color("0B1528"), 1.0)
			draw_string(font, Vector2(0, y + 4), "%d m" % int(a), HORIZONTAL_ALIGNMENT_RIGHT, _plot.position.x - 4, UI.dz(12), UI.DIM)
			a += step
		# Yer
		var g0 := to_screen(Vector2(_x0, 0))
		var g1 := to_screen(Vector2(_x1, 0))
		draw_line(g0, g1, Color("5a4630"), 2.0)
		if _landing():
			var ld: Dictionary = route["landing"]
			var L := float(_r["length"])
			draw_line(to_screen(Vector2(-10.0, 0)), to_screen(Vector2(L, 0)), Color("9CC0E4"), 5.0)
			var aim_m := float(ld.get("aim_m", 250.0))
			var glide := deg_to_rad(float(ld.get("glide_deg", 3.0)))
			var from := Vector2(_x0, (aim_m - _x0) * tan(glide))
			draw_dashed_line(to_screen(from), to_screen(Vector2(aim_m, 0.0)), Color(0.99, 0.73, 0.45, 0.85), 1.5, 7.0)
			var am := to_screen(Vector2(aim_m, 0.0))
			draw_circle(am, 4.0, UI.ORANGE)
			var half := (_x0 + aim_m) * 0.5
			draw_string(font, to_screen(Vector2(half, (aim_m - half) * tan(glide))) + Vector2(-96, 16), "süzülüş yolu %s°" % UI.num(float(ld.get("glide_deg", 3.0)), 0), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.ORANGE_L)
			draw_string(font, to_screen(Vector2(L * 0.6, 0)) + Vector2(-20, 14), "pist", HORIZONTAL_ALIGNMENT_CENTER, 40, UI.dz(12), UI.MUTED)
		else:
			# Planlanan yol: rota noktalarının yüksekliği (dikey çubuk: varış küresinin çapı)
			var plan := Yardim.planned(route)
			var rad := float(route.get("radius", 40.0))
			var acc := 0.0
			var prev := Vector2(0, 0)
			var down := plan.size() - 1 if Yardim.circuit(route) else -1
			for i in range(1, plan.size()):
				var p: Vector3 = plan[i]
				var q: Vector3 = plan[i - 1]
				acc += Vector2(p.x - q.x, p.z - q.z).length()
				var cur := Vector2(acc, 0.0 if i == 1 else p.y)
				if i == down:
					# Meydan turunun sonu: nişan noktasına süzülüş
					cur.y = 0.0
					draw_dashed_line(to_screen(prev), to_screen(cur), Color(0.99, 0.73, 0.45, 0.85), 1.5, 7.0)
					draw_circle(to_screen(cur), 4.0, UI.ORANGE)
					draw_string(font, to_screen(cur) + Vector2(-34, 14), "iniş", HORIZONTAL_ALIGNMENT_RIGHT, 30, UI.dz(12), UI.ORANGE_L)
				elif i >= 2:
					draw_dashed_line(to_screen(prev), to_screen(cur), Color(0.49, 0.83, 0.99, 0.35), 1.5, 6.0)
					var c := to_screen(cur)
					var top := to_screen(Vector2(acc, p.y + rad))
					var bot := to_screen(Vector2(acc, maxf(p.y - rad, 0.0)))
					draw_line(top, bot, Color(0.22, 0.74, 0.97, 0.5), 6.0)
					draw_circle(c, 4.0, UI.SKY)
					draw_string(font, c + Vector2(6, -6), str(i - 1), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.SKY_L)
				prev = cur
		for t in trails:
			var pts := PackedVector2Array()
			for q in _project(t["points"]):
				pts.append(to_screen(q))
			if pts.size() >= 2:
				draw_polyline(pts, t.get("color", UI.ORANGE), 2.0, true)
		draw_string(font, Vector2(_plot.position.x, size.y - 4), "yandan görünüş" + (" · pist başına uzaklık" if _landing() else " · rota boyunca"), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), UI.DIM)


# ------------------------------------------------------------------ meydan turunda deneyim

## Eğitimde uçaklar turun neresinde: her sütun turun bir parçası (→ 1: birinci noktaya giderken,
## sonuncusu son yaklaşma), her nokta bir uçak (izlenen turuncu). Altındaki yüzde, bu eğitimde o
## parçada geçen uçuş zamanının payı: beyin orayı ne kadar çalıştı?
class LegStrip extends Control:
	## Şimdi her parçadaki uçak sayısı ve eğitimin başından beri o parçada geçen zamanın payı (0–1)
	var counts: Array = []
	var share: Array = []
	## İzlenen uçağın parçası (−1: yok)
	var mine := -1

	func _ready() -> void:
		custom_minimum_size = Vector2(350, 116)

	func _draw() -> void:
		var n := counts.size()
		if n == 0:
			return
		var line := 17.0 + UI.grow
		var base := size.y - 2.0 * line - 4.0
		var cw := size.x / float(n)
		var most := 1
		for c in counts:
			most = maxi(most, int(c))
		# Noktalar sığmazsa sıklaşır (hepsi aynı parçadayken 64 uçak)
		var gap := 7.0
		while gap > 4.0 and ceilf(float(most) / maxi(int((cw - 8.0) / gap), 1)) * gap > base - 4.0:
			gap -= 0.5
		var per := maxi(int((cw - 8.0) / gap), 1)
		for k in n:
			var x := cw * k
			draw_line(Vector2(x + 2.0, base), Vector2(x + cw - 2.0, base), Color(UI.SKY, 0.6), 2.0)
			for i in int(counts[k]):
				var p := Vector2(x + 6.0 + (i % per) * gap, base - 5.0 - (i / per) * gap)
				draw_circle(p, minf(2.8, gap * 0.42), UI.ORANGE if k == mine and i == 0 else UI.SKY)
			var name := "iniş" if k == n - 1 else "→ %d" % (k + 1)
			draw_string(UI.font(), Vector2(x, base + line - 2.0), name, HORIZONTAL_ALIGNMENT_CENTER, cw, UI.dz(14), UI.MUTED)
			if k < share.size():
				draw_string(UI.semi(), Vector2(x, base + 2.0 * line - 1.0), Yardim.share_text(float(share[k])), HORIZONTAL_ALIGNMENT_CENTER, cw, UI.dz(14), Color.WHITE)


# ------------------------------------------------------------------ deneme uçuşları grafiği

## Turlara göre deneme uçuşu: her tur bir çubuk, yüksekliği uçuşun seviyenin hedeflerine göre kaç
## yıldızlık olduğu (yıldızsızlar ince çizgi), rengi nasıl bittiği; ince çizgi eğitimdeki ortalama ödül.
class RoundChart extends Control:
	## PlaneRound sözlükleri (history_json)
	var rounds: Array = []
	var budget := 100
	var goals: Dictionary = {}
	var setup: Dictionary = {}
	var _stars: Array = []
	var _n_cached := -1

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 120)

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var h := size.y
		var left := 58.0 + UI.grow * 3.0
		var bottom := h - 20.0
		var top := 8.0
		if _n_cached != rounds.size():
			_stars.clear()
			for r in rounds:
				_stars.append(Yardim.stars_of(Yardim.round_flight(r), goals, setup))
			_n_cached = rounds.size()
		for g in 4:
			var y := bottom - (bottom - top) * g / 3.0
			draw_line(Vector2(left, y), Vector2(w, y), Color("1D3457"), 1.0)
			draw_string(font, Vector2(0, y + 5), "★".repeat(g) if g > 0 else "0", HORIZONTAL_ALIGNMENT_RIGHT, left - 8, UI.dz(14), UI.STAR if g > 0 else UI.MUTED)
		var n := maxi(budget, rounds.size())
		var slot := (w - left - 4) / float(maxi(n, 1))
		var bw := clampf(slot * 0.72, 1.0, 14.0)
		for i in rounds.size():
			var e: Dictionary = rounds[i].get("eval", {})
			var st := int(_stars[i]) if i < _stars.size() else 0
			var x := left + slot * (i + 0.5)
			var hv := maxf(float(st), 0.12)
			var y := bottom - (bottom - top) * hv / 3.0
			draw_rect(Rect2(x - bw * 0.5, y, bw, maxf(bottom - y, 1.5)), Yardim.end_color(String(e.get("end", ""))))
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
		draw_string(font, Vector2(left, h - 3), "1. tur", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(14), UI.MUTED)
		draw_string(font, Vector2(w - 90, h - 3), "%d. tur" % n, HORIZONTAL_ALIGNMENT_RIGHT, 90, UI.dz(14), UI.MUTED)


# ------------------------------------------------------------------ uçağın göstergeleri

## Birincil uçuş ekranı gibi: ortada yapay ufuk (yunuslama merdiveni, yatış ölçeği), solda hava
## hızı şeridi (stall bölgesi kırmızı), sağda irtifa şeridi (pistin üstünde, m) ve dikey hız, altta
## pusula şeridi (sıradaki hedefin yönü yeşil üçgen) ve gaz. İniş görevinde ufkun sağında süzülüş
## yolu, altında pist ekseni sapması (eflatun eşkenar dörtgen). Değerler `values` sözlüğünde.
class Pfd extends Control:
	## airspeed, altitude, vs (m/s), pitch, roll (derece; sağa yatış +), heading (pusula, derece),
	## engine (0–1), throttle (0–1), on_ground, stalled, target_bearing (burna göre derece, sağ +),
	## target_dist (m), landing, glide_err (m; + süzülüş yolunun üstünde), centerline (m; + solda),
	## aim_dist (m), sink (teker koyma alçalma hızı ya da null)
	var values: Dictionary = {}
	var landing := false

	func _ready() -> void:
		custom_minimum_size = Vector2(380, 236)

	func _v(k: String, d: float = 0.0) -> float:
		var x = values.get(k, d)
		return float(x) if x != null else d

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var foot := 34.0
		var spd := Rect2(0, 0, 58, h - foot)
		var alt := Rect2(w - 112, 0, 62, h - foot)
		var vsi := Rect2(w - 44, 0, 44, h - foot)
		var adi := Rect2(64, 0, alt.position.x - 70, h - foot)
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		_adi(adi)
		_speed(spd)
		_altitude(alt)
		_vsi(vsi)
		_heading(Rect2(adi.position.x, h - foot + 4, adi.size.x, foot - 4))
		_throttle(Rect2(0, h - foot + 4, 58, foot - 4))
		_flags(Rect2(alt.position.x, h - foot + 4, w - alt.position.x, foot - 4))

	# ---- yapay ufuk
	func _adi(r: Rect2) -> void:
		var font := UI.font()
		var pitch := _v("pitch")
		var roll := deg_to_rad(_v("roll"))
		var c := r.get_center()
		var ppd := r.size.y / 50.0
		# Sağa yatınca ufuk ekranda saat yönünün tersine döner; burun kalkınca ufuk aşağı kayar
		var along := Vector2(cos(-roll), sin(-roll))
		var down := Vector2(-along.y, along.x)
		var hz := c + down * pitch * ppd
		var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		draw_colored_polygon(box, Color("2a6496"))
		var big := 4000.0
		var ground := PackedVector2Array([hz - along * big, hz + along * big, hz + along * big + down * big, hz - along * big + down * big])
		for poly in Geometry2D.intersect_polygons(box, ground):
			draw_colored_polygon(poly, Color("6b4a2b"))
		for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([hz - along * big, hz + along * big]), box):
			draw_polyline(line, Color("eef2f6"), 1.5)
		# Yunuslama merdiveni: her 5°, onarlar uzun ve numaralı
		for k in range(-6, 7):
			if k == 0:
				continue
			var deg := k * 5
			var mid := hz - down * deg * ppd
			var half := 26.0 if k % 2 == 0 else 13.0
			var seg := PackedVector2Array([mid - along * half, mid + along * half])
			for line in Geometry2D.intersect_polyline_with_polygon(seg, box):
				draw_polyline(line, Color(0.93, 0.95, 0.97, 0.8), 1.0)
			if k % 2 == 0 and Geometry2D.is_point_in_polygon(mid + along * (half + 12), box):
				draw_string(font, mid + along * (half + 3) + Vector2(0, 4), str(absi(deg)), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), Color(0.93, 0.95, 0.97, 0.85))
		# Yatış ölçeği (üstte) ve gökyüzü göstergesi
		var rc := Vector2(c.x, r.position.y + r.size.y * 0.5 + 4)
		var rr := minf(r.size.x, r.size.y) * 0.5 - 12
		for t in [-60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60]:
			var a := deg_to_rad(float(t)) - PI * 0.5
			var p0 := rc + Vector2(cos(a), sin(a)) * rr
			var p1 := rc + Vector2(cos(a), sin(a)) * (rr - (9.0 if t % 30 == 0 else 5.0))
			draw_line(p0, p1, Color(0.93, 0.95, 0.97, 0.9), 1.5)
		var pa := -roll - PI * 0.5
		var tip := rc + Vector2(cos(pa), sin(pa)) * (rr - 11)
		var dirp := Vector2(cos(pa), sin(pa))
		var nrm := Vector2(-dirp.y, dirp.x)
		draw_colored_polygon(PackedVector2Array([tip, tip - dirp * 9 + nrm * 6, tip - dirp * 9 - nrm * 6]), UI.STAR)
		# Sabit uçak simgesi
		draw_line(c + Vector2(-52, 0), c + Vector2(-16, 0), Color("0A1730"), 6.0)
		draw_line(c + Vector2(16, 0), c + Vector2(52, 0), Color("0A1730"), 6.0)
		draw_line(c + Vector2(-50, 0), c + Vector2(-17, 0), UI.STAR, 3.0)
		draw_line(c + Vector2(17, 0), c + Vector2(50, 0), UI.STAR, 3.0)
		draw_line(c + Vector2(-17, 0), c + Vector2(-17, 7), UI.STAR, 3.0)
		draw_line(c + Vector2(17, 0), c + Vector2(17, 7), UI.STAR, 3.0)
		draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), UI.STAR)
		var bold := UI.bold()
		draw_string(font, r.position + Vector2(6, 14), "yunuslama %s°" % UI.num(_v("pitch"), 0), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), Color(1, 1, 1, 0.85))
		draw_string(font, Vector2(r.end.x - 112, r.position.y + 14), "yatış %s°" % UI.num(absf(_v("roll")), 0) + ("" if absf(_v("roll")) < 0.5 else (" sağa" if _v("roll") > 0.0 else " sola")), HORIZONTAL_ALIGNMENT_RIGHT, 106, UI.dz(12), Color(1, 1, 1, 0.85))
		if landing:
			# Süzülüş yolu (sağda, dikey) ve pist ekseni (altta, yatay): ±20 m ve ±25 m tam ölçek
			var gx := r.end.x - 12
			var gy0 := c.y - r.size.y * 0.32
			var gy1 := c.y + r.size.y * 0.32
			for k in 5:
				var y := lerpf(gy0, gy1, k / 4.0)
				draw_circle(Vector2(gx, y), 2.5 if k != 2 else 0.0, Color(1, 1, 1, 0.8))
			draw_line(Vector2(gx - 7, c.y), Vector2(gx + 7, c.y), Color(1, 1, 1, 0.9), 1.5)
			# Uçak yolun üstündeyse yol (eşkenar dörtgen) aşağıda görünür
			var gd := clampf(_v("glide_err") / 20.0, -1.0, 1.0)
			var gp := Vector2(gx, c.y + gd * (gy1 - gy0) * 0.5)
			draw_colored_polygon(PackedVector2Array([gp + Vector2(0, -7), gp + Vector2(6, 0), gp + Vector2(0, 7), gp + Vector2(-6, 0)]), Color("e879f9"))
			var lyy := r.end.y - 12
			var lx0 := c.x - r.size.x * 0.32
			var lx1 := c.x + r.size.x * 0.32
			for k in 5:
				var x := lerpf(lx0, lx1, k / 4.0)
				draw_circle(Vector2(x, lyy), 2.5 if k != 2 else 0.0, Color(1, 1, 1, 0.8))
			draw_line(Vector2(c.x, lyy - 7), Vector2(c.x, lyy + 7), Color(1, 1, 1, 0.9), 1.5)
			# Uçak eksenin solundaysa eksen sağda görünür
			var ldv := clampf(_v("centerline") / 25.0, -1.0, 1.0)
			var lp := Vector2(c.x + ldv * (lx1 - lx0) * 0.5, lyy)
			draw_colored_polygon(PackedVector2Array([lp + Vector2(0, -7), lp + Vector2(6, 0), lp + Vector2(0, 7), lp + Vector2(-6, 0)]), Color("e879f9"))
		draw_rect(r, Color("2E4A70"), false, 1.0)

	# ---- hız şeridi
	func _speed(r: Rect2) -> void:
		var font := UI.font()
		var v := _v("airspeed")
		var ppm := 4.2
		var c := r.get_center()
		draw_rect(r, Color("0E2140"))
		# Stall bölgesi kırmızı, uçuş bölgesi yeşil
		var y_st := c.y - (STALL_SPEED - v) * ppm
		if y_st > r.position.y:
			draw_rect(Rect2(r.end.x - 6, maxf(y_st, r.position.y), 6, r.end.y - maxf(y_st, r.position.y)), Color("b91c1c"))
		var y_g0 := clampf(c.y - (30.0 - v) * ppm, r.position.y, r.end.y)
		var y_g1 := clampf(c.y - (55.0 - v) * ppm, r.position.y, r.end.y)
		if y_g0 > y_g1:
			draw_rect(Rect2(r.end.x - 6, y_g1, 6, y_g0 - y_g1), Color("16a34a"))
		var k0 := int(floor((v - 30.0) / 5.0)) * 5
		for k in range(k0, k0 + 65, 5):
			if k < 0:
				continue
			var y := c.y - (k - v) * ppm
			if y < r.position.y + 18 or y > r.end.y - 16:
				continue
			draw_line(Vector2(r.end.x - 14, y), Vector2(r.end.x - 6, y), Color(1, 1, 1, 0.7), 1.0)
			if k % 10 == 0 and absf(y - c.y) > 19.0:
				draw_string(font, Vector2(r.position.x + 2, y + 4), str(k), HORIZONTAL_ALIGNMENT_RIGHT, 36, UI.dz(12), Color(1, 1, 1, 0.8))
		var box := Rect2(r.position.x, c.y - 12, r.size.x - 4, 24)
		draw_rect(box, Color("0A1730"))
		draw_rect(box, Color(1, 1, 1, 0.9), false, 1.5)
		draw_string(UI.bold(), Vector2(box.position.x + 2, c.y + 6), str(int(round(v))), HORIZONTAL_ALIGNMENT_RIGHT, box.size.x - 8, UI.dz(16), UI.TEXT)
		draw_string(font, Vector2(r.position.x + 2, r.position.y + 12), "hava hızı", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.fit(font, "hava hızı", 12, r.size.x - 4), UI.MUTED)
		draw_string(font, Vector2(r.position.x + 2, r.end.y - 4), "m/s", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.dz(12), UI.MUTED)

	# ---- irtifa şeridi
	func _altitude(r: Rect2) -> void:
		var font := UI.font()
		var a := _v("altitude")
		var ppm := 1.6
		var c := r.get_center()
		draw_rect(r, Color("0E2140"))
		# Yer (0 m) altı kahverengi
		var yg := c.y + a * ppm
		if yg < r.end.y:
			draw_rect(Rect2(r.position.x, maxf(yg, r.position.y), r.size.x, r.end.y - maxf(yg, r.position.y)), Color("5a4630"))
		var k0 := int(floor((a - 70.0) / 10.0)) * 10
		for k in range(k0, k0 + 150, 10):
			var y := c.y - (k - a) * ppm
			if k < 0 or y < r.position.y + 18 or y > r.end.y - 16:
				continue
			draw_line(Vector2(r.position.x, y), Vector2(r.position.x + 8, y), Color(1, 1, 1, 0.7), 1.0)
			if k % 20 == 0 and absf(y - c.y) > 19.0:
				draw_string(font, Vector2(r.position.x + 10, y + 4), str(k), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, UI.dz(12), Color(1, 1, 1, 0.8))
		var box := Rect2(r.position.x + 4, c.y - 12, r.size.x - 4, 24)
		draw_rect(box, Color("0A1730"))
		draw_rect(box, Color(1, 1, 1, 0.9), false, 1.5)
		draw_string(UI.bold(), Vector2(box.position.x + 4, c.y + 6), str(int(round(a))), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 6, UI.dz(16), UI.TEXT)
		draw_string(font, Vector2(r.position.x + 2, r.position.y + 12), "irtifa", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.dz(12), UI.MUTED)
		draw_string(font, Vector2(r.position.x + 2, r.end.y - 4), "m", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.dz(12), UI.MUTED)

	# ---- dikey hız
	func _vsi(r: Rect2) -> void:
		var font := UI.font()
		var vs := _v("vs")
		var c := r.get_center()
		draw_rect(r, Color("111a24"))
		var half := r.size.y * 0.5 - 24
		for t in [-10.0, -5.0, -2.0, 0.0, 2.0, 5.0, 10.0]:
			var y := c.y - _vs_scale(t) * half
			draw_line(Vector2(r.position.x + 4, y), Vector2(r.position.x + 10, y), Color(1, 1, 1, 0.6), 1.0)
			if absf(t) >= 5.0 or t == 0.0:
				draw_string(font, Vector2(r.position.x + 12, y + 4), str(int(absf(t))), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.dz(12), Color(1, 1, 1, 0.6))
		var yv := c.y - _vs_scale(vs) * half
		draw_line(Vector2(r.position.x + 2, c.y), Vector2(r.position.x + 2, yv), UI.GREEN if vs >= 0.0 else UI.CONE, 4.0)
		draw_line(Vector2(r.position.x + 2, yv), Vector2(r.end.x - 2, yv), UI.TEXT, 2.0)
		draw_string(font, Vector2(r.position.x, r.position.y + 12), "dikey", HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.dz(12), UI.MUTED)
		draw_string(UI.bold(), Vector2(r.position.x, r.end.y - 4), ("+" if vs > 0.05 else "") + UI.num(vs, 1), HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.dz(12), UI.TEXT)

	## Dikey hızın doğrusal olmayan ölçeği: küçük hızlar okunur kalsın (±10 m/s tam ölçek)
	func _vs_scale(x: float) -> float:
		return signf(x) * sqrt(minf(absf(x), 10.0) / 10.0)

	# ---- pusula şeridi
	func _heading(r: Rect2) -> void:
		var font := UI.font()
		var hd := _v("heading")
		var ppd := 2.4
		var c := r.get_center()
		draw_rect(r, Color("0E2140"))
		var names := {0: "K", 90: "D", 180: "G", 270: "B"}
		var k0 := int(floor((hd - 80.0) / 5.0)) * 5
		for k in range(k0, k0 + 165, 5):
			var x := c.x + (k - hd) * ppd
			if x < r.position.x + 4 or x > r.end.x - 4:
				continue
			var kk := posmod(k, 360)
			var big := kk % 10 == 0
			draw_line(Vector2(x, r.position.y), Vector2(x, r.position.y + (7.0 if big else 4.0)), Color(1, 1, 1, 0.7), 1.0)
			if kk % 30 == 0:
				var t: String = names.get(kk, str(kk / 10))
				draw_string(font, Vector2(x - 12, r.position.y + 21), t, HORIZONTAL_ALIGNMENT_CENTER, 24, UI.dz(12), Color(1, 1, 1, 0.85))
		# Sıradaki hedefin yönü
		if values.has("target_bearing"):
			var tb := _v("target_bearing")
			var tx := clampf(c.x + tb * ppd, r.position.x + 6, r.end.x - 6)
			draw_colored_polygon(PackedVector2Array([Vector2(tx, r.position.y + 2), Vector2(tx - 6, r.position.y + 12), Vector2(tx + 6, r.position.y + 12)]), UI.GREEN)
		var box := Rect2(c.x - 22, r.position.y - 2, 44, 18)
		draw_rect(box, Color("0A1730"))
		draw_rect(box, Color(1, 1, 1, 0.9), false, 1.2)
		draw_string(UI.bold(), Vector2(box.position.x, box.position.y + 14), "%03d°" % (int(round(hd)) % 360), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, UI.dz(12), UI.TEXT)

	# ---- gaz
	func _throttle(r: Rect2) -> void:
		var font := UI.font()
		var raw := _v("engine")
		var e := clampf(raw, 0.0, 1.0)
		var wd := r.size.x - 4.0
		draw_string(font, Vector2(r.position.x, r.position.y + 10), "motor %", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fit(font, "motor %", 12, wd), UI.MUTED)
		# Değer çubuğun sağında; bilinmiyorsa (Hızlı ileride kayıttan tekrar) "—"
		var fs := UI.dz(12)
		var nw := UI.bold().get_string_size("100", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(UI.bold(), Vector2(r.position.x, r.position.y + 25), "—" if raw < 0.0 else str(int(round(e * 100))), HORIZONTAL_ALIGNMENT_RIGHT, wd, fs, UI.TEXT)
		var bar := Rect2(r.position.x, r.position.y + 16, wd - nw - 4.0, 8)
		draw_rect(bar, Color("0E2140"))
		if raw >= 0.0:
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * e, bar.size.y)), UI.ORANGE)

	# ---- durum
	func _flags(r: Rect2) -> void:
		var font := UI.font()
		var bold := UI.bold()
		var y := r.position.y + 11
		if bool(values.get("stalled", false)):
			draw_rect(Rect2(r.position.x, r.position.y, 54, 16), Color("7f1d1d"))
			draw_string(bold, Vector2(r.position.x, y + 1), "STALL", HORIZONTAL_ALIGNMENT_CENTER, 54, UI.dz(12), Color("fecaca"))
		elif bool(values.get("on_ground", false)):
			draw_rect(Rect2(r.position.x, r.position.y, 54, 16), Color("0E2140"))
			draw_string(bold, Vector2(r.position.x, y + 1), "YERDE", HORIZONTAL_ALIGNMENT_CENTER, 54, UI.dz(12), UI.TEXT2)
		var td = values.get("sink", null)
		if td != null:
			draw_string(font, Vector2(r.position.x, r.end.y), "teker koyma %s m/s" % UI.num(float(td), 1), HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.fit(font, "teker koyma 0,0 m/s", 12, r.size.x), UI.GREEN if float(td) <= 2.0 else UI.CONE)
		elif values.has("target_dist"):
			draw_string(font, Vector2(r.position.x + 58, y), "%s m" % _dist_text(_v("target_dist")), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 58, UI.dz(12), UI.TEXT2)
			draw_string(font, Vector2(r.position.x, r.end.y), String(values.get("target_name", "hedefe")), HORIZONTAL_ALIGNMENT_LEFT, r.size.x, UI.dz(12), UI.MUTED)

	func _dist_text(d: float) -> String:
		return str(int(round(d))) if d < 10000.0 else ">10000"
