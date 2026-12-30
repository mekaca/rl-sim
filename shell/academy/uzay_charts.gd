extends RefCounted
## Uzay Üssü'nün çizim bileşenleri: turlara göre deneme inişleri grafiği (turun deneme inişlerinden
## kaçı indi, kaçı iniş alanına), roketin göstergeleri (yükseklik şeridi, tehlikeye göre renklenen dikey
## hız, yatay hız, iniş alanına uzaklık, eğim ve yalpa göstergesi, dört ayağın teması, yakıt, gaz ve
## askıda kalma gazı, gezegen ve yerçekimi), beynin kararı (gaz ve iki yanal komut; altında canlı
## ağ), iniş sahasının üstten haritası (iniş alanı, eğitimin başlangıç bölgesi, sınavın başlangıcı,
## üs binaları, iniş yolları), inişin yükseklik–süre grafiği, roketin yandan şeması (motor ve yalpası,
## RCS, ayaklar, sensörler) ve garajdaki ağ şeması.
##
## Eksenler Godot'taki gibi (çekirdekle aynı): x ve z yatay, y yukarı; iniş alanının merkezi
## orijinde. Üstten haritada x sağa, z aşağı doğru çizilir.

const UI := preload("res://academy/ui.gd")

## Bitiş nedenleri (çekirdekteki `space_end_label` ile aynı)
const END_TEXT := {"landed": "indi", "leg_break": "ayak kırıldı", "belly": "gövde yere vurdu",
	"tip_over": "devrildi", "lost": "uzaklaştı, kayboldu", "timeout": "süre doldu, inmedi", "": "sürüyor"}
## `last_ends` kodları → bitiş adı
const END_CODES := ["", "landed", "leg_break", "belly", "tip_over", "lost", "timeout"]
const PLANET_NAMES := {"ay": "Ay", "mars": "Mars", "ikisi": "Ay ve Mars"}
## Pozun öğe sayısı: ağırlık merkezi, yan eksen, uzun eksen, itki, yalpa x ve y, yerdeki ayak, sürüyor
const FRAME := 15
## Ayak tabanlarının gövdeye göre yeri (modelin ekseninde; ağırlık merkezinin 2,1 m altında)
const FEET := [Vector3(1.697, -2.1, 1.697), Vector3(-1.697, -2.1, 1.697), Vector3(-1.697, -2.1, -1.697), Vector3(1.697, -2.1, -1.697)]


static func end_text(id: String) -> String:
	return Yardim.end_text(id)


static func stars_of(e: Dictionary, goals: Dictionary, setup: Dictionary) -> int:
	return Yardim.stars_of(e, goals, setup)


static func planet_name(id: String) -> String:
	return PLANET_NAMES.get(id, id)


## Gezegenin bulunma eki: "Ay'da", "Mars'ta", "Ay'da ve Mars'ta"
static func planet_loc(id: String) -> String:
	match id:
		"mars":
			return "Mars'ta"
		"ikisi":
			return "Ay'da ve Mars'ta"
	return "Ay'da"


## Sayının iyelik eki (3. tekil): 1'i, 2'si, 3'ü, 6'sı, 9'u, 10'u, 40'ı, 100'ü… (okunuşun son sözcüğüne göre)
static func ek_i(n: int) -> String:
	n = absi(n)
	var ones := ["ı", "i", "si", "ü", "ü", "i", "sı", "si", "i", "u"]
	var tens := ["", "u", "si", "u", "ı", "si", "ı", "i", "i", "ı"]
	if n % 10 != 0:
		return "'" + String(ones[n % 10])
	if n == 0:
		return "'ı"
	if (n / 10) % 10 != 0:
		return "'" + String(tens[(n / 10) % 10])
	if (n / 100) % 10 != 0:
		return "'ü"
	return "'i"


