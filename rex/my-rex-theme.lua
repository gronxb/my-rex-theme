-- my-rex-theme: Rex keys for Warp-like command line selection.
-- Loaded from ~/.config/rex/init.lua with require("my-rex-theme").
--
-- These keys are taken only while zsh is in the foreground. Otherwise the
-- key function returns false and Rex handles the key as if this file didn't
-- bind it: other programs (vim, tode, ...) get it, and Cmd+C copies the
-- mouse selection.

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

local function bind_shell(key, seq, needs_selection)
  rex.bind(key, function(ctx)
    local shell, home = foreground_shell(ctx)
    if not shell then return false end
    if needs_selection and not has_selection(shell, home) then return false end
    rex.block.call(TERMINAL, "write", { block_id = ctx.block_id, data = seq })
    return true
  end)
end

-- Cmd+A selects the command being typed. Cmd+C / Cmd+X copy or cut the
-- command line selection; with none, Rex copies its own (mouse) selection.
bind_shell("cmd+a", "\27[97;9u", false)
bind_shell("cmd+c", "\27[99;9u", true)
bind_shell("cmd+x", "\27[120;9u", true)

-- Shift+Cmd+Left/Right: hand them to the terminal instead of splitting panes.
-- Rex sends them as ESC[1;4D / ESC[1;4C, which zsh/selection.zsh binds to
-- word selection. (Cmd+D still splits.)
rex.unbind("shift+cmd+left")
rex.unbind("shift+cmd+right")
