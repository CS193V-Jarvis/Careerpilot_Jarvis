# Accountability Agent — Product Spec (v0.3)

> **Note (Nov 29):** this spec was written when the plan was to run the cloud AI on a Hermes Agent hosted by Agent37. The app now calls Claude (Anthropic's API) from our own `agent` Neon Function, and Hermes isn't used. For the current setup, see `AI-SAFETY.md`, `AI-CONSENT.md` and `server/agent/README.md`.


Nov 7, 2026 · Esther · Status: Draft for team review

## TL;DR

We're building a voice-driven **accountability agent** for iPhone. You tell it what you want to change. It books the work on your calendar, helps you start, checks whether you did it, and adjusts the plan when you don't. It also handles everyday assistant tasks, so your goals live inside the rest of your life.

Advice is already free and good in ChatGPT and Claude; what people lack is follow-through. So the agent handles everything around your goals, and asks you to decide only three times: when you set goals, after a miss, and at the weekly review.

*The pitch: it doesn't just tell you what to do. It puts it on your calendar, checks whether you did it, and adjusts.*

**Decided so far**

- Beachhead: optimizers, people who treat self-improvement as an ongoing project.
- 6 focus areas: Work & Study, Health, Mind & Meaning, Partner, Friends, Family & Community, Money. 23 modes in total. Chores and home admin are not goals: they're booked as everyday tasks or shared standing rules.
- Every mode is one of four situations: Find, Build, Sustain, Reset.
- Up to 3 active goals (Find or Build) at once, ranked with a 10-point split. Unlimited Sustain goals running on auto. One Reset at a time.
- Headline feature: two people's agents plan and book shared commitments, like weekly date night.
- Native iOS app in SwiftUI, with Hermes Agent as the backend and a fallback to a direct LLM API.
- Team rule: every conversation with the agent ends in something it books or tracks.

## The problem and who it's for

**Problem.** People know what they should do; they don't do it consistently. AI chat gives good advice, but the plan is buried in chat history by Tuesday. Habit apps track streaks but can't act or adapt, to-do apps don't know your goals, and human accountability (a coach, trainer, or friend) is expensive or inconsistent. Nothing both acts on your behalf and holds you to what you said.

**Beachhead: optimizers.** People who treat self-improvement as an ongoing project. They track sleep and workouts, read habit books, and already pay for tools like Oura, Whoop or Strava. They're highly motivated, tolerant of a beta, precise with feedback, and many want a blunt, strict style.

| What's true of optimizers | What it changes in the product |
| --- | --- |
| They already have the data | Apple Health connects at setup, so checks start on day one |
| They want to fix everything at once | A cap of 3 active goals, with focus framed as the optimization |
| They jump to the next shiny tool | The weekly review must show measurable progress |
| They over-optimize | Rest days and burnout checks are built in |
| Their partner may not be an optimizer | Partners join with a 1-minute setup and a gentle default style |

**Why now.** Agent frameworks now ship voice, persistent memory and agent-to-agent messaging out of the box. Hermes Agent [added streaming voice, wake words and A2A support in v0.20.0](https://runtimewire.com/article/nous-research-hermes-agent-v0200-voice-a2a) and [builds a model of the user across sessions](https://github.com/nousresearch/hermes-agent), and Nous [opened an official Hermes Mobile beta on iOS and Android on Oct 31, 2026](https://sumus.im/blog/hermes-mobile). We can spend our limited time on accountability logic, not plumbing.

## What the research says

Three questions shaped the product: what do people struggle with, what makes accountability work, and how many goals can someone pursue at once.

**1. What people struggle with.** Gallup's 150-country research groups a good life into [career, social, financial, physical and community wellbeing](https://news.gallup.com/poll/246200/gallup-national-health-index-work.aspx), and [only 7% of people are thriving in all five](https://www.slideshare.net/slideshow/the-five-essential-elements-of-wellbeing/8802719). In APA's 2025 survey, the share of adults calling each a significant stressor was [work 69% (of employed adults), money 66%, health 66%, family responsibilities 56%, relationships 48%, and their own mental health 47%](https://www.apa.org/pubs/reports/stress-in-america/2025/topline-data.pdf); [54% felt isolated from others at least some of the time](https://www.apa.org/pubs/reports/stress-in-america/2025). These shape the 6 focus areas.

**2. What makes accountability work.** Eight findings, each of which becomes a product rule later in the spec:

| Finding | Evidence | Product rule |
| --- | --- | --- |
| Specific if-then plans beat good intentions | [94 tests, d = .65](https://www.sciencedirect.com/science/chapter/bookseries/abs/pii/S0065260106380021); a [2024 update of 642 tests puts it at d = .27–.66 depending on format](https://goalsandprogress.com/implementation-intentions-research/) | Every commitment has a trigger, time and place, and the agent books it |
| Tracking progress works, more so when reported | [138 studies, 19,951 people, d = .40; larger when results were reported or made public and physically recorded](https://eprints.whiterose.ac.uk/id/eprint/87431/) | Automatic checks; optional weekly report to a witness |
| Rewarding the comeback works best | In a [megastudy of 61,293 gym members testing 54 programs](https://www.nature.com/articles/s41586-021-04128-4), the [top program rewarded returning after a missed workout](https://authors.library.caltech.edu/records/mys88-cc756) | The next kept commitment after a miss is a visible comeback win |
| One miss doesn't break a habit | [Median 66 days to automaticity (range 18–254); missing one opportunity did not materially affect it](https://onlinelibrary.wiley.com/doi/abs/10.1002/ejsp.674) | No streak resets; "never miss twice"; goals graduate after about 10 weeks |
| Doing it with others improves follow-through | [Recruited with friends plus support: 95% finished and 66% kept weight off, vs. 76% and 24% alone](https://pubmed.ncbi.nlm.nih.gov/10028217/) | Witnesses, buddies and pods |
| Positive support beats instructions | [Maintainers got compliments and participation; regainers got instructions](https://www.researchgate.net/publication/291419293_The_role_of_social_support_in_weight_loss_maintenance_results_from_the_MedWeight_study) | Other people's agents send cheers and join in; they never lecture |
| Stakes work, but few opt in | [11% took up a commitment contract; smokers offered it were 3 points more likely to pass a 6-month test, lasting to 12 months](https://www.aeaweb.org/articles?id=10.1257%2Fapp.2.4.213) | Stakes are optional, never the default |
| Autonomy beats pressure | [184 data sets: autonomous motivation linked to better health outcomes](https://journals.sagepub.com/doi/10.1177/1745691612447309) | You pick commitments; the agent quotes your own words back and offers choices |

**3. How many goals at once.** No study compares 1, 2, 3 and 4 goals head to head, so our cap of 3 is a defensible choice, not a proven optimum.

- If-then planning [helped people complete one goal, but the benefit did not extend to multiple goals](https://academic.oup.com/jcr/article-abstract/39/3/600/1822636); participants pursued [one or six goals each day over five days](https://www.researchgate.net/profile/Stephen-Spiller/publication/228439252_Too_Much_of_a_Good_Thing_The_Benefits_of_Implementation_Intentions_Depend_on_the_Number_of_Goals/links/0912f50edca411739d000000/Too-Much-of-a-Good-Thing-The-Benefits-of-Implementation-Intentions-Depend-on-the-Number-of-Goals.pdf). Detailed planning [made people notice how hard juggling many goals would be, which lowered commitment](http://sspiller.bol.ucla.edu/articles/daltonspiller2012.pdf). Since detailed planning is our agent's core job, the cap protects the product itself.
- Changing a few behaviors at once can work: [simultaneous and step-by-step programs work about equally well](https://pubmed.ncbi.nlm.nih.gov/27311332/), and most chronic-condition programs [target three behaviors at once](https://pmc.ncbi.nlm.nih.gov/articles/PMC11112274).
- Framing several goals as manageable [reduced perceived difficulty and helped people finish](https://academic.oup.com/jcr/article-abstract/39/3/600/1822636).

## Market: who already helps

Every existing app owns one area. None holds you accountable across areas, and none coordinates two people's agents.

| App | Area | What it does well | Gap we fill |
| --- | --- | --- | --- |
| [Whoop Coach](https://agent-finder.co/reviews/whoop-coach) | Health | Recovery and readiness from biometrics | No workout programming or nutrition; needs the band |
| [Oura Advisor](https://ness-health.com/blog/best-ai-health-coach) | Health | Sleep and recovery trends; [users can pick a harsh or gentle style](https://wwd.com/beauty-industry-news/wellness/wearable-wellness-devices-oura-whoop-artificial-intelligence-coaching-1236562338/) | Health only; needs the ring |
| [Rocky.ai](https://www.flourishdaily.io/blog/best-ai-life-coach-apps-2026) | General growth | Daily check-ins, remembers context | Stronger on reflection than planning a real day |
| [Paired](https://apps.apple.com/us/app/paired-couples-relationship/id1469609343) | Partner | Daily questions; 8M downloads | Content, not an agent; [only works if both partners engage](https://lovefix.app/resources/apps/is-paired-app-worth-it-2026/) |
| [Lasting, Connected](https://www.connectedcouples.app/blog/best-couples-apps-2026) | Partner | Gottman programs; AI coach and date-night planner | Doesn't plan across both partners' real calendars |
| [Wysa, Woebot](https://arahi.ai/blog/best-ai-coaching-tools) | Mental health | CBT exercises with crisis flags | Clinical lane; no scheduling or follow-through |
| [ChatGPT](https://www.flourishdaily.io/blog/best-ai-life-coach-apps-2026) | Anything | Flexible thinking partner | Reaches out only through tasks you set up; no goal tracking |

**Where we're different.** Advice and personality are not differentiators: chat AI gives free advice, and Oura already offers harsh vs. gentle styles. Wearables stop at data, and couples apps stop at content. Our edge is an agent that **acts and checks** across all your goals, and that plans with the people in your life through their agents, inside the same assistant that handles the rest of your day.

## How it works

The product runs one weekly loop for every **commitment**: one specific thing you'll do at a set time, like "Strength session, Tue 7am". You make the decisions and do the commitment itself. The agent does everything around it: booking, reminding, checking, re-planning, and the admin that usually stalls goals (research, drafts, bookings, forms). You stay in the loop only where it matters.

```mermaid
flowchart LR
    C["1. Commit<br/>You pick goals and rank them<br/>Agent drafts commitments"]:::you --> S["2. Schedule<br/>Agent books your calendar<br/>Top goal gets first pick"]
    S --> U["3. Show up<br/>You do the commitment<br/>Agent helps you start, stop"]:::you
    U --> K["4. Check<br/>Agent confirms it happened<br/>Apple Health, calendar, a tap"]
    K --> A["5. Adjust<br/>You decide after a miss<br/>Agent reschedules or shrinks"]:::you
    A -- weekly review --> C
    classDef you fill:#e7f1fb,stroke:#2f6fd0,stroke-width:2px;
```

*Shaded steps need you; the agent handles the rest on its own.*

| Step | What you do | What the agent does | Features (detailed later) |
| --- | --- | --- | --- |
| **1. Commit** | Pick focus areas and modes, rank your goals, set preferred times, approve the plan | Turns each goal into 2–3 weekly commitments, each with a trigger, a time and a minimum version | Focus areas and modes, goal limits, 10-point priorities, accountability style |
| **2. Schedule** | Nothing, unless you chose "ask first" | Books commitments in your preferred windows, top goal first, sized to how long things really take you, and keeps them at the same time each week | Priority booking, time calibration, standing rules with others |
| **3. Show up** | Do the commitment | Gives a heads-up before it starts, opens with a 2-minute first step, can keep you company during it, and tells you when to stop | Heads-ups, first-step starts, body doubling, stop-on-time wins |
| **4. Check** | Tap once, only if it can't be confirmed automatically | Confirms it happened from Apple Health, your calendar or the other person's agent | Verification for each of the 23 modes |
| **5. Adjust** | Choose a fix after a miss; approve next week's plan | Reschedules or shrinks missed commitments, counts comebacks, runs the weekly review, graduates habits | Comeback wins, weekly review, graduation, Sustain on auto |

The rest of the spec follows these five steps in order, then covers how agents work with other people.

## Step 1 · Commit: focus areas and modes

Committing starts with two choices: which part of life (focus area) and what situation you're in (mode). Six focus areas cover all five of Gallup's wellbeing elements and every stressor that at least 45% of US adults call significant.

| Focus area | Covers | Evidence | Find | Build | Sustain | Reset |
| --- | --- | --- | --- | --- | --- | --- |
| **Work & Study** | Job search, career growth, exams, skills | Work: top stressor (69%); Gallup's strongest element | Job search | Promotion, exam, or a new skill | Steady performance, work boundaries | Back on track after a layoff or bad review |
| **Health** | Fitness, sleep, energy | Health: 66% | A routine that sticks | Target: strength, fat loss, endurance, sleep, or an event | Stay fit and rested | Return after a break |
| **Mind & Meaning** | Stress, focus, hobbies, faith and practice | Own mental health: 47% | A hobby or practice (meditation, faith, creative) | Calm, focus, or deepen a practice | Keep the practice going | Burnout recovery (wellness only) |
| **Partner** | Dating and relationships | Relationships: 48% | Dating | A big step: moving in, engagement | Weekly connection, date nights | Reconnect after conflict |
| **Friends, Family & Community** | Friends, parents, kids, belonging, volunteering | Loneliness: 54%; family duties: 56% | New friends or a community | A more present parent, or a volunteer role | Keep in touch | Repair a strained relationship |
| **Money** | Savings, investing, budget, debt | Money: 66% | — | Target: emergency fund, investing, or a big purchase | Monthly budget rhythm | Pay down debt |

That is 23 modes. Why these groupings:

- **Health** holds fitness and sleep: both are checked through Apple Health and share safety rules.
- **Mind & Meaning** holds the inner life: stress, focus, hobbies and faith. Hobbies sit here because they recharge you.
- **Friends, Family & Community** joins everyone outside your partner, because all of it is about belonging.
- **Money** stands on its own: it's one of Gallup's five elements and tied with health as the second-biggest stressor in the APA data. **Chores and home admin are not a focus area.** Bills, forms and repairs are handled as everyday tasks and automations; solo chores you simply book like any calendar block; shared chores run as a standing rule with your partner or roommate (see Working with other people).
- Dating is Partner · Find; parenting is Friends, Family & Community · Build, coaching the parent only and never storing a child's data.
- "—" means the archetype doesn't fit; there is no "Find" for money.

**The four modes.** You pick one mode per area. The mode decides how the agent behaves at every step of the loop:

| Mode | You're here when… | Agent schedules | Agent checks | After a miss, the agent… |
| --- | --- | --- | --- | --- |
| **Find** | You're looking for something you don't have: a job, a partner, friends, a practice | Outreach blocks: applications, dates, events | Attempts made, follow-ups sent | Rebooks the block and lowers the volume target for one week |
| **Build** | You have a base and want to level up | Progressive sessions toward a target | Sessions done, progress numbers | Moves the session, keeps the weekly total |
| **Sustain** | Things are fine and you want to keep them that way | A fixed rhythm, on auto | Passively, with no check-ins | Wakes the goal up only if it drifts (Step 5) |
| **Reset** | Something is off and you're recovering | The smallest possible daily step | How you feel, small wins | Shrinks the step further; never adds pressure |

Reset is the gentlest mode on purpose: it locks the agent to the Gentle style and "ask first" autonomy, checks by self-report only, and suggests professional help when check-ins warrant it. Only one Reset runs at a time.

**Targets.** Some Build modes ask one more question. Health · Build asks: strength, fat loss, endurance, sleep, or an event?

## Step 1 · Commit: goal limits and priorities

You can have goals in all 6 areas, but only a few can ask for active effort at once.

| Mode type | Limit | Why |
| --- | --- | --- |
| **Find and Build** (active goals) | Up to 3, ranked | Planning helps one goal but stops helping with many (research, question 3) |
| **Sustain** | Unlimited | Runs on auto, with almost no effort from you (Step 5) |
| **Reset** | 1 at a time | Needing recovery in several areas at once is a signal to pause goals or talk to someone |

**Ranking active goals: the 10-point split.** You split 10 points across your active goals, e.g., Work & Study 5, Health 3, Money 2. Points show how much more the top goal matters, which a plain rank can't: 6/3/1 and 4/3/3 both put Work first but call for very different weeks. Ten points is easy to split in your head.

**How the agent uses the ranking**

1. The #1 goal books first each week, in its preferred window (or your best hours, from sleep data, if you didn't set one).
2. When two commitments collide, the higher-priority one keeps its slot; the other is moved, not dropped.
3. Every goal keeps a floor: a 2-point goal shrinks to its minimum version but never disappears.
4. In negotiations with another person's agent, low-priority time is offered first; your #1 goal's time is never traded without asking.
5. Sustain goals sit below active goals, except shared commitments like date night, which stay protected because someone else is relying on them.

**Rules that come from the research**

- **Show the load, not the list.** Setup shows total weekly time ("These 3 goals take about 5 hours a week") instead of a long list of commitments.
- **Ramp up the third goal.** With 3 active goals, #1 runs at full volume and #2 and #3 start lighter for two weeks.
- **Keep priorities current.** The weekly review asks "Same priorities next week?" (usually a one-tap yes). A split can carry an end date ("Work 6 until Dec 15"). If behavior keeps contradicting the ranking, the agent asks whether to change it, but never changes it on its own.

## Step 1 · Commit: accountability style

The last choice is how hard the agent holds you to each goal. Each mode gets its own style, so the same person can have a strict Health goal and a gentle Partner goal. Styles are six dials:

| Dial | Options | Research behind it |
| --- | --- | --- |
| Tone | Gentle → Blunt | Autonomy: blunt quotes your own commitment back; it never judges you |
| Strictness | Flexible → Strict | Strict asks for a make-up slot within the week |
| Check-ins | Weekly review → Daily nudges | More frequent tracking helps |
| Autonomy | Ask first → Act and tell | "Act and tell" lets the agent book and reschedule without asking (your own calendar only) |
| Witness | None → Weekly summary to one person → Pod of up to 4 | Reporting progress and social support |
| Stakes | None → Social (your witness hears about a miss) → Money (later) | Commitment contracts work but few opt in, so they're optional |

**Presets** (any dial can be fine-tuned after):

| Preset | Tone | Strictness | Check-ins | Autonomy | Witness | Default for |
| --- | --- | --- | --- | --- | --- | --- |
| Hard line | Blunt | Strict | Daily | Act and tell | Weekly summary | Build |
| Direct | Blunt | Flexible | Daily | Act and tell | None | Find |
| Steady | Gentle | Strict | Weekly | Ask first | Partner or buddy | Sustain (when awake) |
| Gentle | Gentle | Flexible | Weekly | Ask first | None | Reset (locked) |

**What a missed workout sounds like in each style**

- **Hard line:** "You committed to 4 sessions; you're at 2. I moved Thursday's to 7am. Keep it or pick another slot?"
- **Direct:** "Missed today. Tomorrow 6pm or Saturday morning?"
- **Steady:** "No session today. Want me to find a slot this week, or is this a rest week?"
- **Gentle:** "Rough day? A 10-minute walk still counts. Want me to add one?"

Every style offers a choice, counts the comeback as a win, never resets a streak, and never mentions appearance or weight. After week 1, the agent asks whether the style is working and suggests a dial change.

## Steps 2–3 · Schedule and show up

### Step 2 · Schedule: the agent books the week

Every Sunday, after you approve the weekly review, the agent places the next week's commitments on your calendar.

**Your preferred times come first.** When you set a commitment, you say when you'd like to do it: workouts in the morning, taxes at 4pm on Sundays, study after dinner. The agent books inside those windows and then works to make them stick:

- **Same time, same place.** Habits form through [repetition of a behaviour in a consistent context](https://onlinelibrary.wiley.com/doi/abs/10.1002/ejsp.674), so once a commitment has a slot that works, the agent keeps it there week after week instead of reshuffling. Moving a stable commitment is the last resort when conflicts arise.
- **Readjust when the evidence says so.** If a preferred window keeps failing, the agent proposes a better one based on what you actually keep: *"Your Thursday 7am workouts were missed three weeks running, after your late Wednesday class. Try Thursday 6pm? Other days stay at 7am."* It never moves a preferred window without asking.
- **No preference? The agent suggests one.** It proposes a window from your calendar and energy patterns (for example, focus work in the hours after your best sleep), and treats it as a preference once you accept.

Then:

- **Top goal first.** Within your preferred windows, your #1 goal picks first; conflicts follow the priority rules from Step 1.
- **Real durations, not hopeful ones.** When you set a commitment, you estimate how long it takes. The agent compares that with how long it actually took and learns your multiplier. If your "1-hour" application sessions really take 1h40m, it books 1h40m.
- **Your own calendar only.** In "act and tell" mode the agent moves your own blocks freely; in "ask first" mode it proposes first. Anything involving another person uses a standing rule (see Working with other people).
- **Its own calendar.** The agent reads every calendar synced to the phone through iOS EventKit (iCloud, Google, Outlook) and writes to its own calendar, which you can hide.

### Step 3 · Show up: you do it, the agent helps

The commitment itself is yours. The agent's job is to remove friction at the two hardest moments, starting and stopping, and optionally to keep you company in between.

| Moment | What the agent does | Example |
| --- | --- | --- |
| 10 minutes before | Heads-up | "Strength session in 10 minutes. Shoes by the door?" |
| Start | A 2-minute first step instead of "time to work" | "Open the cover letter and write one sentence." |
| During (opt-in) | **Body doubling:** a lock-screen timer showing time left, plus a short voice check-in every 20 minutes | A 90-minute study block for Work & Study · Build |
| 10 minutes before the end | Heads-up to wrap up a protected block | "Work ends at 7. Finish the email you're on." |
| End | Stopping on time counts as a win | Work & Study · Sustain boundaries |
| The tempting moment (time back) | Friction: app limits or a heads-up before the habit usually starts | "It's 10:15. Phone on the charger, book in hand?" |

The Today screen shows only the next commitment; the rest of the day is folded below it.

**Cost note.** Always-on voice during a session is expensive. The MVP version of body doubling is the lock-screen timer plus voice check-ins every 20 minutes; continuous voice comes later.

## Step 4 · Check: did it happen?

Accountability is only as good as the check. Each mode has its own definition of "done" and its own evidence. At launch, 7 modes have strong checks, 11 medium, and 5 rely on self-report. **Strong** = a device or another person confirms it; **Medium** = indirect signals; **Weak** = self-report.

| Mode | Example commitment | Automatic check (MVP) | Fallback | Strength |
| --- | --- | --- | --- | --- |
| Work & Study · Find | 5 applications and 3 follow-ups a week | Calendar block kept; email connector counts sent applications (P1) | Paste the confirmation link | Medium |
| Work & Study · Build | 4 study or deep-work sessions | Calendar block kept + Focus mode on during it | Log a practice-test score | Medium |
| Work & Study · Sustain | Laptop closed by 7pm | Phone and Mac inactive after the cutoff (Screen Time) | One weekly question | Medium |
| Work & Study · Reset | One small career step a day | — | One tap + optional note | Weak, by design |
| Health · Find | Try 3 class types this month | Apple Health workout at the class time | Photo check-in | Strong |
| Health · Build | 4 strength sessions, or 7h sleep | Apple Health workouts or sleep | Log sets in-app | Strong |
| Health · Sustain | 150 active minutes and 7h sleep a week | Apple Health exercise minutes and sleep | — | Strong |
| Health · Reset | 20-minute walk daily | Apple Health steps and walks | — | Strong |
| Mind & Meaning · Find | Try 2 practices or hobbies this month | Calendar block kept; mindful minutes if it's meditation | One tap | Medium |
| Mind & Meaning · Build | 10 minutes of meditation daily, or 3 focus blocks a week | Mindful minutes in Apple Health; Focus mode minutes | One tap | Medium |
| Mind & Meaning · Sustain | Keep a weekly practice (faith service, meditation, hobby) | Mindful minutes or calendar block kept | One weekly question | Medium |
| Mind & Meaning · Reset | One restorative action a day | — | Mood check-in, never scored | Weak, by design |
| Partner · Find | 2 dates a month | Calendar event kept | One tap, no details stored | Weak |
| Partner · Build | Weekly apartment-hunt tasks | Both partners mark their task done | — | Strong |
| Partner · Sustain | Date night every week | Both agents confirm it happened | — | Strong |
| Partner · Reset | Two check-in talks a week | Both partners confirm it happened | — | Strong |
| Friends, Family & Community · Find | 2 social or community events a month | Location check-in at the event (opt-in) | One tap | Medium |
| Friends, Family & Community · Build | 1 phone-free hour with kids daily, or a weekly volunteer shift | Screen Time downtime held; shift on calendar kept | One tap | Medium |
| Friends, Family & Community · Sustain | Call Mom on Sundays | The other person's agent confirms, if they use the app | One weekly question | Medium |
| Friends, Family & Community · Reset | Reach out once this week | The other person's agent shows the message was delivered | One tap | Medium |
| Money · Build | $200 to savings each payday | Bank connection (P2) | Amount + screenshot | Weak at launch |
| Money · Sustain | Monthly 30-minute budget review | Review completed in-app with the agent | — | Medium |
| Money · Reset | Extra $100 a month on the card | Bank connection (P2) | Amount + screenshot | Weak at launch |

**Check rules**

- **No penalty for an honest miss.** Otherwise people tap "done" just to stop the nagging.
- **Reset is self-report on purpose.** Tracking burnout recovery or a debt spiral too closely adds pressure where it hurts most.
- **Sustain is checked passively.** Anything that can't be confirmed automatically is batched into one weekly question card (Step 5).
- **Missing data asks first.** If Apple Health has no data, the agent asks before ever marking a miss.

**Open technical risk:** Screen Time data requires Apple's Family Controls entitlement, which can be slow to approve. If it isn't approved in time, the affected checks fall back to one-tap or weekly questions.

## Step 5 · Adjust: fix the plan, then lighten it

Adjusting happens at three levels: right after a miss, once a week, and over months as goals become habits.

### After a miss

The agent proposes a fix based on the mode (see the modes table in Step 1) and speaks in your chosen style. You choose between two options, or skip. Two rules always apply:

- **Comeback wins.** The next commitment you keep after a miss is highlighted as a comeback in the weekly review.
- **Never miss twice.** One miss changes nothing. A second miss in a row makes the agent shrink the commitment to its minimum version, instead of adding pressure.

### Every week: the review

On Sunday, a 3-minute voice conversation (or one screen, if you prefer) closes the week and sets up the next:

1. **Active goals in detail:** kept, missed, comeback wins, and how your estimates compared with real durations.
2. **Sustain goals, one line each:** "Date night ✓ Fri", "Meditation 9 min/day ✓".
3. **One question card** for anything that couldn't be checked automatically: "Called Mom this week? Yes / No".
4. **Same priorities next week?** One tap to keep, or re-split the 10 points.
5. **Next week's plan** for approval. Once you approve, the agent books it (Step 2). The review ends with the optional time-back question (below).

### Every week: time back

The review ends with one optional question: **"Where did time go this week that you'd like back?"** It's framed as time you'd like back, not time wasted, because guilt undermines motivation.

1. **You answer, the agent brings data.** People's own estimates of phone time are unreliable, so the agent pairs your answer with what it can see: Screen Time (once Apple approves access), late-night phone pickups, and calendar patterns. *"You said Instagram. It was about 9 hours this week, mostly after 10pm."*
2. **It proposes one reduction, with a replacement.** An if-then plan for the moment of temptation: *"If I pick up my phone in bed, I put it on the kitchen charger and read instead."*
3. **Reclaimed time goes to your top goal.** *"Cutting 30 minutes of late scrolling frees your morning study block."* The reduction attaches to that goal rather than taking one of your 3 active slots.
4. **It runs through the loop like any commitment.** Show up adds friction at the tempting moment (app limits during wind-down, a heads-up before your usual scrolling time); Check uses Screen Time or one tap; Adjust handles slips gently, with comeback wins and no streak resets.

**Rules**

- **One reduction at a time.** Quitting is the one case where research favored changing behaviors step by step.
- **You define "time you'd like back".** Scrolling may be someone's real rest; the agent never labels a habit as bad on its own, and the question can be skipped.
- **Addictive behaviors are out of scope.** If someone names drinking, gambling or substances, the agent offers support resources instead of managing it like a habit.

### Over months: graduation and Sustain on auto

When an active goal has been steady for about 10 weeks, it **graduates**: the agent offers to move it to Sustain, which frees one of your 3 active slots. Sustain goals then run **on auto**:

| | On auto |
| --- | --- |
| Scheduling | The agent books recurring commitments itself, below active goals |
| Checking | Passive only: Apple Health, calendar, the other person's agent |
| Your attention | None day to day; one line in the weekly review |
| Notifications | None, unless the goal wakes up |

How each Sustain mode runs on auto:

| Mode | On auto |
| --- | --- |
| Work & Study · Sustain | Silent with Screen Time access; otherwise one weekly question |
| Health · Sustain | Fully silent: active minutes and sleep from Apple Health |
| Mind & Meaning · Sustain | Silent from mindful minutes or the calendar; otherwise one weekly question |
| Partner · Sustain | Silent under a standing rule; counted as done unless either person cancels |
| Friends, Family & Community · Sustain | Silent if the other person uses the app; otherwise one weekly question |
| Money · Sustain | Agent books the monthly review; the review itself is the check |

```mermaid
stateDiagram-v2
    direction LR
    Active: Active (Find or Build, max 3)
    Auto: Sustain on auto (silent; weekly line)
    Awake: Awake (nudges for 2 weeks)
    LetGo: Let go (paused; can restart)
    Active --> Auto: graduates
    Auto --> Awake: drift + you say yes
    Awake --> Auto: back on target
    Awake --> Active: still awake after 2 weeks, make it active (needs a slot)
    Awake --> LetGo: or let it go
```

**When a goal wakes up.** Any of these triggers one message asking whether to wake the goal:

- Two misses in a row.
- A measured value below target for 7 days (sleep hours, active minutes, mindful minutes).
- "No" to the same weekly question two weeks running.

If you say yes, the goal is **Awake**: it shows on Today with an "Awake" label and gets normal heads-ups and check-ins, without using an active slot. After two weeks back on target, it returns to auto. "Not now" keeps it on auto, and the agent won't ask again for two weeks.

**Still awake after two weeks?** The agent asks whether to make it an active Build goal (which needs a free slot, or pausing another goal) or to let it go. Let-go goals can be restarted at any time.

## Working with other people

Doing things with others is one of the strongest accountability levers in the research, so the agent can work with the agents of people you trust. This touches every step of the loop: other people's agents help **schedule** shared time, **check** that shared commitments happened, and send support when you **adjust**.

**Five patterns**

| Pattern | What the agents do | Who approves |
| --- | --- | --- |
| **Negotiate** | Find a time and plan that fits both calendars, then book it | Both people, once, at the end |
| **Witness** | Send a chosen person a weekly kept/missed summary; their agent relays cheers back | The witness accepts the role once |
| **Buddy** | Two people with the same commitment; agents co-book sessions and confirm each other | Each session, or automatic after week 1 |
| **Request** | Ask another person's agent for help: cover a task, protect a time block | The helper, every time |
| **Pod** | Up to 4 people; agents rotate who hosts and track one shared total, never a ranking | Each member joins once |

**Example: Negotiate for date night.** A's agent proposes from A's calendar and the shared preferences; B's agent counters from B's side; each person confirms once, at the end. Agents see each other's free/busy time and shared preferences, never private memory.

```mermaid
sequenceDiagram
    participant A as Partner A
    participant AA as A's agent
    participant BA as B's agent
    participant B as Partner B
    A->>AA: Plan a date this week
    AA->>BA: Proposal: Fri 7pm, Italian
    BA->>AA: Counter: Sat 7pm
    AA->>A: Approve Sat 7pm?
    A->>AA: Yes
    AA->>BA: A accepted
    BA->>B: Approve Sat 7pm?
    B->>BA: Yes
    Note over AA,BA: Both calendars updated<br/>Max 3 counter rounds, then both humans pick
```

**Standing rules for repeating shared commitments.** A weekly date night can't be booked silently, but it also shouldn't need a negotiation every week. Both people approve a rule once ("Fridays at 7, unless one of us has a conflict"). After that the agents book each week automatically, only exceptions need a one-tap approval from each person, either person can pause the rule without giving a reason, and the agents ask both to re-confirm it every 3 months.

**Shared chores, without a goal.** Chores aren't a focus area, but splitting them fairly is a real source of friction for couples and roommates. So shared chores run as a standing rule ("I do dishes on weekdays, you do weekends"): the agents book each turn, the other person's tap confirms it, and swaps go through the agents ("Can you take Tuesday? I'll take Saturday"). They never use a goal or an active slot.

**A pattern for every mode**

| Mode | Who | Pattern | Example |
| --- | --- | --- | --- |
| Work & Study · Find | Friends in your network | Request + Witness | Agent drafts referral asks; friends' agents show a one-tap "happy to refer" |
| Work & Study · Build | Study partner | Buddy | Agents co-book Tuesday and Thursday study blocks |
| Work & Study · Sustain | Partner | Request | Partner's agent books dinner at 7, protecting your log-off time |
| Work & Study · Reset | Trusted friend | Witness | Friend gets a short weekly note and sends encouragement |
| Health · Find | Friend | Buddy | Agents book a new class to try together |
| Health · Build | Gym buddy or pod | Buddy / Pod | Agents co-book sessions; a no-show gets a nudge from the buddy |
| Health · Sustain | Partner | Negotiate | On busy weeks, agents trade chores to free workout slots and agree a shared wind-down time |
| Health · Reset | Walking buddy | Buddy | Agents set a daily walk; either can reschedule |
| Mind & Meaning · Find | Friend | Buddy | Agents book a first meditation class or service together |
| Mind & Meaning · Build | Partner or roommate | Request | Their agent keeps quiet hours during your practice or focus blocks |
| Mind & Meaning · Sustain | Practice group | Pod | A weekly meditation, faith or hobby group; agents rotate the host |
| Mind & Meaning · Reset | Partner or family | Request | For one week, agents shift some of your tasks to them; no mood data shared |
| Partner · Find | Close friend | Witness | Friend's agent checks in after a date; no match details shared |
| Partner · Build | Partner | Negotiate | Agents split a big step (apartment hunt) into tasks and deadlines |
| Partner · Sustain | Partner | Negotiate | Date night under a standing rule |
| Partner · Reset | Partner | Negotiate | Agents schedule two check-in talks a week; private notes never shared |
| Friends, Family & Community · Find | New-city pod | Pod | Agents rotate who hosts a monthly meetup or volunteer shift |
| Friends, Family & Community · Build | Co-parent | Negotiate | Agents swap kid coverage so each parent gets a phone-free hour |
| Friends, Family & Community · Sustain | Friend or parent | Negotiate | Agents find a time for the Sunday call |
| Friends, Family & Community · Reset | The other person | Request | Their agent delivers your reach-out; they can decline without explanation |
| Money · Build | Partner (shared finances) | Buddy | Both agents confirm contributions to a joint savings goal |
| Money · Sustain | Partner (shared finances) | Negotiate | Agents book a monthly money date |
| Money · Reset | Trusted person | Witness | Weekly debt-paydown summary; amounts only if you choose |

**Rules for every pattern:** both people opt in; the other person can decline any request without a reason; agents exchange only the fields each person chose to share; and anyone can leave a pattern at any time, with no notification of why. Hermes already ships [agent-to-agent messaging](https://runtimewire.com/article/nous-research-hermes-agent-v0200-voice-a2a), so the protocol isn't our contribution; the negotiation policy is.

### Everyday coordination: beyond goals

The same agents also take the back-and-forth out of ordinary shared life. This isn't about goals; it's about making life with other people easier, which also frees time and attention for the goals that matter.

| Situation | Pattern | Example |
| --- | --- | --- |
| Group plans | Negotiate | "Dinner with 4 friends this month": agents find a time and place; each person approves once |
| Household logistics | Request | "Can you pick up the kids Thursday?" goes to your partner's agent as a one-tap yes or no |
| Quick favors | Request | "Can you grab milk on the way home?" |
| Travel with others | Negotiate | Agents line up dates and flights with a partner's or friends' calendars |
| Group gifts and shared costs | Pod | Agents organize a group gift and track who owes what; they never move money |
| Events and invitations | Request | Birthday RSVPs, with a nudge to whoever hasn't answered |

**People without the app.** At first, most friends won't have an agent. For them, the agent sends a simple link by text or email (after your approval) where they pick a time or answer yes or no, with nothing to install. Every shared plan also introduces the app to new people.

**Goals stay protected.** When agents look for times, they skip your protected commitments by default: *"Friday 7pm conflicts with date night; offering Saturday instead."* You can override this, but never by accident.

**No spamming.** Requests to the same person are capped at a few a week, and anyone can mute another person's agent. Everyday coordination follows the same rules as every pattern: approval for anything involving another person, only the fields each person shares, and declining without a reason.

## Removing the admin: the agent does the busywork, you decide what matters

Most goals stall on admin, not willpower: finding the class, writing the email, booking the table, filling the form. The agent takes on as much of that as possible, and keeps a human in the loop only where it really matters. Hermes already ships the building blocks: [scheduled automations, web search and browsing, subagents for parallel work, and connections to any MCP server](https://hermes-agent.nousresearch.com/docs).

**Three levels of human involvement**

| Level | What falls here | Examples |
| --- | --- | --- |
| **Agent just does it** | Research, drafting, planning, your own calendar, reminders, prep | Finds 5 beginner classes; drafts a follow-up email; builds a study plan; moves your own block (in act-and-tell mode) |
| **You approve with one tap** | Anything sent to another person, anything that costs money or books with a third party, anything shared outside the app | Sending the email; booking the table; RSVPing to an event |
| **Only you** | The commitment itself, goal and priority changes, money moves, medical and relationship decisions, anything in a hard conversation | Going to the interview; moving money; deciding to take time off; the apology itself |

In the MVP the agent never moves money: bank access, when it comes, is read-only. Reset modes get the most admin help, because removing barriers matters most when someone is struggling.

**A scenario for every mode**

| Mode | The agent handles | You approve | Only you |
| --- | --- | --- | --- |
| Work & Study · Find | Finds roles that match your criteria, tailors resume bullets, drafts cover letters, follow-ups and referral asks, tracks the pipeline, preps an interview brief | Sending each application and email | Choosing where to apply; the interview |
| Work & Study · Build | Turns an exam date or syllabus into a study plan, makes practice questions, gathers resources, drafts a promotion case and 1:1 agenda | Sharing anything with your manager | Studying; the promotion conversation |
| Work & Study · Sustain | Turns on Focus at your cutoff, drafts an after-hours auto-reply and polite declines for late meetings | Each decline sent | When to make an exception |
| Work & Study · Reset | Updates your resume after a layoff, gathers severance and benefits information, drafts a short note to your network, lists one small next step | Sending the note | Your next career direction |
| Health · Find | Finds nearby beginner classes with prices and times, and holds a trial spot | Booking or paying for the trial | Going |
| Health · Build | Builds a progressive program within safety limits, writes a grocery list for your target, books classes, syncs with your workout app | Paid bookings | The workout; any diet change |
| Health · Sustain | Keeps recurring classes booked and flags renewals before they lapse | Renewals and payments | — |
| Health · Reset | Plans short walking routes; if you mention an injury, finds physical therapists and drafts an appointment request | Booking a clinician | Medical decisions |
| Mind & Meaning · Find | Finds meditation groups, faith communities or hobby classes near you, and signs you up for an intro session | Sign-ups that share your details or cost money | Going |
| Mind & Meaning · Build | Sets up guided sessions, schedules Focus mode, curates books or courses | Purchases | The practice |
| Mind & Meaning · Sustain | Keeps your weekly group slot booked; reminds you to restock supplies | Payments | — |
| Mind & Meaning · Reset (burnout) | Lightens your week: drafts reschedule messages for non-essential meetings, drafts a time-off request, finds therapists covered by your insurance | Every message sent; booking therapy | Whether to take time off; anything clinical |
| Partner · Find | Suggests first-date spots, books the table, drafts a logistics message for you to send yourself | The booking | Who you date and what you say; no agent ever contacts a match |
| Partner · Build | For an apartment hunt: searches listings in your budget, schedules viewings, compares costs, drafts questions for landlords | Contacting landlords; applications and deposits | The decision |
| Partner · Sustain | Picks a plan from shared preferences, books the reservation and tickets, books a babysitter | Spending and bookings | The date |
| Partner · Reset | Schedules check-in talks, offers conversation prompts, finds couples therapists | Booking a therapist | The conversation itself; the agent never mediates |
| Friends, Family & Community · Find | Finds meetups and volunteer groups, RSVPs, drafts a follow-up to someone you met | RSVPs and messages | Showing up |
| Friends, Family & Community · Build | Plans phone-free activities, coordinates pickups with the co-parent's agent, imports the school calendar; or applies to a volunteer role and books shifts | Applications and messages to schools | Time with your kids |
| Friends, Family & Community · Sustain | Remembers birthdays, suggests and orders gifts, schedules calls, drafts check-in texts | Sending texts; purchases | The call |
| Friends, Family & Community · Reset | Drafts a reach-out or apology and suggests a good time to send it | Sending (always) | The final wording, and whether to reconnect |
| Money · Build | Works out how much to save each payday and compares high-yield accounts | Opening accounts | Moving money |
| Money · Sustain | Prepares the monthly budget review from statements you upload, sends bill-due reminders, drafts cancellations for unused subscriptions | Cancellations and payments | Budget choices |
| Money · Reset | Lists your debts and a payoff order, and drafts a lower-rate request to a card issuer | Sending letters | Signing; financial decisions |

Money scenarios give general information only, not financial advice.

### Everyday tasks outside your goals

The same agent handles the one-off tasks people expect from any assistant:

| Skill | Everyday example | How it connects to your goals |
| --- | --- | --- |
| Reminders and errands | "Remind me to pick up the dry cleaning" | Fit around commitments, never on top of protected blocks |
| Research and web search | "Find a beginner climbing gym near me" | Can seed a new Find goal |
| Drafting messages | "Draft a thank-you note to the recruiter" | Always sent only with your approval |
| Bookings and reservations | "Book an Italian place for Friday" | Completes plans the agents already scheduled |
| Life admin | "Explain this bill", "Fill in this form" | A one-off task, no goal needed |
| Chores you book yourself | "Put laundry on Sunday at 10" | Booked like any calendar block; not a goal, no checks, never takes a protected slot |
| Travel planning | "Plan my trip to Chicago" | Shifts commitments to the new time zone; suggests a hotel-gym workout |
| Inbox and calendar summaries (later, via Gmail connector) | "What do I need to reply to today?" | Messages tied to an active goal come first |

**Rules for everyday tasks**

- They follow the same three levels of human involvement as goals.
- They don't count against your 3 active goals.
- They never take a protected commitment's slot without asking.
- When the same request keeps coming back, the agent offers to make it a goal or an automation (next).

### Automations and learned skills: an agent that gets better every week

Hermes is built to improve itself: it [creates skills from experience and improves them during use](https://hermes-agent.nousresearch.com/docs), and it has [built-in cron with delivery to any platform](https://hermes-agent.nousresearch.com/docs). We use both so repeated admin happens on its own.

**Automations (cron jobs).** When the agent sees the same admin request twice, it offers to automate it. You approve once; it then runs on schedule and delivers results to Today.

| Mode | Automation | Runs | You approve |
| --- | --- | --- | --- |
| Work & Study · Find | Scan new roles that match your criteria and draft tailored applications | Mondays 7am | Each application before it's sent |
| Work & Study · Build | Pull new practice questions for the week's study topics | Sundays | — |
| Health · Find | Check new beginner classes and open spots nearby | Fridays | Booking |
| Partner · Sustain | Shortlist three date ideas from shared preferences | Wednesdays | Booking, via the standing rule |
| Friends, Family & Community · Sustain | Upcoming birthdays with gift ideas | Monthly | Purchases |
| Money · Sustain | Bills due and unused subscriptions | 1st of the month | Payments and cancellations |

**Learned skills.** The agent also learns *how* you like things done. When you edit a draft, it updates its skill for that task: Maya cuts every cover-letter opening down to one line, so after three edits, its drafts open with one line. Calibrated durations and preferred windows (Step 2) are learned the same way.

**Rules for self-improvement**

- **Automations can draft, never send.** Each one follows the three levels; anything sent or paid still needs your tap.
- **Unused automations pause themselves.** If you ignore an automation's results three weeks running, it pauses and asks whether to keep it.
- **You can see what it learned.** Settings lists every automation and learned skill; you can edit or delete any of them.
- **Cost cap.** Each user has a limit on scheduled runs per week, since every run uses the model.

**Pushback on positioning.** We can't beat ChatGPT or Gemini as a general assistant, so admin help is how we remove friction from goals, not the pitch. The pitch stays accountability.

## Walkthrough: Maya's first 12 weeks

Maya is a 28-year-old MBA student and an optimizer. Her story touches every step of the loop.

1. **Day 0 · Commit.** On the Areas screen, Maya picks three active goals: Work & Study · Find (recruiting), Health · Build (strength), and Money · Build (emergency fund). The app shows *"3 active goals · about 5 hours a week"*, and she splits 10 points: Work 5, Health 3, Money 2. She tries to add Friends, Family & Community · Find as a fourth active goal; the app explains the cap and offers Friends, Family & Community · Sustain (call Mom on Sundays) on auto instead. She also adds Partner · Sustain (date night) and Mind & Meaning · Sustain (10 minutes of meditation a day), both on auto. She picks Direct for recruiting, Hard line for strength, and Steady for money, and sets preferred times: workouts at 7am, applications in the morning, the savings check on Sundays at 4pm.
2. **Day 0 · Working with others.** Maya invites her partner, Sam. Their agents propose a standing rule, *"Date night Fridays at 7, unless one of us has a conflict"*, and both approve once.
3. **Week 1 · Schedule.** The agent books five application blocks in her sharpest morning hours, because Work is her #1 goal. Health starts lighter (3 sessions instead of 4) for the two-week ramp. Date night lands on Friday without a prompt.
4. **Week 1 · Show up.** At 8:50 on Tuesday: *"Application block in 10 minutes."* At 9:00: *"Open the application and paste your resume."* The agent has already drafted the cover letter from the job post and her resume; she edits two lines and taps send. Maya turns on body doubling for the 90-minute block; a timer sits on her lock screen and the agent checks in at 9:20 and 9:40.
5. **Week 2 · Check.** Workouts are confirmed from Apple Health with no taps. The agent notices her "30-minute" applications take 50 minutes and starts booking 50-minute blocks. Her payday savings transfer is a one-tap check with the amount. After she asks twice for new product-manager roles, the agent offers a Monday 7am automation; she approves once, and every Monday three tailored drafts wait on Today for her to review and send.
6. **Week 3 · An exception.** Sam has a work dinner on Friday. The agents propose Saturday at 7; each of them taps approve once, and the standing rule carries on the next week.
7. **Week 4 · A miss and a comeback.** Midterms hit and Maya misses two strength sessions. Because she missed twice, the agent shrinks Thursday's session to its 20-minute minimum, and in her Hard line style says: *"You're at 2 of 4. I moved one to Saturday 10am. Keep it or pick another?"* She keeps it, goes, and Saturday shows up in her review as a comeback win.
8. **Week 5 · A Sustain goal wakes up.** Her meditation minutes have been below target for 7 days. One message: *"Meditation has slipped. Want reminders back for two weeks?"* She says yes, and the goal appears on Today as Awake. It doesn't use an active slot.
9. **Week 7 · Back to auto.** After two weeks on target, meditation returns to auto. The same week, the agent notices her Thursday 7am workouts have been missed three weeks running, after her late Wednesday class. It proposes Thursday 6pm instead; she accepts, and every other workout stays at 7am.
10. **Every Sunday · Review.** Maya does the review by voice while cooking. Active goals get full detail. Sustain goals get one line each (*"Date night ✓ Fri"*, *"Meditation 9 min/day ✓"*), and the question card asks *"Called Mom this week?"*. In week 6, the time-back question surfaces late-night scrolling (about 9 hours that week); she agrees to put her phone on the kitchen charger at 10:30, and the reclaimed time goes to her morning application block. She taps "same priorities" and approves next week's plan.
11. **Week 10 · Graduation.** Health · Build has been steady for 10 weeks. *"Strength training looks like a habit. Move it to Sustain on auto? That frees an active slot."* Maya accepts, and the agent asks whether to start Friends, Family & Community · Find or keep the slot free.
12. **Week 12 · A goal is done.** Maya accepts a job offer. The agent suggests switching Work & Study · Find to Work & Study · Sustain on auto (laptop closed by 7, with Sam's agent booking dinner at 7), and asks her to re-split her points across her remaining active goals.

## App experience

### Onboarding (about 5 minutes, by voice)

1. Sign in with Apple (18+ only).
2. Pick focus areas: up to 3 active goals, ranked with the 10-point split, plus any Sustain goals on auto.
3. Pick a mode per area, and a target where needed.
4. Short voice interview per active goal (3–5 questions): where you are now, the target, constraints, past attempts, what derailed them, and when you'd prefer to do it. The answers become the **baseline** the agent measures progress against.
5. Pick a style per goal, with a preview of how it would react to a miss.
6. Connect calendar and Apple Health. Each permission is asked at the moment it's needed, with one line on why; the app works with the calendar alone.
7. Review week 1 and approve; the agent books it.

We start from scratch rather than importing from other agents: there's no common format for agent memory, and imported memory is often stale. Import is a later growth feature.

### Screens

| Tab | What it shows | Loop step |
| --- | --- | --- |
| **Today** | The next commitment first, the rest folded below; Awake goals labeled | Show up, Check |
| **Talk** | Voice and chat with the agent | All |
| **Plan** | The week on a calendar view | Schedule |
| **Areas** | Goals, modes, priority split, styles | Commit |
| **People** | Partner, buddies, witnesses, pods, standing rules | Working with others |
| **Review** | The weekly review | Adjust |

### Around the app

- **Notifications:** at most 3 a day across all goals, bundled; quiet hours follow your sleep schedule; every notification has Done and Reschedule buttons.
- **Lock screen:** a Today widget, and a live timer during body-doubling sessions.
- **Siri:** "Log my workout", "What's next today?", "Move my study block".
- **Pause:** vacation mode (nothing counts as missed), a sick-day button, and time zones that follow travel.
- **Partner join:** an invite link with a 1-minute setup; a partner can stay in "shared commitments only" mode.

### Voice: for the moments that would feel like chores

The rule: **taps for a quick yes or no; voice for anything that would mean tapping through several screens.** The agent should feel like a capable assistant that knows your context and that you can just talk to ("Jarvis-like" is our internal shorthand; the product gets its own name and voice).

| Moment | By voice | Instead of |
| --- | --- | --- |
| Weekly review | A 3-minute conversation: the agent walks through the week, asks follow-ups, and reads back the changes | Tapping through five review cards |
| Rescheduling | "Move tomorrow's workout, I have a late meeting" | Opening Plan and dragging blocks |
| Check-ins | "Did you make it?" "Yes, but only 20 minutes." | A one-tap answer with no nuance |
| Approvals in bulk | "Read me what needs approval." "Send the first two, hold the third." | Opening each card |
| Time back | Talking through where the week's time went | Typing an answer |
| Morning briefing | A 1-minute spoken plan in your AirPods | Checking Today |
| Admin drafts | Dictating a rough reply that the agent turns into a polished draft | Typing the email |

**Example: the weekly review by voice**

> **Agent:** "Good week: 4 of 5 application blocks and every workout. Thursday's application block slipped. What happened?"
>
> **Maya:** "Midterm prep ran long."
>
> **Agent:** "Want me to move Thursdays to the morning during midterms?"
>
> **Maya:** "Yeah, and skip Friday's workout, I'm traveling."
>
> **Agent:** "Got it: Thursday applications at 8am for the next two weeks, Friday workout off. Same priorities as last week?"
>
> **Maya:** "Yes."
>
> **Agent:** "Booking it now."

**Voice rules**

- **Read back before acting.** Every voice change is confirmed in one sentence first ("Got it: … Confirm?"), because speech is easy to mishear.
- **Taps always work.** Every voice moment has a screen version for meetings, public places, or people who'd rather not talk.
- **Short by design.** The weekly review aims for 3 minutes; the morning briefing for 1.
- **Speaking first is rare.** The agent only starts talking with headphones in or when you open it, within the limit of 3 interruptions a day.

**Talk while it works.** You never wait in silence. You ask for something, the agent says "on it", and the conversation keeps going while the task runs in the background; it reports back out loud when it's done:

> **Maya:** "Find me a beginner climbing gym and book a trial Saturday morning."
>
> **Agent:** "On it. While I look: still good with Friday's date night at 7?"
>
> **Maya:** "Yes."
>
> **Agent:** "Found one 10 minutes away with a 10am Saturday beginner session. Want me to book it?"

**Watch it work.** When the agent is acting on a website (booking a class, filling a form), the app can show its screen live in a small window, with a **Take over** button. You see exactly what it's doing before you approve, and you can finish the step yourself at any time. Hermes already has a [bot screen you can take over](https://github.com/NousResearch/hermes-agent/releases), so the app only needs to display it. The agent uses a website this way only when there's no API or connector for the task, since clicking through sites is slower and breaks more often.

**How you reach it.** iOS doesn't allow third-party apps to listen for a wake word in the background, so the agent is one gesture away instead: Siri ("Hey Siri, ask [app name]…"), the Action Button on newer iPhones, an AirPods gesture, or a lock-screen widget. CarPlay needs a special Apple approval and comes later.

**Under the hood.** Our app doesn't build its own voice engine; it connects to the voice features Hermes already ships. Hermes added [real-time conversational voice with barge-in and on-device wake words in v0.20.0](https://hermes-ai.net/news/hermes-agent/), and its live voice mode [listens while it speaks, handles interruptions, backchannels and background noise itself](https://github.com/nousresearch/hermes-agent/blob/main/website/docs/user-guide/features/voice-mode.md) while handing real work to the agent. Community plugins show the talk-while-it-works pattern running today, letting you [start a background task, keep talking, and find the result when you reconnect](https://github.com/bielcarpi/hermes-live-voice). Quick check-ins use cheaper speech-to-text. Live voice sends audio to OpenAI ([if your gateway has Realtime, calls use it and their audio goes to OpenAI](https://hermesapp.dev/)), which we disclose at setup.

## Requirements

P0 = must ship for the demo; P1 = ship if time allows; P2 = roadmap. Grouped by loop step.

| ID | Step | Requirement | Priority |
| --- | --- | --- | --- |
| FR-1 | Commit | Catalog of 6 focus areas and 23 modes, one mode per area | P0 |
| FR-2 | Commit | Voice intake turns each active goal into 2–3 weekly commitments, each with a trigger, time and minimum version | P0 |
| FR-3 | Commit | Goal limits: max 3 active (Find/Build), 1 Reset, unlimited Sustain; setup shows total weekly hours | P0 |
| FR-4 | Commit | 10-point priority split; weekly re-check; optional end date; agent flags when behavior contradicts the ranking | P0 |
| FR-5 | Commit | Accountability style per goal: 6 dials and 4 presets; week-1 style check | P0 |
| FR-6 | Commit | Every conversation ends in a new or changed commitment | P0 |
| FR-7 | Schedule | Books commitments via EventKit around existing events; top goal first; conflicts by priority; every goal keeps its minimum | P0 |
| FR-8 | Schedule | Ramp: active goals #2 and #3 start lighter for two weeks | P0 |
| FR-9 | Schedule | Time calibration: estimate vs. actual per commitment type, applied to future bookings | P1 |
| FR-9b | Schedule | Preferred time windows per commitment; stable slots kept week to week; agent proposes a new window when one keeps failing, never moves it without asking | P0 |
| FR-10 | Show up | Heads-up 10 minutes before start and before a protected block ends; 2-minute first-step starts | P0 |
| FR-11 | Show up | Body doubling: lock-screen timer plus a voice check-in every 20 minutes | P1 |
| FR-12 | Check | Automatic checks from Apple Health, calendar, and the other person's agent | P0 |
| FR-13 | Check | One-tap check-ins from notifications; weekly question card for anything unverifiable | P0 |
| FR-14 | Adjust | Miss handling per mode, in the chosen style; comeback wins; never-miss-twice shrink | P0 |
| FR-15 | Adjust | Weekly review: active goals, Sustain lines, question card, priority re-check, plan approval | P0 |
| FR-16 | Adjust | Sustain on auto: silent booking, passive checks | P0 |
| FR-17 | Adjust | Wake-up on drift (3 triggers); Awake for 2 weeks; then auto, make active, or let go | P0 |
| FR-18 | Adjust | Graduation after about 10 weeks steady; slot opens | P1 |
| FR-19 | Others | Partner invite and linked agents; Negotiate pattern | P0 |
| FR-20 | Others | Standing rules: approve once, one-tap exceptions, pause anytime, re-confirm every 3 months | P0 |
| FR-21 | Others | Witness pattern: weekly summary, cheers relayed back | P0 |
| FR-22 | Others | Buddy pattern | P1 |
| FR-23 | Others | Request and Pod patterns | P2 |
| FR-24 | Trust | Action log of everything the agent did, with one-tap undo | P1 |
| FR-25 | Check | Connectors: email, Strava, bank, Screen Time | P2 |
| FR-26 | Everyday | Admin help for every mode (research, drafts, bookings, forms) under the three levels of human involvement; one-off tasks; repeated one-offs offered as goals | P1 |
| FR-27 | Adjust | Time back: weekly optional question, matched with Screen Time and calendar data; one reduction at a time with an if-then replacement, attached to an existing goal | P1 |
| FR-28 | Everyday | Automations: offered after a repeated admin request, approved once, run on Hermes cron, deliver to Today, pause after 3 ignored weeks, per-user run cap | P1 |
| FR-29 | Everyday | Learned skills: drafts improve from your edits; all automations and skills visible and editable in Settings | P1 |
| FR-30 | Others | Everyday coordination (group plans, household logistics, favors, travel, group gifts, invitations); guest links for people without the app; protected commitments skipped by default; per-person request cap and mute | P1 |
| FR-31 | Voice | Voice weekly review, voice rescheduling and voice check-ins, each with a one-sentence read-back before acting; tap fallback for every moment | P0 |
| FR-32 | Voice | Spoken morning briefing, bulk approvals by voice, dictated admin drafts; reachable via Siri, Action Button, AirPods and widget | P1 |
| FR-33 | Voice | Talk while it works: background tasks keep running during conversation and are reported back aloud | P0 |
| FR-34 | Trust | Watch it work: live view of the agent acting on a website, with Take over; used only when no API or connector exists | P1 |

## Architecture, data and privacy

**A native iOS app is feasible for 4 vibecoders**, with one key fact: the agent runs on a server, not on the phone. Every Hermes mobile app works this way, including the official beta; [the agent runs on your computer or Nous cloud and the app connects to it](https://sumus.im/blog/hermes-mobile). The phone app is the agent's face, voice and notifications.

| Layer | Choice | Why |
| --- | --- | --- |
| iOS client | SwiftUI, forked from an MIT-licensed Hermes client; [vburojevic/hermes](https://hermesapp.dev/) ships a mock gateway, so UI work doesn't need a live agent | Vibecoding is far faster editing a working app |
| Agent runtime | Hermes Agent, one cloud instance per test user | Memory, cron automations, self-improving skills and voice come built in |
| Per-goal styles | Hermes Bots, one per goal, plus a lead bot that owns the calendar and resolves conflicts across goals ([Hermes supports teams of specialist Bots](https://hermes-agent.nousresearch.com/docs)) | One agent, many voices, without building an orchestrator |
| Health data | HealthKit read, passed to the agent as MCP tools, the pattern [Hermes-iOS](https://github.com/dylan-buck/Hermes-iOS) uses | Powers the strongest checks |
| Shared commitments | Supabase (auth, Postgres, row-level security) | Hermes is one person's agent; two people need a shared, permissioned store |
| Voice | Hermes voice mode, behind our own interface | Swappable if the beta stack breaks |

**What native requires:** one Mac with Xcode, an Apple Developer account for TestFlight, and a UI of 6 tabs.

**Fallback runtime.** Hermes is built as one person's agent on one server, and it moves fast: [37 tagged releases by Oct 8, 2026](https://theagentoperators.com/blog/hermes-agent-by-nous-research/). If per-user instances become a time sink by the end of week 2, we swap in a single backend calling an LLM API with tool use and Supabase memory. The iOS client stays the same.

**Data model**

| Entity | Key fields | Visibility |
| --- | --- | --- |
| User | id, priority points per active goal (sum 10) and end date, style per goal, time-estimate multiplier | Private |
| Goal | area, mode, target, state (active / auto / awake / let go), baseline | Private |
| Commitment | goal, trigger, action, minimum version, cadence, calendar event id, standing rule id | Private |
| Evidence | commitment, source (Apple Health, calendar, partner, tap), timestamp, done/missed | Private |
| ActionLog | what the agent did, when, autonomy level used, undo token | Private |
| SharedCommitment | members, pattern, title, cadence, standing rule, status | Members only |
| Proposal | shared commitment, proposing agent, time/place/budget, round, state | Members only |
| ShareScope | user, other person, fields they may see (e.g., free/busy, dietary preferences) | Owner controls |
| Automation | goal (optional), task, schedule, delivery, last run, ignored-weeks count, state | Private |
| Reduction | habit named, if-then replacement, goal it frees time for, weekly measure | Private |
| GuestInvite | plan, recipient contact, link token, options offered, response, expiry | Sender and recipient |

**Privacy.** Agents never share raw memory: the other person's agent sees only what ShareScope allows (free/busy, not event titles; "prefers Italian", not the conversation where it came up). Private data is encrypted at rest; you can export everything or delete your account in Settings; Apple Health data is never used for ads or sold.

**Reliability and quality**

- **Failure states:** if the backend is down, Today still shows cached plans and queues check-ins.
- **Evaluation:** test sets for negotiation (simulated partner agents), safety (crisis, disordered eating, coercion) and check accuracy; first voice reply under 1.5 seconds.
- **LLM cost:** a small model for routine check-ins, a larger one for planning and negotiation; a per-tester budget cap.
- **Content to write:** about 5 commitments for each of the 23 modes (~115 total), each with an if-then template, minimum version, check source and safety notes.

## Safety and trust

An agent that acts on your calendar and touches health, relationships and mood needs safety built into the product, not added as a disclaimer.

- **Health.** Hard floors no style can override: no calorie targets below safe minimums, no aggressive weight-loss rates, no comments on body or weight. Blunt styles are scoped to effort ("you said 3 workouts, you did 1"). If someone shows signs of disordered eating or over-exercise, the agent switches to a supportive tone, stops giving numbers, and suggests professional help. Optimizers are prone to over-training, so the agent also schedules rest days and watches for streak anxiety.
- **Mind & Meaning.** Stress and calm goals are wellness habits only (sleep, movement, journaling, practice). Any crisis signal gets a fixed response with crisis resources and pauses the agent's nudges in that area. Reset modes are always gentle and self-reported. If someone names drinking, gambling or substances in the time-back question, the agent offers support resources instead of managing it like a habit.
- **Relationships.** Shared features could be misused to monitor a partner. Both people opt in; either can unlink instantly with no reason given and no history left on the other side beyond "no longer connected"; location is never shared; witnesses see counts, not details.
- **Agent autonomy.** The agent acts only within the autonomy you set, and never beyond a hard ceiling: it can move your own calendar blocks, but anything that spends money, involves another person, or sends a message needs your approval, and in the MVP the agent never moves money. Every action is logged and can be undone in one tap.

## Risks

| Risk | Why it matters | Mitigation |
| --- | --- | --- |
| Nag fatigue | Apps that only nag get their notifications turned off | 3 notifications a day max; Sustain on auto; shrink after misses instead of escalating |
| Becoming a to-do app | Scheduling and to-do tools are a crowded market | Lead with goals, checks and the partner flow, not task lists |
| Gaming self-report | Users tap "done" to stop the nagging | Automatic checks where possible; no penalty for honest misses |
| Permission creep | An agent that edits your calendar feels invasive fast | Autonomy dial, a hard ceiling, an undo-able action log |
| Calendar clutter | Many new blocks crowd a busy week | Cap of 3 active goals; setup shows total weekly hours |
| Partner feels monitored | Shared checks can read as surveillance | Only shared commitments are checked; either person can unlink |
| Hermes per-user runtime | One server per user is heavy for a class project | Fallback to a single LLM API backend by end of week 2 |
| Screen Time entitlement delay | Gates several medium-strength checks | Apply now; fall back to one-tap or weekly questions |
| Body-doubling cost | Long voice sessions are expensive | MVP uses a timer plus check-ins every 20 minutes |
| "Why not ChatGPT tasks?" | ChatGPT can schedule reminders | It doesn't track goals, check, adjust, or coordinate two people |
| Drifting into a general assistant | We can't out-assist ChatGPT or Gemini, and the pitch gets blurry | Everyday skills are table stakes; every demo and screen leads with goals |
| Automation sprawl | Scheduled runs cost money and can pile up unread | Offer only after a repeat; auto-pause after 3 ignored weeks; per-user run cap |
| Agents spamming other people | A pushy user's agent becomes the annoying friend | Per-person weekly request cap; anyone can mute another person's agent |
| Voice mishears a change | A wrong reschedule or approval breaks trust fast | One-sentence read-back before acting; action log with undo |
| Voice cost and audio privacy | Live voice is billed per minute and sends audio to OpenAI | Live voice only for conversations; cheaper speech-to-text for check-ins; disclosed at setup; per-user caps |
| Website actions are slow or break | Clicking through sites fails more often than APIs, and logged-in sessions are sensitive | APIs and connectors first; live view with Take over; approval before any submit; no saved bank logins |

## Decisions that need you

Ordered by how much they change the build, each with my recommendation.

| # | Decision | Options | My recommendation |
| --- | --- | --- | --- |
| 1 | Money stakes | None / social only / real money pledges | Social only for MVP; money pledges add App Store and legal work, and few people opt in |
| 2 | What a witness sees | Kept/missed counts / full details | Counts only; you can share more per commitment |
| 3 | Default autonomy | Ask first / act and tell | Ask first in week 1, then offer act-and-tell |
| 4 | Patterns in the MVP | All 5 / a subset | Negotiate + Witness; Buddy if time allows; Request and Pod later |
| 5 | Demo storyline | Which modes to show end to end | Health · Build (strongest checks) + Partner · Sustain (headline coordination) + Work & Study · Find |
| 6 | Dating scope | Keep / drop / private-only | Keep, but no agent ever contacts a match |
| 7 | Shared commitments on auto | Standing rule approved once / confirm every week | Standing rule; only exceptions need approval |
| 8 | Evaluation for the class | None / demo only / small pilot | Small pilot with an eval set; graders may expect evidence it works |
| 9 | Name and brand | — | Needed before TestFlight, including the assistant's own name and voice; "Jarvis" is Marvel's, so internal shorthand only |
| 10 | Pricing | Out of scope / per person / per couple | Out of scope for the class; per-couple is the likely model |
| 11 | Screen Time entitlement | Apply now / skip | Apply this week |

## Milestones

Relative weeks until we confirm the deadline; each phase builds the next part of the loop.

1. **Week 1 · Foundations.** Fork the SwiftUI client, stand up 2 Hermes instances, create the Supabase schema, and write the commitment library for the 23 modes.
2. **Week 2 · Commit, Schedule, Check.** Onboarding, goal limits and priorities, EventKit booking, Apple Health checks, one-tap check-ins. Go/no-go on Hermes as the runtime.
3. **Week 3 · Show up and Adjust.** Heads-ups and first-step starts, miss handling and comeback wins, weekly review, Sustain on auto and wake-up.
4. **Week 4 · Working with others, voice, safety.** Partner invite, Negotiate and standing rules, Witness; voice layer; safety red-team set.
5. **Week 5 · Pilot.** TestFlight to 3–5 optimizer couples for one week; collect feedback; demo.
