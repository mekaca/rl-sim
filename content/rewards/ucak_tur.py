# Uçak Akademisi · "Tam tur": kalkış, rota ve iniş tek bir ödülde.
# - Rotada: sıradaki noktaya yaklaşmak, havada kalmak, noktanın yüksekliğine gelmek ve noktaya varmak
#   ödüllü. Yaklaşma puanı pistte hızlanırken de işler, öbür ikisi havadayken.
# - Son noktadan sonra (on_final): süzülüş yolunda ve pist ekseninde geçen her saniye puan, sapma 40 m
#   olunca sıfır. Havadayken 33 m/s'den sapmak cezalı; yumuşak teker koymak ve pistte durmak ödüllü.
# - Kaza cezalı, inişte beş katı.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Hedefe yaklaşma (100 m başına)")
HAVADA = param(0.1, min=0.0, max=1.0, label="Rotada havada kalma (saniye başına)")
YUKSEKLIK = param(1.0, min=0.0, max=5.0, label="Noktanın yüksekliğine gelme (10 m başına)")
VARIS = param(10.0, min=0.0, max=50.0, label="Rota noktasına varış")
SUZULUS = param(1.0, min=0.0, max=5.0, label="Süzülüş yolunda ve eksende kalma (saniye başına)")
HIZ = param(2.0, min=0.0, max=5.0, label="İnişte 33 m/s'den sapma (10 m/s, saniyede)")
TEKER = param(10.0, min=0.0, max=50.0, label="Yumuşak teker koyma")
DURMA = param(20.0, min=0.0, max=50.0, label="Pistte durma")
KAZA = param(2.0, min=0.0, max=20.0, label="Kaza cezası (inişte beş katı)")

def reward(s):
    r = 0.0
    if s.waypoint_reached:
        r += VARIS
    if s.on_final < 0.5:
        r += YAKLASMA * s.waypoint_progress / 100.0
        if s.on_ground < 0.5:
            r += HAVADA * s.dt
            r += YUKSEKLIK * sign(s.waypoint_rel_pos[2]) * s.vertical_speed * s.dt / 10.0
        if s.crashed:
            r -= KAZA
    else:
        r += YAKLASMA * 0.5 * s.waypoint_progress / 100.0
        r += SUZULUS * (1.0 - min(abs(s.glide_error), 40.0) / 40.0) * s.dt
        r += SUZULUS * (1.0 - min(abs(s.centerline), 40.0) / 40.0) * s.dt
        if s.on_ground < 0.5:
            r -= HIZ * abs(s.airspeed - 33.0) / 10.0 * s.dt
        if s.touchdown:
            r += TEKER * max(0.0, 1.0 - s.touchdown_sink / 3.0)
        if s.landed:
            r += DURMA
        if s.crashed:
            r -= KAZA * 5.0
    return r
