#!/usr/bin/env bash
# Prepare a fresh ubuntu container as root, then run tests/check.sh as an ordinary user.
#
#   server  a plain Ubuntu server: the user has sudo (passwordless here, as CI has no
#           terminal for a password prompt); install.sh installs the requirements and
#           the Homebrew installer creates its prefix.
#   devbox  like ~/workspace/devbox: sudo needs a password the test never gives, umask
#           027, /tmp noexec (from the container options). Provisioning (as root) creates
#           the Homebrew prefix for the user and installs the requirements, so install.sh
#           must never need sudo. It also makes zsh the login shell (Homebrew's zsh,
#           installed later by install.sh), so install.sh finds nothing to change, and
#           has the CIS idle timeout (TMOUT, read-only) in /etc/profile.d, which login zsh
#           reads through /etc/zprofile.
set -euo pipefail

mode="${1:?usage: $0 server|devbox}"
user=dev
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq sudo curl ca-certificates git >/dev/null
useradd --create-home --shell /bin/bash "${user}"

case "${mode}" in
  server)
    echo "${user} ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/90-${user}
    ;;
  devbox)
    # What a devbox `dotfiles` role does as root before running install.sh as the user.
    echo "${user}:$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')" | chpasswd
    echo "${user} ALL=(ALL:ALL) ALL" >/etc/sudoers.d/90-${user}
    apt-get install -y -qq build-essential procps file >/dev/null
    install -d -o "${user}" -g "${user}" -m 0755 /home/linuxbrew /home/linuxbrew/.linuxbrew
    echo /home/linuxbrew/.linuxbrew/bin/zsh >>/etc/shells
    usermod --shell /home/linuxbrew/.linuxbrew/bin/zsh "${user}"
    # CIS 5.4.3.2 as the devbox sets it, and /etc/profile for login zsh (Homebrew's zsh
    # reads /etc/zprofile, not Ubuntu's /etc/zsh/zprofile).
    printf 'typeset -xr TMOUT=900\n' >/etc/profile.d/tmout.sh
    printf "emulate sh -c '. /etc/profile'\n" >/etc/zprofile
    if grep -qw noexec <<<"$(findmnt -no OPTIONS /tmp)"; then echo "/tmp is noexec"; else
      echo "expected /tmp to be mounted noexec" >&2; exit 1; fi
    ;;
  *) echo "unknown mode: ${mode}" >&2; exit 2 ;;
esac
chmod 0440 /etc/sudoers.d/90-${user}

# The user needs its own copy of the repo (it becomes chezmoi's source).
cp -R "${repo}" "/home/${user}/dotfiles"
chown -R "${user}:${user}" "/home/${user}/dotfiles"

umask_cmd=""
[[ "${mode}" == devbox ]] && umask_cmd="umask 027;"
runuser -u "${user}" -- env -i HOME="/home/${user}" USER="${user}" PATH=/usr/bin:/bin CI=1 \
  bash -c "${umask_cmd} cd ~ && ~/dotfiles/tests/check.sh"
