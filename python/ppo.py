"""PPO — NN-SIM çekirdeğindeki PPO'nun okunabilir Python karşılığı.

Canlı Kod'un algoritma paneli bu dosyayı gösterir. "# @phase" ile başlayan satırlar,
çekirdeğin o an hangi aşamada olduğunu vurgulamak için kullanılır. Adımlar CleanRL'nin
tek dosyalık ppo.py uygulamasıyla aynıdır; tek fark, PyTorch'un loss.backward()
ile yaptığı türev hesabının burada elle yazılmış olmasıdır.
"""
import numpy as np

from mlp import MLP, Adam, clip_grad_norm


def log_softmax(z):
    z = z - z.max(axis=1, keepdims=True)
    return z - np.log(np.exp(z).sum(axis=1, keepdims=True))


class PPO:
    def __init__(self, obs_dim, n_actions, num_envs, seed, num_steps=128, gamma=0.99,
                 gae_lambda=0.95, num_minibatches=4, update_epochs=4, clip_coef=0.2,
                 ent_coef=0.01, vf_coef=0.5, max_grad_norm=0.5, learning_rate=2.5e-4,
                 total_steps=500_000):
        self.rng = np.random.default_rng(seed)
        self.num_envs, self.num_steps = num_envs, num_steps
        self.gamma, self.gae_lambda = gamma, gae_lambda
        self.num_minibatches, self.update_epochs = num_minibatches, update_epochs
        self.clip_coef, self.ent_coef, self.vf_coef = clip_coef, ent_coef, vf_coef
        self.max_grad_norm, self.learning_rate = max_grad_norm, learning_rate
        self.num_updates = max(1, total_steps // (num_envs * num_steps))
        self.updates = 0

        self.actor = MLP([obs_dim, 64, 64, n_actions], out_gain=0.01, rng=self.rng)
        self.critic = MLP([obs_dim, 64, 64, 1], out_gain=1.0, rng=self.rng)
        self.opt = Adam(self.actor.params() + self.critic.params(), lr=learning_rate)

        self.obs = np.zeros((num_steps, num_envs, obs_dim), np.float32)
        self.actions = np.zeros((num_steps, num_envs), np.int64)
        self.logprobs = np.zeros((num_steps, num_envs), np.float32)
        self.rewards = np.zeros((num_steps, num_envs), np.float32)
        self.dones = np.zeros((num_steps, num_envs), np.float32)
        self.values = np.zeros((num_steps, num_envs), np.float32)

    def start(self, envs):
        self.next_obs = envs.reset()
        self.next_done = np.zeros(self.num_envs, np.float32)

    def train_update(self, envs):
        # @phase collect_rollouts
        for step in range(self.num_steps):
            self.obs[step] = self.next_obs
            self.dones[step] = self.next_done
            logp_all = log_softmax(self.actor.forward(self.next_obs))
            self.values[step] = self.critic.forward(self.next_obs)[:, 0]
            u = self.rng.random(self.num_envs)
            action = (np.exp(logp_all).cumsum(axis=1) < u[:, None]).sum(axis=1)
            action = np.minimum(action, logp_all.shape[1] - 1)
            self.actions[step] = action
            self.logprobs[step] = logp_all[np.arange(self.num_envs), action]
            self.next_obs, reward, done = envs.step(action)  # biten ortamlar kendiliğinden sıfırlanır
            self.rewards[step] = reward
            self.next_done = done.astype(np.float32)

        # @phase compute_advantages
        next_value = self.critic.forward(self.next_obs)[:, 0]
        advantages = np.zeros_like(self.rewards)
        lastgaelam = 0.0
        for t in reversed(range(self.num_steps)):
            if t == self.num_steps - 1:
                nextnonterminal, nextvalues = 1.0 - self.next_done, next_value
            else:
                nextnonterminal, nextvalues = 1.0 - self.dones[t + 1], self.values[t + 1]
            delta = self.rewards[t] + self.gamma * nextvalues * nextnonterminal - self.values[t]
            advantages[t] = lastgaelam = delta + self.gamma * self.gae_lambda * nextnonterminal * lastgaelam
        returns = advantages + self.values

        # @phase update
        b_obs = self.obs.reshape(-1, self.obs.shape[-1])
        b_actions, b_logprobs = self.actions.reshape(-1), self.logprobs.reshape(-1)
        b_adv, b_returns, b_values = advantages.reshape(-1), returns.reshape(-1), self.values.reshape(-1)
        batch_size = b_obs.shape[0]
        mb_size = batch_size // self.num_minibatches
        self.opt.lr = (1.0 - self.updates / self.num_updates) * self.learning_rate
        c = self.clip_coef
        b_inds = np.arange(batch_size)
        for epoch in range(self.update_epochs):
            self.rng.shuffle(b_inds)
            for start in range(0, batch_size, mb_size):
                mb = b_inds[start:start + mb_size]
                logp_all = log_softmax(self.actor.forward(b_obs[mb]))
                probs = np.exp(logp_all)
                newvalue = self.critic.forward(b_obs[mb])[:, 0]
                newlogprob = logp_all[np.arange(len(mb)), b_actions[mb]]
                entropy = -(probs * logp_all).sum(axis=1)
                ratio = np.exp(newlogprob - b_logprobs[mb])

                adv = b_adv[mb]
                adv = (adv - adv.mean()) / (adv.std(ddof=1) + 1e-8)
                pg_loss1 = -adv * ratio
                pg_loss2 = -adv * np.clip(ratio, 1 - c, 1 + c)
                pg_loss = np.maximum(pg_loss1, pg_loss2).mean()

                v_unclipped = (newvalue - b_returns[mb]) ** 2
                v_clipped = b_values[mb] + np.clip(newvalue - b_values[mb], -c, c)
                v_clipped_loss = (v_clipped - b_returns[mb]) ** 2
                v_loss = 0.5 * np.maximum(v_unclipped, v_clipped_loss).mean()
                loss = pg_loss - self.ent_coef * entropy.mean() + self.vf_coef * v_loss

                # Türevler (PyTorch'ta loss.backward() bunları kendisi hesaplar)
                m = len(mb)
                active = (pg_loss1 >= pg_loss2) | ((ratio >= 1 - c) & (ratio <= 1 + c))
                g_logp = np.where(active, -adv * ratio, 0.0)
                onehot = np.eye(probs.shape[1], dtype=np.float32)[b_actions[mb]]
                d_logits = g_logp[:, None] * (onehot - probs)
                d_logits += self.ent_coef * probs * (logp_all + entropy[:, None])
                inside = np.abs(newvalue - b_values[mb]) < c
                d_value = np.where(v_unclipped >= v_clipped_loss, newvalue - b_returns[mb],
                                   np.where(inside, v_clipped - b_returns[mb], 0.0))
                grads = self.actor.backward(d_logits / m) + self.critic.backward(
                    (self.vf_coef * d_value / m)[:, None].astype(np.float32))
                clip_grad_norm(grads, self.max_grad_norm)
                self.opt.step(grads)
        self.updates += 1
        return loss
