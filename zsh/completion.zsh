# Completion settings. The Tab dropdown itself is in tab.zsh; these styles
# decide which candidates it gets and how zsh's own menu looks when used.

(( $+functions[compdef] )) || { autoload -Uz compinit && compinit -C }
zmodload zsh/complist

setopt AUTO_MENU COMPLETE_IN_WORD ALWAYS_TO_END LIST_PACKED
unsetopt LIST_BEEP

: ${LS_COLORS:='di=1;36:ln=35:so=32:pi=33:ex=1;32:bd=34;46:cd=34;43:su=30;41:sg=30;46:tw=30;42:ow=30;43'}
export LS_COLORS CLICOLOR=1 LSCOLORS="${LSCOLORS:-GxfxcxdxBxegedabagacad}"

() {
  local menu=${MY_REX_COLORS[menu]#\#} r g b
  r=$(( 16#${menu[1,2]} )) g=$(( 16#${menu[3,4]} )) b=$(( 16#${menu[5,6]} ))
  # ma= is the selected entry: bold white on the menu color.
  zstyle ':completion:*:default' list-colors "${(s.:.)LS_COLORS}" "ma=1;38;2;255;255;255;48;2;$r;$g;$b"
}

zstyle ':completion:*' menu select
zstyle ':completion:*' completer _complete _ignored _files   # fall back to files
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' list-dirs-first true
zstyle ':completion:*' group-name ''
zstyle ':completion:*' verbose yes
zstyle ':completion:*:descriptions' format "%F{${MY_REX_COLORS[dim]}}── %d%f"
zstyle ':completion:*:messages'     format "%F{${MY_REX_COLORS[dim]}}── %d%f"
zstyle ':completion:*:warnings'     format "%F{${MY_REX_COLORS[err]}}── no matches%f"
zstyle ':completion:*' select-prompt "%F{${MY_REX_COLORS[dim]}}%m  %p%f"
zstyle ':completion:*' list-prompt   "%F{${MY_REX_COLORS[dim]}}%l  %p%f"
zstyle ':completion:*' squeeze-slashes true
zstyle ':completion:*' special-dirs false

bindkey -M menuselect '^[[Z' reverse-menu-complete   # Shift+Tab
bindkey -M menuselect '^G'   send-break             # cancel
