extends RefCounted
## Robot Laboratuvarı'nın çizim bileşenleri: turlara göre deneme yürüyüşleri grafiği (hedeflere göre
## yıldız), beynin kararı (8 eklemin hedef açısı: her bacakta kalça ve diz; altında canlı ağ),
## robotun göstergeleri (hız, gövde yüksekliği, diklik göstergesi, motor gücü, dört ayağın teması),
## laboratuvarın üstten haritası (yürüyüş alanı, metre çizgileri, hedef çizgileri, yürüyüş yolları)
## ve robotun yandan şeması (eklemler, sensörler).
##
## Eksenler Godot'taki gibi (çekirdekle aynı): x ileri, y yukarı, z robotun sağı. Üstten haritada x
## sağa, z aşağı doğru çizilir (sağa bakan robotun sağı ekranın altı).

const UI := preload("res://academy/ui.gd")

## Bitiş nedenleri (çekirdekteki `robot_end_label` ile aynı)
const END_TEXT := {"fallen": "düştü", "timeout": "süre doldu, ayakta", "": "sürüyor"}
## Bacakların adları (pozdaki ve eylemdeki sırayla)
const LEGS := ["Sağ ön", "Sol ön", "Sağ arka", "Sol arka"]
## Varsayılan duruşta gövde yüksekliği ve düşme sınırı (m)
const STAND_H := 0.42
const FALL_H := 0.2


static func end_text(id: String) -> String:
	return Yardim.end_text(id)


static func stars_of(e: Dictionary, goals: Dictionary, setup: Dictionary) -> int:
	return Yardim.stars_of(e, goals, setup)


static func metric(e: Dictionary, name: String, setup: Dictionary) -> float:
	return Yardim.metric(e, name, setup)


## Hedeflerdeki yol eşikleri (m), küçükten büyüğe: [[yıldız, m], …]
static func distance_goals(goals: Dictionary) -> Array:
	return Yardim.distance_goals(goals)


## Ortak yardımcılar (iç sınıflar dış sınıfın statik işlevlerini göremez; bu sınıfı görürler)
class Yardim:
	static func end_text(id: String) -> String:
		return END_TEXT.get(id, id)

	## Yürüyüşün rengi: düştüyse kırmızı, ayakta yürüdüyse yeşil, yerinde durduysa mavi
	static func walk_color(e: Dictionary) -> Color:
		if String(e.get("end", "")) == "fallen":
			return UI.RED
		if float(e.get("distance", 0.0)) >= 1.0:
			return UI.GREEN
		return UI.SKY

	## Yıldız koşullarındaki ölçü (çekirdekteki `RobotEval::metric` ile aynı)
	static func metric(e: Dictionary, name: String, setup: Dictionary) -> float:
		var b := func(x: bool) -> float: return 1.0 if x else 0.0
		match name:
			"survived":
				return b.call(String(e.get("end", "")) != "fallen")
			"distance":
				return float(e.get("distance", 0.0))
			"mean_height":
				return float(e.get("mean_height", 0.0))
			"min_height":
				return float(e.get("min_height", 0.0))
			"energy_per_m":
				return float(e.get("energy_per_m", 999.0)) if float(e.get("distance", 0.0)) > 0.5 else 999.0
			"speed":
				return float(e.get("speed", 0.0))
			"drift":
				return absf(float(e.get("drift", 0.0)))
			"planks":
				return float(e.get("planks", 0))
			"pushes":
				return float(e.get("pushes", 0))
			"time":
				return float(e.get("time_s", 0.0))
			"robots":
				return float(setup.get("robots", 0))
			"neurons":
				var br: Dictionary = setup.get("brain", {})
				return float(int(br.get("layers", 0)) * int(br.get("neurons", 0)))
		return 0.0

	## Yürüyüşün seviyenin hedeflerine göre yıldızı (sırayla kazanılır)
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

	static func distance_goals(goals: Dictionary) -> Array:
		var out: Array = []
		var stars: Array = goals.get("stars", [])
		for k in stars.size():
			for c in stars[k]:
				if String(c.get("metric", "")) == "distance" and String(c.get("op", ">=")) == ">=":
					out.append([k + 1, float(c["value"])])
		return out

	## Pozdan bir gövdenin dönüşümü: `k` gövdenin ilk sayısı ([x, y, z, qx, qy, qz, qw])
	static func body_tf(p: PackedFloat32Array, k: int) -> Transform3D:
		var q := Quaternion(p[k + 3], p[k + 4], p[k + 5], p[k + 6])
		if q.length_squared() < 1e-8:
			q = Quaternion.IDENTITY
		return Transform3D(Basis(q.normalized()), Vector3(p[k], p[k + 1], p[k + 2]))

	## Pozdan eklem açılarının varsayılan duruştan sapması (rad; sıra: her bacakta kalça, diz)
	static func joint_offsets(p: PackedFloat32Array, base: int) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		out.resize(8)
		var torso := Quaternion(p[base + 3], p[base + 4], p[base + 5], p[base + 6]).normalized()
		for leg in 4:
			var kt := base + 7 + leg * 14
			var ks := kt + 7
			var thigh := Quaternion(p[kt + 3], p[kt + 4], p[kt + 5], p[kt + 6]).normalized()
			var shin := Quaternion(p[ks + 3], p[ks + 4], p[ks + 5], p[ks + 6]).normalized()
			var rh := torso.inverse() * thigh
			var rk := thigh.inverse() * shin
			out[leg * 2] = wrapf(2.0 * atan2(rh.z, rh.w), -PI, PI) + 0.4
			out[leg * 2 + 1] = wrapf(2.0 * atan2(rk.z, rk.w), -PI, PI) - 0.8
		return out

	## Ayak temasının kestirimi (Hızlı ileride kayıttan): baldırın alt ucu yere değiyor mu
	static func feet_from_pose(p: PackedFloat32Array, base: int, ground: float = 0.0) -> Array:
		var out: Array = []
		for leg in 4:
			var ks := base + 14 + leg * 14
			var tf := body_tf(p, ks)
			var foot := tf.origin - tf.basis.y.normalized() * 0.09
			out.append(foot.y < ground + 0.025 + 0.012)
		return out


