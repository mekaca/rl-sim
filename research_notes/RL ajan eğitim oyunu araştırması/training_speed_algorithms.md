# How fast can player-designed agents learn in a game? RL vs neuroevolution: sample counts, simulation throughput, network size, reliability and determinism

Research date: 18 November 2026. Every number below carries the hardware and settings its source gives. Where a source gives no hardware, the bullet says so. Bullets under "Inferences" are this researcher's reasoning or own measurements, not published facts. Notes are in English; the final report will be in Turkish.

Method note: the shared web-search budget ran out late in this session. Several creator-specific items (Code Bullet, AI Warehouse, Pezzza's Work) and the AWS DeepRacer service status could not be searched further. They are listed under Gaps.

---

## 1. Steps, episodes and wall-clock time needed by PPO / DQN / SAC / A2C / NEAT / GA / CMA-ES / ES on simple control tasks and "AI learns to drive" setups

### Takeaway
For CartPole-class tasks, tuned gradient RL needs about 50k–500k environment steps. For LunarLander or a simple ray-sensor car it needs about 0.1–1M steps, and for BipedalWalker 0.5–5M. Neuroevolution needs a few to a few hundred generations of 50–1000 individuals. Hobby "AI learns to drive" projects with 3–8 distance sensors usually get a car around a track in roughly 2–50 generations. Wall-clock time depends mostly on simulator speed. Python RL libraries on CPU run at hundreds to thousands of steps per second, so 1M steps takes minutes to an hour. Real-time 3D games (Trackmania) need hours to hundreds of hours. Fast custom 2D simulators make second-to-minute training plausible.

### Cited Findings

**Gradient RL: RL Baselines3 Zoo benchmark (tuned hyperparameters)**

Each row is the final mean reward and the training budget. Each entry is a single run evaluated with the deterministic policy, and the page says it is "not a quantitative benchmark". The page lists no hardware. — [RL Zoo benchmark.md](https://github.com/DLR-RM/rl-baselines3-zoo/blob/master/benchmark.md)

- **CartPole-v1:** all of these reach the maximum score of 500.
  - DQN at 50k steps
  - ARS (augmented random search, a simple population/random-search method) at 50k steps
  - QR-DQN at 50k steps
  - PPO at 100k steps
  - TRPO at 100k steps
  - A2C at 500k steps
- **LunarLander-v2 (discrete):**
  - DQN reaches 154 ± 79 at 100k steps.
  - A2C reaches 156 ± 80 at 200k steps.
  - PPO reaches 242 ± 32 at 1M steps.
  - QR-DQN reaches only 70 ± 225 at 100k steps.
- **LunarLanderContinuous-v2:**
  - TRPO: 262 at 200k steps
  - DDPG: 230 at 300k steps
  - TD3: 207 at 300k steps
  - SAC: 260 at 500k steps
  - TQC: 278 at 500k steps
  - PPO: 271 at 1M steps
  - ARS: 168 at 2M steps
  - A2C: 84 at 5M steps
- **BipedalWalker-v3:**
  - SAC: 298 at 500k steps
  - TQC: 330 at 500k steps
  - TD3: 306 at 1M steps
  - PPO: 288 at 5M steps
  - A2C: 300 at 5M steps
- **BipedalWalkerHardcore-v3:**
  - TQC: 235 at 2M steps
  - PPO: 122 at 100M steps
  - A2C: 96 at 200M steps
  - SAC: 4 at 10M steps
  - TD3: −98 at 10M steps
- **CarRacing-v0 (pixel observations):**
  - PPO: 154 ± 74 at 4M steps
  - PPO-LSTM: 863 ± 97 at 4M steps
- **MountainCar-v0:** DQN reaches −101 at 120k steps; PPO and A2C need 1M steps.

**Gradient RL: CleanRL and Stable-Baselines3**

- CleanRL's reference `ppo.py` defaults (discrete actions):
  - CartPole-v1 with `total_timesteps=500000` and 4 parallel envs × 128 steps per rollout
  - lr 2.5e-4, 4 update epochs, 4 minibatches, clip 0.2, entropy coefficient 0.01, γ 0.99, GAE λ 0.95
  - Separate actor and critic MLPs, each 2×64 with tanh, orthogonal initialization, actor output layer initialized with std 0.01
  - Source: [CleanRL ppo.py](https://github.com/vwxyzjn/cleanrl/blob/master/cleanrl/ppo.py)
- CleanRL reports `ppo.py` on CartPole-v1 at 490.04 ± 6.12 (openai/baselines: 497.54 ± 4.02). Its classic-control benchmark commands pass `--no_cuda`, so those runs were CPU-only. The docs give runtime only as plots, with no hardware listed. — [CleanRL PPO docs](https://docs.cleanrl.dev/rl-algorithms/ppo/)
- CleanRL's Isaac Gym PPO table gives these training times on an NVIDIA RTX A6000 in a 24-core machine. The table does not make clear whether the times are for CleanRL's code or rl_games. — [CleanRL PPO docs](https://docs.cleanrl.dev/rl-algorithms/ppo/)
  - Cartpole: 40 s
  - Ant: 240 s
  - Humanoid: 350 s
  - ShadowHand: 130 min
  - AllegroHand: 200 min
- Stable-Baselines3 algorithm advice: [SB3 RL tips](https://stable-baselines3.readthedocs.io/en/master/guide/rl_tips.html)
  - Discrete actions, single process: DQN.
  - Discrete actions, multiprocess: PPO or A2C.
  - Continuous actions, single process: SAC, TD3, CrossQ or TQC.
  - Continuous actions, multiprocess: PPO, TRPO or A2C.
  - "DQN is usually slower to train (regarding wall clock time) but is the most sample efficient."
  - If wall-clock time matters, prefer A2C/PPO.
  - SBX (SB3 + JAX) "can be up to 20x faster than SB3 PyTorch".
- Slime Volleyball (2-player physics game; state observations). Source: [slimevolleygym TRAINING.md](https://github.com/hardmaru/slimevolleygym/blob/master/TRAINING.md)
  - Over 17 single-thread PPO runs against the built-in AI, the best reached a positive score in 1.274M steps and the median needed 2.998M.
  - Training took "about 1 hour per 1M steps on a single CPU machine".
  - The best result came from multi-process PPO on a 96-core machine.

**Neuroevolution**

- NEAT (original paper; population 150 unless noted). Source: [Stanley & Miikkulainen 2002, NEAT](https://www.cse.unr.edu/~sushil/class/gas/papers/NEAT.pdf)
  - XOR: solved in an average of 32 generations (4,755 networks evaluated, std 2,553). It failed in 0 of 100 runs; the worst run needed 13,459 evaluations.
  - Double pole balancing with velocities, evaluations needed:

    | Method | Evaluations (generations) |
    |---|---|
    | NEAT | 3,600 (24) |
    | ESP | 3,800 |
    | SANE | 12,600 |
    | Conventional NE | 80,000 |
    | Evolutionary programming | 307,200 |

  - Double pole balancing without velocities (population 1,000), evaluations needed:

    | Method | Evaluations |
    |---|---|
    | NEAT | 33,184 |
    | ESP | 169,466 |
    | Cellular Encoding | 840,000 |

- OpenAI-style ES (Salimans et al. 2017). Source: [ES paper, arXiv 1703.03864](https://arxiv.org/abs/1703.03864)
  - MuJoCo, using the same 2×64 tanh MLP as TRPO: ES matched TRPO's 5M-step final performance with "less than 10x penalty in sample complexity on the hard environments (Hopper and Walker2d)" and "up to 3x better sample complexity" on simple ones.
  - Ratio of ES timesteps to TRPO timesteps needed to reach 100% of TRPO's progress:

    | Environment | Ratio |
    |---|---|
    | HalfCheetah | 0.58 |
    | InvertedPendulum | 0.88 |
    | Hopper | 6.94 |
    | Walker2d | 7.88 |

  - 3D Humanoid:
    - one 18-core machine, about 11 hours (657 min)
    - 80 machines with 1,440 CPU cores, 10 minutes
    - speedup is linear in cores
  - Atari: 1B frames per game on 720 CPUs, about 1 hour per game. ES beat published A3C on 23 games and was worse on 28.
- Deep GA (Uber, simple genetic algorithm):
  - It evolved networks with more than 4M parameters.
  - It trained Atari in about 4 hours on one desktop, or about 1 hour on 720 cores.
  - Source: [Such et al., arXiv 1712.06567](https://arxiv.org/abs/1712.06567)
- CMA-ES on CarRacing (World Models). Source: [World Models](https://worldmodels.github.io/)
  - The controller had only 867 parameters on top of a learned vision/memory model.
  - It ran with population 64, 16 rollouts per candidate and about 1,800 generations on a 64-core CPU VM.
  - Score: 906 ± 21. Baselines scored DQN 343 and A3C 591–652.
- estool (CMA-ES):
  - pybullet Racecar trained in about 5 minutes (50 generations) on a 2014 MacBook Pro with 8 cores and 32 workers. — [otoro.net, Evolving Stable Strategies](https://blog.otoro.net/2017/11/12/evolving-stable-strategies/)
  - CartPole swing-up exceeded 900 after 400 generations. — [estool README](https://github.com/hardmaru/estool)
- BipedalWalkerHardcore with PEPG (an ES variant). Source: [otoro.net](https://blog.otoro.net/2017/11/12/evolving-stable-strategies/)
  - Averaging each fitness over 16 rollouts gave a policy scoring over 300 on average.
  - Without averaging, scores were 220–230.
  - PPO reached 240–250.
- Slime Volleyball with evolution. Source: [slimevolleygym TRAINING.md](https://github.com/hardmaru/slimevolleygym/blob/master/TRAINING.md)
  - CMA-ES matched PPO after "a few thousand generations".
  - GA self-play ran "500,000 tournaments on a single CPU", which "took only a few hours", in "a dozen or so lines of code".

**"AI learns to drive" projects and creators**

- Yosh, Trackmania, early genetic-algorithm version. Source: [Hackaday, Jan 2021](https://hackaday.com/2021/01/17/ai-learns-to-drive-trackmania/)
  - Inputs were distances to the track walls; outputs were steering and accelerator.
  - It used 100 AIs per generation for over 100 generations, after first trying supervised learning.
  - Fitness was first distance covered in 13 s, then time to each checkpoint.
  - Best lap was 23.48 s, versus 19.63 s for a skilled human.
  - A commenter noted that the game only runs in real time, which limits how many generations can be run.
- Yosh, later reinforcement-learning version. Source: [The Drive](https://www.thedrive.com/news/this-ai-driven-trackmania-bot-cant-be-beat)
  - After 35 hours of training, the bot beat Yosh on a maze track.
  - The project took about 3 years to become "unbeatable" for him.
  - Yosh called it "a real nightmare to get this thing working properly"; the bot "tended to smash into walls for short-term reward".
  - PC Gamer covered the project on 24 Oct 2023. — [PC Gamer](https://www.pcgamer.com/one-mans-years-long-quest-to-train-an-unbeatable-trackmania-ai-may-have-finally-crossed-the-line)
- Linesight (Trackmania, distributional deep Q-learning family, IQN):
  - It showed human-level driving around May 2023 and beat world records on official campaign tracks in May 2024. — [Linesight GitHub](https://github.com/Linesight-RL/linesight)
  - It beat 10 of 12 prestigious campaign world records. — [Linesight docs](https://linesight-rl.github.io/linesight/build/html)
- Training cost on one PC, from the FAQ of the Linesight-derived "Rulka" fork. Source: [Rulka FAQ](https://artyomzemlyak.github.io/rulka/_sources/user_faq.rst.txt)

  | Map type | Frames | Time |
  |---|---|---|
  | Simple maps (A01–A05) | 2–5M | about 2–4 h with 4 game instances |
  | ESL-Hockolicious | 5–10M | about 4–8 h |
  | Complex maps | 15–30M | about 12–24 h |

  - The game is sped up to 160–200× (`running_speed`).
  - Recommended hardware: NVIDIA GPU with 6 GB+ (GTX 1060 or better), 4+ CPU cores, 20 GB+ RAM.
- tmrl (Trackmania; SAC with a "LIDAR" observation made of wall-distance beams, run in real time; the exact beam count was not checked in this session):
  - "it takes approximatively 5 hours for the car to understand how to take a turn correctly in the LIDAR environment", with an RTX 3080 trainer on a remote machine. — [tmrl get_started](https://github.com/trackmania-rl/tmrl/blob/master/readme/get_started.md)
  - A long-form write-up reports a 200-hour LIDAR run reaching about 45.5 s against a "superhuman" target of about 32 s. This is secondary and unverified. — [hallofdreams write-up (gwern mirror)](https://gwern.net/doc/www/hallofdreams.org/7553baec9ca63d343fcdf9ef880861ba924d4b70.html)
- Browser self-parking car (genetic algorithm, Three.js). Source: [Trekhleb](https://trekhleb.dev/blog/2021/self-parking-car-evolution/)
  - 8 distance sensors feed a linear "brain" of 18 coefficients, encoded as a 180-bit genome.
  - 1,000 cars per generation, mutation probability 0.04 per gene, 6% elites.
  - Cars "start learning" around generation 40.
  - The author notes that 1,000 simultaneous cars is impractical in that heavy 3D simulator, and that the simulator is unstable: the same genome can score differently.
- 2D JS car with checkpoint fitness, population 100, 3 binary on/off-track sensors. Source: [Luke Garrigan, dev.to](https://dev.to/lukegarrigan/neural-network-learns-to-drive-2gpm)
  - A plain genetic algorithm took "over 250 generations" to complete a circuit.
  - With a small evolved neural net, a car completed the circuit by generation 2.
- NeuroDrive (React + p5.js + TensorFlow.js). Source: [NeuroDrive, dev.to](https://dev.to/harishkotra/building-neurodrive-a-browser-native-self-driving-car-that-learns-by-evolution-gog)
  - 50 cars evolve in real time in the browser.
  - Each car has 5 rays at ±45°, ±22.5° and 0°; the network is 8 inputs → 12 tanh → 2 tanh.
  - The author admits "Fitness does not fully enforce lap completion semantics."
- Radu Mariescu-Istodor's freeCodeCamp course (2.5 h, JS, no libraries) covers sensors, a neural network, a genetic algorithm and parallelization for a self-driving car. The course page gives no counts. — [freeCodeCamp](https://www.freecodecamp.org/news/self-driving-car-javascript/)
- NeuralNine's NEAT + pygame tutorial uses 5 radar inputs and 4 outputs (steering and speed). — [video summary](https://www.chaindesk.ai/tools/youtube-summarizer/self-driving-ai-car-simulation-in-python-Cy155O5R1Oo)
- "Self Driver RL" (Godot 4 + SB3 PPO, 2D top-down oval track). Source: [Self_Driver_RL](https://github.com/pathupally/Self_Driver_RL)
  - Observations: 8 normalized raycasts, speed, and heading delta to the next checkpoint.
  - Actions: continuous steer and throttle.
  - Reward: +0.1·speed/max per step, +5 per checkpoint, −10 for a crash.
  - Training: 500k timesteps, about 30–60 min "depending on hardware".
  - The project is marked work-in-progress and reports no results.
- AWS DeepRacer (players write a Python reward function; camera input):
  - A simple "all-wheels-on-track" model trains in "just a couple of hours".
  - AWS advises validating a new reward function with a short run "such as 15 minutes".
  - It also advises stopping when track completion stops improving, to avoid overfitting.
  - Source: [AWS ML blog](https://aws.amazon.com/blogs/machine-learning/optimizing-the-cost-of-training-aws-deepracer-reinforcement-learning-models)
- Unity ML-Agents on a commercial puzzle game (Snoopy Pop, render-heavy). Source: [Unity blog](https://unity.com/blog/cn/technology/training-your-agents-7-times-faster-with-ml-agents)
  - Setup: 16 instances on a 16-core machine with a K80 GPU.
  - Time to human-level dropped from 34 h 03 min (PPO, v0.8) to 4 h 44 min (SAC + GAIL).
  - Throughput was only about 11–15 samples/s.
- AI Warehouse (Unity ML-Agents "Albert"):
  - Coverage says Albert learned "the worm" to reach a button after many trials, and walking upright took "altogether more training". No hours are given. — [Hackaday tag page](https://hackaday.com/tag/learn-to-walk/)

### Inferences
- **Neuroevolution (genetic algorithm or NEAT) on a 2D ray-sensor car**
  - Published hobby evidence clusters at 2–50 generations × 50–1,000 cars, which is about 100–50,000 attempts. This matches the "thousands of attempts" framing of YouTube videos.
  - With a small network and a progress/checkpoint fitness, the first lap often appears within the first 2–10 generations (Garrigan; NEAT XOR averages 32 generations for a harder structural problem).
- **PPO/A2C on the same car**
  - With dense progress reward and normalized ray inputs, it should need on the order of 10^5–10^6 steps, comparable to CartPole and LunarLander in the RL Zoo table. This is an extrapolation; I found no controlled benchmark of this exact task (see Gaps).
- **Off-policy methods (DQN, SAC)**
  - They need fewer environment steps: 50k–500k for CartPole, LunarLander and BipedalWalker.
  - They do more gradient updates per step, which costs more wall-clock time in a CPU-bound game. That matches the SB3 advice.
- **Simulator speed is the deciding factor**
  - Real-time-bound 3D games need hours to hundreds of hours: tmrl about 5 h just for cornering, Yosh 35 h+, Rulka 2–24 h at 160–200× speed.
  - A custom 2D simulator that runs thousands of times faster than real time (see section 2) moves the same sample counts into seconds to minutes.
- **Walking creatures**
  - BipedalWalker-class creatures cost 0.5–5M RL steps with tuned SAC/TQC/PPO.
  - Hardcore variants need 2M–100M+ steps and are not "minutes on a laptop" material unless the simulation is very fast. Evolution with 16-rollout averaging also works but multiplies the samples needed.

### Gaps
- No controlled, published comparison of PPO vs NEAT vs GA on a 2D top-down ray-sensor car with steps, episodes and wall-clock time.
- Code Bullet, AI Warehouse and Pezzza's Work: no training-time or generation counts found. YouTube descriptions were not reachable, and the search budget ran out.
- Yosh's RL architecture, inputs and total training hours for the record-chasing videos: only secondary press figures (35 h; "3 years"). A secondary report of about 400 h was not verified.
- Linesight's exact training hours for its world-record runs: not found in primary docs.

---

## 2. Simulation throughput: steps per second for simple 2D physics in JS / WASM / Rust / C++; batched engines (EnvPool, PufferLib Ocean, Madrona, Brax/MJX, Isaac Lab, Gymnax); CPU laptops vs consumer GPUs vs Apple Silicon

### Takeaway
Simple game simulations written as tight native code run at about 10^6 steps/s per CPU core (PufferLib Ocean C environments). GPU-batched JAX or CUDA simulators reach 10^6–10^7+ steps/s on one GPU. Python-wrapped environments with stock RL libraries train at only hundreds to thousands of steps/s. My single-thread JavaScript micro-benchmark of a 16-ray 2D car ran at about 130k–280k car-steps/s on a laptop CPU, thousands of times faster than real time. For a 2D car game, the simulator is not the bottleneck if written carefully: learning-side compute and engineering overhead are.

### Cited Findings

**PufferLib (sources: [PufferLib 2.0 paper, RLJ/RLC 2025](https://rlj.cs.umass.edu/2025/papers/RLJ_RLC_2025_151.pdf); [PufferLib 3.0 blog](https://puffer.ai/blog/3.0/); [PufferLib 4.0 blog](https://puffer.ai/blog/4.0/); [PufferLib ultra-guide](https://puffer.ai/blog/ultra-guide/))**

- **Simulation speed.** The 2.0 paper describes "Puffer Ocean, a suite of 12 environments written in C that each simulate at >1M steps/second on a single CPU core". It notes this is on "a high end desktop core" and that "Some environments run 10M steps/second". The suite includes Pong, Breakout, Enduro (racing), multi-agent Snake, MOBA, Tactics, Connect4, Go, Neural MMO 3 and others.
- **Baseline for ordinary libraries.**
  - Atari runs at "a few thousand steps per second on a modern CPU core".
  - With CleanRL/SB3 "training … runs at hundreds to thousands of steps per second, leaving modern GPUs at 5-20% utilization".
  - PufferLib's own Atari training reaches up to 30k steps/s, "30x faster than the original CleanRL".
- **Training throughput by version.**

  | Version | GPU | Throughput | Models / notes |
  |---|---|---|---|
  | 2.0 | single RTX 4090 | 300k–1.2M steps/s (PPO) | MLP-LSTM or CNN-LSTM, 150k–1M parameters |
  | 3.0 | single RTX 5090 | 3–5M steps/s; blog says up to 4M | small models |
  | 4.0 | single RTX 5090 | 15M steps/s | "standard model" |
  | 4.0 | single RTX 5090 | above 20M steps/s | smaller models |

  - 3.0 baselines on a single RTX 5090: Ocean Pong is solved in 3–5 s, Breakout in 20–30 s, and most other environments in 1–10 minutes.
  - The 4.0 trainer is about 5,000 lines of CUDA-C, described as "deterministic".
- **Scale and philosophy.**
  - The largest 3.0 run trained Neural MMO 3 for 640B steps in 3 days 8 hours on 6 RTX 4090s.
  - The ultra-guide states: "Seconds is better than minutes. You've lost if it is hours."
  - It also states that "Our models train at 3-5 million steps/second in PyTorch eager mode."
  - It notes that Pokémon Red is about 1000× slower than typical PufferLib environments.

**Other batched engines**

- **EnvPool:** [EnvPool, arXiv 2206.10558](https://arxiv.org/abs/2206.10558)
  - 1M frames/s on Atari and 3M on MuJoCo on an NVIDIA DGX-A100.
  - On a laptop it is "2.8x that of the Python subprocess" baseline.
  - It trains Atari Pong and MuJoCo Ant "in about five minutes on a laptop". The laptop's specs are not given.
- **Gymnax (JAX):** [Gymnax README](https://github.com/RobertTLange/gymnax)
  - CartPole-v1 takes 0.05 s per 1M steps on an NVIDIA A100 with 2,000 jit-compiled parallel envs, which is about 20M steps/s.
  - Other classic-control envs take 0.07–0.09 s per 1M; MinAtar takes 0.19–0.92 s.
- **PureJaxRL (JAX):** [PureJaxRL blog](https://chrislu.page/blog/meta-disco/)
  - The CPU numpy CartPole baseline with 10 envs takes about 46 s per 1M frames, versus 0.05 s for gymnax on an A100.
  - Single-agent PPO is "over 10x faster" than CleanRL PPO on CartPole and MinAtar-Breakout.
  - 2048 CartPole agents train in about half the time CleanRL needs for one.
  - The meta-evolution run trained over half a million agents in about 9 hours on one A40.
- **Sample Factory:** more than 10^5 environment frames/s on a single machine for 3D control from pixels. — [Sample Factory, arXiv 2006.11751](https://arxiv.org/abs/2006.11751)
- **Isaac Gym legged locomotion:** policies for flat terrain train "in under four minutes" and for uneven terrain "in twenty minutes", using thousands of parallel robots on a single workstation GPU. — [Rudin et al., arXiv 2109.11978](https://arxiv.org/abs/2109.11978)
- **Brax:** trains "performant policies on common OpenAI Gym MuJoCo-like tasks in minutes". The abstract gives no hardware numbers. — [Brax, arXiv 2106.13281](https://arxiv.org/abs/2106.13281)
- **MuJoCo Playground (MJX/Warp):** "researchers can train policies in minutes on a single GPU" after a pip install. — [arXiv 2502.08844](https://arxiv.org/abs/2502.08844)
- **GPUDrive:** built on the Madrona game engine, it generates "over a million simulation steps per second" and achieves "efficient goal-reaching in minutes". — [GPUDrive, arXiv 2408.01584](https://arxiv.org/abs/2408.01584)
- **EvoJAX:** neuroevolution runs complete "within minutes on a single accelerator, compared to hours or days when using CPUs". — [EvoJAX, arXiv 2202.05008](https://arxiv.org/abs/2202.05008)

**Game-engine and Python environments**

- Godot RL Agents: 12k interactions/s "on a high end laptop computer, when parallelized on 4 CPU cores". — [Godot RL Agents, arXiv 2112.03636](https://arxiv.org/abs/2112.03636)
- slimevolleygym (pure Python 2D physics): about 12.5k steps/s on a 2015 MacBook (Core i7). — [slimevolleygym](https://github.com/hardmaru/slimevolleygym)
- A render-heavy Unity game (Snoopy Pop) produced about 11–15 samples/s with 16 instances. — [Unity blog](https://unity.com/blog/cn/technology/training-your-agents-7-times-faster-with-ml-agents)

**JS/WASM physics engines**

- I found no rigorous apples-to-apples benchmark of Rapier (Rust→WASM), Box2D-WASM and planck.js (pure JS) for bodies per step.
- The @box2d/benchmark package shows large differences between browsers, for example planck.js scoring about 23 in Chrome vs about 112 in Firefox in an unlabeled column. — [@box2d/benchmark](https://www.npmjs.com/package/@box2d/benchmark)
- Box2D v3 reports that its deterministic design has "no noticeable performance impact". — [Box2D determinism post](https://box2d.org/posts/2024/08/determinism/)

**Apple Silicon**

- PyTorch forum users report MPS (Apple GPU) running "much slower" than CPU on small workloads, attributed to transfer overhead. — [PyTorch forum](https://discuss.pytorch.org/t/mps-seems-much-slower-than-cpu-on-an-m1-mac/225242)
- No RL-specific Apple Silicon benchmark was found.

### Inferences

**Own measurement (not a published source; reproducible description)**

Setup: a naive, single-threaded JavaScript benchmark written for this research.
- **Platform:** Node v25.6.0 on an Apple M4 Pro (14-core) laptop, one thread.
- **Track:** a closed track whose two noisy wall loops make 128 wall segments (512 in one test).
- **Car:** kinematic, stepped at 30 Hz.
- **Sensors:** N rays checked brute-force against every wall segment.
- **Policy:** every one of the 1,000 cars has its own MLP weights, as in a genetic algorithm, with tanh activations.

Results:

| Configuration | Sim only (car-steps/s) | Sim + per-car MLP (car-steps/s) |
|---|---|---|
| 16 rays, 2×64 MLP (5,442 params) | 279k | 131k |
| 5 rays, 2×64 | 897k | 209k |
| 8 rays, 2×32 (1,442 params) | 531k | 313k |
| 16 rays, 2×16 (594 params) | 283k | 235k |
| 16 rays, 512-segment track, 2×64 | 83k | 63k |

What this means:
- 131k steps/s at 30 Hz is about 4,400 seconds of game time per wall-clock second, about 4,400× real time aggregated over the population.
- A 1,000-car generation of 900-step (30 s) episodes takes about 7 s on one core with a 2×64 net, and about 3–4 s with smaller nets.
- 40 generations take about 2–5 min on one core. Spreading cars over 4–8 worker threads should cut this further; that was not measured.
- Brute-force ray casting cost grows with track complexity: the 512-segment track ran about 3.4× slower. Spatial hashing or grids would help.
- A typical non-"Pro" laptop CPU may be 1.5–3× slower single-thread. That is an assumption, not measured.

**Broader inferences**
- For a CPU-only laptop game, a custom simulator in JS, WASM or Rust with a tiny MLP comfortably gives 10^5 agent-steps/s per core. That is enough to show visible improvement within seconds and a finished lap within minutes for evolution, and plausibly for PPO (see section 3 for the learning-side bottleneck).
- GPU-batched engines (Gymnax, Brax/MJX, Isaac, Madrona, PufferLib CUDA) are 10–100× faster again. But they need a CUDA or JAX stack and a discrete GPU, which conflicts with the "ordinary laptop, no discrete GPU" requirement. They are relevant mainly for 3D walkers or large multi-agent battles, or an optional "turbo" mode.
- Routing the simulator through a general game engine's render loop (Unity, Godot) can cost 1–4 orders of magnitude (12k/s on Godot vs 11–15 samples/s on a render-heavy Unity game). Headless, fixed-timestep, batched stepping is essential.

### Gaps
- No published steps/s figures for a 2D car plus ray-sensor workload in JS vs WASM vs Rust vs C++ on the same machine. The own benchmark covers only naive JS.
- No Apple-Silicon-specific RL training benchmarks (MPS, MLX, JAX-Metal).
- Brax/MJX/Madrona per-task numbers on consumer GPUs (e.g., RTX 4060 laptop) were not extracted; only abstracts were read.

---

## 3. Network size and compute: for tiny MLPs (e.g., 2×64), is CPU or GPU faster for training and inference? Batch sizes and overheads

### Takeaway
For tiny MLPs with one or a few environments, CPU (or CPU-side WASM) is as fast or faster than GPU, because data-transfer and kernel-launch overhead dominates. The GPU wins only when thousands of environments and the network are batched together on the device (PureJaxRL, PufferLib, Isaac). In a JS game, the cost of the learning update (backprop over several PPO epochs) dominates over the simulation and inference cost, and it scales roughly with parameter count. That argues for small default networks of about 2×16 to 2×64.

### Cited Findings

**CPU vs GPU for small networks**

- SB3's PPO documentation says PPO "is meant to be run primarily on the CPU, especially when you are not using a CNN". It recommends `device="cpu"` and SubprocVecEnv. — [SB3 PPO docs](https://stable-baselines3.readthedocs.io/en/master/modules/ppo.html)
- A Stack Overflow report found CUDA training "almost twice as slow" as CPU for SB3 PPO on CartPole. The answer explains that for simple computations the memory copy to and from the GPU "far outweighs any advantage". — [Stack Overflow 75431856](https://stackoverflow.com/questions/75431856/why-using-gpu-in-stable-baselines-3-is-slower-than-using-cpu)
- TensorFlow.js backends, measured in Chrome on a 2018 MacBook Pro (i7 2.2 GHz, Radeon 555X):
  - The WASM backend is "10-30x faster than the plain JS (CPU) backend".
  - WASM is on par with or faster than WebGL for "ultra-lite models (less than 3MB and 60M multiply-adds)".
  - WASM is 2–4× slower than WebGL for medium-sized models (MobileNet etc.).
  - Source: [TF.js WASM backend blog](https://blog.tensorflow.org/2020/03/introducing-webassembly-backend-for-tensorflow-js.html)
- The GPU wins when everything is batched on the device: PureJaxRL trains 2048 CartPole PPO agents in about half the time of one CleanRL agent, and keeps both environment and network on the GPU to avoid CPU-GPU transfer, "often a significant bottleneck". — [PureJaxRL blog](https://chrislu.page/blog/meta-disco/)
- PufferLib's GPU throughput "depends strongly on using thousands of parallel environments and large minibatch sizes". The guide also notes that CPU-to-GPU transfer can be a large overhead for fast environments. — [PufferLib ultra-guide](https://puffer.ai/blog/ultra-guide/)

**Typical and recommended network sizes**

- CleanRL PPO: separate actor and critic, each 2×64 tanh. — [CleanRL ppo.py](https://github.com/vwxyzjn/cleanrl/blob/master/cleanrl/ppo.py)
- OpenAI ES used the same 2×64 tanh MLP as TRPO on MuJoCo. — [ES paper](https://arxiv.org/abs/1703.03864)
- Unity ML-Agents defaults: `hidden_units` 128 (typical range 32–512), `num_layers` 2 (typical 1–3). — [ML-Agents config docs](https://docs.unity3d.com/Packages/com.unity.ml-agents@4.0/manual/Training-Configuration-File.html)
- "What Matters in On-Policy RL" (over 250,000 agents trained): "Use tanh both as the activation function (if the networks are not too deep)" and "Use a wide value MLP (no layers shared with the policy) but tune the policy width". — [Andrychowicz et al., arXiv 2006.05990](https://arxiv.org/abs/2006.05990)

**Bigger is not safer**

- Network size can break gradient RL. On Hopper, PPO with a (64,64) network scored 2790 ± 62, but with (400,300) it scored 61 ± 33. The larger network's update KL was 33.52× higher. — [Henderson et al., arXiv 1709.06560](https://arxiv.org/abs/1709.06560)

**Very small controllers suffice for many control tasks**

- World Models' CarRacing controller had 867 parameters (linear), optimized with CMA-ES, which "is known to work well for solution spaces of up to a few thousand parameters". — [World Models](https://worldmodels.github.io/)
- The self-parking car used 18 linear coefficients. — [Trekhleb](https://trekhleb.dev/blog/2021/self-parking-car-evolution/)
- ARS showed that "static, linear policies" match state-of-the-art sample efficiency on MuJoCo locomotion and are "at least 15 times more efficient" computationally than competing model-free methods. — [Mania et al., arXiv 1803.07055](https://arxiv.org/abs/1803.07055)
- NEAT starts with zero hidden nodes; its XOR solutions averaged 2.35 hidden nodes, and its double-pole solutions used 0–4 hidden nodes (vs 10 for fixed topologies). — [NEAT paper](https://www.cse.unr.edu/~sushil/class/gas/papers/NEAT.pdf)

**Evolution compute differences**

- No backprop reduces computation per episode "by about two thirds", and memory "potentially much more". — [ES paper](https://arxiv.org/abs/1703.03864)
- The same paper observed "slightly better results when using larger networks with ES" on Atari. — [ES paper](https://arxiv.org/abs/1703.03864)

### Inferences

**Own measurement:** forward + backward pass of one shared MLP in naive single-thread JS (same machine as section 2), batch 2,048, 20 epochs.

| Network | Sample-gradients per second |
|---|---|
| 2×64 (17 inputs) | about 92k |
| 2×32 (9 inputs) | about 257k |
| 2×16 (17 inputs) | about 540k |

What this means for PPO:
- PPO with CleanRL-like settings (4 epochs, separate actor and critic) does about 8 sample-gradients per environment step. The learning side caps throughput at roughly 11k environment steps/s for 2×64, about 32k for 2×32 and about 65k for 2×16 on one core, before simulation and inference cost.
- So 100k PPO steps take about 10–20 s and 1M steps about 1.5–3 min for a 2×64 network in plain single-thread JS. WASM SIMD or worker threads could plausibly give several-fold speedups; not measured.
- This is still about 10× faster than Python SB3/CleanRL on CPU, which train at "hundreds to thousands" of steps/s according to PufferLib.

Other inferences:
- **Neuroevolution needs only inference.** With per-agent weights (no batching across agents), inference of a 2×64 net roughly halves simulation throughput (279k → 131k steps/s). A 2×16 net costs only about 17% (283k → 235k).
- **Batched inference with shared weights, as in PPO**, can use matrix-matrix products. These are more efficient than the per-car matrix-vector loop measured here.
- **Design suggestion:** default to 2×16–2×32 tanh networks for car and simple tasks. Let advanced players go to 2×64–2×128. Warn, or auto-scale the learning rate, when players choose large networks, given Henderson's 64×64 vs 400×300 result.
- **Tiny networks run fastest on the laptop CPU, ideally WASM.** A 2×64 MLP is about 5k multiply-adds, roughly four orders of magnitude below TF.js's "ultra-lite" threshold of 60M where WASM already beats WebGL. A GPU path (WebGPU or CUDA) only pays off with thousands of agents batched on the device.

### Gaps
- No published direct benchmark of a 2×64 MLP PPO update on laptop CPU vs integrated GPU vs Apple MPS. The evidence is indirect (SB3 docs, Stack Overflow, TF.js, forum reports) plus own measurement.
- WASM SIMD and multithreaded speedups for tiny-MLP backprop were not measured.

---

## 4. Neuroevolution vs gradient-based RL as the game's engine: speed, robustness to bad rewards, hyperparameter sensitivity, visual appeal, sparse rewards, deep RL brittleness

### Takeaway
Gradient RL (PPO, SAC, DQN) is more sample-efficient, often by 3–10×. It is also notoriously sensitive to seeds, network size, reward scale and implementation details. Population methods (genetic algorithms, NEAT, CMA-ES, ES, ARS) are simpler and need only an episode's total score, so they tolerate sparse, delayed and badly scaled rewards. They are embarrassingly parallel and naturally show a whole population on screen. In a cheap 2D simulator their sample inefficiency matters little. Both families exploit badly specified rewards ("specification gaming"), so neither protects players from reward bugs. Evolution tends to make exploits more visible and entertaining.

### Cited Findings

**Sample efficiency and wall-clock time**

- ES needed "less than 10x" more samples than TRPO on hard MuJoCo tasks and was up to 3× better on simple ones.
- ES used 1B frames per Atari game vs A3C's 320M, at roughly equal network computation, because ES "does not perform backpropagation and does not use a value function".
- Its parallelization scaled linearly: Humanoid took 657 min on 18 cores and 10 min on 1,440 cores.
- Source: [ES paper](https://arxiv.org/abs/1703.03864)
- The Deep GA is "faster than ES, A3C, and DQN" in wall-clock time on Atari (about 4 h on one desktop). — [Deep GA](https://arxiv.org/abs/1712.06567)
- NEAT on double-pole balancing without velocities needed 33,184 evaluations vs ESP 169,466 and CE 840,000. The authors attribute NEAT's edge to reliability: it is "more reliable at avoiding deception", and ESP needed "4.06" restarts per solution while NEAT never restarted. — [NEAT paper](https://www.cse.unr.edu/~sushil/class/gas/papers/NEAT.pdf)

**Robustness to reward and timing structure**

- ES "is invariant to action frequency and delayed rewards", "tolerant of extremely long horizons", and "does not need temporal discounting or value function approximation". — [ES abstract](https://arxiv.org/abs/1703.03864)
- ES "can deal with maximally sparse and delayed rewards; only the total return of an episode is used". Its frame-skip invariance was shown on Pong with frame-skip 1–4, where all settings learned "about equally fast". — [ES paper](https://arxiv.org/abs/1703.03864)
- One caveat from the same paper: ES sometimes needed discretized actions (10 bins) on hopping and swimming tasks, because continuous actions "could be too smooth with respect to parameter perturbation and could hamper exploration". — [ES paper](https://arxiv.org/abs/1703.03864)
- Novelty search with deep networks "can solve a high-dimensional problem on which reward-maximizing algorithms (e.g. DQN, A3C, ES, and the GA) fail" (deceptive or sparse tasks). — [Deep GA](https://arxiv.org/abs/1712.06567)
- SB3 suggests "population-based methods such as ARS" for sparse rewards. — [SB3 RL tips](https://stable-baselines3.readthedocs.io/en/master/guide/rl_tips.html)

**Hyperparameter sensitivity and brittleness of deep RL**

- Henderson et al. ("Deep Reinforcement Learning that Matters"). Source: [Henderson et al.](https://arxiv.org/abs/1709.06560)
  - Ten TRPO runs differing only in seed were split into two groups of five. The groups produced statistically different curves on HalfCheetah (t = −9.0916, p = 0.0016).
  - DDPG failed to learn when rewards were scaled below 0.01.
  - Different codebases of the "same" algorithm differed hugely: TRPO on Hopper scored 1243 (rllab) vs 2909 (OpenAI Baselines).
  - Network size flipped PPO on Hopper from 2790 to 61.
- ARS: "high variability in performance" across "hundreds of random seeds". — [Mania et al.](https://arxiv.org/abs/1803.07055)
- With only a few runs, point estimates mislead; the authors recommend interval estimates, performance profiles and the interquartile mean (rliable). — [Agarwal et al., arXiv 2108.13264](https://arxiv.org/abs/2108.13264)
- In Slime Volleyball, the best of 17 PPO seeds needed 1.274M steps and the median 2.998M, a 2.4× spread. — [slimevolleygym TRAINING.md](https://github.com/hardmaru/slimevolleygym/blob/master/TRAINING.md)
- PufferLib's author: "More published results are wrong in RL than in other areas of AI". PPO implementation details matter (the "37 implementation details" list). — [PufferLib ultra-guide](https://puffer.ai/blog/ultra-guide/)
- SB3: "Good results in RL generally depend on finding appropriate hyperparameters", and "don't expect the default ones to work in every environment." — [SB3 RL tips](https://stable-baselines3.readthedocs.io/en/master/guide/rl_tips.html)
- The NEAT authors say "Performance is robust to moderate variations in these values". The same parameter settings were used for all experiments, with a larger population only for the hardest one. — [NEAT paper](https://www.cse.unr.edu/~sushil/class/gas/papers/NEAT.pdf)
- PufferLib 3.0: "The default set of hyperparameters solves most of the easier environments that used to require their own sweeps". — [PufferLib 3.0](https://puffer.ai/blog/3.0/)

**Multi-agent and self-play**

- In Slime Volleyball, GA self-play (a dozen lines of code, a few hours on one CPU) scored lower against the built-in AI than PPO. But it beat PPO head-to-head by 3.128 ± 1.509 points (out of 5) and also beat CMA-ES. — [slimevolleygym](https://github.com/hardmaru/slimevolleygym)
- PPO self-play "fluctuates", possibly because the agent specializes against its own policy. — [TRAINING.md](https://github.com/hardmaru/slimevolleygym/blob/master/TRAINING.md)
- Unity ML-Agents exposes self-play opponent pools: `window` defaults to 10, `play_against_latest_model_ratio` to 0.5, `swap_steps` to 10,000, and ELO tracking needs a final reward of +1/0/−1. — [ML-Agents config docs](https://docs.unity3d.com/Packages/com.unity.ml-agents@4.0/manual/Training-Configuration-File.html)

**Exploits and specification gaming (both families)**

- Specification gaming "satisfies the literal specification of an objective without achieving the intended outcome". DeepMind's examples:
  - In CoastRunners the boat goes "in circles and hitting the same green blocks over and over again".
  - A walker learned to "hook its legs together and slide along the ground" by exploiting a simulator bug.
  - The list holds about 60 examples.
  - Source: [DeepMind blog](https://deepmind.google/discover/blog/specification-gaming-the-flip-side-of-ai-ingenuity/)
- Canonical ES on Atari: "On some games, they learn to exploit the environment and perform much better while on others they can get stuck in suboptimal local minima." — [Chrabaszcz et al., arXiv 1802.08842](https://arxiv.org/abs/1802.08842)
- Digital-evolution researchers (53 co-authors) collected anecdotes of evolution "subverting their intentions, exposing unrecognized bugs in their code, producing unexpected adaptations". — [Lehman et al., arXiv 1803.03453](https://arxiv.org/abs/1803.03453)

**Visual appeal and precedent**

- Keiwan's "Evolution" is a game where players build creatures from joints, bones and muscles. A "neural network and a genetic algorithm" teach them running, jumping, climbing and flying. It runs on HTML5, Windows, macOS, iOS and Android, is rated 4.5/5 from 1,348 ratings, and got a 4.0 update in Aug 2025. — [itch.io page](https://keiwan.itch.io/evolution)
- Browser demos run 50 evolving cars in real time with TF.js. — [NeuroDrive](https://dev.to/harishkotra/building-neurodrive-a-browser-native-self-driving-car-that-learns-by-evolution-gog)
- Yosh's early Trackmania video showed 100 cars per generation. — [Hackaday](https://hackaday.com/2021/01/17/ai-learns-to-drive-trackmania/)

### Inferences

**Recommended default engine for "players configure everything, including badly"**
- **What the default is:** a population method, either a genetic algorithm with elitism or CMA-ES/OpenAI-ES for fixed-size networks, or NEAT for topology evolution.
- **Why:**
  - Rank-based selection is invariant to any monotonic rescaling of the player's reward, by construction. This removes the "reward scale broke DDPG" failure mode.
  - It has no value function, discount, GAE, clip or entropy knobs for novices to break.
  - It needs only the episode total, so sparse "finished the lap" rewards still work, if slowly.
  - Every individual is visible on screen at once.
  - Its sample inefficiency (3–10×) costs little when the 2D simulator does about 10^5 steps/s per core.

**Offer PPO (and optionally SAC/DQN) as an "advanced / faster-per-sample" mode**
- PPO suits dense, well-shaped rewards and larger networks, and environments where each step is expensive (3D walkers).
- It should ship with hardened defaults and auto-tuning (section 5), plus a multi-seed or population wrapper (PBT) to hide seed variance.

**Hybrids worth considering**
- PBT over PPO learners keeps the "population on screen" visual while using gradient learning.
- Evolution can find a working behaviour first, and PPO can then fine-tune the champion.

**Exploits as features**
- Reward exploits will happen with either engine. They can be framed as gameplay ("your car found a loophole") through replay and diagnostic tooling rather than treated as failures.

### Gaps
- No head-to-head study of neuroevolution vs PPO robustness to deliberately bad or misscaled reward functions on the same simple task.
- No user study on whether novices find evolution or RL training more understandable or engaging.

---

## 5. Making training reliably succeed for novices: robust defaults, normalization, curriculum, automatic tuning (PBT, Optuna), warm-starting from player demonstrations, action-space design, early-failure detection

### Takeaway
The literature converges on a short, concrete recipe:
- Normalize observations, preferably with known static bounds such as ray distance divided by max range.
- Keep actions in [−1, 1] or small discrete sets.
- Use small tanh MLPs with a near-zero-initialized output layer, and battle-tested PPO defaults (or population methods).
- Shape rewards densely but with potential-based or progress-based terms, and log the "real" score separately from the shaped reward.
- Detect failure early from entropy, KL, explained variance and sanity metrics.
- Use parallel populations (PBT) to absorb hyperparameter and seed sensitivity.

Player demonstrations (behavioural cloning, GAIL, DQfD-style) can cut sample needs severalfold to about 10×.

### Cited Findings

**Defaults and normalization**

- SB3 RL tips: [SB3 RL tips](https://stable-baselines3.readthedocs.io/en/master/guide/rl_tips.html)
  - "always normalize your observation space if you can, i.e. if you know the boundaries".
  - Rescale actions "so that they lie in [-1, 1]"; clipping is "a bandage".
  - "start with a shaped reward (i.e. informative reward) and a simplified version of your problem".
  - Run several seeds; evaluate with a separate test environment over 5–20 episodes with `deterministic=True`.
  - Use RL Zoo tuned hyperparameters or automatic HPO (Optuna) for new problems.
- "What Matters in On-Policy RL" recommendations (from over 250,000 agents): [Andrychowicz et al.](https://arxiv.org/abs/2006.05990)
  - "Always use observation normalization".
  - "Initialize the last policy layer with 100× smaller weights".
  - Use softplus for the action standard deviation, with a negative offset to start with low noise.
  - Use tanh activations.
  - PPO clip 0.25.
  - GAE λ = 0.9.
  - γ "is one of the most important hyperparameters" (start at 0.99).
  - Adam with lr 3e-4 as "a safe default".
  - "For faster wall-clock time training use many parallel environments and increase the batch size".
- Unity ML-Agents disagrees on normalization: its `normalize` defaults to false because it "may be harmful with simpler discrete control problems". — [ML-Agents config docs](https://docs.unity3d.com/Packages/com.unity.ml-agents@4.0/manual/Training-Configuration-File.html)
- Value targets should land roughly in [−10, +10], ideally [−3, +3]. Hand-scale and clip rewards, and avoid adaptive reward scaling while debugging because "it's an extra bit of nonstationarity". — [Andy Jones, Debugging RL](https://andyljones.com/posts/rl-debugging.html)

**Observation and action design**

- Observations: "You want position data to be egocentric when possible". One-hot encode categorical inputs, and include only what the agent needs. — [PufferLib ultra-guide](https://puffer.ai/blog/ultra-guide/)
- Actions: use the simplest control set possible, designed like a Game Boy, and do not inflate the action space. — [PufferLib ultra-guide](https://puffer.ai/blog/ultra-guide/)
- ES worked better with discretized actions (10 bins) on some tasks. — [ES paper](https://arxiv.org/abs/1703.03864)
- In DeepRacer the action space is fixed once a model is cloned; changing it afterwards "can produce unpredictable behavior" and need more training. — [AWS ML blog](https://aws.amazon.com/blogs/machine-learning/optimizing-the-cost-of-training-aws-deepracer-reinforcement-learning-models)
- For racing with other cars, a raycast agent must tell karts apart from walls (via ray tags or added observations). A Unity forum thread suggests a curriculum that adds opponents gradually and disabling agent-agent collisions during training. — [Unity forum](https://forum.unity.com/threads/training-to-race.1038421/)

**Reward design guardrails**

- "Shaping rewards can change the optimal policy if they are not potential-based." — [DeepMind blog](https://deepmind.google/discover/blog/specification-gaming-the-flip-side-of-ai-ingenuity/)
- "Don't only log raw reward, because you will probably tune the scale of this number." Log the real score, normalized to 0–1 if possible. — [PufferLib ultra-guide](https://puffer.ai/blog/ultra-guide/)
- Real projects hit reward bugs:
  - NeuroDrive's survival/progress fitness did not enforce lap completion; the author proposes "checkpoint progression" with anti-cheat. — [NeuroDrive](https://dev.to/harishkotra/building-neurodrive-a-browser-native-self-driving-car-that-learns-by-evolution-gog)
  - The self-parking fitness ignored collisions. — [Trekhleb](https://trekhleb.dev/blog/2021/self-parking-car-evolution/)
  - Yosh's RL bot smashed into walls for short-term reward. — [The Drive](https://www.thedrive.com/news/this-ai-driven-trackmania-bot-cant-be-beat)
  - Yosh's GA project switched fitness from "distance in 13 s" to "time to each checkpoint" once early corners were solved, an implicit curriculum. — [Hackaday](https://hackaday.com/2021/01/17/ai-learns-to-drive-trackmania/)
- Noisy fitness: averaging each candidate over 16 rollouts raised BipedalWalkerHardcore ES policies from 220–230 to over 300, "trading data efficiency for a more robust policy". — [otoro.net](https://blog.otoro.net/2017/11/12/evolving-stable-strategies/)

**Automatic tuning**

- PBT "jointly optimise[s] a population of models and their hyperparameters". It discovers hyperparameter schedules and gives "stable training and better final performance" with "faster wall-clock convergence" on deep RL. — [Jaderberg et al., arXiv 1711.09846](https://arxiv.org/abs/1711.09846)
- PufferLib's Protein tuner has been run on "tens of thousands of experiments". Its 3.0 trainer "solves problems out-of-the-box that 2.0 couldn't solve in a 200 run sweep". — [PufferLib 3.0](https://puffer.ai/blog/3.0/)
- The RL Zoo includes Optuna-based automatic HPO. — [SB3 RL tips](https://stable-baselines3.readthedocs.io/en/master/guide/rl_tips.html)

**Warm-starting from demonstrations**

- DQfD started with better scores in the first million steps on 41 of 42 Atari games. Prioritized dueling double DQN needed on average 83M steps to catch up. DQfD beat the best demonstration in 14 of 42 games. — [Hester et al., arXiv 1704.03732](https://arxiv.org/abs/1704.03732)
- Kickstarting (teacher → student) matched from-scratch performance "in almost 10x fewer steps" and ended 42% higher on DMLab-30. — [Schmitt et al., arXiv 1803.03835](https://arxiv.org/abs/1803.03835)
- Unity ML-Agents supports player demonstrations: [ML-Agents config docs](https://docs.unity3d.com/Packages/com.unity.ml-agents@4.0/manual/Training-Configuration-File.html)
  - Behavioural cloning: `strength` typical 0.1–0.5, `steps` anneals the BC influence.
  - GAIL: keep strength below about 0.1 with suboptimal demos; `use_actions=false` is "more likely to be stable".
- In Unity's Snoopy Pop case, GAIL cut samples by 26% and SAC needed 81% fewer samples than PPO. — [Unity blog](https://unity.com/blog/cn/technology/training-your-agents-7-times-faster-with-ml-agents)

**Early-failure detection and diagnostics**

- Probe environments isolate bugs: constant reward, observation-dependent reward, discounting, action-dependent reward, and so on. Andy Jones's metrics to watch: [Andy Jones](https://andyljones.com/posts/rl-debugging.html)
  - Relative policy entropy should fall from about 1 and then flatten; near 0 means collapse.
  - KL should be small but positive.
  - Residual variance should fall from about 1; staying near 1 means "your value network isn't learning".
  - Also watch value, target and advantage distributions, and throughput.
  - "Loss curves are a red herring."
- SB3 logs `approx_kl`, `clip_fraction`, `entropy_loss` and `explained_variance` ("ev=0 => might as well have predicted zero, ev=1 => perfect prediction, ev<0 => worse than just predicting zero"), plus `ep_rew_mean`, `ep_len_mean`, `success_rate` and `fps`. — [SB3 logger docs](https://stable-baselines3.readthedocs.io/en/master/common/logger.html)
- PufferLib debugging steps: [PufferLib ultra-guide](https://puffer.ai/blog/ultra-guide/)
  - Check whether random button-mashing ever yields reward.
  - "If training does not work, suspect your data".
  - Make the environment playable.
  - Log sanity metrics such as collision and out-of-bounds rates, which should approach zero.
  - Change one thing at a time.
- DeepRacer process advice: validate a new reward with a short (about 15 min) run, check that reward and track completion are rising, and stop when completion stops improving. — [AWS ML blog](https://aws.amazon.com/blogs/machine-learning/optimizing-the-cost-of-training-aws-deepracer-reinforcement-learning-models)

**Precedent for "players write reward functions"**

- DeepRacer lets users write a Python reward function and race on leaderboards. — [AWS ML blog](https://aws.amazon.com/blogs/machine-learning/optimizing-the-cost-of-training-aws-deepracer-reinforcement-learning-models)
- As of September 2026, AWS documentation describes "DeepRacer on AWS": a self-deployed CloudFormation solution with SageMaker AI training, custom reward functions, community races and live leaderboards. — [AWS docs](https://docs.aws.amazon.com/deepracer/latest/developerguide/deepracer-reward-function-input.html)

### Inferences

Concrete "novice-proof" design implied by the evidence:

1. **Fixed, known-bound observation scaling, done by the engine.**
   - Rays are divided by max range and speed by max speed, so player-defined sensors always arrive normalized.
   - This follows SB3's "if you know the boundaries" advice and sidesteps the Unity vs Andrychowicz disagreement about running normalization.
2. **Bounded actions.**
   - Steer and throttle are tanh-squashed to [−1, 1], or a small discrete set (e.g., 3×3 = 9 actions).
3. **Reward sanitization.**
   - Automatically scale and clip the player's per-step reward so that returns land in about [−10, 10].
   - Offer progress and checkpoint templates (potential-based) instead of raw "+speed" bonuses.
   - Always also compute and display a "true" metric (lap completion, lap time, crashes) separate from the player's reward, so reward hacking is visible.
4. **Engine-side safety net.**
   - Run several seeds or a small PBT population in parallel and show the best. This hides seed variance (the 2.4× spread in Slime Volleyball) at the cost of compute.
   - For evolution, average fitness over 2–4 randomized starts to fight noisy fitness.
5. **Early-failure detectors, translated into plain-language warnings:**
   - "No car ever got any reward in 2,000 attempts — reward never fires" (from the random-play check).
   - "Policy stopped exploring" (entropy collapse).
   - "Value predictor isn't learning" (explained variance ≤ 0).
   - "Cars are getting reward while crashing" (reward up but true metric flat: reward hacking).
6. **Demonstration warm-start.**
   - Let players drive 1–3 laps and behaviour-clone a starting policy, or seed an evolutionary population with mutations of it.
   - A small MLP trains on a few thousand frames of demos in well under a second on CPU (by the backprop numbers in section 3).
   - Evidence suggests this can cut RL sample needs by up to about 10× (Kickstarting), though no car-specific number was found.
7. **Implicit curriculum.**
   - Short episodes first, a longer horizon later, and opponents added gradually (Yosh's fitness switch; the Unity forum advice).

### Gaps
- No quantitative study on BC warm-start for the specific 2D-car-with-rays case, or on how many player demo laps are needed.
- No quantitative evidence found on curriculum learning speedups for simple driving or walking tasks (only anecdotal practice).
- I did not obtain Optuna/RL Zoo tuning cost figures (trials × budget) for small tasks.

---

## 6. Determinism and reproducibility: can training and evaluation be deterministic across machines (floating point, threading)? What is needed for fair leaderboards?

### Takeaway
Bit-exact cross-machine determinism is achievable for evaluation, but only with discipline:
- a fixed timestep;
- deterministic math functions instead of the engine's `Math.sin/cos/exp/tanh`, which are implementation-defined in JavaScript;
- no fast-math or FMA contraction in native code;
- ordered (or single-threaded) reductions;
- an identical engine version and identical initialization order.

Training-time determinism across machines is much harder (PyTorch explicitly does not guarantee it) and is not needed. A fair leaderboard should re-evaluate submitted, fixed policy weights on a deterministic, versioned simulator with fixed seeds and tracks.

### Cited Findings

**JavaScript math functions**

- ECMAScript treats `Math.sin`, `Math.cos` and similar as "implementation-approximated", with no required precision. — [es-discuss](https://esdiscuss.org/topic/es6-accuracy-of-special-functions)
- V8 and SpiderMonkey use different fdlibm ports, and engines change implementations over time. — [macwright.com](https://macwright.com/2020/02/14/math-keeps-changing)
- Chrome and Firefox return different `Math.hypot` results for the same call (56.1124478168614 vs 56.11244781686139). — [Stack Overflow 62931950](https://stackoverflow.com/questions/62931950/different-results-of-math-hypot-on-chrome-and-firefox)
- A JS physics engine ("bounce") hashed differently after 900 steps at 1/30 s between Node 20 (V8 11.3) and Chrome 149 (V8 14.9). Both are V8, so the difference was between versions, not engines. Source: [bounce issue #8](https://codeberg.org/perplexdotgg/bounce/issues/8)
  - The cause was `Math.sin/cos` in rotation integration; the error "compounds every step".
  - The fix replaced them with fdlibm-based deterministic sin/cos/atan, at about 1 ULP accuracy and about 1.10× the cost of native sin. Results then matched across engines.
  - `Math.sqrt` matched across engines.
  - A general fix would also need deterministic tan, asin, acos, pow, exp, log and hypot.

**Physics engines**

- Rapier (Rust compiled to WASM) says its JS version "is fully cross-platform deterministic". Source: [Rapier determinism docs](https://rapier.rs/docs/user_guides/javascript/determinism/)
  - The same Rapier version gives an identical MD5 hash of `world.takeSnapshot()` across browsers, operating systems and processors.
  - This requires the same initial conditions and the same insertion and removal order.
  - Rapier warns that `Math.sin`/`Math.cos` "may give different results on different platforms".
- Box2D v3 is cross-platform deterministic on x64 and ARM with MSVC, GCC and Clang. Source: [Box2D determinism](https://box2d.org/posts/2024/08/determinism/)
  - It avoids fast-math, disables FMA contraction (`-ffp-contract=off`), and implements its own sin/cos/atan2 because `atan2f` differed across platforms.
  - It keeps multithreaded results deterministic by merging per-thread bit arrays in a fixed order.
  - It uses no random numbers in the library.
  - It may require recreating the world (pool free-list state).
  - Determinism has "no noticeable performance impact".
  - It does not provide rollback determinism.

**WebAssembly**

- Its listed nondeterminism sources are limited to:
  - NaN bit patterns and the NaN sign bit;
  - shared-memory threads;
  - relaxed-SIMD instructions;
  - resource exhaustion;
  - host-supplied values;
  - differences in feature support.
- Source: [WebAssembly Nondeterminism.md](https://github.com/WebAssembly/design/blob/main/Nondeterminism.md)

**ML frameworks**

- PyTorch: "Completely reproducible results are not guaranteed across PyTorch releases, individual commits, or different platforms", and "results may not be reproducible between CPU and GPU executions, even when using identical seeds". Deterministic algorithms are often slower. — [PyTorch reproducibility notes](https://docs.pytorch.org/docs/stable/notes/randomness.html)
- PufferLib 4.0 describes its roughly 5,000-line CUDA-C trainer as "deterministic", without further detail. — [PufferLib 4.0](https://puffer.ai/blog/4.0/)

**Why it matters for training and fairness**

- The self-parking simulator was "unstable": the same genome produced different fitness values. — [Trekhleb](https://trekhleb.dev/blog/2021/self-parking-car-evolution/)
- Linesight labels all of its runs as "Tool Assisted", separating them from human records. — [Linesight docs](https://linesight-rl.github.io/linesight/build/html)
- The RL Zoo itself reports deterministic-policy evaluation over many episodes and warns that each entry is a single run. — [RL Zoo benchmark](https://github.com/DLR-RM/rl-baselines3-zoo/blob/master/benchmark.md)
- Point estimates over few runs can reverse conclusions; use intervals and IQM. — [Agarwal et al.](https://arxiv.org/abs/2108.13264)

### Inferences

**Leaderboard recipe implied by these sources**
1. Players submit a frozen policy: weights, architecture and sensor configuration, plus the engine version. Do not submit training runs.
2. The server (or every client) re-simulates the policy on a versioned, fixed-timestep, single-threaded or deterministically ordered simulator, using a fixed set of tracks and seeds.
3. Ranking uses a robust aggregate (mean or IQM over several seeded starts), not the single best run.
4. Store the replay as the action stream plus a state hash, so anyone can verify it.

**Policy inference must also be deterministic**
- tanh, exp and sigmoid inside the MLP are implementation-approximated in JS. Options:
  - ship your own deterministic tanh;
  - use ReLU or hard-tanh, which need only exactly specified IEEE operations;
  - or run inference in WASM with custom math.
- Avoid multithreaded float reductions whose order varies (Box2D's lesson). Optionally quantize weights to make inference bit-exact.
- `Math.fround` and plain IEEE add, multiply, divide and sqrt are deterministic. The risk sits in transcendental functions and in operation-order changes. This follows from the sources above; the exact JS spec text on FMA contraction was not checked.

**Training determinism**
- Same-machine replayability of a training session (fixed seeds, deterministic simulator, single-threaded learner) is cheap and useful for debugging ("replay my training").
- Cross-machine bit-identical training is not worth guaranteeing, given PyTorch's explicit non-guarantees and floating-point ordering effects. Fairness comes from evaluation, not training.

**Compute-budget fairness**
- If the competition is "who designs the best agent in X minutes", the budget should be measured in environment steps or generations, not wall-clock time. Players' laptops differ several-fold in speed.

### Gaps
- No source found that measures how fast floating-point divergence actually grows in a 2D car simulation, and whether lap times or leaderboard rankings change as a result, across browsers or CPUs.
- I did not verify the exact ECMAScript wording for `Math.tanh` and `Math.exp`, or whether any JS engine fuses multiply-add. The evidence covers sin, cos, hypot and atan, plus the bounce issue's list of other functions.
- No public description was found of how existing AI-racing leaderboards (DeepRacer community races, Trackmania TAS categories) verify submissions technically.