## Ortak yardımcılar (iç sınıflar dış sınıfın statik işlevlerini göremez; bu sınıfı görürler)
class Yardim:
	static func end_text(id: String) -> String:
		return END_TEXT.get(id, id)

	static func crashed(end: String) -> bool:
		return end in ["leg_break", "belly", "tip_over"]

	## İnişin rengi: iniş alanına indiyse yeşil, dışına indiyse sarı, kazaysa kırmızı, diğerleri mavi
	static func end_color(e: Dictionary) -> Color:
		var end := String(e.get("end", ""))
		if end == "landed":
			return UI.GREEN if bool(e.get("on_pad", false)) else UI.CONE
		if crashed(end):
			return UI.RED
		return UI.SKY

	## Yıldız koşullarındaki ölçü (çekirdekteki `SpaceEval::metric` ile aynı)
	static func metric(e: Dictionary, name: String, setup: Dictionary) -> float:
		var landed := bool(e.get("landed", false))
		match name:
			"landed":
				return 1.0 if landed else 0.0
			"on_pad":
				return 1.0 if landed and bool(e.get("on_pad", false)) else 0.0
			"pad_distance":
				return float(e.get("pad_distance", 0.0))
			"touchdown_speed":
				var ts := float(e.get("touchdown_speed", -1.0))
				return 99.0 if ts < 0.0 else ts
			"fuel_left":
				return float(e.get("fuel_left", 0.0))
			"fuel_used":
				return float(e.get("fuel_used", 0.0))
			"time":
				return float(e.get("time_s", 0.0))
			"touchdowns":
				return float(e.get("touchdowns", 0))
			"hover":
				return float(e.get("hover_s", 0.0))
			"rockets":
				return float(setup.get("rockets", 0))
			"neurons":
				var br: Dictionary = setup.get("brain", {})
				return float(int(br.get("layers", 0)) * int(br.get("neurons", 0)))
		return 0.0

	## İnişin seviyenin hedeflerine göre yıldızı (sırayla kazanılır)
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

	## Pozdan roketin dönüşümü: `k` roketin ilk sayısı. Modelin yerel x'i yan eksen, y'si uzun eksen
	## (burun), z'si x × y.
	static func pose_tf(p: PackedFloat32Array, k: int) -> Transform3D:
		var x := Vector3(p[k + 3], p[k + 4], p[k + 5])
		var y := Vector3(p[k + 6], p[k + 7], p[k + 8])
		if x.length_squared() < 1e-6 or y.length_squared() < 1e-6:
			return Transform3D(Basis(), Vector3(p[k], p[k + 1], p[k + 2]))
		var b := Basis(x, y, x.cross(y)).orthonormalized()
		return Transform3D(b, Vector3(p[k], p[k + 1], p[k + 2]))

	## Pozdan dört ayağın teması (ayak tabanı yere 6 cm'den yakınsa); `count` yerdeki ayak sayısı
	## (çekirdekten): kestirim sayıyla uyuşmazsa en alçak `count` ayak yerde sayılır
	static func feet_from_pose(p: PackedFloat32Array, k: int, legs: Array) -> Array:
		var tf := pose_tf(p, k)
		var count := int(round(p[k + 12]))
		var hs: Array = []
		var out: Array = []
		for f in legs:
			var w: Vector3 = tf * (f as Vector3)
			hs.append(w.y)
			out.append(w.y < 0.06)
		var n := 0
		for o in out:
			n += 1 if bool(o) else 0
		if n != count:
			var order := [0, 1, 2, 3]
			order.sort_custom(func(a, b): return float(hs[a]) < float(hs[b]))
			for i in 4:
				out[order[i]] = i < count
		return out


# ------------------------------------------------------------------ deneme inişleri grafiği

## Turlara göre deneme inişleri: her tur bir çubuk, yüksekliği turun deneme inişlerinden
## (`practice_flights`, eski kayıtlarda 3) kaçının indiği (iniş alanına inenler yeşil, alanın dışına
## inenler sarı); inişsiz turlar ince kırmızı çizgi. Çubuğun üstünde ilk deneme inişi yıldız aldıysa
## sarı nokta; ince çizgi eğitimdeki ortalama ödül.
class RoundChart extends Control:
	## SpaceRound sözlükleri (history_json)
	var rounds: Array = []
	var budget := 300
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
		var top := 10.0
		if _n_cached != rounds.size():
			_stars.clear()
			for r in rounds:
				_stars.append(Yardim.stars_of(r.get("eval", {}), goals, setup))
			_n_cached = rounds.size()
		var nf := flights(rounds)
		for g in nf + 1:
			var y := bottom - (bottom - top) * g / float(nf)
			draw_line(Vector2(left, y), Vector2(w, y), Color("1D3457"), 1.0)
			draw_string(font, Vector2(0, y + 4), str(g), HORIZONTAL_ALIGNMENT_RIGHT, left - 6, 10, UI.DIM)
		var n := maxi(budget, rounds.size())
		var slot := (w - left - 4) / float(maxi(n, 1))
		var bw := clampf(slot * 0.72, 1.0, 14.0)
		for i in rounds.size():
			var r: Dictionary = rounds[i]
			var landed := clampi(int(r.get("landed", 0)), 0, nf)
			var on_pad := clampi(int(r.get("on_pad", 0)), 0, landed)
			var x := left + slot * (i + 0.5)
			var unit := (bottom - top) / float(nf)
			if landed == 0:
				draw_rect(Rect2(x - bw * 0.5, bottom - 1.5, bw, 1.5), UI.RED)
			else:
				draw_rect(Rect2(x - bw * 0.5, bottom - unit * on_pad, bw, unit * on_pad), UI.GREEN)
				draw_rect(Rect2(x - bw * 0.5, bottom - unit * landed, bw, unit * (landed - on_pad)), UI.CONE)
			var st := int(_stars[i]) if i < _stars.size() else 0
			if st > 0:
				var ty := bottom - unit * maxf(float(landed), 0.0) - 4.0
				draw_circle(Vector2(x, ty), clampf(bw * 0.5, 1.2, 2.5), UI.STAR)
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

	## Turların deneme inişi sayısı (en büyüğü; kayıtta yoksa 3)
	static func flights(rs: Array) -> int:
		var nf := 0
		for r in rs:
			nf = maxi(nf, int(r.get("practice_flights", 0)))
		return nf if nf > 0 else 3


# ------------------------------------------------------------------ roketin göstergeleri

