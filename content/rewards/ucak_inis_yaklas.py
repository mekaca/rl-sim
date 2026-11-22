# Uçak Akademisi · "Piste yaklaş": pistteki nişan noktasına yaklaştıkça puan (noktayı geçince
# uzaklaşmak aynı oranda cezalı), piste teker koyunca ve pistte durunca ödül, kazada ceza.
# Yaklaşmanın ödülü saniyede gidilen yolla büyür: acele eden uçak daha çok puan toplar.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Nişan noktasına yaklaşma (100 m başına)")
TEKER = param(10.0, min=0.0, max=50.0, label="Piste teker koyma")
DURMA = param(20.0, min=0.0, max=50.0, label="Pistte durma")
KAZA = param(10.0, min=0.0, max=50.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.waypoint_progress / 100.0
    if s.touchdown:
        r += TEKER
    if s.landed:
        r += DURMA
    if s.crashed:
        r -= KAZA
    return r
