extends Control
## Uçak Akademisi'nin brifingi: hikâye, yeni özellik, uçağın neyi bilip neyi bilmediği (pusula ve uçuş
## göstergeleri), "uçak rotayı bilmiyor", tahmin sorusu, üstten rota haritası ve yan kesit (inişte
## süzülüş yolu), hedefler, kurallar ve bütçe. Uçuş Akademisi'nin brifingiyle aynı düzen.
## Önce keşif (kesif.gd): tahmin kaydedilir, cevabı ve açıklaması ilk sınavdan sonra gelir; seviyenin
## kavramı burada söylenmez, geçen sınavın sonucunda açılır.

const UI := preload("res://academy/ui.gd")
const Kesif := preload("res://academy/kesif.gd")
const UcakCharts := preload("res://academy/ucak_charts.gd")
const Brifing := preload("res://academy/brifing.gd")

var app


func open(_args: Dictionary) -> void:
	var airfield = app.airfield
	var d: Dictionary = app.level_def(app.level_id)
	var lim: Dictionary = d["limits"]
	var route: Dictionary = JSON.parse_string(airfield.route_json(false))
	var landing: bool = String(d.get("task", "route")) == "landing"
	var circuit: bool = String(d.get("task", "route")) == "circuit"

	# Üstten rota haritası ve yan kesit
	var vis := UI.vbox(8)
	var rm := UcakCharts.RouteMap.new()
	rm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rm.custom_minimum_size = Vector2(300, 170)
	rm.set_route(route)
	vis.add_child(rm)
	var pf := UcakCharts.Profile.new()
	pf.custom_minimum_size = Vector2(300, 84)
	pf.set_route(route)
	vis.add_child(pf)
	var extra: Array = [UI.chip(_route_info(route, d), UI.MUTED, UI.PANEL2)]
	if not landing:
		extra.append(UI.chip("◯ rota noktası, yanında yüksekliği", UI.SKY_L, UI.PANEL2))

	var compass := "Pistteki nişan noktasının ve pistin sonunun uçağa göre nerede olduğunu: ileride mi, solda mı, aşağıda mı, ne kadar uzakta. Süzülüş yolunu çizmez." if landing \
		else "Sıradaki iki rota noktasının uçağa göre nerede olduğunu: ileride mi, solda mı, yukarıda mı, ne kadar uzakta. Pisti, ağaçları ya da yeri göstermez."
	if circuit:
		compass = "Sıradaki iki rota noktasının uçağa göre nerede olduğunu: ileride mi, solda mı, yukarıda mı, ne kadar uzakta. Son noktadan sonra pistteki nişan noktasını ve pistin sonunu gösterir."
	var inst := "Uçağın kendi hızını, ne kadar yatık ve eğik durduğunu, ne hızla döndüğünü, irtifasını, motorun gücünü ve tekerleklerin yere değip değmediğini."
	if circuit:
		inst += " Ayrıca radar irtifa ve dikey hız. ILS (pist ekseninden, süzülüş yolundan ve pist yönünden sapma) yalnızca son noktadan sonra çalışır."
	elif landing:
		inst += " İnişte ayrıca radar irtifa, dikey hız ve ILS: pist ekseninden ve süzülüş yolundan ne kadar saptığı, burnunun pist yönünden ne kadar döndüğü."
	inst += " Rüzgârı ölçmez: ancak savrulunca anlar."

	Brifing.build(self, app, {
		"visual": vis,
		"visual_title": "Yaklaşma ve pist" if landing else ("Meydan turu · üstten ve yandan" if circuit else "Rota · üstten ve yandan"),
		"visual_extra": extra,
		"senses": [["Pusula ne söyler?", compass], ["Göstergeler ne ölçer?", inst],
			["Neyi bilmiyor?", "Bu haritayı yalnızca sen görüyorsun. Uçak dünyayı pusulası ve göstergeleriyle bilir; uçmayı, kalkmayı, inmeyi hiç bilmiyor. Neyin iyi olduğunu ona yalnızca ödül söyler: hakem rotayı bilir, ödülü o verir."]],
		"rules": rules(d, route),
		"budget": ["%d TUR" % int(lim["rounds"]), "%d PARALEL UÇAK" % int(lim.get("max_planes", 64)),
			"BEYİN ≤ %d NÖRON" % int(lim["max_neurons"]), "TUR = UÇAK BAŞINA 5,1 SN"],
	})


static func _route_info(route: Dictionary, d: Dictionary) -> String:
	var rw: Dictionary = route.get("runway", {})
	var pist := "pist %d × %d m" % [int(rw.get("length", 800)), int(rw.get("width", 30))]
	var ld = route.get("landing", null)
	var wps: Array = route.get("waypoints", [])
	if UcakCharts.Yardim.circuit(route):
		return "%s · %d rota noktası, sonra iniş" % [pist, wps.size()]
	if ld is Dictionary:
		return "%s · yaklaşma %s km · süzülüş %s°" % [pist, UI.num(float(ld.get("start_dist", 1000.0)) / 1000.0, 1), UI.num(float(ld.get("glide_deg", 3.0)), 0)]
	var need := int(d.get("finish_waypoints", 0))
	var txt := "%s · %d rota noktası" % [pist, wps.size()]
	if need > wps.size():
		txt += " · %d noktaya var (döngü)" % need
	return txt


