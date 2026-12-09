# my-rex-theme: Warp-like zsh for Rex
# Source this from ~/.zshrc (install.sh does it for you), near the end.

MY_REX_THEME_DIR="${MY_REX_THEME_DIR:-${${(%):-%x}:A:h:h}}"

# ---------------------------------------------------------------- history
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS HIST_IGNORE_SPACE

# ------------------------------------------------------------- completion
# Tab opens the candidate menu right away (files, branches, flags, ...);
# Tab / Shift+Tab / arrows move through it, Enter picks.
(( $+functions[compdef] )) || { autoload -Uz compinit && compinit -C }
zmodload zsh/complist
setopt AUTO_MENU MENU_COMPLETE COMPLETE_IN_WORD ALWAYS_TO_END LIST_PACKED
zstyle ':completion:*' menu select
# When a command has nothing better to offer, fall back to files.
zstyle ':completion:*' completer _complete _ignored _files
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' list-dirs-first true
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{yellow}── %d%f'
zstyle ':completion:*' select-prompt '%S%M  %p%s'
bindkey -M menuselect '^[[Z' reverse-menu-complete

# ------------------------------------------- Up/Down: prefix history search
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search

# ------------------------------------------------------------------ fzf
command -v fzf >/dev/null && source <(fzf --zsh)

# --------------------------------------------------------------- prompt
export STARSHIP_CONFIG="${STARSHIP_CONFIG:-$MY_REX_THEME_DIR/starship.toml}"
command -v starship >/dev/null && eval "$(starship init zsh)"

# ------------------------------------------------- Warp-like text selection
# Rex (rex/my-rex-theme.lua) turns these keys into escape sequences while zsh
# is in the foreground:
#   Cmd+A              ESC[97;9u  select the whole command line
#   Shift+Cmd+Left     ESC[1;10D  extend selection one word left
#   Shift+Cmd+Right    ESC[1;10C  extend selection one word right
# Shift+Left/Right (ESC[1;2D / ESC[1;2C) extend it one character.
# Words are separated by space and '-'. Typing replaces the selection,
# Backspace/Delete remove it, and any other key clears it.

typeset -g MY_REX_WORD_DELIMS="${MY_REX_WORD_DELIMS:- -}"
typeset -gi _my_rex_keep_region=0
zle_highlight=(region:bg=#3a4a6b,fg=white paste:none)

_my_rex_is_delim() { [[ -n $1 && $MY_REX_WORD_DELIMS == *"$1"* ]] }

_my_rex_begin() {
  (( REGION_ACTIVE )) || { MARK=$CURSOR; REGION_ACTIVE=1 }
  _my_rex_keep_region=1
}

my-rex-select-all() {
  MARK=0; CURSOR=$#BUFFER; REGION_ACTIVE=1
  _my_rex_keep_region=1
}

my-rex-select-word-left() {
  _my_rex_begin
  local -i c=$CURSOR
  while (( c > 0 )) && _my_rex_is_delim "${BUFFER[c]}"; do (( c-- )); done
  while (( c > 0 )) && ! _my_rex_is_delim "${BUFFER[c]}"; do (( c-- )); done
  CURSOR=$c
}

my-rex-select-word-right() {
  _my_rex_begin
  local -i c=$CURSOR n=$#BUFFER
  while (( c < n )) && _my_rex_is_delim "${BUFFER[c+1]}"; do (( c++ )); done
  while (( c < n )) && ! _my_rex_is_delim "${BUFFER[c+1]}"; do (( c++ )); done
  CURSOR=$c
}

my-rex-select-char-left()  { _my_rex_begin; (( CURSOR > 0 )) && (( CURSOR-- )) }
my-rex-select-char-right() { _my_rex_begin; (( CURSOR < $#BUFFER )) && (( CURSOR++ )) }

# Delete the active selection. Returns 1 when nothing was selected.
_my_rex_kill_region() {
  (( REGION_ACTIVE )) || return 1
  local -i s=$(( MARK < CURSOR ? MARK : CURSOR )) e=$(( MARK > CURSOR ? MARK : CURSOR ))
  BUFFER="${BUFFER[1,s]}${BUFFER[e+1,-1]}"
  CURSOR=$s; MARK=$s; REGION_ACTIVE=0
  return 0
}

my-rex-self-insert()     { _my_rex_kill_region; zle .self-insert }
my-rex-bracketed-paste() { _my_rex_kill_region; zle .bracketed-paste }
my-rex-backward-delete-char() { _my_rex_kill_region || zle .backward-delete-char }
my-rex-delete-char()          { _my_rex_kill_region || zle .delete-char }

# Left/Right with a selection collapse it to its start/end.
my-rex-backward-char() {
  if (( REGION_ACTIVE )); then CURSOR=$(( MARK < CURSOR ? MARK : CURSOR )); REGION_ACTIVE=0
  else zle .backward-char; fi
}
my-rex-forward-char() {
  if (( REGION_ACTIVE )); then CURSOR=$(( MARK > CURSOR ? MARK : CURSOR )); REGION_ACTIVE=0
  else zle .forward-char; fi
}

# Any widget that isn't a selection widget clears the selection.
_my_rex_pre_redraw() {
  if (( _my_rex_keep_region )); then
    _my_rex_keep_region=0
  elif (( REGION_ACTIVE )); then
    REGION_ACTIVE=0
  fi
}

zle -N my-rex-select-all
zle -N my-rex-select-word-left
zle -N my-rex-select-word-right
zle -N my-rex-select-char-left
zle -N my-rex-select-char-right
# Defined before the plugins load so autosuggestions/highlighting wrap them.
zle -N self-insert my-rex-self-insert
zle -N bracketed-paste my-rex-bracketed-paste
zle -N backward-delete-char my-rex-backward-delete-char
zle -N delete-char my-rex-delete-char
zle -N backward-char my-rex-backward-char
zle -N forward-char my-rex-forward-char
autoload -Uz add-zle-hook-widget
add-zle-hook-widget line-pre-redraw _my_rex_pre_redraw

bindkey '^[[97;9u' my-rex-select-all
bindkey '^[[1;10D' my-rex-select-word-left
bindkey '^[[1;10C' my-rex-select-word-right
bindkey '^[[1;2D'  my-rex-select-char-left
bindkey '^[[1;2C'  my-rex-select-char-right
bindkey '^?'       backward-delete-char
bindkey '^H'       backward-delete-char
bindkey '^[[3~'    delete-char

# ------------------------------------------------------------- plugins
# Bundled as git submodules; falls back to Homebrew copies.
_my_rex_source_plugin() {
  local name=$1 f
  for f in "$MY_REX_THEME_DIR/plugins/$name/$name.zsh" \
           /opt/homebrew/share/$name/$name.zsh \
           /usr/local/share/$name/$name.zsh; do
    [[ -r $f ]] && { source "$f"; return 0 }
  done
  return 1
}

# Ghost-text suggestions (→ to accept)
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
_my_rex_source_plugin zsh-autosuggestions

# Syntax highlighting (must stay last)
_my_rex_source_plugin zsh-syntax-highlighting
