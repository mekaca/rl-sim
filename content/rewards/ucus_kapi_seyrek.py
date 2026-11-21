# Yalnızca kapı: drone bir kapıdan geçince puan alır; çarpınca ceza.
KAPI = param(10.0, min=0.0, max=50.0, label="Kapıdan geçiş")

def reward(s):
    r = 0.0
    if s.gate_passed:
        r += KAPI
    if s.crashed:
        r -= 5.0
    return r
