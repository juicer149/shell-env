# aliases.sh
# -------------------------------------------------
# Shell ergonomics and command aliases
#
# Philosophy:
# - Minimal overrides
# - Terminal defines colors (not tools)
# - Explicit behavior
# -------------------------------------------------

# -------------------------------------------------
# ls (respect terminal colors)
# -------------------------------------------------

alias ls='ls --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# -------------------------------------------------
# bat (no pager, use terminal color space)
# -------------------------------------------------

if command -v batcat >/dev/null 2>&1; then
  alias bat='batcat --paging=never --theme=ansi'
elif command -v bat >/dev/null 2>&1; then
  alias bat='bat --paging=never --theme=ansi'
fi

# -------------------------------------------------
# fd (Debian/Ubuntu package name: fdfind)
# -------------------------------------------------

if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
  alias fd='fdfind'
fi

# -------------------------------------------------
# grep (safe defaults)
# -------------------------------------------------

if command -v grep >/dev/null 2>&1; then
  alias grep='grep --color=auto'
  alias fgrep='fgrep --color=auto'
  alias egrep='egrep --color=auto'
fi

# -------------------------------------------------
# Style Scout CSS
# -------------------------------------------------

alias ssc="style-scout-css"
alias ssca="style-scout-css --all -l 20"
alias sscsp="style-scout-css --similarity -p -t 0.65 -s 7 -l 30 -d"
alias sscsd="style-scout-css --similarity -m declarations -t 0.55 -s 4 -l 30 -d"
