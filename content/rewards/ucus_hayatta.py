# Havada kal: düşmeden geçen her saniye puan. Nerede durduğu önemli değil.
HAYATTA = param(1.0, min=0.0, max=5.0, label="Havada geçen saniye")

def reward(s):
    r = 0.0
    r += HAYATTA * s.dt
    if s.crashed:
        r -= 10.0
    return r
