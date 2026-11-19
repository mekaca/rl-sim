# Yama: yalnızca pist boyunca, doğru yönde kazanılan hız sayılır.
HIZ = param(1.0, min=0.0, max=5.0, label="Pist yönünde hız")

def reward(s):
    r = 0.0
    r += HIZ * s.checkpoint_progress
    return r
