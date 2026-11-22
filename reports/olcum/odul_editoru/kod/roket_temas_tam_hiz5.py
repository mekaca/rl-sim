# Uzay Üssü · "Ayaklar yere değsin": iniş alanına yaklaştıkça ve alçaldıkça puan; ayaklar yere her
# değişte büyük ödül (ne kadar yumuşak değerse o kadar çok), kaza büyük ceza.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="İniş alanına yaklaşma (10 m başına)")
ALCALMA = param(1.0, min=0.0, max=5.0, label="Alçalma (10 m başına)")
TEMAS = param(30.0, min=0.0, max=200.0, label="Yere yumuşak değme")
KAZA = param(30.0, min=0.0, max=200.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.pad_progress / 10.0
    r += ALCALMA * s.descent / 10.0
    r -= 5.0 * max(0.0, s.descent_speed - 1.0 - 0.15 * s.altitude) * s.dt
    if s.landed and s.on_pad:
        r += TEMAS * max(0.0, 1.0 - s.max_impact / 3.5)
    if s.crashed:
        r -= KAZA
    return r
