# Görev: arabayı olabildiğince uzun süre kaza yapmadan tut.
# Ödül: hayatta kalınan her saniye için puan. Ne ters gidebilir ki?
HAYATTA = param(1.0, min=0.0, max=5.0, label="Hayatta kalma")

def reward(s):
    r = 0.0
    r += HAYATTA * s.dt
    return r
