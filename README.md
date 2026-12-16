# dotfiles

Personal dotfiles for macOS 27+ and Ubuntu 26.04, managed with [chezmoi](https://www.chezmoi.io/).

Current scope: the latest `bash` from [Homebrew](https://brew.sh/) as the login shell, a small set of command-line tools, Git configuration (on the Mac, GitHub access with a Secure Enclave key: [docs/github.md](docs/github.md)), Node.js (via mise) with pnpm, Go (via mise), and the pi agent harness, on both machines; [Rex](#rex) as the Mac's terminal, with a Rex server on Ubuntu for persistent sessions.

## Layout

- `.chezmoiroot`: tells chezmoi the source state is in `home/`, so repo files like this README stay out of `~`
- `.gitignore`: keeps macOS's `.DS_Store` files out of the repo
- `home/.chezmoi.toml.tmpl`: saves the source directory in chezmoi's config, so a clone outside chezmoi's default location keeps working
- `home/.chezmoiscripts/run_onchange_before_10-install-bash.sh`: installs Homebrew (if missing) and `bash`, then sets it as the login shell
- `home/.chezmoidata/packages.yaml`: Homebrew formulae for both OSes (including mise and pnpm), plus GNU tools, curl-impersonate, the JetBrains Mono font (for Rex) and the Ghostty, [Hex](https://anoma.ly/hex/), Rex, Tailscale and VS Code apps (casks) on macOS
- `home/.chezmoiscripts/run_onchange_after_20-install-packages.sh.tmpl`: installs that list with `brew bundle`; reruns when the list changes
- `home/.chezmoiscripts/run_onchange_after_40-macos-defaults.sh.tmpl`: macOS preferences (Finder, Dock, keyboard, trackpad, dark mode, screenshots, and more) and the `~/Developer` and `~/Pictures/Screenshots` folders; reruns when it changes
- `home/dot_config/mise/config.toml`: global [mise](https://mise.jdx.dev/) tools (Node.js 26 LTS, Go 1.27, and the latest [pi](https://github.com/earendil-works/pi) running on Node 26); projects' `.node-version`, `.nvmrc` and `devEngines.runtime` override it
- `home/.chezmoiscripts/run_onchange_after_30-install-mise-tools.sh.tmpl`: runs `mise install`; reruns when the mise config changes
- `home/dot_config/pnpm/config.yaml`: global pnpm settings (7-day minimum release age, `trustPolicy: no-downgrade`, no pnpm `node` shims or update notices)
- `home/dot_bash_profile`: login shells just load `~/.bashrc`
- `home/dot_bashrc`: an environment section (standard XDG folders; `EDITOR`, `VISUAL`, `LESS`, `DO_NOT_TRACK`; `PNPM_HOME`; PATH with mise shims, pnpm globals, and GNU tools first on macOS) read by every shell, including pi's agent commands; then interactive settings (history, completion, fzf, Starship)
- `home/dot_config/private_pi/private_agent/AGENTS.md.tmpl`: pi's global instructions: the environment and tools (with a macOS or Ubuntu section), how agents use Rex for interactive programs, and web research
- `home/dot_config/private_pi/private_agent/web-search.json.tmpl`: pi-web-access settings: keyless providers only (search: Exa MCP, Parallel MCP, Keenable, DuckDuckGo, enforced by `webSearch.allowedProviders`; fetch: HTTP, Parallel MCP, Jina Reader), with curl-impersonate fetches on macOS
- `home/dot_config/rex/init.lua`: Rex config, read by the Rex server on each machine: a rule that resumes pi after the server restarts, and the "Apply Dotfiles Settings" palette action that gives Rex for Mac your Ghostty look ([Rex](#rex))
- `home/dot_config/rex/themes/catppuccin-mocha-dotfiles`: Catppuccin Mocha with Ghostty's darker background, a Ghostty theme file that the action imports (macOS only)
- `home/.chezmoiscripts/run_onchange_after_70-rex.sh.tmpl`: on Ubuntu, installs Rex's server package and runs your personal server at boot; on macOS, installs Rex's terminal type and ssh guard (`rex terminfo setup`); on both OSes, installs Rex's skill for pi, then checks and reloads `init.lua`; reruns when it or `init.lua` changes
- `home/dot_config/ghostty/config.ghostty`: Ghostty settings (macOS only): your look (Catppuccin Mocha, JetBrains Mono ss01, translucent window), right Option as Alt, command-finished notifications, window restore, longer undo of closed terminals, background updates
- `home/private_Library/Application Support/Code/User/modify_settings.json` (`private_` keeps `~/Library` readable only by you): VS Code settings (macOS): Catppuccin Mocha and JetBrains Mono like Ghostty, no telemetry or AI features, tidy saves, Remote-SSH settings (see [VS Code on a remote host](#vs-code-on-a-remote-host)); sets only these keys and keeps the rest
- `home/.chezmoiscripts/run_onchange_after_50-vscode-extensions.sh.tmpl`: installs missing VS Code extensions, Remote-SSH included (macOS; skipped when VS Code isn't installed)
- `home/.chezmoidata/hex.yaml` and `home/.chezmoiscripts/run_onchange_after_80-hex.sh.tmpl`: macOS only: [Hex](https://anoma.ly/hex/) dictation settings (tap right Option to start and stop, menu bar only, Annotate and Meetings off, a few Labs) and vocabulary, applied with `hex settings apply` and `hex vocabulary add` through the running Hex, plus launch at login; settings not listed keep what you set in Hex's window; reruns when the list changes
- `home/private_Library/Application Support/private_hex/symlink_settings.json` and `home/dot_config/hex/.keep`: macOS only: Hex's settings file lives at `~/.config/hex/settings.json` (beside `hex.config.ts`, Hex's own transforms), linked from `~/Library/Application Support/hex`; Hex writes through the link and keeps it. The file isn't in the repo: Hex rewrites it whole, so the settings come from `hex.yaml`
- `home/.chezmoiexternal.toml.tmpl`: macOS only: downloads Hex's agent skill ([anoma.ly/hex/skill.md](https://anoma.ly/hex/skill.md)) into `~/.agents/skills/hex` for pi, again when it's a week old
- `home/.chezmoiignore`: skips Mac-only files (Ghostty, `~/Library`) on Linux
- `home/dot_config/starship.toml`: a minimal [Starship](https://starship.rs/) prompt that needs no special font
- `home/dot_config/private_pi/private_agent/modify_settings.json`: manages selected pi settings (see [pi](#pi)), keeping all other keys. pi's agent directory is `~/.config/pi/agent` (set by `PI_CODING_AGENT_DIR` in `~/.bashrc`), so start pi from a shell
- `home/.chezmoidata/github.yaml`: your GitHub user name, name and email; change them after you fork this repo
- `home/dot_config/git/config.tmpl`: shared Git settings for every machine, with the identity from `github.yaml`
- `home/create_dot_gitconfig`: created once, never changed; `git config --global` writes here, and its values override the shared config
- `home/dot_config/git/ignore`: global ignore rules (OS clutter, local `.env` files)
- `home/dot_config/git/attributes`: built-in diff drivers, so diff hunk headers name the enclosing function
- `home/dot_config/git/config-macos.tmpl` and `home/dot_config/git/executable_ssh-sign`: macOS only, included by the shared config: every commit and tag signed with the Mac's Secure Enclave key; my repos over SSH, and every push to GitHub too
- `home/private_dot_ssh/config.tmpl` and `home/private_dot_ssh/known_hosts_github`: macOS only: Rex's ssh guard first (its exact line, so `rex terminfo setup` leaves the file alone); SSH to GitHub with the Secure Enclave key, never prompting, against GitHub's pinned host keys; tailnet devices (`*.ts.net`) without prompts, with host keys from Tailscale (`home/private_dot_ssh/executable_tailscale-known-hosts`); hosts for one Mac go in the unmanaged `~/.ssh/config.local`
- `home/dot_local/bin/executable_vscode-ssh-check`: macOS only: checks VS Code's Remote-SSH to a tailnet host end to end ([VS Code on a remote host](#vs-code-on-a-remote-host))
- `home/.chezmoiscripts/run_onchange_after_60-github.sh.tmpl`: macOS only: makes the Mac's Secure Enclave key, signs `gh` in (expiring tokens), adds the key to GitHub for SSH and signing, makes `gh` Git's HTTPS helper, and writes `~/.config/git/allowed_signers` ([docs/github.md](docs/github.md))

## Set up

To use these dotfiles yourself, fork this repo and set your details in `home/.chezmoidata/github.yaml`.

Both machines install chezmoi to `~/.local/bin`. The scripts use `sudo` and ask for your password on macOS.

The first apply replaces existing files without asking (for example `~/.bashrc` and `~/.bash_profile`); chezmoi only prompts for files it wrote before and that were edited since. Preview first on any machine whose files you want to keep.

### Ubuntu

```sh
sh -c "$(curl -fsLS https://get.chezmoi.io/lb)" -- init --apply <github-user>
```

### macOS

```sh
sh -c "$(curl -fsLS https://get.chezmoi.io/lb)"
~/.local/bin/chezmoi init --source "$PWD"  # from the repo root
~/.local/bin/chezmoi diff                  # review what will change
~/.local/bin/chezmoi apply
```

The apply opens your browser to sign `gh` in to GitHub ([docs/github.md](docs/github.md)); stay at the Mac with the screen unlocked. Then do the steps `defaults` can't ([docs/macos.md](docs/macos.md)) and set up Tailscale ([docs/tailscale.md](docs/tailscale.md)).

### Check

Start a new login session (reconnect over SSH, or open a new terminal window), then run:

```sh
echo "$BASH_VERSION"  # expect 5.3.x from Homebrew, not /bin/bash
echo "$SHELL"         # /opt/homebrew/bin/bash or /home/linuxbrew/.linuxbrew/bin/bash
sed --version | head -1  # GNU sed on both OSes
```

Node.js and pnpm (`node` should resolve to `~/.local/share/mise/shims/node`):

```sh
node -v; npm -v; pnpm -v; command -v node  # v26.x, npm, pnpm 12.x, the shim
pnpm config get trustPolicy                # no-downgrade
pnpm store path                            # under ~/.local/share/pnpm/store
mkdir -p /tmp/n24 && cd /tmp/n24 && echo 24 > .node-version && node -v  # v24.x, installed on first use
go version; command -v go                  # go1.27.x, ~/.local/share/mise/shims/go
```

Then in pi (after `/reload` or a restart), run `!echo "$BASH_VERSION"; command -v rg fd jq sed node pnpm go` and expect the same results.

GitHub, on the Mac (more in [docs/github.md](docs/github.md)):

```sh
ssh -T git@github.com        # Hi <github-user>! You've successfully authenticated...
gh auth status               # logged in (keyring), with a token that expires and refreshes
git log -1 --show-signature  # after a commit: Good "git" signature ... ECDSA-SK
```

## pi

The same dotfiles give every machine the same pi version channel, pinned Node.js, and managed settings. These stay per machine and are not managed: `auth.json` (credentials), `trust.json`, `mcp.json`, and `models.json` in `~/.config/pi/agent`, and sessions in `~/.local/state/pi/sessions` (set by `PI_CODING_AGENT_SESSION_DIR` in `~/.bashrc`).

Settings (`~/.config/pi/agent/settings.json`) are managed key by key; every other key is left alone:

- Enforced on every apply, so agents behave the same everywhere: `$schema`, `shellPath`, `shellCommandPrefix`, `selfUpdateCommand`, `npmCommand` (Node 26's npm for packages), `defaultTools` (`+codemode`), `packages` (exact versions; bump them in the settings template, as `pi install` changes are reverted on the next apply), `cacheWarming` (`idle`).
- Applied once, only when missing, then yours to change in `/settings`: `collapseChangelog`, `terminal.showTerminalProgress`, `fullscreenExitOutput` (`resume-hint`), `quietStartup` (`header`), `retry.maxRetries` (5), `hideThinkingBlock`, `warnings.anthropicExtraUsage` (off; pi-claude-pro shows its own notice).
- Not managed: model, provider and thinking level (save them with Ctrl+S in `/model` and `/thinking`), and personal display settings.

Check:

```sh
pi --version                      # latest release
pi update                         # runs: mise upgrade npm:@earendil-works/pi-coding-agent
```

### On a server

Run pi in a Rex session on the server ([Rex](#rex)): in Rex for Mac, **New Session on Host…** (`Option+Cmd+N`), then `cd ~/project && pi`. The session keeps running when the app closes, the connection drops, the Mac sleeps or Tailscale updates itself, and pi comes back in its pane after the server reboots.

- Sign in once per server, without a browser on it: `pi auth login <provider> --no-browser` (device code), or `pi auth login <provider> --api-key` with a key that has a low spending limit. Credentials go when the server is deleted; revoke API keys when you are done.
- Outside Rex (a plain `ssh` shell), work ends with the connection; to pick up pi's last session again: `cd ~/project && pi --continue`.
- One-off scripted tasks: `tailscale ssh <user>@<host> 'cd ~/project && timeout 30m pi -p "..."'`. The `timeout` guards against pi not exiting while an MCP server is connected ([pi#12238](https://github.com/earendil-works/pi/issues/12238)).

## VS Code on a remote host

VS Code's [Remote-SSH](https://code.visualstudio.com/docs/remote/ssh) opens folders on any tailnet device running Tailscale SSH (or another SSH server): the editor runs here, files, terminals and workspace extensions on the host.

- Connect with the device's full MagicDNS name and the remote user: `code --remote ssh-remote+<user>@<device>.<tailnet>.ts.net /home/<user>`, or **Remote-SSH: Connect to Host...** with the same `<user>@<host>`. VS Code installs its server on the host on first use, and again after each VS Code update or server rebuild.
- No prompts: `~/.ssh/config` takes host keys for `*.ts.net` only from Tailscale (`tailscale status --json`, as `tailscale ssh` does), so a rebuilt server's new key is accepted and any other refused, and `BatchMode` makes ssh fail rather than ask. Agents use the same: `ssh <user>@<host> <command>`.
- Settings: Apple's ssh; the remote OS is detected (no platform prompt); TCP forwarding; no agent forwarding; no GitHub sign-in or Git credential prompts through VS Code, so no credentials reach the host; `remote.SSH.defaultExtensions` installs the workspace extensions on every host.
- Long-running work (pi included) belongs in a Rex session on the host, not in VS Code's terminals: a dropped connection or a Tailscale update restarts VS Code's connection, which reconnects by itself but ends what ran in them.

Check, end to end (opens and closes a separate VS Code window; your windows are untouched):

```sh
vscode-ssh-check <user>@<device>.<tailnet>.ts.net   # ends with: OK: VS Code ... opens ...
```

## Rex

[Rex](https://www.superlogical.com/rex/docs) is a terminal whose sessions run on a Rex server, so they keep running when the app closes or the connection drops, and come back after the server restarts. Rex for Mac (the `rex-app` cask, which updates itself; not the `rex` formula, an unrelated Perl tool) runs its own server; on Ubuntu the apply installs Rex's server package and runs your personal server at boot (`rex server install`, with lingering). The Mac connects to a server over `ssh://`, with this Mac's `~/.ssh/config`, so tailnet hosts need no keys or prompts. Nothing listens on the network: Rex has no sign-in of its own and trusts whoever can reach it, so SSH is how its docs advise connecting ([Remote Access](https://www.superlogical.com/rex/docs/linux/remote-access)).

Rex for Mac is the main terminal; Ghostty stays installed and configured as a fallback ([Ghostty](#ghostty)). Rex keeps its look and behaviour in the app's preferences, not in a file, so `init.lua` defines a command palette action that sets them through Rex's own setting actions, to match Ghostty's config: Catppuccin Mocha with the darker background, JetBrains Mono with 10% more line height, padding 10, unfocused panes at 75%, copy on select, right Option as Alt; and, unlike Ghostty, colours read as Display P3 (more saturated), sessions and tabs in a sidebar on the left, and a bar cursor (not blinking; programs may reshape it). Rex has no equivalent of Ghostty's `ss01` letter shapes or `alpha-blending`.

Once per Mac, in Rex (`Cmd+,` opens Settings):

1. **Cmd+Shift+P → Apply Dotfiles Settings**. Run it again after changing the action in `init.lua`.
2. Settings that have no action, as in Ghostty's config:
   - **Interface → Appearance → Advanced customization**: window transparency and background blur, to taste (Ghostty: 90% opaque, glass blur).
   - **Interface → Undo Close**: 30 seconds.
   - **Notifications → Program Activity**: system notifications on, for programs that finish or wait for you while Rex is in the background.
   - **General → Startup**: Open Rex at login, if you like.
3. **Remote Hosts → Add Remote Host…**: `ssh://<user>@<device>.<tailnet>.ts.net` (with `ssh://`; without it Rex looks for a network listener). A rebuilt server with the same name is the same host.
4. **General → Client Info → Remote Control** off, and **Terminal → Permissions**: clipboard read access and links that open apps set to ask, so programs on a server can't drive this Mac or read its clipboard.

- Keys are Rex's defaults; unlike Ghostty, `Cmd+K` switches sessions (clear the screen with `Ctrl+L`). `rex keymap` lists them.
- Terminal type: local Rex terminals use Rex's `xterm-rex` (`~/.terminfo`, from `rex terminfo setup`). Rex's ssh guard, included first in `~/.ssh/config`, sends `xterm-256color` instead to hosts without that entry, as Ghostty's `ssh-env` does; Rex's own connections to a Rex server don't use it.

- Config: `~/.config/rex/init.lua`, read by each machine's own server. The apply runs `rex config check` and `rex config reload`; by hand, run both after an edit.
- pi resumes in its pane after a server restart through the rule in `init.lua` (needed because `~/.bashrc` moves pi's folders). Agents get Rex's skill (`~/.agents/skills/rex`), and pi's global instructions have them run interactive programs in Rex sessions named `agent-<name>`, which show in your sidebar so you can watch them; agents close them before they finish, unless you asked to watch or take over one.
- Update: the Mac app updates itself; on Ubuntu, apt upgrades the `rex` package. A running personal server keeps its version until `rex server stop` (which ends its sessions).

Check on the server, then from the Mac:

```sh
rex server status                                # running, started by the rex socket
rex skill status                                 # Pi: skill current
rex config check                                 # resume rules include pi_dotfiles
rex -S ssh://<user>@<device>.<tailnet>.ts.net ls # from the Mac: the server's sessions
```

## Ghostty

- Settings live in `~/.config/ghostty/config.ghostty`. A config in `~/Library/Application Support/com.mitchellh.ghostty/` loads after it and wins, so keep that one empty or remove it.
- Check a change with `ghostty +validate-config`, then reload with `Cmd+Shift+,`.
- Right Option is Alt (pi's `Alt+Enter` queues a follow-up); left Option types special characters.
- Kept as a fallback: Rex is the main terminal ([Rex](#rex)). Ghostty has no persistent sessions on servers; `brew install tmux` if you ever need them there without Rex.
- Servers don't know Ghostty's terminal type (`xterm-ghostty`), so interactive shells there fall back to `xterm-256color` (`~/.bashrc`).

## Node.js projects

- Pin Node.js with `.node-version` (for example `26`) and pnpm with an exact `"packageManager": "pnpm@<version>"` in `package.json`. mise picks the Node.js version; pnpm switches to the pinned pnpm by itself.
- mise also reads other repos' `.nvmrc` and `package.json` `devEngines.runtime`.
- A project `mise.toml` that sets environment variables or tasks needs `mise trust` once; until then mise's tools fail in that folder with an "untrusted" error.
- pnpm blocks dependency build scripts until they are approved: on `ERR_PNPM_IGNORED_BUILDS`, add the package under `allowBuilds` in `pnpm-workspace.yaml`.

## Update

- Dotfiles: `chezmoi update` (pulls and applies)
- Homebrew packages (including mise and pnpm): `brew upgrade`
- Rex on Ubuntu: `sudo apt-get update && sudo apt-get install --only-upgrade rex`
- Node.js and Go patch releases: `mise upgrade`; change the version in `home/dot_config/mise/config.toml`
