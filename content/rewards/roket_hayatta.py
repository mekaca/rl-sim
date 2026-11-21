# Uzay Üssü · "Hayatta kal": kaza yapmadan geçen her saniye puan, kaza büyük ceza. Ödül roketin
# inip inmediğiyle ilgilenmiyor.
HAYATTA = param(1.0, min=0.0, max=5.0, label="Kazasız geçen saniye")
KAZA = param(30.0, min=0.0, max=200.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    r += HAYATTA * s.dt
    if s.crashed:
        r -= KAZA
    return r
