-- my-rex-theme: Rex keys for Warp-like command line selection.
-- Loaded from ~/.config/rex/init.lua with require("my-rex-theme").

local TERMINAL = "com.superlogical.terminal"

local function shell_in_foreground(block_id)
  local ok, p = pcall(rex.block.call, TERMINAL, "process", { block_id = block_id })
  if not ok or type(p) ~= "table" or not p.foreground then return false end
  return p.foreground.name == "zsh"
end

-- Cmd+A: select the command being typed while zsh is in the foreground
-- (zsh/selection.zsh binds ESC[97;9u); anywhere else, select the pane.
rex.bind("cmd+a", function(ctx)
  if ctx.block_id and shell_in_foreground(ctx.block_id) then
    rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = "\27[97;9u" })
  else
    rex.client.perform{ action = "pane.select_all" }
  end
  return true
end)

-- Shift+Cmd+Left/Right: hand them to the terminal instead of splitting panes.
-- Rex sends them as ESC[1;4D / ESC[1;4C, which zsh/selection.zsh binds to
-- word selection. (Cmd+D still splits.)
rex.unbind("shift+cmd+left")
rex.unbind("shift+cmd+right")
