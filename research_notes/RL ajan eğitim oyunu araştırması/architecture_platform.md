# Technical architecture & platform options for a game where players train their own RL / neural-network agents (status as of 18 Nov 2026)

Scope note: covers runtime/platform/sandboxing/editor/sharing/LLM architecture. RL algorithm sample-efficiency is covered by another researcher and is deliberately left out. Version numbers and dates were taken directly from npm, PyPI, crates.io and GitHub on 2026-11-18 unless stated otherwise. "Inferences" are the researcher's own reasoning and are not sourced facts.

---

## 1. In-browser training in 2026: TF.js, ONNX Runtime Web, WebGPU/WebNN, WGSL kernels, WASM SIMD + threads, browser physics, benchmarks

### Takeaway
You can train small networks in the browser in 2026, but no maintained, batteries-included browser *training* library exists. TensorFlow.js has had no release since Oct 2024. ONNX Runtime dropped training altogether. WebNN is still only in origin trial and targets inference. WebGPU now runs by default in Chrome/Edge, Safari 26 and Firefox on Windows/Apple-Silicon Macs. It still has gaps on Linux (including Steam Deck-class AMD GPUs in Chrome), Firefox Android and some Android GPUs. For tiny RL networks, CPU WASM (SIMD + threads) is likely the safer default, with WebGPU worth it only for big batched or fused workloads. Rapier (JS/WASM) and Box2D v3 are documented as cross-platform deterministic. That matters for leaderboards (see §5).

### Cited Findings

