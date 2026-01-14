# ls-colors.sh
# -------------------------------------------------
# Visual classification for file listings (ls)
#
# Philosophy:
# - No colors for semantics
# - Use typography only
# - Let the terminal decide how bold/italic look
# -------------------------------------------------

# Directories: bold
# Regular files: italic
export LS_COLORS="di=1:fi=3"
