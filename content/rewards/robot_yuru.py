# Robot Laboratuvarı · "Yürü": ileri gittikçe puan (metre başına), ayakta kaldığı her saniye küçük
# puan, yana kayma ve düşme cezalı.
ILERI = param(1.0, min=0.0, max=5.0, label="İleri yürüme (metre başına)")
AYAKTA = param(0.5, min=0.0, max=2.0, label="Ayakta kalma (saniye başına)")
YANA = param(0.5, min=0.0, max=2.0, label="Yana kayma cezası")
DUSME = param(5.0, min=0.0, max=50.0, label="Düşme cezası")

def reward(s):
    r = 0.0
    r += ILERI * s.forward_velocity * s.dt
    r += AYAKTA * s.dt
    r -= YANA * abs(s.lateral_velocity) * s.dt
    if s.fallen:
        r -= DUSME
    return r