#### TensorFlow.js (dormant)
- The latest npm release of `@tensorflow/tfjs` is **4.22.0, published 2024-10-21**. No newer version existed on 2026-11-18, more than 2 years later — [npm @tensorflow/tfjs](https://www.npmjs.com/package/@tensorflow/tfjs); [GitHub releases](https://github.com/tensorflow/tfjs/releases)
- The WebGPU backend `@tensorflow/tfjs-backend-webgpu` is also stuck at **4.22.0 (2024-10-21)** — [npm](https://www.npmjs.com/package/@tensorflow/tfjs-backend-webgpu)
- The 4.22.0 WebGPU notes contain only small fixes, e.g. "conditionally call deprecated GPUAdapter.requestAdapterInfo". No deprecation notice for TF.js or its WebGPU backend was found — [GitHub releases](https://github.com/tensorflow/tfjs/releases)
- Recent repo activity is maintenance chores only. Latest commits: 2026-04-06 "chore: Migrate gsutil usage to gcloud storage", 2025-06-06 "Remove hub from tests", 2025-05-29 "Add NAPI-v9 support to tfjs-node-gpu". The repo has about 19.2k stars and is not archived — [GitHub commits](https://github.com/tensorflow/tfjs/commits)
- Old TF.js team numbers (2020 W3C talk, inference rather than training):
  - MobileNet on a 2018 MacBook Pro: ~19.6 ms on WebGL vs ~98.4 ms on WASM.
  - PoseNet, WebGPU vs WebGL: 41.7 vs 51.1 ms on a discrete Radeon Pro 555X, but 119.5 vs 106.5 ms on integrated Intel UHD 630. So WebGPU was *slower* on the integrated GPU.
  - Source: [W3C ML workshop talk](https://www.w3.org/2020/06/machine-learning-workshop/talks/fast_client_side_ml_with_tensorflow_js.html)
- The TF.js platform guide says the best way to choose a backend is to test each one — [TF.js platform guide](https://www.tensorflow.org/js/guide/platform_environment)

#### ONNX Runtime Web (inference only now)
- ORT Web 1.17.0 added "support for training on the web, focusing on federated learning and developer exploration scenarios" — [onnxruntime-web 1.17.0 notes](https://newreleases.io/project/npm/onnxruntime-web/release/1.17.0)
- ORT 1.20.0 release notes: "All ONNX Runtime Training packages have been deprecated". 1.19.2 was the last release that published training packages — [onnxruntime-web 1.20.0 notes (mirror of GitHub release)](https://newreleases.io/project/npm/onnxruntime-web/release/1.20.0)
- PyPI confirms it: `onnxruntime-training` latest is **1.19.2 (2024-09-03)** — [PyPI](https://pypi.org/project/onnxruntime-training/)
- Current inference versions:
  - `onnxruntime-web` **1.31.1 (2026-10-26)** — [npm](https://www.npmjs.com/package/onnxruntime-web)
  - native `onnxruntime` **1.32.0 (2026-11-13)** — [PyPI](https://pypi.org/project/onnxruntime/)
- ORT docs advise keeping the default WASM execution provider for "very lightweight models" and using WebGPU for heavier models — [ORT WebGPU EP tutorial](https://onnxruntime.ai/docs/tutorials/web/ep-webgpu.html)
- The WebNN EP is available in Chrome/Edge only behind the "Enables WebNN API" flag — [ORT WebNN EP tutorial](https://onnxruntime.ai/docs/tutorials/web/ep-webnn.html)
- The README (1.29) says both the WebGPU and WebNN backends are "still an experimental feature" — [onnxruntime-web README](https://cdn.jsdelivr.net/npm/onnxruntime-web@1.29.0/README.md)
- ORT Web binaries are large: `ort-wasm-simd-threaded.wasm` is 14.85 MB and the GPU-capable `ort-wasm-simd-threaded.jsep.wasm` is 29.52 MB (uncompressed) — [jsDelivr file listing](https://data.jsdelivr.com/v1/packages/npm/onnxruntime-web@1.31.1)

#### WebGPU availability (gpuweb implementation-status wiki, edited 2 Oct 2026)

Source for this whole list: [gpuweb wiki](https://github.com/gpuweb/gpuweb/wiki/implementation-status)

- **Chromium (Chrome, Edge):**
  - Windows x86/x64, macOS and ChromeOS: shipped in Chrome 113.
  - Windows ARM64: behind a flag.
  - Android: Android 12+ with ARM/Qualcomm/Intel GPUs since Chrome 121. Imagination GPUs on Android 16+ since Chrome 139. Samsung Xclipse and other GPUs: TBD.
  - Linux: Intel Gen12+ since Chrome 144. NVIDIA on Wayland (driver ≥535.183.01) since Chrome 147. All other Linux GPUs are behind `--enable-unsafe-webgpu` plus Vulkan flags.
- **Firefox:**
  - Windows: Firefox 141 (July 2025).
  - Apple-Silicon Macs: Firefox 145 on macOS 26+, and Firefox 147 on all macOS versions.
  - Intel Macs and Linux: Nightly only. Mozilla "expects to ship on Linux in 2026".
  - Android: off by default.
- **Safari:** on by default from version 26 on macOS, iOS/iPadOS and visionOS.

#### WebNN
- Chrome put WebNN into an **origin trial starting M146, planned through M148**:
  - Android was excluded because of "the implementation's immaturity".
  - The trial start was delayed by release-blocking issues.
  - Sources: [blink-dev Intent to Experiment](https://groups.google.com/a/chromium.org/g/blink-dev/c/5CWKSChYo98); [blink-dev msg (Android excluded)](https://mid.mail-archive.com/blink-dev@chromium.org/msg15857.html); [blink-dev msg (M146–M148)](https://mid.mail-archive.com/blink-dev@chromium.org/msg15748.html); [Phoronix on Chrome 146 beta](https://phoronix.com/news/chrome-146-beta)
- The W3C published an updated WebNN Candidate Recommendation in January 2026 — [W3C WebML WG activity 2026](https://www.w3.org/groups/wg/webmachinelearning/activity/2026/)
- A search for a WebNN "Intent to Ship" on blink-dev found none. Only the Intent to Experiment threads came up — [blink-dev](https://groups.google.com/a/chromium.org/g/blink-dev)

#### Custom WGSL kernels and dispatch overhead
- A Feb 2026 study measured the WebGPU API cost **per dispatch** at ~24–36 µs on Vulkan and ~32–71 µs on Metal, or ~95 µs total per operation including the Python-side cost:
  - Naive single-op benchmarks overestimate dispatch cost by ~20×.
  - Kernel fusion improved throughput by 53% on Vulkan.
  - The context is LLM inference at batch size 1, not small-MLP training.
  - Source: [arXiv 2604.02344](https://arxiv.org/abs/2604.02344)
- An MSc thesis trained classical models with WebGPU compute shaders in the browser. It reports 2.5 s for WebGPU logistic regression vs 19 s for a CPU-bound MLP (not a like-for-like comparison). It also notes prior work had "not thoroughly compared WebGPU to CPU training" — [NCI thesis PDF](https://norma.ncirl.ie/9929/1/shashidharyaligar.pdf)

#### WASM SIMD + threads, SharedArrayBuffer, COOP/COEP
- Safari 15.2 re-enabled SharedArrayBuffer and Wasm threads for pages served with `Cross-Origin-Opener-Policy: same-origin` + `Cross-Origin-Embedder-Policy: require-corp` — [WebKit blog](https://webkit.org/blog/12140/new-webkit-features-in-safari-15-2/)
- Chrome 137 (May 2025) added the `Document-Isolation-Policy` header:
  - It is a per-document way to get cross-origin isolation (and SharedArrayBuffer) without COOP+COEP.
  - It needs out-of-process iframes and "might lead to increased memory consumption".
  - Sources: [Chrome blog](https://developer.chrome.com/blog/document-isolation-policy); [blink-dev reverse OT thread](https://groups.google.com/a/chromium.org/g/blink-dev/c/4tDmckQLZLQ)
- Document-Isolation-Policy is Chromium-only. Firefox and Safari "have not published support signals" — [http.dev](https://http.dev/document-isolation-policy)
- Relaxed SIMD:
  - Supported in Chrome/Edge 114+ and in Firefox (caniuse lists 146–151 as supported).
  - Safari status was not confirmed in this research.
  - Sources: [caniuse relaxed SIMD](https://caniuse.com/wf-wasm-simd-relaxed); [caniuse wasm threads](https://caniuse.com/wasm-threads)
- itch.io offers a "SharedArrayBuffer support" checkbox in Embed Options, which serves the isolation headers. Users report side effects:
  - broken third-party iframe embeds (e.g. a Steam wishlist widget)
  - missing screenshots on desktop
  - Safari problems
  - Source: [itch.io thread](https://itch.io/t/2025776/experimental-sharedarraybuffer-support)
- Godot 4.3 brought back single-threaded web export, so no SharedArrayBuffer is needed. This made the long-standing Apple-device issues "disappear" — [Godot web export progress report](https://godotengine.org/article/progress-report-web-export-in-4-3/)
- The TF.js WASM backend ships separate binaries for plain, SIMD and threaded-SIMD builds (~0.31–0.44 MB each). Feature-detected variants are standard practice — [jsDelivr listing](https://data.jsdelivr.com/v1/packages/npm/@tensorflow/tfjs-backend-wasm@4.22.0)

#### Browser physics engines
- **Rapier (Rust → WASM):**
  - The docs state the "WASM/Typescript/JavaScript version of Rapier is fully cross-platform deterministic". Conditions: the same Rapier version, identical initial conditions and insertion order, and initial values computed only with deterministic operations.
  - You can verify this by MD5-hashing `world.takeSnapshot()`.
  - Warning: `Math.sin`/`Math.cos` are not cross-platform deterministic.
  - Source: [Rapier JS determinism docs](https://rapier.rs/docs/user_guides/javascript/determinism)
- In Rust, cross-platform determinism needs the `enhanced-determinism` feature, which cannot be combined with `simd8` — [Rapier Rust determinism docs](https://rapier.rs/docs/user_guides/rust/determinism/)
- Rapier versions:
  - npm `@dimforge/rapier2d` **0.21.0 (2026-09-25)** — [npm](https://www.npmjs.com/package/@dimforge/rapier2d)
  - a separate `@dimforge/rapier2d-deterministic` package (created 2025-03-06), also 0.21.0 — [npm](https://www.npmjs.com/package/@dimforge/rapier2d-deterministic)
  - WASM size ≈ 2.44 MB — [jsDelivr listing](https://data.jsdelivr.com/v1/packages/npm/@dimforge/rapier2d-deterministic@0.21.0)
  - Rust crate `rapier2d` 0.36.1 — [crates.io](https://crates.io/crates/rapier2d)
- **Box2D v3:**
  - Erin Catto made v3 cross-platform deterministic, tested on x64/ARM with MSVC/GCC/Clang.
  - How: FMA contraction and fast-math disabled, and C-library `sinf`/`cosf`/`atan2f` replaced by custom approximations, with "no noticeable performance cost".
  - Multithreaded determinism was also addressed.
  - Source: [box2d.org "Determinism" (Aug 2024)](https://box2d.org/posts/2024/08/determinism/)
- Box2D 3.1.0 release notes list "Cross-platform determinism" — [Box2D 3.1 release notes](https://box2d.org/documentation/md_release__notes__v310.html)
- Box2D versions:
  - latest **v3.2.0 (2026-10-19)** — [GitHub](https://github.com/erincatto/box2d/releases)
  - Community WASM port `box2d3-wasm` **6.0.0 (2026-10-26)** with ~0.6 MB .wasm builds — [npm](https://www.npmjs.com/package/box2d3-wasm); [jsDelivr listing](https://data.jsdelivr.com/v1/packages/npm/box2d3-wasm@6.0.0)
- **planck.js** (pure JS/TS 2D engine): **1.5.1 (2026-10-12)**, with a min.js of ~0.30 MB — [npm planck](https://www.npmjs.com/package/planck)
- **matter-js:** last release 0.20.0 (2024-06-23), so it is stale — [npm](https://www.npmjs.com/package/matter-js)

### Inferences
- **Don't build on TF.js for a 2027 launch.** It still works and has autograd plus WebGL/WebGPU/WASM backends, which makes it fine for a prototype. But 25 months without a release is a maintenance risk, so plan to own the small amount of ML code you need. For an MLP policy plus PPO/DQN/ES, that is a few thousand lines in TS, Rust→WASM or WGSL. ORT Web is useful only to *run* shared ONNX models, not to train them.
- **Tiny networks: the CPU likely wins.** A typical "AI learns to drive" policy has ~1k–100k parameters, such as 10 ray sensors → 64 → 64 → 2. With 25–70 µs per WebGPU dispatch and dozens of ops per training step, GPU overhead can exceed the compute. WASM SIMD on one or more threads is probably faster and certainly more portable.
- **When WebGPU pays off:** only for thousands of agents in parallel, such as neuroevolution populations or many simultaneous cars, with fused kernels (one dispatch per layer per batch). That also suits a showcase visual of "1,000 cars learning at once".
- **Always ship a CPU fallback.** WebGPU must be an optional accelerator because of the gaps on Linux, Firefox Android and some Android GPUs.
- **Threads cost you deployment friction.** Multithreaded WASM needs COOP/COEP on every host (own site, itch.io checkbox, Steam wrapper). Design for a single-threaded fallback, and use the time-sliced main thread or several Workers with message passing when SharedArrayBuffer is unavailable.
- **Physics for a 2D racing seed:**
  - Box2D v3 WASM (small, deterministic by design) or Rapier's deterministic package both suit verified leaderboards.
  - A custom arcade "bicycle model" car with ray casts against track polylines is even simpler. It is trivially deterministic and easy to vectorize, including on the GPU, but it gives up general rigid-body physics.
  - Use only basic IEEE arithmetic plus custom trig, as Box2D v3 does.
- **Watch Rapier's package choice.** A separate `-deterministic` npm package has existed since 2025, so the default package may not use the deterministic build configuration. Pin the deterministic package explicitly for scored runs (unverified, so check the rapier.js changelog).

### Gaps
- No rigorous public benchmark of *training* a small MLP in the browser (WASM-SIMD vs WebGPU vs TF.js) was found. A microbenchmark should be built early, e.g. one PPO update of a 64×64 MLP on 2,048 samples per backend.
- No official Google statement on TF.js maintenance status was found. The "dormant" label is inferred from release and commit history.
- WebNN status after the M146–M148 origin trial (any Intent to Ship) could not be confirmed. Its inference-only scope was not re-verified against the spec text in this session.
- Safari relaxed-SIMD support could not be confirmed. Firefox Linux/Android WebGPU had not shipped as of the Oct 2026 wiki.
- Background-tab throttling of Workers and timers during long training runs was not researched.

---

## 2. Desktop options: Godot RL Agents, Unity ML-Agents (+ Sentis/Inference Engine), Unreal Learning Agents, LibTorch, Rust ML (Burn, candle), ONNX Runtime native; Steam distribution

### Takeaway
All three mainstream engine RL toolkits assume a **separate Python + PyTorch trainer**. They are built for developers training NPCs, not for shipping training to players. Python version pins, the PyTorch download (~0.44 GB CPU, ~5 GB unpacked with CUDA) and CUDA/driver breakage all count against shipping them on Steam. ONNX Runtime no longer trains. The cleanest native path for player-side training is a self-contained trainer embedded in the game. Options are Rust/Burn on wgpu (Vulkan/Metal/DX12) or CPU, or a hand-written small MLP + RL loop. The same Rust core can also compile to WASM for a web build.

### Cited Findings

#### Godot RL Agents
- Python package `godot-rl` **0.8.2 (2025-02-25)**. Repo last pushed 2026-07-10, latest commits June 2026 (an SB3-contrib LSTM example), ~1.6k stars, MIT — [PyPI](https://pypi.org/project/godot-rl/); [GitHub](https://github.com/edbeeching/godot_rl_agents)
- It supports StableBaselines3, Sample Factory (Mac/Linux only), Ray RLlib and CleanRL — [README](https://github.com/edbeeching/godot_rl_agents)
- ONNX export is labelled **experimental**. Inference needs the **Godot 4 .NET (mono)** editor — [README](https://github.com/edbeeching/godot_rl_agents)
- Godot and Python talk over a TCP socket: the Python env imports `socket`, and the Godot plugin's `sync.gd` uses `StreamPeerTCP` — [godot_env.py](https://github.com/edbeeching/godot_rl_agents/blob/main/godot_rl/core/godot_env.py); [sync.gd](https://github.com/edbeeching/godot_rl_agents_plugin/blob/main/addons/godot_rl_agents/sync.gd)
- Third-party "Godot Native Reinforcement Learning" 0.4.0 (listed 2026-07-19) targets Godot 4.5+ with native **ncnn** inference. It still trains with the stock godot-rl Python package — [Godot Asset Library](https://godotengine.org/asset-library/asset/5358)
- Other current Python RL stack versions: stable-baselines3 **2.9.2 (2026-10-26)**, gymnasium **1.4.0 (2026-10-05)** — [PyPI SB3](https://pypi.org/project/stable-baselines3/); [PyPI gymnasium](https://pypi.org/project/gymnasium/)

#### Unity ML-Agents + Sentis / Inference Engine
- Package changelog, newest first — source for all entries: [ML-Agents changelog](https://docs.unity3d.com/Packages/com.unity.ml-agents@4.0/changelog/CHANGELOG.html)

  | Package | Date | Notes |
  |---|---|---|
  | 4.0.3 | 2026-04-17 | "Upgraded to Sentis 2.6.1"; Fast Enter Play Mode for CoreCLR |
  | 4.0.2 | 2026-02-03 | Inference Engine 2.5.0 |
  | 4.0.1 | 2025-12-04 | Inference Engine 2.4.1; Python Torch constrained to 2.8 |
  | 4.0.0 (Release 23) | 2025-08-28 | Inference Engine 2.2.1; minimum Unity 6000.0 |
- The repo is still being committed to, e.g. 2026-10-27 "Adding CoreCLR" and 2026-10-29 "Fix PPO and POCA value estimate buffer keys". Latest GitHub release: `release_23_tag` (published 2025-09-02) — [GitHub](https://github.com/Unity-Technologies/ml-agents); [releases](https://github.com/Unity-Technologies/ml-agents/releases)
- The Python trainer `mlagents` is still at **1.1.0 (2024-10-05)** and requires **Python >=3.10.1, <=3.10.12** — [PyPI mlagents](https://pypi.org/project/mlagents/)
- Deprecation scare:
  - Unity 6000.1 showed ML-Agents as "deprecated" in Package Manager. A Unity staffer said they were "not sure why" and escalated it.
  - The issue tracker lists it as an incorrect label that made the package uninstallable.
  - No official roadmap statement was found.
  - Sources: [Unity Discussions](https://discussions.unity.com/t/is-ml-agents-being-deprecated/1643681); [Unity issue tracker](https://issuetracker-mig.prd.it.unity3d.com/issues/ml-agents-package-has-incorrect-deprecated-label-and-so-cant-be-installed)
- Naming confusion between Sentis and Inference Engine:
  - Sentis was renamed **Inference Engine** with version 2.2 (Unity 6.2) — [Inference Engine 2.2 "What's new"](https://docs.unity3d.com/Packages/com.unity.ai.inference@2.2/manual/whats-new.html)
  - Later changelogs (2.4/2.6) contain "Renamed Inference Engine to Sentis", and users asked whether the name reverted. No official explanation was found — [Unity forum](https://discussions.unity.com/t/did-inference-engine-package-revert-to-the-old-sentis-name/1695183); [IE 2.6 changelog](https://docs.unity3d.com/Packages/com.unity.ai.inference@2.6/changelog/CHANGELOG.html)

#### Unreal Engine Learning Agents (+ AMD Schola)
- In UE 5.7 the plugin's Python lives under `Engine\Plugins\Experimental\LearningAgents\Content\Python`. A forum log shows it is still filed under "Experimental" — [UE forum (5.7 log)](https://forums.unrealengine.com/t/running-into-a-python-cleanup-problem-on-learning-agents-after-migrating-project-to-new-system/2728975)
- Learning Agents trains with **PyTorch** and runs inference at runtime with a custom CPU engine (NNERuntimeBasicCpu) — [UE forum](https://forums.unrealengine.com/t/what-is-the-underlying-neural-network-library-used-in-the-plugin-of-learning-agents/1639333)
- Epic's tech note on "PyTorch CUDA Python dependency issues":
  - The PyTorch CUDA download link moved, so installs can end up incomplete.
  - UE 5.6/5.7 use a cu124 index set under Project Settings › Python Pip Install.
  - UE 5.7 points to a `PythonMLPackages` plugin.
  - Source: [Epic tech note](https://forums.unrealengine.com/t/tech-note-pytorch-cuda-python-dependency-issues/2685326)
- RTX 50-series GPUs needed users to edit the PyTorch version in `PythonMLPackages.uplugin` and turn off strict hashing — [UE forum](https://forums.unrealengine.com/t/is-it-possible-to-use-an-gpu-rtx-5000-series-for-learning-agents-there-is-a-problem/2682865)
- An Epic staff reply, surfaced by search (exact post not opened), says inference works in a shipped game but "you can't really do training at runtime" unless the engine's Python environment is installed on the device. The same thread family says 5.6 can scale training out to "~100s of game processes" — [UE forum Learning Agents course thread](https://forums.unrealengine.com/t/course-learning-agents-5-5/2123144)
- Epic has an official "Learning to Drive" tutorial thread for Learning Agents, which is the same seed scenario as this game — [UE forum tutorial](https://forums.unrealengine.com/t/tutorial-learning-to-drive/1275490)
- AMD Schola v2 is an alternative UE plugin. It supports UE 5.5–5.7 and works with Gym, RLlib and SB3 on Python 3.10–3.12 — [AMD Schola](https://gpuopen.com/amd-schola/); [Schola v2 announcement](https://gpuopen.com/learn/announcing-amd-schola-v2-nextgen-rl-unreal-engine/)

#### LibTorch / PyTorch embedding
- Download sizes reported by OpenNN, a competitor, so less neutral:
  - CPU libtorch from download.pytorch.org (read 2026-06-07): **442 MB**.
  - LibTorch 2.8.0 with CUDA 12.6 unpacks to **5.01 GB**: libtorch_cuda.so ~1.53 GB, cuDNN ~0.98 GB, cuBLAS ~0.56 GB.
  - Sources: [OpenNN CPU deployment size](https://www.opennn.net/?p=882); [OpenNN GPU deployment size](https://www.opennn.net/?p=883)
- PyTorch latest is **2.15.0 (2026-10-28)** and requires Python ≥3.11. That conflicts with ML-Agents' Python 3.10 pin — [PyPI torch](https://pypi.org/project/torch/); [PyPI mlagents](https://pypi.org/project/mlagents/)

#### Rust ML (Burn, candle) and ONNX Runtime native
- **Burn:**
  - **0.22.1**: GitHub release 2026-10-20, crates.io updated 2026-11-09, ~16.3k stars, Apache-2.0 — [GitHub releases](https://github.com/tracel-ai/burn/releases); [crates.io](https://crates.io/crates/burn)
  - **0.21.0 (May 7, 2026)** added an "early" **off-policy RL training loop**: a DQN CartPole example with 40,000 steps, 8 parallel environments and a 50k replay buffer — [Tracel blog 0.21.0](https://tracel.ai/blog/release-0.21.0)
  - 0.21.0 also added **burn-flex**, a pure-Rust eager CPU backend "for WebAssembly and embedded targets" that replaces burn-ndarray — [Tracel blog 0.21.0](https://tracel.ai/blog/release-0.21.0)
  - 0.21.0 claims "up to 8.2× lower framework overhead" — [Tracel blog 0.21.0](https://tracel.ai/blog/release-0.21.0)
  - The wgpu backend runs on Vulkan, DX12, Metal, OpenGL and WebGPU, and "can also be compiled to Web Assembly to run in the browser while leveraging the GPU". The fusion feature may need disabling on wasm — [burn-wgpu README](https://docs.rs/crate/burn-wgpu/0.21.0/source/README.md); [burn README](https://docs.rs/crate/burn)
  - Official browser examples found are inference only (e.g. MNIST inference web) — [burn-wgpu docs](https://docs.rs/crate/burn-wgpu/0.21.0/source/README.md)
- Supporting crates: `wgpu` 30.0.2, `cubecl` 0.11.4 — [crates.io wgpu](https://crates.io/crates/wgpu); [crates.io cubecl](https://crates.io/crates/cubecl)
- **candle (Hugging Face):** `candle-core` **0.11.1** (crates.io updated 2026-10-31), ~21.3k stars. The repo publishes no GitHub releases, only crates — [crates.io](https://crates.io/crates/candle-core); [GitHub](https://github.com/huggingface/candle)
- **ONNX Runtime native** no longer ships training packages (deprecated in 1.20, see §1) — [PyPI onnxruntime-training](https://pypi.org/project/onnxruntime-training/)

#### Steam distribution context
- October 2026 Steam survey: Windows 93.7%, macOS **2.35%**, Linux just under 4% — [Phoronix](https://phoronix.com/news/Steam-Survey-October-2026)
- The RTX 3060 and 16 GB RAM are again the most common configuration — [Windows Report](https://windowsreport.com/?p=1514336)
- Valve recommends Vulkan as the primary graphics API for Steam Deck — [Steamworks Steam Deck recommendations](https://partner.steamgames.com/doc/steamdeck/recommendations)
- Webview wrappers:
  - Tauri uses the system webview: WebView2 (Chromium) on Windows, WKWebView on macOS, WebKitGTK on Linux. WebGPU availability therefore depends on each OS webview — [Tauri webview versions](https://v2.tauri.app/reference/webview-versions/)
  - A Tauri maintainer noted you cannot enable feature flags in WKWebView — [Tauri issue #6381](https://github.com/tauri-apps/tauri/issues/6381)
  - A Valve steam-runtime issue reports an Electron 42.3.3 app crashing under Steam Linux Runtime 4.0 with native Wayland on NVIDIA, falling back to XWayland. This is a single report — [steam-runtime issue #830](https://github.com/ValveSoftware/steam-runtime/issues/830)

### Inferences
- **Python-trainer engines (ML-Agents, Godot RL Agents, Learning Agents, Schola) suit prototyping or a "pro mode", not mainstream player training.** Shipping them to players means bundling:
  - a pinned CPython (3.10 for ML-Agents) plus PyTorch (hundreds of MB CPU-only, GBs with CUDA), installed per-user
  - handling CUDA/driver drift, as the UE tech notes show
  - Apple Silicon support
  - no in-process sandbox for player Python (see §3)
- **Unity ML-Agents is maintained but slow-moving.** Package updates continue in 2026, but the trainer has been on PyPI 1.1.0 since Oct 2024. The deprecation-label episode and the Sentis/Inference Engine renames signal low strategic priority. Unity's inference package cannot train, so Unity would need its own C# trainer anyway.
- **A self-contained native trainer is the most shippable.** Two routes:
  - **Rust core:** Burn (wgpu → Vulkan/Metal/DX12, or CPU via flex/ndarray) embedded through Godot GDExtension or Bevy. This gives one codebase for Win/Mac/Linux/Steam Deck and can also compile to WASM.
  - **Hand-rolled MLP + RL in C#/C++/Rust:** for networks this small, the code is a few thousand lines with zero dependencies and a binary of a few MB.
  - Burn's 0.x API churn (0.21 → 0.22 in ~6 months, backend deprecations) is a real cost. A thin internal NN layer limits exposure.
- **GPU is optional for desktop too.** These networks are small, so CPU multi-env simulation, not GPU tensor math, will usually be the bottleneck. GPU matters mainly for massive parallel populations.
- **Steam Deck/Linux (~4%) and macOS (~2.35%) are small but vocal audiences.** A Vulkan/Metal path via wgpu covers them without CUDA. A browser build wrapped in Electron bundles its own Chromium and so controls flags. But Chromium's Linux WebGPU is flag-gated on non-Intel/non-NVIDIA-Wayland GPUs, which includes Steam Deck's AMD APU (inference from the wiki table; not tested).

### Gaps
- No official Unity roadmap statement on ML-Agents' future was found.
- The official UE 5.7 Learning Agents docs and release notes were not read. Experimental status and "no runtime training" come from forum posts.
- Apple-Silicon share of Steam macOS users was not found.
- No source tested Electron/Tauri + WebGPU on Steam Deck.
- LibTorch sizes come from a competitor and should be confirmed at download.pytorch.org.
- No browser-side *training* example for Burn on WebGPU was found. It is technically plausible (autodiff + wgpu on wasm) but undemonstrated.

---

## 3. Player-written code: performance and security options, existing games, per-call overhead, compilation/vectorization

### Takeaway
A reward function may run 10⁵–10⁶+ times per second during fast-forward training. Interpreters inside WASM (Pyodide ~12 MB, QuickJS ~0.5 MB, MicroPython ~0.45 MB) are safe but slow per call, and each JS↔interpreter crossing costs more. The fast paths are:
- **compile** player code into the host's JIT language (JS in a locked-down Worker, or native/Luau codegen on desktop)
- **vectorize**: one call per step over all agents' arrays instead of one call per agent

Successful programming games either build a **custom language/interpreter** for control (The Farmer Was Replaced), use **hard isolation with CPU budgets** (Screeps: V8 isolates, 1 CPU = 1 ms), or turn **API usage into a game resource** (Bitburner RAM cost). A restricted DSL that compiles from both text and nodes (see §4) gives safety, speed, server re-execution and LLM-friendliness at once.

### Cited Findings

#### Python in the browser
- **Pyodide 314.0 (released 2026-06-09):**
  - New Python-version-based numbering; ships **Python 3.14.2** and **Emscripten 5.0.3**.
  - PEP 783 was accepted, so wasm wheels can now be published on PyPI.
  - Restoring ssl/sqlite3/lzma "increases the initial download size" (no figures given).
  - Source: [Pyodide 314.0 release blog](https://blog.pyodide.org/posts/314-release/)
- Latest npm is **314.0.8 (2026-11-13)** — [npm pyodide](https://www.npmjs.com/package/pyodide)
- Core download: `pyodide.asm.wasm` **9.60 MB** + `python_stdlib.zip` **2.55 MB** (uncompressed) — [jsDelivr listing](https://data.jsdelivr.com/v1/packages/npm/pyodide@314.0.8)
- Speed: one blog estimates 3–5× slower than native CPython on pure-Python loops (unsourced, weak) — [datadaily blog](https://datadaily.pages.dev/pyodide-python-webassembly-browser)
- A Pyodide maintainer's EuroPython 2026 talk says the team is working to close "the large gap" between interpreter performance on WebAssembly and on native — [EuroPython 2026 talk](https://programme.europython.eu/europython-2026/talk/QHFXXA/)
- An old BLAS matmul gist showed ~5–10× slower than native (Firefox 87, Netlib BLAS) — [gist](https://gist.github.com/rth/c71fe792eb56fb271317e35e08576c7a)
- **MicroPython:**
  - **v1.29.0 (2026-08-24)** — [GitHub releases](https://github.com/micropython/micropython/releases)
  - The WebAssembly (PyScript) port's `micropython.wasm` is **0.45 MB**, or 0.64 MB with the `ulab` NumPy-like module — [jsDelivr listing](https://data.jsdelivr.com/v1/packages/npm/@micropython/micropython-webassembly-pyscript@1.29.0-6)

#### JavaScript sandboxes
- **QuickJS (quickjs-emscripten):**
  - **0.32.0 (2026-02-16)**, WASM module ~**0.50 MB** — [npm](https://www.npmjs.com/package/quickjs-emscripten); [jsDelivr listing](https://data.jsdelivr.com/v1/packages/npm/@jitl/quickjs-wasmfile-release-sync@0.32.0)
  - QuickJS is an interpreter. On a scalar loop, plain QuickJS took **836.9 µs**, QuickJS-with-JIT 25.8 µs and Bun 13.0 µs — [quickjs-jit docs](https://docs.rs/crate/quickjs-jit/latest)
  - Bellard's benchmark uses V8's JIT as the high-performance reference — [QuickJS bench](https://bellard.org/quickjs/bench.html)
- **SES / Hardened JavaScript:**
  - `ses` **2.3.0 (2026-08-13)** — [npm](https://www.npmjs.com/package/ses)
  - `lockdown()` hardens the shared intrinsics. Each `Compartment` gets its own global object, and capabilities are passed in explicitly via `globals` — [Endo SES README](https://github.com/endojs/endo/blob/HEAD/packages/ses/README.md)
  - Compartments share one JS agent, so they **cannot stop availability or memory-exhaustion attacks** (infinite loops). Workers or watchdogs are still needed — [Endo SES README](https://github.com/endojs/endo/blob/HEAD/packages/ses/README.md)
  - MetaMask/LavaMoat use SES as their sandbox — [LavaMoat docs](https://lavamoat.github.io/about/runtime-environment/)
- **JS↔WASM call cost:** Mozilla reported in 2018 that JS↔WebAssembly calls in Firefox became faster than many JS→JS calls (non-inlined) — [Mozilla Hacks](https://hacks.mozilla.org/2018/10/calls-between-javascript-and-webassembly-are-finally-fast-%F0%9F%8E%89/)

#### Lua / Luau
- **Luau** (Roblox's Lua) is "designed with embedding in mind".
  - Its sandbox removes unsafe stdlib features and adds VM hooks for isolation.
  - The official docs say the sandbox is **not formally proven**, because the stack is C++.
  - Embedders should protect bytecode.
  - Sources: [luau.org](https://luau.org/); [luau.org/sandbox](https://luau.org/sandbox)
- Luau **native code generation** (x64/arm64) compiles hot functions to machine code. Gains are mostly for numeric code, and C↔Luau transitions don't get faster — [Roblox native codegen docs](https://create.roblox.com/docs/luau/native-code-gen); [DevForum preview](https://devforum.roblox.com/t/luau-native-code-generation-preview-studio-beta/2572587)
- Luau **0.747 (2026-11-13)** — [GitHub releases](https://github.com/luau-lang/luau/releases)
- Rust bindings `mlua` 0.12.2 support Lua/Luau — [crates.io](https://crates.io/crates/mlua)
- Lua in the browser: `wasmoon` (Lua 5.4 → WASM) was last published **2023-12-08**, so it is stale. `fengari` (Lua in pure JS) is 0.1.5 (2025-12-26) — [npm wasmoon](https://www.npmjs.com/package/wasmoon); [npm fengari](https://www.npmjs.com/package/fengari)

#### WASM sandboxing and other embeddables
- **Wasmtime** **50.0.2 (2026-11-16)** — [GitHub releases](https://github.com/bytecodealliance/wasmtime/releases)
  - It documents deterministic execution, e.g. NaN canonicalization, at some performance cost — [Wasmtime deterministic execution](https://docs.wasmtime.dev/examples-deterministic-wasm-execution.html)
  - **Extism** 1.41.0 (2026-10-09) is a cross-language WASM plugin framework — [GitHub](https://github.com/extism/extism)
- WebAssembly's own nondeterminism is limited, e.g. NaN bit patterns and some SIMD behaviors — [webassembly.org nondeterminism](https://www.webassembly.org/docs/nondeterminism/)
- Other Rust-embeddable script engines: Rhai 1.27.0 and Boa (JS) 0.22.0 — [crates.io rhai](https://crates.io/crates/rhai); [crates.io boa_engine](https://crates.io/crates/boa_engine)

#### How existing games do it
- **The Farmer Was Replaced:**
  - The language is Python-like but not full Python (it "isn't exactly Python" but is close enough for Python IntelliSense).
  - The developer: "I made a custom interpreter because I wanted control over some things like when and how long certain expressions take to execute." In other words, execution cost is part of the game design.
  - Sources: [itch.io dev comment](https://itch.io/post/8475930); [Steam page](https://store.steampowered.com/app/2060160/The_Farmer_Was_Replaced/)
- **Screeps:**
  - Moved from Node's `vm` (shared heap/GC/event loop) to **isolated-vm**, written by Marcel Laverdet: each player gets a separate V8 isolate with its own heap and GC — [Screeps blog](https://blog.screeps.com/2017/06/optimizations/)
  - CPU accounting: **1 CPU = 1 ms**, unused CPU goes into a bucket of up to 10,000 that funds bursts of up to 500 CPU/tick, and execution halts beyond that — [Screeps docs](https://docs.screeps.com/cpu-limit.html); [Screeps wiki](https://wiki.screepspl.us/CPU)
  - ~256 MB effective heap limit per player (2018-era figure; exceeding it may reset the VM) — [Screeps changelog](https://blog.screeps.com/categories/Changelogs/)
  - isolated-vm **v6.0.2 (2025-10-16)** — [GitHub](https://github.com/laverdet/isolated-vm)
- **Bitburner:**
  - Netscript "is simply a subset of JavaScript". Each API function has a **RAM cost**, multiplied by threads, which turns API usage into an in-game resource — [Bitburner docs](https://bitburner.readthedocs.io/en/latest/basicgameplay/scripts.html)
  - Latest release v3.0.1 (2026-05-17) — [GitHub](https://github.com/bitburner-official/bitburner-src)
- **Gladiabots:**
  - A node-based visual AI editor with conditions, actions, sub-AIs/subtrees and priorities, plus comment nodes — [Gladiabots wiki](https://wiki.gladiabots.com); [devlog 1.4.19](https://gfx47.itch.io/gladiabots/devlog/145603/1419-changelog-latest-dev-version)
  - Alpha 10.3 patch notes (2017) added counting, health+shield and distance-from-arena-border conditions, selectors and filters — [Gladiabots devlog "1.0.3 is live"](https://gfx47.itch.io/gladiabots/devlog/11792/gladiabots-103-is-live)

### Inferences

#### Per-call budget
Suppose fast-forward training runs 100k–1M agent-steps/s across Workers. If the reward is called once per agent-step, the whole call must cost ≤1–10 µs, including the crossing:
- **JIT-compiled JS in the same Worker as the simulation:** tens of ns for a small arithmetic function. This easily fits.
- **WASM-native code:** also easily fits.
- **QuickJS/MicroPython/Pyodide per agent per step:** an interpreted call plus argument marshalling plausibly costs µs-level time. This likely becomes the bottleneck. These figures are estimates, not measurements.
- **postMessage per step** between threads: far too slow. Keep the simulation, sensors, reward and policy in the same thread.

#### Recommended design (browser)
1. **Define reward and observation logic in a small typed IR or DSL.** Pure functions of a fixed state record: no I/O, no loops or only bounded loops, a fixed set of math ops.
2. **Compile the IR to JS source → `new Function`** inside a dedicated Worker:
   - JIT speed, no interpreter.
   - Wrap with SES `lockdown()` and frozen compartment globals for capability control.
   - A CSP that forbids network access.
   - Watchdog termination (`worker.terminate()`) for hangs.
   - Optionally compile to WGSL for GPU-batched populations.
3. **Use batch semantics.** `reward(stateArrays) → Float32Array` for all N agents in one call amortizes any boundary crossing. This is essential if Pyodide is offered: one NumPy-vectorized call per step, not one Python call per agent.
4. **Offer "real Python" as an advanced mode.** Run it in Pyodide with vectorized NumPy and expect a ~12 MB extra download plus seconds of startup. Alternatively, transpile a Python-like subset to the IR, as The Farmer Was Replaced does with its own language.

#### Recommended design (desktop)
- Luau (with native codegen and VM hooks) via mlua, or WASM plugins in Wasmtime with instruction budgets. Wasmtime's fuel/epoch interruption features were not re-verified in this session.
- Or the same DSL compiled to Rust closures or bytecode.
- In-process CPython has no robust sandbox.

#### Security model and execution limits
- **Security depends on whether code is shared.** Running your *own* code locally is low-risk. Running *other players'* shared code, such as a downloaded reward function or a community agent with custom sensors, is a malware vector unless it is sandboxed. A pure DSL largely removes this risk.
- **Execution budgets as a game mechanic** (Screeps CPU, Bitburner RAM, The Farmer Was Replaced timing) are proven designs. A "sensor/compute budget" could be a natural constraint for leaderboards.

### Gaps
- No published measurement of Pyodide JS→Python per-call overhead (PyProxy marshalling) or of quickjs-emscripten per-call overhead was found. Benchmark both against plain JS early.
- Pyodide 314 startup time and compressed download size are not stated officially.
- ShadowRealm (TC39) status in 2026 was not checked.
- The Farmer Was Replaced interpreter internals and Gladiabots editor internals are not publicly documented. Only design-level facts were found.

---

## 4. No-code layer: node-graph editors, block editors, dual representation / round-tripping

### Takeaway
- **React Flow (`@xyflow/react` 13.x)** and **Blockly (13.x, now under the Raspberry Pi Foundation)** are the healthiest options in Nov 2026.
- **Rete.js** is active but releases slowly.
- The original **litegraph.js** is stale, and the ComfyUI fork was folded into ComfyUI's frontend in Aug 2025.

The proven round-trip pattern is Microsoft MakeCode. Blocks and (Static) Python both convert through **one canonical language (Static TypeScript)**. Text that can't be shown as blocks becomes a **grey, read-only "code block"** that survives the round trip. Applied here: one typed IR/AST, with node graph and text editor as two views of it.

### Cited Findings
- **Blockly:**
  - Moved from Google to the **Raspberry Pi Foundation on 10 Nov 2025**. It stays free and open source, with no changes required for existing projects. The repos moved to the `RaspberryPiFoundation` GitHub organization — [Google Open Source Blog](https://opensource.googleblog.com/2025/10/blockly-graduates-from-google.html); [Raspberry Pi Foundation blog](https://www.raspberrypi.org/blog/new-home-for-blockly/)
  - Latest **blockly 13.4.0 (2026-10-13)**, ~13.6k stars, Apache-2.0 — [npm](https://www.npmjs.com/package/blockly); [GitHub](https://github.com/RaspberryPiFoundation/blockly)
- **MakeCode:**
  - "Both Blocks and Static Python are converted to Static TypeScript before being compiled". Blocks use Google Blockly — [MakeCode languages](https://makecode.com/language)
  - Python ↔ Static TypeScript conversion works both ways — [MakeCode Python](https://makecode.com/python)
  - Code that can't be converted shows as grey, read-only placeholder blocks that can still be moved — [MakeCode Python release blog](https://makecode.com/blog/minecraft/python-release); [pxt docs: JavaScript blocks](https://app.unpkg.com/pxt-core@13.1.2/files/common-docs/blocks/javascript-blocks.md)
  - There is an academic write-up: "TypeScript: From JavaScript to Blockly and Back" (Blocks+ 2018) — [SPLASH 2018](https://2018.splashcon.org/event/blocks-2018-papers-typescript-from-javascript-to-blockly-and-back)
  - The `microsoft/pxt` repo is still active (pushed 2026-11-17) — [GitHub](https://github.com/microsoft/pxt)
- **React Flow (xyflow):** `@xyflow/react` **13.0.2 (2026-11-17)**, ~39k stars, MIT — [npm](https://www.npmjs.com/package/@xyflow/react); [GitHub](https://github.com/xyflow/xyflow)
- **Rete.js:** `rete` **2.0.6 (2025-06-30)**, repo pushed 2026-10-25, ~12.3k stars, MIT, core package 0.23 MB unpacked — [npm](https://www.npmjs.com/package/rete); [GitHub](https://github.com/retejs/rete)
- **litegraph.js:**
  - The original `litegraph.js` was last published **2024-01-08 (0.7.18)** — [npm](https://www.npmjs.com/package/litegraph.js)
  - The Comfy-Org fork is **archived**: "As of August 5, 2025, Comfy-Org/litegraph.js is now part of the ComfyUI Frontend monorepo" — [Comfy-Org/litegraph.js README](https://github.com/Comfy-Org/litegraph.js)
  - The last npm `@comfyorg/litegraph` is 0.17.2 (2025-08-06) — [npm](https://www.npmjs.com/package/@comfyorg/litegraph)
- **Precedents in games:**
  - *while True: learn()* (Luden.io, 2018) is an ML-themed puzzle game where players wire visual nodes loosely based on real ML techniques. Critics found its ML teaching indirect or "pattern-matching puzzles" in disguise — [Games for Change](https://gamesforchange.org/?p=1403); [Medium critique 1](https://medium.com/@kanghuaq/game-critique-while-true-learn-192b788cc64f); [Medium critique 2](https://medium.com/@gregbunyea/design-for-educational-games-critique-3-e0c853315b8)
  - *Gladiabots* uses a condition/action node tree editor (see §3) — [Gladiabots wiki](https://wiki.gladiabots.com)

### Inferences
- **Canonical IR first.** Define a typed expression IR (JSON) for:
  - reward terms: sensor reading → transform → weight → sum
  - termination conditions
  - observation selection
  - network architecture: a layer list
  - hyperparameters

  Each view projects the same IR:
  - **sliders/forms** for hyperparameters and reward weights (beginner)
  - a **node graph** (React Flow is the safest bet on maintenance signals; Rete.js is the alternative) for reward and sensor wiring (intermediate)
  - a **text view** (Python-like or JS/TS-like) for experts
- **Round-trip rules, copying MakeCode:**
  - Text that parses into the IR subset becomes nodes.
  - Anything else becomes an opaque "code node" that keeps the text verbatim.
  - Node→text pretty-printing must be deterministic so diffs stay stable.
  - Keep layout metadata (node positions) separate from semantics.
- **The same IR feeds the compiler** in §3 (JS/WGSL codegen), server verification (§5) and LLM generation (§6). The LLM emits IR or DSL text, validated by the same parser.
- **Blocks vs nodes:** Blockly suits sequential "scripts" (e.g. episode-reset logic). Reward shaping and network design are dataflow, and node graphs (React Flow) fit them better. A hybrid is feasible: nodes for dataflow, with Blockly embedded in a node for small procedures.

### Gaps
- No production game was found that round-trips *node graphs* (as opposed to blocks) with editable text. MakeCode is the main precedent, and it is block-based.
- Rete.js's slower release cadence (last core release June 2025) may or may not matter. Its plugin ecosystem status was not checked.

---

## 5. Sharing & competition: model formats/sizes, deterministic re-verification, anti-cheat, async ghost races, server cost

### Takeaway
Agents are tiny (tens to hundreds of KB). Sharing and **server-side re-simulation** are therefore cheap, and the server-side verifier is far stronger than replay-file trust (Trackmania's replay validation has known blind spots).

The key design choice: leaderboards should score the **policy on the official metric (lap time)**, not the player's reward function. The server then only needs:
- agent spec (sensors + architecture)
- weights
- track
- a pinned simulation version

It never has to run player reward code. Bit-exact verification requires deterministic physics (Box2D v3 / Rapier deterministic) **and** deterministic CPU inference: no GPU, no relaxed-SIMD FMA, custom trig/activation functions. Client-side training costs the operator almost nothing. Cloud training would cost GPU-hours per player session.

### Cited Findings
- **safetensors:**
  - Layout: an 8-byte little-endian header length, then a JSON header (tensor names, dtypes, shapes, offsets), then raw tensor bytes — [huggingface/safetensors](https://github.com/huggingface/safetensors)
  - "No executable content … cannot run arbitrary code", unlike pickle-based `.pt`/`.bin` — [PyTorch safetensors page](https://pytorch.org/projects/safetensors/)
- **ONNX Runtime Web** can run shared ONNX models in-browser via WASM/WebGPU EPs (inference only; see §1) — [ORT WebGPU EP tutorial](https://onnxruntime.ai/docs/tutorials/web/ep-webgpu.html)
- **Deterministic physics:**
  - Rapier JS is cross-platform deterministic, verifiable via snapshot hashing, and warns against non-deterministic `Math.sin`/`Math.cos` in inputs — [Rapier JS determinism](https://rapier.rs/docs/user_guides/javascript/determinism)
  - Box2D v3 achieves cross-platform determinism by avoiding fast-math/FMA and replacing libm trig — [box2d.org determinism](https://box2d.org/posts/2024/08/determinism/)
- **WASM nondeterminism** is limited to areas such as NaN bit patterns and some SIMD behaviors. Wasmtime can canonicalize NaNs — [webassembly.org nondeterminism](https://www.webassembly.org/docs/nondeterminism/); [Wasmtime deterministic execution](https://docs.wasmtime.dev/examples-deterministic-wasm-execution.html)
- **Trackmania precedent:**
  - "Revalidate" is an open-source tool that validates Trackmania replays and ghosts on Docker-based dedicated servers.
  - Its summary says Trackmania 2 validated only Top-10 records. In-game replay validation has existed since 2003 but "has largely degraded" since Trackmania (2020).
  - Source: [Revalidate (GitHub)](https://github.com/BigBang1112/revalidate)
- Slowing game time with Cheat Engine is not visible in the replay file, so community investigations analyse inputs instead — [donadigo TMX replay investigation](https://donadigo.com/tmx1)
- A Trackmania developer analysed 15 years of records to root out cheaters and said fair records are above 99% — [PC Gamer](https://www.pcgamer.com/trackmania-dev-analyses-15-years-worth-of-records-to-root-out-the-cheaters)
- **Cloud GPU price snapshot (Sep–Oct 2026, varies widely):**
  - RTX 4090: ~$0.14–0.90/h (Vast.ai from $0.14; RunPod Community $0.34, Secure $0.74).
  - H100: ~$1.80–12.29/h.
  - Sources: [RunPod pricing](https://www.runpod.io/gpu-cloud/pricing); [Vast.ai pricing guide](https://vast.ai/article/how-much-does-it-cost-to-rent-a-gpu-in-the-cloud-live-pricing-guide); [getdeploying GPU reference](https://getdeploying.com/reference/cloud-gpu)

### Inferences

#### Sizes (own arithmetic)
- An MLP of 11 inputs → 64 → 64 → 2 has (11·64+64)+(64·64+64)+(64·2+2) = **5,058 parameters ≈ 20 KB** float32, or ~10 KB as fp16.
- Even a 256×256×3 MLP is ~0.3–0.5 MB.
- A recorded ghost trajectory of 60 s at 60 Hz × (x, y, heading) as float32 is ~43 KB raw.
- So the "agent package" (spec JSON + safetensors weights) is small enough for a URL-shareable blob store and P2P-style downloads.

#### Recommended package format
- `agent.json`: sensor config, architecture, normalization constants, sim/physics version, training metadata.
- `weights.safetensors`: safe to parse, language-neutral, readable in JS/Rust/Python.
- Optionally export ONNX for interoperability (e.g. a "train in PyTorch, race in game" pro mode). ONNX is heavier and needs ORT Web (~15–30 MB of WASM) to run in the browser.

#### Verification flow
1. The client submits `{track, simVersion, agent.json, weights}`.
2. The server rejects the submission if it breaks category limits (max params, sensor budget).
3. The server runs the **same deterministic WASM sim+inference binary** (Node or Wasmtime) to compute the official time.
4. Ghosts are either regenerated from the weights or stored as trajectories.

#### Bit-exactness requirements
- Fixed float32 (`Math.fround` / Float32Array or Rust f32).
- No relaxed-SIMD or fused ops in the scored path.
- No browser `Math.*` transcendental functions: use custom approximations for tanh/exp/sin.
- Fixed summation order.
- Never use WebGPU inference for scored runs. GPU float results are not guaranteed identical across vendors (an assumption, not sourced here). Use GPU only for training.

#### Anti-cheat stance
- Server re-simulation makes forged times impossible and makes timing cheats (slow-motion, input injection) irrelevant, because there are no human inputs.
- What *cannot* be verified is how the weights were produced, e.g. training offline in PyTorch or hand-editing them. Handle this through game design:
  - spec-limited categories (param or sensor budgets)
  - an "open" category that allows external tools
  - an "in-game trained" category that is only claimable, unless training is done or attested server-side, which is expensive
- Physics exploits will be found by agents (RL "specification gaming"). Fuzz tracks with agents before publishing leaderboards.

#### Server cost (estimate)
- Verifying a 60 s lap at 60 Hz is 3,600 steps. Each step is a ~10 kFLOP MLP plus 2D physics, so on the order of milliseconds of CPU in WASM.
- One commodity core can verify on the order of hundreds of runs per second. Verification and ghost serving are therefore negligible next to bandwidth and database costs.

#### Client vs cloud training
- Training on the client costs the operator nothing per session.
- Cloud training at even ~$0.34–0.90/h per GPU (and these workloads are often CPU-bound) makes a 30-minute player session cost ~$0.15–0.45. That only works as a paid or premium feature.

### Gaps
- No official Nadeo/Ubisoft documentation of server-side ghost validation was found. The Trackmania facts come from community tools and press.
- No source quantified cross-browser differences in `Math.sin`/`Math.tanh` results, or GPU vendor floating-point differences for inference. Both are treated as risks to engineer around.
- Real server-cost data for ghost-race and leaderboard services was not found.

---

## 6. Optional LLM features: natural language → reward code, training-curve tutor; on-device vs cloud

### Takeaway
Cloud small models make both features cost **well under $0.01 per request** at Nov 2026 list prices.

On-device is possible but costly in other ways:
- WebLLM 0.2.89 runs 0.6B–4B models in-browser, needing ~0.9–3.7 GB of VRAM plus a similar-sized download.
- Chrome's built-in Gemini Nano Prompt API is stable for web pages since Chrome 148 desktop, but needs ≥22 GB free disk and >4 GB VRAM (or 16 GB RAM), and isn't available on mobile.

A hybrid fits best: cloud (proxied through your server) by default, with optional local mode. In both cases the LLM output must pass through the same DSL parser and sandbox as player code.

### Cited Findings
- **WebLLM (MLC):**
  - `@mlc-ai/web-llm` **0.2.89 (2026-11-17)**, ~19.4k stars — [npm](https://www.npmjs.com/package/@mlc-ai/web-llm); [GitHub](https://github.com/mlc-ai/web-llm)
  - The prebuilt config lists 175 model entries. VRAM requirements (q4f16) — source: [WebLLM src/config.ts](https://github.com/mlc-ai/web-llm/blob/main/src/config.ts)

    | Model (q4f16) | VRAM |
    |---|---|
    | Llama-3.2-1B-Instruct | 879 MB |
    | Qwen3-0.6B | 1,403 MB |
    | Qwen2.5-Coder-1.5B-Instruct | 1,630 MB |
    | Qwen3-1.7B | 2,037 MB |
    | Llama-3.2-3B-Instruct | 2,264 MB |
    | Qwen2.5-Coder-3B-Instruct | 2,505 MB |
    | Qwen3-4B | 3,432 MB |
    | Phi-3.5-mini | 3,672 MB |
- **Browser LLM throughput:**
  - WebLLM paper: a 4-bit 3B model reached ~90 tok/s on an Apple M3 laptop — [arXiv 2412.15803](https://arxiv.org/abs/2412.15803)
  - Apr 2026 blog: Llama 3.1 8B 4-bit ~41 tok/s on an M3 Max via WebLLM (~80% of native MLC-LLM); Phi-3.5-mini 71 tok/s — [tianpan.co](https://tianpan.co/blog/2026-04-17-browser-native-llm-inference-webgpu)
  - May 2026 paper: "LlamaWeb" median decode throughput exceeds WebLLM by 54% and Transformers.js by 69% across four GPUs — [arXiv 2605.20706](https://arxiv.org/abs/2605.20706)
  - A personal benchmark: Llama 3.2 1B at 73–172 ms TTFT and 48–52 tok/s (weak source) — [jenishpatel.vercel.app](https://jenishpatel.vercel.app/projects/edge-ai-benchmark)
- **Other local runtimes:**
  - llama.cpp reached **v1.0.0 (2026-11-13)**, ~135k stars, MIT — [GitHub releases](https://github.com/ggml-org/llama.cpp/releases)
  - Its WASM port `@wllama/wllama` is **3.13.0 (2026-11-08)**, with a 10.24 MB wasm — [npm](https://www.npmjs.com/package/@wllama/wllama); [jsDelivr listing](https://data.jsdelivr.com/v1/packages/npm/@wllama/wllama@3.13.0)
  - Transformers.js is `@huggingface/transformers` 4.3.2 (2026-10-27) — [npm](https://www.npmjs.com/package/@huggingface/transformers)
- **Chrome built-in AI (Prompt API, Gemini Nano):**
  - Available to web pages from **Chrome 148 (desktop)**; Chrome Extensions got it earlier, in Chrome 138.
  - OS: Windows 10/11, macOS 13+, Linux, or ChromeOS on Chromebook Plus.
  - Storage: **≥22 GB free** on the profile volume; the model is removed if free space drops below 10 GB.
  - Hardware: GPU with **>4 GB VRAM**, or CPU with 16 GB RAM and 4+ cores.
  - Network: unmetered connection for the initial model download.
  - **Not supported** on Android, iOS or non-Plus ChromeOS.
  - Source: [Chrome Prompt API docs](https://developer.chrome.com/docs/ai/prompt-api)
- **Cloud list prices (USD per million input/output tokens, retrieved 2026-11-18):**
  - **Google** (free tier exists for Flash/Flash-Lite; output price includes "thinking" tokens) — [Gemini API pricing](https://aistudio.google.com/docs/pricing):
    - gemini-2.5-flash-lite $0.10/$0.40
    - gemini-3.1-flash-lite $0.25/$1.50
    - gemini-3.5-flash-lite $0.30/$2.50
    - gemini-3.8-flash $0.75/$3.75 through 31 Dec 2026, then $1.50/$7.50
    - gemini-3.1-pro-preview $2/$12 (≤200k)
  - **OpenAI:** gpt-5-nano $0.05/$0.40, gpt-5.4-nano $0.20/$1.25, gpt-5-mini $0.25/$2.00, gpt-5.4-mini $0.75/$4.50; flagship gpt-6.2-astra $8/$40 — [OpenAI API pricing](https://developers.openai.com/api/docs/pricing)

### Inferences

#### Cost per request (own arithmetic from the list prices above)

| Request type | Tokens (in / out) | Model | Cost per request |
|---|---|---|---|
| NL → reward function | ~3,000 / ~600 | Haiku 5.5 | ≈ $0.0006 |
| | | gpt-5-nano | ≈ $0.0004 |
| | | gemini-2.5-flash-lite | ≈ $0.0005 |
| | | gpt-5-mini | ≈ $0.002 |
| | | gemini-3.8-flash | ≈ $0.0045 |
| | | Sonnet 5.5 | ≈ $0.012 |
| Tutor turn | ~1,500 / ~400 | Haiku 5.5 | ≈ $0.00035 |
| | | Sonnet 5.5 | ≈ $0.007 |

The NL → reward input is the system prompt with the DSL grammar and sensor list plus the player's request. The tutor input is compressed training-curve statistics plus the agent config.

Scale example: 100k monthly players × 30 requests = 3M requests, or ≈ $1–2k/month on small models vs ≈ $20–40k/month on Sonnet-class. Reasoning ("thinking") tokens can multiply the output cost.

#### Local vs cloud
- Local 1–4B models need 0.9–3.7 GB of VRAM and a similar download. They compete with the training workload for the same GPU.
- The typical Steam machine (RTX 3060, 16 GB RAM) can run them, but laptops and iGPUs struggle.
- Small local models are adequate for the "explain my curve" tutor, especially with structured inputs. They are weaker at writing correct reward code, which was not benchmarked here.
- Gemini Nano via the Prompt API is free but desktop-Chrome-only, with heavy disk requirements.
- A good default: cloud small model through a server proxy (keys never in the client, rate limits, moderation), with optional local mode for offline or privacy use.

#### Safety and grounding
- LLM-generated reward code is **untrusted code**. Constrain the output to the DSL grammar (structured or JSON output), parse it into the IR, show it in the node/text editor for player approval, then compile it through the normal sandbox. Never `eval` raw LLM output.
- The tutor should receive computed statistics (reward trend, entropy, episode length, plateaus) rather than raw logs, which is cheaper and grounds its explanations.

### Gaps
- No measured end-to-end latency (TTFT and total) for the cloud APIs above was collected. Plan a quick benchmark from the target regions (e.g. Türkiye/EU).
- Code-generation quality of small local models (0.6–4B) for reward functions was not benchmarked.
- Gemini Nano's model size is only visible at `chrome://on-device-internals`. Its quality for code was not assessed.
- Model names and prices change quickly. Re-check before launch, e.g. the gemini-3.8-flash price doubles on 1 Jan 2027.

---

## 7. Synthesis: 2–3 candidate reference architectures (requested by the objective)

### Takeaway
Three viable shapes emerge:
- **(A) Web-native:** a TypeScript UI over a WASM simulation + training core, wrapped in Electron for Steam.
- **(B) Shared Rust core with two shells:** native Godot/Bevy for Steam plus a WASM web build, using one deterministic core for client and server.
- **(C) Engine + Python trainer sidecar:** in the style of ML-Agents, Godot RL Agents or Learning Agents.

Given 2026 facts, A or B (or A evolving into B) fits a shippable consumer game. C fits internal prototyping or an optional "pro mode". The deciding factor is where the virality and audience are:
- Browser links for "watch my car learn" sharing favour A.
- Steam-first, heavier simulations favour B.

### Cited Findings
Each architecture draws on the sourced facts in §1–§6:
- TF.js has had no release since 2024-10-21 — [npm](https://www.npmjs.com/package/@tensorflow/tfjs)
- ORT training is deprecated — [onnxruntime-web 1.20.0 notes](https://newreleases.io/project/npm/onnxruntime-web/release/1.20.0)
- WebGPU platform gaps — [gpuweb wiki](https://github.com/gpuweb/gpuweb/wiki/implementation-status)
- Burn 0.21/0.22 adds early RL plus WASM/WebGPU targets — [Tracel blog](https://tracel.ai/blog/release-0.21.0); [burn-wgpu README](https://docs.rs/crate/burn-wgpu/0.21.0/source/README.md)
- ML-Agents is pinned to Python 3.10 — [PyPI](https://pypi.org/project/mlagents/)
- UE training is not available at runtime in shipped games — [UE forum](https://forums.unrealengine.com/t/course-learning-agents-5-5/2123144)
- LibTorch sizes — [OpenNN](https://www.opennn.net/?p=882)
- Rapier/Box2D determinism — [Rapier](https://rapier.rs/docs/user_guides/javascript/determinism); [Box2D](https://box2d.org/posts/2024/08/determinism/)
- Editor library health — [npm @xyflow/react](https://www.npmjs.com/package/@xyflow/react); [npm blockly](https://www.npmjs.com/package/blockly)
- LLM prices — [Google](https://aistudio.google.com/docs/pricing); [OpenAI](https://developers.openai.com/api/docs/pricing)

### Inferences

#### Architecture A — "Web-native": TypeScript shell + WASM core; Steam via Electron
- **Client:**
  - TypeScript/React UI.
  - Canvas2D/WebGL rendering for 2D tracks, with optional WebGPU.
  - **Simulation** in Web Workers: N parallel cars per Worker using Box2D v3 WASM (~0.6 MB), Rapier-deterministic (~2.4 MB), or a custom deterministic car model with ray-cast sensors.
  - **Training** core: MLP + PPO/DQN/ES compiled from Rust (or C++/AssemblyScript) to WASM SIMD, multithreaded where COOP/COEP is available.
  - Optional **WGSL** batched path for big populations.
- **Player code:**
  - DSL/IR → JS codegen inside the simulation Worker, with SES lockdown, CSP and a watchdog.
  - Vectorized reward API.
  - Optional Pyodide "Python lab" with batched NumPy calls.
- **No-code:** React Flow node graph + sliders + text view over one IR (MakeCode-style round trip).
- **Sharing:**
  - `agent.json` + `weights.safetensors` (KBs) in object storage.
  - The server (Node) re-runs the *same* WASM for verification.
  - Ghost races are asynchronous: download the top-N agents' weights and simulate locally.
- **LLM:** server-proxied cloud small model; optional WebLLM opt-in.
- **Distribution:** web (own domain with COOP/COEP, itch.io with the SAB checkbox), PWA, and Steam via Electron (bundled Chromium, so the app controls flags).
- **Pros:**
  - Zero-install shareable links match the "AI learns to drive" viral loop.
  - Runs on Chromebooks, iPads and school PCs.
  - One codebase.
  - Bit-identical client and server verification.
  - Near-zero training cost to the operator.
- **Cons:**
  - Must own the ML code (TF.js dormant, ORT inference-only).
  - WebGPU unavailable or flag-gated on Linux (including Steam Deck AMD) and Firefox Android.
  - Thread support depends on hosting headers.
  - Browser memory limits and tab throttling.
  - Pyodide is heavy (~12 MB+ download).
  - Electron adds ~100+ MB to the Steam build (not sourced here).

#### Architecture B — "One Rust core, two shells": native Godot/Bevy + WASM web build
- **Core crate (Rust):**
  - Deterministic simulation: Rapier with `enhanced-determinism`, Box2D v3 via FFI, or a custom model.
  - NN/RL: Burn 0.22 (wgpu backend → Vulkan/Metal/DX12; CPU via burn-flex or ndarray), or a small hand-written trainer behind an internal trait to insulate against Burn API churn.
  - Deterministic CPU inference for scoring.
  - DSL compiler (IR → Rust closures/bytecode natively; IR → JS or WASM on the web).
- **Native shell:** Godot 4.x via GDExtension (or Bevy) for the Steam build (Win/Mac/Linux/Steam Deck native Vulkan).
- **Player code natively:** Luau via mlua (native codegen, interrupts) or Wasmtime plugins with fuel, if a general-purpose language is wanted beyond the DSL.
- **Web shell:** the same core compiled to WASM with a thin TS UI. This is a demo or lite mode that shares tracks and agents with Steam players.
- **Server:** the same core, native or under Wasmtime, verifies submissions.
- **LLM:** cloud proxy; optional llama.cpp (v1.0.0) embedded for local mode.
- **Pros:**
  - Native performance and full GPU access on all desktop OSes without Python or CUDA.
  - Small install (tens of MB).
  - Strongest determinism story (one core everywhere).
  - Burn already has an early RL loop and WebGPU/WASM targets.
  - The web build keeps the viral sharing channel.
- **Cons:**
  - Needs Rust expertise plus engine-binding work.
  - Burn is still 0.x with breaking changes.
  - Browser WebGPU *training* with Burn is not demonstrated officially.
  - Two front-ends to maintain.
  - Luau's sandbox is "not formally proven".

#### Architecture C — Engine + Python trainer sidecar (ML-Agents / Godot RL Agents / UE Learning Agents / Schola)
- **Setup:**
  - Unity, Godot or Unreal game.
  - Bundled or embedded CPython + PyTorch (CPU) + SB3/CleanRL.
  - Transport: gRPC (ML-Agents), TCP (Godot RL Agents) or shared memory (UE).
  - Player code is real Python in the trainer process.
  - ONNX/Sentis/NNE for inference in the game.
- **Pros:**
  - Fastest route to a working prototype with mature algorithms (SB3 2.9.2, Gymnasium 1.4.0).
  - "Real Python and real PyTorch" has educational appeal.
  - Easy ONNX export.
- **Cons:**
  - Install size: CPU LibTorch ~0.44 GB; with CUDA, GBs.
  - Python and CUDA version pinning and breakage (ML-Agents Python 3.10.x; UE's PyTorch-CUDA tech notes; RTX 50 issues).
  - UE says runtime training in shipped games is "not really" supported.
  - No sandbox for player Python, so sharing other players' code is a malware vector.
  - No browser version.
  - ML-Agents' strategic status is murky.
- **Best used** for internal prototyping (designing tracks, sensors and reward presets) or as an opt-in "Pro/Python mode" for local power users.

#### Suggested path (opinion)
1. Prototype quickly, either with C or with a minimal TS + WASM version of A.
2. Build the production **deterministic simulation + NN + DSL core as a Rust crate from day one**. It can ship as WASM in A first (viral web release, Steam via Electron) and later power a native shell (B) if performance or Steam Deck needs demand it.
3. Keep scored inference on the CPU and deterministic.
4. Keep player code in a DSL/IR with node, text and LLM front-ends.
5. Keep "real Python" optional.

### Gaps
- No public postmortem was found of a shipped consumer game that lets players train RL agents client-side at scale, so the architectures above are synthesized rather than copied from a precedent. Market and competitor research may cover this elsewhere.
- Electron/Tauri bundle-size and Steam Deck WebGPU behavior were not measured.
- Burn's browser-training path and Pyodide/QuickJS per-call overheads should be validated with spikes before committing.
