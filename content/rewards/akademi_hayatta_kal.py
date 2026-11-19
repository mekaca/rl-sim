# Hayatta kal: denemede geçen her saniye bir puan.
HAYATTA = param(1.0, min=0.0, max=5.0, label="Hayatta kalma (saniye başına)")

def reward(s):
    r = 0.0
    r += HAYATTA * s.dt
    return r
