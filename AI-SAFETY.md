# AI Safety

<!-- Write this file by hand (course requirement). Replace each checklist with your own words.
     Source: docs/ai-checkpoint-notes.md ("Every use of an LLM", "Lethal Trifecta"). -->

## Each use of an LLM

<!-- Facts: 6 uses: assistant chat, Today's focus, Suggest my top 3, Top picks, event brief
     (Hermes via the agent function if opted in, else Apple on-device), and the web
     prototype's claude.ai chat. Table in the notes. -->

## Why no use has all three parts of the Lethal Trifecta

<!-- Facts: untrusted input YES (scraped job titles, Stanford event text); sensitive data YES
     for chat/focus/tasks; external communication is the leg removed: no tools, answers only
     to the asking student, links stripped twice. Baseline showed the model DOES copy an
     injected link 9/9 times, so the control is in code, not the prompt.
     Your call: explain in your words why removing this leg is enough, and the known gap
     (Hermes tools/memory off is a config requirement the code can't check). -->

## Software controls that enforce this

<!-- Facts (file → what it does): server/agent/src/safety.ts noLinks, fence, withoutName,
     isCrisis; server/agent/src/tasks.ts data-only API, JSON checks; server/agent/src/index.ts
     sign-in + rate limit; ios/CareerPilot/AI/AIDisplay.swift clean/attributed;
     server/jobs/src/clean.ts; CrisisSafety.swift. -->
