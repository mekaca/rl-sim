# Verimli yarış: kapı yarışının ödülüne harcanan enerjinin cezası eklenir. Enerji itkiyle ve hızın
# küpüyle (hava direnci) artar: tam gaz uçan drone pilini erken bitirir. Enerji cezası onu hızla pil
# arasında denge kurmaya zorlar. Çarpma cezası büyük: yoksa "hiç uçmamak" en ucuz yol olur.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Kapıya yaklaşma (m başına)")
KAPI = param(10.0, min=0.0, max=50.0, label="Kapıdan geçiş")
BITIS = param(40.0, min=0.0, max=100.0, label="Parkuru bitirme")
ENERJI = param(0.008, min=0.0, max=0.05, label="Harcanan enerji (J başına)")
CARPMA = param(30.0, min=0.0, max=100.0, label="Çarpma ya da pilin bitmesi")
DONUS = param(0.01, min=0.0, max=0.1, label="Fazla dönme cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.gate_progress
    if s.gate_passed:
        r += KAPI
    if s.finished:
        r += BITIS
    r -= ENERJI * s.energy
    r -= DONUS * s.angular_rate_sq * s.dt
    if s.crashed:
        r -= CARPMA
    return r
