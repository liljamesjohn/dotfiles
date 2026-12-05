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
fish --version
starship --version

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

# fish, started with no Homebrew on PATH, finds it and starship by itself, and an
# interactive fish draws the starship prompt.
fish_bin="$(brew --prefix)/bin/fish"
# shellcheck disable=SC2016 # fish code, expanded by fish
env -i HOME="${HOME}" USER="${USER:-$(id -un)}" TERM=xterm PATH=/usr/bin:/bin "${fish_bin}" -i -c '
  test (command -v brew) = $HOMEBREW_PREFIX/bin/brew; or exit 1
  command -q starship; or exit 1
  set -q STARSHIP_SHELL; or exit 1
  fish_prompt | string length -q; or exit 1
  echo "ok: interactive fish has brew and the starship prompt"
'
# fish is the login shell, listed in /etc/shells, and a login fish has Homebrew.
case "$(uname -s)" in
  Darwin) login_shell="$(dscl . -read "/Users/$(id -un)" UserShell | sed 's/^UserShell: //')" ;;
  *) login_shell="$(getent passwd "$(id -un)" | cut -d: -f7)" ;;
esac
test "${login_shell}" = "${fish_bin}"
grep -qxF "${fish_bin}" /etc/shells
env -i HOME="${HOME}" PATH=/usr/bin:/bin "${login_shell}" -l -c 'status is-login; and command -q brew; and command -q starship' 
echo "ok: login shell is ${login_shell}"

# Non-interactive fish gets Homebrew but doesn't start starship.
# shellcheck disable=SC2016 # fish code, expanded by fish
env -i HOME="${HOME}" PATH=/usr/bin:/bin "${fish_bin}" -c '
  command -q brew; or exit 1
  not set -q STARSHIP_SHELL; or exit 1
  echo "ok: non-interactive fish has brew, no prompt"
'

# Every fish, whatever it inherits, gets the same language (en_GB.UTF-8 where installed,
# else C.UTF-8), UTC times and no Homebrew analytics.
# (grep without -q: with pipefail, grep stopping early would fail the pipeline.)
if locale -a 2>/dev/null | grep -iE '^en_GB\.utf-?8$' >/dev/null; then lang=en_GB.UTF-8; else lang=C.UTF-8; fi
# shellcheck disable=SC2016 # fish code, expanded by fish
env -i HOME="${HOME}" PATH=/usr/bin:/bin LANG=en_US.UTF-8 TZ=America/New_York "${fish_bin}" -c '
  test "$LANG" = '"${lang}"'; or begin; echo "LANG is $LANG" >&2; exit 1; end
  test "$TZ" = UTC; and test (date +%Z) = UTC; or begin; echo "TZ is $TZ" >&2; exit 1; end
  test "$HOMEBREW_NO_ANALYTICS" = 1; or exit 1
  # The locale really works: a C program run from fish starts with no locale warning.
  test -z "$(LC_ALL= locale 2>&1 >/dev/null)"; or begin; locale; exit 1; end
  echo "ok: fish has LANG=$LANG, TZ=UTC, no Homebrew analytics"
'

# Homebrew actually works: install and run a bottle.
brew install --quiet hello
hello
brew config
brew doctor || echo "warning: brew doctor reported issues (see above)"
echo "::endgroup::"
echo "all checks passed"
