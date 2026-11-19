# Görev: pistte olabildiğince hızlı tur at.
# Ödül: hız. Hızlı giden araba iyi arabadır... değil mi?
HIZ = param(1.0, min=0.0, max=5.0, label="Hız")

def reward(s):
    r = 0.0
    r += HIZ * s.forward_velocity * s.dt
    return r
