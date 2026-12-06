#!/usr/bin/env bash
# Fast checks that need no install: run before every commit (CI runs it too). Each failure
# says what's wrong and how to fix it. Needs shellcheck and gitleaks (brew install ...).
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repo}"

failures=0
fail() {
  printf '\033[1;31mfail:\033[0m %s\n' "$*" >&2
  failures=$((failures + 1))
}

# Files in the repo (tracked, or new and not ignored).
files() { git ls-files --cached --others --exclude-standard | while IFS= read -r f; do [[ -f "${f}" ]] && echo "${f}"; done; }
scripts() { files | grep -E '\.sh$'; }

# The comment lines right above line $2 of file $1 (the block chezmoi/TOML/shell readers see
# as belonging to it).
comments_above() {
  awk -v n="$2" 'NR < n { if ($0 ~ /^[[:space:]]*#/) block = block $0 "\n"; else block = "" }
    NR == n { printf "%s", block; exit }' "$1"
}

for tool in shellcheck gitleaks; do
  command -v "${tool}" >/dev/null || { echo "missing: ${tool} (brew install ${tool})" >&2; exit 1; }
done

# --- shellcheck
# shellcheck disable=SC2046 # one word per file name (no spaces in this repo)
shellcheck $(scripts) || fail "shellcheck (see above)"

# --- Downloads outside Homebrew are pinned and verified.
# Externals (home/.chezmoiexternal.toml): a pinned URL and a SHA-256, and a
# `# not-homebrew: <reason>` tag above each entry.
ext=home/.chezmoiexternal.toml
if [[ -f "${ext}" ]]; then
  while IFS=: read -r line entry; do
    body="$(awk -v n="${line}" 'NR > n && /^\[/ { exit } NR > n' "${ext}")"
    grep -qE '^checksum\.sha256 *= *"[0-9a-f]{64}"' <<<"${body}" ||
      fail "${ext}:${line}: ${entry} has no checksum.sha256 (add the download's SHA-256)"
    if grep -qiE '^url *=.*/(latest|HEAD|main|master)(/|"|$)' <<<"${body}"; then
      fail "${ext}:${line}: ${entry} URL isn't pinned (use a release version, not latest/HEAD/main)"
    fi
    grep -qE '^# not-homebrew: *[^ ]' <<<"$(comments_above "${ext}" "${line}")" ||
      fail "${ext}:${line}: ${entry} needs a '# not-homebrew: <reason>' comment above it (or use the Brewfile)"
  done < <(grep -nE '^\[' "${ext}")
fi

# curl/wget in scripts and workflows: verified with a SHA-256 on the next lines, or tagged
# `# unpinned: <reason>` above.
while IFS= read -r f; do
  while IFS=: read -r line _; do
    if grep -qE '^[[:space:]]*# unpinned: *[^ ]' <<<"$(comments_above "${f}" "${line}")"; then continue; fi
    if grep -qE 'sha256|shasum' <<<"$(sed -n "${line},$((line + 2))p" "${f}")"; then continue; fi
    fail "${f}:${line}: download isn't verified (check its SHA-256, or add '# unpinned: <reason>' above)"
  done < <(grep -nE '(^|[^[:alnum:]_-])(curl|wget)[[:space:]]+(-|"?https?:|"?\$)' "${f}" | grep -vE '^[0-9]+:[[:space:]]*#')
done < <(files | grep -E '\.sh$|^\.github/workflows/|^home/')

# GitHub Actions pinned to a full commit SHA.
while IFS= read -r hit; do
  fail "${hit}: pin the action to a full commit SHA (uses: owner/repo@<40 hex> # vX.Y.Z)"
done < <(grep -nHE '^[[:space:]-]*uses:' .github/workflows/*.yml | grep -vE 'uses: *[^@ ]+@[0-9a-f]{40}([[:space:]]|$)' || true)

# --- Packages come from Homebrew. On Linux, apt installs only Homebrew's requirements
# (LINUX_PACKAGES in install.sh). tests/ubuntu-container.sh sets up test machines: exempt.
apt_lines="$(grep -cE 'apt-get install|apt install' install.sh || true)"
# shellcheck disable=SC2016 # the literal text "${missing[@]}"
if [[ "${apt_lines}" != 1 ]] || ! grep -qF '"${missing[@]}"' <<<"$(grep -E 'apt-get install' install.sh)"; then
  fail "install.sh: apt may only install LINUX_PACKAGES (one 'apt-get install ... \"\${missing[@]}\"'); add other tools to the Brewfile"
fi
while IFS= read -r hit; do
  fail "${hit}: install it with Homebrew (Brewfile), not another package manager"
done < <(files | grep -vE '^tests/ubuntu-container\.sh$|^tests/lint\.sh$' | grep -E '\.sh$|^home/' |
  xargs grep -nHE '(^|[^[:alnum:]_-])(snap install|pipx? install|pip3 install|npm (install|i) (-g|--global)|cargo install|go install|gem install|apt(-get)? install)' 2>/dev/null |
  grep -v '^install\.sh:' || true)

# --- One setup for both OSes: no templates (except chezmoi's config and .chezmoiignore,
# always a template) and no per-OS files or folders in home/.
while IFS= read -r f; do
  [[ "${f}" == home/.chezmoi.toml.tmpl ]] && continue
  fail "${f}: no templates; check the OS at run time in the shared file (e.g. OS.mac? in the Brewfile, uname in shell)"
done < <(files | grep -E '^home/.*\.tmpl$')
while IFS= read -r f; do
  fail "${f}: no per-OS files; check the OS at run time in the shared file (e.g. OS.mac? in the Brewfile, uname in shell)"
done < <(files | grep -E '^home/' | grep -iE '(^|[/._-])(darwin|linux|macos|mac|osx|ubuntu)([/._-]|$)' || true)

# --- Private folders stay private: chezmoi sets the mode of every folder in home/.
while IFS= read -r d; do
  fail "home/${d}: this folder is private on a fresh machine; rename it home/private_${d}"
done < <(find home -mindepth 1 -maxdepth 1 -type d -exec basename {} \; |
  grep -xE '(exact_)?(Library|dot_config|dot_local|dot_ssh|dot_gnupg)' || true)

# --- Files chezmoi installs say where to edit them (install.sh --force overwrites edits).
while IFS= read -r f; do
  case "$(basename "${f}")" in .chezmoi* | .keep) continue ;; esac
  grep -qF 'Managed by chezmoi from github.com/liljamesjohn/dotfiles' "${f}" ||
    fail "${f}: add the line '# Managed by chezmoi from github.com/liljamesjohn/dotfiles; edit it there.'"
done < <(files | grep -E '^home/')

# --- Public repo: no secrets or email addresses.
while IFS= read -r hit; do
  fail "${hit}: looks like an email address (public repo: no personal data)"
done < <(files | xargs grep -nHoE '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}' 2>/dev/null || true)
gitleaks git --no-banner --log-level warn . || fail "gitleaks: secret in the git history (see above)"
while IFS= read -r f; do
  gitleaks dir --no-banner --log-level warn "${f}" || fail "gitleaks: secret in ${f} (see above)"
done < <(files)

if [[ "${failures}" -gt 0 ]]; then
  echo "${failures} check(s) failed" >&2
  exit 1
fi
echo "lint: all checks passed"
