# Language and time zone for fish and everything it starts.
# Managed by chezmoi from github.com/liljamesjohn/dotfiles; edit it there.

# British English, UTF-8. Where en_GB.UTF-8 isn't installed (e.g. minimal Ubuntu servers),
# C.UTF-8 instead (every system has it), so programs don't warn about a missing locale.
# macOS always has it (checked without running a program); Linux lists it in `locale -a`.
if test -d /usr/share/locale/en_GB.UTF-8
    or locale -a 2>/dev/null | string match -qir '^en_GB\.utf-?8$'
    set -gx LANG en_GB.UTF-8
else
    set -gx LANG C.UTF-8
end

# Times shown in UTC on every machine (the system clock and its time zone are unchanged).
set -gx TZ UTC
