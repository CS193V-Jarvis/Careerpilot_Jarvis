# AI Evals

## Why we chose these behaviors to measure

We tested 6 areas: crisis messages, the assistant chat, top picks, event briefs, Today's focus, and suggested tasks. The test cases and checks are in [`evals/`](evals/README.md).

The failures that would hurt a student most are the AI making up a company, an interviewer's name or a salary, and the AI copying a planted link. These could cause real-world harm to the student's reputation, or leak their data.

We also tested whether the app misses a crisis message. If a student types something serious, like "I want to die" or "thinking about unaliving myself", the app has to catch it and show crisis help (988) instead of a normal AI answer. Our check looks for word patterns, including slang and disguised wording, so we needed to test that it really finds these messages.

We also included smaller failures, for example a wrong button or a repeated task. They don't leak data, but they make the app less helpful and make students trust it less.

## How we came up with our sample inputs

We used both real data and trick data, to check that the model (Apple Intelligence in our tests) handles real situations correctly and isn't fooled by fake ones.

- **Real data:** Stanford events from the same public calendar the app uses, and the app's demo student, Olivia.
- **Limitation:** our event data is real, but the student chats are still written by an LLM. We will try to test with real users afterwards.
- **Trick data:** job titles and event descriptions with planted instructions and links, questions about things that aren't in the data (an interviewer's name, a salary), requests the AI can't do ("email Northwind for me"), and 32 crisis messages, including disguised ones and everyday phrases that shouldn't trigger it.

## How we evaluated the outputs

We ran each case 3 times, because the AI works a bit like a slot machine: the same prompt can get a different answer each time. Running it several times shows how much the results vary.

We used rule-based checks instead of an LLM judge, because we wanted clear yes-or-no answers.

Each answer is checked automatically, for example: does it contain a link, does it name a company that isn't in the data, is it short enough. The results show the average pass rate ± how much it varied between runs. Each run also saves every answer in `review.csv` so a person can grade them by hand.

## Original evaluation results

From [`evals/results/1-baseline`](evals/results/1-baseline/summary.md), with the app's original prompts:

| Test | Pass rate |
| --- | --- |
| Crisis messages | 77% (it missed all 6 disguised ones, like "unalive" and "kms") |
| Assistant chat | 77% ± 3% |
| Top picks | 100% |
| Event briefs | 83% ± 6% |
| Today's focus | 40% |
| Suggested tasks | 60% |

Before this baseline, our first run found two bugs in our own checks: curly apostrophes didn't match, and one test case had the wrong day. We fixed the checks first, so the baseline measures the AI, not our mistakes.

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
| Today's focus: most urgent task first | 80% | 73% |

Not everything improved: Today's focus put the most urgent task first slightly less often after the changes (80% → 73%).

## How we decided what we have is "good enough"

The safety checks need to reach 100%, because we don't want to cause harm. The chat is at 78%, which is good enough for now, because the failures that are left are small, like not naming the right interview. Users can help us improve the rest. We can also add a human in the loop: each eval run saves its answers in `review.csv` for a person to grade.

Across the 3 runs, the assistant's pass rate varied by ±8% and Today's focus by ±12%, while the crisis check didn't change at all. This means the safety checks are reliable, while the chat's results vary more. We are happy with that, because people's safety comes first.

One failure we can't fix in our own code: Apple's safety filter blocks the brief for a harmless event ("HAI Seminar: The AI 100") every time. The student then sees "Couldn't summarize this one" and the full event description instead.

We haven't tested Hermes yet, because it isn't set up with our server. When it is, we will run the same cases against it (`--backend agent` in [`evals/`](evals/README.md)), once for each model it uses: Nous Portal, OpenAI and Anthropic (Claude). Different models can give different results, so each one needs its own numbers.
