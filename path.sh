# path.sh
# -------------------------------------------------
# Centralized PATH management
#
# Rules:
# - Only prepend existing directories
# - Avoid duplicate entries
# -------------------------------------------------

prepend_path() {
  local dir="$1"

  [[ -d "$dir" ]] || return

  case ":$PATH:" in
    *":$dir:"*) ;; # already present
    *) PATH="$dir:$PATH" ;;
  esac
}

# Language / toolchain paths
prepend_path "$HOME/go/bin"
prepend_path "$HOME/.nimble/bin"
prepend_path "$HOME/.luarocks/bin"

# Personal CLI tools
#prepend_path "$HOME/dev/tools/style-scout-css/.venv/bin"

export PATH
