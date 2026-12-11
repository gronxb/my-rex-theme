# ------------------------------------------------- Warp-like text selection
# Keys (see rex/my-rex-theme.lua for the Rex side):
#   Cmd+A              ESC[97;9u            select the whole command line
#   Shift+Cmd+Left     ESC[1;4D (ESC[1;10D)  extend selection one word left
#   Shift+Cmd+Right    ESC[1;4C (ESC[1;10C)  extend selection one word right
#   Cmd+C              ESC[99;9u            copy the selection
#   Cmd+X              ESC[120;9u           cut the selection
# Shift+Left/Right (ESC[1;2D / ESC[1;2C) extend it one character.
# Words are separated by space and '-'. Typing replaces the selection;
# Backspace, Delete and the kill keys (Opt+Backspace, Ctrl-W/U/K...) remove
# only the selection; any other key clears it.

typeset -g MY_REX_WORD_DELIMS="${MY_REX_WORD_DELIMS:- -}"
typeset -gi _my_rex_keep_region=0
# highlight.zsh draws the selection, above the syntax colors.
zle_highlight=(region:none paste:none)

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

_my_rex_region_text() {
  local -i s=$(( MARK < CURSOR ? MARK : CURSOR )) e=$(( MARK > CURSOR ? MARK : CURSOR ))
  print -rn -- "${BUFFER[s+1,e]}"
}

# Put $1 on the clipboard of the machine zsh runs on.
_my_rex_clipboard_set() {
  if (( $+commands[pbcopy] )); then print -rn -- "$1" | pbcopy
  elif (( $+commands[wl-copy] )); then print -rn -- "$1" | wl-copy
  elif (( $+commands[xclip] )); then print -rn -- "$1" | xclip -selection clipboard
  else printf '\e]52;c;%s\a' "$(print -rn -- "$1" | base64 | tr -d '\n')" >/dev/tty
  fi
}

# Cmd+C keeps the selection; with nothing selected it does nothing
# (Rex copies its own pane selection, see rex/my-rex-theme.lua).
my-rex-copy() {
  (( REGION_ACTIVE )) || return 0
  _my_rex_clipboard_set "$(_my_rex_region_text)"
  _my_rex_keep_region=1
}
my-rex-cut() {
  (( REGION_ACTIVE )) || return 0
  _my_rex_clipboard_set "$(_my_rex_region_text)"
  _my_rex_kill_region
}

# Kill widgets delete only the selection when there is one.
my-rex-kill() { _my_rex_kill_region || zle .$WIDGET -- "$@" }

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
  else _my_rex_suggest_accept || zle .forward-char; fi
}

# rex/my-rex-theme.lua takes Cmd+C / Cmd+X only while this file exists, so
# with no command line selection Rex copies its own (mouse) selection.
typeset -g _my_rex_region_flag="$HOME/.cache/my-rex-theme/region-$$"
typeset -gi _my_rex_region_flagged=0
_my_rex_region_flag_set() {
  (( $1 == _my_rex_region_flagged )) && return
  _my_rex_region_flagged=$1
  if (( $1 )); then
    mkdir -p "${_my_rex_region_flag:h}" && : >| "$_my_rex_region_flag"
  else
    rm -f "$_my_rex_region_flag"
  fi
}
_my_rex_region_flag_clear() { _my_rex_region_flag_set 0 }
autoload -Uz add-zsh-hook
add-zsh-hook zshexit _my_rex_region_flag_clear

# Any widget that isn't a selection widget clears the selection.
_my_rex_selection_pre_redraw() {
  if (( _my_rex_keep_region )); then
    _my_rex_keep_region=0
  elif (( REGION_ACTIVE )); then
    REGION_ACTIVE=0
  fi
  _my_rex_region_flag_set $REGION_ACTIVE
}

zle -N my-rex-select-all
zle -N my-rex-select-word-left
zle -N my-rex-select-word-right
zle -N my-rex-select-char-left
zle -N my-rex-select-char-right
zle -N my-rex-copy
zle -N my-rex-cut
for _w in backward-kill-word kill-word kill-line backward-kill-line kill-whole-line kill-buffer; do
  zle -N $_w my-rex-kill
done
unset _w
zle -N self-insert my-rex-self-insert
zle -N bracketed-paste my-rex-bracketed-paste
zle -N backward-delete-char my-rex-backward-delete-char
zle -N delete-char my-rex-delete-char
zle -N backward-char my-rex-backward-char
zle -N forward-char my-rex-forward-char

bindkey '^[[97;9u' my-rex-select-all
bindkey '^[[1;4D'  my-rex-select-word-left    # Shift+Cmd+← as Rex sends it (also Shift+Opt+←)
bindkey '^[[1;4C'  my-rex-select-word-right
bindkey '^[[1;10D' my-rex-select-word-left    # Shift+Cmd+← in terminals that send Super
bindkey '^[[1;10C' my-rex-select-word-right
bindkey '^[[99;9u'  my-rex-copy
bindkey '^[[120;9u' my-rex-cut
bindkey '^[[1;2D'  my-rex-select-char-left
bindkey '^[[1;2C'  my-rex-select-char-right
bindkey '^?'       backward-delete-char
bindkey '^H'       backward-delete-char
bindkey '^[[3~'    delete-char
