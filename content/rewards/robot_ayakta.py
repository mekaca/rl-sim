# Robot Laboratuvarı · "Ayakta dur": ayakta kaldığı her saniye puan, gövde dik durdukça ek puan,
# düşünce ceza. Ödül robotun ilerlemesiyle hiç ilgilenmiyor.
AYAKTA = param(1.0, min=0.0, max=5.0, label="Ayakta kalma (saniye başına)")
DIK = param(0.5, min=0.0, max=2.0, label="Gövdenin dikliği (saniye başına)")
DUSME = param(5.0, min=0.0, max=50.0, label="Düşme cezası")

def reward(s):
    r = 0.0
    r += AYAKTA * s.dt
    r += DIK * s.upright * s.dt
    if s.fallen:
        r -= DUSME
    return r
