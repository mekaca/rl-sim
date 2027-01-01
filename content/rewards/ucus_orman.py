# Ormandan geç: sıradaki kapıya yaklaştıkça ve kapıdan geçtikçe puan, parkuru bitirince ödül; hız sınırını
# aşmak, fazla dönmek ve çarpmak cezalı.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Kapıya yaklaşma (m başına)")
KAPI = param(5.0, min=0.0, max=50.0, label="Kapıdan geçiş")
BITIS = param(20.0, min=0.0, max=100.0, label="Parkuru bitirme")
DONUS = param(0.01, min=0.0, max=0.1, label="Fazla dönme cezası")
CARPMA = param(10.0, min=0.0, max=50.0, label="Çarpma cezası")
HIZ = param(2.0, min=0.0, max=10.0, label="Hız sınırını aşma (m/s × saniye cezası)")
SINIR = param(6.0, min=2.0, max=20.0, label="Hız sınırı (m/s)")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.gate_progress
    if s.gate_passed:
        r += KAPI
    if s.finished:
        r += BITIS
    r -= DONUS * s.angular_rate_sq * s.dt
    r -= HIZ * max(0.0, s.speed - SINIR) * s.dt
    if s.crashed:
        r -= CARPMA
    return r
