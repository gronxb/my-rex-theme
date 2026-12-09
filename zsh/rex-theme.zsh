# my-rex-theme: Warp-like zsh for Rex. Pure zsh, no third-party plugins.
# Source this from ~/.zshrc (install.sh does it for you), near the end.

MY_REX_THEME_DIR="${MY_REX_THEME_DIR:-${${(%):-%x}:A:h:h}}"

# Colors (24-bit). Set any of these before sourcing to override.
typeset -gA MY_REX_COLORS
: ${MY_REX_COLORS[path]:=#56b6c2}       # prompt directory
: ${MY_REX_COLORS[branch]:=#c678dd}     # prompt git branch
: ${MY_REX_COLORS[status]:=#e5c07b}     # prompt git status
: ${MY_REX_COLORS[dim]:=#7f848e}        # durations, headers, suggestions
: ${MY_REX_COLORS[ok]:=#98c379}         # ❯ after success
: ${MY_REX_COLORS[err]:=#e06c75}        # ❯ after failure
: ${MY_REX_COLORS[command]:=#98c379}
: ${MY_REX_COLORS[unknown]:=#e06c75}
: ${MY_REX_COLORS[keyword]:=#c678dd}
: ${MY_REX_COLORS[option]:=#61afef}
: ${MY_REX_COLORS[string]:=#e5c07b}
: ${MY_REX_COLORS[variable]:=#56b6c2}
: ${MY_REX_COLORS[selection]:=#3a4a6b}
: ${MY_REX_COLORS[menu]:=#2c3a55}

# ---------------------------------------------------------------- history
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS HIST_IGNORE_SPACE
setopt INTERACTIVE_COMMENTS

# Up/Down search history by what is already typed (bound in suggest.zsh).
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^R' history-incremental-pattern-search-backward

# ---------------------------------------------------------------- modules
source "$MY_REX_THEME_DIR/zsh/completion.zsh"
source "$MY_REX_THEME_DIR/zsh/tab.zsh"
source "$MY_REX_THEME_DIR/zsh/prompt.zsh"
source "$MY_REX_THEME_DIR/zsh/selection.zsh"
source "$MY_REX_THEME_DIR/zsh/suggest.zsh"
source "$MY_REX_THEME_DIR/zsh/highlight.zsh"

# One redraw hook, in a fixed order: selection, suggestion, highlighting.
_my_rex_line_pre_redraw() {
  _my_rex_selection_pre_redraw
  _my_rex_suggest_pre_redraw
  _my_rex_highlight_pre_redraw
}
autoload -Uz add-zle-hook-widget
add-zle-hook-widget line-pre-redraw _my_rex_line_pre_redraw
add-zle-hook-widget line-finish _my_rex_suggest_clear
