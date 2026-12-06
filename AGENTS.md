Dotfiles (macOS + hardened Ubuntu) via chezmoi; entry point `install.sh`.

- Tools go in the `Brewfile`; anything else needs a `# not-homebrew: <reason>`
  tag.
- Every `install.sh` step checks before acting; CI tests a second run and a
  repair run.
- Public repo: no secrets or personal data (e.g. hostnames).
- **bash 3.2.** Scripts that run on macOS (`install.sh`, `tests/check.sh`)
  must work with its bash 3.2: no associative arrays, `mapfile` or `${var,,}`.
- Run `tests/lint.sh`. To test install changes: `HOME=$(mktemp -d)
  tests/check.sh` (uses this machine's Homebrew and login shell).
- Add a check for new behaviour, and say which checks you couldn't run (e.g.
  the Ubuntu CI jobs).
