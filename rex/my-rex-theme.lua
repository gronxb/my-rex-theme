-- my-rex-theme: Warp-like command line selection keys for Rex.
-- Loaded from ~/.config/rex/init.lua with require("my-rex-theme").
--
-- While zsh is the foreground program of the focused pane, these keys are
-- sent to it as escape sequences that zsh/rex-theme.zsh binds to selection
-- widgets. In any other program (vim, ssh, claude, ...) they keep doing what
-- Rex does by default.

local TERMINAL = "com.superlogical.terminal"
local SHELLS = { zsh = true }

local function shell_in_foreground(block_id)
  local ok, p = pcall(rex.block.call, TERMINAL, "process", { block_id = block_id })
  if not ok or type(p) ~= "table" or not p.foreground then return false end
  return SHELLS[p.foreground.name] == true
end

local function bind_shell_key(key, seq, fallback)
  rex.bind(key, function(ctx)
    if ctx.block_id and shell_in_foreground(ctx.block_id) then
      rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = seq })
      return true
    end
    if fallback then
      rex.client.perform{ action = fallback }
      return true
    end
    return false
  end)
end

local ESC = "\27"
bind_shell_key("cmd+a",           ESC .. "[97;9u", "pane.select_all")
bind_shell_key("shift+cmd+left",  ESC .. "[1;10D", "pane.split.left")
bind_shell_key("shift+cmd+right", ESC .. "[1;10C", "pane.split.right")
