#!/usr/bin/env bash
# Set up this machine from github.com/liljamesjohn/dotfiles (macOS or Ubuntu).
#
#   1. Homebrew   (official installer; skipped when already installed)
#   2. chezmoi    (from Homebrew)
#   3. dotfiles   (chezmoi init/update + apply)
#   4. Brewfile   (brew bundle: installs and upgrades the packages in the repo's Brewfile)
#   5. fish       (login shell; sudo only when /etc/shells or the login shell must change)
#
# Safe to re-run: every step converges, so any machine ends in the same state.
#
# Usage:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/liljamesjohn/dotfiles/main/install.sh)"
#   ./install.sh                 # from a clone: the clone becomes chezmoi's source
set -euo pipefail

DOTFILES_REPO="${DOTFILES_REPO:-liljamesjohn/dotfiles}"
HOMEBREW_INSTALL_URL="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"
# Homebrew's Linux requirements (https://docs.brew.sh/Homebrew-on-Linux#requirements).
LINUX_PACKAGES=(build-essential procps curl file git)
# No Homebrew analytics for the brew commands below (fish sets it too: conf.d/homebrew.fish).
export HOMEBREW_NO_ANALYTICS=1

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

as_root() {
  if [[ "${EUID}" -eq 0 ]]; then "$@"; else sudo "$@"; fi
}

# Homebrew's default prefix on this platform (the only one with bottles for everything).
brew_prefix() {
  case "$(uname -s)" in
    Darwin) echo /opt/homebrew ;;
    Linux) echo /home/linuxbrew/.linuxbrew ;;
    *) die "unsupported OS: $(uname -s)" ;;
  esac
}

install_linux_packages() {
  [[ "$(uname -s)" == Linux ]] || return 0
  command -v dpkg-query >/dev/null || die "Linux support is Ubuntu only (no dpkg-query)"
  local missing=() pkg
  for pkg in "${LINUX_PACKAGES[@]}"; do
    if ! dpkg-query -W -f='${Status}' "${pkg}" 2>/dev/null | grep -q 'install ok installed'; then
      missing+=("${pkg}")
    fi
  done
  if [[ ${#missing[@]} -eq 0 ]]; then
    return 0
  fi
  log "Installing Homebrew's requirements: ${missing[*]}"
  as_root apt-get update -qq
  as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${missing[@]}"
}

install_homebrew() {
  local prefix
  prefix="$(brew_prefix)"
  if [[ -x "${prefix}/bin/brew" ]]; then
    log "Homebrew already installed at ${prefix}"
  else
    [[ "${EUID}" -ne 0 ]] || die "run as your user, not root (Homebrew refuses to install as root)"
    log "Installing Homebrew to ${prefix}"
    # The installer asks for confirmation and sudo when it has a terminal; without one
    # it runs non-interactively and needs a writable prefix or passwordless sudo.
    /bin/bash -c "$(curl -fsSL "${HOMEBREW_INSTALL_URL}")"
  fi
  eval "$("${prefix}/bin/brew" shellenv)"
}

install_chezmoi() {
  if brew list --formula chezmoi >/dev/null 2>&1; then
    log "chezmoi already installed"
  else
    log "Installing chezmoi"
    brew install chezmoi
  fi
}

# Run from a clone (./install.sh) → use the clone as the source; otherwise clone/update
# the repo in chezmoi's default source directory.
local_source() {
  local script="${BASH_SOURCE[0]:-}"
  [[ -n "${script}" && -f "${script}" ]] || return 1
  local dir
  dir="$(cd "$(dirname "${script}")" && pwd)"
  [[ -f "${dir}/.chezmoiroot" ]] || return 1
  echo "${dir}"
}

apply_dotfiles() {
  local source
  # --force: overwrite local changes to managed files, so every run converges.
  if source="$(local_source)"; then
    log "Applying dotfiles from ${source}"
    chezmoi init --apply --force --source "${source}"
  elif chezmoi git -- rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    log "Updating dotfiles in $(chezmoi git -- rev-parse --show-toplevel)"
    chezmoi update --init --apply --force
  else
    log "Cloning and applying ${DOTFILES_REPO}"
    chezmoi init --apply --force "${DOTFILES_REPO}"
  fi
}

# The Brewfile sits at the root of the repo chezmoi now uses (one level above
# .chezmoiroot's home/), whichever way the repo got here.
install_brewfile() {
  local brewfile
  brewfile="$(dirname "$(chezmoi source-path)")/Brewfile"
  [[ -f "${brewfile}" ]] || die "Brewfile not found: ${brewfile}"
  log "Installing packages from ${brewfile}"
  brew bundle install --file="${brewfile}"
}

current_login_shell() {
  local user
  user="$(id -un)"
  case "$(uname -s)" in
    Darwin) dscl . -read "/Users/${user}" UserShell | sed 's/^UserShell: //' ;;
    *) getent passwd "${user}" | cut -d: -f7 ;;
  esac
}

set_login_shell() {
  local fish
  fish="$(brew --prefix)/bin/fish"
  # Never make a shell that doesn't start the login shell.
  "${fish}" --no-config -c true || die "${fish} doesn't run; login shell left unchanged"

  if ! grep -qxF "${fish}" /etc/shells; then
    log "Adding ${fish} to /etc/shells"
    # Start on a new line if the file doesn't end with one.
    if [[ -n "$(tail -c 1 /etc/shells)" ]]; then echo | as_root tee -a /etc/shells >/dev/null; fi
    echo "${fish}" | as_root tee -a /etc/shells >/dev/null
  fi

  if [[ "$(current_login_shell)" == "${fish}" ]]; then
    log "Login shell is already fish"
  else
    log "Setting login shell to ${fish}"
    as_root chsh -s "${fish}" "$(id -un)"
    [[ "$(current_login_shell)" == "${fish}" ]] || die "login shell is still $(current_login_shell)"
    log "New terminals and logins now start fish"
  fi
}

main() {
  install_linux_packages
  install_homebrew
  install_chezmoi
  apply_dotfiles
  install_brewfile
  set_login_shell
  log "Done."
}

main "$@"
