---
name: feature-privacy-review
description: Review a single feature's handling of personal data before it ships — data inventory (what, why, where stored, who sees it, how long, which third parties and AI providers get it), consent and user controls, data minimization, AI-specific data risks, security basics, and a list of required changes plus questions for legal. Use when a spec touches personal, student, health, location, contacts, calendar, email or user-generated data, sends data to an AI model or third party, adds tracking, or when the user asks "privacy check", "is this compliant", "what data are we collecting", "GDPR/CCPA/FERPA/COPPA concerns".
---

# Feature privacy review

A product-level check of one feature, done by the PM team before launch. It finds problems and questions early; it is **not legal advice** and does not replace a lawyer for anything flagged high risk.
Follow `~/.claude/skills/pm-team/PROTOCOL.md`. Output: `pm/specs/<feature>/privacy-review.md`.

## Inputs

`pm/context.md` (users, platforms, constraints), the feature's `prd.md`, `ai-spec.md`, `tracking-plan.md`; the product's existing policies and docs (search for `PRIVACY*`, `AI-CONSENT*`, `ENCRYPTION*`, `SECURITY*`, `SECRETS*`, privacy policy pages); and the code paths that store or send data (models, API calls, analytics, logging).

## Steps

1. **Data inventory** — every piece of data the feature reads, creates, stores or sends:
   | Data | Example | Source | Purpose | Stored where | Encrypted? | Who can see it (users, staff, vendors) | Retention | Sent to third parties / AI providers | Sensitivity |
   Sensitivity: low / personal / sensitive (health, precise location, children's or student records, financial, biometric, contents of messages or documents).
2. **Purpose and minimization** — for each item: is it needed for the purpose? Can it be coarser (city not GPS), shorter-lived, on-device only, or dropped?
3. **Consent and notice** — does the user know, at the moment it matters, what's collected and why? Is consent needed and is it opt-in? Is it in the privacy policy? Can they say no and still use the core product?
4. **User controls** — can the user see, export, correct and delete this data? Does account deletion remove it everywhere, including backups, analytics and vendors, within a stated time?
5. **AI-specific** — what goes into prompts; which provider; is it retained or used for training (check the provider terms or contract — mark TBD if unknown); are prompts/outputs logged and for how long; can output reveal another user's data; can injected content cause data to leak.
6. **Third parties** — each vendor/SDK: what it receives, whether a data processing agreement exists (TBD if unknown).
7. **Security basics** — encryption in transit and at rest, access control (least privilege), secrets not in code or client, logs free of personal data.
8. **Special rules that may apply** — flag, don't conclude: users under 13 or 16 (COPPA/GDPR-K), student records (FERPA), EU/UK users (GDPR), California (CCPA/CPRA), health data (HIPAA only for covered entities, but treat as sensitive anyway), app store privacy labels (Apple nutrition labels, Google data safety). Each flagged one becomes a question for legal.
9. **Risk rating** per issue — high (sensitive data, no consent, or leak possible) / medium / low — and an overall rating.
10. **Output**:
    - **Must fix before launch** (each with the concrete change; these also go to `pm/raid.md` as issues and into build briefs as acceptance criteria)
    - **Should fix soon**
    - **Questions for legal / for the owner**
    - **Store labels and policy text to update**

## Quality bar

- Every row in the inventory has a retention period or `TBD — need:`.
- Every third party and AI provider is named, not "our vendors".
- No legal conclusion stated as fact ("this is GDPR compliant"); write "no issues found against this checklist" instead.
