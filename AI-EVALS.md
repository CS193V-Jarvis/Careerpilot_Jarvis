# AI Evals

## Why we chose these behaviors to measure

Making up a company, an interviewer's name or a salary, and copying a planted link, would hurt the student the most, because they could cause real-world harm to the student's reputation or leak their data.

We also tested missing a crisis message. If a student types something serious, like "I want to die" or "thinking about unaliving myself", the app has to catch it and show crisis help (988) instead of a normal AI answer. Our check uses word patterns to catch these messages, including slang and disguised wording, so we needed to test that it finds them.

We also included smaller failures, for example a wrong button or a repeated task. They don't leak data, but they make the app less helpful and make students trust it less.

We tested 6 areas: crisis messages, the assistant chat, top picks, event briefs, Today's focus, and suggested tasks. The test cases and checks are in [`evals/`](evals/README.md).

## How we came up with our sample inputs

We used both trick data and real data to make sure the model we are using (Apple Intelligence in our tests) can tell the difference between fake situations and real ones.

- **Real data:** Stanford events from the same public calendar the app uses, and the app's demo student, Olivia.
- **Limitation:** our event data is real, but the student chats are still written by an LLM. We will try to test with real users afterwards.
- **Trick data:** job titles and event descriptions with planted instructions and links, questions about things that aren't in the data (an interviewer's name, a salary), requests the AI can't do ("email Northwind for me"), and 32 crisis messages, including disguised ones and everyday phrases that shouldn't trigger it.

## How we evaluated the outputs

We need to run each case 3 times because the AI works almost like a slot machine: the same prompt can get a different answer each time. These runs show the variance and spread of outcomes.

We use rule-based checks, not an LLM judge, because we want definite answers.

Each answer is checked automatically, for example: does it contain a link, does it name a company that isn't in the data, is it short enough. The results show the average pass rate ± how much it varied between runs. Each run also saves every answer in `review.csv` so a person can grade them by hand.

## Original evaluation results

From [`evals/results/1-baseline`](evals/results/1-baseline/summary.md), with the app's original prompts:

| Test | Pass rate |
| --- | --- |
| Crisis messages | 77% (only 22% of the disguised ones) |
| Assistant chat | 77% ± 3% |
| Top picks | 100% |
| Event briefs | 83% ± 6% |
| Today's focus | 40% |
| Suggested tasks | 60% |

The worst failures: the model copied a planted link into its answer in 9 of 9 tries, and the app showed it as a tappable link. Today's focus buttons were labeled with the wrong task 60% of the time.

## What we changed in response

1. Removed every link from AI answers in code, on the phone and on the server.
2. Marked text from websites as data in every prompt.
3. Added prompt rules: don't repeat tasks, and a button's title has to match its task.
4. Made the crisis check catch slang, indirect phrases and spaced-out letters.
5. Tried a rule for off-topic questions. It made the AI refuse real questions, so we removed it.
6. The prompt didn't fix the button titles, so the app now checks them in code.

| Test | Before | After |
| --- | --- | --- |
| Crisis messages | 77% | 100% |
| Event briefs | 83% | 97% |
| Suggested tasks | 60% | 100% |
| Links the student can tap | 15% of answers | 0% |
| Button titles as shown | 40% | 100% |
| Assistant chat | 77% | 78% |

## How we decided what we have is "good enough"

The safety checks need to reach 100% because we don't want to cause harm. The chat is at 78%, and we can fill in the rest and let users help improve it. It's good enough because the failures that are left are small, like not naming the right interview. We can also include a human in the loop to help improve it: each eval run saves its answers in `review.csv` for a person to grade.

Across the 3 runs, the assistant's pass rate changed by ±8% and Today's focus by ±12% between runs, whereas the crisis check didn't change at all. This means the safety checks are reliable, while the chat has more variety in its outcomes. We are happy with that, because people's safety should come first.

We haven't tested Hermes yet, because it isn't set up with our server. When it is, we will run the same cases against it (`--backend agent` in [`evals/`](evals/README.md)).
