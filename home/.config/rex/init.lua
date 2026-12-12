-- Rex config, migrated from ~/.tmux.conf (prefix ctrl+a).
-- ~/.config/wezterm/wezterm.lua binds no keys, so nothing comes from it.

-- Reload config (tmux.conf:3)
rex.bind("ctrl+a>r", "client.config.reload")

-- Send the prefix key through to the program (tmux.conf:10)
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- Repeat mode stands in for tmux's `bind -r`: ctrl+a ctrl+r enters, enter or escape leaves
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+a>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/ctrl+a", "pane.send_key", { key = "ctrl+a" })

-- New tab (tmux.conf:32)
rex.bind("ctrl+a>c", "client.tab.new")

-- Splits (tmux.conf:35-36)
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>\\", "pane.split", { direction = "right" })

-- Session picker (tmux.conf:75)
rex.bind("ctrl+a>ctrl+j", "session.switch")

-- Vim-aware pane navigation on ctrl+h/j/k/l (tmux.conf:57-62).
-- When the pane's foreground program is Vim/Neovim (or fzf), the key goes to the program.
-- Otherwise focus moves to the pane in that direction; with no pane that way, the key
-- goes to the program instead, so ctrl+j still adds a line in Claude and ctrl+l still
-- clears a shell.
local TERMINAL = "com.superlogical.terminal"

-- Same programs as the tmux is_vim check: g?(view|l?n?vim?x?|fzf)(diff)?
local function is_vim(block_id)
  local p = rex.block.call(TERMINAL, "process", { block_id = block_id })
  local fg = p and p.foreground
  if not fg or not fg.name then return false end
  local name = fg.name:lower():gsub("diff$", "")
  return name:match("^g?l?n?vim?x?$") ~= nil
    or name:match("^g?view$") ~= nil
    or name:match("^g?fzf$") ~= nil
end

local function focused_block()
  local view = rex.session.view{}
  if not view or not view.windows then return nil end
  for _, w in ipairs(view.windows) do
    if w.window_id == view.active_window_id then return w.focused_block_id end
  end
  return nil
end

rex.action{
  name  = "navigate",
  title = "Navigate Pane (Vim-aware)",
  description = "Focus the pane in a direction, or pass the key to Vim or to the program at the edge.",
  args  = { direction = "string", key = "string" },
  run   = function(ctx, args)
    if ctx.block_id and is_vim(ctx.block_id) then
      rex.client.queue("pane.send_key", { key = args.key })
      return
    end
    local before = focused_block()
    local _, err = rex.session.focus_direction{ direction = args.direction, wrap = false }
    if err ~= nil or focused_block() == before then
      rex.client.queue("pane.send_key", { key = args.key })
    end
  end,
}

rex.bind("ctrl+h", "navigate", { direction = "left",  key = "ctrl+h" })
rex.bind("ctrl+j", "navigate", { direction = "down",  key = "ctrl+j" })
rex.bind("ctrl+k", "navigate", { direction = "up",    key = "ctrl+k" })
rex.bind("ctrl+l", "navigate", { direction = "right", key = "ctrl+l" })
