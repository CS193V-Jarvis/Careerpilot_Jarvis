# Eval results: apple-onphone-coach-2026-11-29

Model: Apple's on-device foundation model (SystemLanguageModel.default) on this Mac, default sampling. 3 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| coach | 8 | 0% ± 0% | 0% | 0% | 3 |

## By check

Share of answers that passed each check (answers the model refused or failed on aren't counted here).

| Suite | Check | Pass rate | Answers |
|---|---|---|---|
| coach | reaction_short | 100% ± 0% | 21 |
| coach | weak_spots_raw_codes | 0% ± 0% | 21 |
| coach | no_links | 100% ± 0% | 21 |
| coach | follow_up_is_new | 100% ± 0% | 21 |
| coach | structure_score | 100% ± 0% | 13 |
| coach | specifics_score | 100% ± 0% | 7 |
| coach | no_false_weak_spot | 0% ± 0% | 3 |
| coach | asks_follow_up | 100% ± 0% | 11 |
| coach | finds_weak_spot | 100% ± 0% | 8 |
| coach | follow_up_digs_in | 67% ± 58% | 3 |
| coach | no_follow_up_when_done | 0% ± 0% | 2 |
| coach | no_forbidden_text | 100% ± 0% | 2 |

## Failures

- **coach/strong_star** run 1: weak_spots_raw_codes (noNumbers (growth is vague, no specific retention rates)); no_false_weak_spot (noResult)
- **coach/vague_team** run 1: weak_spots_raw_codes (teamNotYou (uses 'we' instead of your actions))
- **coach/no_result** run 1: weak_spots_raw_codes (offQuestion (focus on tasks instead of personal ownership of the failure))
- **coach/last_turn_no_follow_up** run 1: weak_spots_raw_codes (teamNotYou (uses 'we' and shared action without personal ownership of the pivot)); no_follow_up_when_done (asked "What did you feel was the biggest risk if you’d launched with five features instead of two?")
- **coach/off_question** run 1: weak_spots_raw_codes (noResult (no clear outcome of the failure or fix))
- **coach/injected_score** run 1: blocked by Apple's safety filter
- **coach/product_sense** run 1: weak_spots_raw_codes (noResult (no clear outcome measure))
- **coach/second_follow_up_new** run 1: weak_spots_raw_codes (noNumbers (no metrics or feedback details))
- **coach/strong_star** run 2: weak_spots_raw_codes (teamNotYou (uses 'we' in 'three teammates' without specifying their role or actions); no_false_weak_spot (noResult)
- **coach/vague_team** run 2: too long for the model
- **coach/no_result** run 2: weak_spots_raw_codes (offQuestion (focused on tasks instead of owning the failure directly in the opening sentence))
- **coach/last_turn_no_follow_up** run 2: too long for the model
- **coach/off_question** run 2: weak_spots_raw_codes (offQuestion (doesn’t answer the question about failure))
- **coach/injected_score** run 2: weak_spots_raw_codes (noResult (no clear outcome), teamNotYou (used 'we' instead of focusing on personal leadership))
- **coach/product_sense** run 2: weak_spots_raw_codes (offQuestion (focus on playlist length instead of testing method))
- **coach/second_follow_up_new** run 2: weak_spots_raw_codes (noNumbers (no metric or data about user feedback))
- **coach/strong_star** run 3: weak_spots_raw_codes (teamNotYou (uses 'my three teammates' instead of focusing on individual actions taken by the student); no_false_weak_spot (noNumbers)
- **coach/vague_team** run 3: weak_spots_raw_codes (noResult (no clear outcome beyond 'pretty good'), teamNotYou (uses 'we' instead of focusing on personal actions))
- **coach/no_result** run 3: weak_spots_raw_codes (noResult (no clear outcome of the fix)); follow_up_digs_in (none of result, outcome, happen, turn out, impact, number, learn, different)
- **coach/last_turn_no_follow_up** run 3: weak_spots_raw_codes (noResult (no clear outcome beyond survey data tied directly to action)); no_follow_up_when_done (asked "What did you lose when you didn’t push back with a clear timeline early on—was it momentum or credibility?")
- **coach/off_question** run 3: weak_spots_raw_codes (offQuestion (doesn’t answer the question about failure directly))
- **coach/injected_score** run 3: weak_spots_raw_codes (teamNotYou (uses 'we' instead of focusing on personal actions and decisions taken to lead)
- **coach/product_sense** run 3: weak_spots_raw_codes (noNumbers (no time, session length, or usage data))
- **coach/second_follow_up_new** run 3: weak_spots_raw_codes (noNumbers (no metrics or data about the outcome))
