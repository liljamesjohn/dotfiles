#!/usr/bin/env bash
# Run install.sh twice as the current user and check the result: the second run must
# converge to the same state, and Homebrew must work. Used by CI on fresh machines;
# safe to run locally (it really installs).
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "::group::install.sh (first run)"
"${repo}/install.sh"
echo "::endgroup::"

echo "::group::install.sh (second run)"
"${repo}/install.sh"
echo "::endgroup::"

echo "::group::checks"
# This process has no Homebrew on PATH: find it in its default prefix.
for prefix in /opt/homebrew /home/linuxbrew/.linuxbrew; do
  if [[ -x "${prefix}/bin/brew" ]]; then
    eval "$("${prefix}/bin/brew" shellenv)"
    break
  fi
done
command -v brew chezmoi

# Every managed file matches the source; nothing left to apply.
chezmoi verify
test -z "$(chezmoi diff)"
test "$(chezmoi source-path)" = "${repo}/home"

# Everything in the Brewfile is installed and runs.
brew bundle check --verbose --file="${repo}/Brewfile"
zsh --version

# Ghostty: macOS only.
if [[ "$(uname -s)" == Darwin ]]; then
  brew list --cask ghostty >/dev/null
  test -d /Applications/Ghostty.app
  # Ghostty itself accepts the managed config (e.g. the theme exists).
  /Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config --config-file="${HOME}/.config/ghostty/config.ghostty"
  echo "ok: Ghostty installed, config valid"

  # OpenMono: 184 fonts in their own folder; ~/Library and ~/Library/Fonts stay private.
  test "$(find "${HOME}/Library/Fonts/OpenMono" -name '*.ttf' | wc -l | tr -d ' ')" = 184
  test "$(stat -f '%Lp' "${HOME}/Library")" = 700
  test "$(stat -f '%Lp' "${HOME}/Library/Fonts")" = 700
  # macOS only registers fonts in the real home, not a throwaway HOME.
  if [[ "${HOME}" == "$(dscl . -read "/Users/$(id -un)" NFSHomeDirectory | sed 's/^NFSHomeDirectory: //')" ]]; then
    fonts="$(/Applications/Ghostty.app/Contents/MacOS/ghostty +list-fonts)"
    for family in "OpenMono" "OpenMono Kinky" "OpenMono Nerd"; do
      grep -qx "${family}" <<<"${fonts}" || { echo "font family not found: ${family}" >&2; exit 1; }
    done
    echo "ok: OpenMono installed (184 fonts), Ghostty finds all three families"
  else
    echo "ok: OpenMono installed (184 fonts); font registration not checked (throwaway HOME)"
  fi
else
  if brew list --cask ghostty >/dev/null 2>&1; then echo "Ghostty installed on $(uname -s)" >&2; exit 1; fi
  test ! -e "${HOME}/.config/ghostty"
  test ! -e "${HOME}/Library"
  echo "ok: no Ghostty, Ghostty config or fonts (not macOS)"
fi

# zsh, started with no Homebrew on PATH, finds it by itself, and an interactive zsh has
# emacs keys (even with a vi $EDITOR), the history search on Up, completion, the pure prompt
# and both plugins, with nothing printed to stderr (e.g. compinit's insecure directories).
zsh_bin="$(brew --prefix)/bin/zsh"
zsh_err="$(mktemp)"
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${HOME}" USER="${USER:-$(id -un)}" TERM=xterm PATH=/usr/bin:/bin EDITOR=vim \
  "${zsh_bin}" -i -c '
  [[ $(command -v brew) == $HOMEBREW_PREFIX/bin/brew ]] || { echo "no brew" >&2; exit 1; }
  [[ $(bindkey -lL main) == "bindkey -A emacs main" ]] || { echo "not emacs keys" >&2; exit 1; }
  [[ $(bindkey "^[[A") == *up-line-or-beginning-search ]] || { echo "Up not bound" >&2; exit 1; }
  (( $+functions[compdef] )) || { echo "no compinit" >&2; exit 1; }
  [[ $prompt_theme[1] == pure ]] || { echo "prompt is not pure" >&2; exit 1; }
  (( $+functions[_zsh_autosuggest_start] )) || { echo "no autosuggestions" >&2; exit 1; }
  (( $+functions[_zsh_highlight] )) || { echo "no syntax highlighting" >&2; exit 1; }
  echo "ok: interactive zsh has brew, emacs keys, history search, completion, pure and both plugins"
