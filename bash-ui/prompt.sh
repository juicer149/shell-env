#!/usr/bin/env bash
# =========================================================
# Sticky-context, event-driven Bash prompt
#
# FINAL, DOCUMENTED VERSION
# =========================================================
#
# OVERVIEW
# --------
# This file implements a *reactive*, *stateful* prompt system
# for Bash. It is intentionally NOT a static PS1 string.
#
# Instead, the prompt:
#
#   - observes shell state (PWD, terminal width, tmux pane)
#   - reacts only to meaningful events
#   - avoids repeating context unless it has changed
#
# The result is:
#   - less visual noise
#   - clearer orientation
#   - predictable behavior across tmux and non-tmux terminals
#
# This file is designed to be:
#   - correct Bash (no hacks relying on terminal quirks)
#   - portable (tmux, wezterm, normal terminals)
#   - explainable months later
#
# ---------------------------------------------------------
# IMPORTANT HISTORICAL NOTES (WHY THIS LOOKS THE WAY IT DOES)
# ---------------------------------------------------------
#
# 1. We DO NOT override `clear`:
#    ---------------------------
#    Overriding `clear` caused subtle redraw bugs and
#    inconsistent behavior across terminals.
#
#    Instead, we *observe* `clear` via a DEBUG trap.
#
# 2. We DO NOT use PS0:
#    ------------------
#    PS0 prints text. It does NOT execute code.
#    Using PS0 caused "__prompt_ps0" to be printed
#    before every command.
#
#    The correct mechanism for observing commands
#    is `trap DEBUG`.
#
# 3. We NEVER force redraws with output (printf/newlines):
#    -----------------------------------------------------
#    A prompt is not output — it is state.
#    Writing newlines created phantom blank lines in tmux.
#
#    All redraws are done by letting Bash naturally
#    re-enter the prompt cycle.
#
# If you are tempted to change any of the above:
# stop, re-read this section, then proceed carefully.
#
# =========================================================

# ---------------------------------------------------------
# Hard reset of prompt-related globals
#
# Why:
# - Old shells may still have PS0 or DEBUG traps set
# - Reloading this file must be idempotent
# ---------------------------------------------------------

unset PS1
unset PS0
trap - DEBUG

# ---------------------------------------------------------
# Configuration
# ---------------------------------------------------------

# Minimum terminal width required to show context.
# Below this, ONLY "$" is shown.
MIN_COLS=10

# Width step used for identity verbosity.
# Every LEVEL_WIDTH columns allow more identity detail.
LEVEL_WIDTH=10

# ---------------------------------------------------------
# Styles
#
# All ANSI escape sequences are wrapped in \[ \]
# so Bash can correctly calculate prompt width.
# ---------------------------------------------------------

# Presentation primitives
CLR_DIM="\[\033[2m\]"
CLR_BOLD="\[\033[1m\]"
CLR_ITALIC="\[\033[3m\]"

# Deterministic colors (256-color palette)
CLR_GRAY="\[\033[38;5;245m\]"   # stable light gray
CLR_YELLOW="\[\033[33m\]"       # action anchor
CLR_RESET="\[\033[0m\]"

# ---------------------------------------------------------
# Internal observer state
#
# These variables remember *what the user has already seen*.
# ---------------------------------------------------------

# Last directory for which context was rendered
__PROMPT_LAST_PWD="${__PROMPT_LAST_PWD-}"

# Last tmux pane where context was rendered
__PROMPT_LAST_PANE="${__PROMPT_LAST_PANE-}"

# Dirty flag:
#   1 → context MUST be shown on next render
#   0 → context may remain hidden
__PROMPT_FORCE_CONTEXT="${__PROMPT_FORCE_CONTEXT-1}"

# ---------------------------------------------------------
# SIGWINCH handler (terminal resize)
#
# Why:
# - Width-based truncation depends on COLUMNS
# - Resize invalidates previous layout assumptions
# ---------------------------------------------------------

