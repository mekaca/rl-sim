# Non-game platforms, competitions and educational tools where people train or program AI agents (focus: AWS DeepRacer)

Research notes compiled 18 Nov 2026. Pages were fetched on 18 Nov 2026 unless stated otherwise. Where a figure comes only from a search-engine summary of a page (not a direct read), it is flagged "(search-indexed)". Commercial Steam/mobile games are out of scope (covered by another researcher).

---

## 1. AWS DeepRacer in depth: design surface, cost, league format, participation, community, fun vs. frustration, and 2024–2026 status

### Takeaway
DeepRacer is the closest real-world analog to the planned game. Users wrote a Python reward function over 23 documented state parameters, built an action space (a discrete grid or continuous ranges), picked PPO or SAC plus about 7 hyperparameters, trained in a cloud simulator at $3.50/hour, and raced monthly in a global League. AWS says the League reached 560,000+ participants from 150+ countries over six seasons (stated Aug 2024).

AWS ran the last League final at re:Invent in Dec 2024 and turned off the managed console on 15 Dec 2025. Its replacement, "DeepRacer on AWS", arrived on 27 Jan 2026 as a self-hosted, open-source AWS Solution (v1.4.1, Nov 2026) whose costs are paid by whoever deploys it. AWS's gamified-learning competitions moved to generative AI: the LLM League (Dec 2024), then the AWS AI League (2025–2026). AWS never gave an official reason for ending DeepRacer.

### Cited Findings