# ------------------------------------------------------------------ deneme yürüyüşleri grafiği

## Turlara göre deneme yürüyüşü: her tur bir çubuk, yüksekliği yürüyüşün seviyenin hedeflerine göre
## kaç yıldızlık olduğu (yıldızsızlar ince çizgi), rengi nasıl bittiği (yürüdü yeşil, düştü kırmızı,
## yerinde durdu mavi); ince çizgi eğitimdeki ortalama ödül.
class RoundChart extends Control:
	## RobotRound sözlükleri (history_json)
	var rounds: Array = []
	var budget := 200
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
		var left := 30.0
		var bottom := h - 16.0
		var top := 8.0
		if _n_cached != rounds.size():
			_stars.clear()
			for r in rounds:
				_stars.append(Yardim.stars_of(r.get("eval", {}), goals, setup))
			_n_cached = rounds.size()
		for g in 4:
			var y := bottom - (bottom - top) * g / 3.0
			draw_line(Vector2(left, y), Vector2(w, y), Color("1D3457"), 1.0)
			draw_string(font, Vector2(0, y + 4), "★".repeat(g) if g > 0 else "0", HORIZONTAL_ALIGNMENT_RIGHT, left - 5, 10, UI.STAR if g > 0 else UI.DIM)
		var n := maxi(budget, rounds.size())
		var slot := (w - left - 4) / float(maxi(n, 1))
		var bw := clampf(slot * 0.72, 1.0, 14.0)
		for i in rounds.size():
			var e: Dictionary = rounds[i].get("eval", {})
			var st := int(_stars[i]) if i < _stars.size() else 0
			var x := left + slot * (i + 0.5)
			var hv := maxf(float(st), 0.12)
			var y := bottom - (bottom - top) * hv / 3.0
			draw_rect(Rect2(x - bw * 0.5, y, bw, maxf(bottom - y, 1.5)), Yardim.walk_color(e))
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

