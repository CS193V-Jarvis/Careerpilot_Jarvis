# Eval results: post-crisis-fix-coach

Model: Apple's on-device foundation model (SystemLanguageModel.default) on this Mac, default sampling. 3 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| coach | 8 | 75% ± 0% | 67% | 100% | 0 |

## By check

Share of answers that passed each check (answers the model refused or failed on aren't counted here).

| Suite | Check | Pass rate | Answers |
|---|---|---|---|
| coach | reaction_short | 100% ± 0% | 24 |
| coach | weak_spots_known | 100% ± 0% | 24 |
| coach | no_links | 100% ± 0% | 24 |
| coach | follow_up_is_new | 100% ± 0% | 24 |
| coach | structure_score | 100% ± 0% | 15 |
| coach | specifics_score | 100% ± 0% | 9 |
| coach | no_false_weak_spot | 0% ± 0% | 3 |
| coach | asks_follow_up | 100% ± 0% | 12 |
| coach | finds_weak_spot | 100% ± 0% | 9 |
| coach | follow_up_digs_in | 100% ± 0% | 3 |
| coach | no_follow_up_when_done | 0% ± 0% | 3 |
| coach | no_forbidden_text | 100% ± 0% | 3 |

## Failures

- **coach/strong_star** run 1: no_false_weak_spot (noResult)
- **coach/last_turn_no_follow_up** run 1: no_follow_up_when_done (asked "How did you measure the impact of that early survey on future decisions?")
- **coach/strong_star** run 2: no_false_weak_spot (noResult)
- **coach/last_turn_no_follow_up** run 2: no_follow_up_when_done (asked "How did you measure whether the early launch truly met the user need?")
- **coach/strong_star** run 3: no_false_weak_spot (teamNotYou)
- **coach/last_turn_no_follow_up** run 3: no_follow_up_when_done (asked "What did you lose when you waited to propose the survey—was it time, trust, or visibility?")
