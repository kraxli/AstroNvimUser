--- Note helpers for the telekasten-style workflow on top of obsidian.nvim / snacks.
--- (telekasten functions obsidian.nvim has no equivalent for: weekly notes, toggle_todo,
--- yank_notelink, find_friends, image links/browsing, calendar integration, panel.)
local M = {}

M.extension = ".md"
M.uuid_type = "%Y%m%d" -- telekasten uuid_type
M.uuid_sep = "-" -- telekasten uuid_sep
M.image_subdir = "img" -- telekasten image_subdir

--- Notes home (telekasten `home` = vim.g.dirPkd).
---@return string
function M.home() return vim.fs.normalize(vim.fn.expand(vim.g.dirPkd or ".")) end

---@param sub string
---@return string
function M.dir(sub) return M.home() .. "/" .. sub end

--- New-note id/filename: telekasten new_note_filename = "uuid-title" ("20261129-my title").
---@param title string|?
---@return string
function M.note_id(title)
  local uuid = os.date(M.uuid_type) --[[@as string]]
  if title == nil or vim.trim(title) == "" then return uuid end
  return uuid .. M.uuid_sep .. vim.trim(title)
end

--- Link style like telekasten: plain [[path]] (no alias label), anchors kept.
---@param opts { path?: string|table, anchor?: string|table, block?: string|table, label?: string }
---@return string
function M.link_style(opts)
  local anchor = ""
  if type(opts.anchor) == "table" then
    anchor = opts.anchor.anchor or ""
  elseif type(opts.anchor) == "string" then
    anchor = opts.anchor
  elseif type(opts.block) == "table" then
    anchor = "#" .. opts.block.id
  elseif type(opts.block) == "string" then
    anchor = opts.block
  end
  local stem = tostring(opts.path or ""):gsub("%.md$", "")
  return ("[[%s%s]]"):format(stem, anchor)
end

--- Path of `target` relative to directory `from_dir` ("../img/x.png").
---@param target string
---@param from_dir string
---@return string
function M.relpath(target, from_dir)
  target, from_dir = vim.fs.normalize(target), vim.fs.normalize(from_dir)
  local t, f = vim.split(target, "/", { plain = true }), vim.split(from_dir, "/", { plain = true })
  local i = 1
  while i <= #t and i <= #f and t[i] == f[i] do
    i = i + 1
  end
  local parts = {}
  for _ = i, #f do
    table.insert(parts, "..")
  end
  for j = i, #t do
    table.insert(parts, t[j])
  end
  return table.concat(parts, "/")
end

--- telekasten image_link_style = "markdown": ![](<path relative to the current note>)
---@param path string|table
---@return string
function M.img_text_func(path)
  local note_dir = vim.fn.expand "%:p:h"
  return ("![](%s)"):format(M.relpath(tostring(path), note_dir ~= "" and note_dir or M.home()))
end

--- telekasten pasted image name
---@return string
function M.img_name() return "pasted_img_" .. os.date "%Y%m%d%H%M%S" end

--- ISO week id like telekasten ("%Y-W%V", incl. its January/W52 rollover tweak).
---@param time integer|?
---@return string
function M.week_id(time)
  time = time or os.time()
  local week, month, year = tonumber(os.date("%V", time)), tonumber(os.date("%m", time)), tonumber(os.date("%Y", time))
  if week == 52 and month == 1 then return ("%d-W52"):format(year - 1) end
  return os.date("%Y-W%V", time) --[[@as string]]
end

--- weekly note path (telekasten weeklies = home/weekly)
---@param time integer|?
---@return string
function M.weekly_path(time) return M.dir "weekly" .. "/" .. M.week_id(time) .. M.extension end

--- daily note path (telekasten dailies = home/daily, "%Y-%m-%d")
---@param time integer
---@return string
function M.daily_path(time) return M.dir "daily" .. "/" .. os.date("%Y-%m-%d", time) .. M.extension end

--- Open (create empty, like telekasten without template_new_weekly) this week's note.
function M.goto_thisweek()
  local path = M.weekly_path()
  if vim.fn.filereadable(path) == 0 then
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.fn.writefile({}, path)
  end
  vim.cmd.edit(vim.fn.fnameescape(path))
end

--- telekasten toggle_todo: "- x" -> "- [ ] x" -> "- [x] x" -> "- x"; other text -> "- [ ] text".
---@param opts { v?: boolean, i?: boolean }|?
function M.toggle_todo(opts)
  opts = opts or {}
  local startline = vim.api.nvim_buf_get_mark(0, "<")[1]
  local endline = vim.api.nvim_buf_get_mark(0, ">")[1]
  local cursor = vim.api.nvim_win_get_cursor(0)[1]
  if startline <= 0 or endline <= 0 or opts.v ~= true then
    startline, endline = cursor, cursor
  end
  for lnum = startline, endline do
    local line = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1]
    local stripped = vim.trim(line)
    local rep
    if vim.startswith(stripped, "- ") and not vim.startswith(stripped, "- [") then
      rep = line:gsub("%- ", "- [ ] ", 1)
    elseif vim.startswith(stripped, "- [ ]") then
      rep = line:gsub("%- %[ %]", "- [x]", 1)
    elseif vim.startswith(stripped, "- [x]") then
      rep = line:gsub("%- %[x%]", "-", 1)
    else
      rep = line:gsub("(%S)", "- [ ] %1", 1)
    end
    vim.api.nvim_buf_set_lines(0, lnum - 1, lnum, false, { rep })
  end
  if opts.i then vim.api.nvim_feedkeys("A", "m", false) end
