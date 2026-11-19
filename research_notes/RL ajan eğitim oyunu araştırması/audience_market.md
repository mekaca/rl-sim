# Audience & Market for a Game Where Players Design and Train Their Own RL / Neural-Network Agents

Research date: 2026-11-18 ("as of November 2026"). Every figure carries a date. Labels used below:
- **[OFFICIAL]**: published by the company, platform or government body itself, or read directly from the platform (YouTube channel page, Steam store or Steam review endpoint, GitHub API).
- **[3P-EST]**: a third-party tracker or estimator (Gamalytic, Raijin, VG Insights-type sites, SteamSpy, Social Blade/vidIQ, market-research firms). These often disagree with each other.
- **[MY CALC]**: my own arithmetic on cited data. These appear only in "Inferences".
- "Accessed 2026-11-18" means I pulled the number myself from the platform on that date. YouTube view counts are exact counts shown on YouTube that day. Upload years marked "~" are approximate, derived from YouTube's "N years ago" labels.

Method note: partway through this research, the shared web-search budget for the session ran out. The later items (Turkey details, education pricing, esports viewership) therefore rely on fetching specific known pages, which leaves some gaps. Those gaps are listed explicitly under each question.

---

## Q1. The "AI learns to X" content ecosystem: channels, reach, trend 2015–2026, short-form, and signs that viewers want to try it themselves

### Takeaway
"AI learns to X" is a durable, mass-reach YouTube format. I found at least 23 long-form videos above 6.5M views each, about 236M views in total. A new breakout creator has appeared roughly every 1–2 years: Code Bullet (2018–19), AI Warehouse (2022–25), Yosh (2023–26), Peter Whidden (2023). Shorts can push single clips past 10M views. Spectacle content outdraws tutorials by roughly an order of magnitude. Still, a measurable minority goes on to download the code: 7.9k GitHub stars on the Pokémon RL repo from one 10.2M-view video. That gap between watching and building is the opening a no-setup game could fill.

### Cited Findings

