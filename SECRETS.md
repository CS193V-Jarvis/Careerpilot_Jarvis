Neon Project:
We are hiding the:
Production key as it holds the real users
Development key stored seperately from main

.env.local holds the production database and Neon settings. .env.development holds the development keys.
Both files are in gitignored on each computer.

AI key:
The Anthropic API key (ANTHROPIC_API_KEY) for Claude. Development's is in the gitignored .env.development; production's is set on Neon only, never on a laptop (see server/agent/README.md). Optional: CLAUDE_MODEL and CLAUDE_EFFORT.

Gitleaks is used as a safety mechanism to make that the keys do not get pushed to github.
