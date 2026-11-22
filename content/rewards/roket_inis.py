# Uzay Üssü · "İn ve dur": iniş alanına yaklaştıkça ve alçaldıkça puan. Yere yaklaştıkça yavaşlamak
# gerekir: güvenli düşüş hızını (1 m/s + yüksekliğin %15'i) aşmak cezalı. Yakılan yakıt az da olsa
# cezalı: roket havada boşuna beklemez. Yere inip kıpırdamadan durmak büyük ödül; iniş alanının
# merkezine yakın ve yumuşak inmek ek ödül (bunlar iniş onaylanınca bir kez verilir). Kaza büyük ceza.
YAKLASMA = param(4.0, min=0.0, max=10.0, label="İniş alanına yaklaşma (10 m başına)")
ALCALMA = param(1.0, min=0.0, max=5.0, label="Alçalma (10 m başına)")
HIZ = param(2.0, min=0.0, max=10.0, label="Güvenli düşüş hızını aşma (m/s, saniyede)")
DIK = param(0.1, min=0.0, max=5.0, label="Yatma cezası (radyan, saniyede)")
YAKIT = param(0.1, min=0.0, max=2.0, label="Yakıt (kg başına)")
INIS = param(50.0, min=0.0, max=200.0, label="İnip durma")
ALAN = param(40.0, min=0.0, max=200.0, label="İniş alanının merkezine yakınlık (20 m'de sıfır)")
YUMUSAK = param(30.0, min=0.0, max=200.0, label="Yumuşak değme (3 m/s'de sıfır)")
KAZA = param(30.0, min=0.0, max=200.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.pad_progress / 10.0
    r += ALCALMA * s.descent / 10.0
    r -= HIZ * max(0.0, s.descent_speed - 1.0 - 0.15 * s.altitude) * s.dt
    r -= DIK * s.tilt * s.dt
    r -= YAKIT * s.fuel_burn
    if s.landed:
        r += INIS
    if s.landed:
        r += ALAN * max(0.0, 1.0 - s.pad_distance / 20.0)
    if s.landed:
        r += YUMUSAK * max(0.0, 1.0 - s.max_impact / 3.0)
    if s.crashed:
        r -= KAZA
    return r
