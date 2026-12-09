# Warp-like Tab dropdown, in pure zsh.
#
#   Tab            open the dropdown (one candidate: insert it right away)
#   Tab / ↓        next          Shift+Tab / ↑   previous
#   typing         narrows the list (the text goes into the command line)
#   Backspace      widens it again
#   Enter / →      insert the highlighted candidate
#   Esc / Ctrl-G   close
#
# Candidates come from zsh's own completion system: while the dropdown
# collects them, `compadd` is wrapped so that it records matches instead of
# adding them. The chosen one is then added for real, with the options its
# completer used, so zsh does the quoting and suffixes (`/`, space) itself.

typeset -gi _my_rex_tab_mode=0      # 0 off, 1 collecting, 2 inserting
typeset -gi _my_rex_tab_open=0
typeset -gi _my_rex_tab_pick=0
typeset -ga _my_rex_tab_words _my_rex_tab_shows _my_rex_tab_kinds _my_rex_tab_args _my_rex_tab_keys
typeset -gi MY_REX_TAB_ROWS=${MY_REX_TAB_ROWS:-10}

compadd() {
  if (( ! _my_rex_tab_mode )); then
    builtin compadd "$@"
    return
  fi

  local -a apre hpre dscrs oad isfile opts ignored grpj grpv
  zparseopts -E -a opts P:=apre p:=hpre d:=dscrs O:=oad A:=oad D:=oad f=isfile \
    X+:=ignored x:=ignored J:=grpj V:=grpv a=ignored l=ignored k=ignored \
    o::=ignored 1=ignored 2=ignored \
    i: S: s: I: r: R: W: F: M+: E: q e Q n U C 2>/dev/null

  # Calls that only ask for matches back are not adding anything.
  if (( $#oad )); then
    builtin compadd "$@"
    return
  fi

  local -a hits dscr
  (( $#dscrs )) && dscr=("${(@P)dscrs[2]}")
  builtin compadd -A hits -D dscr "$@"
  (( $#hits )) || return 1

  # The options to replay when this candidate is inserted, quoted into one string.
  local args=${(j: :)${(@qq)opts}}
  (( $#apre ))   && args+=" -P ${(qq)apre[2]}"
  (( $#hpre ))   && args+=" -p ${(qq)hpre[2]}"
  (( $#isfile )) && args+=" -f"
  local dir= i word
  if [[ -n $isfile ]]; then
    dir=$IPREFIX$hpre[2]
    dir=${(Q)${dir/#\~/$HOME}}    # only a leading ~ is expanded, never globs
  fi

  if (( _my_rex_tab_mode == 2 )); then
    # Insert pass: add only the chosen candidate.
    for i in {1..$#hits}; do
      if [[ $hits[i] == "$_my_rex_tab_words[_my_rex_tab_pick]" && $args == "$_my_rex_tab_args[_my_rex_tab_pick]" ]]; then
        builtin compadd "${(@Q)${(z)args}}" -U -Q -- "$hits[i]"
        return
      fi
    done
    return 1
  fi

  # Sort key: exact match, then prefix match, then the rest; groups stay in
  # the order zsh made them, sorted inside unless the completer said not to.
  local group=${grpj[2]:-${grpv[2]:--default-}}
  (( ${+_my_rex_tab_group_ids[$group]} )) || _my_rex_tab_group_ids[$group]=$(( $#_my_rex_tab_group_ids + 1 ))
  local gid=${(l:3::0:)_my_rex_tab_group_ids[$group]} tier
  for i in {1..$#hits}; do
    word=$hits[i]
    if [[ ${(Q)word} == "$PREFIX" ]]; then tier=0
    elif [[ ${(Q)word} == "$PREFIX"* ]]; then tier=1
    else tier=2; fi
    if (( $#grpv )); then
      _my_rex_tab_keys+=("$tier$gid${(l:6::0:)$(( $#_my_rex_tab_keys + 1 ))}")
    else
      _my_rex_tab_keys+=("$tier$gid${(L)word}")
    fi
    _my_rex_tab_words+=("$word")
    _my_rex_tab_shows+=("${${dscr[i]:-$word}//$'\n'/ }")
    _my_rex_tab_args+=("$args")
    if [[ -n $isfile && -d $dir${(Q)word} ]]; then
      _my_rex_tab_kinds+=(dir)
    elif [[ -n $isfile ]]; then
      _my_rex_tab_kinds+=(file)
    else
      _my_rex_tab_kinds+=(other)
    fi
  done
  # Tell zsh the completion went fine, without inserting anything.
  builtin compadd -U -qS '' ''
}

_my_rex_tab_complete() {
  _main_complete "$@"
  if (( _my_rex_tab_mode == 1 )); then
    compstate[insert]=''
    compstate[list]=''
  fi
}
zle -C _my_rex_tab_run complete-word _my_rex_tab_complete

typeset -gA _my_rex_tab_group_ids

_my_rex_tab_collect() {
  _my_rex_tab_words=() _my_rex_tab_shows=() _my_rex_tab_kinds=() _my_rex_tab_args=()
  _my_rex_tab_keys=() _my_rex_tab_group_ids=()
  local b=$BUFFER c=$CURSOR
  _my_rex_tab_mode=1
  zle _my_rex_tab_run
  _my_rex_tab_mode=0
  BUFFER=$b CURSOR=$c
  # Drop duplicates (some completers add the same match twice).
  local -A seen
  local -a w s k a order
  local i key
  # Sort indexes by key; the index rides along after a NUL.
  for i in {1..$#_my_rex_tab_words}; do order+=("$_my_rex_tab_keys[i]"$'\0'$i); done
  for i in ${${(o)order}##*$'\0'}; do
    key=$_my_rex_tab_words[i]$'\0'$_my_rex_tab_args[i]
    (( $+seen[$key] )) && continue
    seen[$key]=1
    w+=("$_my_rex_tab_words[i]") s+=("$_my_rex_tab_shows[i]")
    k+=("$_my_rex_tab_kinds[i]") a+=("$_my_rex_tab_args[i]")
  done
  _my_rex_tab_words=("${w[@]}") _my_rex_tab_shows=("${s[@]}")
  _my_rex_tab_kinds=("${k[@]}") _my_rex_tab_args=("${a[@]}")
}

_my_rex_tab_insert() {
  _my_rex_tab_pick=$1
  _my_rex_tab_mode=2
  zle _my_rex_tab_run
  _my_rex_tab_mode=0
}

_my_rex_tab_render() {
  local -i sel=$1 top=$2 n=$#_my_rex_tab_words rows=$3
  local -i width=$(( COLUMNS - 2 )) i
  local text= line show
  local -a hl
  local -i base=$#BUFFER off=0 len

  # Width of the widest visible entry, so the highlight bar is even.
  local -i w=0
  for (( i = top; i < top + rows && i <= n; i++ )); do
    show=$_my_rex_tab_shows[i]
    [[ $_my_rex_tab_kinds[i] == dir && $show != */ ]] && show+=/
    (( $#show > w )) && w=$#show
  done
  (( w += 3, w > width && (w = width) ))

  for (( i = top; i < top + rows && i <= n; i++ )); do
    show=$_my_rex_tab_shows[i]
    [[ $_my_rex_tab_kinds[i] == dir && $show != */ ]] && show+=/
    if (( i == sel )); then line="▌ $show"; else line="  $show"; fi
    line=${(r:w:)line}
    line=${line[1,width]}
    text+=$'\n'$line
    (( off += 1 ))       # the newline
    len=$#line
    if (( i == sel )); then
      hl+=("$(( base + off )) $(( base + off + len )) bg=${MY_REX_COLORS[menu]},fg=#ffffff,bold memo=rextab")
      hl+=("$(( base + off )) $(( base + off + 1 )) fg=${MY_REX_COLORS[option]},bg=${MY_REX_COLORS[menu]} memo=rextab")
    else
      case $_my_rex_tab_kinds[i] in
        dir)  hl+=("$(( base + off )) $(( base + off + len )) fg=${MY_REX_COLORS[path]},bold memo=rextab") ;;
        file) ;;
        *)    # dim the "-- description" part of options
              local -i d=${line[(i) -- ]}
              (( d <= len )) && hl+=("$(( base + off + d - 1 )) $(( base + off + len )) fg=${MY_REX_COLORS[dim]} memo=rextab") ;;
      esac
    fi
    (( off += len ))
  done

  line="  $sel/$n"
  (( n > rows )) && line+="  ↑↓"
  line+="  ⏎ pick · esc close"
  text+=$'\n'$line
  hl+=("$(( base + off + 1 )) $(( base + off + 1 + $#line )) fg=${MY_REX_COLORS[dim]} memo=rextab")

  POSTDISPLAY=$text
  region_highlight=("${(@)region_highlight:#*memo=rextab}" "${hl[@]}")
}

_my_rex_tab_close() {
  _my_rex_tab_open=0
  POSTDISPLAY=
  region_highlight=("${(@)region_highlight:#*memo=rextab}")
}

my-rex-tab() {
  # Globs and parameters: let zsh expand them as usual.
  if [[ ${LBUFFER##*[[:space:]]} == *[\*\?\$\[]* ]]; then
    zle expand-or-complete
    return
  fi

  _my_rex_tab_collect
  local -i n=$#_my_rex_tab_words
  if (( n == 0 )); then
    zle .complete-word          # zsh shows its "no matches" message
    return
  elif (( n == 1 )); then
    _my_rex_tab_insert 1
    return
  fi

  local -i sel=1 top=1 rows
  local key rest
  _my_rex_tab_open=1
  POSTDISPLAY=
  while true; do
    n=$#_my_rex_tab_words
    (( n == 0 )) && break
    rows=$(( MY_REX_TAB_ROWS < LINES - 4 ? MY_REX_TAB_ROWS : LINES - 4 ))
    (( rows < 3 )) && rows=3
    (( sel > n )) && sel=n
    (( sel < 1 )) && sel=1
    (( sel < top )) && top=sel
    (( sel >= top + rows )) && top=$(( sel - rows + 1 ))
    _my_rex_tab_render $sel $top $rows
    zle -R
    read -k 1 key || break
    case $key in
      $'\t') (( sel = sel % n + 1 )) ;;
      $'\r'|$'\n')
        _my_rex_tab_close
        _my_rex_tab_insert $sel
        return ;;
      $'\x07') break ;;
      $'\x7f'|$'\b')
        [[ -z $LBUFFER || $LBUFFER == *[[:space:]] ]] && break
        LBUFFER=${LBUFFER%?}
        _my_rex_tab_collect; sel=1 top=1 ;;
      $'\e')
        rest=
        read -t 0.03 -k 2 rest
        case $rest in
          '[A'|'OA') (( sel = (sel + n - 2) % n + 1 )) ;;
          '[B'|'OB') (( sel = sel % n + 1 )) ;;
          '[Z')      (( sel = (sel + n - 2) % n + 1 )) ;;
          '[C'|'OC')
            _my_rex_tab_close
            _my_rex_tab_insert $sel
            return ;;
          *) break ;;
        esac ;;
      [[:print:]])
        LBUFFER+=$key
        _my_rex_tab_collect; sel=1 top=1
        if (( $#_my_rex_tab_words == 0 )); then break; fi
        if [[ $key == ' ' ]]; then break; fi ;;
      *) break ;;
    esac
  done
  _my_rex_tab_close
  zle -R
}
zle -N my-rex-tab
bindkey '^I' my-rex-tab
