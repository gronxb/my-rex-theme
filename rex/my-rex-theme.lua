-- my-rex-theme: Rex keys for Warp-like command line selection.
-- Loaded from ~/.config/rex/init.lua with require("my-rex-theme").
--
-- Cmd+A/C/X are taken only while zsh is in the foreground. In any other
-- program (vim, tode, ...) the key function returns false and Rex sends the
-- key on to that program, as if this file didn't bind it. The zsh work runs
-- in an action, because Rex performs rex.client.queue only after an action.

local TERMINAL = "com.superlogical.terminal"

local function shell_in_foreground(block_id)
  local ok, p = pcall(rex.block.call, TERMINAL, "process", { block_id = block_id })
  if not ok or type(p) ~= "table" or not p.foreground then return false end
  return p.foreground.name == "zsh"
end

local function write(block_id, seq)
  rex.block.call(TERMINAL, "write", { block_id = block_id, data = seq })
end

local function bind_shell_action(key, name, title, run)
  rex.action{ name = name, title = title, category = "my-rex-theme", run = run }
  rex.bind(key, function(ctx)
    if not (ctx.block_id and shell_in_foreground(ctx.block_id)) then return false end
    local _, err = rex.invoke(name)
    if err then rex.log("my-rex-theme: " .. name .. ": " .. tostring(err)) end
    return true
  end)
end

-- Cmd+A: select the command being typed (zsh/selection.zsh binds ESC[97;9u).
bind_shell_action("cmd+a", "my_rex_select_all", "Select Command Line", function(ctx)
  write(ctx.block_id, "\27[97;9u")
end)

-- Cmd+C / Cmd+X: zsh gets ESC[99;9u / ESC[120;9u, which copy or cut the
-- command line selection (zsh/selection.zsh); zsh does nothing when the
-- command line has no selection. Then Rex copies the pane's mouse
-- selection, so a mouse selection wins over the command line one.
local function clipboard(seq)
  return function(ctx)
    write(ctx.block_id, seq)
    rex.sleep(0.05) -- let zsh copy first
    rex.client.queue("pane.copy")
  end
end
bind_shell_action("cmd+c", "my_rex_copy", "Copy Command Line or Pane Selection", clipboard("\27[99;9u"))
bind_shell_action("cmd+x", "my_rex_cut", "Cut Command Line or Copy Pane Selection", clipboard("\27[120;9u"))

-- Shift+Cmd+Left/Right: hand them to the terminal instead of splitting panes.
-- Rex sends them as ESC[1;4D / ESC[1;4C, which zsh/selection.zsh binds to
-- word selection. (Cmd+D still splits.)
rex.unbind("shift+cmd+left")
rex.unbind("shift+cmd+right")
