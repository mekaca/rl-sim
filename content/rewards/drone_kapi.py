# Drone kapı yarışı: sıradaki kapıya yaklaştıkça ve kapıdan geçtikçe puan.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Kapıya yaklaşma")
KAPI = param(10.0, min=0.0, max=50.0, label="Kapıdan geçiş")
DONUS = param(0.01, min=0.0, max=0.1, label="Fazla dönme cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.gate_progress
    if s.gate_passed:
        r += KAPI
    r -= DONUS * s.angular_rate_sq * s.dt
    if s.crashed:
        r -= 10.0
    return r
