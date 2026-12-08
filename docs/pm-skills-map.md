# PM Skills Map for Agents

What an agent needs to do PM work at each stage, what already exists, and what to improve or build.
Researched 2026-12-07.

## Existing libraries (what's out there)

| Library | Size | Strength | Weakness |
|---|---|---|---|
| **Anthropic `product-management` plugin** ([anthropics/knowledge-work-plugins](https://github.com/anthropics/knowledge-work-plugins/tree/main/product-management)) | 8 skills + connectors (Linear, Jira, Notion, Amplitude, Pendo, Figma, Slack…) | Polished (250–390 lines each), pulls real data through connectors | Thin coverage: no discovery interviews, no launch, no experiments |
| **deanpeters/Product-Manager-Skills** (8.3k ★, active) | ~90 skills | Deepest framework coverage (JTBD, OST, story mapping, EOL, PoL probes, SaaS metrics) | Framework-heavy, little tool/data wiring; many "advisor" skills overlap |
| **phuryn/pm-skills** (28.6k ★) | 72 skills in 9 plugins | Good breadth, has `pm-ai-shipping` (intended-vs-implemented) and data skills (SQL, cohorts, A/B) | Shorter skills; little stakeholder or delivery tracking |
| **Evermuse "Agentic user research"** (Anthropic directory) | ~45 skills | Every claim backed by verbatim customer quotes | Needs their MCP for the evidence part |
| Partner plugins | LaunchDarkly (flags, experiments, guarded rollouts), LaunchNotes (changelog, roadmap posts) | Real execution on live systems | Single-vendor |

**Already in your setup:** `pre-flight-check`, `winning-writing`, `pricing-teardown`, `icp-sharpener`, `gtm-plays-brainstorm`, `deep-research-gtm`, `emotional-message-pause`, Nimble `competitor-intel` / `competitor-positioning` / `company-deep-dive` / `meeting-prep`, Granola (meeting transcripts).

Legend: ✅ good skill exists · 🟡 exists but weak or missing a key piece (improve) · ❌ nothing solid (create)

---

## 1. Discover — "What problem is worth solving?"

PM needs: frame the problem, talk to users, make sense of evidence, find which assumptions could kill the idea.

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| Problem framing | ✅ | deanpeters `problem-statement`, `problem-framing-canvas` | — |
| Interview prep + script | ✅ | deanpeters `discovery-interview-prep`, phuryn `interview-script` | — |
| Interview summary | 🟡 | phuryn `summarize-interview` | Wire it to Granola transcripts so it quotes what was really said, with links |
| Research synthesis | ✅ | Anthropic `synthesize-research` | Add a "confidence" column (n of users, how direct the evidence is) |
| Feedback / ticket mining | 🟡 | deanpeters `voice-of-customer-miner`, phuryn `analyze-feature-requests` | Neither runs continuously; needs a weekly digest that flags new themes |
| JTBD, personas, journey map | ✅ | deanpeters `jobs-to-be-done`, `proto-persona`, `customer-journey-map` | — |
| Assumption mapping | ✅ | deanpeters `assumption-mapping`, phuryn `identify-assumptions-*` | — |
| Experiment / probe design | ✅ | deanpeters `pol-probe`, phuryn `brainstorm-experiments-*` | — |
| **Usability test plan** (tasks, success criteria, script for a prototype) | ❌ | — | **Create.** Interview scripts exist; task-based usability scripts don't |

## 2. Strategy — "Where do we play and how do we win?"

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| Market sizing | ✅ | deanpeters `tam-sam-som-calculator`, phuryn `market-sizing` | — |
| Competitive analysis | ✅ | Anthropic `competitive-brief` + Nimble `competitor-intel` (live data) | — |
| Positioning | ✅ | deanpeters `positioning-statement`, `message-house` | — |
| Vision + strategy | ✅ | phuryn `product-vision`, `product-strategy`; deanpeters `product-strategy-session` | — |
| Business model / pricing | ✅ | phuryn `business-model`, `pricing-strategy`; your `pricing-teardown` | — |
| Strategy red-team | ✅ | phuryn `strategy-red-team`, `pre-mortem` | — |

Strategy is the best-covered stage. Install, don't build.

## 3. Decide & prioritize — "What do we do first, and what do we say no to?"

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| Prioritization (RICE, ICE, Kano…) | ✅ | deanpeters `prioritization-advisor`, phuryn `prioritization-frameworks` | — |
| OKRs / north star | ✅ | phuryn `brainstorm-okrs`, `north-star-metric` | — |
| Roadmap | ✅ | Anthropic `roadmap-update` (Now/Next/Later, reads tracker) | — |
| Incoming request triage ("can we just add…") | 🟡 | deanpeters `incoming-request-advisor` | Make it output a reply draft + roadmap impact, not just advice |
| **Decision record** (what we decided, options, why, who, revisit date) | ❌ | — (deanpeters `decision-rights-matrix` is who decides, not what was decided) | **Create.** Agents forget decisions between sessions; this is their memory |

## 4. Define — "What exactly are we building?"

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| PRD / spec | ✅ | Anthropic `write-spec`, deanpeters `prd-development` | — |
| User stories + acceptance criteria | ✅ | deanpeters `user-story`, `user-story-splitting`, `epic-breakdown-advisor` | — |
| Story mapping | ✅ | deanpeters `user-story-mapping` | — |
| Test scenarios / edge cases | ✅ | phuryn `test-scenarios` | — |
| PRD red-team | ✅ | Evermuse `red-team-prd` | — |
| **AI feature spec + eval plan** (what good output is, eval cases, safety risks, fallback when the model fails) | ❌ | — | **Create.** No PM library covers this, and it's exactly what `evals/`, `AI-EVALS.md`, `AI-SAFETY.md` already do in this repo |
| **Agent-ready build brief** (turn a spec into a task a coding agent can run: files, done-criteria, what not to touch) | ❌ | — | **Create.** PMs now hand work to agents, not only engineers |
| **Tracking plan** (events, properties, which metric each answers) | ❌ | — (deanpeters `launch-metrics` lists metrics, not events) | **Create** |
| Privacy / consent review of a feature | 🟡 | phuryn `privacy-policy` (legal doc only) | Create a feature-level review: what data, who sees it, consent, retention. This repo's `AI-CONSENT.md` / `ENCRYPTION.md` show the shape |

## 5. Deliver — "Is it getting built right, on time?"

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| Sprint planning | 🟡 | Anthropic `sprint-planning` (94 lines, the thinnest of the 8) | Add carryover analysis and a goal check against the roadmap |
| Backlog refinement | ✅ | deanpeters `backlog-refinement-advisor` | — |
| Intended vs. implemented | ✅ | phuryn `intended-vs-implemented` | — |
| **Risk & dependency register** (RAID: risks, assumptions, issues, dependencies, with owners and dates) | ❌ | — | **Create.** Ask "what's blocking launch?" and get a dated list |
| Meeting → decisions & action items | 🟡 | phuryn `summarize-meeting`, Granola notes | Feed action items into the decision record and RAID list |

## 6. Launch — "Is it ready, and does everyone know?"

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| Release readiness checklist | ✅ | deanpeters `release-readiness` | — |
| Launch plan / GTM | ✅ | deanpeters `launch-plan`, phuryn `gtm-strategy`, your `gtm-plays-brainstorm` | — |
| Release notes / changelog | ✅ | phuryn `release-notes`, LaunchNotes | — |
| Press release / FAQ (working backwards) | ✅ | deanpeters `press-release` | — |
| Staged rollout + kill switch | ✅ | LaunchDarkly `guarded-rollout` (if you use flags) | — |
| Sales / support enablement | 🟡 | deanpeters `battle-card-builder`, `sales-value-narrative` | Missing a support FAQ / known-issues pack |

## 7. Measure & learn — "Did it work? What next?"

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| Metrics review | ✅ | Anthropic `metrics-review` (reads Amplitude/Pendo) | — |
| A/B test analysis | ✅ | phuryn `ab-test-analysis` | — |
| Cohort / retention | ✅ | phuryn `cohort-analysis`, deanpeters `retention-diagnostic-advisor` | — |
| SQL for PMs | ✅ | phuryn `sql-queries` | — |
| Retro | ✅ | phuryn `retro` | — |
| **Post-launch review** (expected vs. actual against the PRD's success metrics, then keep / iterate / kill) | ❌ | — | **Create.** Closes the loop back to the spec; nothing ties launch results to the original goals |
| Sunset / end-of-life | ✅ | deanpeters `eol-*` (6 skills) | — |

## 8. Communicate — happens at every stage

| Skill | Status | Best existing | What to improve / build |
|---|---|---|---|
| Stakeholder update | ✅ | Anthropic `stakeholder-update` | — |
| Stakeholder mapping | ✅ | deanpeters `stakeholder-mapping` | — |
| Pre-send check | ✅ | your `pre-flight-check` | — |
| Writing quality | ✅ | your `winning-writing` | — |
| **Exec decision memo** (one page: ask, options, recommendation, risk) | 🟡 | Anthropic `stakeholder-update` covers status, not asks | Create, or add a "decision ask" mode to stakeholder-update |

## 0. Glue — makes the rest work together

| Skill | Status | Notes |
|---|---|---|
| Navigator / router ("which skill now?") | ✅ | deanpeters `pm-skills-navigator` |
| **Product context file** (product, users, metrics, current bets, glossary — read by every other skill) | ❌ | **Create.** Every library makes each skill re-ask "what's your product?". One shared context file fixes that |
| PM skill creator | ✅ | deanpeters `pm-skill-creator`, Anthropic `skill-creator` |

---

## Status (2026-12-07)

All 9 ❌ skills are built, plus a 6-agent PM team that uses them, in [`pm-team/`](../pm-team/README.md) (installed into `~/.claude` by `pm-team/install.sh`). Start with `/pm-team set up` in any project. The 7 improvements below are not done yet.

## What to build (9 new skills, 7 improvements)

**Create, in priority order:**

1. **`product-context`** — shared context file every skill reads. Do this first; it makes every other skill better.
2. **`ai-feature-spec`** — AI feature PRD with eval cases, failure modes, safety risks and fallback. Biggest gap in the market, and you already have the source material in `evals/` and `AI-SAFETY.md`.
3. **`agent-build-brief`** — spec → task a coding agent can run without guessing.
4. **`decision-record`** — log of product decisions with reasons and revisit dates.
5. **`post-launch-review`** — PRD success metrics vs. actual results → keep / iterate / kill.
6. **`tracking-plan`** — events and properties, each tied to a metric.
7. **`raid-log`** — risks, assumptions, issues, dependencies with owners and dates.
8. **`usability-test-plan`** — task-based prototype test script.
9. **`feature-privacy-review`** — data, consent, retention check per feature.

**Improve:** `summarize-interview` (Granola + quotes), `voice-of-customer-miner` (weekly digest), `incoming-request-advisor` (reply draft), Anthropic `sprint-planning` (carryover), `summarize-meeting` (feeds decisions/RAID), enablement (support FAQ), `stakeholder-update` (decision-ask mode).

**Install as-is rather than rebuild:** Anthropic `product-management` plugin as the base (it's connector-aware), plus the deanpeters skills named above for discovery, strategy and EOL.
