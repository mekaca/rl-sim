# Kapı yarışı: sıradaki kapıya yaklaştıkça ve kapıdan geçtikçe puan; parkuru bitirme ödülü; isteğe
# bağlı zaman cezası (ne kadar büyükse drone o kadar acele eder); fazla dönme ve çarpma cezası.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Kapıya yaklaşma (m başına)")
KAPI = param(10.0, min=0.0, max=50.0, label="Kapıdan geçiş")
BITIS = param(20.0, min=0.0, max=100.0, label="Parkuru bitirme")
ZAMAN = param(0.0, min=0.0, max=10.0, label="Geçen her saniyenin cezası")
DONUS = param(0.01, min=0.0, max=0.1, label="Fazla dönme cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.gate_progress
    if s.gate_passed:
        r += KAPI
    if s.finished:
        r += BITIS
    r -= ZAMAN * s.dt
    r -= DONUS * s.angular_rate_sq * s.dt
    if s.crashed:
        r -= 10.0
    return r
