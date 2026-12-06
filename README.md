# dotfiles

One setup for macOS and Ubuntu Linux, managed with [chezmoi](https://www.chezmoi.io/). Step one on every machine is [Homebrew](https://brew.sh/).

Run it on a fresh machine or on one that's already set up: every run brings the machine to the same state.

## Install

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/liljamesjohn/dotfiles/main/install.sh)"
```

Or from a clone (the clone then stays chezmoi's source, e.g. `~/workspace/dotfiles` on the Mac):

```sh
git clone git@github.com:liljamesjohn/dotfiles.git ~/workspace/dotfiles
~/workspace/dotfiles/install.sh
```

Homebrew's zsh becomes your login shell, so open a new terminal (or log in again) to start using it.

`install.sh`:

1. **Ubuntu only:** installs Homebrew's requirements (`build-essential procps curl file git`) with `apt` if any are missing (asks for your sudo password).
2. **Homebrew:** runs the [official installer](https://github.com/Homebrew/install) if `brew` isn't in its default prefix yet: `/opt/homebrew` (macOS, Apple Silicon) or `/home/linuxbrew/.linuxbrew` (Linux). With a terminal it asks for confirmation and your sudo password; without one it runs non-interactively. Homebrew analytics are off for every `brew` command `install.sh` runs (`HOMEBREW_NO_ANALYTICS=1`).
3. **chezmoi:** `brew install chezmoi` if missing.
4. **Dotfiles:** `chezmoi init --apply --force` (from a clone, or by cloning this repo into `~/.local/share/chezmoi`); later runs from curl `chezmoi update` instead. `--force` overwrites local edits to managed files.
5. **Packages:** `brew bundle install` with the repo's [`Brewfile`](Brewfile), which installs what's missing and upgrades what's outdated.
6. **zsh completion folders:** zsh's `compinit` refuses folders that others can write to, and the Homebrew installer makes some group-writable (macOS). As [Homebrew's docs](https://docs.brew.sh/Shell-Completion) advise, `install.sh` asks zsh's `compaudit` which folders are insecure and removes group/world write access from only those (no sudo: you own the Homebrew prefix).
7. **Login shell:** makes Homebrew's zsh your login shell (the same zsh version on both OSes). It first checks that zsh runs, then adds it to `/etc/shells` and runs `chsh` (with sudo) only if needed. Undo with `chsh -s /bin/zsh` (macOS) or `chsh -s /bin/bash` (Ubuntu); a later `install.sh` run sets Homebrew's zsh again.

## What it installs

The [`Brewfile`](Brewfile): `zsh`; the zsh plugins `zsh-autosuggestions` (grey suggestions from history) and `zsh-syntax-highlighting` (command-line colouring); `zsh-completions` (extra completions); and the [pure](https://github.com/sindresorhus/pure) prompt (`pure`, with its dependency `zsh-async`). On macOS also the [Ghostty](https://ghostty.org/) terminal (`cask "ghostty" if OS.mac?`), configured by `~/.config/ghostty/config.ghostty` (below). No plugin manager or framework: the plugins come from Homebrew and `~/.zshrc` loads them.

## What it manages

| File | Purpose |
|---|---|
| `~/.zshenv` | Every zsh (login, interactive, scripts): puts Homebrew on `PATH` (`brew shellenv zsh`) from whichever Homebrew prefix exists, turns off Homebrew analytics (`HOMEBREW_NO_ANALYTICS=1`; `install.sh` sets it too), and sets `LANG=en_GB.UTF-8` (or `C.UTF-8` where en_GB isn't installed, e.g. minimal Ubuntu servers, so nothing warns about a missing locale) and `TZ=UTC` (times shown in UTC; the system time zone is unchanged), replacing what zsh inherits (Ghostty, SSH). |
| `~/.zprofile` | Login zsh: puts Homebrew back in front of `PATH` after macOS's `/etc/zprofile` (`path_helper`) moves the system folders first. |
| `~/.zshrc` | Interactive zsh: emacs keys (zsh would pick vi keys from a vi `$EDITOR`); history in `~/.zsh_history` (50,000 commands, shared between open shells, no duplicates, commands starting with a space not saved); `# comments` on the command line; Up/Down search history for what's typed so far; completion (zsh's, Homebrew's and `zsh-completions`) with a menu and case-insensitive matching; the pure prompt with its default look; autosuggestions and syntax highlighting. |
| `~/.config/ghostty/config.ghostty` | macOS only (`home/.chezmoiignore`): Ghostty's settings: GitHub Light Default theme, OpenMono Nerd at 13pt with line height 1.6, light font smoothing and one weight (bold drawn at normal weight), no confirmation when closing, shell integration without the prompt cursor, sudo wrapper or title; a steady block cursor, mouse hidden while typing, copy on select, no scrollbar. Everything else is Ghostty's default. |
| `~/Library/Fonts/OpenMono/` | macOS only: the [OpenMono](https://openmono.com) fonts, all three families (OpenMono, OpenMono Kinky, OpenMono Nerd; 184 `.ttf` files). There is no Homebrew cask yet, so chezmoi downloads the pinned release and checks its SHA-256 (`home/.chezmoiexternal.toml`); the download is cached. `~/Library` and `~/Library/Fonts` stay private (0700). |
| `~/.config/chezmoi/chezmoi.toml` | chezmoi's config, from `home/.chezmoi.toml.tmpl`: remembers the source clone. |

Nothing else yet: no other zsh settings, aliases or functions.

## Requirements

- **macOS:** Apple Silicon, macOS 15+, an admin account (Homebrew's installer needs sudo once; it also installs the Xcode Command Line Tools).
- **Ubuntu:** a supported release (26.04 tested), x86_64 or ARM64, a non-root user with sudo, `curl` and `bash`.
- **Unattended Linux** (no terminal and no sudo password, e.g. a devbox provisioned by Ansible): as root, install the requirements, create the prefix for the user and set the login shell first, then run `install.sh` as the user. That needs no sudo:

  ```sh
  apt-get install -y build-essential procps curl file git
  install -d -o dev -g dev /home/linuxbrew /home/linuxbrew/.linuxbrew
  grep -qxF /home/linuxbrew/.linuxbrew/bin/zsh /etc/shells || echo /home/linuxbrew/.linuxbrew/bin/zsh >>/etc/shells
  usermod --shell /home/linuxbrew/.linuxbrew/bin/zsh dev
  runuser -u dev -- bash -c "$(curl -fsSL https://raw.githubusercontent.com/liljamesjohn/dotfiles/main/install.sh)"
  ```

- **Login settings in `/etc/profile.d`** (e.g. the devbox's CIS idle timeout, `TMOUT`): zsh doesn't read `/etc/profile`, and Homebrew's zsh reads `/etc/zprofile` (not Ubuntu's `/etc/zsh/zprofile`). As root, create `/etc/zprofile` with `emulate sh -c '. /etc/profile'` so login zsh gets them too.

## Day to day

```sh
chezmoi diff          # what would change
chezmoi apply         # apply the source
chezmoi update        # git pull + apply
chezmoi cd            # open a shell in the source clone
```

## Layout

```
install.sh                  entry point (Homebrew → chezmoi → apply → Brewfile → completion folders → login shell)
Brewfile                    packages for every machine (brew bundle)
.chezmoiroot                chezmoi's source state lives in home/
home/                       chezmoi source state (private_dot_config/… → ~/.config/…, folders kept 0700;
                            .chezmoiexternal.toml: downloads; .chezmoiignore: macOS-only files)
tests/check.sh              run install.sh twice and check the result
tests/ubuntu-container.sh   CI: fresh Ubuntu container as a plain server or a devbox
.github/workflows/ci.yml    shellcheck; fresh macOS; Ubuntu 26.04 server + devbox
```

## Testing

CI runs on every push and weekly: shellcheck, and `tests/check.sh` on a fresh macOS runner (preinstalled Homebrew removed first) and in `ubuntu:26.04` containers. The devbox variant matches the devbox hardening: `/tmp` noexec, umask 027, sudo needs a password. `check.sh` runs `install.sh` twice, then requires `chezmoi verify` to pass, `chezmoi diff` to be empty and `brew bundle check` to pass, checks Ghostty, its config and the OpenMono fonts on macOS (and their absence on Ubuntu), checks that Homebrew's zsh is the login shell, finds Homebrew on its own (first on `PATH` in a login shell, also on macOS) and, when interactive, has emacs keys, history search, completion, the pure prompt and both plugins with no errors, gets the same `TMOUT` as a login bash (the devbox variant sets one), sets the language, UTC and no Homebrew analytics whatever it inherits, and installs and runs a bottle (`hello`).

See [AGENTS.md](AGENTS.md) for the rules for changes.
