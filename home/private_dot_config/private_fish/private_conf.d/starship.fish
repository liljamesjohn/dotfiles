# Starship prompt, default look (no starship.toml). Runs after homebrew.fish (conf.d
# files load in name order), so starship is on PATH.
# Managed by chezmoi from github.com/liljamesjohn/dotfiles; edit it there.
if status is-interactive
    starship init fish | source
end
