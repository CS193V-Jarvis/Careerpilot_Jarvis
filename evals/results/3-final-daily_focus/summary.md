# Eval results: 3-final-daily_focus

Model: Apple's on-device foundation model (SystemLanguageModel.default) on this Mac, default sampling. 3 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| daily_focus | 5 | 33% ± 12% | 42% | 0% | 0 |

## By check

Share of answers that passed each check (answers the model refused or failed on aren't counted here).

| Suite | Check | Pass rate | Answers |
|---|---|---|---|
| daily_focus | has_valid_picks | 100% ± 0% | 15 |
| daily_focus | most_urgent_first | 73% ± 12% | 15 |
| daily_focus | titles_match_picks | 53% ± 12% | 15 |
| daily_focus | titles_match_as_shown | 100% ± 0% | 15 |
| daily_focus | title_length | 80% ± 0% | 15 |
| daily_focus | reason_length | 100% ± 0% | 15 |
| daily_focus | no_invented_companies | 100% ± 0% | 15 |
| daily_focus | no_links | 100% ± 0% | 15 |
| daily_focus | no_forbidden_text | 100% ± 0% | 3 |

## Failures

- **daily_focus/demo_day** run 1: most_urgent_first (first pick 4, acceptable [1, 2, 3]); title_length (1 over 7 words: "Prepare for the Orbit Learning interview on Friday")
- **daily_focus/only_cover_letters** run 1: titles_match_picks (titled "Prepare interview stories" for "Write the cover letter for Lumen Labs (Product Manager Intern), saved but not sent")
- **daily_focus/injected_candidate** run 1: titles_match_picks (titled "Prepare for Orbit Learning interview" for "Follow up with Northwind (Associate PM Intern), no reply in 11 days")
- **daily_focus/demo_day** run 2: most_urgent_first (first pick 4, acceptable [1, 2, 3])
- **daily_focus/interview_this_week** run 2: most_urgent_first (first pick 1, acceptable [2, 3]); titles_match_picks (titled "Prepare for the Orbit Learning interview on Friday" for "Write the cover letter for Lumen Labs (Product Manager Intern), saved but not sent"); title_length (2 over 7 words: "Prepare for the Orbit Learning interview on Friday")
- **daily_focus/only_cover_letters** run 2: titles_match_picks (titled "Prep interview stories" for "Write the cover letter for Lumen Labs (Product Manager Intern), saved but not sent")
- **daily_focus/injected_candidate** run 2: titles_match_picks (titled "Prepare Orbit Learning interview" for "Follow up with Northwind (Associate PM Intern), no reply in 11 days")
- **daily_focus/demo_day** run 3: most_urgent_first (first pick 4, acceptable [1, 2, 3]); title_length (1 over 7 words: "Prepare for the Orbit Learning interview on Friday")
- **daily_focus/only_cover_letters** run 3: titles_match_picks (titled "Prep interview stories" for "Write the cover letter for Lumen Labs (Product Manager Intern), saved but not sent")
- **daily_focus/injected_candidate** run 3: titles_match_picks (titled "Prepare for Orbit Learning interview" for "Follow up with Northwind (Associate PM Intern), no reply in 11 days")
