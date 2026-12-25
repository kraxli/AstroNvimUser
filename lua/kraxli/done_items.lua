--- Done list items (`- [x] …`, `1. [X] …`) in italic and slightly faded, in markdown / text / org buffers;
--- in org also the whole text of a task with a done keyword (`* DONE …`): the headline (title, priority, tags,
--- links) and its body up to the next headline, except keywords (planning keywords like CLOSED:, drawer /
--- property names, list bullets and checkboxes keep their colours).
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
--- org done headlines: the same colour, `nocombine` so the level face's bold and the colours of priority
--- cookies, tags and links don't show through (user request: grey out all of the text)
M.hl_headline = "KraxliDoneHeadline"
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

--- done keywords of org.nvim's `todo_keywords` setting (fallback while org.nvim has not parsed the buffer)
---@return table<string, true>
function M.config_done_keywords()
  local ok, cfg = pcall(function() return package.loaded["org.config"] and require("org.config").opts.todo_keywords end)
  local specs = ok and cfg or { "TODO | DONE" }
  if type(specs) == "string" then specs = { specs } end
  local out = {}
  for _, spec in ipairs(specs) do
    if type(spec) == "table" then spec = spec.sequence or spec[1] or "" end
    local words = {}
    for w in tostring(spec):gmatch "%S+" do words[#words + 1] = w end
    local bar
    for i, w in ipairs(words) do
      if w == "|" then bar = i end
    end
    for i, w in ipairs(words) do
      if (bar and i > bar) or (not bar and i == #words) then out[(w:gsub("%b()$", ""))] = true end
    end
  end
  return out
end

--- is_done(word) for an org buffer: its own TODO keywords (org.nvim's last parse, with #+TODO lines),
--- else the configured ones
---@param buf integer
---@return fun(word: string): boolean
function M.org_done_lookup(buf)
  local files = package.loaded["org.files"]
  local f = files and files.last_buffer and files.last_buffer(buf)
  local todo = f and f.settings and f.settings.todo
  if todo and todo.get then
    return function(w)
      local k = todo:get(w)
      return k ~= nil and k.done == true
    end
  end
  local set = M.config_done_keywords()
  return function(w) return set[w] == true end
end

--- byte column where the text after the done keyword of an org headline starts (0-based), or nil
---@param line string
---@param is_done fun(word: string): boolean
---@return integer|nil
function M.headline_col(line, is_done)
  local s, e, kw = line:find "^%*+%s+(%S+)"
  if not s or not is_done(kw) then return nil end
  local _, ws = line:find("^%s+", e + 1)
  local col = ws or e
  if col < #line then return col end
end

local PLANNING = { SCHEDULED = true, DEADLINE = true, CLOSED = true, CREATED = true }

--- byte ranges (0-based, end exclusive) of a body line of a done task that get faded: everything but the
--- leading blanks, a leading `:NAME:` (drawer / property name), a list bullet + checkbox and planning keywords
---@param line string
---@return integer[][]
function M.body_ranges(line)
  local start = (line:find "%S" or (#line + 1)) - 1
  if start >= #line then return {} end
  local _, e = line:find("^:[%w_+-]+:%s*", start + 1)
  if not e then _, e = line:find("^[-+*]%s+%[.%]%s*", start + 1) end
  if not e then _, e = line:find("^%d+[.)]%s+%[.%]%s*", start + 1) end
  if not e then _, e = line:find("^[-+*]%s+", start + 1) end
  if not e then _, e = line:find("^%d+[.)]%s+", start + 1) end
  if e then start = e end
  local out, pos = {}, start
  for ks, kw, ke in line:gmatch "()(%u+):%s*()" do
    if ks - 1 >= start and PLANNING[kw] and (ks == 1 or line:sub(ks - 1, ks - 1):match "%s") then
      if ks - 1 > pos then out[#out + 1] = { pos, ks - 1 } end
      pos = ke - 1
    end
  end
  if pos < #line then out[#out + 1] = { pos, #line } end
  -- drop ranges of blanks only
  return vim.tbl_filter(function(r) return line:sub(r[1] + 1, r[2]):match "%S" ~= nil end, out)
end

--- rows (0-based) between `top` and `bot` that belong to the body of a done org task, and done headlines
---@param buf integer
---@param top integer
---@param bot integer
---@param is_done fun(word: string): boolean
---@return table<integer, true> body, table<integer, integer> headlines row -> text column
function M.done_rows(buf, top, bot, is_done)
  local body, heads = {}, {}
  -- state at `top`: the nearest headline at or above it (looked for in chunks of 200 lines)
  local state, r = false, top
  while r >= 0 do
    local from = math.max(0, r - 199)
    local chunk = vim.api.nvim_buf_get_lines(buf, from, r + 1, false)
    local found
    for i = #chunk, 1, -1 do
      if chunk[i]:match "^%*+%s" then
        found = chunk[i]
        break
      end
    end
    if found then
      local kw = found:match "^%*+%s+(%S+)"
      state = kw ~= nil and is_done(kw)
      break
    end
    r = from - 1
  end
  local lines = vim.api.nvim_buf_get_lines(buf, top, bot + 1, false)
  for i, line in ipairs(lines) do
    local row = top + i - 1
    if line:match "^%*+%s" then
      local col = M.headline_col(line, is_done)
      local kw = line:match "^%*+%s+(%S+)"
      state = kw ~= nil and is_done(kw)
      if col then heads[row] = col end
    elseif state then
      body[row] = true
    end
  end
  return body, heads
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
  vim.api.nvim_set_hl(0, M.hl_headline, { fg = fg, italic = true, nocombine = true })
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
  -- org window being drawn: rows of done tasks (computed once per window redraw for its visible rows)
  local body, heads = {}, {}
  vim.api.nvim_set_decoration_provider(M.ns, {
    on_win = function(_, _, buf, top, bot)
      local ft = vim.bo[buf].filetype
      body, heads = {}, {}
      if ft == "org" then body, heads = M.done_rows(buf, top, bot, M.org_done_lookup(buf)) end
      return M.filetypes[ft] == true
    end,
    on_line = function(_, _, buf, row)
      local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
      if not line then return end
      if body[row] then
        for _, r in ipairs(M.body_ranges(line)) do
          vim.api.nvim_buf_set_extmark(buf, M.ns, row, r[1], {
            end_row = row,
            end_col = r[2],
            hl_group = M.hl_headline,
            priority = M.priority,
            ephemeral = true,
          })
        end
        return
      end
      local hcol = heads[row]
      if hcol then
        vim.api.nvim_buf_set_extmark(buf, M.ns, row, hcol, {
          end_row = row,
          end_col = #line,
          hl_group = M.hl_headline,
          priority = M.priority,
          ephemeral = true,
        })
        return
      end
      local col = M.text_col(line, vim.bo[buf].filetype)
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
