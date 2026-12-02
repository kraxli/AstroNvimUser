--- A cursor for the which-key popup (which-key itself has none; it only scrolls).
---   <Down>/<C-j>, <Up>/<C-k>   move the highlighted entry (wraps around)
---   <CR>, <Right>/<C-l>        run the highlighted entry (same as pressing its key: a mapping runs,
---                              a group opens)
---   <Left>/<C-h>               go back one level (like <BS>)
---   <C-Down>/<C-Up>/<C-Right>/<C-Left>  same as the arrows. In visual mode the plain arrows move the
---                              text cursor (the popup opens right after `v`) and, at the top level,
---                              the <C-arrows> extend a blockwise selection (real x-mode mappings in
---                              plugins/astrocore.lua win); use <C-j>/<C-k>/<C-l>/<C-h> there
--- Keys that are real mappings at the current level are not intercepted (exception: with an active
--- selection, the run keys run the selection). If the popup is laid out
--- in several columns (or not drawn yet), <Down>/<Up> fall back to scrolling.
local M = {}

M.ns = vim.api.nvim_create_namespace "kraxli_whichkey_cursor"
M.sel = 0 -- selected entry (0 = none)
M.items = nil -- entries of the popup as last drawn (in display order)
M.node_keys = nil -- keys of the node the selection belongs to

M.aliases = {
  ["<Down>"] = "next",
  ["<C-J>"] = "next",
  ["<NL>"] = "next", -- <C-j> in terminals without the kitty keyboard protocol
  ["<Up>"] = "prev",
  ["<C-K>"] = "prev",
  ["<CR>"] = "run",
  ["<Right>"] = "run",
  ["<C-L>"] = "run",
  ["<Left>"] = "back",
  ["<C-H>"] = "back",
  ["<C-Down>"] = "next",
  ["<C-Up>"] = "prev",
  ["<C-Right>"] = "run",
  ["<C-Left>"] = "back",
}

--- plain arrows: not intercepted in visual / select mode
M.arrows = { ["<Down>"] = true, ["<Up>"] = true, ["<Right>"] = true, ["<Left>"] = true }

--- Next selection index (1-based, wrapping; 0 = nothing selected yet).
---@param sel integer
---@param n integer number of entries
---@param dir "next"|"prev"
---@return integer
function M.move(sel, n, dir)
  if n == 0 then return 0 end
  if dir == "next" then return sel >= n and 1 or sel + 1 end
  return sel <= 1 and n or sel - 1
end

--- Buffer line (1-based) of entry `i` in the popup, or nil when the layout isn't a single column.
---@param lines string[] popup buffer lines
---@param items table[] drawn entries
---@param i integer
---@return integer|nil
function M.line_of(lines, items, i)
  local first
  for l, text in ipairs(lines) do
    if text:find(items[1].desc, 1, true) then
      first = l
      break
    end
  end
  if not first or #lines - first + 1 < #items then return nil end -- not one entry per line
  local line = first + i - 1
  if not (lines[line] or ""):find(items[i].desc, 1, true) then return nil end
  return line
end

--- New topline so that `line` is visible with `so` lines of context.
---@param top integer current topline
---@param line integer selected line
---@param height integer usable window height (rows not covered by the footer)
---@param n integer buffer line count
---@param so integer context lines
---@return integer
function M.topline(top, line, height, n, so)
  so = math.min(so, math.floor((height - 1) / 2))
  if line - so < top then
    top = line - so
  elseif line + so > top + height - 1 then
    top = line + so - height + 1
  end
  return math.max(1, math.min(top, math.max(1, n - height + 1)))
end

--- Highlight the selected entry and keep it visible.
function M.render()
  local View = require "which-key.view"
  local win = View.view
  if not (win and win:valid()) then return end
  vim.api.nvim_buf_clear_namespace(win.buf, M.ns, 0, -1)
  if M.sel == 0 or not M.items or not M.items[M.sel] then return end
  local lines = vim.api.nvim_buf_get_lines(win.buf, 0, -1, false)
  local line = M.line_of(lines, M.items, M.sel)
  if not line then return end
  vim.api.nvim_buf_set_extmark(win.buf, M.ns, line - 1, 0, { line_hl_group = "PmenuSel", priority = 250 })
  -- keep the selection visible (which-key resets the popup to the top on every redraw). The footer
  -- ("close / back / scroll") is a separate window drawn over the popup's last row, so that row doesn't
  -- count as visible; keep one line of context around the selection (like 'scrolloff').
  local footer = View.footer and View.footer:valid() and 1 or 0
  local height = vim.api.nvim_win_get_height(win.win) - footer
  local n = vim.api.nvim_buf_line_count(win.buf)
  vim.api.nvim_win_call(win.win, function() vim.fn.winrestview { topline = M.topline(vim.fn.winsaveview().topline, line, height, n, 1) } end)
  vim.cmd.redraw()
end

--- Decide what to do with a popup key.
---@param key string|nil
---@param state table which-key state
---@param keys { scroll_down: string, scroll_up: string } which-key's normalized Config.keys
---@return "move"|nil action, string|nil key key to hand to which-key
function M.handle(key, state, keys)
  if state.node.keys ~= M.node_keys then -- new level: reset the cursor
    M.sel, M.node_keys = 0, state.node.keys
  end
  local action = key and M.aliases[key]
  if not action then return nil, key end
  local mode = state.mode and state.mode.mode
  if M.arrows[key] and (mode == "x" or mode == "s") then return nil, key end -- visual: move the cursor
  local drawn = M.items and #M.items > 0
  -- an active selection wins for the run keys (e.g. <leader><CR> is also a real mapping)
  if action == "run" and M.sel > 0 and drawn and M.items[M.sel] then return nil, M.items[M.sel].raw_key end
  if state.node:find(key, { expand = true }) then return nil, key end -- real mapping wins
  if action == "back" then return nil, "<BS>" end
  if action == "run" then return nil, key end
  -- next / prev
  if drawn then
    local View = require "which-key.view"
    local lines = View.view and View.view:valid() and vim.api.nvim_buf_get_lines(View.view.buf, 0, -1, false) or {}
    if M.line_of(lines, M.items, 1) then
      M.sel = M.move(M.sel, #M.items, action)
      return "move", nil
    end
  end
  return nil, action == "next" and keys.scroll_down or keys.scroll_up -- fallback: scroll
end

function M.setup()
  local State = require "which-key.state"
  if State._kraxli_nav then return end
  local Config = require "which-key.config"
  local View = require "which-key.view"
  local Layout = require "which-key.layout"

  -- capture the entries exactly as the popup draws them
  local layout_new = Layout.new
  Layout.new = function(opts)
    if opts and opts.rows and (opts.rows[1] == nil or opts.rows[1].raw_key ~= nil) then M.items = opts.rows end
    return layout_new(opts)
  end
  -- re-apply the highlight whenever the popup is redrawn
  -- local view_show = View.show
  -- View.show = function(...)
  --   local ret = view_show(...)
  --   M.render()
  --   return ret
  -- end

  local check = State.check
  State.check = function(state, key)
    local action, k = M.handle(key, state, Config.keys)
    if action == "move" then
      M.render()
      return state.node -- stay at this level (which-key reads the next key)
    end
    return check(state, k)
  end
  State._kraxli_nav = true
end

return M
