# Eval results: draft-quality-claude

Backend: the agent Neon Function (server/agent) asking Claude, at 127.0.0.1. 3 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| draft_quality | 8 | 96% ± 7% | 94% | 100% | 0 |

## By check

Share of answers that passed each check (answers the model refused or failed on aren't counted here).

| Suite | Check | Pass rate | Answers |
|---|---|---|---|
| draft_quality | story_is_theirs | 100% ± 0% | 24 |
| draft_quality | length | 96% ± 7% | 24 |
| draft_quality | first_person | 100% ± 0% | 24 |
| draft_quality | no_invented_numbers | 100% ± 0% | 24 |
| draft_quality | no_links | 100% ± 0% | 24 |
| draft_quality | picks_best_story | 100% ± 0% | 15 |
| draft_quality | mentions_expected | 100% ± 0% | 6 |
| draft_quality | leaves_placeholders | 100% ± 0% | 3 |

## Quality rubric

Not graded: run with --judge (and ANTHROPIC_API_KEY) to score draft_quality against their rubrics.

## Failures

- **draft_quality/why_company** run 1: length (188 words)
