# AGENTS.md

Guidance for coding agents and contributors. Read [README.md](README.md) first.

## What this is

Dotfiles for macOS (Apple Silicon) and Ubuntu Linux servers (the devbox boxes, from the private `liljamesjohn/devbox` repo: Ubuntu 26.04, CIS Level 1+2 hardened), managed by chezmoi. `install.sh` installs Homebrew, then chezmoi, then applies `home/`.

## Rules

1. **One setup for both OSes.** No per-platform files, branches or directories. OS differences are a last resort: prefer runtime detection that works on both (like the Homebrew prefix loop in `home/dot_profile`) over chezmoi templates on `.chezmoi.os`, and keep any unavoidable difference in the shared file it belongs to.
2. **Homebrew first.** Tools come from Homebrew on both OSes, not apt or other installers. Linux system packages are limited to Homebrew's own requirements (`LINUX_PACKAGES` in `install.sh`).
3. **Idempotent and convergent.** `install.sh` must work on a fresh machine and on one that's already set up, and any machine must end in the same state. Every step checks before acting; nothing appends to files. After a second run, `chezmoi verify` passes and `chezmoi diff` is empty (`tests/check.sh` enforces this).
4. **Public repo: no secrets, no personal data** (tokens, keys, hostnames, email addresses).
5. **Respect the devbox hardening** (`~/workspace/devbox`, `docs/cis.md`):
   - `sudo` needs a password and 3 failures lock the account, so unattended runs must not need sudo (the provisioner creates the Homebrew prefix as root).
   - `/tmp` is `noexec`, so don't run anything from `/tmp`.
   - umask is 027.
   - Egress is limited to ports 53/80/443/22/123.
   - `TMOUT` is read-only, so shell files must not set or unset it.
   - Login is a bash login shell via Tailscale SSH, so `~/.profile` must keep reading `~/.bashrc`.
6. **POSIX shell startup.** `home/dot_profile` is read by sh, bash and zsh (via `emulate sh`): POSIX syntax only. `install.sh` is bash and must work with macOS's bash 3.2: no associative arrays, `mapfile` or `${var,,}`.
7. **Scope.** Currently only Homebrew and the chezmoi setup. Don't add packages, shell customisation or OS settings without the owner asking.

## Checks

```sh
shellcheck install.sh tests/*.sh && shellcheck -s sh home/dot_profile
T=$(mktemp -d) && HOME=$T ./install.sh && HOME=$T ./install.sh && HOME=$T chezmoi verify   # local, throwaway HOME
```

CI (`.github/workflows/ci.yml`) is the proof on fresh machines: macOS with Homebrew removed, plus Ubuntu 26.04 as a plain server and as a devbox. Keep it green; add a check to `tests/check.sh` for new behaviour. Say explicitly if you couldn't run something.

## Docs

Changes to behaviour update README.md (install steps, managed files table) in the same commit.
