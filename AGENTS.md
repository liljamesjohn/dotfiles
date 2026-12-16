# AGENTS.md

> **Project:** Personal dotfiles, managed with chezmoi, for macOS 27+ and a temporary Ubuntu 26.04 server.
> **Core constraints:** Simplest thing that works; the owner maintains it alone, so every file, script, package or dependency is a cost. Everything must work on both OSes. The server is deleted and recreated often, so setting it up must be one unattended command. The repo is public; assume whoever runs it has a fresh clone from GitHub in a directory of their choosing, so reference no machine-specific paths.

## Toolchain
| Action        | Command                                                                         | Notes                                                                             |
| ------------- | ------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| Syntax check  | `/bin/bash -n <script>`                                                         | Setup scripts; startup files need bash 5                                          |
| Lint scripts  | `shellcheck -s bash <files>`                                                    | Render `.tmpl` scripts for both OSes first; also `dot_bashrc`, `dot_bash_profile` |
| Format check  | `shfmt -ln bash -d <files>`                                                     | Same files; exits 0 when formatted                                                |
| Render        | `~/.local/bin/chezmoi execute-template < <file>.tmpl`                           | Check template output before applying                                             |
| Preview       | `~/.local/bin/chezmoi diff`                                                     | Includes scripts that would run                                                   |
| Apply         | `~/.local/bin/chezmoi apply`                                                    | Runs scripts; changes the real home directory                                     |
| Set up Mac    | `~/.local/bin/chezmoi init --source "$PWD"`                                     | From the repo root; then preview and apply                                        |
| Check Rex config | `rex config check`                                                              | Rex's resume rules and settings from `~/.config/rex/init.lua`; exits 1 on errors  |
| Check VS Code remote | `vscode-ssh-check <user>@<device>.<tailnet>.ts.net`                            | macOS; Remote-SSH end to end, in a separate VS Code window                        |
| Set up server | `sh -c "$(curl -fsLS https://get.chezmoi.io/lb)" -- init --apply <github-user>` | Run as the server's user; pulls `main` from GitHub                                |

## Judgment Boundaries
**NEVER**
- Write a real secret into any file; read secrets at apply time with chezmoi's `protonPass` template function
- Write real names, user names, host names, home folder paths (e.g. `/Users/<name>/`) or email addresses into any file; use placeholders in docs (e.g. `<github-user>`, `<user>@<host>`) and the values in `home/.chezmoidata/github.yaml` in templates
- Skip Git hooks (`--no-verify`); if a hook fails, fix the cause or ask
- Manage pi's per-machine files (`auth.json`, `sessions/`, `trust.json`, `mcp.json`, `models.json`); they hold credentials or machine-specific state
- Set web-search provider key variables (e.g. `EXA_API_KEY`, `PARALLEL_API_KEY`) anywhere in the dotfiles; pi-web-access reads them automatically and cannot be told not to, and web search is keyless by design

**ASK**
- Before adding a file, script, package or dependency
- Before running `chezmoi apply` or `init` on the local machine, or pushing to GitHub
- Before running `mise trust` or adding a package to pnpm's `allowBuilds`; both let a project run code
- Before managing a whole pi file or settings key that may already hold the owner's content (e.g. `AGENTS.md`, `packages`); set individual keys in the modify template instead

**ALWAYS**
- Keep files plain; use a `.tmpl` template only when a plain file cannot work
- Write scripts that run unattended on Ubuntu, can be repeated safely, and stop on the first error
- Keep setup scripts (`.chezmoiscripts/`) compatible with macOS's `/bin/bash` 3.2, since they run before Homebrew's bash exists; startup files may assume bash 5
- Keep the environment section of `~/.bashrc` fast and silent (no subprocesses, no output); pi loads it before every agent command
- Change shared Git settings in `home/dot_config/git/config.tmpl`; `git config --global` only writes the unmanaged, machine-local `~/.gitconfig`
- Update pi's global instructions (`home/dot_config/private_pi/private_agent/AGENTS.md.tmpl`) whenever a change affects the tools or environment agents rely on
- Change pi packages by bumping their exact versions in the settings template (`home/dot_config/private_pi/private_agent/modify_settings.json`); `pi install` changes are reverted on the next apply
- Make any pi extension that overrides a built-in tool pass `shellPath` and `shellCommandPrefix` from `pi.getSettings()`; otherwise its commands run without the managed shell setup
- Manage Node.js through mise's shims and config, not `mise activate` (agent shells have no prompt hooks); keep pnpm settings in `home/dot_config/pnpm/config.yaml`, not `.npmrc` (pnpm 11+ reads only auth from it)
- Update `README.md` when setup or layout changes
- Link the documentation a change relies on, and mark anything not verified
