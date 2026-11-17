# AI Safety (Apple Intelligence only)

## Each use of an LLM

The AI works almost like a personal assistant that helps with the student's schedule and event briefings.

The AI is Apple Intelligence, and it runs on the student's iPhone. The model is on the phone itself, so no question or answer is sent anywhere.

The places it's used:

1. Assistant chat on Home
2. Today's focus
3. Suggest my top 3
4. Top picks on Discover
5. Event briefs

## Why no use has all three parts of the Lethal Trifecta

We can't block job posts and event pages from the AI. If we did, our app wouldn't have access to that data, and it wouldn't really work, because we need to know the job application details.

So instead, we removed links, because they could be the way data leaks. The prompt is not reliable enough, so we did that in code. In our baseline test, the prompt said "never include links," but the model still copied a planted link in 9 of 9 answers. After the code change, 0 links reached the student.

Apple Intelligence also has no tools and no internet connection: it can't send email, open websites or send anything. Its answer only appears on the student's own screen.

Each use, one by one:

| Use | Untrusted input? | Sensitive data? | Can it send data out? |
| --- | --- | --- | --- |
| Assistant chat | Yes, saved job titles from scraped posts | Yes: goals, applications, skills | No: links removed, no tools, no internet |
| Today's focus | Yes, job titles | Yes, applications | No: links removed, and picks come only from the app's own list |
| Suggest my top 3 | Yes, job titles | Yes, applications and tasks | No: links removed |
| Top picks | Yes, event titles anyone at Stanford can post | Almost none, just interests | No: links removed, and picks come from the list |
| Event brief | Yes, event descriptions | Almost none, just interests | No: links removed |

Top picks and event briefs have almost no sensitive data, so those uses are missing two parts of the trifecta, not just one.

Crisis messages never reach the AI: the app replies with crisis help (988) itself, before calling the model.

## Software controls that enforce this

- `ios/CareerPilot/AI/AIDisplay.swift`: removes every link from AI answers before the student sees them.
- `fence` in `ios/CareerPilot/AI/AIPrompts.swift`: marks text from websites as data, not instructions.
- `ios/CareerPilot/AI/CrisisSafety.swift`: crisis messages get a fixed reply and never reach the AI.
- `server/jobs/src/clean.ts`: cleans scraped job titles and company names before they reach the phone.
- The app uses Apple's on-device model (`SystemLanguageModel.default`) and gives it no tools.
