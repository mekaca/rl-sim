# Görev: kontrol noktalarından geçerek tur at.
# Ödül: bir kapıdan her geçişte puan.
KAPI = param(1.0, min=0.0, max=5.0, label="Kapı geçişi")

def reward(s):
    r = 0.0
    if s.gate_crossed:
        r += KAPI
    return r
