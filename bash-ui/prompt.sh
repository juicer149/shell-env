#!/usr/bin/env bash
# =========================================================
# Sticky-context, event-driven Bash prompt
#
# FINAL PRACTICAL VERSION
# -----------------------
# This is a small reactive TUI system for Bash.
#
# Context (identity + path) is shown ONLY when it matters:
#   - directory changes
#   - terminal resize (SIGWINCH)
#   - new tmux pane
#   - visual reset (clear / Ctrl-L)
#
# Otherwise, only the action anchor "$" is shown.
#
# In this version, `clear` IS intentionally wrapped,
# because in daily terminal use it is a semantic "reset"
# event, not just a command.
#
# =========================================================

unset PS1

# ---------------------------------------------------------
# Configuration
# ---------------------------------------------------------

MIN_COLS=10        # Below this width: never show context
LEVEL_WIDTH=10    # Identity verbosity step (per 10 columns)

# ---------------------------------------------------------
# Styles (all non-printing wrapped)
# ---------------------------------------------------------

CLR_DIM="\[\033[2m\]"
CLR_BOLD="\[\033[1m\]"
CLR_ITALIC="\[\033[3m\]"
CLR_YELLOW="\[\033[33m\]"
CLR_RESET="\[\033[0m\]"

# ---------------------------------------------------------
# Internal state (observer memory)
# ---------------------------------------------------------

# Last directory for which context was rendered
__PROMPT_LAST_PWD="${__PROMPT_LAST_PWD-}"

# Last tmux pane we rendered context for
__PROMPT_LAST_PANE="${__PROMPT_LAST_PANE-}"

# Context visibility toggle (dirty flag)
# 1 = context must be shown on next render
# 0 = context may remain hidden
__PROMPT_FORCE_CONTEXT="${__PROMPT_FORCE_CONTEXT-1}"

# ---------------------------------------------------------
# Signal handler: terminal resize (SIGWINCH)
#
# Resize invalidates layout assumptions.
# Mark context dirty and let the next prompt redraw it.
# ---------------------------------------------------------

__prompt_on_sigwinch() {
  __PROMPT_FORCE_CONTEXT=1
}

trap '__prompt_on_sigwinch' SIGWINCH

# ---------------------------------------------------------
# Helper: short user name (single character)
# ---------------------------------------------------------

_user_short() {
  printf "%s" "$USER" | cut -c1
}

# ---------------------------------------------------------
# Smart path renderer (width-budgeted)
# ---------------------------------------------------------

render_path_smart() {
  local max_cols="$1"
  local effective_cols=$(( max_cols - 4 ))  # safety margin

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

  local result=""
  local sep=""

  for (( i=${#segments[@]}-1; i>=0; i-- )); do
    local part="${segments[i]}"
    local candidate="${part}${sep}${result}"

    (( ${#candidate} > effective_cols )) && break

    result="$candidate"
    sep="/"
  done

  # Emphasize current directory
  local last="${result##*/}"
  local rest="${result%/*}"

  if [[ "$rest" != "$result" ]]; then
    printf "%s/%s%s%s" \
      "$rest" \
      "$CLR_BOLD" "$last" "$CLR_RESET"
  else
    printf "%s%s%s" "$CLR_BOLD" "$result" "$CLR_RESET"
  fi
}

# ---------------------------------------------------------
# Identity renderer
# ---------------------------------------------------------

render_identity() {
  local cols="$1"
  local level=$(( cols / LEVEL_WIDTH ))

  if (( level <= 1 )); then
    printf "%s@\\h" "$(_user_short)"
  else
    printf "%s" "\\u@\\h"
  fi
}

# ---------------------------------------------------------
# Action renderer
# ---------------------------------------------------------

render_action() {
  printf "%s" "\\$"
}

# ---------------------------------------------------------
# Prompt renderer (observer + layout owner)
# ---------------------------------------------------------

_render_prompt() {
  local cols="${COLUMNS:-0}"

  # New tmux pane = structural context change
  if [[ -n "$TMUX_PANE" && "$TMUX_PANE" != "$__PROMPT_LAST_PANE" ]]; then
    __PROMPT_FORCE_CONTEXT=1
    __PROMPT_LAST_PANE="$TMUX_PANE"
  fi

  # Very narrow terminals: suppress context entirely
  if (( cols < MIN_COLS )); then
    PS1="${CLR_YELLOW}\\$ ${CLR_RESET}"
    __PROMPT_LAST_PWD="$PWD"
    __PROMPT_FORCE_CONTEXT=0
    return
  fi

  local out=""

  # Render context only when dirty
  if [[ "$PWD" != "$__PROMPT_LAST_PWD" || "$__PROMPT_FORCE_CONTEXT" -eq 1 ]]; then
    local ident
    ident="$(render_identity "$cols")"
    out+="${CLR_DIM}${CLR_ITALIC}${ident}${CLR_RESET}"$'\n'

    local path
    path="$(render_path_smart "$cols")"
    out+="${CLR_DIM}${path}${CLR_RESET}"$'\n'
  fi

  # Action line (always)
  out+="${CLR_YELLOW}$(render_action) ${CLR_RESET}"

  PS1="$out"

  # Update observer state
  __PROMPT_LAST_PWD="$PWD"
  __PROMPT_FORCE_CONTEXT=0
}

# ---------------------------------------------------------
# Dispatcher
# ---------------------------------------------------------

PROMPT_COMMAND="_render_prompt; true"

# ---------------------------------------------------------
# Wrapped clear
#
# Semantics:
#   clear = visual reset event
#   → screen cleared
#   → context must be shown again
#
# This intentionally overrides `clear` for interactive use.
# ---------------------------------------------------------

clear() {
  __PROMPT_FORCE_CONTEXT=1
  command clear
}

# ---------------------------------------------------------
# Make Ctrl-L behave like a semantic clear
#
# Ctrl-L normally clears the screen WITHOUT running a
# command, which bypasses PROMPT_COMMAND.
#
# We bind it to:
#   - clear input line
#   - run our wrapped clear
#   - force a proper redraw
# ---------------------------------------------------------

bind '"\C-l":"\C-uclear\n"'
