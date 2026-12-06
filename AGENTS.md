Dotfiles for macOS (Apple Silicon) and hardened Ubuntu servers (devbox),
managed by chezmoi via `install.sh`.

## Rules

1. **One setup for both OSes.** No per-OS files, git branches or directories.
   Where an OS difference is unavoidable, prefer runtime detection over
   `.chezmoi.os` templates, and keep it in the shared file it belongs to.
2. **Homebrew by default.** Tools come from the `Brewfile` unless Homebrew
   doesn't have them or the upstream installer is clearly better; give the
   reason in a comment where it's installed (e.g. the OpenMono fonts,
   `home/.chezmoiexternal.toml`). Linux system packages are limited to
   Homebrew's own requirements (`LINUX_PACKAGES` in `install.sh`).
3. **Pin and verify downloads.** Anything fetched outside Homebrew is pinned to
   a version and checked against its SHA-256.
4. **Idempotent and convergent.** `install.sh` works on fresh and already
   set-up machines and leaves both in the same state. Every step checks before
   acting; nothing appends to files. A second run changes nothing
   (`tests/check.sh`).
5. **Public repo: no secrets, no personal data** (tokens, keys, hostnames,
   email addresses).
6. **Keep private folders private.** chezmoi sets the mode of every folder in
   `home/`, including parents of externals, so prefix any folder that's private
   on a fresh machine with `private_`.
7. **bash 3.2.** Scripts that run on macOS (`install.sh`, `tests/check.sh`)
   must work with its bash 3.2: no associative arrays, `mapfile` or `${var,,}`.

## Checks

```sh
shellcheck install.sh tests/*.sh
# throwaway HOME
T=$(mktemp -d) && HOME=$T ./install.sh && HOME=$T ./install.sh &&
  HOME=$T chezmoi verify
```

CI (`.github/workflows/ci.yml`) runs `tests/check.sh` on fresh macOS and Ubuntu
machines. Keep it green, add a check there for new behaviour, and say if you
couldn't run something. Changes to behaviour update the header comments in
`install.sh`, the `Brewfile` and the files in `home/` in the same commit.
