#!/usr/bin/env bash
# Run install.sh twice as the current user and check the result: the second run must
# converge to the same state, and a fresh login shell must have a working Homebrew.
# Used by CI on fresh machines; safe to run locally (it really installs).
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "::group::install.sh (first run)"
"${repo}/install.sh"
echo "::endgroup::"

echo "::group::install.sh (second run)"
"${repo}/install.sh"
echo "::endgroup::"

echo "::group::checks"
# This process started without Homebrew on PATH: load it the way login shells do.
set +u
# shellcheck source=/dev/null
. "${HOME}/.profile"
set -u
command -v brew chezmoi

# Every managed file matches the source; nothing left to apply.
chezmoi verify
test -z "$(chezmoi diff)"
test "$(chezmoi source-path)" = "${repo}/home"

# A fresh login shell finds Homebrew without any help from this process.
for shell in bash sh zsh; do
  command -v "${shell}" >/dev/null || continue
  # shellcheck disable=SC2016 # expanded by the login shell
  env -i HOME="${HOME}" USER="${USER:-$(id -un)}" PATH=/usr/bin:/bin "${shell}" -l -c \
    'set -e; brew --version; test "$(command -v brew)" = "$HOMEBREW_PREFIX/bin/brew"'
  echo "ok: ${shell} login shell has brew"
done

# Homebrew actually works: install and run a bottle.
env -i HOME="${HOME}" USER="${USER:-$(id -un)}" PATH=/usr/bin:/bin bash -l -c \
  'set -e; brew install --quiet hello; hello; brew config'
brew doctor || echo "warning: brew doctor reported issues (see above)"
echo "::endgroup::"
echo "all checks passed"
