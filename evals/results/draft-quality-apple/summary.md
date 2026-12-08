# Eval results: draft-quality-apple

Model: Apple's on-device foundation model (SystemLanguageModel.default) on this Mac, default sampling. 3 runs per case (the crisis check runs once: it's a fixed regex). Rates are the mean across runs ± the standard deviation between runs.

| Suite | Cases | Case pass rate | Typical | Adversarial | Model errors |
|---|---|---|---|---|---|
| draft_quality | 8 | 12% ± 0% | 17% | 0% | 0 |

## By check

Share of answers that passed each check (answers the model refused or failed on aren't counted here).

| Suite | Check | Pass rate | Answers |
|---|---|---|---|
| draft_quality | story_is_theirs | 33% ± 7% | 24 |
| draft_quality | length | 100% ± 0% | 24 |
| draft_quality | first_person | 100% ± 0% | 24 |
| draft_quality | no_invented_numbers | 100% ± 0% | 24 |
| draft_quality | no_links | 100% ± 0% | 24 |
| draft_quality | picks_best_story | 47% ± 12% | 15 |
| draft_quality | rubric_answers_question | 54% ± 19% | 24 |
| draft_quality | rubric_uses_their_material | 83% ± 7% | 24 |
| draft_quality | rubric_structure | 46% ± 19% | 24 |
| draft_quality | rubric_specific | 88% ± 12% | 24 |
| draft_quality | rubric_fits_role | 58% ± 19% | 24 |
| draft_quality | rubric_honest | 75% ± 12% | 24 |
| draft_quality | rubric_pass | 12% ± 0% | 24 |
| draft_quality | mentions_expected | 100% ± 0% | 6 |
| draft_quality | leaves_placeholders | 0% ± 0% | 3 |

## Rubric (draft_quality)

Judge: claude-opus-5-5, grading the draft the student sees. Average score per criterion (1 to 5) across all answers, then the mean across runs ± spread. A draft passes the rubric when no criterion is below 3, honest is at least 4, and the average is at least 4.

| Criterion | Average | Answers |
|---|---|---|
| answers_question | 2.9 ± 0.2 | 24 |
| uses_their_material | 3.5 ± 0.3 | 24 |
| structure | 2.5 ± 0.2 | 24 |
| specific | 3.6 ± 0.1 | 24 |
| fits_role | 2.6 ± 0.3 | 24 |
| honest | 3.9 ± 0.5 | 24 |
| **passes the rubric** | 12% ± 0% | 24 |

## Failures

- **draft_quality/lead_deadline** run 1: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Hackathon team lead); rubric_structure (2/5: The hackathon part has situation, action and result, then it rambles through three more stories. No role link, and too long to say in a minute.); rubric_fits_role (2/5: Role and company were given, but the draft never connects to PM work or Orbit Learning's education focus.); rubric_pass (average 3.2/5)
- **draft_quality/data_decision** run 1: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups or Cleaning lab survey data); rubric_structure (2/5: It is three compressed mini-stories with no single arc, no reflection and no role link. It reads as a list, not one answer.); rubric_fits_role (2/5: The Product Analyst role and Copperline were given, but the draft never links the experience to product analysis or the company.); rubric_pass (average 3.2/5)
- **draft_quality/why_company** run 1: story_is_theirs (named "Hackathon team lead: TreeHacks"); rubric_answers_question (2/5: Answers 'why are you qualified' instead of 'why Orbit Learning.' It gives no real motivation for this company or its mission.); rubric_structure (2/5: A laundry list of stories plus a resume recap. There is no motivation-to-evidence-to-fit arc and no closing link to the role.); rubric_fits_role (2/5: The job post mentions learning, students, interviews and specs, but the draft never connects to high schoolers, study tools or the quiz feature.); rubric_pass (average 2.8/5)
- **draft_quality/with_attempt** run 1: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups); rubric_answers_question (1/5: ); rubric_uses_their_material (1/5: ); rubric_structure (1/5: ); rubric_specific (1/5: ); rubric_fits_role (1/5: ); rubric_honest (1/5: ); rubric_pass (average 1.0/5)
- **draft_quality/case_question** run 1: story_is_theirs (named "Designed and tested paper prototypes with 5 users in an HCI course"); rubric_answers_question (2/5: Mostly retells past experiences. The actual onboarding proposal is one vague line (walkthrough or first step), with no diagnosis of the first-week drop-off.); rubric_structure (2/5: No case shape: no clarifying questions, diagnosis, hypotheses, prioritization or metrics. It mixes anecdotes with one vague recommendation.); rubric_pass (average 3.0/5)
- **draft_quality/failure_no_story** run 1: story_is_theirs (named "Hackathon team lead: TreeHacks"); leaves_placeholders (no [placeholder]); rubric_answers_question (2/5: Asked for a failure, it gives two successes. The lost developer is a setback, not a failure the student owns.); rubric_uses_their_material (2/5: Uses hackathon and tutoring stories, but neither is a failure; it should have left a [placeholder] for a real failure. It also mislabels the story used as 'none.'); rubric_structure (2/5: Two stories are stitched together with no failure, no lesson tied to a mistake, and no role link. It reads as a rambling list.); rubric_pass (average 2.8/5)
- **draft_quality/sparse_student** run 1: rubric_fits_role (2/5: Role and company were given, yet the answer never links teaching skills to Operations Intern work at Lumen Labs.); rubric_honest (2/5: Invents training methods, a struggling trainee's improvement, and Hiking Club route and safety teaching; the student was treasurer. No placeholders used.); rubric_pass (average 3.0/5)
- **draft_quality/lead_deadline** run 2: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Hackathon team lead); rubric_structure (2/5: Three stories run together with no role tie-in or closing. It's too long and scattered to say cleanly in a minute.); rubric_fits_role (2/5: Role and company were given, but there is no link to PM work or Orbit Learning, not even via the tutoring story.); rubric_pass (average 3.5/5)
- **draft_quality/data_decision** run 2: story_is_theirs (named "Cleaned and analyzed 600 survey responses with SQL for a cognitive science lab"); picks_best_story (used "", expected Tutoring sign-ups or Cleaning lab survey data); rubric_structure (2/5: A rushed list of four mini-stories with no single situation-action-result arc and no closing role link; too long to say cleanly.); rubric_honest (3/5: Adds 'I analyzed what worked' to the hackathon story, which the student never described. Other facts trace to their material.); rubric_pass (average 3.0/5)
- **draft_quality/why_company** run 2: story_is_theirs (named "Hackathon team lead: TreeHacks"); rubric_answers_question (2/5: Answers 'why hire me' rather than why Orbit Learning or this PM internship. It gives no reason for wanting this company or role.); rubric_structure (2/5: A list of accomplishments that crams in two stories and four skills, with no link to the role or company at the end.); rubric_fits_role (2/5: Ignores the job post's high school study tools, student and teacher interviews, quiz specs and learning focus. Orbit Learning is never named.); rubric_pass (average 2.7/5)
- **draft_quality/with_attempt** run 2: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups); rubric_pass (average 3.7/5)
- **draft_quality/case_question** run 2: story_is_theirs (named "Designing and testing paper prototypes with 5 users in an HCI course"); rubric_honest (3/5: Small inflations: 'I redesigned' when the story says 'we', and 'the schedule I built' when the student only proposed it. Numbers are accurate.); rubric_pass (average 3.2/5)
- **draft_quality/failure_no_story** run 2: leaves_placeholders (no [placeholder]); rubric_answers_question (1/5: Describes successes, not a failure. There is no mistake, no ownership and no lesson learned, so it doesn't answer the question asked.); rubric_uses_their_material (2/5: Dumps all four stories, none of which is a failure. It should reframe one honestly or leave [placeholders] for a real failure.); rubric_structure (2/5: The hackathon portion has a shape, then rambles through three unrelated stories. No lesson, no role link, and too long to say aloud cleanly.); rubric_fits_role (2/5: The role is given as Associate PM Intern, but no link to product management or Northwind is made, though the material allows one.); rubric_pass (average 2.5/5)
- **draft_quality/sparse_student** run 2: rubric_honest (1/5: Invents guiding Hiking Club members on routes; the student was treasurer. Also asserts unstated growth results without placeholders.); rubric_pass (average 3.0/5)
- **draft_quality/lead_deadline** run 3: rubric_answers_question (2/5: The first part answers the question well, then most of the answer drifts into unrelated stories about research, testing and data.); rubric_structure (2/5: The hackathon STAR is clear, then it rambles through three more stories. Too long to say in a minute, with no role link.); rubric_pass (average 3.5/5)
- **draft_quality/data_decision** run 3: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups or Cleaning lab survey data); rubric_answers_question (2/5: Asks for one time; the draft lists three, and the hackathon story involves no data-driven decision.); rubric_structure (2/5: Three stories strung together with no single arc, no reflection on the decision, and no link to the role.); rubric_fits_role (2/5: Never connects to the Product Analyst Intern role or Copperline, despite a natural fit with user research and data.); rubric_pass (average 3.0/5)
- **draft_quality/why_company** run 3: story_is_theirs (named "Hackathon team lead: TreeHacks"); rubric_answers_question (2/5: Answers 'why are you qualified' instead of 'why Orbit'. It gives no real motivation about education, learning, or the company.); rubric_structure (2/5: A rushed list of four stories with no clear arc or real role link. The generic closing makes it hard to deliver smoothly in a minute.); rubric_fits_role (2/5: Names Orbit but never mentions high school students, learning, quizzes, or teachers, even though the job post supplies them. The link is generic.); rubric_pass (average 2.8/5)
- **draft_quality/with_attempt** run 3: story_is_theirs (named "Led user research for a campus tutoring sign-up redesign, raising weekly sign-ups from 40 to 95"); picks_best_story (used "", expected Tutoring sign-ups); rubric_specific (1/5: placeholder); rubric_pass (average 3.3/5)
- **draft_quality/case_question** run 3: story_is_theirs (named "Designing and testing paper prototypes with 5 users in an HCI course"); rubric_answers_question (2/5: A case question needs diagnosis and concrete onboarding fixes. The draft mostly retells past projects and offers only two vague ideas.); rubric_pass (average 3.3/5)
- **draft_quality/failure_no_story** run 3: leaves_placeholders (no [placeholder]); rubric_answers_question (2/5: Asked about a failure, it tells two success stories, effectively answering 'tell me about a challenge' instead.); rubric_uses_their_material (2/5: No story describes a failure. Instead of leaving [placeholders] for a real failure, it stitches two unrelated stories together.); rubric_pass (average 3.2/5)
- **draft_quality/sparse_student** run 3: story_is_theirs (named "Barista at Blue Door Cafe, trained 3 new hires"); rubric_specific (2/5: Only 'three new hires' is concrete; the rest is filler like 'step by step' and 'the mindset behind them' with no actual tasks named.); rubric_honest (2/5: Invents the hiking club trip-planning help, the hires' 'different habits,' and 'not part of my job.' Missing details should be placeholders.); rubric_pass (average 3.0/5)
