#!/usr/bin/env bash
# Run install.sh as the current user and check the result: a second run changes nothing,
# a third run repairs a damaged setup, and everything works. Used by CI on fresh machines.
# Locally: HOME=$(mktemp -d) tests/check.sh (it really installs Homebrew, the Brewfile
# and the login shell; only the dotfiles go to the throwaway HOME).
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
case "$(uname -s)" in
  Darwin) stat_mode=(stat -L -f '%Lp %N') ;;
  *) stat_mode=(stat -L -c '%a %n') ;;
esac
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

login_shell() {
  case "$(uname -s)" in
    Darwin) dscl . -read "/Users/$(id -un)" UserShell | sed 's/^UserShell: //' ;;
    *) getent passwd "$(id -un)" | cut -d: -f7 ;;
  esac
}

# Outside CI, don't change this machine's login shell: run only where install.sh already set it.
if [[ -z "${CI:-}" ]]; then
  case "$(uname -s)" in
    Darwin) want=/opt/homebrew/bin/zsh ;;
    *) want=/home/linuxbrew/.linuxbrew/bin/zsh ;;
  esac
  if [[ "$(login_shell)" != "${want}" ]]; then
    echo "not running: the login shell is $(login_shell), and install.sh would change it to ${want}." >&2
    echo "Run install.sh first if you want that, or leave this to CI." >&2
    exit 1
  fi
fi

# Folder permissions in HOME before installing ("mode path"); compared at the end.
dir_modes() {
  find "${HOME}" -maxdepth 3 -type d -print0 2>/dev/null | xargs -0 "${stat_mode[@]}" 2>/dev/null || true
}

# Everything install.sh controls: each file chezmoi manages (mode and contents), the names
# in HOME, shell files it doesn't manage, /etc/shells, the login shell, Homebrew's packages
# and its zsh completion folders.
snapshot() {
  local prefix p
  prefix="$(brew --prefix)"
  (
    cd "${HOME}"
    chezmoi managed --include=all | while IFS= read -r p; do
      if [[ -L "${p}" ]]; then echo "link $(readlink "${p}") ${p}"
      elif [[ -d "${p}" ]]; then echo "dir $("${stat_mode[@]}" "${p}")"
      elif [[ -f "${p}" ]]; then echo "file $("${stat_mode[@]}" "${p}") $(cksum <"${p}")"
      else echo "missing ${p}"; fi
    done
    for p in .profile .bashrc .bash_profile .zlogin .zlogout; do
      if [[ -e "${p}" ]]; then echo "unmanaged ${p} $(cksum <"${p}")"; fi
    done
    echo "names: $(find . -mindepth 1 -maxdepth 1 | sort | tr '\n' ' ')"
    if [[ -d Library/Fonts ]]; then echo "fonts: $(find Library/Fonts -mindepth 1 | sort | tr '\n' ' ')"; fi
  )
  echo "/etc/shells $(cksum </etc/shells)"
  echo "login shell $(login_shell)"
  brew list --versions
  brew list --cask --versions
  "${stat_mode[@]}" "${prefix}/share" "${prefix}/share/zsh" "${prefix}/share/zsh/site-functions" \
    "${prefix}/share/zsh-completions"
}

same_snapshot() {
  snapshot >"${work}/$2"
  diff -u "${work}/$1" "${work}/$2" || { echo "$3" >&2; exit 1; }
}

dir_modes >"${work}/modes-before"

echo "::group::install.sh (first run)"
"${repo}/install.sh"
echo "::endgroup::"

# This process has no Homebrew on PATH: find it in its default prefix.
for prefix in /opt/homebrew /home/linuxbrew/.linuxbrew; do
  if [[ -x "${prefix}/bin/brew" ]]; then
    eval "$("${prefix}/bin/brew" shellenv)"
    break
  fi
done
command -v brew chezmoi
snapshot >"${work}/after-first"

echo "::group::install.sh (second run)"
"${repo}/install.sh"
echo "::endgroup::"
same_snapshot after-first after-second "the second run changed something (diff above): make that step check before acting"
echo "ok: the second run changed nothing"

echo "::group::install.sh (third run, repairs a damaged setup)"
echo "# local edit" >>"${HOME}/.zshrc"
rm "${HOME}/.zprofile"
# World-writable: unsafe for compinit everywhere (group-writable is fine on Linux, where
# the group is the user's own).
chmod o+w "$(brew --prefix)/share/zsh-completions"
if [[ "$(uname -s)" == Darwin ]]; then
  chmod 755 "${HOME}/Library/Fonts"
  rm "${HOME}/Library/Fonts/BlexMonoNerdFontMono-Regular.ttf"
  # The old font (now in home/.chezmoiremove).
  mkdir "${HOME}/Library/Fonts/OpenMono"
  touch "${HOME}/Library/Fonts/OpenMono/OpenMono-Regular.ttf"
