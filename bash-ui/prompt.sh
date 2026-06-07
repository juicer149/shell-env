#!/usr/bin/env bash
# ------------------------------------------------------------
# Prompt: context (identity + path) + state (action)
# ------------------------------------------------------------

# Reset (idempotent)
unset PS1 PS0
trap - DEBUG

# ------------------------------------------------------------
# Config
# ------------------------------------------------------------

MIN_COLS=10
LEVEL_WIDTH=10

# ------------------------------------------------------------
# Style
# ------------------------------------------------------------

CLR_GRAY="\[\033[90m\]"
CLR_YELLOW="\[\033[33m\]"
CLR_BOLD="\[\033[1m\]"
CLR_ITALIC="\[\033[3m\]"
CLR_RESET="\[\033[0m\]"

# ------------------------------------------------------------
# Internal state
# ------------------------------------------------------------

__PROMPT_LAST_PWD="${__PROMPT_LAST_PWD-}"
__PROMPT_LAST_PANE="${__PROMPT_LAST_PANE-}"
__PROMPT_FORCE_CONTEXT="${__PROMPT_FORCE_CONTEXT-1}"

# ------------------------------------------------------------
# Signals
# ------------------------------------------------------------

trap '__PROMPT_FORCE_CONTEXT=1' SIGWINCH

trap '__prompt_on_debug' DEBUG
__prompt_on_debug() {
  case "$BASH_COMMAND" in
    clear|clear\ *) __PROMPT_FORCE_CONTEXT=1 ;;
  esac
}

# ------------------------------------------------------------
# Helpers
# ------------------------------------------------------------

_user_short() {
  printf "%s" "$USER" | cut -c1
}

render_identity() {
  local cols="$1"
  if (( cols / LEVEL_WIDTH <= 1 )); then
    printf "%s@\\h" "$(_user_short)"
  else
    printf "%s" "\\u@\\h"
  fi
}

render_path_smart() {
  local max_cols="$1"
  local effective_cols=$(( max_cols - 4 ))

  local segments=()

  if [[ "$PWD" == "$HOME"* ]]; then
    segments=( "~" )
    local rel="${PWD#$HOME}"
    rel="${rel#/}"
    IFS='/' read -ra parts <<< "$rel"
    segments+=( "${parts[@]}" )
  else
    IFS='/' read -ra segments <<< "$PWD"
    segments[0]="/"
  fi

  local result="" sep=""

  for (( i=${#segments[@]}-1; i>=0; i-- )); do
    local part="${segments[i]}"
    local candidate

    if [[ "$part" == "~" && -z "$result" ]]; then
      candidate="~"
    else
      candidate="${part}${sep}${result}"
    fi

    (( ${#candidate} > effective_cols )) && break

    result="$candidate"
    sep="/"
  done

  local last="${result##*/}"
  local rest="${result%/*}"

  if [[ "$rest" != "$result" ]]; then
    printf "%s/%s%s%s" "$rest" "$CLR_BOLD" "$last" "$CLR_RESET"
  else
    printf "%s%s%s" "$CLR_BOLD" "$result" "$CLR_RESET"
  fi
}

# ------------------------------------------------------------
# State → symbols
# ------------------------------------------------------------

render_action() {
  local state=""

  [[ -n "$VIRTUAL_ENV" ]] && state+="+"

  printf "%s" "${state:+$state }\\$"
}

# ------------------------------------------------------------
# Render
# ------------------------------------------------------------

_render_prompt() {
  local cols="${COLUMNS:-0}"

  # tmux pane change
  if [[ -n "$TMUX_PANE" && "$TMUX_PANE" != "$__PROMPT_LAST_PANE" ]]; then
    __PROMPT_FORCE_CONTEXT=1
    __PROMPT_LAST_PANE="$TMUX_PANE"
  fi

  # minimal mode
  if (( cols < MIN_COLS )); then
    PS1="${CLR_YELLOW}\\$ ${CLR_RESET}"
    __PROMPT_LAST_PWD="$PWD"
    __PROMPT_FORCE_CONTEXT=0
    return
  fi

  local out=""

  # context (only when needed)
  if [[ "$PWD" != "$__PROMPT_LAST_PWD" || "$__PROMPT_FORCE_CONTEXT" -eq 1 ]]; then
    out+="${CLR_GRAY}${CLR_ITALIC}$(render_identity "$cols")${CLR_RESET}"$'\n'
    out+="${CLR_GRAY}$(render_path_smart "$cols")${CLR_RESET}"$'\n'
  fi

  # action
  out+="${CLR_YELLOW}$(render_action) ${CLR_RESET}"

  PS1="$out"

  __PROMPT_LAST_PWD="$PWD"
  __PROMPT_FORCE_CONTEXT=0
}

PROMPT_COMMAND="_render_prompt; true"

# Ctrl-L → semantic clear
bind '"\C-l":"clear\n"'
