# Syntax highlighting for the command line.
# Commands that exist are green and unknown ones red; keywords, options,
# strings, variables, comments and existing paths get their own styles.
# Nothing typed is ever run or globbed: only lookups in zsh's own tables and
# plain file tests.

zmodload zsh/parameter
typeset -g _my_rex_hl_key=           # BUFFER the colors were made for
typeset -ga _my_rex_hl_cache=()

typeset -gA _my_rex_hl_precommands=(
  sudo 1 doas 1 nohup 1 time 1 exec 1 command 1 builtin 1 noglob 1
  nocorrect 1 env 1 xargs 1 caffeinate 1 watch 1
)
typeset -gA _my_rex_hl_separators=(
  '|' 1 '||' 1 '&&' 1 ';' 1 '&' 1 '|&' 1 '&|' 1 '&!' 1 ';;' 1 ';&' 1 ';|' 1
  '(' 1 ')' 1 '{' 1 '}' 1 '((' 1 '))' 1 '$(' 1
)

_my_rex_hl_style() {
  local c=${MY_REX_COLORS[$1]}
  case $1 in
    command)  REPLY="fg=$c" ;;
    unknown)  REPLY="fg=$c" ;;
    keyword)  REPLY="fg=$c,bold" ;;
    option)   REPLY="fg=$c" ;;
    string)   REPLY="fg=$c" ;;
    variable) REPLY="fg=$c" ;;
    comment)  REPLY="fg=${MY_REX_COLORS[dim]}" ;;
    separator) REPLY="fg=${MY_REX_COLORS[dim]}" ;;
    path)     REPLY="underline" ;;
  esac
}

# Is $1 something zsh can run?
_my_rex_hl_runnable() {
  local w=$1
  (( $+aliases[$w] || $+functions[$w] || $+builtins[$w] || $+commands[$w] )) && return 0
  [[ $w == */* ]] || return 1
  w=${w/#\~/$HOME}
  [[ -x $w && ! -d $w ]]
}

_my_rex_hl_compute() {
  emulate -L zsh
  setopt extendedglob
  local -a toks out
  toks=(${(Z+c+)BUFFER})
  local -i pos=0 cmdpos=1 redirect=0 len=$#BUFFER
  local tok kind REPLY

  for tok in $toks; do
    # Skip the whitespace (and line continuations) before this token.
    while (( pos < len )); do
      case ${BUFFER[pos+1]} in
        [[:space:]]) (( pos++ )) ;;
        \\) [[ ${BUFFER[pos+2]} == $'\n' ]] && (( pos += 2 )) || break ;;
        *) break ;;
      esac
    done
    # (z) turns a newline into ';'.
    if [[ $tok == ';' && ${BUFFER[pos+1]} != ';' ]]; then cmdpos=1; continue; fi
    [[ ${BUFFER[pos+1,pos+$#tok]} == "$tok" ]] || break
    local -i start=$pos end=$(( pos + $#tok ))
    pos=$end
    kind=

    if [[ $tok == \#* ]]; then
      kind=comment
    elif (( $+_my_rex_hl_separators[$tok] )); then
      kind=separator; cmdpos=1
    elif [[ $tok == ([0-9]#|\&)(\>|\>\>|\<|\>\&|\<\&|\>\||\<\>|\&\>|\&\>\>)* ]]; then
      kind=separator; redirect=1
      [[ $tok == *[^\<\>\&\|0-9] ]] && redirect=0   # target attached, as in >file
    elif (( redirect )); then
      redirect=0
      [[ -e ${tok/#\~/$HOME} ]] && kind=path
    elif (( cmdpos )); then
      if [[ $tok == [[:alpha:]_][[:alnum:]_]#(\[*\])#=* ]]; then
        kind=variable                       # FOO=bar before a command
      elif (( ${reswords[(Ie)$tok]} )); then
        kind=keyword
        [[ $tok == ('[['|case|for|select|function|repeat) ]] && cmdpos=0
      elif (( $+_my_rex_hl_precommands[$tok] )); then
        kind=command
      elif _my_rex_hl_runnable $tok; then
        kind=command; cmdpos=0
      else
        kind=unknown; cmdpos=0
      fi
    elif [[ $tok == -* ]]; then
      kind=option
    elif [[ $tok == [\'\"]* || $tok == \$\'* ]]; then
      kind=string
    elif [[ $tok == \$* ]]; then
      kind=variable
    elif [[ -e ${tok/#\~/$HOME} ]]; then
      kind=path
    fi

    [[ -n $kind ]] || continue
    _my_rex_hl_style $kind
    out+=("$start $end $REPLY memo=myrex")
  done
  _my_rex_hl_cache=("${out[@]}")
}

_my_rex_highlight_pre_redraw() {
  if [[ $BUFFER != "$_my_rex_hl_key" ]]; then
    _my_rex_hl_key=$BUFFER
    _my_rex_hl_compute
  fi
  local -a hl=("${(@)region_highlight:#*memo=myrex*}" "${_my_rex_hl_cache[@]}")
  if [[ -n $POSTDISPLAY ]] && (( ! _my_rex_tab_open )); then
    hl+=("$#BUFFER $(( $#BUFFER + $#POSTDISPLAY )) fg=${MY_REX_COLORS[dim]} memo=myrex")
  fi
  if (( REGION_ACTIVE )); then
    local -i s=$(( MARK < CURSOR ? MARK : CURSOR )) e=$(( MARK > CURSOR ? MARK : CURSOR ))
    hl+=("$s $e bg=${MY_REX_COLORS[selection]},fg=#ffffff memo=myrex")
  fi
  region_highlight=("${hl[@]}")
}
