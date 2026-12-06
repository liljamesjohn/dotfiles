#!/usr/bin/env bash
# Set up this machine from github.com/liljamesjohn/dotfiles (macOS or Ubuntu):
# Homebrew, the dotfiles (chezmoi), the Brewfile, and Homebrew's zsh as the login shell.
# Safe to re-run. Asks for sudo only to install apt packages or change the login shell.
#
# Usage:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/liljamesjohn/dotfiles/main/install.sh)"
#   ./install.sh                 # from a clone: the clone becomes chezmoi's source
set -euo pipefail

DOTFILES_REPO="${DOTFILES_REPO:-liljamesjohn/dotfiles}"
HOMEBREW_INSTALL_URL="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"
# Homebrew's Linux requirements (https://docs.brew.sh/Homebrew-on-Linux#requirements).
LINUX_PACKAGES=(build-essential procps curl file git)
# No Homebrew analytics for the brew commands below (zsh sets it too: ~/.zshenv).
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
    if ! grep -q 'install ok installed' <<<"$(dpkg-query -W -f='${Status}' "${pkg}" 2>/dev/null || true)"; then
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
    # unpinned: Homebrew's official installer, always the latest (the weekly CI run catches changes).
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
brewfile_path() {
  local brewfile
  brewfile="$(dirname "$(chezmoi source-path)")/Brewfile"
  [[ -f "${brewfile}" ]] || die "Brewfile not found: ${brewfile}"
  echo "${brewfile}"
}

install_brewfile() {
  local brewfile
  brewfile="$(brewfile_path)"
  log "Installing packages from ${brewfile}"
  brew bundle install --file="${brewfile}"
}

# Homebrew puts a font cask's fonts in the ~/Library/Fonts of the HOME that installed it,
# but counts the cask as installed for every HOME, so brew bundle won't put back deleted
# fonts (or install them for another HOME). Reinstall Brewfile font casks with fonts missing.
reinstall_missing_fonts() {
  [[ "$(uname -s)" == Darwin ]] || return 0
  local casks cask fonts font missing
  casks="$(sed -n 's/^cask "\(font-[^"]*\)".*/\1/p' "$(brewfile_path)")"
  # fd 3: brew mustn't read the list from stdin.
  while IFS= read -r cask <&3; do
    [[ -n "${cask}" ]] || continue
    fonts="$(brew info --cask --json=v2 "${cask}" | grep -o 'Library/Fonts/[^"]*')" ||
      die "${cask}: Homebrew lists no fonts for it"
    missing=0
    while IFS= read -r font; do
      [[ -f "${HOME}/${font}" ]] || missing=$((missing + 1))
    done <<<"${fonts}"
    if [[ ${missing} -eq 0 ]]; then
      log "${cask} fonts already in ~/Library/Fonts"
    else
      log "Reinstalling ${cask}: ${missing} fonts missing from ~/Library/Fonts"
      brew reinstall --cask "${cask}"
    fi
  done 3<<<"${casks}"
}

# zsh's compinit refuses folders others can write to ("insecure directories"), and the
# Homebrew installer makes some of them group-writable (macOS). As Homebrew's docs say:
# ask compaudit, using ~/.zshrc's completion folders, and remove group/world write access
# from only what it lists. The user owns the prefix, so this needs no sudo.
fix_zsh_completion_dirs() {
  local prefix insecure dir
  prefix="$(brew --prefix)"
  # shellcheck disable=SC2016 # zsh code, expanded by zsh
  insecure="$("${prefix}/bin/zsh" -f -c '
    fpath=($1/share/zsh-completions $1/share/zsh/site-functions $fpath)
    autoload -Uz compaudit && compaudit' zsh "${prefix}" 2>/dev/null || true)"
  if [[ -z "${insecure}" ]]; then
    log "zsh completion folders already safe"
    return 0
  fi
  while IFS= read -r dir; do
    [[ -e "${dir}" ]] || continue
    log "Removing group/world write access from ${dir} (zsh compinit)"
    chmod go-w "${dir}"
  done <<<"${insecure}"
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
  local zsh
  zsh="$(brew --prefix)/bin/zsh"
  # Never make a shell that doesn't start the login shell.
  "${zsh}" -f -c true || die "${zsh} doesn't run; login shell left unchanged"

  if ! grep -qxF "${zsh}" /etc/shells; then
    log "Adding ${zsh} to /etc/shells"
    # Start on a new line if the file doesn't end with one.
    if [[ -n "$(tail -c 1 /etc/shells)" ]]; then echo | as_root tee -a /etc/shells >/dev/null; fi
    echo "${zsh}" | as_root tee -a /etc/shells >/dev/null
  fi

  if [[ "$(current_login_shell)" == "${zsh}" ]]; then
    log "Login shell is already Homebrew's zsh"
  else
    log "Setting login shell to ${zsh}"
    as_root chsh -s "${zsh}" "$(id -un)"
    [[ "$(current_login_shell)" == "${zsh}" ]] || die "login shell is still $(current_login_shell)"
    log "New terminals and logins now start zsh"
  fi
}

main() {
  install_linux_packages
  install_homebrew
  install_chezmoi
  apply_dotfiles
  install_brewfile
  reinstall_missing_fonts
  fix_zsh_completion_dirs
  set_login_shell
  log "Done."
}

main "$@"
