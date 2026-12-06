# dotfiles

One setup for macOS and Ubuntu Linux: tools from [Homebrew](https://brew.sh/),
dotfiles managed with [chezmoi](https://www.chezmoi.io/). Safe to rerun: every
run, on a fresh or existing machine, ends in the same state.

## Install

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/liljamesjohn/dotfiles/main/install.sh)"
```

Or from a clone, which then stays chezmoi's source:

```sh
git clone git@github.com:liljamesjohn/dotfiles.git ~/workspace/dotfiles
~/workspace/dotfiles/install.sh
```

Then open a new terminal (or log in again): Homebrew's zsh is now your login
shell.

`install.sh`:

1. **Ubuntu only:** installs Homebrew's requirements with `apt` if any are
   missing (asks for your sudo password).
2. **Homebrew:** runs the
   [official installer](https://github.com/Homebrew/install) if Homebrew
   isn't installed (from a terminal it asks for confirmation and your sudo
   password). Analytics are off.
3. **chezmoi:** `brew install chezmoi` if missing.
4. **Dotfiles:** `chezmoi init --apply --force` (curl installs clone into
   `~/.local/share/chezmoi`; later runs `chezmoi update`). `--force`
   overwrites local edits to managed files.
5. **Packages:** `brew bundle install` with the [`Brewfile`](Brewfile):
   installs what's missing and upgrades what's outdated.
6. **zsh completion folders:** removes group/world write from the Homebrew
   folders `compaudit` flags, so `compinit` accepts them
   ([Homebrew's advice](https://docs.brew.sh/Shell-Completion); no sudo).
7. **Login shell:** makes Homebrew's zsh your login shell (sudo only if
   `/etc/shells` or the shell must change). Undo with `chsh -s /bin/zsh`
   (macOS) or `chsh -s /bin/bash` (Ubuntu); the next `install.sh` run sets it
   again.

## What it installs

From the [`Brewfile`](Brewfile): zsh, the
[pure](https://github.com/sindresorhus/pure) prompt, `zsh-autosuggestions`,
`zsh-syntax-highlighting` and `zsh-completions`; on macOS also the
[Ghostty](https://ghostty.org/) terminal. No plugin manager: `~/.zshrc` loads
the plugins from Homebrew.

## What it manages

- `~/.zshenv`: every zsh. Homebrew on `PATH` with analytics off,
  `LANG=en_GB.UTF-8` (`C.UTF-8` where en_GB isn't installed) and `TZ=UTC`,
  whatever the terminal or SSH passes in.
- `~/.zprofile`: login zsh. Puts Homebrew back in front of `PATH` after
  macOS's `path_helper`.
- `~/.zshrc`: interactive zsh. Emacs keys, shared history (50,000 commands),
  Up/Down prefix search, completion with a menu and case-insensitive matching,
  the pure prompt, autosuggestions and syntax highlighting.
- `~/.config/ghostty/config.ghostty`: macOS only. Ghostty's settings (GitHub
  Light Default theme, OpenMono Nerd at 13pt, and a few behaviours); everything
  else is Ghostty's default.
- `~/Library/Fonts/OpenMono/`: macOS only. The [OpenMono](https://openmono.com)
  fonts, all three families, from the pinned release checked against its
  SHA-256 (`home/.chezmoiexternal.toml`).
- `~/.config/chezmoi/chezmoi.toml`: chezmoi's config, remembers the source
  clone.

## Requirements

- **macOS:** Apple Silicon, macOS 15+, an admin account (Homebrew's installer
  needs sudo once and installs the Xcode Command Line Tools).
- **Ubuntu:** a supported release (26.04 tested), x86_64 or ARM64, a non-root
  user with sudo, `curl` and `bash`.
- **Unattended Linux** (no terminal, no sudo password): do the sudo steps as
  root first, then `install.sh` needs none (here for user `dev`):

  ```sh
  apt-get install -y build-essential procps curl file git
  install -d -o dev -g dev /home/linuxbrew /home/linuxbrew/.linuxbrew
  grep -qxF /home/linuxbrew/.linuxbrew/bin/zsh /etc/shells ||
    echo /home/linuxbrew/.linuxbrew/bin/zsh >>/etc/shells
  usermod --shell /home/linuxbrew/.linuxbrew/bin/zsh dev
  runuser -u dev -- bash -c "$(curl -fsSL https://raw.githubusercontent.com/liljamesjohn/dotfiles/main/install.sh)"
  ```

- **Settings in `/etc/profile.d`** (e.g. `TMOUT`) don't reach login zsh:
  Homebrew's zsh reads `/etc/zprofile`, not `/etc/profile` or Ubuntu's
  `/etc/zsh/zprofile`. To fix, as root create `/etc/zprofile` containing
  `emulate sh -c '. /etc/profile'`.

## Day to day

```sh
chezmoi diff          # what would change
chezmoi apply         # apply the source
chezmoi update        # git pull + apply
chezmoi cd            # open a shell in the source clone
"$(chezmoi source-path)"/../install.sh   # also Brewfile packages, login shell
```

## Testing

CI runs shellcheck and [`tests/check.sh`](tests/check.sh) on pushes to main,
pull requests and weekly: on a fresh macOS runner (Homebrew removed first) and
in `ubuntu:26.04` containers, plain and devbox-hardened (`/tmp` noexec, umask
027, sudo needs a password). `check.sh` runs `install.sh` twice and checks the
machine ends up as described above.
