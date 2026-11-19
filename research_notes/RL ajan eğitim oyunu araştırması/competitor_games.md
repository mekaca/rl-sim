# Competitor games: games where the player programs, trains, teaches or evolves AI agents (snapshot as of 2026-11-18)

Labels used in every section: **[V]** = verified, first-party or primary source (Steam store page or Steam API fetched 2026-11-18, developer paper, official site, encyclopedia entry). **[E]** = third-party ESTIMATE, not a sales fact (Raijin.gg figures "as of November 18, 2026"; SteamSpy owner ranges fetched 2026-11-18). **[S]** = taken from a search-engine summary of a page I could not open myself, so lower confidence. Steam review counts differ by source: the score Steam shows counts Steam-purchase reviews (sometimes only English-language ones), while Raijin counts all purchase types.

## 1. Which games exist?

### Takeaway
The space has three tiers. (a) Games where real learning actually runs and is the core loop are few: Creatures (1996), Black & White (2001), NERO (2005, research), Evolution by Keiwan (2017+), Gene Pool, Gridworld, The Bibites (Steam EA 2025), Little Learning Machines (2023/24), AI Arena (web3, 2024–26, now defunct), AI Learns To Drive (EA 2025, 1.0 Aug 2026), Substrate: Emergence (EA Sep 2026) and some itch.io jam games. (b) Games with an ML theme where the learning is abstracted or peripheral: while True: learn() and Learning Factory. (c) A much larger and commercially stronger group of programming games where players write agent behavior by hand: Screeps, Gladiabots, Bitburner, The Farmer Was Replaced, Turing Complete, Zachtronics, Tomorrow Corporation, Colobot, Robocode and Autonauts. The most important recent and upcoming titles are AI Learns To Drive, which is almost exactly the seed concept, and Hidden Layer (Q1 2027), where players write the Python that trains each ML model.

### Cited Findings

