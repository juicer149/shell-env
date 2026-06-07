# ------------------------------------------------------------
# Fuzzy navigation
# ------------------------------------------------------------
# ff  = fd/fdfind + fzf + editor: choose file by path/name
# frg = rg        + fzf + editor: choose content match and jump to line

export EDITOR="${EDITOR:-nvim}"

_fd() {
    if command -v fd >/dev/null 2>&1; then
        fd "$@"
    elif command -v fdfind >/dev/null 2>&1; then
        fdfind "$@"
    else
        printf 'ff: missing fd/fdfind\n' >&2
        return 127
    fi
}

ff() {
    local file

    file="$(_fd -t f "$@" | fzf)" || return
    "$EDITOR" "$file"
}

frg() {
    local selected file line

    selected="$(rg --line-number --column "$@" | fzf)" || return
    file="$(cut -d: -f1 <<< "$selected")"
    line="$(cut -d: -f2 <<< "$selected")"

    "$EDITOR" +"$line" "$file"
}

_bat() {
    if command -v bat >/dev/null 2>&1; then
        bat "$@"
    elif command -v batcat >/dev/null 2>&1; then
        batcat --paging=never --theme=ansi "$@"
    elif command -v cat >/dev/null 2>&1; then
        cat "$@"
    else
        printf 'fb: missing bat/batcat/cat\n' >&2
        return 127
    fi
}

fb() {
    local files

    files="$(_fd -t f -p "$@" | fzf --multi)" || return
    [ -n "$files" ] || return

    while IFS= read -r file; do
        _bat "$file"
    done <<< "$files"
}
