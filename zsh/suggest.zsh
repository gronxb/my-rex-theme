# Ghost-text suggestions from history, as Warp shows them.
#   →, End, Ctrl-F at the end of the line   accept the whole suggestion
#   Alt+→ (Opt+→)                            accept the next word

typeset -g _my_rex_suggest_key=      # BUFFER the suggestion was made for
typeset -gi _my_rex_suggest_skip=0   # set by history widgets

_my_rex_suggest_clear() {
  POSTDISPLAY=
  _my_rex_suggest_key=
}

_my_rex_suggest_pre_redraw() {
  (( _my_rex_tab_open )) && return   # the Tab dropdown owns POSTDISPLAY
  if (( _my_rex_suggest_skip )); then
    _my_rex_suggest_skip=0
    _my_rex_suggest_clear
    _my_rex_suggest_key=$BUFFER
    return
  fi
  # Only suggest with the cursor at the end and nothing selected.
  if [[ -z $BUFFER || $CURSOR -ne $#BUFFER || $REGION_ACTIVE -ne 0 ]]; then
    _my_rex_suggest_clear
    return
  fi
  [[ $BUFFER == "$_my_rex_suggest_key" ]] && return
  _my_rex_suggest_key=$BUFFER

  # $history is ordered newest first; (r) returns the first match.
  local match=${history[(r)${(b)BUFFER}?*]}
  if [[ -n $match && $match != *$'\n'* ]]; then
    POSTDISPLAY=${match:$#BUFFER}
  else
    POSTDISPLAY=
  fi
}

# Accept the whole suggestion. Returns 1 when there is none to accept.
_my_rex_suggest_accept() {
  [[ -n $POSTDISPLAY && $CURSOR -eq $#BUFFER ]] || return 1
  BUFFER+=$POSTDISPLAY
  CURSOR=$#BUFFER
  _my_rex_suggest_clear
  return 0
}

my-rex-end-of-line() { _my_rex_suggest_accept || zle .end-of-line }

my-rex-forward-word() {
  if [[ -n $POSTDISPLAY && $CURSOR -eq $#BUFFER ]]; then
    # Take the suggestion up to the end of its next word.
    local rest=$POSTDISPLAY lead=${POSTDISPLAY%%[^[:space:]]*}
    rest=${rest:$#lead}
    local word=${rest%%[[:space:]]*}
    BUFFER+=$lead$word
    CURSOR=$#BUFFER
  else
    zle .forward-word
  fi
}

my-rex-accept-line() { _my_rex_suggest_clear; zle .accept-line }

# History navigation fills the line itself; don't suggest on top of it.
my-rex-up-history()   { _my_rex_suggest_skip=1; zle up-line-or-beginning-search }
my-rex-down-history() { _my_rex_suggest_skip=1; zle down-line-or-beginning-search }

zle -N end-of-line  my-rex-end-of-line
zle -N forward-word my-rex-forward-word
zle -N accept-line  my-rex-accept-line
zle -N my-rex-up-history
zle -N my-rex-down-history

bindkey '^[[A' my-rex-up-history
bindkey '^[OA' my-rex-up-history
bindkey '^[[B' my-rex-down-history
bindkey '^[OB' my-rex-down-history
bindkey '^F'   forward-char
bindkey '^E'   end-of-line
bindkey '^[[F' end-of-line
bindkey '^[OF' end-of-line
bindkey '^[f'      forward-word     # Opt+→ in most terminals
bindkey '^[[1;3C'  forward-word
