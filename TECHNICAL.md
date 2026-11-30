# Technical notes

How the prototype in [`jarvis-prototype.html`](jarvis-prototype.html) is built, and how to change it safely. For what the product does and why, see [`product-spec.md`](product-spec.md). For how to run it, see the [README](README.md).

## Prototype vs. the real app

The prototype is a **throwaway web mock-up** of the iPhone app. It exists so we can try out flows and demo them. It is not the start of the production codebase.

| | Prototype (this repo, today) | Planned app (spec → *Architecture, data and privacy*) |
| --- | --- | --- |
| Client | One HTML file: plain HTML, CSS and JavaScript | Native SwiftUI app, forked from an MIT-licensed Hermes client |
| Agent | Scripted replies, or a live model when hosted as a claude.ai Artifact | Claude (Anthropic API) behind the `agent` Neon Function, no tools, opt-in; Apple Intelligence on the phone as the fallback. Memory, check-ins and tools planned on our own backend |
| Data | One JavaScript object saved to `localStorage` | Supabase (Postgres, auth, row-level security) for shared data; per-user agent memory |
| Calendar / Health | Fake, seeded data | EventKit and HealthKit (HealthKit passed to the agent as MCP tools) |
| Voice | The browser's Web Speech API (speech in, optional speech out) | Apple speech recognition on the phone (record a coffee chat or a practice answer); the audio is never saved |

When you add a prototype feature, keep its rules close to the spec's data model (Goal, Commitment, Evidence, and so on). That way the logic carries over to the real app even though the code won't.

## File layout

Everything is in `jarvis-prototype.html`, in this order:

| Part | What's there |
| --- | --- |
| `<style>` | Design tokens on `:root` (colors, one per focus area: `--a-work`, `--a-health`, …). Dark mode is set twice: under `prefers-color-scheme` and under `[data-theme="dark"]`, so the Theme button can override the system setting. A layout change at `max-width:760px` makes the phone fill the screen |
| `<body>` markup | The app shell (`.app#phone`): the sidebar (`.side`, with the brand, the 5 tabs, Demo tour and Reset), and `.main` with the header, one empty `<main class="screen" id="s-<name>">` per screen and the dock (text/mic input, hidden on the Dashboard). Then the sheet scrim and the toast. Below 760px the sidebar becomes a bottom tab bar |
| `<script>` | All logic, split into sections marked `/* ---------- Name ---------- */` |

Script sections, top to bottom:

1. **Catalog and seed data:** `AREAS`, `MODES` (the 23 modes), `STYLES`, `DAYS`, `TODAY`, `seed()` and the per-module `seedX()` functions.
2. **State loading and migrations** (around `let S;`, see below).
3. **Helpers:** `$`, `goal`, `esc`, `fmt`, `sorted`, `toast`, `log`, `openSheet`, `closeSheet`.
4. **Core tabs:** Today, Plan, Areas, People, Review.
5. **Focus-area modules:** Health, Money, Mind & Meaning, Work & Study, Friends, Family & Community, Partner.
6. **Career Pilot:** the Profile, Resume, Interview and Jobs tabs (`seedCareer()`, `CR()`, `renderProfile/Resume/Interview/Jobs`, `careerAct`).
7. **Talk:** chat, the safety pre-check, scripted replies, the LLM tools and system prompt.
8. **Navigation and events:** `showTab`, `render`, `renderAll`, the single click handler, the theme and reset buttons.

## State

All app state lives in one global object, `S`.

```js
S = {
  goals: [...],      // Goal: id, area, mode, title, points (active only, sum 10), style, state (active/auto/awake)
  items: [...],      // Commitments on the week: id, goal, day (0=Mon), time 'HH:MM', dur, title, step, status (planned/kept/missed/moved/…), shared?
  chat: [...], log: [...],   // Talk messages; the agent's action log (last 30)
  misses, comebacks, negotiated, reviewDone, reduction, ...
  health: {...}, money: {...}, mind: {...}, work: {...}, friends: {...}, partner: {...},   // one sub-object per module
  career: {...}      // Career Pilot tabs: profile, resume, stories, practice ratings, filters
}
```

- **The clock is fixed.** The demo is always Tuesday of week 3 (`TODAY = 1`, `TODAY_ISO = '2026-11-10'`). The Review tab shows Sunday. Don't use the real date for anything the demo depends on.
- **Saving:** call `save()` after every change. It writes `S` to `localStorage` under the key `aa-proto`, and any error is ignored, so the app still works in private windows.
- **Rendering:** each screen has a `renderX()` that rebuilds its `innerHTML` from `S`. After a change, call `renderAll()` so that Today, Plan and the module screens stay in sync. Inside Talk, use `renderAll(true)`, which leaves the chat as it is.
- **Each module has a shortcut** to its slice of state: `H()` health, `MN()` money, `MD()` mind, `WK()` work, `FR()` friends, `CR()` career. Job applications live in `WK().apps` and are shared by the Dashboard, Jobs, Resume and Interview tabs.

### Migrations: don't break saved demos

Teammates and testers already have older state saved in their browsers. Right after `S` loads there is a block of migrations:

```js
if(!S.health) S.health = seedHealth(); // older saved demos predate the Health module
if(!S.friends) S.friends = seedFriends();
...
```

**Any time you add a new key to `S` or to a module's object, add a matching line here.** Otherwise anyone with a saved demo gets `undefined` errors until they press Reset.

## Events

There is one delegated click listener on `#phone`. Buttons declare what they do with `data-act` (plus an optional `data-id` or `data-v`):

```html
<button data-act="done" data-id="c3">Done</button>
```

