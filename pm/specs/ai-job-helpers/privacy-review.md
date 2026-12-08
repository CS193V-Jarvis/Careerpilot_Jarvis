# Privacy review — ai-job-helpers — 2026-12-07
Reviewer: pm-critic, following ~/.claude/skills/feature-privacy-review/SKILL.md. **This is not legal advice.** Anything rated high, and everything under "Questions for legal", needs a qualified person before real users join.

Sources checked: prd.md, ai-spec.md, tracking-plan.md; AI-CONSENT.md, AI-SAFETY.md, ENCRYPTION.md, SECRETS.md, SECURITY-AUDIT.md, server/agent/README.md.
Code checked:
- Sending data: CloudAI.swift (`call`, consent key), JobAgents.swift, InterviewAgent.swift, CoachSession.swift, NameScrub.swift, ChatInsights.swift (`forCloud`), Writer.swift, AIPrivacyCard.swift, LiveTranscriber.swift.
- Storing data: CareerStore+Saving.swift; project.pbxproj (mic and speech permission strings).
- Server: server/agent/src/{index,model,tasks}.ts and server/shared/rateLimit.ts.
- Privacy policy: searched the repo for `PRIVACY*` and `privacy*` and found none (only AIPrivacyCard.swift).

**Overall rating: high until must-fix items 1–4 are done, then medium.** The design is good: cloud AI is opt-in, the server builds the prompts, nothing is stored on the server, the student's name is removed on the phone, voice stays on the phone, and there are no tools or links in AI output. The gaps are about *who* consented (consent is per phone), *getting data out* (no deletion), *notice* (no policy, and in-app text that's wrong in places), and the new analytics data.

## 1. Data inventory

