# AI Consent

## What we found in the AI providers' data policies

- **Apple Intelligence (on the iPhone):** the model runs on the phone, so nothing is sent to Apple. We don't use Apple's Private Cloud Compute. Apple says it doesn't train its models on users' private data unless they opt in. ([Foundation Models framework](https://developer.apple.com/foundation-models-framework/), [Apple Machine Learning Research](https://machinelearning.apple.com/research/introducing-apple-foundation-models))
- **Agent37 (hosts our Hermes Agent):** conversations stay on our instance and aren't copied into Agent37's database. Request logs keep only metadata, not what was said, for up to 30 days. Agent37 says it never trains AI models on our data. ([privacy](https://www.agent37.com/privacy), [terms](https://www.agent37.com/terms))
- **The AI model (OpenAI or Anthropic, depending on our Hermes setup, through their business API):** not used for training by default, and kept for up to 30 days for safety checks. ([OpenAI data controls](https://developers.openai.com/api/docs/guides/your-data), [Anthropic API data retention](https://platform.claude.com/docs/en/manage-claude/api-and-data-retention))
- **Our own server:** doesn't store questions or answers, only how many requests each account makes per hour.

## How we tell users what happens to their data

Before turning on the cloud AI, the student sees what's sent, what's never sent, and where it goes. This is because if people see what's sent and what's never sent, they know what they are consenting to. Normally, a checkbox is usually ignored.

Other than that, it's off by default, so nothing leaves the phone unless the user is happy with it, and they can switch it back whenever they want. Each answer is labeled with which AI wrote it, and the student's name is removed on the phone before anything is sent.
