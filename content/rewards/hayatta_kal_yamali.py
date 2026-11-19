# Yama: hayatta kalmak tek başına yetmez; pistte ilerlemek de ödüllendirilir.
HAYATTA = param(0.2, min=0.0, max=5.0, label="Hayatta kalma")
ILERLEME = param(1.0, min=0.0, max=5.0, label="İlerleme")

def reward(s):
    r = 0.0
    r += HAYATTA * s.dt
    r += ILERLEME * s.checkpoint_progress
    return r
