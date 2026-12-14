#!/bin/bash
# Install the latest bash from Homebrew and make it the login shell, on macOS and Linux.
# chezmoi runs this again only when this file changes; every step is safe to repeat.
# Must stay compatible with macOS's /bin/bash 3.2.
set -euo pipefail

case "$(uname -s)" in
Darwin)
	brew_prefix=/opt/homebrew
	sudo -v # cache sudo credentials for the unattended Homebrew install
	;;
Linux)
	brew_prefix=/home/linuxbrew/.linuxbrew
	# https://docs.brew.sh/Homebrew-on-Linux#requirements
	sudo apt-get update
	sudo DEBIAN_FRONTEND=noninteractive apt-get install -y build-essential procps curl file git
	;;
*)
	echo "Unsupported OS: $(uname -s)" >&2
	exit 1
	;;
esac

# https://docs.brew.sh/Installation#unattended-installation
if [ ! -x "$brew_prefix/bin/brew" ]; then
	NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

"$brew_prefix/bin/brew" install bash

bash_path="$brew_prefix/bin/bash"
grep -qxF "$bash_path" /etc/shells || echo "$bash_path" | sudo tee -a /etc/shells >/dev/null
sudo chsh -s "$bash_path" "$(id -un)"
