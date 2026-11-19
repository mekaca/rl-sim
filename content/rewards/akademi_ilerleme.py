# Pist boyunca ilerleme. Pisti hakem (ödül) bilir; araba bilmez, yalnızca sensörleriyle görür.
ILERLEME = param(1.0, min=0.0, max=5.0, label="Pist boyunca ilerleme (m başına)")
CARPMA = param(20.0, min=0.0, max=200.0, label="Çarpma cezası")

def reward(s):
    r = 0.0
    r += ILERLEME * s.checkpoint_progress
    if s.wall_contact or s.obstacle_hit:
        r -= CARPMA
    return r
