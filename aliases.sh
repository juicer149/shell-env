# aliases.sh
# -------------------------------------------------
# Shell ergonomics and command aliases
# -------------------------------------------------

# Safer / nicer defaults
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# bat (no pager by default)
if command -v batcat >/dev/null 2>&1; then
  alias bat='batcat --paging=never'
elif command -v bat >/dev/null 2>&1; then
  alias bat='bat --paging=never'
fi

# Colored grep (safe defaults)
if command -v grep >/dev/null 2>&1; then
  alias grep='grep --color=auto'
  alias fgrep='fgrep --color=auto'
  alias egrep='egrep --color=auto'
fi
