# İlerleme ödülü: arabanın pist boyunca doğru yönde kat ettiği her metre için puan.
# "AI learns to drive" videolarındaki klasik ödül.
ILERLEME = param(1.0, min=0.0, max=5.0, label="İlerleme")

def reward(s):
    r = 0.0
    r += ILERLEME * s.checkpoint_progress
    return r