end

--- [[link]] of the current note (telekasten yank_notelink; subdirs_in_links = true)
---@return string
function M.current_link()
  local file = vim.fs.normalize(vim.fn.expand "%:p")
  local home = M.home()
  local rel = vim.startswith(file, home .. "/") and file:sub(#home + 2) or vim.fn.fnamemodify(file, ":t")
  return "[[" .. rel:gsub("%.md$", "") .. "]]"
end

function M.yank_notelink()
  local link = M.current_link()
  vim.fn.setreg('"', link)
  vim.notify("yanked " .. link)
end

--- link target under the cursor ("[[foo|alias]]" -> "foo")
---@return string|?
function M.link_under_cursor()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  for s, inner, e in line:gmatch "()%[%[(.-)%]%]()" do
    if col >= s and col < e then return (inner:gsub("[|#].*$", "")) end
  end
end

--- notes linking to the link under the cursor (telekasten find_friends)
function M.find_friends()
  local title = M.link_under_cursor()
  if not title then return vim.notify("No [[link]] under cursor", vim.log.levels.WARN) end
  local escaped = title:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?|\\{}])", "\\%1")
  Snacks.picker.grep {
    title = "Notes referencing `" .. title .. "`",
    cwd = M.home(),
    search = "\\[\\[" .. escaped .. "([#|].+)?\\]\\]",
    regex = true,
    live = false,
  }
end

--- pick an image and insert a markdown image link (telekasten insert_img_link)
function M.insert_img_link()
  local dir = M.dir(M.image_subdir)
  Snacks.picker.files {
    title = "Insert image link",
    cwd = dir,
    confirm = function(picker, item)
      picker:close()
      if item then vim.api.nvim_put({ M.img_text_func(dir .. "/" .. item.file) }, "", true, true) end
    end,
  }
end

--- browse images (telekasten browse_media)
function M.browse_media() Snacks.picker.files { title = "Media", cwd = M.dir(M.image_subdir) } end

--- preview the image under the cursor (telekasten preview_img)
function M.preview_img() Snacks.image.hover() end

--- daily / weekly note pickers (telekasten find_daily_notes / find_weekly_notes)
function M.find_daily()
  require("obsidian.picker").find_notes {
    prompt_title = "Find daily notes",
    dir = require("obsidian.path").new(M.dir "daily"),
  }
end
function M.find_weekly()
  require("obsidian.picker").find_notes {
    prompt_title = "Find weekly notes",
    dir = require("obsidian.path").new(M.dir "weekly"),
  }
end

--- calendar-vim hooks (telekasten plug_into_calendar) -------------------------
--- open (create) the daily note for the selected calendar day
function M.calendar_action(day, month, year)
  local time = os.time { year = tonumber(year), month = tonumber(month), day = tonumber(day), hour = 12 }
  if vim.bo.filetype == "calendar" then vim.cmd "wincmd w" end -- don't overwrite the calendar window
  local ok, daily = pcall(require, "obsidian.daily")
  if ok and rawget(_G, "Obsidian") then
    local note = daily.daily { date = time }
    if not note:exists() then note:write() end
    note:open()
  else
    vim.cmd.edit(vim.fn.fnameescape(M.daily_path(time)))
  end
end

--- mark calendar days that have a daily note
function M.calendar_sign(day, month, year)
  local time = os.time { year = tonumber(year), month = tonumber(month), day = tonumber(day), hour = 12 }
  return vim.fn.filereadable(M.daily_path(time)) == 1 and 1 or 0
end

function M.setup_calendar()
  vim.g.calendar_monday = 1 -- telekasten calendar_opts
  vim.g.calendar_weeknm = 4
  vim.g.calendar_mark = "left-fit"
  vim.g.calendar_keys = {
    goto_next_month = "<C-Right>",
    goto_prev_month = "<C-Left>",
    goto_next_year = "C-Down",
    goto_prev_year = "<C-Up>",
    goto_today = "t",
  }
  -- calendar-vim runs `call {g:calendar_action}(day, month, year, week, dir)` and
  -- `let sign = {g:calendar_sign}(day, month, year)`: both call the Lua functions above via v:lua
  vim.g.calendar_action = "v:lua.require'kraxli.notes'.calendar_action"
  vim.g.calendar_sign = "v:lua.require'kraxli.notes'.calendar_sign"
end

--- telekasten panel: pick a notes command
---@param items { [1]: string, [2]: function }[]
function M.panel(items)
  vim.ui.select(items, {
    prompt = "Notes",
    format_item = function(i) return i[1] end,
  }, function(choice)
    if choice then choice[2]() end
  end)
end

return M