## Roketin göstergeleri: solda yükseklik şeridi (0–150 m, yere yakın kısım geniş), ortada dikey hız
## (güvenli düşüş hızına göre renkli: 1 m/s + yüksekliğin %15'inden hızlı düşüş kırmızı), yatay hız,
## iniş alanına uzaklık ve eğim; sağda eğim ve yalpa göstergesi (üstten: burnun yattığı yön ve
## motorun yalpası) ve dört ayağın teması; altta yakıt ve gaz (askıda kalma gazı işaretli); en altta
## gezegen, yerçekimi ve süre.
class Instruments extends Control:
	## altitude, vz, hspeed, pad_distance, tilt (derece), tilt_dir (Vector2), gimbal (Vector2, rad),
	## throttle (0–1), hover (0–1; < 0 bilinmiyor), fuel_pct, fuel_kg, feet (4 doğru/yanlış),
	## planet, gravity, time, rcs (Vector3), alive, end_label, touchdowns, gimbal_max (rad)
	var values: Dictionary = {}

	func _ready() -> void:
		custom_minimum_size = Vector2(380, 214)

	func _v(k: String, d: float = 0.0) -> float:
		var x = values.get(k, d)
		return float(x) if x != null and not (x is Vector2 or x is Vector3) else d

	## Yüksekliğin şeritteki yeri (0–1): karekök ölçeği, yere yakın kısım geniş
	static func _alt_frac(a: float) -> float:
		return sqrt(clampf(a, 0.0, 150.0) / 150.0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		var foot_h := 18.0
		var bars_h := 50.0
		var top_h := h - foot_h - bars_h
		_altitude(Rect2(6, 6, 62, top_h - 8))
		var ind := minf(top_h - 26.0, 112.0)
		_numbers(Rect2(80, 6, w - 80 - ind - 18, top_h - 8))
		_attitude(Rect2(w - ind - 8, 6, ind, ind))
		_bars(Rect2(8, top_h, w - 16, bars_h - 6))
		var font := UI.font()
		var g := _v("gravity", 1.62)
		var line := "%s · g = %s m/s² · %s sn" % [String(PLANET_NAMES.get(String(values.get("planet", "ay")), "Ay")), UI.num(g, 2), UI.num(_v("time"), 1)]
		var td := int(_v("touchdowns", 0.0))
		if td > 0:
			line += " · %d kez yere değdi" % td
		draw_string(font, Vector2(8, h - 5), line, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 12, UI.TEXT2)
		var end := String(values.get("end_label", ""))
		if end != "":
			var col := UI.GREEN if end == "indi" else UI.RED
			draw_string(UI.bold(), Vector2(8, h - 5), end.to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, w - 16, 12, col)

	func _altitude(r: Rect2) -> void:
		var font := UI.font()
		var bold := UI.bold()
		var alt := _v("altitude")
		draw_string(font, Vector2(r.position.x, r.position.y + 10), "yükseklik", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		draw_string(bold, Vector2(r.position.x, r.position.y + 28), "%s m" % UI.num(alt, 1 if alt < 10.0 else 0), HORIZONTAL_ALIGNMENT_LEFT, r.size.x + 10, 15, UI.TEXT)
		var bar := Rect2(r.position.x + 4, r.position.y + 36, 14, r.size.y - 38)
		draw_rect(bar, Color("0E2140"))
		# Ölçek çizgileri: 0, 5, 20, 50, 100, 150 m
		for m in [0.0, 5.0, 20.0, 50.0, 100.0, 150.0]:
			var y := bar.end.y - bar.size.y * _alt_frac(m)
			draw_line(Vector2(bar.end.x, y), Vector2(bar.end.x + 4, y), UI.DIM, 1.0)
			draw_string(font, Vector2(bar.end.x + 6, y + 4), "%d" % int(m), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UI.DIM)
		var fy := bar.end.y - bar.size.y * _alt_frac(alt)
		draw_rect(Rect2(bar.position.x, fy, bar.size.x, bar.end.y - fy), UI.SKY if alt > 15.0 else UI.ORANGE)
		draw_colored_polygon(PackedVector2Array([Vector2(bar.position.x - 5, fy - 5), Vector2(bar.position.x, fy), Vector2(bar.position.x - 5, fy + 5)]), UI.TEXT)

	func _numbers(r: Rect2) -> void:
		var font := UI.font()
		var bold := UI.bold()
		var x := r.position.x
		var bw := r.size.x
		var alt := _v("altitude")
		var vz := _v("vz")
		var down := maxf(0.0, -vz)
		var limit := 1.0 + 0.15 * maxf(alt, 0.0)
		var col := UI.GREEN
		if down > limit:
			col = UI.RED
		elif down > limit * 0.75:
			col = UI.CONE
		draw_string(font, Vector2(x, r.position.y + 10), "dikey hız", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		draw_string(bold, Vector2(x, r.position.y + 38), ("+" if vz > 0.05 else "") + UI.num(vz, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, col)
		draw_string(font, Vector2(x + 84, r.position.y + 38), "m/s", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.MUTED)
		draw_string(font, Vector2(x, r.position.y + 54), "güvenli düşüş: en çok %s m/s" % UI.num(limit, 1), HORIZONTAL_ALIGNMENT_LEFT, bw, 10, UI.DIM)
		# Düşüş hızının güvenli sınıra oranı: çubuk
		var sb := Rect2(x, r.position.y + 60, bw, 5)
		draw_rect(sb, Color("0E2140"))
		var k := clampf(down / maxf(limit * 1.6, 0.1), 0.0, 1.0)
		draw_rect(Rect2(sb.position, Vector2(sb.size.x * k, sb.size.y)), col)
		var lim_x := sb.position.x + sb.size.x / 1.6
		draw_line(Vector2(lim_x, sb.position.y - 2), Vector2(lim_x, sb.end.y + 2), UI.RED, 1.5)
		var rows := [["yatay hız", "%s m/s" % UI.num(_v("hspeed"), 1)],
			["iniş alanına", "%s m" % UI.num(_v("pad_distance"), 1)],
			["eğim", "%s°" % UI.num(_v("tilt"), 0)]]
		var y := r.position.y + 84
		for row in rows:
			draw_string(font, Vector2(x, y), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.MUTED)
			var vc := UI.TEXT
			if row[0] == "iniş alanına" and _v("pad_distance") <= _v("pad_radius", 10.0):
				vc = UI.GREEN
			if row[0] == "eğim" and _v("tilt") > 20.0:
				vc = UI.CONE if _v("tilt") < 35.0 else UI.RED
			draw_string(bold, Vector2(x, y), String(row[1]), HORIZONTAL_ALIGNMENT_RIGHT, bw, 13, vc)
			y += 18

	## Üstten eğim ve yalpa: daire 30° eğim; dolu nokta burnun yattığı yön, turuncu ok motorun itkisinin
	## gövdeye göre yaslandığı yön (±8°); çevrede dört ayak (yere değen yeşil), küçük beyaz üçgenler
	## çalışan RCS iticileri
	func _attitude(r: Rect2) -> void:
		var font := UI.font()
		var c := r.get_center() + Vector2(0, 4)
		var rad := r.size.x * 0.5 - 14.0
		draw_circle(c, rad, Color("111a24"))
		draw_arc(c, rad, 0, TAU, 48, Color("2E4A70"), 1.5)
		draw_arc(c, rad * (10.0 / 30.0), 0, TAU, 32, Color("1D3457"), 1.0)
		draw_arc(c, rad * (20.0 / 30.0), 0, TAU, 32, Color("1D3457"), 1.0)
		draw_line(c - Vector2(rad, 0), c + Vector2(rad, 0), Color("1D3457"), 1.0)
		draw_line(c - Vector2(0, rad), c + Vector2(0, rad), Color("1D3457"), 1.0)
		# Ayaklar: 45°'lerde
		var feet: Array = values.get("feet", [])
		var at := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
		for k in 4:
			var p := c + (at[k] as Vector2).normalized() * (rad + 7.0)
			var on := feet.size() == 4 and bool(feet[k])
			draw_circle(p, 6.0, Color("0A1730"))
			draw_circle(p, 4.6, UI.GREEN if on else Color("2E4A70"))
		# Eğim: burnun yattığı yön, 30° dairenin kenarı
		var td = values.get("tilt_dir", Vector2.ZERO)
		var tilt := _v("tilt")
		var dir2: Vector2 = td if td is Vector2 else Vector2.ZERO
		var tp := c + (dir2.normalized() if dir2.length() > 1e-4 else Vector2.ZERO) * rad * clampf(tilt / 30.0, 0.0, 1.0)
		draw_line(c, tp, UI.SKY_L, 2.0)
		var tc := UI.GREEN if tilt < 10.0 else (UI.CONE if tilt < 25.0 else UI.RED)
		draw_circle(tp, 5.5, tc)
		# Yalpa: motorun itkisi gövdeye göre (±8° dairenin yarısına)
		var gv = values.get("gimbal", Vector2.ZERO)
		var gim: Vector2 = gv if gv is Vector2 else Vector2.ZERO
		var gmax := maxf(_v("gimbal_max", 0.14), 0.01)
		var gp := c + Vector2(gim.x, gim.y) / gmax * rad * 0.5
		if gim.length() > 0.004:
			draw_line(c, gp, UI.ORANGE, 2.0)
			draw_circle(gp, 3.0, UI.ORANGE)
		draw_circle(c, 3.0, UI.TEXT2)
		draw_string(font, Vector2(r.position.x, r.position.y + 8), "eğim ve yalpa", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.MUTED)
		# RCS: çalışan eksen sayısı
		var rv = values.get("rcs", Vector3.ZERO)
		var rcs: Vector3 = rv if rv is Vector3 else Vector3.ZERO
		var on_axes := 0
		for a in [rcs.x, rcs.y, rcs.z]:
			if absf(float(a)) > 0.15:
				on_axes += 1
		if on_axes > 0:
			draw_string(UI.bold(), Vector2(r.position.x, r.end.y + 8), "RCS " + "●".repeat(on_axes), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x, 10, Color(0.9, 0.95, 1.0))

	func _bars(r: Rect2) -> void:
		var font := UI.font()
		var bold := UI.bold()
		var half := r.size.x * 0.5 - 8.0
		# Yakıt
		var pct := _v("fuel_pct")
		var fx := r.position.x
		draw_string(font, Vector2(fx, r.position.y + 11), "yakıt", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		var fcol := UI.GREEN if pct > 30.0 else (UI.CONE if pct > 12.0 else UI.RED)
		var fb := Rect2(fx, r.position.y + 18, half, 8)
		draw_rect(fb, Color("0E2140"))
		if pct < 0.0:
			# Bilinmiyor (kayıttan tekrar)
			draw_string(bold, Vector2(fx, r.position.y + 11), "—", HORIZONTAL_ALIGNMENT_RIGHT, half, 12, UI.DIM)
		else:
			draw_string(bold, Vector2(fx, r.position.y + 11), "%%%s · %s kg" % [UI.num(pct, 0), UI.num(_v("fuel_kg"), 0)], HORIZONTAL_ALIGNMENT_RIGHT, half, 12, fcol)
			draw_rect(Rect2(fb.position, Vector2(fb.size.x * clampf(pct / 100.0, 0.0, 1.0), fb.size.y)), fcol)
		# Gaz ve askıda kalma gazı
		var gx := r.position.x + half + 16.0
		var thr := _v("throttle")
		var hov := _v("hover", -1.0)
		draw_string(font, Vector2(gx, r.position.y + 11), "gaz", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
		draw_string(bold, Vector2(gx, r.position.y + 11), "%%%s" % UI.num(thr * 100.0, 0), HORIZONTAL_ALIGNMENT_RIGHT, half, 12, UI.ORANGE_L)
		var tb := Rect2(gx, r.position.y + 18, half, 8)
		draw_rect(tb, Color("0E2140"))
		draw_rect(Rect2(tb.position, Vector2(tb.size.x * clampf(thr, 0.0, 1.0), tb.size.y)), UI.ORANGE)
		if hov >= 0.0:
			var hx := tb.position.x + tb.size.x * clampf(hov, 0.0, 1.0)
			draw_line(Vector2(hx, tb.position.y - 3), Vector2(hx, tb.end.y + 3), UI.SKY_L, 2.0)
			draw_string(font, Vector2(hx - 40, tb.end.y + 12), "askıda kalma", HORIZONTAL_ALIGNMENT_CENTER, 80, 9, UI.SKY_L)


# ------------------------------------------------------------------ beynin kararı

## Beynin kararı: gaz ve iki yanal komut (−1…1); uçuş bilgisayarıyla istenen eğim (x ve z yönüne),
## elle denetimde motorun yalpa açısı. Altında canlı ağ. `recorded` doğruysa çubuklar beynin kararı
## değil, kayıttaki itki ve yalpadır (Hızlı ileride).
class RocketBrain extends Control:
	var action := PackedFloat32Array()
	var layers := PackedInt32Array()
	var acts := PackedFloat32Array()
	var recorded := false
	## "bilgisayar" ya da "elle"
	var control := "bilgisayar"

	func _ready() -> void:
		custom_minimum_size = Vector2(300, 190)

	func _bar(r: Rect2, v: float, centered: bool) -> void:
		draw_rect(r, Color("0E2140"))
		var col := UI.ORANGE if v >= 0.0 else UI.SKY
		if recorded:
			col = col.lerp(UI.TEXT2, 0.35)
		if centered:
			var mid := r.position.x + r.size.x * 0.5
			var x1 := mid + clampf(v, -1.0, 1.0) * r.size.x * 0.5
			draw_rect(Rect2(minf(mid, x1), r.position.y, absf(x1 - mid), r.size.y), col)
			draw_line(Vector2(mid, r.position.y - 2), Vector2(mid, r.end.y + 2), UI.TEXT2, 1.0)
		else:
			# Gaz: −1 kapalı, +1 tam itki
			var k := clampf((v + 1.0) * 0.5, 0.0, 1.0)
			draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), UI.ORANGE if not recorded else UI.ORANGE.lerp(UI.TEXT2, 0.35))

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var lw := 70.0
		var a := action if action.size() >= 3 else PackedFloat32Array([-1, 0, 0])
		var side := "istenen eğim" if control != "elle" else "motorun yalpası"
		var rows := [["Gaz", "kapalı ↔ tam itki", false], ["Yan x", side + ": −x ↔ +x", true], ["Yan z", side + ": −z ↔ +z", true]]
		for k in 3:
			var y := 4.0 + k * 26.0
			draw_string(UI.bold(), Vector2(0, y + 13), String(rows[k][0]), HORIZONTAL_ALIGNMENT_LEFT, lw, 12, UI.TEXT2)
			_bar(Rect2(lw, y + 4, w - lw - 4, 10), a[k] if k == 0 else (a[k] if k == 1 else -a[k]), bool(rows[k][2]))
			draw_string(font, Vector2(lw, y + 25), String(rows[k][1]), HORIZONTAL_ALIGNMENT_LEFT, w - lw, 9, UI.DIM)
		var top := 86.0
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


# ------------------------------------------------------------------ iniş sahasının üstten haritası

## Üstten iniş sahası: 10 m'lik halkalar, iniş alanı (yarıçapıyla), eğitimin başlangıç bölgesi (kesik
## daire), sınavın başlangıcı (nokta ve ilk yatay hızın oku), üs binaları, iniş yolları (inen yeşil
## daire, kaza kırmızı çarpı, diğerleri mavi nokta).
class SiteMap extends Control:
	var pad_radius := 10.0
	var start_offset := 40.0
	## Sınavın başlangıcı (Godot ekseninde) ve yatay hızı (x, z)
	var exam_start := Vector3.INF
	var exam_vel := Vector2.ZERO
	## Üs binaları: [[ad, Vector3]]
	var props: Array = []
	## [{points: PackedVector3Array, color, end}]
	var trails: Array = []
	var caption := "üstten · iniş alanı ortada"
	var _r := 50.0
	var _sc := 2.0
	var _c := Vector2.ZERO

	func _ready() -> void:
		custom_minimum_size = Vector2(240, 180)
		clip_contents = true

	func _fit() -> void:
		var far := maxf(start_offset + 6.0, pad_radius + 10.0)
		if exam_start != Vector3.INF:
			far = maxf(far, Vector2(exam_start.x, exam_start.z).length() + 6.0)
		for t in trails:
			for p in t["points"]:
				var q: Vector3 = p
				far = maxf(far, Vector2(q.x, q.z).length() + 4.0)
		_r = far
		_sc = (minf(size.x, size.y - 14.0) * 0.5 - 8.0) / _r
		_c = Vector2(size.x * 0.5, (size.y - 14.0) * 0.5)

	func to_screen(x: float, z: float) -> Vector2:
		return _c + Vector2(x, z) * _sc

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		_fit()
		var font := UI.font()
		var bold := UI.bold()
		draw_circle(_c, _r * _sc, Color("141d27"))
		var ring := 10.0
		while ring < _r:
			draw_arc(_c, ring * _sc, 0, TAU, 64, Color("1D3457") if int(ring) % 50 != 0 else Color("2E4A70"), 1.0)
			ring += 10.0 if _r < 90.0 else 25.0
		# Üs binaları: dairenin içindekiler kare; dışındakilerin yönü dairenin kenarında "üs" yazısıyla
		var far_dir := Vector2.ZERO
		for pr in props:
			var q: Vector3 = pr[1]
			if Vector2(q.x, q.z).length() > _r - 2.0:
				far_dir += Vector2(q.x, q.z).normalized()
				continue
			var p := to_screen(q.x, q.z)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("3b4a5e"))
		if far_dir.length() > 0.5:
			var e := _c + far_dir.normalized() * (_r * _sc - 2.0)
			draw_circle(e, 4.0, Color("9CC0E4"))
			draw_string(UI.font(), e + far_dir.normalized() * 6.0 + Vector2(-14 if far_dir.x < 0.0 else 2, 4), "üs", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.TEXT2)
		# Eğitimin başlangıç bölgesi
		if start_offset > 0.0:
			var segs := 48
			for k in segs:
				if k % 2 == 0:
					draw_arc(_c, start_offset * _sc, TAU * k / segs, TAU * (k + 1) / segs, 3, Color(0.49, 0.83, 0.99, 0.6), 1.5)
			draw_string(font, _c + Vector2(-90, start_offset * _sc + 13), "eğitimde başlangıç bölgesi", HORIZONTAL_ALIGNMENT_CENTER, 180, 10, UI.SKY_L)
		# İniş alanı
		draw_circle(_c, pad_radius * _sc, Color(0.98, 0.57, 0.24, 0.22))
		draw_arc(_c, pad_radius * _sc, 0, TAU, 48, UI.ORANGE, 2.0)
		draw_string(bold, _c + Vector2(-40, pad_radius * _sc + 13), "iniş alanı", HORIZONTAL_ALIGNMENT_CENTER, 80, 10, UI.ORANGE_L)
		# Sınavın başlangıcı
		if exam_start != Vector3.INF:
			var s := to_screen(exam_start.x, exam_start.z)
			draw_circle(s, 5.0, UI.STAR)
			if exam_vel.length() > 0.1:
				var e := s + exam_vel.normalized() * clampf(exam_vel.length() * 6.0, 10.0, 30.0)
				draw_line(s, e, UI.STAR, 2.0)
				var d := (e - s).normalized()
				var n := Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([e + d * 5, e - d * 3 + n * 4, e - d * 3 - n * 4]), UI.STAR)
			draw_string(bold, s + Vector2(-40, -9), "sınav", HORIZONTAL_ALIGNMENT_CENTER, 80, 10, UI.STAR)
		# İniş yolları
		for t in trails:
			var pts := PackedVector2Array()
			for p in t["points"]:
				var q: Vector3 = p
				pts.append(to_screen(q.x, q.z))
			if pts.size() >= 2:
				draw_polyline(pts, t.get("color", UI.ORANGE), 2.0, true)
			if pts.size() >= 1:
				var e := pts[pts.size() - 1]
				var end := String(t.get("end", ""))
				if Yardim.crashed(end):
					draw_line(e + Vector2(-5, -5), e + Vector2(5, 5), UI.RED, 2.5)
					draw_line(e + Vector2(-5, 5), e + Vector2(5, -5), UI.RED, 2.5)
				elif end == "landed":
					draw_circle(e, 4.5, UI.GREEN)
				else:
					draw_circle(e, 3.5, UI.SKY)
		# Ölçek
		var sl := 10.0 * _sc
		var y0 := size.y - 20.0
		draw_line(Vector2(size.x - 14 - sl, y0), Vector2(size.x - 14, y0), UI.TEXT2, 1.5)
		draw_string(font, Vector2(size.x - 14 - sl - 30, y0 - 3), "10 m", HORIZONTAL_ALIGNMENT_CENTER, sl + 60, 10, UI.TEXT2)
		draw_string(font, Vector2(8, size.y - 3), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)


# ------------------------------------------------------------------ inişin yükseklik grafiği

## İnişin yükseklik–süre grafiği (yol 0,2 sn'de bir nokta; yükseklik ayakların yerden yüksekliği):
## düz giden çizgi havada asılı kalmak, tümsekler zıplamak. Yere değişler noktalı, bitiş işaretli.
class Profile extends Control:
	var points := PackedVector3Array()
	var leg_drop := 2.1
	var dt := 0.2
	var end := ""
	var color := UI.ORANGE

	func _ready() -> void:
		custom_minimum_size = Vector2(240, 120)

	func _draw() -> void:
		var font := UI.font()
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		var left := 34.0
		var bottom := size.y - 18.0
		var top := 8.0
		var right := size.x - 8.0
		var n := points.size()
		var hi := 20.0
		for p in points:
			hi = maxf(hi, p.y - leg_drop)
		hi = ceilf(hi / 20.0) * 20.0
		var dur := maxf((n - 1) * dt, 10.0)
		for g in 5:
			var v := hi * g / 4.0
			var y := bottom - (bottom - top) * g / 4.0
			draw_line(Vector2(left, y), Vector2(right, y), Color("1D3457"), 1.0)
			draw_string(font, Vector2(0, y + 4), "%d m" % int(v), HORIZONTAL_ALIGNMENT_RIGHT, left - 4, 10, UI.DIM)
		if n < 2:
			draw_string(font, Vector2(left, size.y - 3), "süre (sn)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)
			return
		var pts := PackedVector2Array()
		var prev_ground := false
		for i in n:
			var alt := maxf(points[i].y - leg_drop, 0.0)
			var p := Vector2(left + (right - left) * (i * dt) / dur, bottom - (bottom - top) * alt / hi)
			pts.append(p)
			var ground := alt < 0.08
			if ground and not prev_ground and i > 0:
				draw_circle(p, 3.0, UI.SKY_L)
			prev_ground = ground
		draw_polyline(pts, color, 2.0, true)
		var e := pts[pts.size() - 1]
		if Yardim.crashed(end):
			draw_line(e + Vector2(-5, -5), e + Vector2(5, 5), UI.RED, 2.5)
			draw_line(e + Vector2(-5, 5), e + Vector2(5, -5), UI.RED, 2.5)
		elif end == "landed":
			draw_circle(e, 4.5, UI.GREEN)
		draw_string(font, Vector2(left, size.y - 3), "0 sn", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)
		draw_string(font, Vector2(right - 80, size.y - 3), "%d sn" % int(round(dur)), HORIZONTAL_ALIGNMENT_RIGHT, 80, 10, UI.DIM)
		draw_string(font, Vector2(left + 50, size.y - 3), "yükseklik – süre · mavi nokta: yere değdi", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)


# ------------------------------------------------------------------ roketin yandan şeması

## Roket yandan: gövde, burun, ana motor ve yalpası (±8°), RCS iticileri, dört ayak (ikisi görünür),
## hız sensörü (Doppler radar: altta, yere doğru ışınlar) ve yerçekimi sensörü; kapalı sensör soluk ve
## çarpılı. `velocity`, `gravity`: sensör açık mı; `control`: "bilgisayar" ya da "elle".
class RocketDiagram extends Control:
	var velocity := true
	var gravity := false
	var control := "bilgisayar"

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 170)

	func _draw() -> void:
		var font := UI.font()
		var bold := UI.bold()
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color("08101F"))
		var ground := h - 18.0
		var sc := minf((h - 40.0) / 6.2, (w - 170.0) / 5.0)
		var cx := 64.0 + 2.5 * sc
		var p := func(x: float, y: float) -> Vector2: return Vector2(cx + x * sc, ground - (y + 2.1) * sc)
		draw_line(Vector2(8, ground), Vector2(w - 8, ground), Color("6b6256"), 2.0)
		# Ayaklar
		for sx in [-1.0, 1.0]:
			var hip: Vector2 = p.call(sx * 0.95, -0.4)
			var foot: Vector2 = p.call(sx * 1.7, -2.1)
			draw_line(hip, foot, Color("9CC0E4"), 4.0)
			draw_line(p.call(sx * 0.95, 0.4), p.call(sx * 1.45, -1.6), Color("5f6f84"), 2.0)
			draw_rect(Rect2(foot - Vector2(7, 2), Vector2(14, 4)), Color("9CC0E4"))
		# Motor çanı ve alevi; yalpa yayı
		var bell_top: Vector2 = p.call(0, -0.9)
		var bl: Vector2 = p.call(-0.42, -1.5)
		var br: Vector2 = p.call(0.42, -1.5)
		draw_colored_polygon(PackedVector2Array([p.call(-0.2, -0.9), p.call(0.2, -0.9), br, bl]), Color("6b7280"))
		draw_colored_polygon(PackedVector2Array([bl, br, p.call(0, -2.05)]), Color(1.0, 0.6, 0.2, 0.55))
		draw_arc(bell_top, 0.75 * sc, PI * 0.5 - 0.14, PI * 0.5 + 0.14, 8, UI.ORANGE, 2.0)
		# Gövde (yakıt tankları), burun, şerit
		var body := Rect2(p.call(-0.95, 2.4), Vector2(1.9, 3.1) * sc)
		draw_rect(body, Color("c9d3de"))
		draw_rect(Rect2(p.call(-0.95, 0.9), Vector2(1.9, 0.35) * sc), UI.ORANGE)
		draw_colored_polygon(PackedVector2Array([p.call(-0.95, 2.4), p.call(0.95, 2.4), p.call(0.45, 3.4), p.call(-0.45, 3.4)]), Color("aeb9c6"))
		draw_rect(body, Color("2E4A70"), false, 1.0)
		# RCS iticileri (üstte iki yanda)
		for sx in [-1.0, 1.0]:
			var q: Vector2 = p.call(sx * 1.0, 2.05)
			draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), Color("eef2f6"))
			draw_line(q, q + Vector2(sx * 9, -4), Color(0.9, 0.95, 1.0, 0.7), 1.5)
			draw_line(q, q + Vector2(sx * 9, 4), Color(0.9, 0.95, 1.0, 0.7), 1.5)
		# Hız sensörü: altta, yere doğru ışınlar
		var radar: Vector2 = p.call(0.55, -0.75)
		var vc := UI.GREEN if velocity else UI.DIM
		draw_rect(Rect2(radar - Vector2(5, 3), Vector2(10, 6)), vc)
		if velocity:
			for a in [-0.35, 0.0, 0.35]:
				var d := Vector2(sin(a), 1.0).normalized()
				draw_dashed_line(radar + d * 6, radar + d * (ground - radar.y - 2) / d.y, Color(0.29, 0.87, 0.5, 0.55), 1.2, 4.0)
		else:
			draw_line(radar + Vector2(-8, -7), radar + Vector2(8, 7), UI.RED, 2.0)
		# Yerçekimi sensörü: gövdenin içinde küçük kutu
		var gs: Vector2 = p.call(-0.4, 1.6)
		var gc := UI.GREEN if gravity else UI.DIM
		draw_rect(Rect2(gs - Vector2(6, 6), Vector2(12, 12)), gc)
		draw_string(bold, gs + Vector2(-4, 4), "g", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("0A1730"))
		if not gravity:
			draw_line(gs + Vector2(-9, -9), gs + Vector2(9, 9), UI.RED, 2.0)
		# Etiketler (sağda)
		var lx := cx + 2.4 * sc
		var rows := [["motor 18 kN · yalpa ±8°", UI.ORANGE_L], ["RCS: gövdeyi çevirir", UI.TEXT2],
			["4 ayak: en çok 3,5 m/s", UI.TEXT2],
			["hız sensörü (Doppler)" + ("" if velocity else ": kapalı"), UI.GREEN if velocity else UI.DIM],
			["yerçekimi sensörü" + ("" if gravity else ": kapalı"), UI.GREEN if gravity else UI.DIM],
			[("uçuş bilgisayarı" if control != "elle" else "elle denetim (yalpa)"), UI.SKY_L]]
		var y := 16.0
		for r in rows:
			draw_string(font, Vector2(lx, y), String(r[0]), HORIZONTAL_ALIGNMENT_LEFT, w - lx - 4, 11, r[1])
			y += 16.0
		draw_string(font, Vector2(8, h - 4), "yandan · 1,2 t kuru + 0,6 t yakıt", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)


