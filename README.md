# my-rex-theme

Warp-like zsh setup for the [Rex](https://www.superlogical.com/rex) terminal, all in one package.

- **Prompt**: [starship](https://starship.rs), path + git branch/status, input on its own line
- **Ghost-text suggestions**: [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) (→ to accept)
- **Syntax highlighting**: [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- **History**: shared, deduped, Up/Down searches by what's already typed
- **Completion**: arrow-key menu, case-insensitive
- **fzf**: Ctrl-R history search, Ctrl-T file search
- **Command line selection** (Rex keys + zsh widgets):

| Key | Action |
| --- | --- |
| Cmd+A | Select the whole command being typed |
| Shift+Cmd+← / → | Extend the selection by a word (words split on space and `-`) |
| Shift+← / → | Extend the selection by a character |
| Typing / Paste | Replace the selection |
| Backspace / Delete | Delete the selection |

The selection keys apply only while zsh is in the foreground. In other programs, Cmd+A selects
everything in the pane and Shift+Cmd+←/→ split the pane, as Rex does by default.

## Install

```sh
git clone --recursive https://github.com/gronxb/my-rex-theme ~/workspace/my-rex-theme
~/workspace/my-rex-theme/install.sh
```

`install.sh`:

1. Fetches the bundled plugins (`plugins/`, git submodules).
2. Installs `starship` and `fzf` with Homebrew if they're missing.
3. Adds a `source .../zsh/rex-theme.zsh` block to `~/.zshrc` (backup at `~/.zshrc.bak.my-rex-theme`).
4. Links `rex/my-rex-theme.lua` into `~/.config/rex/`, adds `require("my-rex-theme")` to `init.lua`, and reloads Rex.

## Layout

```
zsh/rex-theme.zsh      shell config + selection widgets
rex/my-rex-theme.lua   Rex key bindings
starship.toml          prompt
plugins/               zsh-autosuggestions, zsh-syntax-highlighting
```

## Customize

- Word separators: `MY_REX_WORD_DELIMS=' -/'` before sourcing (default: space and `-`).
- Selection color: `zle_highlight` in `zsh/rex-theme.zsh`.
