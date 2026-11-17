# AI Consent

<!-- Write this file by hand (course requirement). Replace each checklist with your own words.
     Source: docs/ai-checkpoint-notes.md ("Data policies"), with links to Apple's pages. -->

## What we found in the AI providers' data policies

<!-- Facts: Apple on-device: nothing leaves the phone; no Private Cloud Compute used; no
     training on private data without opt-in (cite the Apple links in the notes).
     Hermes path: our Neon function (stores only hourly counts) → Agent37 → model provider.
     Agent37: no prompt storage, metadata logs 30 days, no training. Model: OpenAI or
     Anthropic business API: no training by default, kept up to 30 days (ZDR possible).
     Details + links: docs/ai-checkpoint-notes.md. Confirm which one and that it's an API key.
     Prototype: claude.ai's policy (not looked up). -->

## How we tell users what happens to their data

<!-- Facts: Profile → "Where your AI runs" (AIPrivacyCard.swift): off by default; turning on
     shows Sent / Never sent / Where it goes, then "Turn on" or "Keep it on my iPhone"; can
     switch back any time; AI label says which AI wrote each answer; Help has a
     "Where does my data go" answer; name removed on the phone.
     Your call: why this beats a terms-of-service checkbox. -->