## Beynin kararı: her bacağın kalça ve diz motorunun hedef açısı (−1…1, varsayılan duruştan sapma;
## kalça +1 bacağı ileri, diz +1 bacağı büker), altında canlı ağ. `recorded` doğruysa çubuklar beynin
## kararı değil, kayıttaki eklem açılarıdır (Hızlı ileride).
class RobotBrain extends Control:
	var action := PackedFloat32Array()
	var layers := PackedInt32Array()
	var acts := PackedFloat32Array()
	var recorded := false

	func _ready() -> void:
		custom_minimum_size = Vector2(300, 220)

	func _bar(r: Rect2, v: float) -> void:
		draw_rect(r, Color("0E2140"))
		var mid := r.position.x + r.size.x * 0.5
		var x1 := mid + clampf(v, -1.0, 1.0) * r.size.x * 0.5
		var col := UI.ORANGE if v >= 0.0 else UI.SKY
		if recorded:
			col = col.lerp(UI.TEXT2, 0.35)
		draw_rect(Rect2(minf(mid, x1), r.position.y, absf(x1 - mid), r.size.y), col)
		draw_line(Vector2(mid, r.position.y - 2), Vector2(mid, r.end.y + 2), UI.TEXT2, 1.0)

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var lw := 64.0
		var gap := 14.0
		var bw := (w - lw - gap) * 0.5
		var a := action if action.size() >= 8 else PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
		draw_string(font, Vector2(lw, 10), "kalça: geri ↔ ileri", HORIZONTAL_ALIGNMENT_CENTER, bw, 10, UI.DIM)
		draw_string(font, Vector2(lw + bw + gap, 10), "diz: uzat ↔ bük", HORIZONTAL_ALIGNMENT_CENTER, bw, 10, UI.DIM)
		for leg in 4:
			var y := 18.0 + leg * 21.0
			draw_string(font, Vector2(0, y + 11), String(LEGS[leg]), HORIZONTAL_ALIGNMENT_LEFT, lw, 12, UI.MUTED)
			_bar(Rect2(lw, y + 2, bw, 10), a[leg * 2])
			_bar(Rect2(lw + bw + gap, y + 2, bw, 10), a[leg * 2 + 1])
		var top := 108.0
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
			var shown := mini(layers[l], 26)
			var col := []
			for i in shown:
				col.append(Vector2(10.0 + (w - 20.0) * l / float(nl - 1), top + h * (i + 0.5) / float(shown)))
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
				var rad := 3.2 if l > 0 else 2.4
				draw_circle(p, rad + 0.8, Color("0A1730"))
				draw_circle(p, rad, c)


# ------------------------------------------------------------------ robotun göstergeleri

