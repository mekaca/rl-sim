# Hedefte asılı kal: hedefe yaklaştıkça puan, uzak kaldıkça küçük ceza, hedefin içindeyken ek puan;
# fazla dönme ve düşme cezası.
YAKLASMA = param(2.0, min=0.0, max=5.0, label="Hedefe yaklaşma (m başına)")
UZAKLIK = param(0.5, min=0.0, max=5.0, label="Hedeften uzaklık (m × saniye cezası)")
ICINDE = param(2.0, min=0.0, max=10.0, label="Hedefin içinde (saniye başına)")
SAKINLIK = param(0.02, min=0.0, max=0.2, label="Fazla dönme cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.gate_progress
    r -= UZAKLIK * s.target_dist * s.dt
    if s.inside:
        r += ICINDE * s.dt
    r -= SAKINLIK * s.angular_rate_sq * s.dt
    if s.crashed:
        r -= 10.0
    return r
