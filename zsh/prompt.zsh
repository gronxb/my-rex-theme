# Prompt: directory, git branch and status, slow-command duration, then ❯
# on its own line. Built in precmd without PROMPT_SUBST, and every value
# from git is %-escaped, so a branch named like `$(cmd)` can't run anything.

zmodload zsh/datetime
setopt NO_PROMPT_SUBST

typeset -g  _my_rex_cmd_start=
typeset -gi _my_rex_prompt_drawn=0

_my_rex_prompt_preexec() { _my_rex_cmd_start=$EPOCHREALTIME }

_my_rex_git_info() {
  local line head= ahead=0 behind=0
  local -i staged=0 modified=0 untracked=0 conflicts=0
  local out
  out=$(GIT_OPTIONAL_LOCKS=0 command git status --porcelain=v2 --branch 2>/dev/null) || return 1
  for line in ${(f)out}; do
    case $line in
      '# branch.head '*) head=${line#\# branch.head } ;;
      '# branch.oid '*)  [[ $head == '(detached)' ]] && head=${${line#\# branch.oid }[1,7]} ;;
      '# branch.ab '*)   ahead=${${(s: :)line}[3]#+}; behind=${${(s: :)line}[4]#-} ;;
      '? '*) (( untracked++ )) ;;
      'u '*) (( conflicts++ )) ;;
      [12]' '*)
        [[ ${line[3]} != . ]] && (( staged++ ))
        [[ ${line[4]} != . ]] && (( modified++ )) ;;
    esac
  done
  local st=
  (( conflicts )) && st+='='
  (( modified ))  && st+='!'
  (( staged ))    && st+='+'
  (( untracked )) && st+='?'
  (( ahead ))     && st+="⇡$ahead"
  (( behind ))    && st+="⇣$behind"
  REPLY="%B%F{${MY_REX_COLORS[branch]}}⎇ ${head//\%/%%}%f%b"
  [[ -n $st ]] && REPLY+=" %F{${MY_REX_COLORS[status]}}$st%f"
  return 0
}

_my_rex_prompt_precmd() {
  local -i code=$?
  local took=
  if [[ -n $_my_rex_cmd_start ]]; then
    local -i secs=$(( EPOCHREALTIME - _my_rex_cmd_start ))
    if (( secs >= 2 )); then
      if (( secs >= 3600 )); then took="$((secs/3600))h$((secs%3600/60))m"
      elif (( secs >= 60 )); then took="$((secs/60))m$((secs%60))s"
      else took="${secs}s"; fi
    fi
    _my_rex_cmd_start=
  fi

  local p="%B%F{${MY_REX_COLORS[path]}}%(5~|…/%4~|%~)%f%b"
  local REPLY
  _my_rex_git_info && p+=" $REPLY"
  [[ -n $took ]] && p+=" %F{${MY_REX_COLORS[dim]}}took $took%f"

  # A blank line between commands, as Warp blocks look.
  (( _my_rex_prompt_drawn++ )) && print
  PROMPT="$p"$'\n'"%(?.%F{${MY_REX_COLORS[ok]}}.%F{${MY_REX_COLORS[err]}})%B❯%b%f "
  RPROMPT=
  return $code
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _my_rex_prompt_preexec
add-zsh-hook precmd  _my_rex_prompt_precmd
