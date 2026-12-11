-- my-rex-theme: Rex keys for Warp-like command line selection.
-- Loaded from ~/.config/rex/init.lua with require("my-rex-theme").
--
-- The keys are bound to actions: Rex performs rex.client.queue only after
-- an action returns, and a key function that returns false sends the key to
-- the terminal instead of to Rex's own Copy. When zsh doesn't take the key,
-- the action has Rex copy the mouse selection (Cmd+C/X) and passes the key
-- on to the program in the foreground (vim, tode, ...).

local TERMINAL = "com.superlogical.terminal"

-- The foreground process of the pane when it is zsh, else nil.
local function foreground_shell(ctx)
  if not ctx.block_id then return nil end
  local ok, p = pcall(rex.block.call, TERMINAL, "process", { block_id = ctx.block_id })
  if not ok or type(p) ~= "table" or not p.foreground then return nil end
  if p.foreground.name ~= "zsh" then return nil end
  return p.foreground, p.home or os.getenv("HOME")
end

-- zsh/selection.zsh keeps this file while its command line has a selection.
local function has_selection(shell, home)
  local f = io.open(home .. "/.cache/my-rex-theme/region-" .. shell.pid, "r")
  if f then f:close() end
  return f ~= nil
end

local function bind_shell(key, name, seq, needs_selection, copies)
  rex.action{
    name = name,
    title = "my-rex-theme " .. key,
    category = "my-rex-theme",
    run = function(ctx)
      local shell, home = foreground_shell(ctx)
      if shell and (not needs_selection or has_selection(shell, home)) then
        rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = seq })
        return
      end
      if copies then rex.client.queue("pane.copy") end
      if not shell then rex.client.queue("pane.send_key", { key = key }) end
    end,
  }
  rex.bind(key, name)
end

-- Cmd+A selects the command being typed. Cmd+C / Cmd+X copy or cut the
-- command line selection; with none, Rex copies its own (mouse) selection.
bind_shell("cmd+a", "my_rex_select_all", "\27[97;9u", false, false)
bind_shell("cmd+c", "my_rex_copy", "\27[99;9u", true, true)
bind_shell("cmd+x", "my_rex_cut", "\27[120;9u", true, true)

-- Shift+Cmd+Left/Right: hand them to the terminal instead of splitting panes.
-- Rex sends them as ESC[1;4D / ESC[1;4C, which zsh/selection.zsh binds to
-- word selection. (Cmd+D still splits.)
rex.unbind("shift+cmd+left")
rex.unbind("shift+cmd+right")