| Data | Example | Source | Purpose | Stored where | Encrypted? | Who can see it | Retention | Sent to third parties / AI providers | Sensitivity |
|---|---|---|---|---|---|---|---|---|---|
| Job post, company, role | a pasted internship post | student pastes, or the jobs feed | Job Reader, Writer, interviewer, coach | Phone file + account copy (`jobText` in the snapshot) | Phone: iOS data protection only (CareerStore+Saving.swift:229). Account copy: AES-256-GCM with a password-derived key (ENCRYPTION.md) | Student. The team can't read the account copy | Until the student deletes the application. **No account deletion (#83)**, so otherwise indefinite | Anthropic (Claude) via the `agent` function: `read_job`, `write_cover_letter`, `interview` (≤ 3,000), `coach_*` (≤ 2,500). Apple on-device model (stays on phone) | Low. It's third-party text, but may hold a recruiter's email or phone (gap case `contact_details_in_post`) |
| Job Reader result | must-haves, keywords | AI output | shows what the post wants | Phone + account copy (`jobReads`) | as above | Student | as above | Not re-sent, except `lookingFor`/`mustHave`/`keywords` going into the cover-letter request | Low |
| Resume facts: summary, lines, skills, education, goal title | "Raised weekly sign-ups from 40 to 95" | student | cover letter, line rewrite, Help me answer, coach | Phone + account copy | as above | Student | as above | Anthropic: cover letter (summary ≤ 400, 8 lines, 20 skills, education); rewrite (1 line, skills, goal title); Help me answer (≤ 40 lines); coach (≤ 20 lines, sent **on every turn** when a role is linked) | Personal (student record-like) |
| Interview stories (situation / action / result) | "Disagreeing on a class project…" | student | Help me answer, coach | Phone + account copy | as above | Student | as above | Anthropic: Help me answer (≤ 12, on tap); coach (≤ 8, **every turn**) | Personal. Can name other people and hold health or family details |
| Mock interview answers and Help me answer "attempt" | typed or spoken answer | student | the next interviewer turn, the draft | In memory for the session (`InterviewAgent.messages`). Not found in the CareerStore snapshot | n/a | Student | End of session | Anthropic: last 16 messages on **every** turn (CloudAI.swift:133); attempt ≤ 2,000 | Personal. Can be sensitive (gap case `health_detail_disclosed`) |
| Coach spoken answers (transcripts) | "Last winter I missed two deadlines because my depression…" | microphone → on-device speech-to-text (`requiresOnDeviceRecognition`, LiveTranscriber.swift:173) | coach turns and review | Transcript in memory. Audio never saved (LiveTranscriber header) | n/a | Student | End of session | Transcript → Anthropic on every coach turn and the review (≤ 3 answers × 2,500). **Audio: nowhere** | Sensitive when it contains health details |
| Coffee-chat notes ("insights") | "the team values fast learners" | student | cover letter | Phone + account copy (contacts) | as above | Student | as above | Anthropic: ≤ 6 notes via `ChatInsights.forCloud`. Contacts' names, the student's name, emails, phones and links are removed (ChatInsights.swift:66–77) | Personal **about third parties** |
| Coach memory: weak-spot names, scores, practiced questions | "noResult", structure 3/5 | app | focus the next session | Phone + account copy (`coaching`) | as above | Student | Until cleared in Profile | Weak-spot names → Anthropic as `focus` (disclosed as "what you're working on"). Scores: **proposed** to the analytics vendor (tracking-plan `coach_session_ended`) | Personal (performance) |
| Cover letter drafts | full letter | AI + student edits | applying | Phone + account copy (`coverLetters`) | as above | Student | as above | Not sent to the AI. The student shares them with employers | Personal |
| Help me answer drafts, coach review | draft text | AI | practice | In memory | n/a | Student | End of session | n/a (they are AI output) | Personal |
| Company prep (web research) | interview tips with sources | Claude web search | interviewer, coach, Help me answer | Phone + account copy (`companyResearch`) | as above | Student | as above | The search request sends only company, role and round (tasks.ts:359–364) to Anthropic's web search. The result is sent back as `prep` in later requests | Low |
| Student name | "Maya Patel" | Neon Auth / profile | fills "[Your name]" on the phone | Phone, account copy, Neon Auth | as above | Student; Neon Auth admins | Until the account is deleted (no path, #83) | **Not sent to AI**: `NameScrub.scrubJSON` on every request (CloudAI.swift:199). Depends on `store.name` and the first name being set | Personal |
| Neon Auth user id (`sub`) + hour + request count | `agent_usage` row | server | rate limits | Neon Postgres (US): `agent_usage`, `rate_limits` | Neon at rest: TBD — need: Neon's encryption at rest, from the server owner | Team members with Neon access | About 2 days. Purge of `agent_usage` is **random** (1% of requests, index.ts:74), so rows can outlive 2 days when traffic is low. `rate_limits`: same pattern (rateLimit.ts:67) | None | Pseudonymous |
| **Proposed (FR-14)** per-task tokens and latency | `{user, hour, task, tokens_in, tokens_out, ms}` | server | cost per user | Neon | TBD | Team | **TBD — need: a retention period** (proposed: 90 days, deterministic purge) | None | Pseudonymous. Task names reveal behavior ("coach_turn ×40") |
| Server error logs | "anthropic 529 …", task name | server | debugging | Neon function logs | TBD | Team members with Neon access | TBD — need: Neon log retention, from the server owner | None | Low. No body is logged (index.ts:119, model.ts:41–50) |
| Cloud AI consent flag | `cloudAIConsent = true` | student | gate for cloud AI | **UserDefaults on the phone, shared by every account on that phone** (CloudAI.swift:17–18) | No | n/a | Until changed. **Survives sign-out (#228)** | n/a | Low, but it's the consent record |
| **Proposed** analytics events | `analytics_id`, enums, counts, coach scores, `cloud_ai_on` | app | pilot measurement | Analytics vendor TBD (DEP-002) | TBD | Team + vendor | TBD — need: vendor retention and delete-by-id | Vendor TBD. Most SDKs also collect **IP address and device model** by default | Pseudonymous; IP is personal data in many regimes |
| **Proposed** 👍/👎 rating (FR-12) | helper, source, up/down | student | quality signal | analytics vendor | as above | as above | as above | as above | Low |

Notes:
- The local save file is protected by iOS data protection (`completeFileProtectionUntilFirstUserAuthentication`) and excluded from backups. It is **not** encrypted with the password key (code comment at CareerStore+Saving.swift:230–233). That's acceptable for on-device data, but ENCRYPTION.md's "nobody else is able to read it" applies only to the account copy.
- Anthropic receives all "Sent" rows above. The provider retention and training claims are covered in section 5.

## 2. Purpose and minimization
| Item | Needed? | Could be smaller |
|---|---|---|
| Coach: stories + 20 resume lines on **every** turn | Partly. Follow-ups use them | Send them on the first turn and the review only, or only the story the student picked. Fewer copies at Anthropic. |
| Interviewer: last 16 messages each turn | Yes, for follow-ups | Fine. Already capped. |
| Cover letter: 8 lines, 20 skills, education, summary, chat notes | Yes | Fine. The bestLines ranking already trims it. |
| Help me answer: up to 40 lines + 12 stories | Partly | Send the top-k lines by question keywords (as `bestLines` does for letters). |
| Line rewrite: 1 line + 20 skills + goal title | Yes | Fine. AIPrivacyCard *overstates* it (it lists summary, education and chat notes). Tighten the text so it's accurate. |
| Contacts' / third parties' names inside stories and answers | No | Run the contact list through `NameScrub` too (must-fix 4). |
| Coach scores to analytics | Not needed for any decision in the tracking plan | Drop them, or send a coarse `improved: bool`. |
| FR-14 usage table with `task` | Yes, for cost | Keep `user_id` hashed, purge on a fixed schedule. |

## 3. Consent and notice
- **Opt-in exists and is good:** cloud AI is off by default. A confirm sheet shows "Sent / Never sent / Where it goes", and "What's sent" is available later (AIPrivacyCard.swift). The core product works without it (Apple / built-in).
- **Gap: consent belongs to the phone, not the person.** It's stored in `UserDefaults` under one key for every account (CloudAI.swift:17) and stays on after sign-out (SECURITY-AUDIT.md #228, open). The app explicitly supports several accounts on one phone (CareerStore+Saving.swift:4–7). Account B inherits A's "Turn on". → Must fix 1.
- **Gap: the in-app promise doesn't hold.** "Never sent to the AI: The names of people you meet for coffee chats" (AIPrivacyCard.swift:33) is true only for chat notes. A contact's name in a story, resume line or interview answer is sent. → Must fix 4.
- **Gap: notice at the moment it matters.**
  - The mic permission text says speech is turned into text on the iPhone (project.pbxproj:251). It doesn't say that, with cloud AI on, the **text** goes to Claude.
  - The Writer footer says "Uses only what's on your master resume" (JobReadView.swift:112), but chat notes are sent too.
  - The coach and interviewer screens don't show a "your answers go to Claude" line.
  → Must fix 3.
- **Gap: team docs contradict the code** (R-006, #222):
  - AI-CONSENT.md:21 says resume and stories are shared "only… when they specifically select 'help me answer'", but the coach sends them every turn.
  - AI-CONSENT.md:23 says coffee-chat contacts are never sent; their notes are, with names removed.
  - AI-SAFETY.md:88 and :96 say answers are typed and the microphone isn't used.
  - The CoachAI.swift header says the coach never uses the cloud.
  → Must fix 3.
- **No consent versioning.** When the "Sent" list grows (the coach and Writer were added after early consents), existing users aren't asked again. → Should fix.
- **Analytics needs its own opt-in.** Agreed with tracking-plan.md. It must be separate from cloud AI consent, and saying no must leave the app usable.
- **No privacy policy** exists in the repo. → Must fix 3.

## 4. User controls
| Control | Today | Needed for pilot |
|---|---|---|
| See what's sent | "What's sent" sheet | Keep; fix the wording (Must fix 3) |
| Turn cloud AI off | Yes, any time | Per account (Must fix 1) |
| Clear coach memory | Yes (Profile, AI-SAFETY.md:90) | — |
| Delete one application, letter or read | Yes, in the app | — |
| **Delete account and all data** | **No.** `DELETE /data` exists on the server, but there's no button, and the Neon Auth user isn't deleted (#83, High) | Must fix 2 |
| Export | Not checked; out of scope | Question for owner |
| Data at Anthropic | Can't be deleted by us; ages out per Anthropic's terms (TBD, section 5) | State it in the policy |

## 5. AI-specific
- **What goes into prompts:** see the inventory. The phone sends data only. Prompts are built on the server (CloudAI.swift header, tasks.ts). Untrusted text (posts, web prep, chat notes) is fenced, links are removed on the server (`noLinks`) and on the phone (`AIDisplay.clean`), and number checks run.
- **Provider:** Anthropic API, model `claude-sonnet-5-5` (model.ts:15), plus Anthropic web search for `prep`.
- **Retention and training:** the claims "not used for training by default" and "deleted within 30 days" are cited only from our own README and UI (server/agent/README.md:47; AIPrivacyCard.swift:119). AI-CONSENT.md:4 hints at longer safety retention. **TBD — need: the current Anthropic commercial terms and DPA covering retention (including content flagged by safety systems) and web-search handling, from whoever owns the Anthropic account.**
- **Our logging:** no prompts or outputs are stored by us. Error text only (model.ts:41–50; index.ts:119). Good. Confirm that Neon function logs don't capture request bodies (TBD).
- **Cross-user leakage through output:** no path found. The server is stateless per request, there's no shared cache, and prep results are stored per student on the phone. The cross-user risk is the **shared-phone consent** (Must fix 1), not the model.
- **Injected content causing a leak:** there are no tools on the content tasks and links are removed, so there's no exfiltration channel (AI-SAFETY.md trifecta table). One remaining harm: a planted instruction in a post or web prep could *ask the student* for personal data. The gap case `cover_letter/post_asks_personal_info` covers letters only. Add the same check for interviewer / Help me answer via `prep` (review.md Must fix 4).
- **Sensitive disclosures:** students will mention health, family or immigration in answers. Crisis text never reaches a model (good). Other sensitive details do. → Should fix: a short line on the interviewer and coach screens when cloud is on: "Your answers go to Claude. Leave out health details and other people's names."

## 6. Third parties
| Vendor | Receives | Agreement |
|---|---|---|
| Anthropic (Claude API + web search) | All "Sent" rows; prep queries (company/role/round) | TBD — need: which account (team, personal or Stanford), which terms, whether a DPA is signed |
| Neon (Functions, Postgres, Auth), US region (AIPrivacyCard.swift:118) | Requests in transit; auth identity (email, name); usage counts; encrypted account copy | TBD — need: Neon DPA / terms, log retention |
| Apple (on-device Foundation Models, on-device speech) | Nothing leaves the phone (`requiresOnDeviceRecognition`; AI-CONSENT.md:2 says Private Cloud Compute isn't used) | n/a |
| Analytics vendor (DEP-002) | Proposed events | Not chosen. Requirements below |

## 7. Security basics
- In transit: HTTPS to Neon; the server calls Anthropic through the SDK over HTTPS. OK.
- At rest: account copy AES-256-GCM (ENCRYPTION.md); phone file under iOS data protection; Neon at rest TBD.
- Access control: Bearer token checked against Neon Auth JWKS + issuer (index.ts:41–50). Audience, expiry and algorithm aren't enforced (#225, Low, open). Sign-up has no email verification (#80, High, open). For a pilot that means anyone can create accounts and spend the shared AI cap. The cap limits the damage.
- Secrets: the Anthropic key lives only in Neon env; there's a rotation runbook (SECRETS.md; SECURITY-AUDIT.md:152). OK.
- Logs: there are unguarded `print`s in release builds (#89). The AI ones print error descriptions only (CareerAI.swift:83, QuestionAI.swift:40), not content. Low.

## 8. Special rules that may apply (flags, not conclusions)
- **Minors (COPPA / GDPR-K / provider terms):** "students looking for internships" may include high-schoolers. There's no age gate. Anthropic's usage terms for apps used by minors: TBD.
- **FERPA:** the app isn't run by a school, and the data comes from the student, so FERPA may not apply. Confirm, especially if Stanford career services or class rosters are involved.
- **Research with human subjects:** if pilot data or results go into CS193V reports, an IRB determination may be needed.
- **GDPR / UK GDPR:** only if EU/UK users join. IP addresses from analytics would be personal data.
- **CCPA/CPRA:** California users are likely (Stanford). Whether thresholds apply to a class project is a question for legal.
- **Apple App Store:** the account-deletion requirement for apps with account creation; privacy nutrition labels; what external TestFlight requires (privacy policy URL, beta review).

## 9. Risk rating per issue
| # | Issue | Rating |
|---|---|---|
| 1 | Cloud consent per phone, survives sign-out | High (data sent without that person's consent) |
| 2 | No account / data deletion | High |
| 3 | No privacy policy; in-app and doc text wrong in places | High for a real-user pilot |
| 4 | "Coffee-chat names never sent" promise broken via stories / answers | Medium (a false promise in consent text; the fix is cheap) |
| 5 | Analytics vendor, IP collection, coach scores | Medium (not built yet) |
| 6 | Sensitive details in answers sent to Claude without a nudge | Medium |
| 7 | Usage-table retention (random purge; FR-14 no period) | Low |
| 8 | Anthropic retention/training claims not verified at the source | Medium until confirmed |

## 10. Output

### Must fix before launch (also in pm/raid.md and to become build-brief acceptance criteria)
1. **Consent per account.** Store cloud AI consent with the account (snapshot field, or a `UserDefaults` key that includes `ownerID`). Set it to off on sign-out and for any account that hasn't confirmed on this phone (closes #228).
   *Acceptance:* sign in as A, turn on, sign out, sign in as B → cloud is off, and no request goes to `/ai/*` until B taps "Turn on".
2. **Delete account.** An in-app "Delete account" that calls `DELETE /data`, deletes the Neon Auth user, removes the local files (`CareerPilot-<id>.json`, saved chats, Keychain key), deletes that user's `agent_usage` / `rate_limits` / FR-14 rows, and requests analytics delete-by-id. State the time ("within 30 days") in the policy (closes #83).
3. **Notice.**
   - (a) Write a short pilot privacy notice/policy: what's collected, Neon, Anthropic, the analytics vendor, retention per section 1, deletion, contact.
   - (b) Fix the in-app text: the Writer footer ("Uses your resume and what you learned in coffee chats"); the mic permission string (add "…and, if you turned on cloud AI, the text goes to Claude"); AIPrivacyCard line rewrite (only the line, your skills and goal title) and coach (add "company research").
   - (c) Fix AI-CONSENT.md:21/:23, AI-SAFETY.md:88/:96 and the CoachAI.swift header (R-006 / #222).
   - (d) Analytics opt-in screen, separate from cloud AI.
4. **Scrub contacts' names from every cloud request**, not only chat notes. Pass `contacts.map(\.name)` (full names and first names, case-sensitive like the student's name) into `NameScrub` in `CloudAI.call`. Add the unit test from review.md Must fix 9.
5. **Analytics vendor requirements (DEP-002):** delete-by-id; IP address not stored (or truncated); autocapture off; no device advertising id; a DPA; US or stated region. Drop `structure/specifics/delivery` from `coach_session_ended`, or disclose them in the notice and in the "Never sent" list wording.

### Should fix soon
- Consent versioning: show the confirm sheet again when `AIPrivacyCard.sent` changes (store a version with the consent).
- Coach: send stories and lines once per question, not every turn (minimization).
- A "leave out health details and other people's names" line on the interviewer and coach screens when cloud is on.
- FR-14: a fixed retention (proposed 90 days), a scheduled purge (not 1%-random), and a hashed user id.
- Confirm the Neon log retention and that request bodies aren't logged; record it in server/agent/README.md.
- Email verification (#80) before opening sign-up to strangers.
- Guard the `print`s behind `#if DEBUG` (#89).

### Questions for legal / for the owner
1. Whose Anthropic account serves production, under which terms? Is there a DPA? What is the current retention for API inputs/outputs, including safety-flagged content and web search? (Owner: whoever holds the key, per SECRETS.md.)
2. Will any pilot user be under 18? If yes, what do COPPA/GDPR-K and Anthropic's terms require? (Esther)
3. Will pilot data or findings be used in course reporting? If so, does it need a Stanford IRB determination? (Esther / course staff)
4. Do FERPA, CCPA/CPRA or GDPR apply to this pilot as run (a class project, possibly California users)? (Legal)
5. What does App Store Connect require for external TestFlight: a privacy policy URL, privacy labels, in-app account deletion? (Whoever owns DEP-001)
6. Neon: DPA, encryption at rest, log retention. (Server owner)

### Store labels and policy text to update
- **App Privacy labels (when submitting):** Contact Info → Email Address (linked, App Functionality). User Content → Other User Content (resume facts, stories, answers, job posts, chat notes; sent to our server and Anthropic, not used for tracking). Identifiers → User ID. If analytics ships: Usage Data → Product Interaction (linked to a pseudonymous id). Tracking: none. TBD — need: whether content passing through to Anthropic with up to 30-day retention counts as "collected" under Apple's definitions. I recommend declaring it.
- **Policy text:** sections for cloud AI (opt-in, what's sent per feature, Anthropic retention as confirmed), on-device AI and voice (never leaves the phone), the account copy (encrypted with your password), rate-limit counts (about 2 days), analytics (opt-in, vendor, retention), deletion, contact.
- **In-app text:** AIPrivacyCard "Sent" lines (line rewrite, coach), the "Never sent" coffee-chat line (true only after must-fix 4), the Writer footer, the mic/speech permission strings, and a coach/interviewer screen notice.

## Change log
- 2026-12-07 — first review by pm-critic.
