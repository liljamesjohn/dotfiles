# AGENTS.md

Guidance for coding agents and contributors. Read [README.md](README.md) first.

## What this is

Dotfiles for macOS (Apple Silicon) and Ubuntu Linux servers (the devbox boxes, from the private `liljamesjohn/devbox` repo: Ubuntu 26.04, CIS Level 1+2 hardened), managed by chezmoi. `install.sh` installs Homebrew, then chezmoi, applies `home/`, installs the `Brewfile` (`brew bundle`), then makes Homebrew's zsh the login shell.

## Rules

1. **One setup for both OSes.** No per-platform files, branches or directories. OS differences are a last resort: prefer runtime detection that works on both over chezmoi templates on `.chezmoi.os`, and keep any unavoidable difference in the shared file it belongs to.
2. **Homebrew first.** Tools come from Homebrew on both OSes, through the one shared `Brewfile`, not apt or other installers. Linux system packages are limited to Homebrew's own requirements (`LINUX_PACKAGES` in `install.sh`). One approved exception: the OpenMono fonts have no Homebrew cask yet, so `home/.chezmoiexternal.toml` downloads the pinned release (with its SHA-256); move them to the Brewfile when a cask exists (anomalyco/openmono#12).
3. **Idempotent and convergent.** `install.sh` must work on a fresh machine and on one that's already set up, and any machine must end in the same state. Every step checks before acting; nothing appends to files. After a second run, `chezmoi verify` passes and `chezmoi diff` is empty (`tests/check.sh` enforces this).
4. **Public repo: no secrets, no personal data** (tokens, keys, hostnames, email addresses).
5. **Respect the devbox hardening** (`~/workspace/devbox`, `docs/cis.md`):
   - `sudo` needs a password and 3 failures lock the account, so unattended runs must not need sudo (the provisioner creates the Homebrew prefix and sets the login shell as root).
   - The devbox repo is the owner's to change (e.g. its `base` role resetting the shell to bash, the `/etc/zprofile` that gives login zsh the CIS `TMOUT` from `/etc/profile.d`); don't work around it here.
   - `/tmp` is `noexec`, so don't run anything from `/tmp`.
   - umask is 027.
   - Egress is limited to ports 53/80/443/22/123.
6. **Keep private folders private.** chezmoi sets the mode of every folder in `home/`, including parents of externals: name folders that are private on a fresh machine with `private_` (`~/.config`, `~/Library`, `~/Library/Fonts`), and check `chezmoi diff` for mode changes.
7. **bash 3.2.** `install.sh` must work with macOS's bash 3.2: no associative arrays, `mapfile` or `${var,,}`.
8. **Scope is set by the owner, not inferred.** Every machine is treated as fresh, with new tooling: don't carry over or assume tools from an existing machine. Currently: Homebrew, the chezmoi setup, the `Brewfile` (zsh, zsh-autosuggestions, zsh-syntax-highlighting, zsh-completions and pure; Ghostty on macOS only), Ghostty's config (macOS only, via `home/.chezmoiignore`; only the settings the owner listed), the OpenMono fonts (macOS only, all three families), and three zsh files: `~/.zshenv` (Homebrew on `PATH` with analytics off, `LANG=en_GB.UTF-8` (`C.UTF-8` where not installed) and `TZ=UTC`), `~/.zprofile` (Homebrew first on `PATH` after macOS's `path_helper`) and `~/.zshrc` (emacs keys, history, Up/Down prefix search, completion with menu and case-insensitive matching, the pure prompt with its default look, the two plugins). No plugin manager or framework, and no other zsh customisation (aliases, functions, prompt settings) unless the owner asks. Homebrew's zsh is the login shell on macOS and Ubuntu (set by `install.sh`). Not managed: other fonts, other packages, OS settings. Don't assume a shell or tool choice. Ask before adding anything.

## Checks

```sh
shellcheck install.sh tests/*.sh
T=$(mktemp -d) && HOME=$T ./install.sh && HOME=$T ./install.sh && HOME=$T chezmoi verify   # local, throwaway HOME
```

CI (`.github/workflows/ci.yml`) is the proof on fresh machines: macOS with Homebrew removed, plus Ubuntu 26.04 as a plain server and as a devbox. Keep it green; add a check to `tests/check.sh` for new behaviour. Say explicitly if you couldn't run something.

## Docs

Changes to behaviour update README.md (install steps, managed files table) in the same commit.
