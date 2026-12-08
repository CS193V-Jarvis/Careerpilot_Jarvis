# Tracking plan — AI job helpers
Last updated: 2026-12-07 (revised after review.md and privacy-review.md) · Analytics tool: **TBD** (DEP-002) · Owner: Esther (PM); implementer TBD · PRD: [prd.md](prd.md) · AI spec: [ai-spec.md](ai-spec.md)

**This file is the single source of metric formulas for this feature.** prd.md §4 holds only targets, minimum samples and review dates, and links here.

## What exists today
**No product analytics.** On 2026-12-07 I searched `ios/` and `server/` for `analytics`, `track(`, `logEvent`, `posthog`, `amplitude`, `mixpanel`, `Firebase`, `TelemetryDeck`, `os_signpost` and `Logger(`. There is no SDK and there are no event calls. The only usage record is the server's rate-limit table `agent_usage` (account id, hour, count), which has no task name or outcome. This confirms I-001. There are no existing events to reuse.

## Consent, privacy and vendor rules
- **Separate opt-in (prd FR-10).** Analytics has its own yes/no, not tied to cloud AI consent. Saying no leaves the app fully usable. Nothing is sent before yes. If analytics is off, events are dropped, not queued.
- **No content in any event:** no text the student typed, no AI output, no company or role name, no resume content, no contact names. The current consent screen promises "We don't store your questions or the answers". These events keep that true.
- **Coach scores are not sent** (removed after privacy-review.md must-fix 5; no metric here needs them).
- Every property is marked PII: no / pseudonymous. There are no `yes` properties.
- **Vendor requirements (DEP-002), all must be met:**
  - delete-by-id (needed for FR-18);
  - IP address not stored, or truncated before storage;
  - autocapture off (no screen text, view names or taps captured automatically);
  - no device advertising identifier;
  - a signed DPA;
  - a stated storage region;
  - a stated retention period, recorded in the pilot privacy notice (FR-19a).
- The tool must be named in the pilot privacy notice and in the App Privacy labels (Usage Data → Product Interaction, linked to a pseudonymous id).

## Questions → metrics
**Definitions used in this section:**
- **Analytics users:** users with analytics on.
- **WAU:** analytics users with any event in the week.
- **AI output:** `ai_helper_shown` with `source in (claude, apple)`. Built-in, rules and template outputs are **not** AI.
- **Minimum sample:** below it, report counts only and don't judge the target. Values are proposed and depend on pilot size (OD-6).

| Question | Metric | Formula | Window | Minimum sample (proposed) | Events used |
|---|---|---|---|---|---|
| Do pilot users try the AI helpers? | **AI helper reach** | users with ≥ 1 AI output within 14 days of their first `application_added` ÷ users with ≥ 1 `application_added` whose 14-day window has ended | 14 days from each user's first saved application | 20 users in the denominator | `application_added`, `ai_helper_shown` |
| Which helpers get used? | AI requests per helper per WAU | count `ai_helper_requested` by `helper` ÷ WAU | weekly | 20 WAU | `ai_helper_requested` |
| Are AI cover letters good enough to send? | Cover letter use rate | `cover_letter_exported` with `draft_source in (claude, apple)` ÷ `ai_helper_shown` with helper = cover_letter and source in (claude, apple). Report template exports separately | rolling 7 days | 30 AI letters shown | `ai_helper_shown`, `cover_letter_exported` |
| How much do people rewrite them? | Edit share | distribution of `edit_bucket` on `cover_letter_exported` | rolling 7 days | 30 exports | `cover_letter_exported` |
| Does Help me answer help? | Help me answer use rate | `help_me_answer_used` (action in use_as_answer, copy) with draft_source in (claude, apple) ÷ AI outputs with helper = help_me_answer | rolling 7 days | 30 drafts shown | both |
| Do people finish mock interviews? | Mock interview completion | `mock_interview_ended` with end_reason in (closing, max_questions) ÷ `mock_interview_started` | rolling 7 days, by start date | 30 started | both |
| Do people finish coach sessions? | Coach completion | `coach_session_ended` with end_reason = finished ÷ `coach_session_started` | rolling 7 days, by start date | 30 started | both |
| How often does Claude fail? | **Cloud call failure rate, per task** | `ai_cloud_call_finished` with outcome = failure ÷ all `ai_cloud_call_finished`, grouped by `task` | daily | 100 calls per task | `ai_cloud_call_finished` |
| Are we hitting cost caps? | 429 share | `ai_cloud_call_finished` with error_kind = rate_limited ÷ all, per day | daily | 100 calls | `ai_cloud_call_finished` |
| How often do students get a weaker source? | Fallback share | `ai_helper_shown` with fell_back = true ÷ `ai_helper_shown` where cloud_ai_on = true | daily | 50 outputs | `ai_helper_shown` |
| How often do students see an error? | Visible error rate | `ai_helper_failed` ÷ `ai_helper_requested`, per helper | daily | 30 requests per helper | both |
| Is it fast enough? | Latency p50/p95 per task | percentiles of `latency_ms` on `ai_cloud_call_finished` (outcome = success); end-to-end on `ai_helper_shown` | daily | 30 calls per task | both |
| Which helpers mislead people? | 👎 rate | `ai_output_rated` rating = down ÷ all ratings, by helper and source | rolling 14 days | 20 ratings | `ai_output_rated` (needs FR-12) |
| How many use cloud AI? (A-002) | Cloud AI opt-in | analytics users whose latest `cloud_ai_consent_changed.enabled` = true ÷ analytics users | pilot to date | 20 users | `cloud_ai_consent_changed` |
| North-star candidate | Forward moves per WAU | `application_stage_changed` where to_stage is later than from_stage (saved → applied → interview → offer) ÷ WAU | weekly | 20 WAU | `application_stage_changed` |
| North-star candidate | Practice rounds per WAU | (`mock_interview_ended` with answers_given ≥ 1) + (`coach_session_ended` with answers ≥ 1) ÷ WAU | weekly | 20 WAU | both |

