--- Terminal helpers on top of Snacks.terminal (toggleterm-style open/toggle/send/pick).
local M = {}

local positions = { float = "float", vertical = "right", horizontal = "bottom", tab = "float" }

--- Translate toggleterm-style opts into snacks.terminal opts.
---@param opts? {direction?: string, size?: number, count?: integer, cwd?: string, win?: table}
---@return snacks.terminal.Opts
function M._snacks_opts(opts)
  opts = opts or {}
  local position = positions[opts.direction or "float"] or "float"
  local win = vim.tbl_extend("force", { position = position }, opts.win or {})
  if opts.size and position ~= "float" then
    if position == "right" then
      win.width = opts.size
    else
      win.height = opts.size
    end
  end
  return { win = win, count = opts.count, cwd = opts.cwd, interactive = true }
end

---@param cmd? string|string[]
---@param opts? table
function M.open(cmd, opts) return Snacks.terminal.open(cmd, M._snacks_opts(opts)) end

---@param cmd? string|string[]
---@param opts? table
function M.toggle(cmd, opts) return Snacks.terminal.toggle(cmd, M._snacks_opts(opts)) end

--- Find a terminal buffer by snacks id (count). Falls back to the most recent terminal.
---@param count? integer
---@return integer? buf
function M._find_buf(count)
  local best
  for _, t in ipairs(Snacks.terminal.list()) do
    local info = vim.b[t.buf].snacks_terminal or {}
    if count == nil or info.id == count then best = t.buf end
  end
  return best
end

--- Send text to a terminal (by count/id). Appends "\r" if missing.
---@param text string
---@param count? integer
---@return boolean sent
function M.send(text, count)
  local buf = M._find_buf(count)
  if not buf then
    vim.notify("No terminal" .. (count and (" #" .. count) or "") .. " found", vim.log.levels.WARN)
    return false
  end
  if not text:match "\r$" then text = text .. "\r" end
  vim.api.nvim_chan_send(vim.bo[buf].channel, text)
  return true
end

--- Picker over open terminals.
function M.pick()
  local terms = Snacks.terminal.list()
  if #terms == 0 then return vim.notify("No open terminals", vim.log.levels.INFO) end
  vim.ui.select(terms, {
    prompt = "Terminals",
    format_item = function(t)
      local info = vim.b[t.buf].snacks_terminal or {}
      local cmd = type(info.cmd) == "table" and table.concat(info.cmd, " ") or (info.cmd or vim.o.shell)
      return ("#%s  %s  (%s)"):format(info.id or "?", cmd, info.cwd or "")
    end,
  }, function(t)
    if t then t:show():focus() end
  end)
end

--- For TUIs that use <Esc> themselves (lazygit, AI CLIs): a single <Esc> goes to the program,
--- <Esc><Esc> (within `ms`) enters normal mode. A single <Esc> is sent after `ms`, so a double tap
--- never reaches the program (e.g. a lone <Esc> interrupts Claude Code). Own timer instead of a
--- `<Esc><Esc>` mapping, which would delay every single <Esc> by 'timeoutlen' (500 ms).
---@param buf integer terminal buffer
---@param ms? integer double-tap window (default 250)
function M.esc_passthrough(buf, ms)
  ms = ms or 250
  local timer
  vim.keymap.set("t", "<Esc>", function()
    if timer then -- second <Esc>: normal mode
      timer:stop()
      timer:close()
      timer = nil
      vim.cmd.stopinsert()
      return
    end
    timer = vim.uv.new_timer()
    timer:start(ms, 0, vim.schedule_wrap(function()
      if not timer then return end
      timer:close()
      timer = nil
      local chan = vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].channel or 0
      if chan > 0 then vim.api.nvim_chan_send(chan, "\27") end
    end))
  end, { buffer = buf, nowait = true, desc = "<Esc> to program, <Esc><Esc> normal mode" })
end

return M
