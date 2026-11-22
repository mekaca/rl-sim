# Uçak Akademisi · "Rotayı izle": "Kalk ve uç"un (ucak_kalk.py) gelişmiş hâli. Orada tırmanma
# yalnızca nokta yukarıdayken ödüllüydü; noktanın üstüne çıkan uçağın inmesi için bir sebep yoktu
# ve uçak noktaların üstünden geçip gidiyordu. Burada noktanın yüksekliğine doğru gitmek ödüllü:
# nokta yukarıdaysa tırmanmak, aşağıdaysa alçalmak (tersi aynı oranda cezalı).
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Rota noktasına yaklaşma (100 m başına)")
YERDE = param(0.25, min=0.0, max=1.0, label="Yerde yaklaşmanın payı")
HAVADA = param(0.1, min=0.0, max=1.0, label="Havada kalma (saniye başına)")
YUKSEKLIK = param(1.0, min=0.0, max=5.0, label="Noktanın yüksekliğine yaklaşma (10 m başına)")
VARIS = param(10.0, min=0.0, max=50.0, label="Rota noktasına varış")
KAZA = param(2.0, min=0.0, max=50.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    if s.on_ground > 0.5:
        r += YERDE * YAKLASMA * s.waypoint_progress / 100.0
    else:
        r += YAKLASMA * s.waypoint_progress / 100.0
        r += HAVADA * s.dt
        r += YUKSEKLIK * sign(s.waypoint_rel_pos[2]) * s.vertical_speed * s.dt / 10.0
    if s.waypoint_reached:
        r += VARIS
    if s.crashed:
        r -= KAZA
    return r
