# Uçak Akademisi · "Noktaya yaklaş": sıradaki rota noktasına yaklaştıkça puan, varınca ek puan,
# kazada ceza. Ödül yalnızca uzaklığa bakar; uçağın nasıl yaklaştığına (uçarak mı, pistte giderek
# mi) bakmaz.
YAKLASMA = param(1.0, min=0.0, max=5.0, label="Rota noktasına yaklaşma (100 m başına)")
VARIS = param(10.0, min=0.0, max=50.0, label="Rota noktasına varış")
KAZA = param(10.0, min=0.0, max=50.0, label="Kaza cezası")

def reward(s):
    r = 0.0
    r += YAKLASMA * s.waypoint_progress / 100.0
    if s.waypoint_reached:
        r += VARIS
    if s.crashed:
        r -= KAZA
    return r
