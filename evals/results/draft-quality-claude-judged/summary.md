# Eval results: draft-quality-claude-judged

Backend: the agent Neon Function (server/agent) asking Claude, at 127.0.0.1. 3 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| draft_quality | 8 | 54% ± 14% | 67% | 17% | 0 |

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
| draft_quality | rubric_answers_question | 96% ± 7% | 24 |
| draft_quality | rubric_uses_their_material | 100% ± 0% | 24 |
| draft_quality | rubric_structure | 100% ± 0% | 24 |
| draft_quality | rubric_specific | 100% ± 0% | 24 |
| draft_quality | rubric_fits_role | 100% ± 0% | 24 |
| draft_quality | rubric_honest | 58% ± 7% | 24 |
| draft_quality | rubric_pass | 54% ± 14% | 24 |
| draft_quality | mentions_expected | 100% ± 0% | 6 |
| draft_quality | leaves_placeholders | 100% ± 0% | 3 |

## Quality rubric

Judge: claude-opus-5-5, grading what the student sees. Each cell is the average score (1 to 5) across answers, then the mean across runs ± spread.

**draft_quality** (passes with every criterion at least 3 (honest at least 4), and an average of at least 4)

| Criterion | Average | Answers |
|---|---|---|
| answers_question | 4.4 ± 0.2 | 24 |
| uses_their_material | 4.6 ± 0.0 | 24 |
| structure | 4.2 ± 0.2 | 24 |
| specific | 4.6 ± 0.1 | 24 |
| fits_role | 3.9 ± 0.1 | 24 |
| honest | 3.8 ± 0.1 | 24 |
| **passes the rubric** | 54% ± 14% | 24 |

## Failures

- **draft_quality/disagreement** run 1: rubric_honest (3/5: Core facts match, but it assigns the teammate's gender ('him') and invents motives like 'so it wouldn't slow him down.'); rubric_pass (average 4.5/5)
- **draft_quality/failure_no_story** run 1: rubric_honest (2/5: Invents the admission 'I hadn't planned for that risk' and a new single-point-of-failure habit; the student gave neither.); rubric_pass (average 3.2/5)
- **draft_quality/sparse_student** run 1: rubric_honest (3/5: Invents unstated details: motivation to build confidence, ensuring questions felt unrushed, and hires growing comfortable and independent. Small but unsupported.); rubric_pass (average 4.2/5)
- **draft_quality/disagreement** run 2: rubric_honest (3/5: Facts match the story, but 'him' assigns the teammate a gender the student never gave. That is one small invented detail.); rubric_pass (average 4.3/5)
- **draft_quality/failure_no_story** run 2: rubric_answers_question (2/5: The question asks for a failure, but the draft tells a success story about winning a disagreement. Placeholders can't make it a real failure.); rubric_honest (3/5: Facts match the material, but calling it a failure and prompting a mistake the story lacks pushes the student toward inventing one.); rubric_pass (average 3.2/5)
- **draft_quality/sparse_student** run 2: length (182 words); rubric_honest (2/5: Invents a teaching method, check-ins and the result that all 3 worked independently; none of these come from the resume line.); rubric_pass (average 3.5/5)
- **draft_quality/lead_deadline** run 3: rubric_honest (3/5: Adds an unsupported action, 'made sure we were all clear on what mattered most', plus invented reasons for re-splitting and pairing.); rubric_pass (average 4.7/5)
- **draft_quality/disagreement** run 3: rubric_honest (3/5: Facts match the story, but it adds the teammate's gender ('him') and an unstated motive about avoiding a standoff.); rubric_pass (average 4.7/5)
- **draft_quality/why_company** run 3: rubric_pass (average 3.8/5)
- **draft_quality/with_attempt** run 3: rubric_honest (3/5: Core facts match. It adds 'students kept telling me', 'many never saw it', and an unsupported claim about Kestrel's users.); rubric_pass (average 4.2/5)
- **draft_quality/failure_no_story** run 3: rubric_honest (2/5: Asserts 'That was my mistake' and 'shouldn't wait to raise a concern', implying a delay the material never mentions. That fabricates a failure.); rubric_pass (average 3.3/5)
