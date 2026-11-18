Neon Project:
We are hiding the:
Production key as it holds the real users
Development key stored seperately from main

.env.local holds the production database and Neon settings. .env.development holds the development keys.
Both files are in gitignored on each computer.

Hermes Keys:
The local and development keys are hidden. These include the HERMES_URL, HERMES_API_KEY, and HERMES_MODEL

Gitleaks is used as a safety mechanism to make that the keys do not get pushed to github.