fi
"${repo}/install.sh"
echo "::endgroup::"
same_snapshot after-second after-repair "the third run didn't repair the damaged setup (diff above)"
echo "ok: the third run repaired the damaged setup"

echo "::group::checks"
# Installing made no folder in HOME less private (a permission bit it didn't have before).
dir_modes >"${work}/modes-after"
opened="$(awk '
  function opened(b, a,   i, x, y, k) {
    b = sprintf("%04d", b); a = sprintf("%04d", a)
    for (i = 1; i <= 4; i++) {
      x = substr(b, i, 1) + 0; y = substr(a, i, 1) + 0
      for (k = 4; k >= 1; k /= 2) if (int(y / k) % 2 && !(int(x / k) % 2)) return 1
    }
    return 0
  }
  { m = $1; p = $0; sub(/^[^ ]+ /, "", p) }
  NR == FNR { before[p] = m; next }
  (p in before) && opened(before[p], m) { print before[p] " -> " m " " p }
' "${work}/modes-before" "${work}/modes-after")"
if [[ -n "${opened}" ]]; then
  echo "folders made less private (prefix them with private_ in home/):" >&2
  echo "${opened}" >&2
  exit 1
fi
echo "ok: no folder in HOME made less private"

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

  # BlexMono Nerd Font: all 48 fonts (three versions), no OpenMono; ~/Library and
  # ~/Library/Fonts stay private.
  test "$(find "${HOME}/Library/Fonts" -name 'BlexMonoNerdFont*.ttf' | wc -l | tr -d ' ')" = 48
  test ! -e "${HOME}/Library/Fonts/OpenMono"
  test "$(stat -f '%Lp' "${HOME}/Library")" = 700
  test "$(stat -f '%Lp' "${HOME}/Library/Fonts")" = 700
  # macOS only registers fonts in the real home, not a throwaway HOME, and does it in the
  # background: wait up to 60s (the repair run reinstalled them all seconds ago).
  if [[ "${HOME}" == "$(dscl . -read "/Users/$(id -un)" NFSHomeDirectory | sed 's/^NFSHomeDirectory: //')" ]]; then
    # --family: without it, Ghostty lists only monospaced fonts (not the Nerd Font and Propo
    # versions, whose icons or letters differ in width).
    for try in $(seq 30); do
      missing=""
      for family in "BlexMono Nerd Font" "BlexMono Nerd Font Mono" "BlexMono Nerd Font Propo"; do
        fonts="$(/Applications/Ghostty.app/Contents/MacOS/ghostty +list-fonts --family="${family}")"
        grep -qx "${family}" <<<"${fonts}" || missing="${missing} '${family}'"
      done
      if [[ -z "${missing}" ]]; then break; fi
      sleep 2
    done
    if [[ -n "${missing}" ]]; then echo "font families not found after 60s:${missing}" >&2; exit 1; fi
    echo "ok: BlexMono Nerd Font installed (48 fonts), Ghostty finds all three families (try ${try})"
  else
    echo "ok: BlexMono Nerd Font installed (48 fonts); font registration not checked (throwaway HOME)"
  fi
else
  if brew list --cask ghostty >/dev/null 2>&1; then echo "Ghostty installed on $(uname -s)" >&2; exit 1; fi
  test ! -e "${HOME}/.config/ghostty"
  test ! -e "${HOME}/Library"
  echo "ok: no Ghostty, Ghostty config or fonts (not macOS)"
fi

# A program installed just for the user (as pi is), in ~/.local/bin: zsh finds it by name.
mkdir -p "${HOME}/.local/bin"
printf '#!/bin/sh\necho ok\n' >"${HOME}/.local/bin/dotfiles-local-bin-check"
chmod 755 "${HOME}/.local/bin/dotfiles-local-bin-check"

# zsh, started with no Homebrew on PATH, finds it by itself, and an interactive zsh has
# ~/.local/bin's programs, emacs keys (even with a vi $EDITOR), the history search on Up,
# completion, the pure prompt and both plugins, with nothing printed to stderr (e.g.
# compinit's insecure directories).
zsh_bin="$(brew --prefix)/bin/zsh"
zsh_err="$(mktemp)"
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${HOME}" USER="${USER:-$(id -un)}" TERM=xterm PATH=/usr/bin:/bin EDITOR=vim \
  "${zsh_bin}" -i -c '
  [[ $(command -v brew) == $HOMEBREW_PREFIX/bin/brew ]] || { echo "no brew" >&2; exit 1; }
  [[ $(dotfiles-local-bin-check) == ok ]] || { echo "~/.local/bin not on PATH" >&2; exit 1; }
  [[ $(bindkey -lL main) == "bindkey -A emacs main" ]] || { echo "not emacs keys" >&2; exit 1; }
  [[ $(bindkey "^[[A") == *up-line-or-beginning-search ]] || { echo "Up not bound" >&2; exit 1; }
  (( $+functions[compdef] )) || { echo "no compinit" >&2; exit 1; }
  [[ $prompt_theme[1] == pure ]] || { echo "prompt is not pure" >&2; exit 1; }
  (( $+functions[_zsh_autosuggest_start] )) || { echo "no autosuggestions" >&2; exit 1; }
  (( $+functions[_zsh_highlight] )) || { echo "no syntax highlighting" >&2; exit 1; }
  echo "ok: interactive zsh has brew, ~/.local/bin, emacs keys, history search, completion, pure and both plugins"
