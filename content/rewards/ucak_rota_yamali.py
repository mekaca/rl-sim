# Pervaneli uçak, yamalı ödül. Yalnızca yaklaşmayı ödüllendiren sürüm (ucak_rota.py) uçağa
# uçmak yerine pistte rota noktasının altına kadar taksi yaptırıyordu. Yamalar:
# - yerdeyken yaklaşmanın yalnızca küçük bir payı sayılır (uçak pistte hızlanmayı öğrensin,
#   ama taksiyle yetinmesin); havada geçen her saniye ödüllü;
# - sıradaki nokta yukarıdayken tırmanmak ödüllü; inmek aynı oranda cezalı olduğu için inip
#   çıkarak puan toplanamaz. Noktanın üstüne çıkmak ödül getirmez (yoksa durmadan tırmanıyordu);
# - kaza cezası küçük: 10 olunca ajan uçmaktan "korkup" pistte bekliyordu.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Rota noktasına yaklaşma (100 m başına)")
YERDE = param(0.25, min=0.0, max=1.0, label="Yerde yaklaşmanın payı")
HAVADA = param(0.1, min=0.0, max=1.0, label="Havada kalma (saniye başına)")
TIRMANMA = param(1.0, min=0.0, max=5.0, label="Tırmanma (10 m başına)")
VARIS = param(10.0, min=0.0, max=50.0, label="Rota noktasına varış")
KAZA = param(2.0, min=0.0, max=50.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    if s.on_ground > 0.5:
        r += YERDE * YAKLASMA * s.waypoint_progress / 100.0
    else:
        r += YAKLASMA * s.waypoint_progress / 100.0
        r += HAVADA * s.dt
        if s.waypoint_rel_pos[2] > 0.0:
            r += TIRMANMA * s.vertical_speed * s.dt / 10.0
    if s.waypoint_reached:
        r += VARIS
    if s.crashed:
        r -= KAZA
    return r