## Kuralların metinleri (sonuç ekranı da kullanır)
static func rules(d: Dictionary, route: Dictionary) -> Array:
	var out: Array = []
	var landing: bool = String(d.get("task", "route")) == "landing"
	var circuit: bool = String(d.get("task", "route")) == "circuit"
	var rw: Dictionary = route.get("runway", {})
	out.append("Burnu, pervanesi ya da kanat ucu yere değen uçak o denemeyi bitirir; tekerlekleri yere çok sert vurmak da kaza.")
	if landing:
		var ld: Dictionary = route.get("landing", {}) if route.get("landing", null) is Dictionary else {}
		out.append("Uçak pistin %s m gerisinde, %s m/s hızla, süzülüş yolunun üstünde başlar. Nişan noktası pist başından %d m ileride." % [UI.num(float(ld.get("start_dist", 1000.0)), 0), UI.num(float(ld.get("speed", 33.0)), 0), int(ld.get("aim_m", 250.0))])
		out.append("Pist %d m uzun, %d m geniş. Tekerlekler pistin dışında yere değerse deneme biter." % [int(rw.get("length", 800)), int(rw.get("width", 45))])
		out.append("Üç tekerlek de yerdeyken pistte 3 m/s'nin altına inen uçak \"indi\" sayılır. Gaz kolu yarının altındayken tekerlekler frenlenir.")
		var ea = d.get("exam_approach", null)
		if ea is Dictionary:
			var off: Array = ea.get("offset", [0, 0, 0])
			var parts: Array = []
			if absf(float(off[0])) > 0.5:
				parts.append("%s m %s" % [UI.num(absf(float(off[0])), 0), "solunda" if float(off[0]) > 0.0 else "sağında"])
			if absf(float(off[1])) > 0.5:
				parts.append("%s m %s" % [UI.num(absf(float(off[1])), 0), "yukarısında" if float(off[1]) > 0.0 else "aşağısında"])
			if parts.size() > 0:
				out.append("Sınavda uçak süzülüş yolunun %s başlar%s." % [" ve ".join(parts), (", burnu %s° yana dönük" % UI.num(absf(float(off[2])), 0)) if absf(float(off[2])) > 0.5 else ""])
		if bool(d.get("limits", {}).get("variety_option", false)):
			out.append("Garajda \"Çeşitli yaklaşmalar\" açıksa eğitim yaklaşmaları her seferinde biraz farklı yerden başlar.")
	elif circuit:
		var ld: Dictionary = route.get("landing", {}) if route.get("landing", null) is Dictionary else {}
		out.append("Uçak pistin başında durur; pist %d m uzun, %d m geniş." % [int(rw.get("length", 800)), int(rw.get("width", 45))])
		out.append("%d rota noktası sırayla geçilir: noktanın %s m yakınından geçmek yeter (bir küre). İlk noktadan sonra pistin dışına değen uçak denemeyi bitirir." % [route.get("waypoints", []).size(), UI.num(float(route.get("radius", 40.0)), 0)])
		out.append("Son noktadan sonra iniş başlar. Nişan noktası pist başından %d m ileride; üç tekerlek de yerdeyken pistte 3 m/s'nin altına inen uçak \"indi\" sayılır. Gaz kolu yarının altındayken tekerlekler frenlenir." % int(ld.get("aim_m", 250.0)))
		out.append("Sıradaki noktaya yaklaşacağına %d m uzaklaşan uçak rotadan çıkmış sayılır." % int(route.get("stray_m", 250.0)))
	else:
		var need := int(d.get("finish_waypoints", 0))
		out.append("Uçak pistin başında durur; pist %d m. Pistin bitiminden önce havalanmak gerekir." % int(rw.get("length", 800)))
		out.append("Rota noktalarına sırayla: noktanın %s m yakınından geçmek yeter (bir küre)." % UI.num(float(route.get("radius", 40.0)), 0))
		if need > 0:
			out.append("%d noktaya varınca rota biter." % need)
		out.append("Sıradaki noktadan 2,5 km uzaklaşan uçak kaybolmuş sayılır.")
	out.append("Bir deneme en fazla %d saniye." % int(d.get("episode_s", 60)))
	var w = d.get("exam_wind", null)
	if w is Dictionary:
		var mean: Array = w.get("mean", [0, 0])
		var sp := Vector2(float(mean[0]), float(mean[1])).length()
		out.append("Sınavda %s var: ortalama %s m/s, esintilerle %s m/s'ye kadar." % [wind_side(route, mean), UI.num(sp), UI.num(sp + float(w.get("gust", 0.0)))])
	if bool(d.get("always_wind", false)) and d.get("wind", null) is Dictionary:
		out.append("Eğitimde de rüzgâr esiyor.")
	return out


## Rüzgârın piste göre yönü (çekirdek düzleminde ortalama, estiği yön): "soldan yan rüzgâr" gibi
static func wind_side(route: Dictionary, mean: Array) -> String:
	var hd := float(route.get("runway", {}).get("heading", 0.0))
	var dir := Vector2(cos(hd), sin(hd))
	var left := Vector2(-dir.y, dir.x)
	var wv := Vector2(float(mean[0]), float(mean[1]))
	if wv.length() < 0.1:
		return "rüzgâr"
	# Rüzgâr nereden esiyor: estiği yönün tersi
	var from := -wv.normalized()
	var ahead := from.dot(dir)
	var side := from.dot(left)
	if absf(side) > absf(ahead):
		return "%s yan rüzgâr" % ("soldan" if side > 0.0 else "sağdan")
	return "karşıdan rüzgâr" if ahead > 0.0 else "arkadan rüzgâr"