# ------------------------------------------------------------------ garajdaki ağ şeması

## Garajda beynin yapısı: girdiler gruplarıyla (kapalı sensörün girdileri soluk, çarpılı), gizli
## katmanlar, 3 çıkış (gaz ve iki yanal komut). `groups`: [[ad, sayı, açık mı, renk], …];
## `hidden_layers`: gizli katmanların nöron sayıları; `outputs`: çıkışların adları.
class NetSketch extends Control:
	var groups: Array = []
	var hidden_layers := PackedInt32Array()
	var outputs: Array = ["gaz", "yan x", "yan z"]

	func _ready() -> void:
		custom_minimum_size = Vector2(260, 190)

	func _draw() -> void:
		var font := UI.font()
		var w := size.x
		var h := size.y
		var lab_w := 96.0
		var top := 8.0
		var bottom := h - 18.0
		var n_in := 0
		for g in groups:
			n_in += int(g[1])
		if n_in == 0:
			return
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
		var x_out := w - 44.0
		for l in hidden_layers.size():
			var shown := mini(hidden_layers[l], 20)
			var col: Array = []
			var x := x_in + (x_out - x_in) * float(l + 1) / float(nl - 1)
			for i in shown:
				col.append(Vector2(x, top + (bottom - top) * (i + 0.5) / float(shown)))
			cols.append(col)
		var outs: Array = []
		var no := outputs.size()
		for i in no:
			outs.append(Vector2(x_out, top + (bottom - top) * (i + 0.5) / float(no)))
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
		for i in no:
			var p: Vector2 = outs[i]
			draw_circle(p, 5.0, Color("0A1730"))
			draw_circle(p, 4.0, UI.ORANGE_L)
			draw_string(font, p + Vector2(8, 4), String(outputs[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.DIM)
		var sizes: Array = [str(n_in)]
		for x in hidden_layers:
			sizes.append(str(x))
		sizes.append(str(no))
		draw_string(font, Vector2(x_in, h - 3), " → ".join(sizes), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUTED)
