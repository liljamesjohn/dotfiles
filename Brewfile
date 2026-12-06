# Packages installed on every machine by install.sh (`brew bundle`).

# zsh, the login shell (install.sh sets it), configured by ~/.zshenv, ~/.zprofile and ~/.zshrc.
brew "zsh"
brew "zsh-autosuggestions"     # grey suggestions from history
brew "zsh-syntax-highlighting" # command-line colouring
brew "zsh-completions"         # extra completions
brew "pure"                    # the prompt, default look (needs zsh-async, installed with it)

# macOS only: the terminal app (servers are reached over SSH from it).
cask "ghostty" if OS.mac?
