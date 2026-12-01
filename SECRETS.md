We are holding two types of secrets: **the database connection details and the Anthropic API Key.**

**Development**: All of the information is stored in the .env.development on each of the teammates' laptops, which will be ignored by git. 
**Production**: There is no file holding this information. A teammate will run npm run prod:deploy. The deploy command uses the teammates own neon login and no password is stored in a file. Neon gives the deployed functions their database connection. Therefore, no production database password is saved on the laptop. 
**Read-only production login:** PROD_READONLY_DATABASE_URL is used for checks and is kept in the password manager.


**Gitleaks**

We use Gitleaks in three layers. 
Layer 1: Gitleaks will scan the files you are about to commit. If it detects something, the commit will be blocked. This function has to be turned on per clone using git config core.hooksPath .githooks.
Layer 2: Gitleaks scans the commits you are going to push. It will, also, catch what layer 1 had missed.
Layer 3: Gitleaks will run on every push and pull request. It will scan the entire history and will run even if a teammate never set up the hooks.
Layer 1 and 2 will run on your laptop, while Layer 3 will run on Github.
Gitleaks will run on your computer so that the information never leaves your computer and does not become public to others to see on Github. Gitleaks on Github is used if you have already sent private information to Github. The check will flag and fail the secret. 
Gitleaks will scan for things like API keys, database URLs with passwords, any .env file, and .p8 Apple key files.


**What happens if the key is leaked?**

1. Urgently cancel the leaked key and make a new one.
Anthropic key: console.anthropic.com -> Settings -> API Keys. Delete the old one and create a new one.
Database password: Reset it in the Neon console

2. Put the new key where the old one was
Development: in everyone's .env.development, replace the old key with the new one
Production: In the terminal, type the new key in a hidden prompt and redeploy the agent. (Check server/agent/READ.md for more steps)
Password manager: Update the saved copy with the new key.

3. You can check for any damage
Anthropic: Did someone use our tokens and increased the bill?
Database: Check whether any information has been altered or deleted.

4. Check why Gitleaks had failed
Check whether a teammate's hooks were off, whether Gitleaks was installed, or if they had used the no-verify command.


