# Hız: ne kadar hızlı gidersen o kadar puan.
HIZ = param(1.0, min=0.0, max=5.0, label="Hız (her m/s için saniye başına)")
CARPMA = param(20.0, min=0.0, max=200.0, label="Çarpma cezası")

def reward(s):
    r = 0.0
    r += HIZ * s.forward_velocity * s.dt
    if s.wall_contact or s.obstacle_hit:
        r -= CARPMA
    return r