## Robotun göstergeleri: solda diklik göstergesi (yapay ufuk gibi: öne ya da arkaya eğilince ufuk
## kayar, yana yatınca döner; ortadaki robot simgesi sabit), ortada hız, gövde yüksekliği (düşme
## sınırı kırmızı) ve motor gücü, sağda dört ayağın teması (üstten; yere değen ayak yeşil).
class Gauges extends Control:
	## speed (m/s), height (m), upright (0–1), pitch, roll (derece; burun yukarı +, sağa yatış +),
	## power (W; < 0 bilinmiyor), feet (4 doğru/yanlış ya da boş), down, alive, distance (m),
	## time (sn), drift (m), max_power (W)
	var values: Dictionary = {}

	func _ready() -> void:
		custom_minimum_size = Vector2(380, 190)

	func _v(k: String, d: float = 0.0) -> float:
		var x = values.get(k, d)
		return float(x) if x != null else d

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		var att := minf(h - 52.0, 146.0)
		_attitude(Rect2(8, 6, att, att))
		var mx := att + 24.0
		var fw := 128.0
		_numbers(Rect2(mx, 6, w - mx - fw - 14, h - 34))
		_feet(Rect2(w - fw - 4, 6, fw, h - 34))
		var font := UI.font()
		var line := "yol %s m · %s sn · yana %s m" % [UI.num(_v("distance"), 2), UI.num(_v("time"), 1), UI.num(_v("drift"), 2)]
		draw_string(font, Vector2(8, h - 4), line, HORIZONTAL_ALIGNMENT_LEFT, w - fw - 20, 12, UI.TEXT2)

	func _attitude(r: Rect2) -> void:
		var font := UI.font()
		var c := r.get_center()
		var rad := r.size.x * 0.5 - 2.0
		var pitch := _v("pitch")
		var roll := deg_to_rad(_v("roll"))
		# Daire içinde gökyüzü ve zemin: burun kalkınca ufuk aşağı kayar, sağa yatınca ufuk döner
		draw_circle(c, rad, Color("2a6496"))
		var along := Vector2(cos(-roll), sin(-roll))
		var down := Vector2(-along.y, along.x)
		var ppd := rad / 45.0
		var hz := c + down * clampf(pitch, -60.0, 60.0) * ppd
		var circle := PackedVector2Array()
		for k in 48:
			var a := TAU * k / 48.0
			circle.append(c + Vector2(cos(a), sin(a)) * rad)
		var big := 400.0
		var ground := PackedVector2Array([hz - along * big, hz + along * big, hz + along * big + down * big, hz - along * big + down * big])
		for poly in Geometry2D.intersect_polygons(circle, ground):
			draw_colored_polygon(poly, Color("6b4a2b"))
		for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([hz - along * big, hz + along * big]), circle):
			draw_polyline(seg, Color("eef2f6"), 1.5)
		# Eğim çizgileri: her 15°
		for k: int in [-2, -1, 1, 2]:
			var mid := hz - down * float(k) * 15.0 * ppd
			var half := 14.0 if absi(k) == 2 else 9.0
			for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([mid - along * half, mid + along * half]), circle):
				draw_polyline(seg, Color(0.93, 0.95, 0.97, 0.7), 1.0)
		draw_arc(c, rad, 0, TAU, 48, Color("2E4A70"), 2.0)
		# Sabit robot simgesi (arkadan): gövde ve dört bacağın izi
		var body := Color("0A1730")
		draw_rect(Rect2(c + Vector2(-24, -5), Vector2(48, 10)), body)
		draw_rect(Rect2(c + Vector2(-22, -3), Vector2(44, 6)), UI.STAR)
		for sx in [-18.0, 18.0]:
			draw_line(c + Vector2(sx, 3), c + Vector2(sx, 15), body, 5.0)
			draw_line(c + Vector2(sx, 3), c + Vector2(sx, 14), UI.STAR, 2.5)
		var up := clampf(_v("upright", 1.0), -1.0, 1.0)
		var tilt := rad_to_deg(acos(up))
		var col := UI.GREEN if tilt < 25.0 else (UI.CONE if tilt < 55.0 else UI.RED)
		draw_string(UI.bold(), Vector2(r.position.x, r.end.y + 16), "eğim %s°" % UI.num(tilt, 0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, col)
		draw_string(font, Vector2(r.position.x + 4, r.position.y + 12), "diklik", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.8))

	func _numbers(r: Rect2) -> void:
		var font := UI.font()
		var bold := UI.bold()
		var x := r.position.x
		var bw := r.size.x
		# Hız
		var spd := _v("speed")
		draw_string(font, Vector2(x, r.position.y + 11), "ileri hız", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		draw_string(bold, Vector2(x, r.position.y + 36), UI.num(spd, 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.TEXT)
		draw_string(font, Vector2(x + 66, r.position.y + 36), "m/s", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.MUTED)
		var sb := Rect2(x, r.position.y + 42, bw, 6)
		draw_rect(sb, Color("0E2140"))
		var mid := sb.position.x + sb.size.x * 0.25
		var sx := mid + clampf(spd / 1.5, -0.33, 1.0) * sb.size.x * 0.75
		draw_rect(Rect2(minf(mid, sx), sb.position.y, absf(sx - mid), sb.size.y), UI.ORANGE if spd >= 0.0 else UI.SKY)
		draw_line(Vector2(mid, sb.position.y - 2), Vector2(mid, sb.end.y + 2), UI.TEXT2, 1.0)
		# Gövde yüksekliği: 0–0,5 m, düşme sınırı 0,2 m
		var hgt := _v("height")
		var y0 := r.position.y + 66
		draw_string(font, Vector2(x, y0), "gövde yüksekliği", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		draw_string(bold, Vector2(x + bw - 70, y0), "%s m" % UI.num(hgt, 2), HORIZONTAL_ALIGNMENT_RIGHT, 70, 13, UI.RED if hgt < FALL_H else UI.TEXT)
		var hb := Rect2(x, y0 + 6, bw, 6)
		draw_rect(hb, Color("0E2140"))
		var hx := hb.position.x + hb.size.x * clampf(hgt / 0.5, 0.0, 1.0)
		draw_rect(Rect2(hb.position, Vector2(hx - hb.position.x, hb.size.y)), UI.RED if hgt < FALL_H else (UI.CONE if hgt < 0.3 else UI.GREEN))
		var fx := hb.position.x + hb.size.x * FALL_H / 0.5
		draw_line(Vector2(fx, hb.position.y - 3), Vector2(fx, hb.end.y + 3), UI.RED, 2.0)
		var stx := hb.position.x + hb.size.x * STAND_H / 0.5
		draw_line(Vector2(stx, hb.position.y - 3), Vector2(stx, hb.end.y + 3), UI.TEXT2, 1.0)
		draw_string(font, Vector2(fx - 30, hb.end.y + 12), "düşme", HORIZONTAL_ALIGNMENT_CENTER, 60, 9, UI.RED)
		draw_string(font, Vector2(stx - 30, hb.end.y + 12), "ayakta", HORIZONTAL_ALIGNMENT_CENTER, 60, 9, UI.DIM)
		# Motor gücü
		var y1 := y0 + 42
		var pw := _v("power", -1.0)
		draw_string(font, Vector2(x, y1), "motor gücü", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		var pb := Rect2(x, y1 + 6, bw, 6)
		draw_rect(pb, Color("0E2140"))
		if pw < 0.0:
			draw_string(bold, Vector2(x + bw - 90, y1), "—", HORIZONTAL_ALIGNMENT_RIGHT, 90, 13, UI.TEXT)
		else:
			var top := maxf(_v("max_power", 400.0), 50.0)
			draw_string(bold, Vector2(x + bw - 90, y1), "%d W" % int(round(pw)), HORIZONTAL_ALIGNMENT_RIGHT, 90, 13, UI.TEXT)
			draw_rect(Rect2(pb.position, Vector2(pb.size.x * clampf(pw / top, 0.0, 1.0), pb.size.y)), UI.ORANGE)
		if bool(values.get("down", false)):
			draw_rect(Rect2(x, r.end.y - 2, 70, 16), Color("7f1d1d"))
			draw_string(bold, Vector2(x, r.end.y + 10), "YERDE", HORIZONTAL_ALIGNMENT_CENTER, 70, 11, Color("fecaca"))

	func _feet(r: Rect2) -> void:
		var font := UI.font()
		draw_string(font, Vector2(r.position.x, r.position.y + 11), "ayaklar", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		# Üstten: ileri yukarıda; robotun sağı ekranın sağında (yukarı doğru bakan robot)
		var c := r.get_center() + Vector2(0, 8)
		var bw := 30.0
		var bh := 62.0
		draw_rect(Rect2(c - Vector2(bw, bh) * 0.5, Vector2(bw, bh)), Color("0E2140"))
		draw_rect(Rect2(c - Vector2(bw, bh) * 0.5, Vector2(bw, bh)), Color("2E4A70"), false, 1.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -bh * 0.5 - 8), c + Vector2(-6, -bh * 0.5 - 1), c + Vector2(6, -bh * 0.5 - 1)]), UI.TEXT2)
		var feet: Array = values.get("feet", [])
		# Sıra: sağ ön, sol ön, sağ arka, sol arka
		var at := [Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
		var names := ["sağ ön", "sol ön", "sağ arka", "sol arka"]
		for k in 4:
			var p := c + Vector2(at[k].x * (bw * 0.5 + 12), at[k].y * (bh * 0.5 - 8))
			var known := feet.size() == 4
			var on := known and bool(feet[k])
			draw_circle(p, 9.0, Color("0A1730"))
			draw_circle(p, 7.5, UI.GREEN if on else (Color("2E4A70") if known else Color("0E2140")))
			# Adlar dairelerin altında (sağdakiler sağa, soldakiler sola yaslı)
			var right: bool = at[k].x > 0.0
			draw_string(font, Vector2(p.x - (0.0 if right else 44.0) - (6.0 if right else -6.0), p.y + 21), names[k], HORIZONTAL_ALIGNMENT_LEFT if right else HORIZONTAL_ALIGNMENT_RIGHT, 44, 9, UI.DIM)
		if feet.size() == 4:
			var n := 0
			for f in feet:
				n += 1 if bool(f) else 0
			draw_string(font, Vector2(r.position.x, r.end.y + 12), "%d ayak yerde" % n, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, UI.TEXT2)


# ------------------------------------------------------------------ laboratuvarın üstten haritası

## Üstten laboratuvar: yürüyüş alanı (x ileri, sağa doğru), başlangıç çizgisi, metre çizgileri,
## hedeflerin yol eşikleri (yıldızlı çizgiler), tahtalar, başlangıçtaki robot; yürüyüş yolları.
class LabMap extends Control:
	var goals: Dictionary = {}
	## [{points: PackedVector3Array, color, end}]
	var trails: Array = []
	## Tahtalar: [x, derinlik, yükseklik]
	var planks: Array = []
	var _x0 := -2.0
	var _x1 := 14.0
	var _z := 3.0
	var _sc := 20.0
	var _off := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 140)
		clip_contents = true

	func _fit() -> void:
		var far := 6.0
		for g in Yardim.distance_goals(goals):
			far = maxf(far, float(g[1]) + 2.0)
		_z = 2.0
		for t in trails:
			for p in t["points"]:
				var q: Vector3 = p
				far = maxf(far, q.x + 1.0)
				_z = maxf(_z, absf(q.z) + 0.8)
		_x0 = -1.5
		_x1 = ceilf(far)
		var ext := Vector2(_x1 - _x0, 2.0 * _z)
		var pad := 14.0
		# Üstte hedef etiketlerine, altta metre yazılarına ve nota yer
		var top_room := 24.0
		var bottom_room := 40.0
		var avail := size.y - top_room - bottom_room
		_sc = minf((size.x - 2 * pad) / ext.x, avail / ext.y)
		_off = Vector2((size.x - ext.x * _sc) * 0.5, top_room + (avail - ext.y * _sc) * 0.5)

	func to_screen(x: float, z: float) -> Vector2:
		return _off + Vector2(x - _x0, z + _z) * _sc

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		_fit()
		var font := UI.font()
		var bold := UI.bold()
		# Zemin ve metre çizgileri
		draw_rect(Rect2(to_screen(_x0, -_z), Vector2(_x1 - _x0, 2.0 * _z) * _sc), Color("141d27"))
		# Metre yazıları birbirine değmesin: aralık en az 44 birim olacak kadar seyrek (1, 2, 5, 10 m)
		var step := 10
		for cand in [1, 2, 5, 10]:
			if cand * _sc >= 44.0:
				step = cand
				break
		var m := 0
		while m <= int(_x1):
			var a := to_screen(m, -_z)
			var b := to_screen(m, _z)
			draw_line(a, b, Color("1D3457") if m % 5 != 0 else Color("2E4A70"), 1.0)
			if m % step == 0 and m > 0:
				draw_string(font, b + Vector2(-22, 15), "%d m" % m, HORIZONTAL_ALIGNMENT_CENTER, 44, 14, UI.MUTED)
			m += 1
		# Tahtalar
		for p in planks:
			var px := float(p[0])
			var pd := float(p[1])
			draw_rect(Rect2(to_screen(px, -_z), Vector2(pd, 2.0 * _z) * _sc), Color(0.55, 0.4, 0.25, 0.7))
		# Başlangıç çizgisi
		draw_line(to_screen(0, -_z), to_screen(0, _z), UI.TEXT, 2.0)
		draw_string(font, to_screen(0, -_z) + Vector2(-40, -4), "başlangıç", HORIZONTAL_ALIGNMENT_CENTER, 80, 14, UI.TEXT2)
		# Hedefler: yol eşikleri
		# Aynı uzaklıktaki hedefler tek etikette: "★★ / ★★★ · 8 m" (üst üste yazılmasın)
		var by_x := {}
		var order: Array = []
		for g in Yardim.distance_goals(goals):
			var key := snappedf(float(g[1]), 0.01)
			if not by_x.has(key):
				by_x[key] = []
				order.append(key)
			by_x[key].append("★".repeat(int(g[0])))
		for gx in order:
			var col := Color(UI.STAR.r, UI.STAR.g, UI.STAR.b, 0.8)
			draw_dashed_line(to_screen(gx, -_z), to_screen(gx, _z), col, 2.0, 6.0)
			var txt := " / ".join(PackedStringArray(by_x[gx])) + " · %s m" % UI.num(gx, 0)
			draw_string(bold, to_screen(gx, -_z) + Vector2(-70, -4), txt, HORIZONTAL_ALIGNMENT_CENTER, 140, 14, UI.STAR)
		# Başlangıçtaki robot (üstten: gövde 0,5 × 0,24 m)
		var r0 := to_screen(-0.25, -0.12)
		draw_rect(Rect2(r0, Vector2(0.5, 0.24) * _sc), UI.ORANGE)
		draw_colored_polygon(PackedVector2Array([to_screen(0.45, 0), to_screen(0.3, -0.1), to_screen(0.3, 0.1)]), UI.ORANGE_L)
		# Yürüyüş yolları
		for t in trails:
			var pts := PackedVector2Array()
			for p in t["points"]:
				var q: Vector3 = p
				pts.append(to_screen(q.x, q.z))
			if pts.size() >= 2:
				draw_polyline(pts, t.get("color", UI.ORANGE), 2.0, true)
			if pts.size() >= 1:
				var e := pts[pts.size() - 1]
				if String(t.get("end", "")) == "fallen":
					draw_line(e + Vector2(-5, -5), e + Vector2(5, 5), UI.RED, 2.5)
					draw_line(e + Vector2(-5, 5), e + Vector2(5, -5), UI.RED, 2.5)
				else:
					draw_circle(e, 4.5, UI.GREEN)
		draw_string(font, Vector2(8, size.y - 4), "üstten · robot sağa doğru yürür", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.MUTED)


# ------------------------------------------------------------------ robotun yandan şeması

## Robot yandan (önü sağda): gövde, kalça ve diz motorları, IMU, gövde yüksekliği. `imu` ve
## `joint_speed`: sensör açık mı; `torque`: motorların en büyük torku (Nm).
class RobotDiagram extends Control:
	var imu := true
	var joint_speed := true
	var torque := 25.0

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 150)

	func _draw() -> void:
		var font := UI.font()
		var bold := UI.bold()
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		var ground := h - 20.0
		var sc := minf((w - 150.0) / 0.62, (h - 56.0) / 0.48)
		var ox := 70.0 + 0.31 * sc
		var p := func(x: float, y: float) -> Vector2: return Vector2(ox + x * sc, ground - y * sc)
		draw_line(Vector2(8, ground), Vector2(w - 8, ground), Color("5a4630"), 2.0)
		# Bacaklar: kalça (gövdenin altında), diz arkada, ayak kalçanın altında
		var hipy := 0.3616
		for hx in [0.2, -0.2]:
			var hip: Vector2 = p.call(hx, hipy)
			var knee: Vector2 = p.call(hx - 0.07, 0.196)
			var foot: Vector2 = p.call(hx, 0.03)
			draw_line(hip, knee, Color("9CC0E4"), 7.0)
			draw_line(knee, foot, Color("9CC0E4"), 6.0)
			draw_circle(foot, 4.0, Color("2E4A70"))
			for j in [hip, knee]:
				draw_circle(j, 6.5, Color("0A1730"))
				draw_circle(j, 5.0, UI.ORANGE)
		# Gövde
		var tl: Vector2 = p.call(-0.25, 0.48)
		draw_rect(Rect2(tl, Vector2(0.5, 0.12) * sc), Color("c9d3de"))
		draw_rect(Rect2(tl, Vector2(0.5, 0.12) * sc), Color("2E4A70"), false, 1.0)
		var head: Vector2 = p.call(0.25, 0.42)
		draw_rect(Rect2(head - Vector2(2, 6), Vector2(6, 12)), Color("38bdf8"))
		# IMU kutusu gövdenin üstünde
		var imu_at: Vector2 = p.call(-0.02, 0.48)
		var ic := UI.GREEN if imu else UI.DIM
		draw_rect(Rect2(imu_at + Vector2(-9, -9), Vector2(18, 9)), ic)
		if not imu:
			draw_line(imu_at + Vector2(-12, -12), imu_at + Vector2(12, 2), UI.RED, 2.0)
		draw_string(bold, imu_at + Vector2(-40, -13), "IMU" + ("" if imu else " (kapalı)"), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, ic)
		# Etiketler: ön bacağın sağında
		var hip_r: Vector2 = p.call(0.2, hipy)
		var knee_r: Vector2 = p.call(0.13, 0.196)
		draw_string(font, hip_r + Vector2(16, 10), "kalça", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.ORANGE_L)
		draw_string(font, knee_r + Vector2(12, 4), "diz", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.ORANGE_L)
		draw_string(font, Vector2(w - 150, 14), "8 motor · en çok %s Nm" % UI.num(torque, 0), HORIZONTAL_ALIGNMENT_RIGHT, 142, 11, UI.TEXT2)
		draw_string(font, Vector2(w - 150, 28), "eklem hızı: " + ("açık" if joint_speed else "kapalı"), HORIZONTAL_ALIGNMENT_RIGHT, 142, 11, UI.TEXT2 if joint_speed else UI.DIM)
		# Gövde yüksekliği ölçüsü
		var ax := 24.0
		var top: Vector2 = p.call(-0.25, 0.42)
		draw_line(Vector2(ax, ground), Vector2(ax, top.y), UI.SKY_L, 1.0)
		draw_line(Vector2(ax - 4, top.y), Vector2(ax + 4, top.y), UI.SKY_L, 1.0)
		draw_string(font, Vector2(ax + 4, (ground + top.y) * 0.5), "0,42 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.SKY_L)
		draw_string(font, Vector2(8, h - 5), "yandan · önü sağda · 0,5 m boyunda, 8 kg", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)


# ------------------------------------------------------------------ garajdaki ağ şeması

## Garajda beynin yapısı: girdiler gruplarıyla (kapalı sensörün girdileri soluk, çarpılı), gizli
## katmanlar, 8 çıkış (her bacakta kalça ve diz). `groups`: [[ad, sayı, açık mı, renk], …];
## `hidden_layers`: gizli katmanların nöron sayıları.
class NetSketch extends Control:
	var groups: Array = []
	var hidden_layers := PackedInt32Array()

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 190)

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var h := size.y
		var lab_w := 92.0
		var top := 8.0
		var bottom := h - 18.0
		var n_in := 0
		for g in groups:
			n_in += int(g[1])
		if n_in == 0:
			return
		# Girdiler: gruplar arasında küçük boşluk
		var gap := 7.0
		var step := (bottom - top - gap * (groups.size() - 1)) / float(n_in)
		var ins: Array = []
		var y := top + step * 0.5
		var x_in := lab_w + 8.0
		for g in groups:
			var cnt := int(g[1])
			var y0 := y
			for i in cnt:
				ins.append([Vector2(x_in, y), bool(g[2]), g[3]])
				y += step
			var ymid := (y0 + y - step) * 0.5
			var on := bool(g[2])
			draw_string(font, Vector2(0, ymid + 4), "%s %d" % [String(g[0]), cnt], HORIZONTAL_ALIGNMENT_RIGHT, lab_w, 11, (g[3] as Color) if on else UI.DIM)
			if not on:
				draw_line(Vector2(x_in - 5, y0 - step * 0.5), Vector2(x_in + 5, y - step * 0.5), UI.RED, 1.5)
			y += gap
		var cols: Array = [ins.map(func(e): return e[0])]
		var nl := hidden_layers.size() + 2
		var x_out := w - 34.0
		for l in hidden_layers.size():
			var shown := mini(hidden_layers[l], 20)
			var col: Array = []
			var x := x_in + (x_out - x_in) * float(l + 1) / float(nl - 1)
			for i in shown:
				col.append(Vector2(x, top + (bottom - top) * (i + 0.5) / float(shown)))
			cols.append(col)
		var outs: Array = []
		for i in 8:
			outs.append(Vector2(x_out, top + (bottom - top) * (i + 0.5) / 8.0))
		cols.append(outs)
		var link := Color(0.3, 0.4, 0.55, 0.12)
		for l in cols.size() - 1:
			for a in cols[l]:
				for b in cols[l + 1]:
					draw_line(a, b, link, 1.0)
		for e in ins:
			var p: Vector2 = e[0]
			draw_circle(p, 3.2, Color("0A1730"))
			draw_circle(p, 2.4, (e[2] as Color) if bool(e[1]) else Color("2E4A70"))
		for l in range(1, cols.size() - 1):
			for p in cols[l]:
				draw_circle(p, 4.0, Color("0A1730"))
				draw_circle(p, 3.2, UI.TEXT2)
		for i in 8:
			var p: Vector2 = outs[i]
			draw_circle(p, 4.4, Color("0A1730"))
			draw_circle(p, 3.6, UI.ORANGE_L)
			draw_string(font, p + Vector2(7, 4), "kalça" if i % 2 == 0 else "diz", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UI.DIM)
		var sizes: Array = [str(n_in)]
		for x in hidden_layers:
			sizes.append(str(x))
		sizes.append("8")
		draw_string(font, Vector2(x_in, h - 3), " → ".join(sizes), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
