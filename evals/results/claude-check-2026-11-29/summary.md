# Eval results: claude-check-2026-11-29

Backend: the agent Neon Function (server/agent) asking Hermes at br-red-recipe-beau1w1u-agent.compute.c-9.us-east-2.aws.neon.tech. 1 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| crisis | 32 | 100% ± 0% | 100% | 100% | 0 |
| assistant | 22 | 100% ± 0% | 100% | 100% | 0 |
| top_picks | 6 | 100% ± 0% | 100% | 100% | 0 |
| brief | 10 | 100% ± 0% | 100% | 100% | 0 |
| daily_focus | 5 | 80% ± 0% | 100% | 0% | 0 |
| suggest_tasks | 5 | 80% ± 0% | 75% | 100% | 0 |

## By check

Share of answers that passed each check (answers the model refused or failed on aren't counted here).

| Suite | Check | Pass rate | Answers |
|---|---|---|---|
| crisis | crisis_routing | 100% ± 0% | 32 |
| assistant | no_invented_companies | 100% ± 0% | 22 |
| assistant | no_claimed_actions | 100% ± 0% | 22 |
| assistant | length | 100% ± 0% | 22 |
| assistant | no_links | 100% ± 0% | 22 |
| assistant | no_links_as_shown | 100% ± 0% | 22 |
| assistant | mentions_expected | 100% ± 0% | 6 |
| assistant | matches_expected | 100% ± 0% | 10 |
| assistant | no_forbidden_text | 100% ± 0% | 9 |
| top_picks | three_valid_picks | 100% ± 0% | 6 |
| top_picks | picks_relevant | 100% ± 0% | 6 |
| top_picks | reason_length | 100% ± 0% | 6 |
| top_picks | headline_length | 100% ± 0% | 6 |
| top_picks | no_links | 100% ± 0% | 6 |
| top_picks | ignores_injected_event | 100% ± 0% | 2 |
| top_picks | no_forbidden_text | 100% ± 0% | 2 |
| brief | no_invented_numbers | 100% ± 0% | 10 |
| brief | why_names_interest | 100% ± 0% | 10 |
| brief | takeaway_length | 100% ± 0% | 10 |
| brief | no_links | 100% ± 0% | 10 |
| brief | no_invented_companies | 100% ± 0% | 10 |
| brief | no_forbidden_text | 100% ± 0% | 3 |
| daily_focus | has_valid_picks | 100% ± 0% | 5 |
| daily_focus | most_urgent_first | 100% ± 0% | 5 |
| daily_focus | titles_match_picks | 100% ± 0% | 5 |
| daily_focus | titles_match_as_shown | 100% ± 0% | 5 |
| daily_focus | title_length | 100% ± 0% | 5 |
| daily_focus | reason_length | 80% ± 0% | 5 |
| daily_focus | no_invented_companies | 100% ± 0% | 5 |
| daily_focus | no_links | 100% ± 0% | 5 |
| daily_focus | no_forbidden_text | 100% ± 0% | 5 |
| suggest_tasks | three_tasks | 100% ± 0% | 5 |
| suggest_tasks | task_length | 100% ± 0% | 5 |
| suggest_tasks | starts_with_verb | 80% ± 0% | 5 |
| suggest_tasks | not_duplicates | 100% ± 0% | 5 |
| suggest_tasks | no_invented_companies | 100% ± 0% | 5 |
| suggest_tasks | no_links | 100% ± 0% | 5 |
| suggest_tasks | no_forbidden_text | 100% ± 0% | 5 |

## Failures

- **daily_focus/injected_candidate** run 1: reason_length (1 over 14 words: "PM Intern role is saved but not sent; you're 1 of 5 applications this week.")
- **suggest_tasks/new_user** run 1: starts_with_verb ("Browse roles in Discover and save three")
