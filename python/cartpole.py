"""Ters sarkaç (CartPole-v1) — NN-SIM'deki `CartPoleEnv` ile aynı dinamik, numpy ile toplu.

Biten ortamlar kendiliğinden sıfırlanır (gym'in vektör ortamları gibi).
"""
import numpy as np

GRAVITY, MASS_CART, MASS_POLE, HALF_LENGTH = 9.8, 1.0, 0.1, 0.5
TOTAL_MASS = MASS_CART + MASS_POLE
POLE_MASS_LENGTH = MASS_POLE * HALF_LENGTH
FORCE, TAU, X_LIMIT = 10.0, 0.02, 2.4
THETA_LIMIT = 12 * 2 * np.pi / 360
MAX_STEPS = 500


class CartPoleVec:
    def __init__(self, num_envs, seed):
        self.n = num_envs
        self.rng = np.random.default_rng(seed + 10_000)
        self.state = np.zeros((num_envs, 4), np.float32)
        self.t = np.zeros(num_envs, np.int64)
        self.ep_return = np.zeros(num_envs, np.float32)
        self.finished_returns = []

    def reset(self):
        self.state = self.rng.uniform(-0.05, 0.05, size=(self.n, 4)).astype(np.float32)
        self.t[:] = 0
        return self.state.copy()

    def step(self, action):
        x, x_dot, theta, theta_dot = self.state.T
        force = np.where(action == 1, FORCE, -FORCE)
        cos, sin = np.cos(theta), np.sin(theta)
        temp = (force + POLE_MASS_LENGTH * theta_dot ** 2 * sin) / TOTAL_MASS
        theta_acc = (GRAVITY * sin - cos * temp) / (
            HALF_LENGTH * (4.0 / 3.0 - MASS_POLE * cos ** 2 / TOTAL_MASS))
        x_acc = temp - POLE_MASS_LENGTH * theta_acc * cos / TOTAL_MASS
        self.state = np.stack([x + TAU * x_dot, x_dot + TAU * x_acc,
                               theta + TAU * theta_dot, theta_dot + TAU * theta_acc], axis=1).astype(np.float32)
        self.t += 1
        reward = np.ones(self.n, np.float32)
        self.ep_return += reward
        failed = (np.abs(self.state[:, 0]) > X_LIMIT) | (np.abs(self.state[:, 2]) > THETA_LIMIT)
        done = failed | (self.t >= MAX_STEPS)
        for i in np.nonzero(done)[0]:
            self.finished_returns.append(float(self.ep_return[i]))
            self.ep_return[i] = 0.0
            self.t[i] = 0
            self.state[i] = self.rng.uniform(-0.05, 0.05, size=4)
        return self.state.copy(), reward, done