#### A. Real learning runs in-game and is the core mechanic
- **NERO (NeuroEvolving Robotic Operatives).** UT Austin's Digital Media Collaboratory started the project in October 2003 from Kenneth O. Stanley's proposal. The first playable version was ready in May 2004. The player trains a team of robots with rtNEAT, a real-time neuroevolution method, then fights other players' teams. It ran on the Torque Engine, was built by a mostly volunteer team, and was funded by DMC/IC2, the NSF and a Texas higher-education grant. [V] — [Stanley, Bryant & Miikkulainen 2005, IEEE TEC](https://www.cse.unr.edu/~bdbryant/papers/stanley-2005-tec.pdf)
- NERO was released free in June 2005 and had been downloaded more than 50,000 times by the time of the AIIDE demo paper. It was also featured on Slashdot and won several honors. [S] — [AIIDE paper "The NERO Video Game" (Stanley, Karpov, Miikkulainen, Gold)](https://ojs.aaai.org/index.php/AIIDE/article/view/18771)
- **OpenNERO** is an open-source research and education platform based on NERO. It supports search, planning, reinforcement learning (including Q-learning), neuroevolution and multi-agent work, and was used for exercises accompanying Russell & Norvig's *AIMA* (maze, vacuum and robotic battle). The repo had 207 stars and 50 forks and was not archived on 2026-11-18. [V] — [GitHub nnrg/opennero](https://github.com/nnrg/opennero)
- **Creatures (1996).** Released on Windows/Mac in November 1996 (Europe) and July 1997 (North America). Players hatch and raise Norns, either teaching them or letting them learn alone, and the learning is driven by neural networks. Wikipedia calls it the first popular use of machine learning in an interactive simulation. [V] — [Wikipedia: Creatures (1996)](https://en.wikipedia.org/wiki/Creatures_(1996_video_game))
- Creatures is back on Steam: *Creatures Docking Station* has been free since Dec 7, 2021, with *Creatures 3* as a $5.99 DLC, and *Creatures Village* has sold for $5.99 since Dec 20, 2021. Both are Windows-only and published by Gameware Europe / Critter Consortium. The store text says the Norns' neural-network brains let them be taught right from wrong, but their personalities mean they may still disobey. [V] — [Steam: Creatures Docking Station](https://store.steampowered.com/app/1659050/), [Steam: Creatures Village](https://store.steampowered.com/app/1823900/)
- **Black & White (Lionhead/EA).** Released on Windows on Mar 27, 2001 (North America) and on Mac in Jan 2002. Players slap the creature to discourage an action and stroke it to approve, and use three leashes: one for learning by demonstration, one for benevolent behavior and one for malevolent behavior. The creature's mind uses Bratman's belief–desire–intention model with decision trees and simplified perceptrons, built by Richard Evans. [V] — [Wikipedia: Black & White](https://en.wikipedia.org/wiki/Black_%26_White_(video_game))
- In a 25th-anniversary retrospective (Eurogamer, Apr 12, 2026, Lewis Gordon), Black & White's creature is described as designed to learn immediately from a single piece of player feedback, unlike standard RL, which needs thousands of examples. On the learning leash it watched the player, tried to infer the intention behind an action and generalized from it. [V] — [Eurogamer retrospective](https://www.eurogamer.net/black-and-white-lionhead-peter-moylneux-retrospective-google-deepmind-gemini-ai)
- Lionhead's Black & White is not sold digitally. Wikipedia describes it as abandonware. The only "Black & White" on Steam (app 1998450, 2023) is an unrelated Chinese visual novel. [V] — [Wikipedia](https://en.wikipedia.org/wiki/Black_%26_White_(video_game)), [Steam app 1998450](https://store.steampowered.com/app/1998450/)
- **Gene Pool (Jeffrey Ventrella, 1997).** Hundreds of physics-based "swimbots" evolve swimming skill through natural selection, and the player can adjust mate-preference settings. A web version went up in 2020, with code under MIT plus the Commons Clause. It is not on Steam (no Steam store-search result, 2026-11-18). [S] — [swimbots.com/About](https://swimbots.com/About.html), [Wikipedia: Gene Pool](https://www.wikipedia.org/wiki/Genepool_swimbots)
- **Evolution (Keiwan Donyagard; "Evolution – Learning Creatures" on iOS).** Players build creatures from joints, bones and muscles, and a neural network plus a genetic algorithm learns running, jumping, climbing and flying. The developer calls it a sandbox simulator for basic ML rather than a game, with no objectives or rewards. [V] — [itch.io](https://keiwan.itch.io/evolution), [App Store](https://apps.apple.com/us/app/id1227314223)
- Evolution prices and platforms: $2 minimum on itch.io (Windows, macOS, web), $1.99 on iOS, also on Android, not on Steam. The iOS version history starts at v1.0 on Apr 18, 2017; v4.0 came on Aug 7, 2025 (itch) and v4.0.5 on Oct 6, 2025 (iOS). [V] — [itch.io](https://keiwan.itch.io/evolution), [App Store](https://apps.apple.com/us/app/id1227314223)
- The Evolution source code is on GitHub, but the author says it is not technically open source (all rights reserved). [S] — [GitHub keiwando/evolution](https://www.github.com/keiwando/evolution)
- **The Bibites.** Steam lists the developer as Omnia Studios; the itch.io author is "The Bibites", and leocaussan.itch.io redirects there. It is an artificial-life simulation in which each bibite starts with an empty brain and evolves a neural-network brain and genes. Players get a creature editor, custom worlds and a Challenge Mode. [V] — [Steam](https://store.steampowered.com/app/2736860/), [itch.io](https://thebibites.itch.io/the-bibites)
- The Bibites business model: Steam Early Access since Mar 4, 2025 at $9.99, and still in EA. The same build is name-your-price on itch.io, minus Steam features such as Workshop, achievements and leaderboards. Patreon funds development and gives patrons alpha access. The latest itch version is 0.6.3.1 (Mar 17, 2026). [V] — [Steam](https://store.steampowered.com/app/2736860/), [itch.io](https://thebibites.itch.io/the-bibites)
- **Gridworld (DopplerFrog, Dec 2015, $1.99).** A 2D grid ecosystem in which each creature has a neural-network brain encoded in DNA and evolves by natural selection. It offers premade scenarios for players who don't want to wait for evolution. [V] — [Steam](https://store.steampowered.com/app/396890/)
- **Species: Artificial Life, Real Evolution (Quasar; Steam Sep 28, 2018; $19.99; still Early Access).** An evolution simulator in which players can tinker in a "nursery" gene-pool area, use rovers to decide which creatures eat, or trigger catastrophes. [V] — [Steam](https://store.steampowered.com/app/774541/)
- **Substrate: Emergence (Petri Dish Games LLC; Early Access Sep 24, 2026; $12.99).** Every cell has its own genome and runs a small neural network shaped by evolution. The player guides mutations and competes with rival labs for territory. It is a solo project. [V] — [Steam](https://store.steampowered.com/app/4248790/)
- **Little Learning Machines (Transitional Forms, Toronto).** Players train robots called "Animo" with real-time deep RL (PPO) inside the game. Early Access began Oct 5, 2023 and 1.0 shipped Mar 6, 2024, at $14.99 on Windows and Mac. [V] — [AIIDE 2023 workshop paper](https://ceur-ws.org/Vol-3626/paper11.pdf), [Steam](https://store.steampowered.com/app/1993710/)
- Little Learning Machines won GDC 2024 "Best In Play" and was nominated for Best Video Game at the 12th Canadian Screen Awards (press release, Mar 14, 2024). [V] — [Game Developer press release](https://gamedeveloper.com/press-release/independent-games-studio-transitional-forms-wins-gdc-best-in-play-nominated-for-best-video-game-at-the-canadian-screen-awards)
- **AI Arena (ArenaX Labs).** A browser-based platform fighter that its CEO compares to Super Smash Bros. Fighters are NFTs, each with an embedded neural network, and players train them by imitation learning from their own recorded play, then enter ranked battles. Rewards used the NRN token. [V] — [AI Gamechangers interview with Brandon Da Silva, Jan 6, 2025](https://aigamechangers.substack.com/p/people-will-use-machine-learning)
- **AI Learns To Drive (ActivationFunction).** A sandbox in which players design and train a feed-forward neural network to drive a racing car, using evolutionary algorithms. Early Access began Jan 26, 2025 and 1.0 shipped Aug 20, 2026. Windows only, with Steam Workshop and leaderboards. [V] — [Steam](https://store.steampowered.com/app/3312030/)
- **itch.io jam games built on the "AI learns to drive" idea:**
  - *Driven to Evolve* (necrashter, Mini Jam 186: Evolution; Godot + NumDot; free): cars are neural networks trained by a genetic algorithm, and each crash earns money for upgrades such as bigger populations and higher mutation rates. [V] — [itch.io](https://necrashter.itch.io/driven-to-evolve)
  - *Loop Machines* (merkier, GMTK Game Jam 2025; browser prototype; free): the player coaches a swarm of neural-network cars, picks the winners each generation, and races a champion against other players' AIs on a leaderboard. [V] — [itch.io](https://merkier.itch.io/loopmachines)
- **AI Battle Royale Generator (Kilz Knight, Jul 16, 2021, $3.99).** Generates battle-royale simulations filled with AIs that the store says are trained with machine learning. Twitch viewers can create their own AI. [V] — [Steam](https://store.steampowered.com/app/1604450/)

#### B. ML-themed games where the learning is abstracted or peripheral
- **while True: learn() (Luden.io; Jan 17, 2019; $12.99).** Visual puzzles built from ML ideas, from expert systems and decision trees to perceptrons and neural networks. Players assemble flowcharts from ready-made blocks to build a cat-to-human translator; the store says no coding is required. [V] — [Steam](https://store.steampowered.com/app/619150/)
- **Learning Factory (Luden.io; Early Access Feb 18, 2021 → 1.0 Jan 27, 2025; $14.99).** A factory and automation game serving cat customers. The store says players can experiment with real machine-learning models that analyze store sales data, backed by an in-game wiki and educational videos. [V] — [Steam](https://store.steampowered.com/app/1150090/)

#### C. Hand-authored agent behavior with no learning (programming or visual logic)
- **Screeps: World (Screeps LLC; Nov 16, 2016; $19.99).** An open-source MMO strategy sandbox. The player's JavaScript AI runs the colony around the clock on the game's servers. Paid extras include a Lifetime CPU Unlock ($149.99), an Unlimited Access Keys pack ($49.99) and a Pixelization Deluxe Upgrade ($24.99). [V] — [Steam](https://store.steampowered.com/app/464350/)
- **Screeps: Arena (Early Access Apr 7, 2022 → 1.0 Nov 1, 2025; $19.99).** Asynchronous 1v1 PvP. JavaScript is native, and community packages add TypeScript, Python, Rust, C# and Kotlin. Players are matched by rating against saved scripts at any hour, with new arenas each season. [V] — [Steam](https://store.steampowered.com/app/1137320/)
- **Gladiabots (GFX47; 1.0 May 22, 2019; $14.99 list).** Players build their robot squad's AI with a no-code programming system, play hundreds of solo missions, and fight asynchronous ranked, unranked and private matches. A sandbox lets them control both teams. [V] — [Steam](https://store.steampowered.com/app/871930/)
- **Bitburner (free on Steam since Dec 10, 2021).** A programming-based incremental game in which players write JavaScript. Developers are listed as Fulcrum Games, Hydroflame and more than 250 GitHub contributors. [V] — [Steam](https://store.steampowered.com/app/1812820/)
- **The Farmer Was Replaced (Timon Herzog / Metaroot; Early Access Feb 10, 2023 → 1.0 Oct 10, 2025; $9.99; Windows and Mac).** Players program a drone in a Python-like language. Progression is continuous with tech unlocks rather than split into levels, and code lives in .py files that can be edited in VS Code. [V] — [Steam](https://store.steampowered.com/app/2060160/)
- **Turing Complete (LevelHead; Early Access since Oct 2, 2021, still EA; $19.99).** Players build from NAND gates up to a CPU and an assembly language. [V] — [Steam](https://store.steampowered.com/app/1444480/)
- **Zachtronics:** TIS-100 (Jul 20, 2015, $6.99), SHENZHEN I/O (Nov 17, 2016, $14.99), EXAPUNKS (Oct 22, 2018, $19.99), Opus Magnum (Dec 7, 2017), SpaceChem (Mar 2, 2011) and Last Call BBS (Aug 3, 2022), the studio's final game. [V] — Steam pages for [TIS-100](https://store.steampowered.com/app/370360/), [SHENZHEN I/O](https://store.steampowered.com/app/504210/), [EXAPUNKS](https://store.steampowered.com/app/716490/), [Last Call BBS](https://store.steampowered.com/app/1511780/)
- **Tomorrow Corporation:** Human Resource Machine (Oct 15, 2015, $14.99), in which players program office workers to solve puzzles, and 7 Billion Humans (Aug 23, 2018, $14.99), which automates swarms of workers that together act like a parallel computer. [V] — [Steam HRM](https://store.steampowered.com/app/375820/), [Steam 7BH](https://store.steampowered.com/app/792100/)
- **Colobot (Epsitec SA, 2001).** Players program robots in CBOT, which is syntactically similar to C++ and Java. The source was released under GPL in March 2012, and TerranovaTeam maintains *Colobot: Gold Edition*. Poland's Ministry of National Education recommended it as a teaching aid. It is not on Steam. [V] — [Wikipedia: Colobot](https://en.wikipedia.org/wiki/Colobot)
- **Robocode.** Players code a bot tank and battle it. Classic Robocode (Java) reached v1.12.0 on Nov 6, 2026. Tank Royale offers Python, Java, .NET and TypeScript/JavaScript APIs, and LiteRumble keeps the RoboRumble rankings going. [V] — [robocode.sourceforge.io](https://robocode.sourceforge.io/)
- **Autonauts (Denki; Oct 17, 2019; $19.99).** Players teach bots with Scratch-style programming. Sequel: Autonauts vs Piratebots (Jul 28, 2022). [V] — [Steam](https://store.steampowered.com/app/979120/)
- **Evolve Lab (SiRen Games; Early Access Aug 29, 2025).** A roguelike auto-battler in which players edit each creature's state machine after every battle. Every enemy is another player's creature. [V] — [Steam](https://store.steampowered.com/app/1569240/)
- **2026 "real Python" programming games:** *Kingdom.py* (Nov 5, 2026), a town builder in Python, and *FORK BOMB* (Early Access Oct 2, 2026, $9.99), where players program self-replicating machines. [V] — [Steam Kingdom.py](https://store.steampowered.com/app/5430920/), [Steam FORK BOMB](https://store.steampowered.com/app/5189090/)

#### D. Announced or upcoming as of 2026-11-18
- **Hidden Layer (Zachary Horwitz; Q1 2027).** Players write the Python trainer (plain Python, no libraries) for a fictional lab's "learning machine". The arc runs from the perceptron through backprop, a lander that learns from a score alone (RL), memory and deep nets, to 2017-era attention. Each solution retrains from scratch on unseen examples, and players can step through training one example at a time. [V] — [Steam](https://store.steampowered.com/app/5577420/)
- **Botlands (AIA; release date Nov 27, 2026).** Players build a bot "brain" as a node graph. Weight class depends on node count, matches use Elo, and the minigames include racing, soccer, tennis and demolition derby. [V] — [Steam](https://store.steampowered.com/app/4025850/)
- **Artificial Intelligence Simulator (OA Game Studio; date TBA).** Marketing copy about coding an AI that learns and evolves, with no technical detail. [V] — [Steam](https://store.steampowered.com/app/4187340/)
- **Supreme AI: Arena (coming soon).** The player fights pre-trained AI agents and does not train them. [V] — [Steam](https://store.steampowered.com/app/1259910/)
- **Titles that use ML words but are not training games:** NEURAL NETWORK (strategy about managing an AI; coming soon), Neural Drift (2026 deckbuilder), Robodies: Machine IS NOT Learning (VR, May 14, 2026, where players discipline misbehaving AI robots for comedy) and Machine Learning: Episode I (2016 VR puzzle). [V] — [Steam 4047650](https://store.steampowered.com/app/4047650/), [Steam 3189480](https://store.steampowered.com/app/3189480/), [Steam 524030](https://store.steampowered.com/app/524030/)

#### E. Adjacent mainstream precedent
- **Forza Drivatar.** Microsoft Research Cambridge built neural-network racers that learn from player driving. Early titles used a Bayesian neural network; from Forza Motorsport 5, cloud-based Drivatars use an RL approach trained on connected players' data, with a developer control layer to prevent unexpected behavior. [V] — [Wikipedia: Drivatar](https://en.wikipedia.org/wiki/Drivatar)

### Inferences
- The "AI learns to drive" premise has already shipped commercially as AI Learns To Drive, with Workshop, leaderboards and a campaign. It is the closest direct competitor to the seed concept, but its commercial footprint is small (see section 3).
- Almost all shipped "real learning" titles use neuroevolution or genetic algorithms (NERO, Evolution, The Bibites, Gridworld, AI Learns To Drive, the itch jams). Gradient-based deep RL has shipped in one commercial game (Little Learning Machines, PPO) and imitation learning in one (AI Arena, now defunct).
- The programming-game neighbors (Screeps, TFWR, Turing Complete, Zachtronics) are the commercially proven audience that a code-your-reward-function mode would compete for. Hidden Layer is the first announced title aiming squarely at writing ML training code as a puzzle game.

### Gaps
- My web-search budget ran out partway through the sweep, so these leads were not checked: Carnage Heart (PS1, 1995), MindRover (2000), ChipWits remaster, Bot Land, Smash Bros. amiibo learning, Killer Instinct "Shadows", Tekken ghost AI, and Creatures Exodus on Steam. The amiibo Wikipedia article I opened did not describe AI learning.
- The 2023–2026 sweep used Steam "more like this" lists for AI Learns To Drive, Little Learning Machines, The Bibites and while True: learn(), plus a few Steam and itch searches. Mobile stores and web3 game directories were not swept, so smaller titles may be missing.
- Gene Pool's original commercial distribution (late 1990s/2000s) was not verified.
- Species ALRE's creature "brain" model (whether it uses neural networks) was not verified.

## 2. How each game lets players shape AI behavior

### Takeaway
Players specify behavior in one of five ways:
- **Reward/fitness weights through sliders or icons:** NERO, AI Learns To Drive, Little Learning Machines.
- **Shaping the environment or curriculum:** NERO, Little Learning Machines, The Bibites.
- **Demonstration or feedback:** Black & White (slap/stroke and a learning leash), Creatures, AI Arena (imitation learning).
- **Designing bodies, sensors and network shape, then letting evolution run:** Evolution, AI Learns To Drive.
- **Writing the behavior by hand in code or visual logic:** all the programming games.

Training-time strategies vary: rtNEAT's continuous replacement keeps evolution barely noticeable (NERO); a turn-based grid simulation keeps PPO near real-time (Little Learning Machines); generations have time limits and the game leans into idle play (AI Learns To Drive); the learner adapts after a single piece of feedback (Black & White); or the game offers premade creatures and editors to skip the wait (Gridworld, The Bibites).

### Cited Findings

| Game | How the player specifies behavior | Real ML? | Training time / waiting | Learning visualization | Source |
|---|---|---|---|---|---|
| NERO (2005) | Places turrets, rovers, flags and walls on the training field. Sliders reward or punish fitness components such as approaching the enemy, hitting a target, getting hit, following friends and dispersing. Then builds a 20-agent battle team from saved trained teams. | Yes: rtNEAT. 50 agents; the worst agent (by adjusted fitness) is replaced every n ticks. Fitness = sum of z-scored components × slider values. | Real time. Starting from random networks, 90% of agents learned to approach an enemy in 99.7 s on average (10 runs). | The team's behavior on the field; agents respawn from a "factory" so evaluations are fair. | [TEC 2005](https://www.cse.unr.edu/~bdbryant/papers/stanley-2005-tec.pdf) |
| Black & White (2001) | Slap or stroke; 3 leashes (learning, benevolent, malevolent); creature fights. | Yes: BDI with decision trees and perceptrons. | Designed to learn immediately from one feedback event. | The creature's behavior. | [Wikipedia](https://en.wikipedia.org/wiki/Black_%26_White_(video_game)), [Eurogamer 2026](https://www.eurogamer.net/black-and-white-lionhead-peter-moylneux-retrospective-google-deepmind-gemini-ai) |
| Creatures (1996–2001) | Teaches Norns, or lets them learn on their own. | Yes: neural networks (plus genetics, per the series description). | Real-time raising. | Behavior. | [Wikipedia](https://en.wikipedia.org/wiki/Creatures_(1996_video_game)), [Steam](https://store.steampowered.com/app/1659050/) |
| Evolution (Keiwan) | Builds a body from joints, bones and muscles and picks a task. Settings include network size; selection, recombination and mutation algorithms; population size; time per generation; and a fitness penalty for certain joints touching the ground. | Yes: neural network plus genetic algorithm. | Fixed time per generation. | Watch creatures; fitness %. Reaching 100% gives no prize. | [App Store](https://apps.apple.com/us/app/id1227314223), [itch.io](https://keiwan.itch.io/evolution) |
| The Bibites | Sets the physical and biological parameters of a world, engineers bibites (genes and brains) in an editor, interacts directly (feed, kill, throw), plays challenges. | Yes: open-ended neuroevolution with no explicit reward. | Real-time evolution; the store pitches the editor for when natural selection is too slow. | Inspect neural-network brains and genes; family trees, lineage views, population analytics. | [Steam](https://store.steampowered.com/app/2736860/), [itch.io](https://thebibites.itch.io/the-bibites) |
| Gridworld | World editing and scenarios. | Yes: neural networks encoded in DNA. | Starts from a primordial soup; premade scenarios for impatient players. | Each creature tile shows neurons as small subcells. | [Steam](https://store.steampowered.com/app/396890/) |
| Substrate: Emergence | Picks promising cells, guides mutations, uses chemistry, can directly control a single cell. | Yes: each cell has a small evolved neural network. | n/a | Strain catalogue and family trees. | [Steam](https://store.steampowered.com/app/4248790/) |
| Little Learning Machines | No-code reward rules built from an amount, a source (action type), an interaction and a target. Positive rewards are called "Love" and negative ones "Fear". Players build training scenes in "the Cloud", then deploy the robots to "Islands". Perception is pluggable (vector/compass, convolutional grid and attention sensors). | Yes: PPO (SAC also supported) on a stripped-down Unity ML-Agents with an embedded Python/PyTorch trainer, running locally (it worked even on a Surface Pro 3). | The devs say deep RL training may take hours and is un-engaging, so they built a turn-based grid simulation for near-real-time learning. Players can stop and resume training at any time. | Behavior improves on screen as the network updates; exported training statistics are shown in-game. | [paper](https://ceur-ws.org/Vol-3626/paper11.pdf), [GameLuster](https://gameluster.com/little-learning-machines-early-access-review-ai-is-cuter-when-its-working-for-you/) |
| AI Arena | "Data collection" (recording one's own play), then choosing how the agent learns from that data. Test against bots in simulation mode, then enter ranked battles. | Yes: imitation learning into an NFT-embedded neural network. | Not documented. | An "AI inspector" shows the agent's action probability distribution for each situation. | [Da Silva interview, Jan 2025](https://aigamechangers.substack.com/p/people-will-use-machine-learning) |
| AI Learns To Drive | Sets layers and neurons; picks inputs (vision rays, speed, acceleration, wheel angle and more) and outputs (steering, throttle, brakes, battery boost); tunes time limit, learning rate and agent count; mixes reward functions (fast racer, cautious driver, drift car); builds tracks on asphalt, ice and dirt. Campaign stars and coins unlock new inputs and outputs. | Yes: feed-forward neural network trained by an evolutionary algorithm (the best agents become parents). | Generations are cut off by a time limit; players ask for lap-based cutoffs and describe a set-and-watch style of play. A reviewer says Godot uses one CPU core by default, which limits speed. | Graphs (a reviewer asked for a best-distance graph); direct weight editing added later (per a reviewer); world-record leaderboards. | [Steam](https://store.steampowered.com/app/3312030/), [Steam reviews](https://steamcommunity.com/app/3312030/reviews/?browsefilter=toprated&filterLanguage=english) |
| Driven to Evolve (itch) | Spends crash money on upgrades such as population size and mutation chance. | GA plus neural network. | A generation ends when all cars crash, or on demand. | Toggleable display of the cars' sensor ray casts. | [itch.io](https://necrashter.itch.io/driven-to-evolve) |
| Loop Machines (itch) | Tweaks training settings and picks winners each generation; optional traffic. | Neural-network evolution. | n/a | n/a | [itch.io](https://merkier.itch.io/loopmachines) |
| while True: learn() | Flowcharts of ready-made ML blocks. | Abstracted: a puzzle simulation of ML ideas. | Test runs; a reviewer says unsolvable runs do not always terminate. | Data flowing through nodes. | [Steam](https://store.steampowered.com/app/619150/), [Steam neg. reviews](https://steamcommunity.com/app/619150/negativereviews/?browsefilter=toprated&filterLanguage=english) |
| Learning Factory | Uses real ML models on in-game sales data (reviewers mention ML-driven pricing). | Real but peripheral to the factory loop. | Research is time-locked (per reviewers). | n/a | [Steam](https://store.steampowered.com/app/1150090/), [Steam reviews](https://steamcommunity.com/app/1150090/reviews/?browsefilter=toprated&filterLanguage=english) |
| Hidden Layer (2027) | Writes Python trainers. | Yes: player-written training code; models retrain from scratch on unseen data. | Step-by-step training. | Shows which "dials" (weights) turn on each example. | [Steam](https://store.steampowered.com/app/5577420/) |

- **Programming games (no learning):**
  - Screeps: JavaScript; the World runs 24/7 even while the player is offline. [Steam](https://store.steampowered.com/app/464350/)
  - Gladiabots: no-code AI system that the store says allows millions of combinations. [Steam](https://store.steampowered.com/app/871930/)
  - The Farmer Was Replaced: Python-like code with a continuous unlock tree; the store frames the goal as becoming the world's most efficient farmer. [Steam](https://store.steampowered.com/app/2060160/)
  - Bitburner: JavaScript incremental. [Steam](https://store.steampowered.com/app/1812820/)
  - Turing Complete: logic gates up to assembly. [Steam](https://store.steampowered.com/app/1444480/)
  - Colobot: CBOT. [Wikipedia](https://en.wikipedia.org/wiki/Colobot)
  - Robocode: Java and multi-language APIs. [robocode](https://robocode.sourceforge.io/)
  - Autonauts: Scratch-style. [Steam](https://store.steampowered.com/app/979120/)
  - Evolve Lab: state machine. [Steam](https://store.steampowered.com/app/1569240/)
  - Botlands: node graph. [Steam](https://store.steampowered.com/app/4025850/)
- The NERO authors set out design requirements for games where agents learn: agents should behave consistently rather than make random exploratory moves (noted as a problem with standard RL), learning must be fast, and, in their words, "players do not want to wait hours for agents to adapt". rtNEAT's one-at-a-time replacement was chosen so that players barely notice evolution happening. [V] — [TEC 2005](https://www.cse.unr.edu/~bdbryant/papers/stanley-2005-tec.pdf)
- Little Learning Machines' developers found reward control the hardest part. Their first version offered a menu of every interaction in the game, which quickly became overwhelming, so they switched to iconography that limits the options. They also found that giving agents more sensor information did not reliably help, because gains per training step were offset by slower inference and updates. [V] — [paper](https://ceur-ws.org/Vol-3626/paper11.pdf)

### Inferences
- The dominant no-code pattern is a set of weighted reward terms: NERO's sliders, AI Learns To Drive's reward mixes, Little Learning Machines' Love/Fear rules. Players then ask for more freedom (custom reward sources, finer values), while designers report that full freedom overwhelms people. A layered system, with presets → sliders → icon rules → code, fits this evidence.
- Unlocking sensors and actions through progression (AI Learns To Drive's campaign, Little Learning Machines' gradual reveal) is the recurring way to teach the idea of an observation and action space without overwhelming players.
- Games built on real deep RL have to engineer around wall-clock time: Little Learning Machines turned to a turn-based grid; NERO to small populations with continuous replacement. Physics-heavy 3D environments with gradient-based RL inside a consumer game remain unproven commercially.

### Gaps
- No primary documentation was found for AI Arena's exact training controls (data filters, iterations), how long training took, or the reported self-play mode. docs.aiarena.io is offline (see section 5).
- Evolution's simulation-speed and batch-simulation options were not verified.
- No technical detail was found for Learning Factory's ML (model types, what the player configures).

## 3. Commercial performance and reception data

### Takeaway
Games built on real ML training are commercially small on Steam. By Raijin's estimates as of 2026-11-18, AI Learns To Drive has sold about 5.4K copies, The Bibites about 5.7K, Learning Factory about 8.9K and Little Learning Machines about 434. Programming and automation games built on hand-written agents are one to two orders of magnitude larger: The Farmer Was Replaced about 222.5K / $1.8M, while True: learn() about 168.8K / $1.3M, Opus Magnum about 115.8K and Turing Complete about 108.7K. Historically the biggest "teach a creature" successes were Black & White (more than 2 million copies) and Creatures (about 400K by Feb 1998); both framed learning as raising a pet or creature, not as doing ML.

### Cited Findings

Steam figures (Steam store/API) and Raijin estimates, all fetched 2026-11-18. Steam % = the score shown on the Steam store (English-only where noted "EN"); Raijin reviews include all purchase types; SteamSpy owner ranges are estimates and are sometimes stale. Sources per row: Steam page `store.steampowered.com/app/<id>`, Raijin page `raijin.gg/app/<id>`, SteamSpy API `steamspy.com/api.php?request=appdetails&appid=<id>`.

| Game (app id) | Release (EA → 1.0) | Price US [V] | Steam reviews [V] | Raijin reviews [E-source] | Est. units / gross [E Raijin] | SteamSpy owners [E] | Notes |
|---|---|---|---|---|---|---|---|
| [while True: learn()](https://store.steampowered.com/app/619150/) (619150) | 2019-01-17 | $12.99 | Very Positive; EN 88% of 3,205; 7,411 total | [91% of 8,274](https://raijin.gg/app/619150) | 168.8K / $1.3M | 500K–1M | Metacritic 73 [V]; ~150.6K wishlists [E] |
| [Learning Factory](https://store.steampowered.com/app/1150090/) (1150090) | 2021-02-18 → 2025-01-27 | $14.99 | Very Positive 84% of 394 | [86% of 526](https://raijin.gg/app/1150090) | 8.9K / $80.5K | 20K–50K | ~35.5K wishlists [E] |
| [The Bibites](https://store.steampowered.com/app/2736860/) (2736860) | EA 2025-03-04 (still EA) | $9.99 | Very Positive 96% of 229 | [96% of 252](https://raijin.gg/app/2736860) | 5.7K / $45.8K | 20K–50K | Also free on itch (4.6/5 from 220 ratings) [V] |
| [Little Learning Machines](https://store.steampowered.com/app/1993710/) (1993710) | 2023-10-05 → 2024-03-06 | $14.99 | Mostly Positive 73% of 19 | [77% of 22](https://raijin.gg/app/1993710) | ~434 units | 0–20K | GDC 2024 Best in Play; CSA nominee [V] |
| [AI Learns To Drive](https://store.steampowered.com/app/3312030/) (3312030) | 2025-01-26 → 2026-08-20 | $7.49* | Very Positive 93% of 225 | [95% of 227](https://raijin.gg/app/3312030) | 5.4K / $32.1K | 0–20K | Windows only; ~9.5K wishlists [E] |
| [Gladiabots](https://store.steampowered.com/app/871930/) (871930) | 1.0 2019-05-22 | $14.99 list ($3.74 on sale) | Very Positive 86% of 853 | [88% of 919](https://raijin.gg/app/871930) | 20.7K / $185.9K | 200K–500K | |
| [Screeps: World](https://store.steampowered.com/app/464350/) (464350) | 2016-11-16 | $19.99 + CPU DLC | Very Positive 86% of 1,950 | [86% of 2,104](https://raijin.gg/app/464350) | 47.2K / $566.3K | 200K–500K | Raijin gross probably excludes CPU/Pixel purchases (inference) |
| [Screeps: Arena](https://store.steampowered.com/app/1137320/) (1137320) | 2022-04-07 → 2025-11-01 | $19.99 | 81% of 108 | [83% of 129](https://raijin.gg/app/1137320) | 2.9K / $34.7K | 50K–100K | |
| [The Farmer Was Replaced](https://store.steampowered.com/app/2060160/) (2060160) | 2023-02-10 → 2025-10-10 | $9.99 | Overwhelmingly Positive; EN 95% of 4,615; 9,938 total | [96% of 9,841](https://raijin.gg/app/2060160) | 222.5K / $1.8M | 200K–500K (stale) | Raijin all-time peak 7,388; ~406K wishlists [E] |
| [Bitburner](https://store.steampowered.com/app/1812820/) (1812820) | 2021-12-10 | Free | Very Positive; EN 94% of 6,064 | [95% of 7,447](https://raijin.gg/app/1812820) | n/a (free) | (stale) | Raijin peak 922 |
| [Turing Complete](https://store.steampowered.com/app/1444480/) (1444480) | EA 2021-10-02 (still EA) | $19.99 | Very Positive; EN 94% of 3,116; 5,792 total | [96% of 5,932](https://raijin.gg/app/1444480) | 108.7K / $1.3M | 200K–500K | ~210K wishlists [E] |
| [TIS-100](https://store.steampowered.com/app/370360/) | 2015-07-20 | $6.99 | Overwhelmingly Positive; EN 97% of 2,588 | [97% of 4,123](https://raijin.gg/app/370360) | 64.6K / $361.5K | 500K–1M | |
| [SHENZHEN I/O](https://store.steampowered.com/app/504210/) | 2016-11-17 | $14.99 | EN 95% of 2,263 | [95% of 4,543](https://raijin.gg/app/504210) | 71.5K / $643.5K | 200K–500K | |
| [EXAPUNKS](https://store.steampowered.com/app/716490/) | 2018-10-22 | $19.99 | Overwhelmingly Positive 96% of 1,383 | [95% of 1,900](https://raijin.gg/app/716490) | 26.4K / $316.5K | 200K–500K | |
| [Opus Magnum](https://store.steampowered.com/app/558990/) | 2017-12-07 | $19.99 | EN 97% of 3,726 | [97% of 7,354](https://raijin.gg/app/558990) | 115.8K / $1.4M | 200K–500K | |
| [Human Resource Machine](https://store.steampowered.com/app/375820/) | 2015-10-15 | $14.99 | EN 93% of 1,475 | [94% of 4,712](https://raijin.gg/app/375820) | 62.6K / $562.9K | 500K–1M | Metacritic 78 [V] |
| [7 Billion Humans](https://store.steampowered.com/app/792100/) | 2018-08-23 | $14.99 | 93% of 1,879 | [93% of 2,150](https://raijin.gg/app/792100) | 35.5K / $319.4K | 200K–500K | |
| [Autonauts](https://store.steampowered.com/app/979120/) | 2019-10-17 | $19.99 | EN 90% of 2,037 | [89% of 4,975](https://raijin.gg/app/979120) | 82.2K / $986K | 200K–500K | |
| [Species: ALRE](https://store.steampowered.com/app/774541/) | Steam 2018-09-28 (still EA) | $19.99 | Mostly Positive 73% of 976 | [74% of 1,004](https://raijin.gg/app/774541) | 22.1K / $265.3K | 100K–200K | |
| [Gridworld](https://store.steampowered.com/app/396890/) | 2015-12 | $1.99 | 85% of 239 | [86% of 243](https://raijin.gg/app/396890) | 5.4K / $8.6K | — | |
| [Substrate: Emergence](https://store.steampowered.com/app/4248790/) | EA 2026-09-24 | $12.99 | 86% of 36 | [93% of 41](https://raijin.gg/app/4248790) | n/a | — | |
| [Evolve Lab](https://store.steampowered.com/app/1569240/) | EA 2025-08-29 | $11.24 at fetch | 94% of 69 | [95% of 75](https://raijin.gg/app/1569240) | ~1.69K units | 0–20K | |
| [Creatures Docking Station](https://store.steampowered.com/app/1659050/) | Steam 2021-12-07 | Free (C3 DLC $5.99) | Very Positive 94% of 219 | [95% of 216](https://raijin.gg/app/1659050) | n/a (free) | 20K–50K | |
| [Creatures Village](https://store.steampowered.com/app/1823900/) | Steam 2021-12-20 | $5.99 | 81% of 16 | [84% of 19](https://raijin.gg/app/1823900) | ~365 units | 20K–50K | |
| [AI Battle Royale Generator](https://store.steampowered.com/app/1604450/) | 2021-07-16 | $3.99 | 100% of 11 | [100% of 13](https://raijin.gg/app/1604450) | ~251 units | 0–20K | |
| [Last Call BBS](https://store.steampowered.com/app/1511780/) | 2022-08-03 | $19.99 | 94% of 1,227 | [92% of 1,602](https://raijin.gg/app/1511780) | 23.3K / $279.1K | 50K–100K | Zachtronics' final game |

\*AI Learns To Drive: $7.49 from the Steam API (US) on 2026-11-18. A WebFetch of the store page the same day showed $4.69, possibly a regional or sale price.

- **Black & White (2001)** [V] — [Wikipedia](https://en.wikipedia.org/wiki/Black_%26_White_(video_game))
  - Sales: more than 2 million copies, with 2.5 million on PC by 2006 (old figures). In the US it sold 464,325 units and $19.3M in 2001 (NPD), and it earned ELSPA Platinum in the UK (≥300K).
  - Reviews: Metacritic 90 (IGN 9.7, GameSpot 9.3, PC Gamer US 94%).
  - Awards: 2001 BAFTAs (Interactivity; Moving Images); 2002 AIAS Computer Game of the Year and Computer Innovation; 2002 GDCA Excellence in Programming (Richard Evans) and Game Innovation; PC Gamer Best AI; 2003 Guinness record for the "most intelligent being in a game".
- **Creatures (1996)** [V] — [Wikipedia](https://en.wikipedia.org/wiki/Creatures_(1996_video_game))
  - Sales: 100,000 PC units by November 1997; nearly 400,000 worldwide by February 1998 (both outdated). [S] Another estimate puts it at about 500,000 from 1996 through Q2 1998. — [Wikipedia series page](https://en.wikipedia.org/wiki/Creatures_(video_game_series))
  - Reviews: Next Generation 5/5, Computer Gaming World 4/5, Game Informer 8.25/10. The PlayStation port scored 43 on Metacritic (IGN 2.6/10).
- **NERO:** free, with more than 50,000 downloads as of the mid-2000s AIIDE demo paper (outdated). [S] — [AIIDE](https://ojs.aaai.org/index.php/AIIDE/article/view/18771)
- **Evolution (Keiwan):** no sales figures are public. Ratings were 4.5/5 from 1,348 on itch.io and 4.4/5 from 551 on the US App Store (2026-11-18). [V] — [itch.io](https://keiwan.itch.io/evolution), [App Store](https://apps.apple.com/us/app/id1227314223)
- **AI Arena / ArenaX Labs**
  - ArenaX raised $6M in a round led by Framework Ventures (January 2024). [S] — [The AI Insider, 2024-01-10](https://theaiinsider.tech/2024/01/10/arenax-labs-raises-6m-to-fund-ai-powered-games-in-round-led-by-framework-ventures/)
  - The CEO said the company had raised $11M across two rounds and that the web3 tier had about 400 NFT "slots". [V] — [interview, Jan 6, 2025](https://aigamechangers.substack.com/p/people-will-use-machine-learning)
  - The NRN token launched in June 2024 with a maximum supply of 1B; Framework Ventures put in $6M and Paradigm was a backer. [V] — [Crypto Briefing, Jul 2, 2026](https://cryptobriefing.com/cortx-foundation-nrn-token-dissolution/)
  - Coincodex shows NRN down about 90% over 2025. [S] — [Coincodex](https://coincodex.com/crypto/neuron/)
- **The Farmer Was Replaced** reached a Raijin-recorded peak of 7,388 concurrent players around its 1.0 launch and has about 406K wishlists. It is the commercial standout of the programming-agent genre in 2025–26. [E] — [Raijin](https://raijin.gg/app/2060160)

### Inferences
- Raijin's unit estimates come to about 16–24 sales per Steam review (my own calculation, e.g., 168.8K / 8,274 ≈ 20). That is a conservative ratio, so other estimators (Gamalytic, VG Insights) could plausibly show figures 1.5–3× higher. Treat every unit number as an order-of-magnitude estimate.
- SteamSpy owner ranges are often far above Raijin (e.g., while True: learn() at 500K–1M owners vs about 169K units). The difference may reflect free giveaways, bundles or keys, but I found no source confirming giveaway history. Some SteamSpy review counts are clearly stale (TFWR shows 1,543 vs about 9.9K on Steam).
- On Steam, real-ML training games so far reach "Very Positive" scores (90%+) from very small audiences (hundreds of reviews). Strong word of mouth from a niche has not converted into scale.
- The 2019 ML-themed game while True: learn() outsold every real-ML training game by more than 10×. Its cat theme, puzzle structure and no-coding-needed pitch may have mattered more commercially than ML realism.

### Gaps
- Gamalytic estimates were blocked (HTTP 403/429) and VG Insights now redirects to a Sensor Tower page that requires login, so neither appears here. SteamDB was not used.
- No official sales disclosures were found for Luden.io, Zachtronics, Tomorrow Corporation, GFX47, Screeps, ActivationFunction or Transitional Forms.
- No console or mobile sales data were found for while True: learn(), Human Resource Machine, 7 Billion Humans or Gladiabots, and their non-Steam platforms were not verified in this session.
- Raijin's "all-time peak" for older games probably covers only Raijin's tracking period. For example, it shows a peak of 2 for Little Learning Machines and 53 for TIS-100, which likely understate launch peaks.
- AI Arena's player counts and retention were never found. A search summary mentioned about 1,600 players and 40,000+ crowd-training matches (Feb 2025), but I could not verify the source.

## 4. What players and critics praised and complained about

### Takeaway
The praise is consistent: watching agents visibly improve is intrinsically fun and educational. People cheered at NERO tournaments, AI Learns To Drive has players chasing world records, and Little Learning Machines players describe the satisfaction of a successful training run. The recurring complaints:
- Opaque failure: players don't know why an agent misbehaves.
- Reward control that is too narrow (sliders that snap, fixed reward magnitudes, few reward slots) or, at the other extreme, overwhelming.
- Weak tutorials and steep difficulty jumps.
- Waiting and time-locks.
- Claims that the ML is not real, or is peripheral (while True: learn(), Learning Factory).
- No goals, in pure sandboxes.
- Monetization friction: Screeps CPU fees, Gladiabots account and store prompts.

### Cited Findings

#### Praise
- **NERO:** participants in the first tournament found it engrossing; battles drew clapping and cheering, and players spent many hours refining behaviors and team composition. [V] — [TEC 2005](https://www.cse.unr.edu/~bdbryant/papers/stanley-2005-tec.pdf)
- **AI Learns To Drive** (Steam reviews, top-rated EN, read 2026-11-18): players call it a good learning tool, say they had a great time, report beating top world rankings with new brains, and spending hours perfecting setups. Some reviews show extreme playtimes (1,342 h and 6,517 h). The developer later added direct weight editing, which reviewers praised. [V] — [Steam reviews](https://steamcommunity.com/app/3312030/reviews/?browsefilter=toprated&filterLanguage=english)
- **Little Learning Machines:** players call it a great introduction to neural networks, a fun way to see deep learning in action, and very satisfying when training works. They also praise the cozy art. [V] — [Steam reviews](https://steamcommunity.com/app/1993710/reviews/?browsefilter=toprated&filterLanguage=english)
- GameLuster's Early Access review (Oct 6, 2023) praised the art, music and cute robots and called the concept unique, but recommended the game only with reservations. [V] — [GameLuster](https://gameluster.com/little-learning-machines-early-access-review-ai-is-cuter-when-its-working-for-you/)
- **Black & White:** reviewers praised the AI's uniqueness and depth, and it won awards for both AI and innovation. Eurogamer recounts how the creature's unpredictability produced comic moments players loved. [V] — [Wikipedia](https://en.wikipedia.org/wiki/Black_%26_White_(video_game)), [Eurogamer](https://www.eurogamer.net/black-and-white-lionhead-peter-moylneux-retrospective-google-deepmind-gemini-ai)
- **Creatures:** Next Generation (5/5) called it one of the most obsessive and entertaining computer experiences. [V] — [Wikipedia](https://en.wikipedia.org/wiki/Creatures_(1996_video_game))
- **Learning Factory:** positive reviewers liked the combination of learning and gaming, the factory loop, the cats and the story. [V] — [Steam reviews](https://steamcommunity.com/app/1150090/reviews/?browsefilter=toprated&filterLanguage=english)

#### Complaints
- **Opaque failures and debugging**
  - Little Learning Machines: reviewers say they often don't know what they are doing, and that a bot stayed stuck whatever they tried. GameLuster got stuck on levels without understanding why the robots ignored her intent. [V] — [Steam reviews](https://steamcommunity.com/app/1993710/reviews/?browsefilter=toprated&filterLanguage=english), [GameLuster](https://gameluster.com/little-learning-machines-early-access-review-ai-is-cuter-when-its-working-for-you/)
  - Gladiabots: a 22.8 h reviewer found debugging monotonous and very slow. [V] — [Steam negative reviews](https://steamcommunity.com/app/871930/negativereviews/?browsefilter=toprated&filterLanguage=english)
  - while True: learn(): test runs sometimes don't stop when a puzzle is unsolvable. [V] — [Steam negative reviews](https://steamcommunity.com/app/619150/negativereviews/?browsefilter=toprated&filterLanguage=english)
- **Robots that train well but fail in the real level (sim-to-real gap):** in Little Learning Machines, robots that do well in "the Cloud" spin in circles or walk into trees on the islands. [V] — [GameLuster](https://gameluster.com/little-learning-machines-early-access-review-ai-is-cuter-when-its-working-for-you/)
- **Reward control too narrow**
  - AI Learns To Drive: reviewers want to change *what* the network is rewarded for; reward sliders snap to steps; networks are capped at 8 layers (including input and output); generations end on a timer rather than on laps; and the track editor is small and restrictive. [V] — [Steam reviews](https://steamcommunity.com/app/3312030/reviews/?browsefilter=toprated&filterLanguage=english)
  - Little Learning Machines: a reviewer counts only 5 reinforcement slots with fixed reward steps of 1, 10 and 100, and calls the ML a very hands-off version. Others note missing reward types (e.g., for standing on empty ground) and trouble training several robots at once. [V] — [Steam reviews](https://steamcommunity.com/app/1993710/reviews/?browsefilter=toprated&filterLanguage=english)
- **Overwhelm and weak onboarding**
  - Little Learning Machines: commands get complicated too quickly; the tutorial is too limited for beginners; the info panel is either too brief or too wordy. [V] — [GameLuster](https://gameluster.com/little-learning-machines-early-access-review-ai-is-cuter-when-its-working-for-you/)
  - AI Learns To Drive: no explanation of how the input, hidden and output layers work; the game is short. [V] — [Steam reviews](https://steamcommunity.com/app/3312030/reviews/?browsefilter=toprated&filterLanguage=english)
  - Learning Factory: little informational feedback or tutorial; complex from the start. [V] — [Steam reviews](https://steamcommunity.com/app/1150090/reviews/?browsefilter=toprated&filterLanguage=english)
  - Screeps: a large difficulty jump after the tutorial. [V] — [Steam negative reviews](https://steamcommunity.com/app/464350/negativereviews/?browsefilter=toprated&filterLanguage=english)
- **Waiting and time-locks**
  - Learning Factory: research is essentially a time-lock. [V] — [Steam reviews](https://steamcommunity.com/app/1150090/reviews/?browsefilter=toprated&filterLanguage=english)
  - Screeps: grinding and waiting described as the main loop. [V] — [Steam negative reviews](https://steamcommunity.com/app/464350/negativereviews/?browsefilter=toprated&filterLanguage=english)
  - Little Learning Machines: training needs patience. [V] — [Steam reviews](https://steamcommunity.com/app/1993710/reviews/?browsefilter=toprated&filterLanguage=english)
  - AI Learns To Drive: a reviewer says it is not a good idler. [V] — [Steam reviews](https://steamcommunity.com/app/3312030/reviews/?browsefilter=toprated&filterLanguage=english)
- **ML not real, or too peripheral**
  - while True: learn(): a negative reviewer says you will not learn anything about ML, programming or algorithms. Others say the puzzles become uninteresting, difficulty is uneven, upgrades undermine creative solutions, and star grading is arbitrary. [V] — [Steam negative reviews](https://steamcommunity.com/app/619150/negativereviews/?browsefilter=toprated&filterLanguage=english)
  - Learning Factory: reviewers say the ML arrives too late for most players and is poorly explained, and that ML-driven pricing tends to set prices too high to sell. One reviewer objected to the theme, saying it glamorizes automated price-gouging. [V] — [Steam reviews](https://steamcommunity.com/app/1150090/reviews/?browsefilter=toprated&filterLanguage=english)
- **Lack of goals:** Evolution's own developer says it is more a simulation than a game, with no objectives. [V] — [App Store](https://apps.apple.com/us/app/id1227314223). Black & White drew criticism for micromanagement and ambiguous objectives (Playboy), and GameSpy (2003) called it the most overrated game of all time, citing poor use of the creatures. [V] — [Wikipedia](https://en.wikipedia.org/wiki/Black_%26_White_(video_game))
- **Unpredictable creatures:** in Black & White, even AI programmer Richard Evans could not predict the creature, which could defy the player at the most inconvenient moments. [V] — [Eurogamer](https://www.eurogamer.net/black-and-white-lionhead-peter-moylneux-retrospective-google-deepmind-gemini-ai). Creatures' own store text warns that Norns may not do what you want. [V] — [Steam](https://store.steampowered.com/app/1659050/)
- **Monetization and fairness**
  - Screeps: reviewers complain about monthly fees, a pay-to-win CPU advantage and veterans with far more spawning power. [V] — [Steam negative reviews](https://steamcommunity.com/app/464350/negativereviews/?browsefilter=toprated&filterLanguage=english)
  - Gladiabots: monetization felt too aggressive for a simple game, and players were pushed to create an account after every single-player mission. [V] — [Steam negative reviews](https://steamcommunity.com/app/871930/negativereviews/?browsefilter=toprated&filterLanguage=english)
- **Expressiveness and balance of authored AI (Gladiabots):** the buildable AIs are too limited to be interesting, fights play out the same way, and the units feel identical. [V] — [Steam negative reviews](https://steamcommunity.com/app/871930/negativereviews/?browsefilter=toprated&filterLanguage=english). AI Arena's CEO acknowledged ongoing balance issues. [V] — [interview](https://aigamechangers.substack.com/p/people-will-use-machine-learning)
- **Performance:** in AI Learns To Drive, Godot's default single-core use limits training throughput (reviewer). [V] — [Steam reviews](https://steamcommunity.com/app/3312030/reviews/?browsefilter=toprated&filterLanguage=english). In Screeps, every room switch brings a several-second client delay. [V] — [Steam negative reviews](https://steamcommunity.com/app/464350/negativereviews/?browsefilter=toprated&filterLanguage=english)

### Inferences
- The complaints come in pairs that pull against each other: requests for more reward control versus reports of overwhelm, and wanting idle play versus finding it a poor idler. That points to layered depth (presets → sliders → rules → code) and good diagnostics, not a single fixed interface.
- Watching an agent visibly improve over time is the one consistently delightful element. Diagnostics that explain *why* an agent fails appear only in rudimentary form (AI Arena's probability inspector, AI Learns To Drive's graphs and weight editing).
- The "sim-to-real" frustration in Little Learning Machines is also a genuine RL lesson (overfitting to the training environment). Telegraphed clearly, it could become a mechanic rather than a complaint.

### Gaps
- Critic reviews on Metacritic/OpenCritic were not collected for AI Learns To Drive, The Bibites or Learning Factory (none appear on Steam's Metacritic field).
- No developer postmortems were found for AI Learns To Drive, Gladiabots, Learning Factory or while True: learn(). Luden.io's newsletter exists, but I did not find a postmortem in it.
- Reddit threads were not reviewed because the search budget ran out.

## 5. Failures, pivots and shutdowns, and their causes

### Takeaway
- **AI Arena** is the clearest failure. A crypto-funded imitation-learning fighter (NFT fighters, NRN token) launched in 2024; its token foundation began dissolving on July 2, 2026, and on 2026-11-18 its site returns a 404 while ArenaX Labs now describes itself as "evaluation infrastructure for robotics & RL".
- **Little Learning Machines** shows that real deep RL plus awards does not guarantee sales (an estimated ~434 units on Steam).
- **Learning Factory** spent four years in Early Access and sold an estimated ~19× less than its predecessor.
- **NERO** remained an academic project and became OpenNERO, a research and teaching platform.
- **Creature Labs** ceased operations in 2003.
- **Screeps** abandoned subscriptions in 2020 for CPU tokens.
- **Zachtronics** closed in 2022 by choice, not for financial reasons.

### Cited Findings

#### AI Arena / ArenaX Labs timeline
- Jan 2024: ArenaX raised $6M (round led by Framework Ventures), with an Arbitrum mainnet beta planned for early 2024. [S] — [The AI Insider](https://theaiinsider.tech/2024/01/10/arenax-labs-raises-6m-to-fund-ai-powered-games-in-round-led-by-framework-ventures/)
- Jun 2024: the NRN token launched. [V] — [Crypto Briefing](https://cryptobriefing.com/cortx-foundation-nrn-token-dissolution/)
- Jan 6, 2025: the CEO described the competitive tier as a proof of concept for the tech and acknowledged balance issues. Competitive players were steered toward web3 with fiat rewards, while some web2 players only wanted skins. [V] — [interview](https://aigamechangers.substack.com/p/people-will-use-machine-learning)
- Jan 28, 2025: an article headline announced "ArenaX's NRN Agents Are Coming to Ronin", i.e., agents for other games. [S, headline only; fetch failed] — [EE Gaming](https://eegaming.org/latest-news/2025/01/28/122705/arenaxs-nrn-agents-are-coming-to-ronin-opening-its-gaming-universe-to-millions-of-ai-agents/)
- 2025: NRN fell about 90% over the year. [S] — [Coincodex](https://coincodex.com/crypto/neuron/)
- Jul 2, 2026: the CortX Foundation, created in January 2024 to oversee the token, announced it was shutting down operations and ending NRN support, saying none of the alternatives it reviewed were sustainable. Gate and KuCoin were expected to delist the token. [V] — [Crypto Briefing](https://cryptobriefing.com/cortx-foundation-nrn-token-dissolution/)
- Nov 18, 2026 (my own check): www.aiarena.io returned a "404 – Page Not Found" app page, docs.aiarena.io showed "This website is not available", and arenaxlabs.com is titled "ArenaX Labs — Evaluation infrastructure for robotics & RL". [V] — [aiarena.io](https://www.aiarena.io/), [docs.aiarena.io](https://docs.aiarena.io), [arenaxlabs.com](https://www.arenaxlabs.com/)

#### Little Learning Machines
- An estimated ~434 units and 22 reviews (77%) by 2026-11-18, despite GDC 2024 Best in Play and a Canadian Screen Awards nomination. [E] — [Raijin](https://raijin.gg/app/1993710), [press release](https://gamedeveloper.com/press-release/independent-games-studio-transitional-forms-wins-gdc-best-in-play-nominated-for-best-video-game-at-the-canadian-screen-awards)
- The game grew out of Transitional Forms' RL work on the film *Agence* (a National Film Board of Canada co-production). In their paper, the developers say deep RL training can take hours and is slow and un-engaging, and that giving players control over rewards was particularly difficult. [V] — [paper](https://ceur-ws.org/Vol-3626/paper11.pdf)

#### Learning Factory (Luden.io)
- Early Access lasted from Feb 18, 2021 to 1.0 on Jan 27, 2025. Estimates are ~8.9K units and $80.5K, against ~168.8K units and $1.3M for while True: learn(). Reviews describe the ML as late and peripheral, and research as time-gated. [V dates] [E sales] — [Steam](https://store.steampowered.com/app/1150090/), [Raijin LF](https://raijin.gg/app/1150090), [Raijin wTl](https://raijin.gg/app/619150), [Steam reviews](https://steamcommunity.com/app/1150090/reviews/?browsefilter=toprated&filterLanguage=english)

#### NERO (never commercial)
- NERO was a university project (DMC/IC2 at UT Austin) with grant funding and volunteer programmers and artists. The 2005 paper said the near-term goal was a fully network-playable version with an intuitive interface. The paper also positioned NERO as a research platform and suggested rtNEAT could be applied to commercial games, especially MMOs. [V] — [TEC 2005](https://www.cse.unr.edu/~bdbryant/papers/stanley-2005-tec.pdf)
- Its lasting form is OpenNERO, an open-source research and education platform. [V] — [GitHub](https://github.com/nnrg/opennero)

#### Creatures / Creature Labs
- Steve Grand created the series at Millennium Interactive. After he left, the remaining team operated as Creature Labs, released Creatures 2, Creatures 3 and Docking Station (2001), and stopped development on Mar 20, 2003. Sources disagree on the date (March vs April 2003 liquidation). The IP passed to Gameware Development. [S] — [Wikipedia series](https://en.wikipedia.org/wiki/Creatures_(video_game_series))
- The PlayStation port scored 43 on Metacritic. The 2021 Steam re-releases are small: Creatures Village has 16 reviews. [V] — [Wikipedia](https://en.wikipedia.org/wiki/Creatures_(1996_video_game)), [Steam](https://store.steampowered.com/app/1823900/)

#### Screeps business model
- In the Mar 8, 2020 dev update, recurring subscriptions were discontinued. 60-day tokens were replaced by 24-hour CPU unlock tokens, and Pixels (cosmetics) and Access Keys (seasons and events) were added. The stated rationale: the CPU system pays for real server CPU time, and recurring subscriptions had proven a poor way to cover those server costs. Negative reviews still complain about fees and pay-to-win. [V] — [Screeps forum](https://screeps.com/forum/post/14810), [Steam negative reviews](https://steamcommunity.com/app/464350/negativereviews/?browsefilter=toprated&filterLanguage=english)

#### Zachtronics
- The studio closed in 2022 after Last Call BBS by collective decision. Reports say finances were fine, and Barth said the team had become very good at games in the studio's own style but found it hard to make anything else. [S] — [80.lv](https://80.lv/articles/puzzle-studio-zachtronics-announces-its-closure/), [Gamepressure](https://www.gamepressure.com/newsroom/zachtronics-abandons-gamedev-after-20-years-of-success/z74649), [Kotaku](https://kotaku.com/zachtronics-farewell-goodbye-closing-eliza-last-call-bb-1849096767)

#### Long Early Access
- Species: ALRE is still in Early Access eight years after its Sep 2018 Steam launch (Mostly Positive, 73%). Turing Complete is still in Early Access after five years but is commercially strong (~108.7K units, est.). [V status] [E sales] — [Steam Species](https://store.steampowered.com/app/774541/), [Steam TC](https://store.steampowered.com/app/1444480/), [Raijin TC](https://raijin.gg/app/1444480)

### Inferences
- AI Arena's collapse looks driven by crypto economics (token value, foundation sustainability) rather than by the core loop of demonstrating, training and fighting, which the CEO said players liked. Imitation learning for fighters has not been tested as a premium non-crypto product.
- Little Learning Machines' weak sales despite real PPO and awards suggest that the game's accessibility problems weighed more than its technical realism: steep learning curve, limited reward expressivity, cloud-vs-island failures and a cozy positioning that may have attracted players who didn't want to debug.
- Luden.io's drop from while True: learn() to Learning Factory suggests the audience valued the clear ML-puzzle identity. Folding ML into a factory game as a late, optional system diluted that identity.
- Steam's commercial winners in this neighborhood (TFWR, Turing Complete, Zachtronics) share three traits: a premium one-time price ($7–20), a clear progression and optimization goal, and no pay-for-compute model.

### Gaps
- No source explains why NERO was never commercialized (no publisher talks or licensing attempts were found), and nerogame.org was not reachable through my tools.
- AI Arena's monthly active players, retention and the exact game sunset date are unknown; only the token foundation's dissolution (Jul 2, 2026) and the site's 404 (Nov 18, 2026) are documented here.
- Lionhead's later history (Black & White 2, studio closure) and why Black & White is not sold digitally were not researched.
- Developer statements on Species: ALRE's prolonged Early Access were not found.

## 6. White space: what nobody has shipped yet

### Takeaway
Nobody has shipped a polished commercial game that combines all of the following:
- gradient-based RL (e.g., PPO) on physics agents such as cars, walkers or fighters;
- player-authored reward functions in **code**, alongside a no-code layer of sliders, nodes or rule icons;
- player choice of observations, network architecture and hyperparameters;
- fast enough training with good failure diagnostics;
- goals and a competitive or social layer (leaderboards, asynchronous ladders of learned agents).

The nearest neighbors each cover only part:
- **AI Learns To Drive:** neuroevolution, sliders only, reward sources fixed.
- **Little Learning Machines:** PPO, but a grid world with icon rewards in 5 slots.
- **NERO:** rtNEAT sliders, a research project from 2005.
- **AI Arena:** imitation learning, crypto-bound, defunct.
- **Hidden Layer:** code-written trainers, but a puzzle-history game, due Q1 2027.

### Cited Findings
- AI Learns To Drive offers reward-function *mixing* and network design, but reviewers report they cannot change what generates reward, that reward sliders snap, and that layers are capped at 8. Its algorithm is evolutionary, not gradient RL. [V] — [Steam](https://store.steampowered.com/app/3312030/), [Steam reviews](https://steamcommunity.com/app/3312030/reviews/?browsefilter=toprated&filterLanguage=english)
- Little Learning Machines uses PPO in a deliberately turn-based grid world to keep training fast. Reward authoring is icon-based (amount, source, interaction, target), and reviewers report 5 reward slots with fixed magnitudes. [V] — [paper](https://ceur-ws.org/Vol-3626/paper11.pdf), [Steam reviews](https://steamcommunity.com/app/1993710/reviews/?browsefilter=toprated&filterLanguage=english)
- NERO's sliders map directly onto fitness-function coefficients (z-score normalized, positive or negative). The player acts as a curriculum designer, and trained teams battle other players' teams, but it was never sold. [V] — [TEC 2005](https://www.cse.unr.edu/~bdbryant/papers/stanley-2005-tec.pdf)
- Hidden Layer (Q1 2027) has players write Python training code, with no libraries, for models from the perceptron to attention, including an RL lander that learns from a score alone. It is structured as a historical puzzle campaign, not a sandbox of player-built environments. [V] — [Steam](https://store.steampowered.com/app/5577420/)
- Competitive asynchronous ladders exist only for *hand-authored* agents: Screeps: Arena runs 24/7 matches against saved code, Gladiabots has async ranked play, Botlands uses Elo with weight classes by node count, and Evolve Lab pits players against other players' creatures. AI Arena's ladder of *learned* agents was the exception, and it was tied to NFTs and tokens. [V] — [Steam Screeps: Arena](https://store.steampowered.com/app/1137320/), [Steam Gladiabots](https://store.steampowered.com/app/871930/), [Steam Botlands](https://store.steampowered.com/app/4025850/), [Steam Evolve Lab](https://store.steampowered.com/app/1569240/), [interview](https://aigamechangers.substack.com/p/people-will-use-machine-learning)
- Walking creatures with player-designed bodies exist only as neuroevolution sandboxes without objectives (Evolution by Keiwan, whose store page says it has no real objectives). [V] — [App Store](https://apps.apple.com/us/app/id1227314223)
- Sharing infrastructure for trained agents exists in AI Learns To Drive, which supports Steam Workshop uploads of tracks, *networks* and races, plus world records on campaign and Workshop tracks. [V] — [Steam](https://store.steampowered.com/app/3312030/)
- Black & White's design goal of learning from a single feedback event, versus RL's thousands of examples, shows how the field's sample-efficiency problem was dodged in a commercial hit rather than solved. [V] — [Eurogamer](https://www.eurogamer.net/black-and-white-lionhead-peter-moylneux-retrospective-google-deepmind-gemini-ai)

### Inferences
White-space opportunities, each inferred from the evidence above:
1. **A "reward function as gameplay" racer and creature trainer with three depth layers:** presets, then sliders or nodes, then a code editor (e.g., Python or Lua) that exposes the reward, observation and termination functions. Players visibly want this from AI Learns To Drive and Little Learning Machines, and no shipped game offers it.
2. **Real gradient RL on continuous physics** (cars, ragdoll walkers) with training kept short through massively parallel headless simulation. Little Learning Machines retreated to a grid world, and NERO and AI Learns To Drive used neuroevolution.
3. **Failure diagnostics as a designed mechanic:** reward curves, per-term reward breakdowns, "why did it crash" replays, and "reward hacking" moments framed as puzzles. Only rudimentary versions exist (AI Arena's inspector, AI Learns To Drive's graphs).
4. **A non-crypto competitive ladder of learned agents:** asynchronous racing or battles in the style of Screeps: Arena, Gladiabots or Botlands, with learned rather than scripted brains, possibly in weight classes by network size or training budget (Botlands already sets weight class by graph size).
5. **Optimization goals and leaderboards for training itself:** fastest lap, plus metrics such as fewest training steps or smallest network, echoing TFWR's most-efficient-farmer framing and AI Learns To Drive's world records.
6. **Multi-agent team training (a NERO-style modern remake)** and curriculum design as explicit progression. Nothing commercial since NERO does this.
7. **Positioning risk:** the strongest commercial comparables are programming games ($10–20, Overwhelmingly or Very Positive, 100K+ estimated units). The weakest are cozy no-code RL (Little Learning Machines) and ML bolted onto another genre (Learning Factory). Hidden Layer (Q1 2027) and any AI Learns To Drive updates are the titles to watch.

### Gaps
- Mobile app stores (iOS/Android) and console stores were not swept for 2023–2026 RL trainers, so a mobile title could occupy part of this space.
- Without web search I could not check whether any AAA or AA studio has announced a learned-agent trainer for 2027 (e.g., an ML-Agents-based commercial game).
- Hidden Layer's exact scope (sandbox vs fixed puzzles, whether its RL levels use physics) is known only from its Steam page.
