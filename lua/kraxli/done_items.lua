--- Done list items (`- [x] …`, `1. [X] …`) in italic and slightly faded, in markdown / text / org buffers.
--- A decoration provider (no plugin): only visible lines are looked at, nothing is stored in the buffer.
--- The checkbox itself keeps its colour; the text after it gets `KraxliDoneItem`, which only sets the fg and
--- italic, so bold / links / spelling keep their other attributes.
local M = {}

M.filetypes = { markdown = true, text = true, org = true }
--- share of the Normal fg in the faded colour (rest: Normal bg); 1 = not faded
M.fg_share = 0.6
--- the same for background=light (a bit darker there: user request)
M.fg_share_light = 0.75
M.hl = "KraxliDoneItem"
M.ns = vim.api.nvim_create_namespace "kraxli_done_items"
--- above treesitter (100) and org.nvim's own highlights (≤ 200)
M.priority = 250

--- byte column where the text of a done item starts (0-based), or nil
---@param line string
---@param ft string
---@return integer|nil
function M.text_col(line, ft)
  local _, e = line:find "^%s*[-+*]%s+%[[xX]%]%s*"
  if e and ft == "org" and line:match "^%*" then e = nil end -- `* [x]` at column 0 is an org headline
  if not e then
    _, e = line:find "^%s*%d+[.)]%s+%[[xX]%]%s*"
  end
  if e and e < #line then return e end
end

---@param a integer
---@param b integer
---@param share number share of a
local function blend(a, b, share)
  local out = 0
  for shift = 16, 0, -8 do
    local ca, cb = bit.band(bit.rshift(a, shift), 0xff), bit.band(bit.rshift(b, shift), 0xff)
    out = out + bit.lshift(math.floor(ca * share + cb * (1 - share) + 0.5), shift)
  end
  return out
end

function M.set_hl()
  local n = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  local fg
  if n.fg and n.bg then
    fg = blend(n.fg, n.bg, vim.o.background == "light" and M.fg_share_light or M.fg_share)
  else -- transparent / unset Normal: Comment's colour
    fg = vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg
  end
  vim.api.nvim_set_hl(0, M.hl, { fg = fg, italic = true })
end

function M.setup()
  M.set_hl()
  vim.api.nvim_create_autocmd({ "ColorScheme", "OptionSet" }, {
    group = vim.api.nvim_create_augroup("kraxli_done_items", { clear = true }),
    desc = "Recompute the done-item highlight",
    callback = function(ev)
      if ev.event == "ColorScheme" or ev.match == "background" then M.set_hl() end
    end,
  })
  vim.api.nvim_set_decoration_provider(M.ns, {
    on_win = function(_, _, buf) return M.filetypes[vim.bo[buf].filetype] == true end,
    on_line = function(_, _, buf, row)
      local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
      local col = line and M.text_col(line, vim.bo[buf].filetype)
      if col then
        vim.api.nvim_buf_set_extmark(buf, M.ns, row, col, {
          end_row = row,
          end_col = #line,
          hl_group = M.hl,
          priority = M.priority,
          ephemeral = true,
        })
      end
    end,
  })
end

return M
