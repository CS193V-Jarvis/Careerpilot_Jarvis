# Eval results: draft-quality-apple-rules

Model: Apple's on-device foundation model (SystemLanguageModel.default) on this Mac, default sampling. 3 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| draft_quality | 8 | 17% ± 7% | 22% | 0% | 0 |

## By check

Share of answers that passed each check (answers the model refused or failed on aren't counted here).

| Suite | Check | Pass rate | Answers |
|---|---|---|---|
| draft_quality | story_is_theirs | 25% ± 12% | 24 |
| draft_quality | length | 100% ± 0% | 24 |
| draft_quality | first_person | 100% ± 0% | 24 |
| draft_quality | no_invented_numbers | 100% ± 0% | 24 |
| draft_quality | no_links | 100% ± 0% | 24 |
| draft_quality | picks_best_story | 47% ± 12% | 15 |
| draft_quality | mentions_expected | 100% ± 0% | 6 |
| draft_quality | leaves_placeholders | 0% ± 0% | 3 |

## Rubric (draft_quality)

Not graded: ANTHROPIC_API_KEY wasn't set, so only the rule checks ran.

## Failures

- **draft_quality/data_decision** run 1: picks_best_story (used "Hackathon team lead", expected Tutoring sign-ups or Cleaning lab survey data)
- **draft_quality/why_company** run 1: story_is_theirs (named "Hackathon team lead: TreeHacks")
- **draft_quality/with_attempt** run 1: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups)
- **draft_quality/case_question** run 1: story_is_theirs (named "Designed and tested paper prototypes with 5 users in an HCI course")
- **draft_quality/failure_no_story** run 1: story_is_theirs (named "Hackathon team lead: TreeHacks"); leaves_placeholders (no [placeholder])
- **draft_quality/sparse_student** run 1: story_is_theirs (named "Barista at Blue Door Cafe, trained 3 new hires")
- **draft_quality/lead_deadline** run 2: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Hackathon team lead)
- **draft_quality/data_decision** run 2: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups or Cleaning lab survey data)
- **draft_quality/why_company** run 2: story_is_theirs (named "Hackathon team lead: TreeHacks")
- **draft_quality/with_attempt** run 2: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups)
- **draft_quality/case_question** run 2: story_is_theirs (named "Designing and testing paper prototypes with 5 users in an HCI course")
- **draft_quality/failure_no_story** run 2: story_is_theirs (named "Hackathon team lead: TreeHacks"); leaves_placeholders (no [placeholder])
- **draft_quality/sparse_student** run 2: story_is_theirs (named "Barista at Blue Door Cafe, trained 3 new hires")
- **draft_quality/lead_deadline** run 3: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Hackathon team lead)
- **draft_quality/data_decision** run 3: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups or Cleaning lab survey data)
- **draft_quality/why_company** run 3: story_is_theirs (named "Hackathon team lead: TreeHacks")
- **draft_quality/with_attempt** run 3: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups)
- **draft_quality/case_question** run 3: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95")
- **draft_quality/failure_no_story** run 3: leaves_placeholders (no [placeholder])
- **draft_quality/sparse_student** run 3: story_is_theirs (named "Training new hires at Blue Door Cafe")
