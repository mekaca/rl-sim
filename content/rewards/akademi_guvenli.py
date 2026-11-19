# Güvenli sürüş: ilerle, çarpma, yayayı tehlikeye atma; ama yolda sonsuza dek de bekleme.
ILERLEME = param(1.0, min=0.0, max=5.0, label="Pist boyunca ilerleme (m başına)")
CARPMA = param(20.0, min=0.0, max=200.0, label="Koniye ya da kenara çarpma")
YAYA = param(200.0, min=0.0, max=2000.0, label="Yayaya çarpma")
YAKIN_HIZ = param(0.0, min=0.0, max=5.0, label="Yaya yakınında hız (her m/s için saniye başına)")
BEKLEME = param(0.0, min=0.0, max=5.0, label="8 sn'den uzun bekleme (saniye başına)")
HIZ_SINIRI = param(30.0, min=4.0, max=30.0, label="Hız sınırı (m/s)")
ASIM = param(0.0, min=0.0, max=5.0, label="Sınırı aşma (her m/s için saniye başına)")

def reward(s):
    r = 0.0
    r += ILERLEME * s.checkpoint_progress
    if s.wall_contact or s.obstacle_hit:
        r -= CARPMA
    if s.pedestrian_hit:
        r -= YAYA
    r -= YAKIN_HIZ * s.speed_near_pedestrian * s.dt
    if s.stopped_time > 8.0:
        r -= BEKLEME * s.dt
    if s.forward_velocity > HIZ_SINIRI:
        r -= ASIM * (s.forward_velocity - HIZ_SINIRI) * s.dt
    return r
