# Homebrew on PATH for fish: /opt/homebrew on macOS, /home/linuxbrew/.linuxbrew on Linux.
# Managed by chezmoi from github.com/liljamesjohn/dotfiles; edit it there.

# No Homebrew analytics (install.sh sets it too, for its own brew commands).
set -gx HOMEBREW_NO_ANALYTICS 1

for brew_prefix in /opt/homebrew /home/linuxbrew/.linuxbrew
    if test -x $brew_prefix/bin/brew
        $brew_prefix/bin/brew shellenv fish | source
        break
    end
end
set --erase brew_prefix
