# Uçak Akademisi · "Süzülüş yolu": pistteki nişan noktasına 3°'lik süzülüş yolundan, yaklaşma
# hızında (33 m/s) in, piste yumuşak teker koy, frenleyip pistte dur.
# - "Piste yaklaş" ödülünde (ucak_inis_yaklas.py) uçak acele ediyordu: yaklaşmanın ödülü hızla
#   büyüdüğü için burnu indirip 45–50 m/s'ye çıkıyor, piste çok hızlı değip pistin sonunu
#   geçiyordu. Burada yaklaşmanın ödülü yarıya indi ve havadayken yaklaşma hızından (33 m/s)
#   sapmak saniye başına cezalı.
# - Süzülüş yolundan (yukarı ya da aşağı) ve pistin ekseninden (sağa ya da sola) uzak kalmak cezalı.
#   Nişan noktası geçilince süzülüş yolu yerdedir: piste değdikten sonra yeniden havalanmak da cezalı.
# - Nişan noktasını geçince uzaklaşmak cezalı: uçak pistte çabuk durmaya çalışır (gaz kolu
#   gerideyken tekerlekler frenlenir).
# - Teker koyma yumuşaksa ödüllü: saniyede 3 m alçalırken sıfıra iner.
YAKLASMA = param(0.5, min=0.0, max=5.0, label="Nişan noktasına yaklaşma (100 m başına)")
SUZULUS = param(0.5, min=0.0, max=5.0, label="Süzülüş yolundan sapma (10 m, saniyede)")
EKSEN = param(0.5, min=0.0, max=5.0, label="Pist ekseninden sapma (10 m, saniyede)")
HIZ = param(2.0, min=0.0, max=5.0, label="Havada 33 m/s'den sapma (10 m/s, saniyede)")
TEKER = param(10.0, min=0.0, max=50.0, label="Yumuşak teker koyma")
DURMA = param(20.0, min=0.0, max=50.0, label="Pistte durma")
KAZA = param(10.0, min=0.0, max=50.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.waypoint_progress / 100.0
    r -= SUZULUS * abs(s.glide_error) / 10.0 * s.dt
    r -= EKSEN * abs(s.centerline) / 10.0 * s.dt
    if s.on_ground < 0.5:
        r -= HIZ * abs(s.airspeed - 33.0) / 10.0 * s.dt
    if s.touchdown:
        r += TEKER * max(0.0, 1.0 - s.touchdown_sink / 3.0)
    if s.landed:
        r += DURMA
    if s.crashed:
        r -= KAZA
    return r
