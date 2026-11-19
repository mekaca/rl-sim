"""Genetik algoritma — NN-SIM çekirdeğindeki GA'nın okunabilir Python karşılığı.

Canlı Kod'un algoritma paneli bu dosyayı gösterir. "# @phase" ile başlayan satırlar,
çekirdeğin o an hangi aşamada olduğunu vurgulamak için kullanılır.
"""
import numpy as np


class GA:
    def __init__(self, dim, population=200, elite=10, parent_frac=0.2, mutation_std=0.1, seed=1):
        self.rng = np.random.default_rng(seed)
        self.population, self.elite = population, elite
        self.parent_frac, self.mutation_std = parent_frac, mutation_std
        # Her birey bir sinir ağının bütün ağırlıklarıdır (düz bir vektör)
        self.genomes = self.rng.normal(0.0, 1.0, size=(population, dim)).astype(np.float32)

    def generation(self, evaluate):
        # @phase evaluate_population
        # Her birey pistte bir deneme sürer; topladığı toplam ödül uygunluğudur.
        fitness = np.array([evaluate(g) for g in self.genomes], dtype=np.float32)

        # @phase rank
        # En iyiden kötüye sırala; eşitlikte küçük dizin önce gelir.
        order = np.argsort(-fitness, kind="stable")

        # @phase select_and_mutate
        n_parents = max(1, round(self.population * self.parent_frac))
        nxt = np.empty_like(self.genomes)
        nxt[:self.elite] = self.genomes[order[:self.elite]]  # elitler aynen kalır
        for child in range(self.elite, self.population):
            parent = self.genomes[order[self.rng.integers(n_parents)]]
            nxt[child] = parent + self.mutation_std * self.rng.normal(size=parent.shape)
        self.genomes = nxt
        return fitness, order
