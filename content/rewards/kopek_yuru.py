# Dört bacaklı robot: düşmeden ileri yürü.
ILERI = param(1.0, min=0.0, max=5.0, label="İleri hız")
AYAKTA = param(0.5, min=0.0, max=2.0, label="Ayakta kalma")
ENERJI = param(0.02, min=0.0, max=0.2, label="Enerji cezası")
YANA = param(0.5, min=0.0, max=2.0, label="Yana kayma cezası")

def reward(s):
    r = 0.0
    r += ILERI * s.forward_velocity * s.dt
    r += AYAKTA * s.dt
    r -= ENERJI * s.action_sq_sum * s.dt
    r -= YANA * abs(s.lateral_velocity) * s.dt
    if s.fallen:
        r -= 5.0
    return r
