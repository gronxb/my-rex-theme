# my-rex-theme

Warp-like zsh for the [Rex](https://www.superlogical.com/rex) terminal, written in plain zsh.
It has no third-party plugins, no downloads and no extra binaries: everything is in `zsh/`
and `rex/`, so you can read all of it.

| File | What it does |
| --- | --- |
| `zsh/prompt.zsh` | Prompt: path, git branch and status, `took 3s` for slow commands, `❯` on its own line (red after a failure) |
| `zsh/tab.zsh` | Tab dropdown: highlighted list under the prompt, narrows as you type |
| `zsh/suggest.zsh` | Ghost-text suggestions from history |
| `zsh/highlight.zsh` | Syntax highlighting: commands, unknown commands, keywords, options, strings, variables, paths, comments |
| `zsh/selection.zsh` | Select text on the command line |
| `zsh/completion.zsh` | Completion settings (case-insensitive, files as fallback, colors) |
| `rex/my-rex-theme.lua` | Rex keys for selection |

## Keys

**Tab dropdown**

| Key | Action |
| --- | --- |
| Tab | Open the dropdown (with one candidate, insert it) |
| Tab / ↓, Shift+Tab / ↑ | Move |
| Typing / Backspace | Narrow / widen the list |
| Enter / → | Insert the highlighted candidate |
| Esc / Ctrl-G | Close |

**Suggestions**: → or End accepts the whole suggestion, Opt+→ accepts the next word.

**Selection**

| Key | Action |
| --- | --- |
| Cmd+A | Select the whole command being typed |
| Shift+Cmd+← / → | Extend the selection by a word (words split on space and `-`) |
| Shift+← / → | Extend the selection by a character |
| Cmd+C | Copy the selection (it stays selected) |
| Cmd+X | Cut the selection |
| Typing / Paste | Replace the selection |
| Backspace / Delete | Delete the selection |
| Opt+Backspace, Ctrl-W / U / K | Delete only the selection (when there is one) |
| ← / → | Clear the selection, moving to its start / end |

Cmd+A / Cmd+C / Cmd+X act on the command line only while zsh is in the foreground. In other
programs (vim, tode, ...) they are passed on to the program. When the command line has no selection, Cmd+C copies
what you selected with the mouse, as usual. (zsh keeps `~/.cache/my-rex-theme/region-<pid>` while
the command line has a selection; that is how Rex knows.) zsh copies with `pbcopy` (`wl-copy` or `xclip` on Linux).
Shift+Cmd+←/→ no longer split panes (Cmd+D still does); Rex passes them to the terminal.

**History**: ↑/↓ search history by what's typed, Ctrl-R searches incrementally.

## Install

```sh
git clone https://github.com/gronxb/my-rex-theme ~/workspace/my-rex-theme
~/workspace/my-rex-theme/install.sh
```

`install.sh` adds a `source .../zsh/rex-theme.zsh` block to `~/.zshrc` (backup in
`~/.zshrc.bak.my-rex-theme`), links `rex/my-rex-theme.lua` into `~/.config/rex/`, adds
`require("my-rex-theme")` to `init.lua`, and reloads Rex.

## Customize

Set these before the `source` line:

```zsh
typeset -gA MY_REX_COLORS
MY_REX_COLORS[command]='#98c379'   # path branch status dim ok err command unknown
                                   # keyword option string variable selection menu
MY_REX_WORD_DELIMS=' -/'           # word separators for Shift+Cmd+←/→ (default: space and -)
MY_REX_TAB_ROWS=12                 # dropdown height (default 10)
```

## Safety

- Highlighting never runs or globs what you type. It only looks names up in zsh's tables
  and tests whether paths exist. Tab candidates come from zsh's own completion functions.
- The prompt doesn't use `PROMPT_SUBST`, and it escapes git output, so a branch named like
  `$(cmd)` can't run anything.
- Rex's Lua writes three fixed escape sequences to the pane, and only when zsh is in the
  foreground.