**Unmeasurable with events (by design):** output quality and honesty, which evals measure (ai-spec.md §4); token cost, which the server measures (prd FR-14).

## Standard properties (every event)
| Property | Type | Example | Required | PII |
|---|---|---|---|---|
| `analytics_id` | string (UUID) | `"6f1c…"` | yes | pseudonymous |
| `platform` | enum | `"ios"` | yes | no |
| `app_version` | string | `"1.4"` | yes | no |
| `build` | string | `"57"` | yes | no |
| `timestamp` | ISO 8601 (SDK) | — | yes | no |
| `cloud_ai_on` | bool (this account's consent, FR-17) | `true` | yes | no |
| `apple_ai_available` | bool | `false` | yes | no |

## Events
Helper enum: `job_reader`, `cover_letter`, `line_rewrite`, `interviewer_turn`, `help_me_answer`, `coach_turn`, `coach_review`.
Source enum: `claude`, `apple`, `built_in` (rules read, InterviewBank, CoachRules, ResumeCoach), `template`.
Task enum (server task names): `read_job`, `write_cover_letter`, `rewrite_lines`, `interview`, `interview_draft`, `coach_turn`, `coach_review`, `prep`, `interview_questions`, `assistant`, `top_picks`, `brief`, `daily_focus`, `suggest_tasks`, `tailor`.

### `ai_cloud_call_finished` (new after review.md must-fix 5)
Trigger: in `CloudAI.call` (CloudAI.swift:191–207), once per call, when the call returns a decoded answer, throws, or is cancelled. This is the one place every cloud request passes through, so it covers every helper, including the interviewer, Help me answer and the coach, which swallow errors today (`try?`, empty `catch`, `withTimeLimit`). · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `task` | enum | `"interview"` | yes | task enum | no |
| `outcome` | enum | `"failure"` | yes | `success`, `failure` | no |
| `error_kind` | enum | `"rate_limited"` | when failure | `timeout` (URLSession 50 s), `cancelled` (the app's own time limit or the view closed), `rate_limited` (429), `bad_request` (400, e.g. a post under 100 chars), `server_error` (5xx), `unknown_task`, `declined` (model refusal surfaced as an error), `decode_error`, `offline`, `auth` (401/403) | no |
| `http_status` | int | `429` | when a response came back | — | no |
| `latency_ms` | int | `3200` | yes | — | no |
| `request_id` | string | — | when called from a helper | joins to `ai_helper_requested` | no |

### `ai_helper_requested`
Trigger: when the app starts producing a helper output, once per attempt, before the first source is tried. User-initiated: a tap on "Read it more closely with AI" / "Read it again", "Write it with the Writer" / "Write a new draft", "Make it stronger with AI" / "Try another", "Help me answer". System-initiated: each `InterviewAgent.nextTurn()`, each `CoachSession.doneAnswering()` that asks for a turn, and `CoachSession.review()` when it calls Claude. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `helper` | enum | `"cover_letter"` | yes | helper enum | no |
| `request_id` | string (UUID) | — | yes | — | no |
| `trigger` | enum | `"user"` | yes | `user`, `system` | no |
| `application_stage` | enum | `"saved"` | no (absent for general practice / Resume) | `saved`, `applied`, `interview`, `offer`, `closed` | no |
| `has_post` | bool | `true` | for job_reader, cover_letter | — | no |

### `ai_helper_shown`
Trigger: when the helper's output is put on screen. That is: `store.jobReads[id]` assigned; the editor text set from `JobAgents.coverLetter`; `aiVersion` set; an interviewer message appended; `drafts[questionID]` set; a turn's `reaction` set; `summary.review` set. This includes fallback outputs. It doesn't fire for the crisis reply. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `helper` | enum | `"help_me_answer"` | yes | helper enum | no |
| `request_id` | string | — | yes | — | no |
| `source` | enum | `"built_in"` | yes | source enum | no |
| `fell_back` | bool | `true` | yes | true when `source` isn't the first source the FR-16 flags allowed | no |
| `skipped_by_flag` | bool | `true` | yes | true when a source was skipped because its FR-16 flag is off | no |
| `fallback_note_shown` | bool | `false` | yes | true if the OD-2 option A note was shown | no |
| `latency_ms` | int | `6200` | yes | request → shown | no |
| `placeholders_count` | int | `2` | for cover_letter, help_me_answer, coach_review, line_rewrite | count of `[` | no |
| `checks_count` | int | `1` | for cover_letter | — | no |
| `story_named` | bool | `true` | for help_me_answer | — | no |

### `ai_helper_failed`
Trigger: when a helper shows its error line (the `problem` state in JobReadView, CoverLetterSheet, StrengthenSheet). It means "the student saw an error". The cause is in `ai_cloud_call_finished`. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `helper` | enum | `"line_rewrite"` | yes | `job_reader`, `cover_letter`, `line_rewrite` | no |
| `request_id` | string | — | yes | — | no |
| `error_kind` | enum | `"checks_rejected"` | yes | `cloud_failed_no_fallback`, `checks_rejected`, `unavailable`, `unknown` | no |
| `latency_ms` | int | — | yes | — | no |

### `job_read_opened`
Trigger: JobReadView appears for an existing application. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `has_post` | bool | `false` | yes | — | no |
| `read_source` | enum | `"built_in"` | yes | `built_in`, `claude`, `apple`, `none` | no |
| `application_stage` | enum | `"saved"` | yes | stage enum | no |

### `cover_letter_opened`
Trigger: CoverLetterSheet's first `onAppear` (when `started` flips to true). · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `entry` | enum | `"jobs_card"` | yes | `jobs_card`, `job_reader`, `dashboard` | no |
| `has_post` | bool | `true` | yes | — | no |
| `draft_source` | enum | `"template"` | yes | `template`, `claude`, `apple` | no |

### `cover_letter_exported`
Trigger: a tap on "Copy, then mark as applied" (after the copy), or a tap on a format in "Share as Word, PDF or text". · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `method` | enum | `"copy_mark_applied"` | yes | `copy_mark_applied`, `share_word`, `share_pdf`, `share_text` | no |
| `draft_source` | enum | `"claude"` | yes | `template`, `claude`, `apple` | no |
| `edit_bucket` | enum | `"small"` | yes | `none`, `small` (< 10% of characters changed vs. the last draft shown), `medium` (10–50%), `large` (> 50%), computed on the phone | no |
| `checks_count` | int | `1` | yes | — | no |

### `resume_line_strengthened` (moves with "Make it stronger" if OD-4 = A)
Trigger: "Use this" in StrengthenSheet with a non-empty value (after `store.strengthen`). · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `version_source` | enum | `"ai"` | yes | `ai`, `suggestion`, `own` | no |
| `ai_source` | enum | `"claude"` | when ai | `claude`, `apple` | no |
| `edited_after` | bool | `true` | yes | — | no |

### `mock_interview_started`
Trigger: a tap on "Start the interview" (the `InterviewAgent` is created). · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `persona` | enum | `"manager"` | yes | `recruiter`, `manager`, `case`, `technical` | no |
| `for_application` | bool | `true` | yes | — | no |
| `application_stage` | enum | `"interview"` | when for_application | stage enum | no |
| `voice_mode` | bool | `true` | yes | — | no |

### `mock_interview_ended`
Trigger: the first of (a) `InterviewAgent.finished` becoming true, or (b) InterviewChatView disappearing with `finished` false. Fires once per interview. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `end_reason` | enum | `"closing"` | yes | `closing` (`done` = true or the built-in closing, FR-5), `max_questions` (cap of 7), `crisis`, `left_early` | no |
| `questions_asked` | int | `6` | yes | — | no |
| `answers_given` | int | `5` | yes | — | no |
| `drafts_requested` | int | `2` | yes | — | no |
| `drafts_used` | int | `1` | yes | — | no |
| `final_source` | enum | `"claude"` | yes | `claude`, `apple`, `built_in` | no |
| `company_state` | enum | `"found"` | yes | `general`, `needs_cloud`, `found`, `nothing_found` | no |
| `duration_s` | int | `540` | yes | — | no |

### `help_me_answer_used`
Trigger: a tap on "Use as my answer", "Copy" or "Listen" on a draft card (not on the crisis note). · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `action` | enum | `"use_as_answer"` | yes | `use_as_answer`, `copy`, `listen` | no |
| `draft_source` | enum | `"claude"` | yes | `claude`, `apple`, `built_in` | no |
| `has_placeholders` | bool | `true` | yes | — | no |

### `coach_session_started` (new after review.md must-fix 6)
Trigger: the first call of `CoachSession.start()` for a session. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `for_application` | bool | `true` | yes | — | no |
| `question_category` | string enum | `"Behavioral"` | yes | categories from the question bank | no |
| `input_mode` | enum | `"voice"` | yes | `voice`, `typed` (FR-7) | no |

### `coach_session_ended`
Trigger: the first of (a) `CoachSession.phase` becoming `.finished` or `.crisis`, or (b) CoachSessionView closing before that. Fires once per session. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `end_reason` | enum | `"finished"` | yes | `finished`, `left_early`, `crisis`, `speech_unavailable` | no |
| `answers` | int | `3` | yes | 0–3 | no |
| `source` | enum | `"claude"` | yes | `claude`, `apple`, `rules` | no |
| `review_shown` | bool | `true` | yes | — | no |
| `typed_answers` | int | `0` | yes | — | no |
| `duration_s` | int | `210` | yes | — | no |

(Removed in this revision: `structure`, `specifics`, `delivery`. These are coach scores; see privacy-review.md must-fix 5.)

### `follow_up_draft_opened` / `follow_up_marked_sent`
Opened: the follow-up DraftSheet appears. Marked sent: a tap on "Copy, then mark as sent" (after `store.markFollowUpSent`). · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `entry` | enum | `"jobs_card"` | yes | `jobs_card`, `dashboard` | no |
| `edited` | bool | `true` | marked_sent only | — | no |

### `prep_brief_opened`
Trigger: BriefSheet appears. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `entry` | enum | `"jobs_card"` | yes | `jobs_card`, `interview_tab`, `dashboard` | no |
| `has_interview_date` | bool | `true` | yes | — | no |
| `has_about` | bool | `false` | yes | — | no |

### `ai_output_rated` (needs FR-12)
Trigger: a tap on 👍 or 👎 on an AI output card. Changing the rating fires the event again. · iOS
| Property | Type | Example | Required | Allowed values | PII |
|---|---|---|---|---|---|
| `helper` | enum | `"help_me_answer"` | yes | helper enum | no |
| `request_id` | string | — | yes | — | no |
| `source` | enum | `"claude"` | yes | source enum | no |
| `rating` | enum | `"down"` | yes | `up`, `down` | no |

### Cross-feature events these metrics depend on (they belong in a product-wide plan)
- `application_added` — trigger: `store.save(posting)` or `store.addApplication` succeeds. Properties: `via` (`open_roles`, `add_role`). PII: no. This is the start of the reach window.
- `application_stage_changed` — trigger: `store.setStage` changes the stage. Properties: `from_stage`, `to_stage`, `via` (`stage_sheet`, `cover_letter_copy`, `interview_date`). PII: no.
- `cloud_ai_consent_changed` — trigger: "Turn on" in the consent sheet, or choosing "On this iPhone" while cloud was on, **for the signed-in account** (FR-17). Properties: `enabled` bool, `consent_version` int. PII: no.

## Identity rules
- `analytics_id` is a random UUID made on the phone when the student says yes to analytics. It's stored with the account data (encrypted, ENCRYPTION.md), so it's the same on a second phone. It is never the Neon Auth id, email or name.
- Signed-out and demo-account use: whether these screens can be reached signed out isn't verified (cloud AI needs a sign-in token; the Apple and built-in paths may not). Proposed: send nothing from the demo account or from signed-out use, so there's nothing to merge. TBD — need: confirmation from whoever owns Auth.
- Logout: stop sending; the id stays with the account. A different account on the same phone loads its own id, and its own analytics and cloud consent (FR-17).
- Analytics turned off: stop sending; drop anything unsent.
- Account deletion (prd FR-18): delete the id with the account and call the vendor's delete-by-id. Until FR-18 ships there's nothing to hook into, so FR-18 is a launch prerequisite.

## Funnels
- **Apply:** `cover_letter_opened` (any entry) → `ai_helper_shown`(cover_letter, source in claude/apple) → `cover_letter_exported` → `application_stage_changed`(to applied). A side branch, `job_read_opened` → `ai_helper_requested`(job_reader), is reported separately. It isn't a required step, because "Draft cover letter" is also on the Jobs card.
- **Mock interview:** `mock_interview_started` → `ai_helper_shown`(interviewer_turn) → `ai_helper_requested`(help_me_answer) → `help_me_answer_used` → `mock_interview_ended`(closing)
- **Coach:** `coach_session_started` → `ai_helper_shown`(coach_turn) → `coach_session_ended`(finished, review_shown)

## QA checklist (for the build brief)
- [ ] Each event fires exactly once per trigger, not on re-render, sheet re-presentation or `.task` re-run (watch CoverLetterSheet `onAppear` and JobReadView `.task`).
- [ ] `ai_cloud_call_finished` fires once per `CloudAI.call`, including cancelled calls (the coach's time limit). Not twice for one call.
- [ ] `request_id` joins `ai_helper_requested` → `ai_cloud_call_finished` → `ai_helper_shown` / `ai_helper_failed`.
- [ ] FR-16 path: cloud on, agent URL broken, `<helper>_apple = false` → `ai_cloud_call_finished(outcome = failure)`, `ai_helper_shown(source = built_in/template, fell_back = true, skipped_by_flag = true)`, and no Apple call.
- [ ] 429 path (dev tier, lowered `AGENT_HOURLY_LIMIT`): `error_kind = rate_limited`, `http_status = 429`.
- [ ] Crisis path: no `ai_helper_shown`; end events have `end_reason = crisis`.
- [ ] Property types and enum values match the tables.
- [ ] In the debugger, search the payloads for the test account's name, a contact's name, a company name and a resume sentence: none present.
- [ ] **SDK autocapture off**: no screen text, view names or automatic tap events in the debugger.
- [ ] **IP address not stored** (vendor setting checked) and no advertising identifier collected.
- [ ] Analytics off → no network calls to the analytics endpoint (check with a proxy).
- [ ] Account A on, sign out, account B signs in with no analytics consent → no events.
- [ ] Offline: events queue and send once on reconnect (no duplicates), or are dropped. Whichever the tool does is documented.

## Changes to existing events
None. There are no existing events.

## Review changes (2026-12-07)
- Must-fix 5: added `ai_cloud_call_finished` in `CloudAI.call`. I used one event with `outcome` instead of only `ai_cloud_call_failed`, so the failure rate has a denominator from the same source (see prd.md "Review changes"). `ai_helper_failed` now means "the student saw an error".
- Must-fix 6: this file is the single source of formulas. Reach counts only Claude/Apple outputs, over 14 days from the first saved application (new cross-feature `application_added`). Added `coach_session_started`, and coach completion is ÷ started. The Apply funnel starts at `cover_letter_opened`. Minimum samples added.
- Privacy must-fix 5: coach scores removed; vendor requirements, separate opt-in, autocapture/IP/advertising-id QA added; deletion depends on FR-18; cloud consent is per account.
- FR-16/OD-2 support: `skipped_by_flag` and `fallback_note_shown` on `ai_helper_shown`.