' </dev/null 2>"${zsh_err}" || { cat "${zsh_err}" >&2; exit 1; }
if [[ -s "${zsh_err}" ]]; then echo "interactive zsh printed to stderr:" >&2; cat "${zsh_err}" >&2; exit 1; fi
rm -f "${zsh_err}"

# Homebrew's zsh is the login shell and listed in /etc/shells. A login zsh has Homebrew first
# on PATH (after macOS's path_helper), and the language and time zone from ~/.zshenv (the
# system's /etc/zprofile, e.g. a devbox's, doesn't undo them).
case "$(uname -s)" in
  Darwin) login_shell="$(dscl . -read "/Users/$(id -un)" UserShell | sed 's/^UserShell: //')" ;;
  *) login_shell="$(getent passwd "$(id -un)" | cut -d: -f7)" ;;
esac
test "${login_shell}" = "${zsh_bin}"
grep -qxF "${zsh_bin}" /etc/shells
# (grep without -q: with pipefail, grep stopping early would fail the pipeline.)
if locale -a 2>/dev/null | grep -iE '^en_GB\.utf-?8$' >/dev/null; then lang=en_GB.UTF-8; else lang=C.UTF-8; fi
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${HOME}" PATH=/usr/bin:/bin "${login_shell}" -l -c '
  [[ -o login ]] || exit 1
  [[ $path[1] == $HOMEBREW_PREFIX/bin ]] || { echo "PATH is $PATH" >&2; exit 1; }
  [[ $LANG == '"${lang}"' && $TZ == UTC ]] || { echo "LANG is $LANG, TZ is $TZ" >&2; exit 1; }
'
echo "ok: login shell is ${login_shell}, with Homebrew first on PATH"

# A login zsh gets the same idle timeout (TMOUT) as a login bash: set on a devbox by the CIS
# hardening in /etc/profile.d, empty elsewhere.
# shellcheck disable=SC2016 # expanded by the login shells
bash_tmout="$(env -i HOME="${HOME}" PATH=/usr/bin:/bin bash -l -c 'echo "${TMOUT:-}"')"
# shellcheck disable=SC2016 # expanded by the login shells
zsh_tmout="$(env -i HOME="${HOME}" PATH=/usr/bin:/bin "${login_shell}" -l -c 'echo "${TMOUT:-}"')"
test "${zsh_tmout}" = "${bash_tmout}" || { echo "TMOUT: zsh '${zsh_tmout}', bash '${bash_tmout}'" >&2; exit 1; }
echo "ok: login zsh has TMOUT='${zsh_tmout}', as login bash"

# Non-interactive zsh gets Homebrew but no prompt or plugins.
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${HOME}" PATH=/usr/bin:/bin "${zsh_bin}" -c '
  command -v brew >/dev/null || exit 1
  (( ! $+prompt_theme && ! $+functions[_zsh_autosuggest_start] )) || exit 1
  echo "ok: non-interactive zsh has brew, no prompt or plugins"
'

# Every zsh, whatever it inherits, gets the same language (en_GB.UTF-8 where installed,
# else C.UTF-8), UTC times and no Homebrew analytics.
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${HOME}" PATH=/usr/bin:/bin LANG=en_US.UTF-8 TZ=America/New_York "${zsh_bin}" -c '
  [[ $LANG == '"${lang}"' ]] || { echo "LANG is $LANG" >&2; exit 1; }
  [[ $TZ == UTC && $(date +%Z) == UTC ]] || { echo "TZ is $TZ" >&2; exit 1; }
  [[ $HOMEBREW_NO_ANALYTICS == 1 ]] || exit 1
  # The locale really works: a C program run from zsh starts with no locale warning.
  [[ -z $(LC_ALL= locale 2>&1 >/dev/null) ]] || { locale; exit 1; }
  echo "ok: zsh has LANG=$LANG, TZ=UTC, no Homebrew analytics"
'

# Homebrew actually works: install and run a bottle.
brew install --quiet hello
hello
brew config
brew doctor || echo "warning: brew doctor reported issues (see above)"
echo "::endgroup::"
echo "all checks passed"