**Channel sizes (subscribers read from each YouTube channel header, accessed 2026-11-18) [OFFICIAL]**
- Code Bullet: 3.47M subscribers, 94 videos. [YouTube @CodeBullet](https://www.youtube.com/@CodeBullet). Third-party: 309.2M total views and +0.1% subscribers in the last 30 days. View growth is slowing: +0.5% in the latest 30 days vs +0.8% in the prior 30 (verified 2026-11-16) [3P-EST]. [DeveloperEducators](https://developereducators.com/channel/codebullet/). vidIQ showed 3.31M on 2025-07-19 [3P-EST]. [vidIQ](https://vidiq.com/youtube-stats/channel/UC0e3QhIYukixgh5VVpKHH9Q). Social Blade gives the channel creation date as 2017-11-21. [Social Blade](https://socialblade.com/youtube/handle/codebullet/achievements)
- SethBling: 1.97M subscribers. He made "MarI/O" in 2015 but is not an RL-focused channel. [YouTube @SethBling](https://www.youtube.com/@SethBling)
- Two Minute Papers: 1.84M subscribers, about 1.1K videos. It covers AI research, including RL demos. [YouTube @TwoMinutePapers](https://www.youtube.com/@TwoMinutePapers)
- sentdex: 1.44M subscribers, about 1.2K videos. [YouTube @sentdex](https://www.youtube.com/@sentdex). vidIQ (2026-11-08) shows 120.8M total views and zero net subscriber gain in 28 days [3P-EST]. [vidIQ](https://vidiq.com/youtube-stats/channel/@sentdex/). His recent uploads (Jul–Nov 2026) are about LLMs and robotics, not game-RL, and draw only about 20K–75K views each. [sentdex RSS feed](https://www.youtube.com/feeds/videos.xml?channel_id=UCfzlCWGWYyIQ0aLC5w48gBQ)
- AI Warehouse: 832K subscribers and only 21 videos. [YouTube @AIWarehouse](https://www.youtube.com/@AIWarehouse). Third-party: 101.1M total views, about 2.6M average views per video, +0.1% subscribers in 30 days, and labeled "inactive" (verified 2026-11-16) [3P-EST]. [DeveloperEducators](https://developereducators.com/channel/aiwarehouse/). vidIQ showed 689K in August 2025 [3P-EST]. [vidIQ](https://vidiq.com/youtube-stats/channel/UCMT1Aw4R4nf_sFNDeuJqc6w). The channel's own description says its content was "created specifically for this channel (using Unity)". [YouTube @AIWarehouse](https://www.youtube.com/@AIWarehouse) The last long-form upload was "AI Learns to Race Hurdles" on 2025-11-24, so nothing new in about 12 months. [AI Warehouse RSS feed](https://www.youtube.com/feeds/videos.xml?channel_id=UCMT1Aw4R4nf_sFNDeuJqc6w)
- carykh: 741K subscribers. Known for evolution and neural-network simulators. [YouTube @carykh](https://www.youtube.com/@carykh)
- Yosh (Trackmania AI): 427K subscribers, 26 videos. [YouTube @yoshtm](https://www.youtube.com/@yoshtm). An earlier PC Gamer article (date not captured in my notes) described him as "just under 100,000 subscribers" with 18M+ views, which implies very fast recent growth. [PC Gamer](https://www.pcgamer.com/one-mans-years-long-quest-to-train-an-unbeatable-trackmania-ai-may-have-finally-crossed-the-line)
- b2studios: 363K subscribers, 25 videos. [YouTube @b2stud](https://www.youtube.com/@b2stud)
- Pezzza's Work: 205K subscribers, 123 videos. [YouTube @PezzzasWork](https://www.youtube.com/@PezzzasWork)
- Peter Whidden: 72K subscribers. Essentially a one-hit channel: the Pokémon RL video. [YouTube @peterwhidden](https://www.youtube.com/@peterwhidden)

**Biggest "AI learns / AI trained to" videos (exact views on 2026-11-18, from a YouTube search sorted by view count and from the channel pages) [OFFICIAL]**

All rows come from [YouTube search "AI learns to", sorted by views](https://www.youtube.com/results?search_query=AI+learns+to&sp=CAMSAhAB) unless another link is given.

| Video | Channel | Views | Uploaded |
|---|---|---|---|
| [Training an unbeatable AI in Trackmania](https://www.youtube.com/watch?v=Dw3BZ6O_8LY) | Yosh | 17,723,037 | ~2023 |
| [A.I. Learns to play Flappy Bird](https://www.youtube.com/watch?v=WSW-5m8lRMs) | Code Bullet | 14,782,358 | ~2019 |
| [AI learns to play Google Chrome Dinosaur Game](https://www.youtube.com/watch?v=sB_IGstiWlc) | Code Bullet | 14,620,279 | ~2018 |
| [AI Learns to Walk (deep reinforcement learning)](https://www.youtube.com/watch?v=L_4BPjLBF4E) | AI Warehouse | 13,800,853 | ~2023 |
| [AI Learns Insane Monopoly Strategies](https://www.youtube.com/watch?v=dkvFcYBznPI) | b2studios | 12,126,641 | ~2022 |
| [Deep Learning Cars](https://www.youtube.com/watch?v=Aut32pR5PQA) (cars learn to drive a track; the closest match to the designer's seed example) | Samuel Arzt | 11,745,922 | ~2016 |
| [MarI/O – Machine Learning for Video Games](https://www.youtube.com/watch?v=qv6UVOQ0F44) | SethBling | 11,526,111 | ~2015 |
| [Multi-Agent Hide and Seek](https://www.youtube.com/watch?v=kopoLzvh5jY) | OpenAI | 11,307,108 | ~2019 |
| [OpenAI Plays Hide and Seek…and Breaks The Game!](https://www.youtube.com/watch?v=Lu56xVlZ40M) | Two Minute Papers | 11,010,110 | ~2019 |
| [A.I. Learns To Walk](https://www.youtube.com/watch?v=K-wIZuAA3EY) | Code Bullet | 10,373,767 | ~2019 |
| [Training AI to Play Pokemon with Reinforcement Learning](https://www.youtube.com/watch?v=DcYLT37ImBY) | Peter Whidden | 10,208,503 | Oct 2023 |
| AI learns to play 2048 | Code Bullet | 10,054,936 | ~2018 |
| [AI Learns to Play Tag (and breaks the game)](https://www.youtube.com/watch?v=hCmrMOzx5VA) | AI Warehouse | 9,753,725 | 2024-06-05 |
| AI Learns to play JUMP KING | Code Bullet | 9,071,231 | ~2022 |
| [AI Learns to Play Soccer (and breaks physics)](https://www.youtube.com/watch?v=ta99S6Fh53c) | AI Warehouse | 8,880,814 | 2025-05-31 |
| AI Agent Learns to Escape | AI Warehouse | 8,701,135 | ~2022 |
| A.I. LEARNS to Play Hill Climb Racing | Code Bullet | 7,923,720 | ~2018 |
| [AI just Broke Trackmania's Greatest World Record](https://www.youtube.com/watch?v=zFLQU70QstY) | Yosh | 7,810,113 | ~2025 |
| AI Learns To Swing Like Spiderman | b2studios | 7,517,358 | ~2023 |
| [AI Learns to Drive From Scratch in Trackmania](https://www.youtube.com/watch?v=SX08NT55YhA) | Yosh | 7,462,900 | ~2022 |
| [I Trained an AI to Beat This Absurd World Record](https://www.youtube.com/watch?v=1AGVABna3xQ) | Yosh | 6,873,073 | ~Mar 2026 |
| AI Learns to Exploit a Glitch in a Racing Game | Yosh | 6,658,216 | ~2025 |
| [A.I. Learns to DRIVE](https://www.youtube.com/watch?v=r428O_CMcpI) | Code Bullet | 6,585,557 | ~2019 |
| [AI Learns to Park – Deep Reinforcement Learning](https://www.youtube.com/watch?v=VMp6pq6_QjI) | Samuel Arzt | 3,111,122 | ~2019 |

Source for the AI Warehouse, Yosh and b2studios rows: [AI Warehouse videos](https://www.youtube.com/@AIWarehouse/videos), [Yosh videos](https://www.youtube.com/@yoshtm/videos), [b2studios videos](https://www.youtube.com/@b2stud/videos).

**Most recent uploads (2025–2026) show the format is still producing hits [OFFICIAL]**
- Code Bullet:
  - "A.I. Learns To Play HAPPY WHEELS" (2026-02-17): 3.93M views.
  - "AI Learns to Play Mario" (2026-08-21): 1.62M views.
  - "Using A.I. to DESTROY Minesweeper" (2025-05-23): 5.66M views.
  - Source: [Code Bullet RSS feed](https://www.youtube.com/feeds/videos.xml?channel_id=UC0e3QhIYukixgh5VVpKHH9Q)
- Yosh:
  - "2,351,672 Attempts to Beat One World Record" (about 3 weeks before 2026-11-18): 2.4M views.
  - "I Trained an AI to Beat This Absurd World Record" (about 8 months before): 6.8M views.
  - Source: [Yosh videos](https://www.youtube.com/@yoshtm/videos)
- AI Warehouse, 2025:
  - "Escape Extreme Maze" (2025-02-04): 4.58M views.
  - "Soccer" (2025-05-31): 8.88M views.
  - "Red Light Green Light" (2025-08-30): 4.55M views.
  - "Sumo" (2025-10-01): 1.00M views.
  - "Race Hurdles" (2025-11-24): 1.88M views.
  - Source: [AI Warehouse RSS feed](https://www.youtube.com/feeds/videos.xml?channel_id=UCMT1Aw4R4nf_sFNDeuJqc6w)
- b2studios:
  - "Can AI Run McDonalds?" (about 1 month before): 1.1M views.
  - "AI Plays Paintball" (about 4 weeks before): 492K views.
  - "I Forced AI To Learn 4D Movement" (about 1 year before): 1.8M views.
  - Source: [b2studios videos](https://www.youtube.com/@b2stud/videos)
- Pezzza's Work:
  - "Two AIs Learn to Collaborate to Fight Zombies" (about 3 weeks before): 655K views.
  - "AI Gladiator learns to fight Zombies" (about 3 months before): 496K views.
  - "AI Cat Learns to Run" (about 1 year before): 1.4M views.
  - "Much bigger simulation, AIs learn Phalanx" (about 4 years before): 2.9M views.
  - Source: [Pezzza's Work videos](https://www.youtube.com/@PezzzasWork/videos)

**Tutorial-style vs spectacle-style views on the same channel [OFFICIAL]**
- Pezzza's Work, tutorial-style videos:
  - "How to train simple AIs": 123K views.
  - "How to train simple AIs to balance a double pendulum": 329K views.
  - "Reinforcement Learning – My Algorithm vs State of the Art": 196K views.
- Pezzza's Work, spectacle-style videos: 0.5M–2.9M views each.
- Source: [Pezzza's Work videos](https://www.youtube.com/@PezzzasWork/videos)

**Short-form (YouTube Shorts) [OFFICIAL]**
- Yosh's 12-part "AI vs Trackmania" Shorts series, A01–A12:
  - A08: 16M views. A05: 13M. A03: 8.2M. A04 and A07: 5.1M each. A09: 2.3M. A11: 2M.
  - The other parts each have 155K–1.4M.
  - Source: [Yosh Shorts](https://www.youtube.com/@yoshtm/shorts)
- AI Warehouse Shorts:
  - "AI Learns to Dodge": 11M views.
  - "AI Learns Insane Way to Jump": 7.4M.
  - "AI vs Spinner": 2.9M.
  - "AI vs. AI Fight": 1.8M.
  - "AI learns to walk, in a weird way…": 1.5M.
  - Source: [AI Warehouse Shorts](https://www.youtube.com/@AIWarehouse/shorts)
- Pezzza's Work Shorts are small, at 5K–94K views each. [Pezzza's Work Shorts](https://www.youtube.com/@PezzzasWork/shorts)

**Mainstream adjacent interest [OFFICIAL view counts; interpret with care]**
- Google DeepMind's documentary "The Thinking Game" shows 442,966,754 views (uploaded about 11 months before). That figure very likely includes paid promotion. [YouTube search](https://www.youtube.com/results?search_query=reinforcement+learning+game+AI&sp=CAMSAhAB)
- "AlphaGo – The Movie" shows 38.6M views (about 6 years old). [YouTube search](https://www.youtube.com/results?search_query=neural+network+learns+to+play&sp=CAMSAhAB)

**Evidence that viewers want to build it themselves**

GitHub stars, read from the GitHub API on 2026-11-18 [OFFICIAL]:
- [PWhiddy/PokemonRedExperiments](https://github.com/PWhiddy/PokemonRedExperiments): 7,936 stars, 786 forks. This is the code released with the 10.2M-view Pokémon video.
- [Unity-Technologies/ml-agents](https://github.com/Unity-Technologies/ml-agents): 19,883 stars.
- [openai/gym](https://github.com/openai/gym): 37,237 stars.
- [Farama-Foundation/Gymnasium](https://github.com/Farama-Foundation/Gymnasium): 12,836 stars.
- [DLR-RM/stable-baselines3](https://github.com/DLR-RM/stable-baselines3): 14,026 stars.
- [google-deepmind/mujoco](https://github.com/google-deepmind/mujoco): 18,273 stars.
- [openai/spinningup](https://github.com/openai/spinningup): 12,046 stars.
- [huggingface/deep-rl-class](https://github.com/huggingface/deep-rl-class): 5,098 stars.
- [CodeReclaimers/neat-python](https://github.com/CodeReclaimers/neat-python): 1,585 stars.
- [Linesight-RL/linesight](https://github.com/Linesight-RL/linesight): 747 stars. This is the open-source Trackmania RL project.
- [keiwando/evolution](https://github.com/keiwando/evolution): 462 stars. A "design a creature and watch it learn to walk" app.
- [Code-Bullet/Jump-King](https://github.com/Code-Bullet/Jump-King): 333 stars.

Coverage of the Pokémon video:
- TechCrunch covered it in October 2023, framing it around reward design and reward hacking: the agent "admiring the scenery", and depositing Pokémon being penalized. The code and run instructions were shared on GitHub. [TechCrunch, 2023-10-18](https://techcrunch.com/2023/10/18/after-50000-hours-this-ai-can-play-pokemon-red)
- Whidden later co-authored a 2025 arXiv paper on deep RL for Pokémon Red. [arXiv 2502.19920](https://arxiv.org/pdf/2502.19920v1)

Hugging Face Deep RL Course:
- The first version (May–July 2022) had "more than 5,000 students", per an announcement repost [secondary]. [aitopics repost](https://aitopics.org/doc/news:29676A54)
- The course is now described as being in a "low-maintenance state". [Hugging Face course page](https://huggingface.co/learn/deep-rl-course/unit0/introduction)

Reddit, from third-party estimates that are undated or inconsistent [3P-EST]:
- r/MachineLearning: about 2.9M–3.1M members.
- r/learnmachinelearning: about 548K–690K members.
- Sources: [Hive Index r/MachineLearning](https://thehiveindex.com/communities/r-machine-learning/), [Hive Index r/learnmachinelearning](https://thehiveindex.com/communities/r-learnmachinelearning/), [usefulai](https://usefulai.com/subreddits).
- Reddit's own API refused automated requests, so I could not verify these.

### Inferences
- [MY CALC] Scale of the audience:
  - The 23 long-form videos in the table above that each passed 6.5M views add up to about 236M views.
  - Yosh's 12 Trackmania Shorts add about 55M more, and AI Warehouse's 7 Shorts about 26M.
  - Audiences overlap heavily, so these totals cannot be added up into unique viewers. But a library of 10M+ view hits that is updated every year points to a global pool of tens of millions of casual viewers interested in "watch a neural network learn".
- Trend 2015–2026:
  - Each "generation" produced several 10M+ hits: MarI/O and Deep Learning Cars (2015–16), Code Bullet and OpenAI hide-and-seek (2018–19), b2studios and AI Warehouse (2022–23), Yosh and Peter Whidden (2023).
  - In 2025–26 the format still produces 2–9M-view videos.
  - Per-video peaks are lower for the incumbents. AI Warehouse went from 13.8M to 1–2M in late 2025 and then stopped uploading. Code Bullet's 2026 AI videos are at 1.6–3.9M.
  - Yosh's channel, by contrast, appears to have grown roughly 4x since the undated PC Gamer snapshot (about 100K → 427K subscribers).
  - Reading: the format is mature, not dying. The bottleneck is creators who can produce new agents and environments, because each video takes months of custom engineering. A game that cuts that cost could become the "engine" behind the next wave.
- Watchers vs builders:
  - Tutorial videos from the same creators get roughly 5–25% of the views of spectacle videos (Pezzza's Work).
  - sentdex's "how-to" audience has largely moved to LLM topics.
  - [MY CALC] The 7.9K stars on a 10.2M-view video works out to about 0.08% of viewers starring the repo. Many more probably looked but did not get past setup (Python, emulators, GPUs).
  - All of this supports a two-tier product: a no-code "metric/slider" layer for the large casual audience, and a code layer for the smaller, highly engaged builder audience.
- Short-form is a primary discovery channel. Montages of "generation 1 → generation 1,000" fit the Shorts and TikTok format well (16M views on a single Trackmania short). In-game one-click export of training timelapses would directly tap this.
- The seed example (a car learning a track) matches the most proven sub-genre: Deep Learning Cars, Code Bullet's "A.I. Learns to DRIVE", "AI Learns to Park", and the whole Trackmania series. The motif is familiar to viewers, which should lower the cost of explaining the game in marketing.

### Gaps
- TikTok follower and view counts for AI Warehouse, Yosh and similar channels could not be retrieved; TikTok profile pages did not render for automated fetching. YouTube Shorts are used as the short-form proxy.
- No Google Trends series for "AI learns to" / "reinforcement learning" was retrieved, so the trend reading above is based on YouTube view counts by upload year only.
- r/reinforcementlearning member count was not found; Reddit blocked automated access and the aggregators did not list it. The r/MachineLearning and r/learnmachinelearning figures are unverified third-party numbers.
- YouTube comments (for example, "how can I make this myself?") were not systematically analysed, which would need API access. The "wants to try it" evidence above relies on GitHub stars and forks plus tutorial view counts.
- Exact upload dates for older videos are approximate.
- Samuel Arzt's subscriber count was not retrieved.

---

## Q2. Steam market for programming / automation / logic games: reviews, sales, prices, tag trends, wishlist conversion, and the role of creators

### Takeaway
Pure programming puzzle games are a reliable but small niche. Most land at roughly 50K–500K lifetime Steam units on 1K–8K reviews, priced $7–$20. Rare breakouts reach about 0.4–1M+ units: The Farmer Was Replaced (400K+), and Hacknet, shapez and Mindustry by review-count proxy. Factorio-class automation hits (3.5M+) are a different league. The number of games tagged Programming or Automation on Steam is exploding (Programming: 93 games dated 2025 → 189 dated 2026), while the number of genuine hits per year stays flat. Recent breakouts were driven by YouTubers, Shorts and Chinese social media, not the press.

### Cited Findings

**Per-title data**
- Reviews are all languages, from Steam's review-histogram endpoint, accessed 2026-11-18 [OFFICIAL].
- Prices are the US list price from the Steam store API on 2026-11-18 [OFFICIAL].
- Release date is Steam's current release date, which is the 1.0 date for games that left Early Access.

| Game (Steam link) | Steam release | US price | Reviews (% positive) | Reviews in last 12 months | Sales data (label) |
|---|---|---|---|---|---|
| [The Farmer Was Replaced](https://store.steampowered.com/app/2060160/) | EA Feb 2023; 1.0 2025-10-10 | $9.99 | 10,168 (95%) | 4,102 | 400K+ units (GameDiscoverCo, 2025-10-28) [OFFICIAL via GDCo] |
| [Turing Complete](https://store.steampowered.com/app/1444480/) | 2021-10-02 | $19.99 | 5,946 (95%) | 1,244 | Raijin about 101K units / $1.2M gross (2026-07-22) vs Vaporlens about 325K / $6.5M [3P-EST, conflicting] |
| [SHENZHEN I/O](https://store.steampowered.com/app/504210/) | 2016-11-17 | $14.99 | 3,907 (95%) | 189 | SteamSpy 200K–500K owners [3P-EST] |
| [EXAPUNKS](https://store.steampowered.com/app/716490/) | 2018-10-22 | $19.99 | 1,428 (96%) | 79 | GDCo lists it among titles with more than $1M gross Steam revenue (2025-10-28) [3P-EST] |
| [TIS-100](https://store.steampowered.com/app/370360/) | 2015-07-20 | $6.99 | 3,546 (97%) | 148 | none found |
| [Opus Magnum](https://store.steampowered.com/app/558990/) | 2017-12-07 | $19.99 | 6,276 (97%) | 1,067 | Datahumble about 238.6K units / $3.3M; another tracker about 290K / $3.62M [3P-EST] |
| [Human Resource Machine](https://store.steampowered.com/app/375820/) | 2015-10-15 | $14.99 | 3,448 (94%) | 177 | Developer said it was "on track to hit a million copies" across all platforms (interview date unclear) [OFFICIAL]; Raijin about 62.9K Steam units [3P-EST] |
| [7 Billion Humans](https://store.steampowered.com/app/792100/) | 2018-08-23 | $14.99 | 1,968 (93%) | 113 | none found |
| [Bitburner](https://store.steampowered.com/app/1812820/) | 2021-12-10 | Free | 8,185 (94%) | 714 | All-time peak 5,935 concurrent players on 2022-01-06 [3P] |
| [while True: learn()](https://store.steampowered.com/app/619150/) (ML-themed puzzle game) | 2019-01-17 | $12.99 | 7,710 (91%) | 440 | none found |
| [Screeps: World](https://store.steampowered.com/app/464350/) | 2016-11-16 | $19.99 | 2,052 (86%) | 94 | SteamSpy 200K–500K owners [3P-EST] |
| [Screeps: Arena](https://store.steampowered.com/app/1137320/) | 2025-11-01 | $19.99 | 109 (79%) | 15 | none found |
| [GLADIABOTS](https://store.steampowered.com/app/871930/) | 2019-05-22 | $14.99 | 890 (87%) | 39 | SteamSpy 200K–500K owners, which includes free and giveaway copies [3P-EST] |
| [Hacknet](https://store.steampowered.com/app/365450/) | 2015-08-12 | $9.99 | 18,243 (94%) | 740 | SteamSpy 2M–5M owners [3P-EST] |
| [The Bibites: Digital Life](https://store.steampowered.com/app/2736860/) (neural-network artificial-life sim) | 2025-03-04 | $9.99 | 228 (96%) | 89 | none found |
| [Factorio](https://store.steampowered.com/app/427520/) | 2020-08-14 (1.0) | $35.00 | 206,179 (97%) | 15,344 | 3.5M copies plus about 500K per year (Wube year-end update, c. 2022–23) [OFFICIAL] |
| [shapez](https://store.steampowered.com/app/1318690/) | 2020-06-07 | $9.99 | 15,115 (96%) | 1,434 | none found |
| [shapez 2](https://store.steampowered.com/app/2162800/) | EA Aug 2024; 1.0 2026-04-23 | $29.99 | 14,437 (97%) | 2,872 | 700K+ Steam sales at 1.0 [OFFICIAL] |
| [Mindustry](https://store.steampowered.com/app/1127400/) | 2019-09-26 | $9.99 | 26,678 (95%) | 4,649 | free on other platforms; none found |

Sources for the table:
- Review counts: Steam's review-histogram endpoint, for example [The Farmer Was Replaced histogram](https://store.steampowered.com/appreviewhistogram/2060160?l=english&review_score_preference=0); the same endpoint was used for every appid listed.
- The Farmer Was Replaced sales: [GameDiscoverCo, 2025-10-28](https://newsletter.gamediscover.co/p/how-the-farmer-was-replaced-hit-39000)
- Turing Complete: [Raijin](https://raijin.gg/app/1444480/Turing_Complete), [Vaporlens](https://vaporlens.app/app/1444480/turing_complete/stats/details)
- SHENZHEN I/O, Screeps, Hacknet: [SteamSpy Programming tag](https://steamspy.com/tag/Programming). SteamSpy itself warns that its estimates from June 2025 onward may repeat stale values.
- EXAPUNKS: [GameDiscoverCo, 2025-10-28](https://newsletter.gamediscover.co/p/how-the-farmer-was-replaced-hit-39000)
- Opus Magnum: [Datahumble](https://datahumble.com/opus-magnum-558990), [GameRevenueData](https://gamerevenuedata.pages.dev/games/opus-magnum)
- Human Resource Machine: [GoNintendo / GamesIndustry interview](https://gonintendo.com/stories/318440-tomorrow-corp-discusses-total-sales-for-little-inferno-and-human), [Raijin](https://raijin.gg/app/375820/Human_Resource_Machine)
- Bitburner: [Steambase](https://steambase.io/games/bitburner/steam-charts)
- Gladiabots: [SteamSpy GFX47](https://www.steamspy.com/dev/GFX47)
- Factorio: [PC Gamer](https://www.pcgamer.com/factorio-has-sold-35-million-copies), [80.lv](https://80.lv/articles/factorio-sales-surpassed-3-5-million-copies)
- shapez 2: [shapez 2 1.0 press release](https://www.gamespress.com/Factory-building-Favourite-shapez-2-Launches-on-PC-following-700000-Ea)

Additional per-game detail:
- Zachtronics does not disclose sales. SteamSpy's developer total for Zachtronics is 2,666,000 copies "owned", which includes free and gifted copies [3P-EST]. [SteamSpy Zachtronics](https://steamspy.com/dev/Zachtronics). An older PCGamesInsider piece quoted an early SteamSpy figure of about 63,000 for Opus Magnum and noted that Zach Barth "won't share sales information". [PCGamesInsider](https://www.pcgamesinsider.biz/success-story/66636/our-marketing-was-making-the-game-shit-out-gifs-that-everyone-would-put-on-twitter-zach-barth-takes-us-behind-the-scenes-on-opus-magnum/)
- Factorio: Wube reported that the Space Age DLC sold more than 400,000 copies in less than a week (October 2024) [OFFICIAL]. [GamingOnLinux](https://www.gamingonlinux.com/2024/10/factorio-space-age-sold-over-400000-copies-and-sets-a-new-player-count-record)
- shapez 2 sales path [OFFICIAL / developer-shared data]:
  - 150K+ in its first weekend (August 2024). [GamingOnLinux](https://www.gamingonlinux.com/2024/08/shapez-2-is-a-big-hit-with-over-150000-copies-sold-in-less-than-a-week)
  - 480K+ by 2025-06-02. [GamesUnit press release](https://gamesunit.de/artikel/shapez-2-announces-free-dimension-update-forming-june-2nd-210829.html)
  - 700K+ on Steam at 1.0 in April 2026. [Gamespress](https://www.gamespress.com/Factory-building-Favourite-shapez-2-Launches-on-PC-following-700000-Ea)
  - A secondary source says 650K+; the developer's own figure is preferred. [Gamebrief](https://www.gamebrief.net/blog/shapez-2-10-release-2026-04-23)

**Case study: The Farmer Was Replaced** (GameDiscoverCo, 2025-10-28) [figures from GDCo, partly developer-shared, partly GDCo estimates]. Source for everything in this list: [GameDiscoverCo](https://newsletter.gamediscover.co/p/how-the-farmer-was-replaced-hit-39000)
- Price history: $5 at Early Access launch, $7 from January 2024, $10 just before 1.0. No Early Access discounts.
- Early Access revenue: about $4K in the first 30 days (February 2023). About 140K copies sold by mid-2025.
- 1.0 (October 2025): about $1.65M revenue in its first 30 days, which GDCo describes as a "39,000%" jump. 400K+ units in total, and a peak of 7,400 concurrent players.
- Units sold by country: US 21%, China 12%, Germany 8%, Japan 7%, Russia 7%, Brazil 7%, UK 4%.
- Discovery came from YouTubers covering the game on their own from mid-2024: CallMeKevin, Real Civil Engineer, Olexa.
- The publisher Metaroot contacted about 10,000 influencers and handed out about 1,000 keys.
- Short-form video: the publisher's clips passed 6M views. One TikTok post reached about 985K views and one Instagram Reel about 1M. A Brazilian streamer's Reel reached 3.3M.
- China's share of sales went from 0.3% before posting on RedNote to "close to 20%" after 1.0.
- The game launched in 11 languages.
- GDCo's view: the programming/optimization niche may lack a "giant $50m upside" but has a "lack of competition and decent $ over time".
- A separate report puts sales at 415K+ by the end of October 2025. [Outlook Respawn](https://respawn.outlookindia.com/gaming/gaming-news/coding-game-the-farmer-was-replaced-reaches-400k-sales)
- One tracker estimated only about 164.7K copies / $1.4M, which illustrates how far estimators can be off for breakout games [3P-EST]. [Raijin](https://raijin.gg/app/2060160/The_Farmer_Was_Replaced)

**Case study: shapez 2** (GameDiscoverCo, 2024-09-10). Source: [GameDiscoverCo](https://newsletter.gamediscover.co/p/how-shapez-2-surged-to-250k-copies)
- 330K Steam wishlists at Early Access launch.
- 260K+ units within about three weeks, with a 7.7% refund rate.
- Peak 18,800 concurrent players, against a developer expectation of 2–3K.
- Price $25 with a 20% launch discount.
- Most of the "extra virality" came from YouTubers. The press had "almost dead" impact.
- Supporting factors: a demo released in January 2024, a Top-15 placement at Next Fest, the #1 spot in Steam Puzzle Fest, and a free giveaway of shapez 1 on the Epic Games Store.

**Tag trends**
- Data is from Steam store search, games only, sorted by release date, accessed 2026-11-18 [OFFICIAL catalog data].
- Tags are applied by users. Games that left Early Access are counted at their 1.0 year. The 2026 count may include some titles dated 2026 that are not yet released.

Programming tag ([Steam search](https://store.steampowered.com/search/?tags=5432&category1=998)): 691 games in total.

| Year | Games | Games with ≥500 English-language reviews |
|---|---|---|
| 2019 | 20 | 7 |
| 2020 | 47 | 6 |
| 2021 | 80 | 9 |
| 2022 | 56 | 3 |
| 2023 | 56 | 6 |
| 2024 | 83 | 6 |
| 2025 | 93 | 8 |
| 2026 | 189 | 9 |

Most-reviewed Programming-tagged games by English-language reviews: Stormworks 42,227; Baba Is You 12,749; Hacknet 7,709; Bitburner 6,064; Software Inc. 5,657; Upload Labs (2025) 5,108; The Farmer Was Replaced 4,615; Opus Magnum 3,726; The Perfect Tower II (2025) 3,369; while True: learn() 3,205; Turing Complete 3,116.

Automation tag ([Steam search](https://store.steampowered.com/search/?tags=255534&category1=998)): 2,566 games in total.

| Year | Games | Games with ≥500 English-language reviews |
|---|---|---|
| 2019 | 24 | 12 |
| 2020 | 50 | 14 |
| 2021 | 119 | 18 |
| 2022 | 145 | 17 |
| 2023 | 171 | 24 |
| 2024 | 295 | 50 |
| 2025 | 445 | 58 |
| 2026 | about 1,280 | about 79 |

The 2026 Automation figures add up two retrieval passes.

"Artificial Intelligence" tag ([Steam search](https://store.steampowered.com/search/?tags=7926&category1=998)):
- 2,641 games: 289 dated 2023, 329 in 2024, 357 in 2025, 854 in 2026.
- The tag is noisy. It is applied to AAA games with notable enemy AI, AI-themed narratives and LLM games.
- Its most-reviewed entries are games like Battlefield 6 and WorldBox. No "train-your-own-RL-agent" sandbox appears among its top titles.

**Wishlist-to-sales conversion benchmarks**
- GameDiscoverCo data, via GameDev Reports (2025-11-03): for games with more than 25K wishlists at launch, the median first-week conversion is 0.15× (about 15K sales per 100K wishlists). For games priced above $10 it is 0.10×. Results vary "by an order of magnitude" between projects. [GameDev Reports](https://gamedevreports.substack.com/p/gamediscoverco-the-state-of-steam)
- The same source compares games that underperformed with those that outperformed:
  - Median first-week user score: 67% for underperformers vs 91% for outperformers.
  - Average time on Steam before release: 411 days vs 214 days.
- A calculator widely used by indie developers approximates Week 1 at about 20% of wishlists and Year 1 at about 60%, attributing this to GameDiscoverCo survey data. I could not verify that attribution [3P]. [impress.games](https://impress.games/steam-wishlists-sales-calculator)
- The "Boxleiter" rule of thumb says each Steam review corresponds to roughly 20–60 sales [3P heuristic]. [impress.games revenue calculator](https://impress.games/steam-revenue-calculator)

### Inferences
- [MY CALC] Sales per review for this genre:
  - The Farmer Was Replaced had about 6,066 reviews before 2025-11-18 (10,168 total minus 4,102 in the last 12 months) and 400–415K units by late October 2025. That is roughly 65–70 sales per review.
  - shapez 2 had 700K+ units against 14,437 reviews today, so at least about 48 sales per review.
  - So a multiplier of about 40–65× seems right for this genre, above the generic 30×.
- [MY CALC] Indicative lifetime Steam units at 30–60× reviews. These are estimates only.

| Game | Indicative units |
|---|---|
| Turing Complete | about 180K–360K |
| Opus Magnum | about 190K–380K |
| SHENZHEN I/O | about 120K–235K |
| TIS-100 | about 105K–215K |
| Human Resource Machine (Steam only) | about 105K–205K |
| while True: learn() | about 230K–460K |
| Screeps: World | about 60K–125K |
| EXAPUNKS | about 45K–85K |
| GLADIABOTS | about 25K–55K |
| Hacknet | about 550K–1.1M |
| shapez | about 450K–900K |
| Mindustry | about 0.8M–1.6M |

- Realistic outcome bands for a well-executed indie "train your AI" game on Steam: typical success about 50–300K units at $10–20; breakout about 400K–1M (The Farmer Was Replaced, shapez-like); outlier Factorio-class, which is very unlikely.
- The closest precedent, while True: learn() (an ML-themed puzzle game), has about 7.7K reviews. That points to proven demand for "learn ML through a game" on Steam, at roughly the 230K–460K unit scale (estimate).
- Supply of Programming and Automation games is roughly doubling while hits stay flat (Programming: 6–9 games per year with ≥500 English reviews). Discoverability is therefore the main commercial risk. A visibly different hook ("watch your own neural net learn to drive") is a real differentiator, because no RL-training sandbox shows up among the top Programming, Automation or AI titles.
- [MY CALC] Example wishlist target: 10K first-week units at a 0.10–0.15× conversion would need about 67K–100K wishlists at launch.
- Both recent breakouts were driven by YouTubers, Shorts and Reels, demos and festivals (Next Fest, Puzzle Fest), with China (RedNote/Bilibili) and localization (11 languages) as multipliers. The press played almost no role. This fits a game whose core output, a "generation N" learning montage, is natively shareable.

### Gaps
- Gamalytic estimates were not retrieved (its API requires a paid key), and its web pages were not fetched individually. VG Insights was not checked.
- No developer-disclosed sales were found for Turing Complete, Zachtronics titles, while True: learn(), Screeps, Gladiabots or Bitburner.
- Wishlist counts for programming games other than shapez 2 were not found.
- The Steam review counts include all languages but may follow Steam's default review filters, so they are a proxy, not exact totals.
- No current all-platform Factorio total was found; the latest official figure (3.5M + about 500K a year) dates from about 2022–23.
- No genre-level revenue estimate for "programming games" on Steam was found.

---

## Q3. Education market: AI-literacy initiatives, market sizing (with caveats), teacher demand, existing paid and free RL/AI-education offerings, corporate upskilling

### Takeaway
Policy is pushing hard toward AI literacy:
- EU AI Act Article 4 has applied since 2025-02-02.
- US Executive Order 14277 (2025-04-23) set up a Presidential AI Challenge.
- China requires minimum hours of AI education in schools.
- The European Commission and OECD are building an AI-literacy framework that feeds PISA 2029.

But the dominant classroom offerings are free (CodeAI/Code.org: 33M+ Hour-of-AI learners and 4.5M+ students on its AI curriculum). The flagship gamified RL learning product, AWS DeepRacer (560K+ participants over 2018–2024), has been wound down. Headline "AI in education" market sizes ($2–19B in 2025) mostly measure AI-powered edtech, not tools that teach AI, so they overstate the addressable market for an RL game.

### Cited Findings

**Market-size estimates [3P-EST; definitions differ widely, so they are not comparable]**
- MarketsandMarkets: $2.21B (2024) → $5.82B (2030), 17.5% CAGR. Press release dated 2025-08-13. [GlobeNewswire](https://www.globenewswire.com/fr/news-release/2025/08/13/3132704/0/en/AI-in-Education-Market-Surges-to-5-82-billion-by-2030-Dominated-by-Microsoft-US-IBM-US-Google-US.html)
- Mordor Intelligence: $6.90B (2025) → $41.01B (2030), 42.83% CAGR. [Mordor Intelligence](https://www.mordorintelligence.ar/industry-reports/ai-in-education-market)
- Virtue Market Research: about $6B (2025) → about $15B (2030), 20.1% CAGR. [Virtue](https://virtuemarketresearch.com/report/ai-in-education-market)
- 360iResearch: $5.37B (2025) → $9.56B (2030), 12.16% CAGR. [GII listing](https://www.gii.tw/report/ires1717929-artificial-intelligence-education-market-by.html)
- The Business Research Company: $18.92B (2025) → $48.63B (2030), 20.77% CAGR. [GII listing](https://www.gii.tw/report/tbrc1843635-ai-education-global-market-report.html)
- Technavio reports incremental growth figures, for example "+$4.03B at 59.2% CAGR 2024–29" in one edition, which are not comparable with the others. [Technavio](https://technavio.com/report/artificial-intelligence-market-in-the-education-sector-industry-analysis)
- Caveat: these reports size AI used *in* education (tutoring, analytics, administration), mostly from vendor revenue models with undisclosed methodology, behind paywalls.

**Policy and AI-literacy initiatives [OFFICIAL]**
- United States:
  - Executive Order 14277 "Advancing Artificial Intelligence Education for American Youth" (2025-04-23) set up a White House Task Force on AI Education. It also ordered a Presidential AI Challenge to be planned within 90 days and held within 12 months. [White House](https://www.whitehouse.gov/presidential-actions/2025/04/advancing-artificial-intelligence-education-for-american-youth/)
  - The Challenge runs through state → regional → national rounds. Prizes range from certificates to cloud credits and a $10,000 check, and winners were honored at the White House. [CBS Austin](https://cbsaustin.com/news/nation-world/melania-trump-to-honor-student-winners-of-presidential-ai-challenge-whiter-house-large-language-models-executive-order-take-it-down-act)
- European Union: Article 4 of the AI Act ("AI literacy") requires providers and deployers of AI systems to "take measures to ensure, to their best extent, a sufficient level of AI literacy of their staff". It has applied since 2025-02-02. [AI Act Article 4](https://artificialintelligenceact.eu/article/4/)
- European Commission and OECD: the AILit Framework (draft May 2025; 2,000+ consultation respondents) covers primary and secondary education in four domains: Engage with AI, Create with AI, Manage AI, Shape AI. It feeds the "innovative domain" of PISA 2029. CodeAI supports it. [AILit Framework](https://ailiteracyframework.org/)
- China:
  - The Ministry of Education issued AI-education guidance in November 2024 and guides in May 2025.
  - Grades 5–9 get at least 10 hours a year, and senior-high grades 1–2 (grades 10–11) get at least 1 class hour every two weeks. This comes from search-result summaries of an Australian Government brief and from a Guangdong report. A lower minimum applies to grades 1–4; summaries cite about 6 hours, but I could not verify it because both the PDF and DOCX of the brief timed out. [Australian Dept. of Education](https://www.education.gov.au/download/19495/chinas-approach-ai-education-primary-and-secondary-schools/41945/document/pdf), [NewsGD](https://www.newsgd.com/node_5c070fdd03/0e02a73f24.shtml)
  - Beijing requires at least 8 class hours of AI per year from the fall 2025 term. [Gulf News](https://gulfnews.com/world/asia/beijing-to-roll-out-ai-courses-for-kids-to-build-on-deepseek-boom-1.500055869)
  - Hangzhou requires at least 10 hours a year. [SCMP](https://scmp.com/economy/china-economy/article/3323082/chinas-hangzhou-makes-ai-classes-compulsory-schools-amid-nationwide-push)
  - Many outlets misreport Beijing's rule as national; the hour figures were not checked against the Ministry's original text.

**Scale of free K-12 AI programs [OFFICIAL]**
- CodeAI (Code.org renamed itself CodeAI; announcement dated 2026-06-02):
  - 33M+ learners in the Hour of AI since June 2025.
  - 4.5M+ students using its AI curriculum.
  - 75K+ students in AI Foundations, a free high-school course.
  - 3M teachers engaged; reach in 190 countries.
  - Curriculum, tools and professional learning are free.
  - Policy context it cites: 4 US states have formal AI education standards, and 16% of US high-school leaders say all their students learn about AI (NCES).
  - Source: [CodeAI](https://code.org/codeorg-is-now-codeai)
- The Hour of AI replaced the Hour of Code in 2025 (CSEdWeek, December 8–14, 2025). [THE Journal, 2025-10-02](https://thejournal.com/articles/2025/10/02/codeorg-reinvents-hour-of-code-as-hour-of-ai.aspx)
- CSforALL counted 17.9M+ learners in the school year, 2.6M of them during CSEdWeek. [CSforALL](https://csforall.org/news/the-hour-of-ai-a-global-movement-just-getting-started)

**Teacher demand**
- Gallup and the Walton Family Foundation (published 2025-06-24; n = 2,232 US public K-12 teachers; fielded March–April 2025):
  - 60% used an AI tool for their work in 2024–25, and 32% use AI at least weekly.
  - Weekly users save an estimated 5.9 hours per week.
  - Source: [Gallup](https://news.gallup.com/poll/691967/three-teachers-weekly-saving-six-weeks-year.aspx)
- I found no survey that specifically measures teacher demand for hands-on RL or agent-training tools.

**Existing RL / AI-education offerings and pricing**
- AWS DeepRacer [OFFICIAL]:
  - 560,000+ participants from 150+ countries over the league's six years (2018–2024).
  - The final championship was at re:Invent 2024: 32 racers, a $50K prize purse, $25K for first place.
  - The service stayed on the AWS console until December 2025. From early 2025 it became an "AWS Solution" that institutions can deploy themselves.
  - Source: [AWS blog, 2024-08-29](https://aws.amazon.com/blogs/machine-learning/celebrating-the-final-aws-deepracer-league-championship-and-road-ahead)
  - DeepRacer Student portal: registrations closed 2025-07-14 and the portal shut down 2025-09-15. AWS pointed users to its generative-AI scholarship (PartyRock / Amazon Q) and to Skill Builder. [AWS blog, 2025-06-19](https://aws.amazon.com/blogs/machine-learning/update-on-the-aws-deepracer-student-portal)
- ReadyAI:
  - Its "AI+Me" is a free online course for elementary students. [AI4K12 listing](https://ai4k12.org/online-course-ai-and-me/amp/)
  - "AI-in-a-Box" is a physical K-12 kit with lesson plans and competition vouchers; no price is published. [Tech & Learning](https://www.techlearning.com/news/readyai-launches-ai-in-a-boxtm-k12-ai-curriculum)
- Hugging Face Deep RL Course: free and open source. [Hugging Face](https://huggingface.co/learn/deep-rl-course/unit0/introduction)

**Corporate upskilling demand**
- Microsoft and LinkedIn Work Trend Index (2024-05-08; about 31,000 knowledge workers in 31 markets) [OFFICIAL survey]:
  - 66% of leaders would not hire someone without AI skills.
  - Only 39% of AI users had received AI training from their company, and only 25% of companies planned generative-AI training that year.
  - 142× growth in LinkedIn members adding AI skills to their profiles.
  - +160% use of LinkedIn Learning AI courses by non-technical professionals over six months.
  - Source: [Microsoft WorkLab](https://www.microsoft.com/en-us/worklab/work-trend-index/ai-at-work-is-here-now-comes-the-hard-part)
- The EU AI Act's Article 4 obligation, cited above, also creates compliance-driven demand for staff AI-literacy training in EU organisations. [AI Act Article 4](https://artificialintelligenceact.eu/article/4/)

### Inferences
- The relevant education niche is "hands-on AI literacy / computational thinking", not "AI in education". It is much smaller than the $2–48B headline figures, and free incumbents (CodeAI, Hugging Face, Google tools) set price expectations near zero for classroom content. A viable model is probably:
  - B2C on Steam as the main revenue,
  - plus low-cost or free classroom licenses, teacher dashboards and lesson plans,
  - plus institutional or competition sponsorship (government, telecoms, cloud providers).
- DeepRacer showed that gamified RL, built on a reward function and a car on a track, can draw hundreds of thousands of learners worldwide. Its wind-down in 2024–2025 leaves that demand without a widely used, maintained product, including for schools and universities that ran DeepRacer events. The designer's "race-track car" seed example maps almost exactly onto that gap.
- Policy timelines (EU 2025, US 2025–26, China from fall 2025, PISA 2029) make 2026–2029 a favourable window for an "AI literacy through play" pitch to ministries, NGOs and school networks.
- Corporate demand is skewed toward generative-AI productivity skills. RL agent training is a harder sell for workplace L&D, except for engineering upskilling and team-building or hackathon formats.

### Gaps
- Pricing for ReadyAI, CodeCombat AI League, CodeHS, Tynker and similar paid AI curricula was not retrieved, because the search budget ran out.
- The WEF Future of Jobs Report 2025 pages returned 403 errors, so its upskilling statistics were not captured.
- No survey was found specifically on teacher demand for RL or agent-training tools.
- No DeepRacer Student League participant totals were published in the sources reviewed (AWS only says "thousands of learners").
- Final release date of the AILit Framework not confirmed.
- University-level demand data (number of RL courses, enrolment) was not gathered.

---

## Q4. Turkey: game industry, studios and investors, national AI strategy, MEB AI and coding plans, TEKNOFEST (incl. Robotaksi), and partnership channels

### Takeaway
- Industry: Turkey's game market passed $1.01B in 2025 with about 50M active players. Its successes and investors are overwhelmingly mobile: Dream Games, Peak, Rollic and Spyke, and investors such as Laton, Arcadia, Ludus and Play Ventures.
- Steam: Turkish-language users are 1.35% of Steam, and prices have been USD-based since November 2023. A PC "train your AI" game would therefore earn mostly abroad.
- Policy: Turkey has an active AI policy push — the MEB 2025–2029 action plan with 40 actions, and the national AI Action Plan 2026–2030 issued in August 2026.
- Youth channels: TEKNOFEST had 1.1M+ young applicants in 2025, Robotaksi applications grew from 367 (2024) to 1,199 teams (2026), and Deneyap has 139 workshops.
- These give unusually strong local education and partnership channels for an autonomous-driving / RL training game.

### Cited Findings

**Market and players**
- Gaming in Türkiye's "Türkiye Game Market Report 2025", as reported by Anadolu Agency on 2026-02-18 [3P industry report]:
  - Market of $1.01B in 2025, up 25% in USD terms (+51.46% in TRY), from $810M in 2024.
  - About 50M active players (54% men, 46% women).
  - About 77M internet users.
  - Source: [Anadolu Agency](https://www.aa.com.tr/en/economy/turkish-gaming-industry-tops-1b-in-2025/3833783)
  - The report's methodology is not described publicly. [Gaming in Türkiye](https://www.gaminginturkey.com/en/turkiye-game-market-report-2025/)
- Domestic mobile revenue: $347M in 2025 (+6%), per AppMagic [3P-EST]. [Pulse](https://www.pulse.bot/entertainment/news/turkiyes-domestic-mobile-revenue-grew-6-to-347m-in-2025-720c671d-6b8a-453a-a70e-58aee38a8845/)
- Steam Hardware & Software Survey, October 2026 [OFFICIAL]: Turkish is the language of 1.35% of Steam users (+0.26 points). For comparison: Polish 1.73%, Korean 1.36%, German 2.89%, Simplified Chinese 21.98%, English 39.04%. [Steam survey](https://store.steampowered.com/hwsurvey/)
- Steam pricing [OFFICIAL / press]:
  - On 2023-11-20 Valve replaced lira pricing with the "MENA-USD" region, converting wallets at 1 USD = 28.79 TRY.
  - Games without a regional price fell back to full US prices. Reported increases were mostly 20–300%, and up to 4,298% in extreme cases.
  - Sources: [Duvar English](https://duvarenglish.com/online-game-platform-steam-abandons-regional-pricing-in-turkish-market-news-63363), [Tom's Hardware](https://www.tomshardware.com/news/steams-regional-price-hikes-for-argentina-and-turkey)

**Studios, investment and exits**
- InvestGame report "Five Years of the Rising Gaming Empire: Türkiye", via PocketGamer.biz (2025-02-11) [3P]:
  - $935M raised across 132 rounds from 2020 to early 2025; $724M of it in 2021–2022.
  - Seven exits above $5M each, $2.9B in total (Peak Games, Gram Games and Rollic lead the list).
  - Dream Games raised $468M, Spyke $105M and Manc Games $50M.
  - All of the top 10 companies are mobile.
  - Laton Ventures was the most active Turkish VC.
  - Source: [PocketGamer.biz](http://www.pocketgamer.biz/turkish-games-industry-success-deeply-rooted-in-mobile-with-total-935m-in-capital-since-2020/)
- 2025 rounds listed by Mobidictum (2025-08-15) [3P]:
  - Good Job Games: $23M seed and $60M Series A (Arcadia; Menlo; Anthos; Bessemer).
  - Grand Games: $30M Series A (Balderton, Laton, Bek).
  - Cypher Games: $30M (Raine, Play Ventures).
  - Bigger Games: $25M (Goodwater, Arcadia, Index, Play Ventures).
  - Circle Games: $7.25M (Bitkraft, a16z Speedrun, Play Ventures).
  - Fuse Games: $7M (Griffin, Lakestar, NFX, Actera).
  - TaleMonster: $7M (General Catalyst, a16z Speedrun, Arcadia, Ludus).
  - Tark: $2.5M. Alpaka: $2.25M. Mavis: $2M (Habby). Abrakadabra: $2M (Link Bilgisayar). Surpass: $1.5M (Laton).
  - Laton Ventures closed a $50M first fund.
  - Most frequent investors in the list: Ludus Ventures, Play Ventures, Arcadia, a16z Speedrun.
  - Source: [Mobidictum](https://mobidictum.com/turkish-gaming-companies-that-received-investment)
- Dream Games:
  - In 2025, CVC became its sole equity partner. Reports conflict on the deal: one calls it a $2.5B debt-and-equity deal, another a valuation of about $5B [press/3P]. [InvestGame](https://investgame.net/news/dream-games-aims-for-2-5b-possibly-the-biggest-gaming-fundraising-in-history/), [Bridge MENA](https://bridgemena.com/12108)
  - AppMagic estimates Dream Games has generated more than $7B in total consumer spend, about 95% of it from Royal Match [3P-EST]. [Mobilegamer.biz](https://mobilegamer.biz/data-digest-dream-hits-7bn-honor-of-kings-260m-mau-apples-2bn-lawsuit-more/)
  - Royal Kingdom passed $300M in its first year [3P-EST]. [PocketGamer.biz](https://www.pocketgamer.biz/royal-kingdom-surpasses-300m-in-first-year-beating-royal-match)

**National AI policy [OFFICIAL]**
- National AI Strategy 2021–2025: [TÜBİTAK BİLGEM PDF](https://bilgem.tubitak.gov.tr/wp-content/uploads/sites/8/TR-UlusalYZStratejisi2021-2025.pdf)
- It is succeeded by the **Türkiye Yapay Zekâ Eylem Planı (2026–2030)**:
  - Issued as Presidential Circular 2026/9, published in the Resmî Gazete on 2026-08-18 (issue 33344). It replaces the 2021/18 strategy circular.
  - Coordinated by the Ministry of Industry and Technology.
  - Organised around the principles "Fark Et, İstifade Et, Üret ve Yönet" (Notice, Use, Produce, Govern).
  - Its stated goals include AI awareness and training qualified human resources.
  - Source: [Alomaliye (full circular text)](https://www.alomaliye.com/2026/08/18/turkiye-yapay-zeka-eylem-plani-2026-2030/)
- Press coverage reports 16 priority actions and targets of 10,000 advanced experts, 1 GW of data-centre capacity and $10B+ in private investment. I did not verify these against the full plan PDF [press]. [NTV](https://ntv.com.tr/gundem/yapay-zeka-icin-2030-hedefi-dijital-egemenlik-ve-rekabet-1737773)

**MEB (Ministry of National Education) [OFFICIAL]**
- "Eğitimde Yapay Zekâ Politika Belgesi ve Eylem Planı 2025–2029" took effect on 2025-06-17:
  - 4 goals, 15 policies and 40 action steps: 17 short-term (up to 1 year), 10 medium-term (1–3 years), 13 long-term (3–5 years).
  - The Directorate General for Innovation and Educational Technologies (YEĞİTEK) monitors implementation.
  - Source: [MEB announcement](https://www.meb.gov.tr/egitimde-yapay-zek-politika-belgesi-ve-eylem-plani-yururluge-girdi/haber/37531/tr)
  - The four goals include building an AI culture and increasing AI in curricula. [Ekonomist](https://www.ekonomist.com.tr/egitim/meb-egitimde-yapay-zeka-yol-haritasini-belirledi-61251)
- MEB's 2025 year-in-review (2025-12-31):
  - Created an "AI and Big Data Applications" department.
  - MEBİ, the AI-supported learning platform, was used by 3,375,025 students and graduates in 2025.
  - An AI ethics board was set up.
  - The Türkiye Yüzyılı Maarif Modeli curricula continued to roll out.
  - The review does not mention a new standalone AI or coding course.
  - Source: [MEB](https://meb.gov.tr/2025-yilinda-egitimde-bircok-yeni-proje-ve-uygulama-hayata-gecirildi/haber/39424/tr)
- An "AI Applications Ethics Guide" was published on 2026-01-10. [MEB](https://meb.gov.tr/egitimde-yapay-zeka-uygulamalari-etik-kilavuzu-yayimlandi/haber/39496/tr)

**TEKNOFEST and autonomous-vehicle competitions**
- TEKNOFEST 2025:
  - 1.1M young applicants across 64 competitions, 13 of them new (Selçuk Bayraktar, 2025-09-17) [OFFICIAL statement via press]. [ShiftDelete](https://shiftdelete.net/?p=1192236)
  - Another report gives 1.2M applications. [Milliyet](https://www.milliyet.com.tr/ekonomi/selcuk-bayraktardan-teknofestin-son-gununde-genclere-cagri-turkiyeyi-sizler-insa-edeceksiniz-7449919)
  - Before the application period, 45M TL of total prizes were announced. [Türkgün](https://www.turkgun.com/bilim-teknoloji/teknofest-2025in-teknoloji-yarismalari-icin-basvurular-basladi-toplam-45-milyon-lira-odul/260246)
- Robotaksi-Binek Otonom Araç Yarışması (full-scale autonomous passenger vehicle competition) [OFFICIAL / press]:
  - **2024**: 367 applications, 38 finalist teams with 598 competitors (27 Özgün Araç / own-vehicle, 11 Hazır Araç / supplied-vehicle). Held at Bilişim Vadisi in Gebze, 2024-08-20 to 23. [TÜBİTAK](https://tubitak.gov.tr/tr/haber/teknofest-kapsaminda-bilisim-vadisinde-robotaksi-binek-otonom-arac-yarismasi-duzenlendi)
  - **2026**: 1,199 teams and 4,646 people applied; 50 finalist teams with 753 competitors (22 Hazır, 28 Özgün). Finals 2026-08-23 to 26. Prizes up to 300K TL. [NTV, 2026-08-23](https://www.ntv.com.tr/turkiye/robotaksi-binek-otonom-arac-yarismasi-kocaelide-1738553)
- The 2026 TEKNOFEST competition list includes:
  - AI: Yapay Zeka Dil Ajanları (AI language agents), Sağlıkta Yapay Zeka (AI in health), Havacılıkta Yapay Zeka (AI in aviation), 5G & AI road safety, AI-assisted airline optimisation, AI-assisted logistics optimisation, an AI film competition.
  - Autonomous and unmanned: Robotaksi, unmanned ground, sea and underwater vehicles, swarm drones, fighter-drone competitions, advanced autonomous systems.
  - Robotics: Robolig, industrial robotics.
  - No competition is about games or simulation.
  - Source: [TEKNOFEST competitions page](https://www.teknofest.org/tr/yarismalar/)

**Other youth and tech-education channels [OFFICIAL]**
- Deneyap Teknoloji Atölyeleri (technology workshops):
  - 139 workshops in 86 cities across 5 countries.
  - 44,615 students, 10,802 graduates, 5,584 instructors.
  - 36-month programs in 11 tracks, including "Robotik ve Kodlama" (robotics and coding), "Yazılım Teknolojileri" (software technologies) and "Üretken Yapay Zekâ ve Dil Modelleri" (generative AI and language models).
  - About 182K students took the 2026 e-exam (April 2026).
  - Source: [Deneyap](https://www.deneyap.org/)

### Inferences
- Commercial weight of Turkey for a Steam title: at about 1.35% of Steam users and with USD-based pricing, Turkey alone cannot sustain a premium PC game. The product has to be global first (English and Chinese at minimum, following The Farmer Was Replaced's 11 languages) with a sensible MENA-USD regional price.
- The local advantage is institutional, not retail. TEKNOFEST, the Robotaksi community (a 3.3× rise in applications from 2024 to 2026), Deneyap's AI and coding tracks, MEB's 40-action AI plan (including "increase AI in curricula") and the 2026–2030 national plan's talent goals together create a large, state-backed audience of students who already work on autonomous driving.
- A race-track and car RL simulator could be positioned as:
  - a practice or simulation-stage tool for Robotaksi and unmanned-ground-vehicle teams,
  - a new TEKNOFEST category (simulation-based RL agent racing), since no game or simulation competition currently exists,
  - a Deneyap or MEB classroom module, in Turkish, aligned with Maarif Modeli skills.
- Investor fit: Turkish games VCs back mostly mobile free-to-play. A PC edu-sim with Steam plus education revenue is atypical for them. Possible better fits:
  - public and quasi-public programs (TÜBİTAK, KOSGEB, Sanayi ve Teknoloji Bakanlığı);
  - education or deep-tech angels;
  - generalist funds with gaming theses that are hunting for differentiated IP (for example a16z Speedrun or Bitkraft, which already invest in Turkey).
  This is inference only; no investor statements were reviewed.

### Gaps
- PC/Steam share of the Turkish market, number of Turkish PC/Steam studios, and Turkish Steam MAU: not obtained (the full report PDF was not accessible).
- 2025 Robotaksi application numbers: not found (only 2024 and 2026).
- Per-competition application counts for TEKNOFEST AI competitions: not found.
- University AI clubs and the count of "Yapay Zeka Mühendisliği" (AI engineering) programs (YÖK): not researched, as the search budget ran out.
- The Peak Games / Zynga deal value and other exit details were not re-verified from primary sources in this session.
- MEB: whether a dedicated AI or coding elective exists for 2025–26 or 2026–27 could not be confirmed; the 2025 review does not mention one.
- Turkish creators producing "AI learns" content, and Turkish streamer reach, were not researched.
- The national plan's quantitative targets are not verified against the full plan text.

---

## Q5. AI-bot esports and leagues (viewership), and the creator-economy angle

### Takeaway
AI-bot competitions show large participation but have published almost no viewership data:
- DeepRacer: 560K+ participants, but no published audience numbers.
- AI Arena: an imitation-learning fighting game, with no public player numbers.

They work as engagement and learning loops rather than spectator sports. The spectator demand lives on YouTube "AI learns" videos instead (see Q1).

On the creator side, today's creators build bespoke environments: Unity ML-Agents, custom C++ engines, Trackmania hacks, Pokémon emulators. Edtech sponsors already pay them, and programming-game launches now depend on creator coverage. That makes a game that doubles as an "AI-video studio" a plausible creator magnet, though I found no precedent of a commercial game that creators adopted at scale for this.

### Cited Findings

**AWS DeepRacer League [OFFICIAL]**
- 560K+ participants from 150+ countries, 2018–2024.
- 2024 championship: 32 racers, $50K prize purse.
- The league ended after re:Invent 2024 and the console was shut down in December 2025.
- No viewership figures are given. [AWS blog, 2024-08-29](https://aws.amazon.com/blogs/machine-learning/celebrating-the-final-aws-deepracer-league-championship-and-road-ahead)

**AI Arena (ArenaX Labs)**
- Players train fighters by imitation learning, using an "AI Inspector" to find weaknesses, then enter them into autonomous battles. Rewards are paid in the $NRN token.
- $5M seed round in 2021 led by Paradigm.
- The article gives no player, tournament or viewership counts. [GamesBeat, 2022-12-02, updated 2025-06-18](https://gamesbeat.com/ai-arena-lets-you-train-ai-characters-and-test-them-in-a-fighting-game/)

**Competitive programming and AI on Steam [OFFICIAL Steam data]**
- GLADIABOTS (PvP AI-programming arena): 890 reviews total, 39 in the last 12 months.
- Screeps: Arena (esports-tagged AI RTS): 109 reviews.
- Both are small relative to single-player programming puzzlers.
- Source: [Steam histogram, Gladiabots](https://store.steampowered.com/appreviewhistogram/871930?l=english&review_score_preference=0), [Steam histogram, Screeps: Arena](https://store.steampowered.com/appreviewhistogram/1137320?l=english&review_score_preference=0)

**Creator economics [3P-EST]**
- AI Warehouse: 7 Brilliant.org-sponsored videos detected, with an estimated $46K–$92K per sponsored video and about 3.1M average views per upload (data as of 2025-11-24). [SponsorRadar](https://sponsorradar.com/channels/aiwarehouse)
- b2studios: sponsors include Brilliant.org (5 videos), Boot.dev (1) and War Thunder (1), with an estimated $11K–$22K per sponsored video. [SponsorRadar](https://sponsorradar.com/channels/b2stud)

**How creators build their environments today**
- AI Warehouse's own channel description says: "Everything on the channel was created specifically for this channel (using Unity)" [OFFICIAL, accessed 2026-11-18]. [YouTube @AIWarehouse](https://www.youtube.com/@AIWarehouse). Unity ML-Agents has 19.9K stars [OFFICIAL]. [GitHub](https://github.com/Unity-Technologies/ml-agents)
- Yosh trains inside Trackmania, and an open-source Trackmania RL project (Linesight) has 747 stars. [Yosh videos](https://www.youtube.com/@yoshtm/videos), [Linesight on GitHub](https://github.com/Linesight-RL/linesight)
- Peter Whidden built a Pokémon Red emulator environment and open-sourced it (7.9K stars). [GitHub](https://github.com/PWhiddy/PokemonRedExperiments)
- Pezzza's Work documents building his own C++ physics and simulation engine, for example "Writing a Physics Engine from scratch": 886K views. [Pezzza's Work videos](https://www.youtube.com/@PezzzasWork/videos)
- b2studios used RLBot-style Rocket League environments: "Creating an AI to play Rocket League", 420K views. [YouTube](https://www.youtube.com/watch?v=DJtK0bmSMGs)
- An existing consumer "design a creature, watch it learn to walk" tool, keiwando's *Evolution*, is open source with 462 GitHub stars. [GitHub](https://github.com/keiwando/evolution)

**Creators as a launch channel for programming games**
- The Farmer Was Replaced:
  - Its turnaround came from independent YouTuber coverage (CallMeKevin, Real Civil Engineer, Olexa).
  - At 1.0 the publisher approached about 10,000 influencers and handed out about 1,000 keys.
  - Short-form clips (TikTok, Reels, RedNote) reached millions of views.
  - Source: [GameDiscoverCo, 2025-10-28](https://newsletter.gamediscover.co/p/how-the-farmer-was-replaced-hit-39000)
- shapez 2: YouTubers "led much of the extra virality". [GameDiscoverCo, 2024-09-10](https://newsletter.gamediscover.co/p/how-shapez-2-surged-to-250k-copies)

**The robotaxi competition as a live "AI driving" event**
- Robotaksi finals draw 50 teams and 753 competitors (2026). [NTV](https://www.ntv.com.tr/turkiye/robotaksi-binek-otonom-arac-yarismasi-kocaelide-1738553)

### Inferences
- AI-bot leagues have proven participation (DeepRacer at 560K) but no evidence of standalone spectator demand. Any viewership upside probably comes from creator-produced highlight content (Q1), not from live-streamed leagues. Recommended framing: asynchronous leagues and ladders (upload your agent, see it race), plus periodic creator-hosted showcase events, rather than "esports" as such.
- The creator-tool gap is real:
  - Every major "AI learns" creator has built custom infrastructure, and each video costs weeks to months of engineering, which helps explain why output is sporadic (AI Warehouse: 21 videos ever; inactive since November 2025).
  - A game with built-in environment editing, reward and observation design, fast headless training, "generation" replays, Shorts-ready export and shareable agent files could lower that cost for mid-size creators, and especially for the many small creators who want the format but cannot engineer it.
  - Precedent is indirect, not direct: Trackmania and Pokémon were adopted as environments and The Farmer Was Replaced as a coding showcase, but no dedicated commercial "train your own AI" game has become the standard creator tool, based on what I found.
- Brand-safety and sponsorship fit: edtech sponsors (Brilliant, Boot.dev) already pay these creators. A game with a clear educational angle can plausibly co-market with the same creators or sponsors.
- A Turkish local creator strategy is a gap (not researched). Global English-language creators remain the main lever.

### Gaps
- No viewership data was found for the DeepRacer finals, RLBot tournaments or AI Arena events; the sources reviewed do not publish it.
- AI Arena player counts and current status (token-driven activity, possible pivot to "NRN Agents") are unverified.
- RLBot community size and tournament viewership were not researched (search budget exhausted).
- Twitch data for AI-agent streams could not be retrieved; TwitchTracker showed no data.
- No direct statements from creators about wanting an off-the-shelf tool were found. Interviewing or polling creators (Code Bullet, Yosh, b2studios, Pezzza's Work, AI Warehouse) would be the primary research step.
- No precedent with sales numbers was found of a commercial game that creators adopted specifically to make "AI learns" videos.