__prompt_on_sigwinch() {
  __PROMPT_FORCE_CONTEXT=1
}

trap '__prompt_on_sigwinch' SIGWINCH

# ---------------------------------------------------------
# DEBUG trap (semantic command observer)
#
# Why:
# - Runs BEFORE each command
# - Sees the exact command via $BASH_COMMAND
# - Executes code without producing output
#
# Used to treat `clear` as a semantic "reset" event.
# ---------------------------------------------------------

__prompt_on_debug() {
  case "$BASH_COMMAND" in
    clear|clear\ *)
      __PROMPT_FORCE_CONTEXT=1
      ;;
  esac
}

trap '__prompt_on_debug' DEBUG

# ---------------------------------------------------------
# Helper: short username
#
# Used for compact identity rendering.
# ---------------------------------------------------------

_user_short() {
  printf "%s" "$USER" | cut -c1
}

# ---------------------------------------------------------
# Smart path renderer
#
# Properties:
# - Budgeted by terminal width
# - Works from the *current directory backwards*
# - Avoids double slashes (~/dev, not ~//dev)
# - Emphasizes the current directory
#
# This function is intentionally careful and imperative.
# Readability > cleverness.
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

    # Special-case "~" to avoid "~//dir"
    if [[ "$part" == "~" && -z "$result" ]]; then
      local candidate="~"
    else
      local candidate="${part}${sep}${result}"
    fi

    (( ${#candidate} > effective_cols )) && break

    result="$candidate"
    sep="/"
  done

  # Emphasize the current directory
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
#
# Grows with terminal width:
#   narrow → shortuser@host
#   wide   → user@host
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
#
# Always rendered.
# This is the interaction anchor.
# ---------------------------------------------------------

render_action() {
  printf "%s" "\\$"
}

# ---------------------------------------------------------
# Prompt renderer
#
# This function OWNS layout and newlines.
# No helper function prints newlines.
# ---------------------------------------------------------

_render_prompt() {
  local cols="${COLUMNS:-0}"

  # New tmux pane = structural context change
  if [[ -n "$TMUX_PANE" && "$TMUX_PANE" != "$__PROMPT_LAST_PANE" ]]; then
    __PROMPT_FORCE_CONTEXT=1
    __PROMPT_LAST_PANE="$TMUX_PANE"
  fi

  # Extremely narrow terminals: minimal prompt
  if (( cols < MIN_COLS )); then
    PS1="${CLR_YELLOW}\\$ ${CLR_RESET}"
    __PROMPT_LAST_PWD="$PWD"
    __PROMPT_FORCE_CONTEXT=0
    return
  fi

  local out=""

  # Render context ONLY when dirty
  if [[ "$PWD" != "$__PROMPT_LAST_PWD" || "$__PROMPT_FORCE_CONTEXT" -eq 1 ]]; then
    out+="${CLR_GRAY}${CLR_ITALIC}$(render_identity "$cols")${CLR_RESET}"$'\n'
    out+="${CLR_GRAY}$(render_path_smart "$cols")${CLR_RESET}"$'\n'
  fi

  # Action line (always)
  out+="${CLR_YELLOW}$(render_action) ${CLR_RESET}"

  PS1="$out"

  # Update observer memory
  __PROMPT_LAST_PWD="$PWD"
  __PROMPT_FORCE_CONTEXT=0
}

# ---------------------------------------------------------
# Dispatcher
#
# PROMPT_COMMAND is the *only* place where PS1 is set.
# ---------------------------------------------------------

PROMPT_COMMAND="_render_prompt; true"

# ---------------------------------------------------------
# Ctrl-L binding
#
# Ctrl-L normally clears the screen WITHOUT executing a
# command, bypassing all observers.
#
# Binding it to `clear` turns it into a semantic event
# that flows through DEBUG → PROMPT_COMMAND.
# ---------------------------------------------------------

bind '"\C-l":"clear\n"'
