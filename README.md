# Jarvis — Accountability Agent

A voice-driven **accountability agent** for iPhone. You tell it what you want to change. It books the work on your calendar, helps you start, checks whether you did it, and changes the plan when you don't.

> "Jarvis" is our internal codename only. It's Marvel's name, so the product needs a real name before TestFlight (see *Decisions that need you* in the spec).

This repo holds the **product spec** and a **clickable web prototype** of the iPhone app. The native SwiftUI app and its agent backend haven't been built yet. The spec describes the plan for them.

| File | What it is |
| --- | --- |
| [`product-spec.md`](product-spec.md) | The product spec (v0.3): problem, research, the Commit → Schedule → Show up → Check → Adjust loop, the 6 focus areas and 23 modes, requirements (FR-1 to FR-34), architecture, safety, risks and milestones |
| [`jarvis-prototype.html`](jarvis-prototype.html) | The prototype: one self-contained HTML file with an iPhone-sized UI, demo data for one week, and an optional live AI chat |
| [`TECHNICAL.md`](TECHNICAL.md) | How the prototype works inside, and how to add to it without breaking other people's work |

## Run the prototype

There is no build step and nothing to install.

- **Quickest:** open `jarvis-prototype.html` in any modern browser (double-click it).
- **From a local server**, for example if your browser limits files opened from disk:

  ```sh
  python3 -m http.server 8000 --bind 127.0.0.1
  ```

  Then open <http://localhost:8000/jarvis-prototype.html>.

On a wide screen you'll see a phone on the right and a guided tour on the left. On a phone-width screen the app fills the whole screen. Everything you do is saved in your browser, so a reload picks up where you left off. **Reset the demo**, under the tour, starts over.

The Talk tab uses scripted replies, so it works offline. It switches to a live model only when the file is hosted as a claude.ai Artifact (see [TECHNICAL.md](TECHNICAL.md#talk-the-agent-chat)).

## What to try

The demo follows Maya, an optimizer in week 3, on a Tuesday. The tour panel lists these steps too:

1. **Today:** start the 9:00 block and turn on body doubling. Mark it done, tap "Can't today" on the 6:30pm workout, then keep tomorrow's session for a comeback win.
2. **People:** play Sam's Friday conflict to watch two agents renegotiate date night.
3. **Areas:** try adding a fourth active goal. The cap is 3.
4. **Review:** do the weekly review and the time-back question.
5. **Talk:** "Move tonight's workout, I have a late meeting." or "I want to buy a new jacket for $90."
6. **Focus-area screens** (opened from Today or Areas):
   - **Health:** weekly workouts, sleep goal and food log.
   - **Money:** emergency fund, 48-hour wait list, bills, monthly review, 50/30/20 budget, money basics and a quiz.
   - **Mind & Meaning:** breathing sessions, check-ins, reflection and patterns.
   - **Work & Study:** focus sessions, top 3, "I'm stuck", job-search tracker and interview prep.
   - **Friends, Family & Community:** your circle, birthdays, events and repairing a relationship.
   - **Partner:** Find (dating), Build (a big step), Sustain (date night and a weekly check-in) and Reset (reconnect after a fight).
7. **Theme** (top right): pick Light, Dark, Sage, Sand, Ocean or Plum, or match your phone.

## Status

| Focus area | Prototype screen |
| --- | --- |
| Work & Study | ✅ |
| Health | ✅ |
| Mind & Meaning | ✅ |
| Friends, Family & Community | ✅ |
| Money | ✅ |
| Partner | ✅ |

The next milestones (the SwiftUI client, Hermes Agent, Supabase) are in the spec under *Milestones*.

## Working on this repo

- Branch from `main` as `feature/<area>` or `fix/<thing>`, then open a pull request. Mention the issue it closes (`Resolves #N`).
- The whole prototype is **one file**, so merges conflict easily. Read [Merging the prototype](TECHNICAL.md#merging-the-prototype) before you merge `main` into your branch. A bad merge silently deleted the Mind & Meaning module once (#7).
- Check your change in both light and dark mode and at phone width before you open the PR.

## Secret scanning

[gitleaks](https://github.com/gitleaks/gitleaks) checks for API keys, tokens and passwords in two places:

- **On every push and pull request:** the `gitleaks` GitHub Action scans the full history and fails if it finds a secret.
- **Before each commit and each push, on your machine:** the pre-commit hook scans what you're committing, and the pre-push hook scans the commits you're about to send to GitHub, which catches anything committed with `--no-verify`. Install gitleaks (`brew install gitleaks` on macOS), then turn on both hooks once per clone:

  ```sh
  git config core.hooksPath .githooks
  ```

If it flags something that isn't a secret, add the fingerprint it prints to `.gitleaksignore`. `.env` files are already ignored by git. Keep keys in them, never in the prototype.
