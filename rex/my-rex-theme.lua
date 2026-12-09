-- my-rex-theme: Rex keys for Warp-like command line selection.
-- Loaded from ~/.config/rex/init.lua with require("my-rex-theme").

local TERMINAL = "com.superlogical.terminal"

local function shell_in_foreground(block_id)
  local ok, p = pcall(rex.block.call, TERMINAL, "process", { block_id = block_id })
  if not ok or type(p) ~= "table" or not p.foreground then return false end
  return p.foreground.name == "zsh"
end

-- Ask the Rex app to perform one of its actions. Logs instead of raising, so
-- a refused action doesn't stop the rest of a binding.
local function client_action(name)
  local ok, err = pcall(rex.client.queue, name)
  if not ok then rex.log("my-rex-theme: " .. name .. ": " .. tostring(err)) end
end

-- Cmd+A: select the command being typed while zsh is in the foreground
-- (zsh/selection.zsh binds ESC[97;9u); anywhere else, select the pane.
rex.bind("cmd+a", function(ctx)
  if ctx.block_id and shell_in_foreground(ctx.block_id) then
    rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = "\27[97;9u" })
  else
    client_action("pane.select_all")
  end
  return true
end)

-- Cmd+C / Cmd+X: while zsh is in the foreground it gets ESC[99;9u /
-- ESC[120;9u, which copy or cut the command line selection
-- (zsh/selection.zsh); zsh does nothing when the command line has no
-- selection. Rex then copies its own pane selection (mouse) as usual.
local function bind_clipboard(key, seq)
  rex.bind(key, function(ctx)
    if ctx.block_id and shell_in_foreground(ctx.block_id) then
      rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = seq })
    end
    client_action("pane.copy")
    return true
  end)
end
bind_clipboard("cmd+c", "\27[99;9u")
bind_clipboard("cmd+x", "\27[120;9u")

-- Shift+Cmd+Left/Right: hand them to the terminal instead of splitting panes.
-- Rex sends them as ESC[1;4D / ESC[1;4C, which zsh/selection.zsh binds to
-- word selection. (Cmd+D still splits.)
rex.unbind("shift+cmd+left")
rex.unbind("shift+cmd+right")