' </dev/null 2>"${zsh_err}" || { cat "${zsh_err}" >&2; exit 1; }
if [[ -s "${zsh_err}" ]]; then echo "interactive zsh printed to stderr:" >&2; cat "${zsh_err}" >&2; exit 1; fi
rm -f "${zsh_err}"

# Homebrew's zsh is the login shell and listed in /etc/shells. A login zsh has ~/.local/bin,
# then Homebrew, first on PATH (after macOS's path_helper), and the language and time zone from ~/.zshenv (the
# system's /etc/zprofile, e.g. a devbox's, doesn't undo them).
login_shell="$(login_shell)"
test "${login_shell}" = "${zsh_bin}"
grep -qxF "${zsh_bin}" /etc/shells
# (grep without -q: with pipefail, grep stopping early would fail the pipeline.)
if locale -a 2>/dev/null | grep -iE '^en_GB\.utf-?8$' >/dev/null; then lang=en_GB.UTF-8; else lang=C.UTF-8; fi
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${HOME}" PATH=/usr/bin:/bin "${login_shell}" -l -c '
  [[ -o login ]] || exit 1
  [[ $path[1] == $HOME/.local/bin && $path[2] == $HOMEBREW_PREFIX/bin ]] || { echo "PATH is $PATH" >&2; exit 1; }
  [[ $LANG == '"${lang}"' && $TZ == UTC ]] || { echo "LANG is $LANG, TZ is $TZ" >&2; exit 1; }
'
echo "ok: login shell is ${login_shell}, with ~/.local/bin then Homebrew first on PATH"

# A login zsh gets the same idle timeout (TMOUT) as a login bash: set on a devbox by the CIS
# hardening in /etc/profile.d, empty elsewhere.
# shellcheck disable=SC2016 # expanded by the login shells
bash_tmout="$(env -i HOME="${HOME}" PATH=/usr/bin:/bin bash -l -c 'echo "${TMOUT:-}"')"
# shellcheck disable=SC2016 # expanded by the login shells
zsh_tmout="$(env -i HOME="${HOME}" PATH=/usr/bin:/bin "${login_shell}" -l -c 'echo "${TMOUT:-}"')"
test "${zsh_tmout}" = "${bash_tmout}" || { echo "TMOUT: zsh '${zsh_tmout}', bash '${bash_tmout}'" >&2; exit 1; }
echo "ok: login zsh has TMOUT='${zsh_tmout}', as login bash"

# Non-interactive zsh gets ~/.local/bin first, and Homebrew, but no prompt or plugins.
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${HOME}" PATH=/usr/bin:/bin "${zsh_bin}" -c '
  [[ $path[1] == $HOME/.local/bin ]] || { echo "PATH is $PATH" >&2; exit 1; }
  command -v brew >/dev/null || exit 1
  (( ! $+prompt_theme && ! $+functions[_zsh_autosuggest_start] )) || exit 1
  echo "ok: non-interactive zsh has ~/.local/bin first and brew, no prompt or plugins"
'

# With no ~/.local/bin, a login zsh doesn't put it on PATH.
no_local_bin="$(mktemp -d)"
cp "${HOME}/.zshenv" "${HOME}/.zprofile" "${no_local_bin}/"
# shellcheck disable=SC2016 # zsh code, expanded by zsh
env -i HOME="${no_local_bin}" PATH=/usr/bin:/bin "${zsh_bin}" -l -c '
  (( ! ${path[(Ie)$HOME/.local/bin]} )) || { echo "PATH is $PATH" >&2; exit 1; }
'
rm -rf "${no_local_bin}"
echo "ok: with no ~/.local/bin, zsh leaves it off PATH"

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
# CI only, so local runs don't leave a test package behind.
if [[ -n "${CI:-}" ]]; then
  brew install --quiet hello
  hello
fi
brew config
brew doctor || echo "warning: brew doctor reported issues (see above)"
echo "::endgroup::"
echo "all checks passed"
