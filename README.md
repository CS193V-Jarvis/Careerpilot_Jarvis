# Jarvis

## Secret scanning

[gitleaks](https://github.com/gitleaks/gitleaks) checks for API keys, tokens and passwords in two places:

- **On every push and pull request**, the `gitleaks` GitHub Action scans the full history and fails if it finds a secret.
- **Before each commit, on your machine.** Install gitleaks (`brew install gitleaks` on macOS), then turn on the hook once per clone:

  ```sh
  git config core.hooksPath .githooks
  ```

If it flags something that isn't a secret, add the fingerprint it prints to `.gitleaksignore`.