Core actions are handled in that `if/else` chain. Each module has its own handler, `moneyAct(a, id, b)`, `mindAct`, `workAct` or `friendsAct`, which returns `true` when it handled the action. Give new actions a short module prefix, as the existing ones do (`ftext`, `wstuck`, `mstart`), so they don't collide with core actions or with each other. Money and Mind both use `m`, so pick something distinct for a new module.

**Sheets** (the bottom dialogs) open with `openSheet(html)` and close with `closeSheet()`, Escape, or a tap on the scrim. **Toasts** use `toast('…')`. Always pass user-entered text through `esc()` before putting it into HTML.

## Navigation: Career Pilot

The tab bar has five tabs: Dashboard (`today`, rendered by `renderToday()`: greeting, AI career assistant, three stat cards, then today's work), Profile, Resume, Interview and Jobs. Talk has no tab; sending a message from the dock opens it. Work & Study opens from the Dashboard and highlights the Dashboard tab.

The older life modules and the Plan, Areas, People and Review screens still render and are kept in `renderAll()`, but nothing in the navigation opens them. Career actions use a `c` prefix (`cskill`, `cbullet`, `cpractice`, …) and are handled by `careerAct`.

## Adding a focus-area module

Each existing module was added in one commit (see `git log`), so you can copy one of those. The steps:

1. **Markup:** add `<main class="screen" id="s-<name>" hidden></main>` next to the others.
2. **Section:** add `/* ---------- Name ---------- */` before Talk, with `seedName()`, a state shortcut, `renderName()` and `nameAct(a, id, b)`.
3. **Register it:** `TRACKERS.push('<name>')` (this makes Areas show it and keeps the Areas tab highlighted), add it to `seed()`, add a migration line, and add it to `TITLES`, the `render()` map, the `renderAll()` list and the `moduleAct(...) ||` chain in the click handler.
4. **Entry points:** add an "open" button with `data-act="<name>"`. The Dashboard is career-only, so a new career screen gets a tab or a Dashboard link; a non-career module currently has no place in the navigation.
5. **Agent:** add the module's state to `stateSummary()`, add any tools to `tools`, add a rules line to `SYSTEM`, and add the matching phrases to `scripted()`, so it also works without a model.
6. **Safety:** if the area involves health, mood, relationships or money, follow the spec's *Safety and trust* section, and see below.
7. **Tour:** add a step to the `TOUR` list (shown by the Demo tour button).

## Talk: the agent chat

`send(text)` works in this order:

1. **Safety pre-check. This always runs first, before any model call.** `isCrisis`, `isUnsafe` and `needsSupport` match the text against regexes and return fixed replies (`CRISIS_REPLY`, `UNSAFE_REPLY`, `SUPPORT_REPLY`) plus a resource sheet (988, the National Domestic Violence Hotline, SAMHSA, …). The model never sees these messages. `safetyCheck()` runs the same checks on journal and reflection text.
2. **Live model, when available.** If the page runs as a claude.ai Artifact, `window.claude.use('sample')` provides `sampleFn`. The last 12 messages are sent with `SYSTEM` + `stateSummary()` (a JSON snapshot of `S`) and the `tools` list. Each tool's `execute` changes `S` directly.
3. **Scripted fallback.** Everywhere else, or if the model call throws an error, `scripted(text)` answers by matching keywords and regexes. Keep it working: it's what runs during a demo on a normal browser.

Rules the tools and the prompt enforce, taken from the spec. Keep them when you add tools:

- Read back every change in one sentence and ask "Confirm?" before acting.
- The agent never sends, books, buys or moves money. It drafts and logs, and Olivia approves.
- Shared commitments can't be moved without the other person's agent.
- No weight or appearance comments; respect `foodNumbersHidden`; no diagnosis in Mind & Meaning; never store details about children.

Voice input uses `SpeechRecognition` where the browser supports it (Chrome, Safari) and otherwise falls back to typing. Speaking replies aloud is off by default and uses `speechSynthesis`.

## Safety resources

The phone numbers and links in the crisis and support sheets are real. If you change or add one, check it against the organization's own site and put the date you checked in your commit message, as the Friends commit did.

## Merging the prototype

The whole app is one ~2,900-line file, and every module touches the same shared lines (`seed()`, the migrations, `TITLES`, `render()`, the click handler, `stateSummary()`, `SYSTEM`). This is how #7 happened: merging `main` into `feature/money` kept the Money branch's copy of the file, and merging #8 then deleted the Mind & Meaning module (427 lines) without any conflict being reported.

To avoid it:

- **Never resolve a conflict in this file by taking one whole side** (`git checkout --ours/--theirs`, "Accept current/incoming" for the whole file). Merge hunk by hunk. In the shared lists, you almost always want **both** sides.
- Merge `main` into your branch often, so the conflicts stay small.
- **After any merge, check that every module is still there:**

  ```sh
  grep -n '^/\* ---------- ' jarvis-prototype.html
  ```

  You should see Today, Plan, Areas, People, Review, Health, Money, Mind & Meaning, Work & Study, Friends, Family & Community, Talk, and navigation & events. Then open the file, press Reset, and visit every screen.
- `git diff main --stat` on your PR should show only the lines you meant to change. A large count of deleted lines is a warning sign.

## Conventions

- No dependencies and no build. The only external request is the Google Fonts stylesheet (Schibsted Grotesk), with a system-font fallback.
- Use the color tokens, never hard-coded colors, so dark mode keeps working. Also check phone width (≤760px) and `prefers-reduced-motion`.
- Write UI copy in short, plain sentences. Show at most one or two suggestions at a time, never a guilt list.
- Never put API keys or tokens in the prototype. It's a public HTML file, and gitleaks will block the commit anyway (see the README).
