# AI Consent

## What we found in the AI providers' data policies

- **Apple Intelligence (on the iPhone):** the model runs on the phone, so nothing is sent to Apple. We don't use Apple's Private Cloud Compute. Apple says it doesn't train its models on users' private data unless they opt in. ([Foundation Models framework](https://developer.apple.com/foundation-models-framework/), [Apple Machine Learning Research](https://machinelearning.apple.com/research/introducing-apple-foundation-models))
- **Anthropic (Claude), for the cloud AI** (business API, with our API key): not used for training by default, and deleted within 30 days. Some high-capability models keep data for 30 days for safety work. ([Anthropic API data retention](https://platform.claude.com/docs/en/manage-claude/api-and-data-retention))
- **Claude's web search (Find prep online only):** the search runs on Anthropic's servers, only on our list of trusted sites. The request has only the company, role and interview round name, nothing about the student.
- **Our own server (Neon):** calls Claude for the app. It doesn't store questions or answers, only how many requests each account makes per hour and per day.
- **We no longer use Hermes, Agent37, Nous Portal or OpenAI.** The app calls Claude from our own server instead. The Hermes version is kept as a backup branch, and if we ever use it again we will update this page first, including turning on Nous Portal's Privacy Mode.
- **Google and Apple sign-in:** Google (and Apple, when we add it) gives our sign-in service the student's name and email. We keep only the email. The name is replaced with a stand-in on our server and kept on the phone. Students can see which ways they sign in, and disconnect Google, in Profile → Account.
- **The web prototype on claude.ai:** when the prototype runs as a claude.ai Artifact, its chat goes through the viewer's own claude.ai account, so Anthropic's consumer terms apply, not the business API terms. The viewer chooses whether their chats can be used to train Claude: if they allow it, chats are kept for up to 5 years; if not, for 30 days. Chats flagged by safety systems can be kept for up to 2 years. The prototype only has fake demo data, and on a normal browser it uses scripted replies with no AI. ([consumer terms update](https://www.anthropic.com/news/updates-to-our-consumer-terms), [how long Anthropic stores data](https://privacy.claude.com/en/articles/10023548-how-long-do-you-store-my-data), [model training](https://privacy.claude.com/en/articles/10023580-is-my-data-used-for-model-training))

## How we tell users what happens to their data

Before turning on the cloud AI, the student sees what's sent, what's never sent, and where it goes. This is because if people see what's sent and what's never sent, they know what they are consenting to. Normally, a checkbox is usually ignored.

Other than that, it's off by default, so nothing leaves the phone unless the user is happy with it, and they can switch it back whenever they want. Each answer is labeled with which AI wrote it, and the student's name is removed on the phone before anything is sent.

Recording a coffee chat or a practice answer uses the microphone only while the student taps Record. Speech becomes text on the phone, the audio is never saved, and the notes are made by Apple Intelligence on the phone, even when the cloud AI is on. Before recording a chat, the student confirms the other person agreed.

The interview coach also runs only on the phone. It remembers scores and things to work on, never what the student said, and they can turn that off or clear it in Profile.

When the student taps 👍 or 👎 on an AI answer, the app can learn lessons like "keep answers short". The consent sheet lists lessons under what's sent, because they're added to what the AI reads. The feedback itself is never sent. The student can see, switch off and delete every lesson, or turn learning off, in Profile.

What's never sent to any AI: the student's name, their coffee chat contacts, and what Career Pilot remembers about them. Memory stays on the phone and in their encrypted account copy, and they can see it, turn it off or clear it in Profile → "What Career Pilot remembers".