#### Timeline and current status (verified Nov 2026)
- **29 Nov 2018:** AWS announced DeepRacer, a 1/18th-scale RL car available for pre-order on Amazon.com for 2019 delivery, together with the "DeepRacer League", described as open to everyone.
  - 2019 plan: a Summit Circuit at 20 AWS Summits, a Virtual Circuit of time trials in the console simulator, and a Championship Cup at re:Invent 2019.
  - Training ran on Amazon SageMaker RL plus a simulator.
  - Swami Sivasubramanian's stated goal was "putting every developer in position to experiment with reinforcement learning and machine learning."
  - Source: [Amazon press release, 29 Nov 2018](https://press.aboutamazon.com/news-releases/news-release-details/aws-announces-deepracer-league-drl)
- **Car price (2018):** the headline price was about $400. One outlet warned it "could well cost you much more than the $400 headline price" because of training costs. — [i-programmer, 2018](https://i-programmer.info/news/105/12341.html) (search-indexed)
- **DeepRacer paper (arXiv:1911.01562, 5 Nov 2019; Balaji et al., AWS):** "DeepRacer: Educational Autonomous Racing Platform for Experimentation with Sim2Real Reinforcement Learning."
  - The car uses a monocular camera.
  - The policy was trained entirely in simulation and deployed on hardware with no additional real-world tuning.
  - The paper describes a distributed, on-demand training architecture and a method for deciding when to stop training.
  - It claims "the first successful large-scale deployment of deep reinforcement learning on a robotic control agent" that uses raw camera images.
  - Source: [arXiv](https://arxiv.org/abs/1911.01562)
- **DeepRacer Evo:**
  - Announced Nov 2019 for "early next year" — [TechCrunch, Nov 2019](https://techcrunch.com/?p=1917387) (search-indexed).
  - On sale July 2020 at $598 regular price ($399 launch discount). The Sensor Kit cost $249 ($149 discount). Shipping was US-only at first. The Evo has stereo cameras and LiDAR "to enable object avoidance and head-to-head racing." — [AWS What's New, Jul 2020](https://aws.amazon.com/about-aws/whats-new/2020/07/aws-deepracer-evo-and-sensor-kit-now-available-for-purchase) (search-indexed)
  - Spec sheet: 360° LiDAR with a 12 m scanning radius and 2 × 4 MP cameras. — [AWS ML Blog, Jul 2020](https://aws.amazon.com/blogs/machine-learning/aws-deepracer-evo-and-sensor-kit-now-available-for-purchase) (search-indexed)
- **29 Aug 2024 announcement:** 2024 would be the final League season, and the League "will no longer be a globally hosted competition by AWS in 2025."
  - The console could still be used for training, evaluation and community racing "until December 2025".
  - "Starting in early 2025" the DeepRacer source code would be released as an AWS Solution.
  - Four generative-AI workshops (foundation-model training and fine-tuning) would launch at re:Invent 2024.
  - **No official reason was given.**
  - Source: [AWS ML Blog, S. Murthy, 29 Aug 2024](https://aws.amazon.com/blogs/machine-learning/celebrating-the-final-aws-deepracer-league-championship-and-road-ahead)
- **Deprecation tracker:** the SummitRoute "AWS breaking changes" list records announcement date 29 Aug 2024, effective "December (?), 2025", with the entry "Deepracer to be open-sourced and no longer exist as a service." — [GitHub SummitRoute/aws_breaking_changes](https://github.com/SummitRoute/aws_breaking_changes/blob/main/README.md). See also [Scott Piper on X, Sep 2024](https://x.com/0xdabbad00/status/1833170644516970926).
- **28 Feb 2025:** "Support for DeepRacer in the AWS console will continue through the end of 2025." The "AWS DeepRacer Solution" was expected in Q2 2025 and would let organizations "launch their own leagues and competitions at a fraction of the cost." — [AWS ML Blog, J. Moffett, 28 Feb 2025](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/)
- **Console decommissioned 15 Dec 2025; replacement released late:**
  - AWS had announced around re:Invent 2024 that the service would be decommissioned on 15 Dec 2025.
  - No replacement existed on that date. "DeepRacer on AWS" was released on 27 Jan 2026.
  - Community leader's verdict: "DeepRacer was dead. Long live DeepRacer!"
  - Source: [Lars Lorentz Ludvigsen, AWS Builder Center, 27 Jan 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)
  - A third-party AWS timeline also says that from 2025-12-15 DeepRacer is no longer in the console and continues only as a self-hosted open-source project. — [hidekazu-konishi.com AWS timeline](https://hidekazu-konishi.com/entry/aws_history_and_timeline.html) (search-indexed)
- **Current release:** DeepRacer on AWS **v1.4.1, released 11/2026** (AWS page generated 2026-11-18).
  - Estimated deployment time: 30 min, via CloudFormation. Source code: github.com/aws-solutions/deepracer-on-aws.
  - Features: training on SageMaker AI; a customizable reward function; community races with imported models; physical racing events with multi-track timekeeping, lap validation and combined leaderboards; model download; and optimizing models and pushing them wirelessly to physical cars.
  - Source: [AWS Solutions: DeepRacer on AWS](https://docs.aws.amazon.com/solutions/deepracer-on-aws/)
  - Search engines indexed an earlier v1.0.11 dated 3/2026. — [AWS docs, DeepRacer latest](https://docs.aws.amazon.com/deepracer/latest) (search-indexed)
- **Old pages redirect:**
  - The old developer-guide URL for reward-function inputs now redirects to the DeepRacer on AWS implementation guide, dated "September 2026". — [old URL, fetched 18 Nov 2026](https://docs.aws.amazon.com/deepracer/latest/developerguide/deepracer-reward-function-input.html)
  - The DeepRacer pricing page no longer lists console prices. It says DeepRacer on AWS is an open-source product deployed in customers' own accounts. — [AWS DeepRacer pricing page, fetched 18 Nov 2026](https://aws.amazon.com/deepracer/pricing/)
- **AWS hardware-extension content from 2025–2026:**
  - A "developer bootloader" that allows custom OS installs on DeepRacer cars.
  - A guide to building a "modern AWS DeepRacer replacement" from off-the-shelf parts.
  - A DeepRacer chatbot guidance.
  - Guidance for training DeepRacer models directly in a SageMaker notebook.
  - Source: [AWS Solutions page, related content](https://docs.aws.amazon.com/solutions/deepracer-on-aws/)
- **Sibling "Deep*" education devices and the simulator also ended:**
  - **DeepLens:** console, devices and projects were shut on 31 Jan 2024. — [Tutorials Dojo](https://tutorialsdojo.com/aws-deeplens/); [hidekazu-konishi retired-services timeline](https://hidekazu-konishi.com/entry/aws_retired_services_history_and_timeline.html) (search-indexed)
  - **DeepComposer:** became inaccessible on 17 Sep 2025 (announced 17 Sep 2024). — [SummitRoute list](https://github.com/SummitRoute/aws_breaking_changes/blob/main/README.md)
  - **AWS RoboMaker:** the robot-simulation service that DeepRacer training used. Support ended on 10 Sep 2025; it was closed to new customers earlier, and AWS pointed users to AWS Batch. — [AWS RoboMaker docs](https://docs.aws.amazon.com/robomaker/latest/dg/chapter-endpoints-quotas.html) (search-indexed). Trade press headline: "AWS RoboMaker shuts down after failing to gain traction." — [The Robot Report](https://www.therobotreport.com/aws-robomaker-shuts-down-after-failing-to-gain-traction/)
  - DeepRacer's link to RoboMaker: community log tools parse logs from "AWS RoboMaker (SIM_TRACE_LOG data) and Amazon SageMaker (policy training data)." — [TheRayG/deepracer-log-analysis](https://github.com/TheRayG/deepracer-log-analysis) (search-indexed)

#### Design surface exposed to users
- **Reward function:** a Python function that receives a `params` dict with **23 inputs**:
  - **Track-relation flags:** `all_wheels_on_track`, `is_offtrack`, `is_reversed`, `is_crashed`, `is_left_of_center`.
  - **Pose and kinematics:** `x`, `y`, `heading` (−180..180°), `speed` (0..5 m/s), `steering_angle` (−30..30°).
  - **Track geometry:** `distance_from_center`, `track_width`, `track_length`, `waypoints` (ordered centerline (x,y) points), `closest_waypoints`.
  - **Episode progress:** `progress` (0–100%), `steps`.
  - **Objects / other cars:** `closest_objects`, `objects_distance`, `objects_heading`, `objects_left_of_center`, `objects_location`, `objects_speed` (0..12 m/s).
  - Source: [AWS DeepRacer Developer Guide (archived on GitHub)](https://github.com/awsdocs/aws-deepracer-developer-guide/blob/master/doc_source/deepracer-reward-function-input.md)
- **Hyperparameters in the console (dev guide archived June 2023):**
  - Gradient-descent batch size; the example raises 32 to 64 "for more stable and smooth updates".
  - Number of epochs.
  - Learning rate.
  - Entropy (amount of exploration).
  - Discount factor: 0.99 / 0.999 / 0.9999 recommended. 0.9 looks about 10 steps ahead; 0.999 about 1,000.
  - Loss type: Huber or MSE.
  - Number of experience episodes between policy updates: 10 / 20 / 40 recommended.
  - Source: [AWS DeepRacer Developer Guide, train & evaluate (archived)](https://github.com/awsdocs/aws-deepracer-developer-guide/blob/master/doc_source/deepracer-console-train-evaluate-models.md)
- **Action space and algorithms:**
  - Discrete: m speeds × n steering angles, generated from a max speed (vmax) and max steering angle (|smax|). — [same archived guide](https://github.com/awsdocs/aws-deepracer-developer-guide/blob/master/doc_source/deepracer-console-train-evaluate-models.md)
  - Later, AWS added **SAC** and **continuous action spaces** (ranges instead of a fixed list). SAC in the console can only be used with a continuous action space. — [AWS ML Blog: SAC with continuous action spaces](https://aws.amazon.com/blogs/machine-learning/using-the-aws-deepracer-new-soft-actor-critic-algorithm-with-continuous-action-spaces) (search-indexed)
  - PPO works with both discrete and continuous spaces. SAC is off-policy, and its alpha hyperparameter sets the entropy weight; 0.5 is suggested as a starting value. — [AWS DeepRacer dev guide, training algorithms](https://docs.aws.amazon.com/ja_jp/deepracer/latest/developerguide/deepracer-how-it-works-reinforcement-learning-algorithm.html) (search-indexed)
  - An independent 2024 study found that SAC/continuous needed more data and was less stable than PPO on DeepRacer. — [MDPI *Information* 15(2):113, 2024](https://mdpi.com/2078-2489/15/2/113) (search-indexed)
- **Training guidance in the docs:**
  - A model has converged when progress per episode keeps reaching 100% and the reward levels off; otherwise clone it and retrain. Avoid overtraining. — [archived dev guide](https://github.com/awsdocs/aws-deepracer-developer-guide/blob/master/doc_source/deepracer-console-train-evaluate-models.md)
  - Clone the model and continue with a lower learning rate. Do not change the action space when cloning, because the network's inputs and outputs are fixed. — [AWS ML Blog, 13 Oct 2020](https://aws.amazon.com/blogs/machine-learning/optimizing-the-cost-of-training-aws-deepracer-reinforcement-learning-models)
- **Sensors and race types:**
  - Original car: a single monocular camera. — [arXiv](https://arxiv.org/abs/1911.01562)
  - Evo/Sensor Kit: stereo cameras plus LiDAR, enabling object-avoidance and head-to-head race formats alongside time trials. — [AWS What's New, Jul 2020](https://aws.amazon.com/about-aws/whats-new/2020/07/aws-deepracer-evo-and-sensor-kit-now-available-for-purchase); [AWS ML Blog: Evo coming soon](https://aws.amazon.com/blogs/machine-learning/aws-deepracer-evo-is-coming-soon-enabling-developers-to-race-their-object-avoidance-and-head-to-head-models-in-exciting-new-racing-formats) (search-indexed)
- **Simulator vs. real car (community expert, Nov 2024):**
  - Network input is 160×120 8-bit grayscale.
  - The simulator captures images at 15 fps; the real car at 30 fps.
  - Virtual car speed is 0.5–4.0 m/s; the unmodified physical car manages about 2 m/s.
  - The simulated car has no suspension, Ackermann steering or differentials.
  - Advanced users tuned the Gazebo PID values and tire friction (mu/mu2) in the community stack.
  - Source: [Ludvigsen, "DeepRacer: How to master physical racing?", 19 Nov 2024](https://builder.aws.com/content/2oOaFLo4iS3nFmrOKxiZXkKzf6x/deepracer-how-to-master-physical-racing)
- **Validation and quotas in DeepRacer on AWS:**
  - Imports go through a workflow that validates the reward function and the model. — [AWS Solutions page](https://docs.aws.amazon.com/solutions/deepracer-on-aws/)
  - Admins can set basic quotas on training/evaluation time and number of models. — [Ludvigsen, Jan 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)

#### Cost and training time for users
- **Managed-console pricing (while it existed):**
  - $3.50 per hour of training or evaluation; storage $0.023/GB-month.
  - AWS's examples: 2 h of training plus a short evaluation = $7.29; 8 h ≈ $29.
  - Community races were free.
  - The Free Tier applied once per AWS account in "multi-user mode."
  - Source: [AWS DeepRacer pricing page](https://aws.amazon.com/deepracer/pricing/) (search-indexed; these prices are no longer shown on the live page)
  - Secondary sources disagree on Free-Tier hours (7 vs. 10). — e.g. [Medium, 2020](https://medium.com/@IVaibhavMalpani/getting-started-with-deepracer-2020-edition-a7896dd07c48) (search-indexed)
- **Temporary price cut:** for re:Invent 2020, 1–31 Dec 2020, AWS cut the price "by over 70% (from $3.50 to $1 per hour)." — [AWS ML Blog, 1 Dec 2020](https://aws.amazon.com/blogs/machine-learning/whats-around-the-turn-in-2021-aws-deepracer-league-announces-new-divisions-rewards-and-community-leagues)
- **AWS's own time guidance (13 Oct 2020):**
  - A simple model can be trained in "just a couple of hours."
  - Use runs of about 15 minutes to sanity-check a new reward function.
  - "more isn't always better"; set an AWS Budgets alert.
  - Source: [AWS ML Blog](https://aws.amazon.com/blogs/machine-learning/optimizing-the-cost-of-training-aws-deepracer-reinforcement-learning-models)
- **What competitive hobbyists actually spent:**
  - Niklas Westerstråhle (post dated 2 Jan 2023, about Q4 2022) spent about $500/month on the console: "can't keep putting 500 USD a month into this hobby"; "3.5USD/hour does rack up costs."
  - One of his models trained for 3–5 days in total, in 12–18 h runs.
  - Source: [dev.to](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - Makit (4 Jun 2023): "The issue with DeepRacer is the cost, it involves a lot of trial and error." — [dev.to / AWS Community Builders](https://dev.to/aws-builders/exploring-aws-deepracer-i-spent-the-money-so-you-didnt-have-to-part-1-g69)
- **Cheaper community routes:**
  - DeepRacer for Cloud (DRfC) runs the same training stack on EC2, other clouds or a local GPU. — [GitHub larsll/deepracer-for-cloud](https://github.com/larsll/deepracer-for-cloud)
  - The "deepracer-on-the-spot" wrapper claimed a g4dn.2xlarge Spot instance at about $0.22/h running 4 workers, versus $3.50/h for 1 worker in the console. This is the project's own, likely dated, claim. — [M. Kreder, dev.to](https://dev.to/mkreder/train-deepracer-models-on-ec2-spot-instances-4ndm) (search-indexed)
  - An AWS China blog claimed EC2-based training cuts DeepRacer costs by more than 92%. — [AWS China blog](https://aws.amazon.com/cn/blogs/china/use-amazon-ec2-to-further-reduce-the-cost-of-deepracer-training) (search-indexed)
  - Downsides: "Spot instances kept dying," and new AWS accounts start with a quota of 0 for the needed instance types. — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
- **DeepRacer on AWS cost (Jan 2026):**
  - Training on SageMaker ml.c5.4xlarge, about $0.83/h in us-east-1, CPU only.
  - Jobs take "5+ minutes to start"; an evaluation with 1 minute of driving can take up to 10 minutes.
  - Source: [Ludvigsen, 27 Jan 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)
- **DeepRacer on AWS cost (AWS docs, Nov 2026):**
  - Default instance ml.c7i.4xlarge at $0.714 per instance-hour.
  - Assumptions: 25 users × 3 models × 1.5 h training, plus 3 × 20-min evaluations per model and 3 × 20-min race submissions per user.
  - Results: 25 users = $192.70/month ($7.71/user); 100 users = $649.58 ($6.50/user); 250 users = $1,563.34 ($6.25/user).
  - AWS WAF adds a fixed $25/month even when the deployment is idle.
  - Live races cost $0.87 (25 participants, ~103 min) to $15.76 (250 participants, ~1,003 min).
  - Source: [AWS docs: DeepRacer on AWS cost](https://docs.aws.amazon.com/solutions/latest/deepracer-on-aws/cost.html)

#### League formats, prizes and champions by year

| Year | Format and prizes | Champion / podium | Source |
|---|---|---|---|
| 2018 | Inaugural re:Invent race. Rick Fish: "As someone who has never worked with reinforcement learning before, I wasn't expecting to qualify for the finals at all." | Rick Fish | [Amazon press release](https://press.aboutamazon.com/news-releases/news-release-details/aws-announces-deepracer-league-drl) |
| 2019 | Summit Circuit plus Virtual Circuit. Championship Cup held 5 Dec 2019: knockout 64 → 16 → 3 finalists; each finalist got a 90-second solo run and the fastest lap counted. | 1. Sola (Hatsuka Takishita, DNP, Japan) 10.236 s; 2. Fumiaki Ono (Japan) 11.065 s; 3. Roger (Yongjia Zhu, NCTU-CGI, Taiwan) 12.156 s | [Classmethod event report (Japanese)](https://dev.classmethod.jp/articles/aws-deepracer-league-championship-cup-2019/) |
| 2020 | All-virtual because of COVID. Virtual Circuit plus 14 AWS Summit Online events. Knockouts from 100+ → 32 head-to-head → 8-car Grand Prix final streamed at re:Invent. Prize: $10,000 AWS credits plus an F1 Grand Prix trip. | Po-Chun Hsu (Taiwan; NCTU-CGI), who won after a rival crashed near the finish line | [AWS ML Blog, 15 Dec 2020](https://aws.amazon.com/blogs/machine-learning/aws-deepracer-league-announces-2020-championship-cup-winner-po-chun-hsu-of-taiwan); [Inside.com.tw](https://www.inside.com.tw/article/21962-aws-deepracer-league-announces-2020-championship-cup-winner-po-chun-hsu-of-taiwan) |
| 2021 | Skill divisions from March 2021: everyone starts in **Open**; the top 10% of each monthly time trial is promoted to **Pro**. Open rewards participation (car customizations); Pro wins merchandise and Evo cars; Pro monthly winners qualify for the Cup. Cup prizes: re:Invent trip, $10,000 ML-education scholarship, F1 experience. New **community leagues** let organizers set up whole seasons, qualification rounds and bracket elimination. | Championship held online; a community blog names "Sairam" as champion (not confirmed by AWS) | [AWS ML Blog, 1 Dec 2020](https://aws.amazon.com/blogs/machine-learning/whats-around-the-turn-in-2021-aws-deepracer-league-announces-new-divisions-rewards-and-community-leagues); [community blog](https://dwm68qg6s59ik.cloudfront.net/?p=1182) (search-indexed) |
| 2022 | Top 50 racers from the Summit and Virtual circuits (Mar–Nov) went to re:Invent 2022 to race for a $20,000 cash purse on the new "Championship Speedway". | Three NYCU (Taiwan) CGI-Lab classmates (施囿維, 李頤, 李政毅) swept the top 3 (Taiwanese press, 1 Dec 2022); order of finish not confirmed | [AWS video description via sebae.net](https://www.sebae.net/videos/the-2022-aws-deepracer-league-championship-cup-final/); [yam.com, 1 Dec 2022](https://n.yam.com/Article/20221201238131) |
| 2023 | Regional finalist quotas (8 per region). The regional split was controversial among racers. | Champion FiatLux (Youssef Addioui); Open winner PolishThunder (Daryl Jezierski); 3rd Jerec (Daniel Morgan); global points leader rosscomp1 (Ross Williams) | [AWS ML Blog, 28 Feb 2025](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/); [M. Kreder, 31 Oct 2024](https://builder.aws.com/content/2oDYqfpwTcAmoIDGwRRheU5QtW4/what-a-ride-the-deepracer-league-is-ending-but-was-an-amazing-journey) |
| 2024 (final) | Virtual qualifiers Mar–Oct, run in "heats" of two monthly races across 6 regions, 4 finalist spots per region (24). Wildcard last-chance race at re:Invent on 2 Dec 2024 (6 spots from 20 racers). Final rounds were physical: two 2-minute sprints, then a bracket of 8 (double elimination), then a winner-take-all time trial among 3 (~6 min of racing). Track: Forever Raceway, 76 cm wide (~30% narrower than before). Purse $50,000, with $25,000 to the winner. Monthly regional prizes: $99 gift cards for the top 50 per region, $250 for the top 3, and $30 AWS credits for the first 2,000 eligible racers each month. | 1. SimonHill (Simon Hill, a first-time competitor); 2. PolishThunder; 3. AIDeepRacer (Nathan Liang) | [AWS ML Blog, 29 Aug 2024](https://aws.amazon.com/blogs/machine-learning/celebrating-the-final-aws-deepracer-league-championship-and-road-ahead); [AWS ML Blog, 28 Feb 2025](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/) |

- **2024 inconsistencies and context:**
  - The AWS recap says "32" finalists, but its own breakdown adds up to 24 + 6 = 30. — [AWS ML Blog, 28 Feb 2025](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/)
  - Qualification in 2024 was all-virtual, so the physical final was expected to be hard for racers. — [Ludvigsen, 19 Nov 2024](https://builder.aws.com/content/2oOaFLo4iS3nFmrOKxiZXkKzf6x/deepracer-how-to-master-physical-racing)
  - The 2024 virtual competition ended on 30 Oct 2024. — [Kreder](https://builder.aws.com/content/2oDYqfpwTcAmoIDGwRRheU5QtW4/what-a-ride-the-deepracer-league-is-ending-but-was-an-amazing-journey)
- **Corporate internal leagues** existed before 2021 at Capital One, JPMorgan Chase, Accenture and Moody's. — [AWS ML Blog, 1 Dec 2020](https://aws.amazon.com/blogs/machine-learning/whats-around-the-turn-in-2021-aws-deepracer-league-announces-new-divisions-rewards-and-community-leagues)

#### Participation numbers (with dates)
- **Cumulative:** "over 560,000 participants from more than 150 countries over six years," across six regions. — [AWS, 29 Aug 2024](https://aws.amazon.com/blogs/machine-learning/celebrating-the-final-aws-deepracer-league-championship-and-road-ahead); repeated in [AWS, 28 Feb 2025](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/)
- **2019:** the Championship Cup knockout started with 64 qualified racers. — [Classmethod](https://dev.classmethod.jp/articles/aws-deepracer-league-championship-cup-2019/)
- **2020:** "tens of thousands of developers" raced in the Virtual Circuit. — [AWS, 15 Dec 2020](https://aws.amazon.com/blogs/machine-learning/aws-deepracer-league-announces-2020-championship-cup-winner-po-chun-hsu-of-taiwan)
- **2022:**
  - The October 2022 Open race had 3,940 models on its leaderboard. — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - Taiwanese press said the NYCU podium beat "150,000 competitors worldwide" (secondary). The search summary did not say which of these two articles carries the figure. — [bnext.com.tw](https://www.bnext.com.tw/article/73034/aws-reinvent-deepracer); [yam.com, 1 Dec 2022](https://n.yam.com/Article/20221201238131) (search-indexed)
- **2024:**
  - "Tens of thousands of builders used AWS DeepRacer programs within their organizations in 2024." — [AWS, 29 Aug 2024](https://aws.amazon.com/blogs/machine-learning/celebrating-the-final-aws-deepracer-league-championship-and-road-ahead)
  - The recap cites "4,400 JP Morgan Chase participants in 2024" and "over 829 participants in the 2024 League." The scope of the 829 figure is unclear and it looks low. — [AWS, 28 Feb 2025](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/)
- **Student pipeline (announced 1 Dec 2021, re:Invent 2021):** AWS AI & ML Scholarship with Intel and Udacity, offering 2,000 Nanodegree scholarships to students from underrepresented and underserved communities, run through the free DeepRacer Student service. — [Amazon press release, Dec 2021](https://press.aboutamazon.com/2021/12/aws-announces-two-new-initiatives-that-make-machine-learning-more-accessible) (search-indexed)
  - Qualifying required completing modules and quizzes plus lap times in the top 20th percentile of participants. — [Amazon press release, Dec 2021](https://press.aboutamazon.com/2021/12/aws-announces-two-new-initiatives-that-make-machine-learning-more-accessible) (search-indexed)
  - AWS's guide also describes a prequalification lap of under two minutes in any single race. — [AWS DeepRacer Student guide](https://docs.aws.amazon.com/deepracer/latest/student-userguide/what-is-scholarship.html) (search-indexed)
  - Launch coverage promised "dozens of hours" of free training. Later secondary material describes 20 hours of ML learning resources plus 10 hours/month of free training compute. The exact page carrying the 10 h/month figure was not verified; KDnuggets is a likely candidate. — [KDnuggets, Sep 2022](https://www.kdnuggets.com/2022/09/aws-ai-ml-scholarship-program-overview.html) (search-indexed)
- **Use after the shutdown (2026):**
  - Spain's AWS Futuro IA programme (Academia de Inventores, with Gobierno de Aragón) is running the country's "first National Student Championship" on DeepRacer on AWS, where "thousands of students" train RL models through virtual qualifiers toward a live final.
  - Brazilian fintech Topaz ran it with FATEC university for 160+ students.
  - Source: [AWS Solutions page, customer stories](https://docs.aws.amazon.com/solutions/deepracer-on-aws/)

#### Community projects
- **DeepRacer for Cloud (DRfC):** community-maintained training stack. Typical setup: clone the repo, run `prepare.sh`, reboot, then run `init.sh`. — [GitHub larsll/deepracer-for-cloud](https://github.com/larsll/deepracer-for-cloud) (search-indexed). Community Docker images are published under [awsdeepracercommunity on Docker Hub](https://hub.docker.com/u/awsdeepracercommunity).
- **Log analysis:**
  - `deepracer-analysis` Jupyter notebooks (contact: Tomasz Ptak). — [GitHub aws-deepracer-community/deepracer-analysis](https://github.com/aws-deepracer-community/deepracer-analysis) (search-indexed)
  - Ray Goh's `deepracer-log-analysis` (for console logs after Aug 2020). — [GitHub TheRayG](https://github.com/TheRayG/deepracer-log-analysis)
  - Both the notebooks and `deepracer-utils` have been updated for DeepRacer on AWS. — [AWS Builder Center, "Analyzing your training logs – 2026 edition"](https://builder.aws.com/content/3BGmDaIvBu6jf4bVR2aq3IiTCxC/deepracer-on-aws-analyzing-your-training-logs-2026-edition) (search-indexed)
- **Chat community:** "after five years of hosting our community on Slack, the AWS Machine Learning Community is moving to Discord" (join.deepracing.io). A dedicated `#dr-training-log-analysis` channel existed. — [community blog, J. Lugtenburg](https://dwm68qg6s59ik.cloudfront.net/author/jlugtenburg) (search-indexed)
- **Grassroots events:** for example, local races at UADE university and the nerdear.la conference in Argentina (2023–2024). — [Kreder](https://builder.aws.com/content/2oDYqfpwTcAmoIDGwRRheU5QtW4/what-a-ride-the-deepracer-league-is-ending-but-was-an-amazing-journey)
- **DeepRacer Event Manager (DREM):** the community's top requested integration with DeepRacer on AWS, along with GPU and multi-worker training. — [Ludvigsen, Jan 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)

#### What users found fun vs. frustrating
- **Fun and motivating:**
  - "every day for four years, I had to try a new model, see what worked and what didn't." (Kreder started in 2020 with no ML experience and became a 2023 finalist.) — [Kreder, 31 Oct 2024](https://builder.aws.com/content/2oDYqfpwTcAmoIDGwRRheU5QtW4/what-a-ride-the-deepracer-league-is-ending-but-was-an-amazing-journey)
  - "a bittersweet moment for me and many other racers who made DeepRacer their primary hobby." — [Kreder](https://builder.aws.com/content/2oDYqfpwTcAmoIDGwRRheU5QtW4/what-a-ride-the-deepracer-league-is-ending-but-was-an-amazing-journey)
  - Experimenting with reward functions and racing-line calculations was "lots of fun." — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - Low-experience newcomers could win: Rick Fish (2018), and SimonHill as a first-time competitor (2024). — [press release](https://press.aboutamazon.com/news-releases/news-release-details/aws-announces-deepracer-league-drl); [AWS, Feb 2025](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/)
- **Frustrations:**
  - **Cost and trial-and-error:** see the cost section above.
  - **Opaque results:** "I don't know how I should analyse logs, and what those would tell me." — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - **Training that never converges:** a championship model "mostly kept turning right and never completed a lap." — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - **Unclear failure modes:** a 4 m/s model "struggled to get more than 5k reward and wasn't managing to finish a lap"; too high a top speed means the car "spin[s] out a lot." — [Makit](https://dev.to/aws-builders/exploring-aws-deepracer-i-spent-the-money-so-you-didnt-have-to-part-1-g69)
  - **Leaderboard noise:** the same model timed differently between runs, and some racers automated repeated submissions. — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - **Rule changes:** the 2023 regional finalist split felt "unfair." — [Kreder](https://builder.aws.com/content/2oDYqfpwTcAmoIDGwRRheU5QtW4/what-a-ride-the-deepracer-league-is-ending-but-was-an-amazing-journey)
  - **Access friction:** under the old service, "every racer needed AWS Console access." — [Ludvigsen, Jan 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)
- **Sim-to-real gap:**
  - At re:Invent 2022 a racer's models stopped mid-track on the real Championship track and would "just not move." — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - Causes listed by a community expert:
    - Visual noise from light, reflections and spectators.
    - Camera roll and pitch in fast corners.
    - Motion blur that makes the dashed centerline look solid.
    - Steering that "pulls left or right" even when the model wants to go straight.
    - Different latency and physics versions between simulator and car.
    - A 15 vs. 30 fps frame-rate mismatch.
    - Source: [Ludvigsen, 19 Nov 2024](https://builder.aws.com/content/2oOaFLo4iS3nFmrOKxiZXkKzf6x/deepracer-how-to-master-physical-racing)
  - A common question in guides: why a car is perfect in simulation but "can't even navigate a single turn in the real world." — [Towards Data Science sim2real guide](https://towardsdatascience.com/aws-deepracer-a-practical-guide-to-reducing-the-sim2real-gap-part-1-580fb1244229/) (search-indexed)
- **Gaps in the 2026 self-hosted replacement:**
  - Missing: a virtual-league leaderboard, country/region affiliation, live racing, and watching other racers' race videos.
  - Registration is stuck on "Invite only."
  - "Racing is dull if you can't see how others are performing."
  - Source: [Ludvigsen, 27 Jan 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)

#### What AWS did next (2024–2026)
- **AWS LLM League:** debuted at re:Invent 2024 as the successor to DeepRacer racing.
  - Participants fine-tuned LLMs with SageMaker JumpStart; it was designed so people without data-science experience could compete.
  - Over 200 participants; the top 5 competed in a live final, won by a participant named "Ray."
  - Sources: [AWS ML Blog, "Racing beyond DeepRacer: Debut of the AWS LLM League"](https://aws.amazon.com/blogs/machine-learning/racing-beyond-deepracer-debut-of-the-aws-llm-league); [aws-news mirror, 11 Apr 2025](https://aws-news.com/article/2025-04-11-racing-beyond-deepracer-debut-of-the-aws-llm-league) (search-indexed)
- **AWS AI League:** introduced in July 2025. — [AWS What's New, 2025/07](https://aws.amazon.com/about-aws/whats-new/2025/07/introducing-aws-ai-league) (search-indexed)
  - Launch press release (Aug 2025): $25,000 championship prize pool plus up to $2M in AWS credits. — [Amazon press release](https://press.aboutamazon.com/aws/2025/8/aws-launches-aws-ai-league-to-advance-ai-innovation) (search-indexed)
  - Two challenges:
    - **Agentic:** agents built with Bedrock AgentCore navigate a maze-like grid to reach a treasure chest. Judging covers time, accuracy, planning and token efficiency.
    - **Model customization:** participants fine-tune models in SageMaker Studio and are scored by an automated judge against a reference model.
  - re:Invent 2025 winners: 1. Hemanth Vediyera (Cisco); 2. Ross Williams (Aqfer); 3. Deepesh Khanna (Capital One).
  - **2026 prize pool doubles to $50,000**, with tracks for different skill levels.
  - Source: [AWS ML Blog, 23 Dec 2025](https://aws.amazon.com/blogs/machine-learning/aws-ai-league-model-customization-and-agentic-showdown/)
  - A Builder Center post gives a conflicting prize split ($15k / $7.5k / $2.5k). — [AWS Builder Center, AI League 2025 finals](https://builder.aws.com/content/36KAiofgazTuOH4StPlyIXpczJV/aws-ai-league-2025-finals) (search-indexed)
  - The 2026 season includes AWS Summit events such as NYC 2026. — [AWS Builder Center](https://builder.aws.com/content/3HQsYsIr0JJ9V6rAy2ptu5p2xac/aws-ai-league-2026-nyc-summit-a-winning-walkthrough) (search-indexed)

### Inferences
- **Why DeepRacer ended:** AWS never said why. The pattern points to a corporate strategy shift plus the cost of maintaining a bespoke managed service:
  - Every sibling "learn ML with a gadget" product was retired between 2024 and 2025 (DeepLens Jan 2024, DeepComposer Sep 2025).
  - Its simulation backend RoboMaker was retired in Sep 2025.
  - The same gamified-competition format was immediately redirected to generative AI: LLM League (Dec 2024), then AI League (2025–2026, with a doubled 2026 purse).
  - The league itself did not fail for lack of interest: 560k cumulative participants, and corporate leagues of thousands (JPMC 4,400 in 2024).
- **The design surface was small but deep.**
  - About 23 state variables, a few action-space knobs, PPO/SAC and about 7 hyperparameters were enough to sustain a years-long expert meta-game: racing lines computed from waypoints, speed/steering trade-offs, clone-and-retrain workflows.
  - For the game, a typed reward-function editor with exactly this kind of parameter dictionary, plus presets, maps directly to what DeepRacer proved people would engage with.
- **Biggest barriers came from the cloud model, not from RL itself:**
  - A per-hour bill (up to ~$500/month for serious hobbyists).
  - Waits measured in hours (plus 5–10 minutes of job-start overhead after 2026).
  - Account and quota friction.
  - A local-compute game removes the first and third of these entirely, and shortens the second if the simulation is lightweight.
- **Opacity was a top pain point:** the community had to build Jupyter log-analysis tooling. A game should ship that analysis as built-in UI: reward per step, action histograms, track heatmaps, and replays of failure moments.
- **League structures that worked:**
  - Monthly races on new tracks.
  - Open → Pro promotion based on the top 10%.
  - Regional quotas (engaging, but they generated fairness complaints).
  - Physical live finals.
  - Low-cost rewards for participation (car skins, merchandise, credits).
  - Organizer-run community and corporate leagues.
  - Removing visibility (no race videos, no global leaderboard in the 2026 replacement) visibly reduced the fun.
- **Structured team learning produced repeat expertise.** One university lab (NCTU/NYCU CGI Lab, Taiwan) shows up on the podium in 2019 (3rd), 2020 (champion) and 2022 (podium sweep), per the sources in the table above. Lab or club-style group practice appears to compound skill, which suggests team and club features (shared models, team leagues) may matter for the game.
- **Sim-to-real is not an issue for a pure game,** but its lessons (lighting and visual noise, domain randomization, observation-frequency mismatch) can be turned into optional "hard mode" mechanics or teaching moments about generalization.

### Gaps
- No official AWS statement explains why the League and service ended. The reason is inferred above.
- Primary-source annual participation totals for 2019, 2021, 2022 and 2023 were not found.
- Official first-place names for 2021 and 2022 were not confirmed: 2021 "Sairam" comes from a community blog; 2022 is known only as an NYCU podium sweep.
- The console's neural-network options (3-layer vs. 5-layer CNN), stop-condition limits (maximum training time) and the exact Free-Tier hours were not confirmed in fetched sources. Secondary sources conflict on the Free Tier (7 vs. 10 hours).
- The scope of the "over 829 participants in the 2024 League" figure is unclear.
- The date the physical car stopped being sold was not found. The open-sourcing of the device software was covered by [InfoQ in May 2021](https://www.infoq.com/news/2021/05/amazon-deepracer-open-source) (seen as a search result only, not read).
- It is unknown whether AI League 2025 runner-up "Ross Williams" is the same person as DeepRacer's 2023 points leader "rosscomp1 (Ross Williams)". It is plausible but unverified.

---

## 2. Other racing / robotics analogs (Donkey Car, F1TENTH, GT Sophy, Trackmania RL, TORCS/Speed Dreams, Gymnasium CarRacing)

### Takeaway
The high-profile "AI learns to drive" inspirations are:
- **Sony's GT Sophy:** Nature cover Feb 2022; playable in Gran Turismo 7 since Feb 2023; GT Sophy 3.0 in Dec 2025.
- **Trackmania RL:**
  - Linesight beat 10 of 12 official-campaign world records.
  - YouTuber Yosh's multi-year project has a video with a reported 9M+ views.
  - TMRL is an open-source framework.

Open-source and academic hardware leagues survived without corporate backing: Donkey Car (with a virtual race league) and F1TENTH (32 university courses and 18 international competitions by 2024). TORCS-based championships (2008 to the 2010s) and Gymnasium CarRacing are the classic research and benchmark settings.

Across all of them, reward design is where things go wrong, and that is visible and entertaining:
- GT Sophy learned to deliberately crash into opponents.
- Yosh's car learned to smash into walls for short-term reward.

### Cited Findings

#### Gran Turismo Sophy (Sony AI, Polyphony Digital, SIE)
- **Timeline** (all from [Sony AI blog, "Gran Turismo Sophy: five years on…", 1 Jul 2026](https://ai.sony/blog/gran-turismo-sophy-five-years-on-from-nature-cover-to-open-frontier)):
  - Research began around 2016.
  - The Dart distributed training system came online in Jan 2021.
  - **Race Together, Jul 2021:** humans won the points championship 86–70.
  - **Oct 2021 rematch:** GT Sophy won the team competition 104–52.
  - **Nature cover, 10 Feb 2022.**
  - **Feb 2023:** a time-limited "Race Together" mode in GT7 on PS5 on 4 circuits.
  - **Nov 2023:** GT Sophy 2.0 became a permanent GT7 feature in Spec II, covering 340+ cars on 9 tracks.
  - **Mar 2025:** GT Sophy 2.1 in Custom Race mode, with 19 track options and tuning controls.
  - **Dec 2025:** GT Sophy 3.0 shipped with the paid Power Pack DLC ($29.99) and the free Spec III update (Patch 1.65).
  - It now covers 500+ cars, including dirt and snow surfaces.
- **Training setup:**
  - Algorithm: Quantile Regression Soft Actor-Critic (QR-SAC), learning from experience rather than human demonstrations.
  - More than 1,000 PS4 consoles accessed through the Dart system.
  - "Multi-table experience replay" partitions the buffer by scenario.
  - The reward balances progress, collision avoidance, steering smoothness and racing etiquette.
  - Source: [Sony AI blog, 2026](https://ai.sony/blog/gran-turismo-sophy-five-years-on-from-nature-cover-to-open-frontier)
- **Etiquette and fun design lessons** ([Sony AI blog, 2026](https://ai.sony/blog/gran-turismo-sophy-five-years-on-from-nature-cover-to-open-frontier)):
  - Internal tests showed the agent crashing into opponents on purpose and blocking aggressively. The team redesigned the reward and retrained within a week.
  - "just how thin the line is between an agent that wins at all costs and one that races competitively."
  - Pete Wurman: "GT Sophy is the first real AI that we could call a good sport."
  - For 2.1, the goal was "to provide players with an achievable, fun racing experience."
  - Stated future goal: Sophy "at different performance levels that are personalized to and can challenge each individual player."
- **Spec II details:** GT Sophy 2.0 (Patch 1.40) works on PS5 only. At launch it covered 9 tracks. — [Engadget](https://www.engadget.com/sony-gt-sophy-racing-ai-gran-turismo-7-ps5-130057992.html); [GTPlanet, 14 Dec 2023](https://www.gtplanet.net/how-sophy-2-0-is-different-20231214/) (search-indexed)

#### Trackmania RL (Linesight, Yosh, TMRL)
- **Linesight:**
  - By pb4 and Agade; targets Trackmania Nations Forever.
  - Reports the AI beat "ten out of twelve prestigious world records in the official Trackmania campaign."
  - All its runs are tool-assisted and must not be submitted to official leaderboards.
  - The documentation (v3.0.1, © 2024) references an IQN network.
  - Source: [Linesight documentation](https://linesight-rl.github.io/linesight/build/html)
- **Yosh's long-running project:**
  - Framed as a 3-year effort to make an AI surpass his own 17 years of Trackmania experience. — [PC Gamer](https://www.pcgamer.com/one-mans-years-long-quest-to-train-an-unbeatable-trackmania-ai-may-have-finally-crossed-the-line)
  - The bot first learned to smash into walls for short-term reward, then improved.
  - Yosh spawned it at random points on the map to avoid overfitting to the first turns.
  - Harder tracks and braking were added later.
  - Source: [The Drive](https://www.thedrive.com/news/this-ai-driven-trackmania-bot-cant-be-beat)
  - Dexerto reported his RL bot produced an A01 run 0.04 s faster than any human. — [Dexerto](https://jamtest.dexerto.com/gaming/youtuber-uses-ai-to-shatter-trackmanias-untouchable-record-3246676) (search-indexed)
  - Secondary coverage says the "A.I. learns to drive from scratch in Trackmania" video passed 9 million views, with the AI beating him after about 35 hours of training. — [AIPressRoom](https://aipressroom.beehiiv.com/p/a-i-learns-to-drive-from-scratch-in-trackmania) (search-indexed; secondary, figures unverified)
- **Earlier Trackmania work (Jan 2021):** a genetic algorithm that kept the AIs covering the most distance in 13 s. It reached 23.48 s on a test track vs. 19.63 s for a skilled human. — [Hackaday, 17 Jan 2021](https://hackaday.com/2021/01/17/ai-learns-to-drive-trackmania)
- **TMRL:** an open-source framework that trains self-driving AIs in real video games "with no insider access." It uses Soft Actor-Critic, and the car "explores the world for a few hours (up to a few days)." — [PyPI tmrl](https://pypi.org/project/tmrl/0.1.0/) (search-indexed)

#### Donkey Car
- An open-source self-driving platform for RC cars written in Python, "used in high schools and universities."
- It includes a simulator so people can experiment before building hardware, and races at DIY Robocars events.
- Source: [Donkey Car docs](https://docs.donkeycar.com/) (search-indexed)
- **Virtual Race League:**
  - Scheduled by Chris Anderson and the maintainers, open to competitors worldwide.
  - The simulator is built on SDSandbox (Unity) with NVIDIA PhysX vehicle physics.
  - The race server only runs for test events and race day; coordination happens in the Discord `#virtual-racing-league` channel.
  - Source: [Donkey Car docs: Virtual Race League](https://docs.donkeycar.com/guide/deep_learning/virtual_race_league/)
- The project is MIT-licensed. — [ecosyste.ms listing](https://awesome.ecosyste.ms/projects/github.com%2Fautorope%2Fdonkeycar) (search-indexed)

#### F1TENTH
- Started at Penn Engineering in 2016.
- A 2024 U.S. DOT final report (lead: Rahul Mangharam) says adopters include CMU, UCSD, UVA, TU Munich, TU Wien, ETH Zurich, EPFL and others.
- The same report cites 32 university courses, "18 international autonomous racing competitions with 100+ participants each," and 53+ papers and 18 theses built on the platform.
- Source: [US DOT report PDF, 2024](https://rosap.ntl.bts.gov/view/dot/78691/dot_78691_DS1.pdf) (search-indexed)
- Four universities adopted its teaching modules for multi-year semester courses. — [arXiv 2209.11181](https://arxiv.org/abs/2209.11181v1) (search-indexed)
- TU Wien won at IROS 2021 in Prague. — [TU Wien F1TENTH](https://tuwien.at/inf/f1tenth/?p=128) (search-indexed)

#### TORCS / Speed Dreams competitions
- TORCS began in 1997 as "RCS". — [Speed Dreams history file](https://forge.a-lec.org/iceflower/speed-dreams-code/raw/commit/110efd12393d9ceb4934ca6f11a3ac696013e4e4/doc/history/history.txt) (search-indexed)
- **Simulated Car Racing:**
  - TORCS was introduced at WCCI 2008, where 5 controllers were submitted.
  - The 2009 Championship had 3 competitions at GECCO and CIG; its overview appeared in IEEE TCIAIG in June 2010 (Loiacono et al.).
  - Source: [TORCS research page](https://torcs.sourceforge.net/research/); [GIST paper, 2010](https://cilab.gist.ac.kr/hp/wp-content/uploads/publications/international_conference/2010/experience_on_running_a_small-size_simulated_car_racing_tournament_in_an_introductory_programming_course.pdf) (search-indexed)
  - The 2010 edition had 9 races in 3 stages (GECCO Portland, WCCI Barcelona, CIG Copenhagen). — [University of Granada news](https://secretariageneral.ugr.es/print/pdf/node/34949) (search-indexed)
- The 2010 GIST paper describes running a small TORCS tournament inside an introductory programming course, an early classroom use. — [GIST paper](https://cilab.gist.ac.kr/hp/wp-content/uploads/publications/international_conference/2010/experience_on_running_a_small-size_simulated_car_racing_tournament_in_an_introductory_programming_course.pdf) (title-level)

#### Gymnasium CarRacing (Box2D)
- Observation: a 96×96 RGB top-down image.
- Actions: continuous (steer −1..1, gas, brake) or 5 discrete actions.
- Reward: −0.1 per frame plus 1000/N for each new track tile (e.g., finishing in 732 frames gives 926.8 points). Leaving the playfield costs −100 and ends the episode.
- `domain_randomize` changes background and track colours.
- Versions v0 → v1 (domain randomization) → v2 (lap end = termination) → v3.
- Source: [Gymnasium docs](https://gymnasium.farama.org/environments/box2d/car_racing/)

### Inferences
- **GT Sophy is the strongest inspiration for making "etiquette" or "sportsmanship" an explicit, player-tunable reward term.** Its history (an agent that crashed into opponents until the reward was redesigned) is a ready-made tutorial story.
- **Yosh and Linesight validate the spectator loop the designer described:** watching generations fail, discovering reward hacks (wall-riding), fixing overfitting with random spawns, and eventually beating a human. Recordable, shareable replays are a core feature, not a nice-to-have.
- **Hobbyist-scale RL on consumer hardware is realistic.** TMRL runs for hours to days on real games; Linesight beat world records as a two-person open-source project. A game with a fast custom physics sim can compress this to minutes or hours.
- **Gymnasium CarRacing's reward** (a per-frame time penalty plus progress per tile) is a good default reward template and a teaching example of time-pressure vs. progress trade-offs.
- **Community and academic hardware ecosystems** (Donkey Car's MIT license with volunteer-run virtual races; F1TENTH's university consortium) outlived corporate efforts. Open formats and community ownership protect longevity.

### Gaps
- Linesight's training hardware and time, its full algorithm description, and the exact dates of its records were not confirmed. One secondary source dates them to May 2024.
- Exact view counts of Yosh's videos and the TMRL author were not verified.
- How many players have raced GT Sophy is not public. Sony only says the game is "played by millions."
- Donkey Car community size and race participation numbers were not found.
- TORCS championship editions after 2010 were not researched.

---

## 3. Bot-programming and AI competitions (CodinGame, Kaggle Simulations, Battlecode, RLBot/RLGym, MineRL, Obstacle Tower, NeurIPS, DeepTraffic)

### Takeaway
Sustained engagement came from three format families:
- **Permanent arenas with automatic matchmaking and skill leagues:** e.g., CodinGame's Wood → Bronze → Silver → Gold → Legend ladders with "boss" bots and TrueSkill ranking.
- **Time-boxed seasons with prizes and live finals:** Battlecode, 600+ teams in 2026 and a $20k+ pool; Lux AI Season 1, 1,100+ teams.
- **Mass-participation browser contests:** MIT DeepTraffic, 24,013 submissions.

In several Kaggle simulation contests the winners were rule-based bots, not RL (Halite 2020, Kore 2022). RL dominated where long training and self-play were possible (Rocket League bots Necto/Nexto reached roughly Grand Champion level).

Platform dependency is a risk: Rocket League's mandatory Easy Anti-Cheat (28 Apr 2026) restricts mods to offline play, and Nexto had already been abused for online cheating in 2023. In 2026 CodinGame rebranded as "the arena for engineering agents," where coding agents write and submit bots.

### Cited Findings

#### CodinGame (Mad Pod Racing, formerly Coders Strike Back)
- Coders Strike Back / Mad Pod Racing is CodinGame's official tutorial for bot programming. It introduces submissions, leagues and bosses. — [CodinGame help center](https://codingame.com/playgrounds/40701/help-center/coders-strike-back) (search-indexed)
- **Game format:** pods must pass checkpoints in order over 3 laps. A bot first races "the boss" to enter the Wood leagues. In each league it plays many races against other AIs, and its win rate drives its rank. — [Mad Pod Racing page](https://codingame.com/multiplayer/bot-programming/mad-pod-racing) (search-indexed)
- Ranking is TrueSkill-based; with many bots of similar strength, ranks can shift noticeably. — [CodinGame forum](https://forum.codingame.com/t/mad-pod-racing-puzzle-discussion/1833?page=18) (search-indexed)
- The original contest ran about 8 days; players coded an AI driving 2 pods. — [Postmortem of "Coders Strike Back"](https://medium.com/@jstnlef/postmortem-of-coders-strike-back-f4d642d270ca) (search-indexed)
- Code.org hosts a "Coders Strike Back" teacher guide, which signals classroom use. — [code.org PDF](https://code.org/files/coders_strikeback_teacherguide.pdf) (title-level, not read)
- **Contest scale:** Spring Challenge 2024 (Fiverr) shows 14,130 registered CodinGamers. — [CodinGame contest page](https://www.codingame.com/contests/spring-challenge-2024-fiverr) (search-indexed)
- **2026 repositioning:** CodinGame now calls itself "the arena for engineering agents."
  - Agents connect via `/llms.txt` and a CodinGame skill, supporting third-party coding agents or your own harness.
  - Through the API they can read rules, run test games, submit bots and review results.
  - The homepage shows an agent taking a Mad Pod Racing bot from Bronze to Silver.
  - Source: [codingame.com/start, fetched 18 Nov 2026](https://www.codingame.com/start)

#### Kaggle Simulations and Halite
- **Lux AI Season 1 (Kaggle, 2021):** 22,000+ submissions from 1,100+ teams in 80+ countries; a 1v1 resource-gathering game that ran until 6 Dec 2021. — [Lux AI site](https://lux-ai.netlify.app) (search-indexed)
- **Season 2:** a NeurIPS 2023 edition. — [NeurIPS 2023 competition page](https://nips.cc/virtual/2023/competition/66593). Reported $55,000 prize pool. — [Lux AI site](https://lux-ai.netlify.app) (search-indexed)
- **Season 3:** an accepted NeurIPS 2024 competition, "Multi-Agent Meta Learning at Scale." — [NeurIPS blog, 4 Jun 2024](https://blog.neurips.cc/2024/06/04/neurips-2024-competitions-announced/)
  - It added partial observability and best-of-5 series on the same randomized map.
  - A 9th-place team used imitation learning from top teams' matches with a UNet.
  - Source: [Speaker Deck write-up](https://speakerdeck.com/player/0671ff5ac7384b8ea6dc836183559c77) (search-indexed)
- **What won Kaggle simulation contests** ([nagiss, Speaker Deck, Japanese](https://speakerdeck.com/nagiss/kagglesimiyuresiyonkonpenodong-xiang), search-indexed):
  - Halite by Two Sigma (Jun–Sep 2020): top solutions mostly rule-based, one imitation-learning entry.
  - Hungry Geese (Jan–Aug 2021): the top solution used HandyRL plus MCTS (RL and imitation learning).
  - Kore 2022 (Apr–Jul 2022): top solutions rule-based.
  - ConnectX is Kaggle's only permanent simulation competition.
- **Halite (Two Sigma):**
  - Halite I (Nov 2016–Feb 2017) had about 1,500 players. — [Wikipedia](https://en.wikipedia.org/wiki/Halite_AI_Programming_Competition) (search-indexed). About 1,600 per [LittleSis](https://littlesis.org/org/399766-Halite_Artificial_Intelligence_Challenge) (search-indexed).
  - Halite II ended 29 Jan 2018. — [Two Sigma](https://www.twosigma.com/articles/halite-ii-concludes-winners-announced/) (search-indexed)
  - Halite III was a 3-month competition generating millions of games. — [Google Cloud blog](https://cloud.google.com/blog/products/ai-machine-learning/the-halite-competition-returns-to-teach-ml-enthusiasts-how-to-design-for-intelligent-machines) (search-indexed)

#### Battlecode (MIT)
- The final tournament is played "in front of a live audience at MIT," with cash prizes for top teams and a total prize pool of "over $20,000." There are also High School and MIT Newbie tournaments. — [battlecode.org/about](https://battlecode.org/about.html) (search-indexed)
- **Battlecode 2026 ("Uneasy Alliances"):** more than 600 teams worldwide. Winner: "subscribe to caterpillow"; University of Calgary placed 6th. — [University of Calgary news, 23 Feb 2026](https://ucalgary.ca/news/ucalgary-students-win-big-mits-premier-programming-competition) (search-indexed)

#### RLBot / RLGym (Rocket League)
- **RLBot:**
  - "Create and share Rocket League bots for offline play."
  - v5 is "in pre-release" (as of 18 Nov 2026).
  - Languages: Scratch, Python, Java, C#, C++, Rust, JavaScript, Go, plus RLGym for ML.
  - LAN support.
  - Source: [rlbot.org, fetched 18 Nov 2026](https://rlbot.org/)
- **Necto and Nexto:**
  - Necto V1 is "around Diamond level"; Nexto (V2) is roughly Grand Champion 1 in 1v1, 2v2 and 3v3.
  - Necto won the 2022 RLBot Championship.
  - Trained with deep RL over "several games playing at super speeds" on a custom distributed system. The project is no longer maintained.
  - Source: [GitHub Rolv-Arild/Necto](https://github.com/rolv-arild/necto) (search-indexed)
- RLGym provides an OpenAI-Gym-style interface to Rocket League. — [Lucy-SKG paper, arXiv 2305.15801](https://arxiv.org/abs/2305.15801) (search-indexed)
- **Misuse (Jan 2023):** bad actors reconfigured Nexto to cheat in online ranked play. RLBot's API itself doesn't allow online play. Psyonix ran ban waves. — [PC Gamer](https://www.pcgamer.com/uh-oh-people-are-now-using-a-machine-learning-bot-to-cheat-in-rocket-league); [PC Gamer, ban wave](https://pcgamer.com/psyonix-unleashes-banwave-against-the-rocket-league-bot-menace) (search-indexed)
- **Anti-cheat (28 Apr 2026):** Easy Anti-Cheat became mandatory for online PC play.
  - Psyonix: "When Easy Anti-Cheat is turned off, you can run mods while playing offline matches, training, LAN matches, and viewing Replays."
  - Psyonix also announced more frequent bot ban waves and a new bot-detection method.
  - Source: [Rocket League news, 28 Apr 2026](https://www.rocketleague.com/news/easy-anti-cheat-comes-to-rocket-league-on-pc-today) (search-indexed)
  - PC Gamer's headline says EAC "marks the end of the game's most popular mod." The article body was not read, so which mod is not confirmed. — [PC Gamer](https://www.pcgamer.com/games/easy-anti-cheat-arrives-in-rocket-league-and-marks-the-end-of-the-games-most-popular-mod-the-right-time-to-bring-things-to-a-close/)

#### MineRL, Obstacle Tower, NeurIPS track
- **MineRL 2019 (NeurIPS):**
  - "over 1000 registered participants with a total of 662 submissions."
  - Round 1 had 540+ submissions; 13 teams advanced to the final.
  - No team obtained a diamond.
  - Teams received $1,200 travel grants.
  - Source: [Retrospective, arXiv 2003.05012](https://arxiv.org/pdf/2003.05012) (search-indexed)
- **Unity Obstacle Tower Challenge:**
  - Ran about 6 months and closed in Aug 2019, with "close to 3,000 submitted agents."
  - The winner, Alex Nichol ("unixpickle"; spelled "Nichols" in some coverage), averaged about 19–20 floors; other winners were Compscience.org and Songbin Choi.
  - Obstacle Tower was then open-sourced under Apache 2.
  - Source: [GamesBeat](https://gamesbeat.com/unity-obstacle-tower-challenge-names-winners-after-6-month-ai-contest/); [Unity blog](https://blog.unity.com/fr/news/announcing-obstacle-tower-challenge-winners-and-open-source-release) (search-indexed)
  - The AIcrowd page lists "$25000 Prize Money" plus 3 travel grants. — [AIcrowd](https://www.aicrowd.com/challenges/unity-obstacle-tower-challenge/submissions/5993) (search-indexed)
- **MIT DeepTraffic (Lex Fridman et al.):**
  - A browser competition where students tuned a deep-RL policy network to drive through dense highway traffic.
  - 24,013 submissions, about 572.2 million network parameters optimized, about 96.6 years of total RL simulation time.
  - Paper: arXiv Jan 2018, revised Jan 2019 for the NIPS 2018 Deep RL Workshop.
  - Source: [arXiv 1801.02805](https://arxiv.org/abs/1801.02805) (search-indexed)

### Inferences
- **For long-term retention, the CodinGame model stands out:**
  - A permanent ladder.
  - "Boss" bots that gate each league.
  - TrueSkill matchmaking that runs automatically after each submission.
  - Short contests layered on top that draw 10k+ registrations.
  - A racing game could copy this: track-specific leagues, a scripted "boss" car per league, and automatic re-ranking after each newly trained model.
- **Seasonal events with live finals create peaks:** Battlecode each January at MIT; DeepRacer at re:Invent; Lux at NeurIPS. Permanent arenas keep the long tail. The two work best combined.
- **Rule-based bots often beat RL in short contests.** If the game's goal is teaching RL, scoring and challenge design should reward things RL is good at: continuous control, generalization to unseen tracks, robustness to randomization. Hand-coded heuristics should not dominate. Alternatively, allow "scripted vs. learned" as an explicit, comparable design choice.
- **DeepTraffic is direct evidence that a no-code / low-code hyperparameter-tuning interface in a browser can draw tens of thousands of submissions.** It is strongly relevant to the planned "metric/slider" mode.
- **Platform-dependency risk is real:**
  - RLBot depends on Psyonix's tolerance of mods (EAC 2026).
  - DeepRacer depended on AWS.
  - A game that owns its own simulator avoids this.
- **The 2026 CodinGame pivot** suggests a new audience: players who direct AI coding agents to write reward functions and bots. This is a possible "co-pilot" mode for the game.

### Gaps
- Mad Pod Racing's total player count was not found. CodinGame's overall community size was not shown on the fetched page.
- Team counts for Kaggle's Halite (2020), Hungry Geese, Kore 2022 and ConnectX were not retrieved. Participant counts for Halite II and III were not found.
- Battlecode's founding year and historical participation trend were not retrieved in this pass.
- RLBot's compatibility with EAC (offline mode with EAC disabled) and v5's release date are not confirmed in primary sources.
- Obstacle Tower's total prize value is unclear. AIcrowd lists $25,000 cash; other prize forms such as cloud credits were not confirmed.
- Kaggle Game Arena (2025) and other LLM-agent arenas were not researched.

---

## 4. Education tools (Hugging Face Deep RL Course, TensorFlow Playground, Teachable Machine, REINFORCEjs/ConvNetJS, Genetic Cars/BoxCar2D, Microsoft Project Bonsai, Microsoft AirSim) and evidence of classroom use and learning outcomes

### Takeaway
Zero-install browser tools with instant visual feedback became durable teaching staples, largely because they cost nothing to run: TensorFlow Playground (2016), Teachable Machine (2017; no-code relaunch Nov 2019), REINFORCEjs and BoxCar2D (2011).

Hosted or corporate offerings decayed when priorities shifted:
- The **Hugging Face Deep RL Course** (HF edition from May 2022; 5,000+ students in its first run) is now "low-maintenance"; its leaderboard and AI-vs-AI unit no longer work.
- Microsoft archived open-source **AirSim** in July 2022 in favour of a new Project AirSim platform (limited preview), whose development was itself reportedly shut down in Dec 2023.
- Microsoft's **Project Bonsai** team was cut in Feb 2023, with a reported focus on short-term revenue.

Learning-outcome evidence is thin and small-scale. A 2024 DeepRacer study reported significant gains in RL knowledge and confidence, and a 2026 Teachable Machine study reported preliminary gains for 5th graders. Reviews call for more rigorous research.

### Cited Findings

#### Hugging Face Deep RL Course
- Founded by Thomas Simonini in 2018. The course is self-paced, about one chapter per week at 3–4 hours.
- Environments include SnowballFight, Huggy the Doggo (Unity ML-Agents), VizDoom, Space Invaders and PyBullet.
- Libraries: Stable-Baselines3, RL Baselines3 Zoo, Sample Factory, CleanRL.
- Learners push trained agents to the Hugging Face Hub. Certificates require 80% (completion) or 100% (honors) of assignments.
- Status: the course is in a **"low-maintenance state"**; **"the leaderboard is no longer operational"** and **Unit 7 (AI vs. AI) is currently non-functional** (page fetched 18 Nov 2026, undated).
- Source: [HF Deep RL Course intro](https://huggingface.co/learn/deep-rl-course/unit0/introduction); [certification page](https://huggingface.co/learn/deep-rl-course/communication/certification)
- **Enrollment:** the v1 HF run (May–July 2022) had "more than 5,000 students"; v2 relaunched from 5 Dec 2022. — [Simonini's v2 announcement, repost on aitopics](https://aitopics.org/doc/news:29676A54) (search-indexed, secondhand)

#### TensorFlow Playground
- Built by Daniel Smilkov and Shan Carter (Google), presented in "Direct-Manipulation Visualization of Deep Networks" at the 2016 IDEA workshop (arXiv Aug 2017).
- It runs fully in the browser using d3.js and a small custom NN library rather than TensorFlow. — [arXiv 1708.03788](https://arxiv.org/abs/1708.03788); [IDEA 2016 PDF](https://poloclub.gatech.edu/idea2016/papers/p115-smilkov.pdf) (search-indexed)
- Open-sourced under Apache; credits Karpathy's ConvNetJS and Chris Olah as predecessors. — [playground.tensorflow.org](https://playground.tensorflow.org/) (search-indexed)
- AI4K12 lists it for grades 11–12. — [AI4K12](https://ai4k12.org/tensorflow-playground/) (search-indexed)

#### Teachable Machine (Google)
- The original experiment was announced 3 Oct 2017 as a way to "explore machine learning, no coding required." — [Google blog](https://blog.google/technology/ai/now-anyone-can-explore-machine-learning-no-coding-required/) (search-indexed)
- The Nov 2019 version (Google Creative Lab) is "A fast, easy way to create machine learning models – no coding required." — [Experiments with Google](https://experiments.withgoogle.com/teachable-machine) (search-indexed)
- **Outcomes:** an AERA 2026 paper ("Learning by Teaching AI") reports that 5th graders who trained Teachable Machine models outperformed comparison students on categorization tasks (preliminary results). — [AERA 2026 program](https://convention2.allacademic.com/one/aera/aera26/online_program_direct_link/view_paper/2272816/) (search-indexed)
- A review of K-12 ML assessment says "these results indicate a need for more rigorous and comprehensive research." — [arXiv 2406.03480](https://arxiv.org/html/2406.03480v3) (search-indexed)

#### REINFORCEjs / ConvNetJS (Andrej Karpathy)
- REINFORCEjs is an MIT-licensed JavaScript RL library with browser demos: GridWorld (dynamic programming and TD), PuckWorld (DQN), WaterWorld (DQN).
- It implements DP, tabular TD (SARSA, Q-learning), DQN and policy gradients. Policy gradients were left out of the demos as "finicky and unstable."
- Source: [REINFORCEjs page](https://cs.stanford.edu/people/karpathy/reinforcejs/)

#### BoxCar2D / Genetic Cars
- BoxCar2D is a browser genetic algorithm that evolves a 2D car to cross obstacles. — [Boing Boing, 15 Feb 2011](https://boingboing.net/2011/02/15/in-browser-genetic-a.html) (search-indexed)
- An MSU GK-12 handout used it to teach mutation, recombination and selection. — [MSU KBS GK-12 PDF](https://kbsgk12project.kbs.msu.edu/wp-content/uploads/2011/02/BoxCar2D-12.11.12.pdf) (search-indexed)
- "Genetic Cars" is a newer HTML5 implementation inspired by BoxCar2D (matter.js). — [genetic-cars.pages.dev](https://genetic-cars.pages.dev) (search-indexed)

#### Microsoft Project Bonsai
- Microsoft acquired Bonsai ("machine teaching" on top of RL) in June 2018. — [SD Times](https://sdtimes.com/ai/microsoft-acquires-bonsai-for-its-deep-learning-reinforcement-platform/) (search-indexed)
- Launched in public preview on 19 May 2020 as a machine-teaching service for industrial autonomous systems. — [TechCrunch, 19 May 2020](https://techcrunch.com/2020/05/19/microsoft-launches-project-bonsai-its-new-machine-teaching-service-for-building-autonomous-systems) (search-indexed)
- **Feb 2023:**
  - Microsoft cut the Industrial Metaverse Core team, internally called "Project Bonsai."
  - CoinDesk reported that Microsoft wanted to prioritize projects generating short-term revenue.
  - Microsoft said it "remains committed to the industrial metaverse" and that customers "will see no change in how they are supported."
  - The last published product news appears to be a Jan 2022 "What's New" video.
  - Source: [RCPmag, 10 Feb 2023](https://rcpmag.com/articles/2023/02/10/microsoft-lays-off-core-metaverse-team.aspx)
- **Related RL-service retirement:** Azure AI Personalizer (RL-based) stopped accepting new resources on 20 Sep 2023 and retires on 25 Aug 2026. — [Microsoft Learn Q&A](https://learn.microsoft.com/en-us/answers/questions/1425882/alternatives-to-retiring-ai-services-personalizer) (search-indexed)

#### Microsoft AirSim
- The open-source simulator was launched in 2017, built on Unreal and later ported to Unity.
- **19 Jul 2022:** Microsoft archived it ("While still usable, AirSim won't receive any updates") in favour of a new Project AirSim in limited preview.
- Stated rationale: AirSim required significant ML and coding expertise, and the new platform would "expand the universe of people who can start training autonomous aircraft," framed as part of "the industrial metaverse."
- Source: [The Register, 19 Jul 2022](https://www.theregister.com/2022/07/19/microsofts_metaverse_is_for_training/)
- Microsoft Research confirms the original project "is now archived." — [MSR AirSim project page](https://www.microsoft.com/en-us/research/project/aerial-informatics-robotics-platform/) (search-indexed)
- Wikipedia states Microsoft shut down Project AirSim development on 15 Dec 2023, citing Business Insider. IAMAI published a Project AirSim fork under MIT. — [Wikipedia: AirSim](https://en.wikipedia.org/wiki/AirSim) (search-indexed; primary source not read)

#### Classroom adoption and learning-outcome evidence (DeepRacer and others)
- **Robert Morris University study:** surveys after an April 2024 team DeepRacer competition found a "significant improvement in the knowledge and confidence of the students about reinforcement learning." Published in *Issues in Information Systems* 25(2):144–153, 2024. — [IACIS PDF](https://iacis.org/iis/2024/2_iis_2024_144-153.pdf) (search-indexed; sample size not verified)
- **University of Kansas:** CS students ran DeepRacer races in spring 2021 (magazine report, no formal evaluation). — [KU Engineering magazine, Fall 2021](https://issuu.com/ku_engineering/docs/fall_2021_magazine_-_final/s/13809842) (search-indexed)
- **Other evidence covered elsewhere in these notes:**
  - F1TENTH: 32 university courses and 4 universities with multi-year modules (Section 2).
  - DeepTraffic: built for MIT's deep-learning-for-self-driving course; 24,013 submissions (Section 3).
  - GIST 2010: a TORCS tournament inside an intro programming course (Section 2).
  - Spain's 2026 national student DeepRacer championship (Section 1).

### Inferences
- **The education tools that lasted are static, client-side web apps** (TF Playground, Teachable Machine, REINFORCEjs, BoxCar2D). They have no per-user server cost, so they don't die when sponsor priorities change. Server-dependent features (HF leaderboard, AI-vs-AI unit, DeepRacer console) are the first to break. A downloadable or local-compute game inherits this resilience; any online leaderboard should degrade gracefully.
- **Direct manipulation plus instant visual feedback is the proven pedagogical pattern:**
  - Sliders for layers, neurons and learning rate, with live decision-boundary plots (TF Playground).
  - Watching evolution live (BoxCar2D).
  - These are design templates for the planned no-code "metric" interface.
- **Microsoft's Bonsai and AirSim history shows that "democratize RL" corporate platforms are fragile.** Both were tied to an industrial-metaverse strategy and cut within about 2–3 years of their pivot points (AirSim archived Jul 2022; Bonsai team cut Feb 2023).
- **Evidence for learning outcomes is mostly self-reported knowledge and confidence from small samples.** A game that wants to claim educational value should build in measurable checkpoints (e.g., concept quizzes tied to observable agent behaviour).

### Gaps
- The Hugging Face Deep RL Course's total enrollment and certification counts were not found. The date it entered "low-maintenance" state is not shown.
- No official Microsoft retirement notice or date for the Project Bonsai service itself was found, only the Feb 2023 team cut.
- The Project AirSim shutdown date (15 Dec 2023) rests on Wikipedia citing Business Insider. The primary source was not read.
- Usage numbers for TensorFlow Playground and Teachable Machine (users, classrooms) were not found.
- The original BoxCar2D author and its Flash-era history were not verified.
- No rigorous controlled studies of DeepRacer or browser RL playgrounds were found.

---

## 5. Cross-cutting lessons: barriers to entry, what makes people stay, what killed products

### Takeaway
- **Barriers were mostly economic and operational, not conceptual:** pay-per-hour cloud training, account and quota setup, long waits, and opaque failures that required external log-analysis tools.
- **People stayed for a fast try → watch → compare loop:**
  - Frequent fresh challenges (monthly tracks, seasons).
  - Visible ranking (leaderboards, divisions, TrueSkill ladders, boss bots).
  - Spectacle (live finals, replays, viral "AI learns to drive" videos).
  - Community ownership (Slack/Discord, DRfC, community and corporate leagues).
- **Products died from sponsor strategy shifts and dependency chains rather than lack of users:** AWS moved from DeepRacer to generative-AI leagues; Microsoft's industrial-metaverse cuts hit Bonsai and AirSim; AWS's simulation backend RoboMaker was retired; Rocket League's anti-cheat restricted RLBot to offline play.

### Cited Findings
- **Cost barrier:**
  - $3.50 per training hour in the DeepRacer console. — [AWS pricing (search-indexed)](https://aws.amazon.com/deepracer/pricing/)
  - A hobbyist spent about $500/month. — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - The self-hosted 2026 replacement still costs about $6–8 per user per month plus a $25/month fixed WAF cost. — [AWS cost docs](https://docs.aws.amazon.com/solutions/latest/deepracer-on-aws/cost.html)
- **Wait and iteration-time barrier:**
  - "A couple of hours" for a simple model. — [AWS ML Blog 2020](https://aws.amazon.com/blogs/machine-learning/optimizing-the-cost-of-training-aws-deepracer-reinforcement-learning-models)
  - Competitive models took days. — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh)
  - In 2026, jobs take 5+ minutes to start and short evaluations take up to 10 minutes. — [Ludvigsen 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)
- **Opacity barrier:** users couldn't interpret logs, and the community built analysis notebooks. — [Westerstråhle](https://dev.to/niklaswesterstrahle/my-experience-starting-out-with-deepracer-q422-4bjh); [deepracer-analysis](https://github.com/aws-deepracer-community/deepracer-analysis)
- **Low prior-knowledge entry works:** DeepRacer's first champion had never used RL. — [Amazon press release](https://press.aboutamazon.com/news-releases/news-release-details/aws-announces-deepracer-league-drl)
- **Engagement formats with evidence:**
  - DeepRacer's Open/Pro divisions with top-10% promotion and community leagues. — [AWS ML Blog, 1 Dec 2020](https://aws.amazon.com/blogs/machine-learning/whats-around-the-turn-in-2021-aws-deepracer-league-announces-new-divisions-rewards-and-community-leagues)
  - DeepRacer's cumulative 560k participants and 4,400 participants in a single corporate league (2024). — [AWS blogs](https://aws.amazon.com/blogs/machine-learning/the-end-of-an-era-the-final-aws-deepracer-league-championship-at-reinvent-2024/)
  - CodinGame's TrueSkill leagues and bosses; 14,130 registrations for one contest. — [CodinGame](https://www.codingame.com/contests/spring-challenge-2024-fiverr)
  - Battlecode's live MIT final; 600+ teams in 2026. — [UCalgary](https://ucalgary.ca/news/ucalgary-students-win-big-mits-premier-programming-competition)
  - DeepTraffic's 24,013 browser submissions. — [arXiv](https://arxiv.org/abs/1801.02805)
  - Lux AI S1's 1,100+ teams. — [Lux AI](https://lux-ai.netlify.app)
- **Visibility matters:** losing race videos and global leaderboards made racing "dull." — [Ludvigsen 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws)
- **Reward hacking is universal and instructive:**
  - GT Sophy rammed opponents until the reward was redesigned. — [Sony AI 2026](https://ai.sony/blog/gran-turismo-sophy-five-years-on-from-nature-cover-to-open-frontier)
  - Yosh's Trackmania AI smashed walls for short-term reward. — [The Drive](https://www.thedrive.com/news/this-ai-driven-trackmania-bot-cant-be-beat)
  - A DeepRacer model with too high a top speed "spin[s] out a lot." — [Makit](https://dev.to/aws-builders/exploring-aws-deepracer-i-spent-the-money-so-you-didnt-have-to-part-1-g69)
- **Fairness and rule-change friction:** the 2023 regional finalist quotas were called "unfair." — [Kreder](https://builder.aws.com/content/2oDYqfpwTcAmoIDGwRRheU5QtW4/what-a-ride-the-deepracer-league-is-ending-but-was-an-amazing-journey)
- **What killed or downgraded products (with dates):**

| Product | What happened | Source |
|---|---|---|
| DeepRacer League | Ended after the Dec 2024 final | [AWS 29 Aug 2024](https://aws.amazon.com/blogs/machine-learning/celebrating-the-final-aws-deepracer-league-championship-and-road-ahead) |
| DeepRacer console | Shut 15 Dec 2025 | [Ludvigsen 2026](https://builder.aws.com/content/2otsNvwo08hywC4Ovpr7mi1ySyI/deepracer-is-back-first-impressions-of-deepracer-on-aws) |
| DeepComposer | Ended 17 Sep 2025 | [SummitRoute](https://github.com/SummitRoute/aws_breaking_changes/blob/main/README.md) |
| DeepLens | Ended 31 Jan 2024 | [Tutorials Dojo](https://tutorialsdojo.com/aws-deeplens/) |
| RoboMaker | Ended 10 Sep 2025 | [AWS docs](https://docs.aws.amazon.com/robomaker/latest/dg/chapter-endpoints-quotas.html) |
| AirSim | Archived (reported 19 Jul 2022) | [The Register](https://www.theregister.com/2022/07/19/microsofts_metaverse_is_for_training/) |
| Project Bonsai | Team cut Feb 2023 | [RCPmag](https://rcpmag.com/articles/2023/02/10/microsoft-lays-off-core-metaverse-team.aspx) |
| Azure Personalizer | Retires 25 Aug 2026 | [Microsoft Learn Q&A](https://learn.microsoft.com/en-us/answers/questions/1425882/alternatives-to-retiring-ai-services-personalizer) |
| HF Deep RL Course | Leaderboard offline; "low-maintenance" | [HF](https://huggingface.co/learn/deep-rl-course/unit0/introduction) |
| RLBot | Online play blocked by EAC since 28 Apr 2026; mods allowed only offline with EAC off | [Rocket League news](https://www.rocketleague.com/news/easy-anti-cheat-comes-to-rocket-league-on-pc-today) (search-indexed) |

- **Where the sponsor's attention went:** AWS moved DeepRacer's gamified format to the LLM League (Dec 2024) and then the AI League, with a $50k purse for 2026. — [AWS ML Blog, 23 Dec 2025](https://aws.amazon.com/blogs/machine-learning/aws-ai-league-model-customization-and-agentic-showdown/)

### Inferences (design implications for the planned game)
- **Remove cost and latency at the root.**
  - Train locally on the player's machine with a lightweight, deterministic, fast-forwardable simulator.
  - Make the first meaningful improvement visible within minutes, not hours (cf. AWS's 15-minute "sanity check" runs and Yosh's ~35-hour full runs).
- **Ship a DeepRacer-style parameter dictionary for code mode** (position, heading, speed, steering, progress, waypoints, distance from center, off-track/crash flags, objects).
  - Offer a slider/node "metric" mode that compiles to the same reward function, so players can graduate from no-code to code.
  - Expose a small, explained hyperparameter set: learning rate, discount with its "lookahead horizon" explanation (0.9 ≈ 10 steps, 0.999 ≈ 1,000), entropy/exploration, batch size, epochs, episodes per update.
  - Offer both discrete and continuous action spaces, with PPO and SAC presets.
- **Make failure legible.** Build in what the DeepRacer community had to make themselves: reward per step overlaid on the track, action histograms, off-track heatmaps, replay of failing episodes, and comparison of two model versions.
- **Layer the engagement structures:**
  - Permanent per-track ladders with scripted "boss" cars (CodinGame).
  - Monthly or seasonal new tracks with Open → Pro promotion (DeepRacer 2021).
  - Ghost/replay sharing and head-to-head (DeepRacer Evo formats, RLBot).
  - Occasional live or streamed finals.
  - Cosmetic rewards for participation (DeepRacer's car skins and merchandise).
  - Avoid opaque fairness rules such as regional quotas, or explain them clearly.
- **Treat reward hacking as content.** GT Sophy's ramming, Yosh's wall-riding and DeepRacer's spin-outs are perfect "lesson" moments. Optional reward terms for etiquette and smoothness (GT Sophy) can become advanced mechanics.
- **Hedge against platform and sponsor risk.** Own the simulator. Keep any online services (leaderboards, model sharing) optional and cheap, or export them to community-run servers, as DRfC and the open-sourced DeepRacer on AWS did after AWS's exit.
- **Consider an "AI co-pilot" angle.** CodinGame's 2026 agent arena and AWS's AI League show sponsor and community interest shifting toward LLM agents. A mode where an LLM assistant helps write or explain reward functions could match where the audience is moving, while keeping RL training as the core.

### Gaps
- No quantitative retention data (e.g., month-over-month active racers) was found for DeepRacer, CodinGame or Kaggle simulations, so the claims about which formats retained players are qualitative.
- No data was found on how many DeepRacer participants were students, hobbyists or corporate employees, or on drop-off points in the funnel (sign-up → first model → first race).
- No primary-source statements from AWS or Microsoft explain the shutdowns. The strategy-shift explanation is inferred from timing and successor products.
