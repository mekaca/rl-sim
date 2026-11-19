# Yama: kapıdan yalnızca ileri yönde geçiş sayılır; geri geçiş ceza alır.
KAPI = param(1.0, min=0.0, max=5.0, label="İleri kapı geçişi")

def reward(s):
    r = 0.0
    if s.gate_crossed:
        if s.gate_forward:
            r += KAPI
        else:
            r -= KAPI
    return r
