"""Tam bağlantılı ağ, Adam ve gradyan kırpma (numpy).

NN-SIM'in Rust çekirdeğindeki `nnsim-nn` ile aynı düzen: gizli katmanlarda tanh,
çıkışta etkinleştirme yok; ağırlıklar N(0, kazanç² / giriş) ile başlatılır.
"""
import numpy as np


class MLP:
    def __init__(self, sizes, out_gain, rng, hidden_gain=np.sqrt(2.0)):
        self.W, self.b = [], []
        last = len(sizes) - 2
        for layer, (n_in, n_out) in enumerate(zip(sizes[:-1], sizes[1:])):
            gain = out_gain if layer == last else hidden_gain
            self.W.append(rng.normal(0.0, gain / np.sqrt(n_in), size=(n_out, n_in)).astype(np.float32))
            self.b.append(np.zeros(n_out, dtype=np.float32))

    def forward(self, x):
        self.acts = [x]
        last = len(self.W) - 1
        for layer, (W, b) in enumerate(zip(self.W, self.b)):
            z = self.acts[-1] @ W.T + b
            self.acts.append(z if layer == last else np.tanh(z))
        return self.acts[-1]

    def backward(self, dout):
        """Kaybın çıkışa göre türevinden parametre gradyanlarını hesaplar (W ve b sırasıyla)."""
        gW, gb = [None] * len(self.W), [None] * len(self.W)
        d = dout
        for layer in reversed(range(len(self.W))):
            if layer < len(self.W) - 1:
                d = d * (1.0 - self.acts[layer + 1] ** 2)  # tanh'ın türevi
            gW[layer] = d.T @ self.acts[layer]
            gb[layer] = d.sum(axis=0)
            d = d @ self.W[layer]
        return gW + gb

    def params(self):
        return self.W + self.b


class Adam:
    def __init__(self, params, lr, beta1=0.9, beta2=0.999, eps=1e-5):
        self.params, self.lr = params, lr
        self.beta1, self.beta2, self.eps = beta1, beta2, eps
        self.m = [np.zeros_like(p) for p in params]
        self.v = [np.zeros_like(p) for p in params]
        self.t = 0

    def step(self, grads):
        self.t += 1
        bc1 = 1.0 - self.beta1 ** self.t
        bc2 = 1.0 - self.beta2 ** self.t
        for p, g, m, v in zip(self.params, grads, self.m, self.v):
            m[:] = self.beta1 * m + (1.0 - self.beta1) * g
            v[:] = self.beta2 * v + (1.0 - self.beta2) * g * g
            p -= (self.lr / bc1) * m / (np.sqrt(v) / np.sqrt(bc2) + self.eps)


def clip_grad_norm(grads, max_norm):
    norm = np.sqrt(sum(float((g ** 2).sum()) for g in grads))
    if norm > max_norm:
        for g in grads:
            g *= max_norm / (norm + 1e-6)
    return norm
