# Jarvis

## Secret scanning

[gitleaks](https://github.com/gitleaks/gitleaks) checks for API keys, tokens and passwords in two places:

- **On every push and pull request**, the `gitleaks` GitHub Action scans the full history and fails if it finds a secret.
- **Before each commit and each push, on your machine.** The pre-commit hook scans what you're committing; the pre-push hook scans the commits you're about to send to GitHub, which catches anything committed with `--no-verify`. Install gitleaks (`brew install gitleaks` on macOS), then turn on both hooks once per clone:

  ```sh
  git config core.hooksPath .githooks
  ```

If it flags something that isn't a secret, add the fingerprint it prints to `.gitleaksignore`.
