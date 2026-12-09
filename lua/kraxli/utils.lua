--- kraxli's helper functions (paths, pandoc, terminals, checkboxes, system opener, …).
local kos = require "kraxli.os"
local M = {}

-- see LazyVim: lua/lazyvim/util/init.lua
M.CREATE_UNDO = vim.api.nvim_replace_termcodes("<c-G>u", true, true, true)
function M.create_undo()
  if vim.api.nvim_get_mode().mode == "i" then vim.api.nvim_feedkeys(M.CREATE_UNDO, "n", false) end
end

-- Clipboard {{{
-- ===

--- Yank buffer's relative path to clipboard
function M.copy_relative_path()
  local path = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":~:.") or ""
  vim.fn.setreg("+", path)
  vim.notify(path, vim.log.levels.INFO, { title = "Relative path" })
end

--- Yank absolute path
--- Copy text (characterwise) to the unnamed register and the system clipboard; short notification.
---@param text string
function M.copy(text)
  vim.fn.setreg('"', text, "v")
  vim.fn.setreg("+", text, "v")
  vim.notify(text, vim.log.levels.INFO, { title = "Copied" })
end

function M.copy_absolute_path()
  local path = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p") or ""
  vim.fn.setreg("+", path)
  vim.notify(path, vim.log.levels.INFO, { title = "Absolute path" })
end

--- Show absolute path
function M.show_absolute_path()
  local path = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p") or ""
  vim.notify(path, vim.log.levels.INFO, { title = "Absolute path" })
end

--- Copy / show directory
---@param quotes? boolean
function M.copy_dir(quotes)
  local path = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p:h") or ""
  vim.fn.setreg("+", quotes and ('"' .. path .. '"') or path)
  vim.notify(path, vim.log.levels.INFO, { title = "Copy dir" })
end

-- }}}

-- Markdown {{{

---@param file_ext string
function M.pandoc2(file_ext)
  local timestamp = os.date "%Y-%m-%d-T%H%M%S"
  local cmd = '!pandoc % -o "%:p:r_' .. timestamp .. "." .. file_ext .. '"'
  vim.cmd(cmd)
end

--- Show backlinks of the current note (obsidian.nvim)
function M.show_backlinks() vim.cmd "Obsidian backlinks" end

-- }}}

-- Terminals (toggleterm → kraxli.term / Snacks.terminal) {{{

---@param args {cmd?: string, direction?: string, size?: number}
---@param count? integer
function M.create_toggle_term(args, count)
  args = args or {}
  local term = require "kraxli.term"
  local opts = { direction = args.direction or "vertical", size = args.size or 80, count = count }
  local cmd = (args.cmd and args.cmd ~= "") and args.cmd or nil
  return term.toggle(cmd, opts)
end

--- Remove empty / whitespace-only lines
---@param lines string[]
---@return string[]
local function remove_empty_lines(lines)
  local trimmed_lines = {}
  for _, line in ipairs(lines) do
    if not line:match "^%s*$" then trimmed_lines[#trimmed_lines + 1] = line end
  end
  return trimmed_lines
end
M._remove_empty_lines = remove_empty_lines

local function is_whitespace(str) return str:match "^%s*$" ~= nil end
M._is_whitespace = is_whitespace

function M.visual_send_by_paste_to_ipython()
  local term_count = 99 -- python terminal count
  local term = require "kraxli.term"
  if vim.bo.filetype == "python" then
    vim.api.nvim_feedkeys('"+y', "v", true)
    term.send("%paste", term_count)
  else
    term.send(table.concat(M.get_visual_lines_tbl(), "\r"), term_count)
  end
end

function M.send_visual_lines_to_ipython_v2()
  local term_count = vim.api.nvim_get_current_buf()
  local esc = vim.api.nvim_replace_termcodes("<esc>", true, false, true)
  vim.api.nvim_feedkeys(esc, "x", false) -- visual markers only update after leaving visual mode

  local start_line = vim.api.nvim_buf_get_mark(0, "<")[1]
  local end_line = vim.api.nvim_buf_get_mark(0, ">")[1]
  local lines = remove_empty_lines(vim.fn.getline(start_line, end_line))

  local indent, cmd = nil, ""
  for _, line in ipairs(lines) do
    if indent == nil and line:find "[^%s]" ~= nil then indent = line:find "[^%s]" end
    if not is_whitespace(line) then cmd = cmd .. line:sub(indent or 1) .. string.char(13) end -- trim indent
  end
  require("kraxli.term").send(cmd, term_count)
end

function M.send_visual_lines_to_ipython()
  local term_count = vim.api.nvim_get_current_buf()
  local current_window = vim.api.nvim_get_current_win()
  local line_start = vim.fn.getpos("'<")[2]
  local line_end = vim.fn.getpos("'>")[2]
  local lines = remove_empty_lines(vim.fn.getline(line_start, line_end))

  local cmd
  if #lines == 1 then
    cmd = lines[1]
  else
    cmd = "%autoindent" .. string.char(10)
    for _, line in ipairs(lines) do
      cmd = cmd .. line .. string.char(10)
    end
    cmd = cmd .. "%autoindent"
  end
  require("kraxli.term").send(cmd, term_count)
  vim.api.nvim_set_current_win(current_window)
end

-- }}}

-- Notifications / toggles {{{

local levels = {
  trace = vim.log.levels.TRACE,
  debug = vim.log.levels.DEBUG,
  info = vim.log.levels.INFO,
  warn = vim.log.levels.WARN,
  error = vim.log.levels.ERROR,
}

---@param msg string
---@param type? string|integer
function M.quick_notification(msg, type)
  local level = levels[type or "info"] or (tonumber(type) or vim.log.levels.INFO)
  vim.notify(msg, level, { timeout = 0 })
end

---@param opt string
---@param on? any
---@param off? any
---@param name? string
function M.vim_opt_toggle(opt, on, off, name)
  if on == nil then on = true end
  if off == nil then off = false end
  if not name then name = opt end
  local is_off = vim.opt[opt]:get() == off
  vim.opt[opt] = is_off and on or off
  M.quick_notification(name .. " " .. (is_off and "Enabled" or "Disabled"))
end

---@param cmd string[]
---@param on_finish? fun()
function M.async_run(cmd, on_finish)
  local lines = { "" }
  local function on_event(_, data, event)
    if (event == "stdout" or event == "stderr") and data then vim.list_extend(lines, data) end
    if event == "exit" then
      vim.fn.setqflist({}, " ", { title = table.concat(cmd, " "), lines = lines, efm = "%f:%l:%c: %t%n %m" })
      if on_finish then on_finish() end
    end
  end
  vim.fn.jobstart(cmd, {
    on_stdout = on_event,
    on_stderr = on_event,
    on_exit = on_event,
    stdout_buffered = true,
    stderr_buffered = true,
  })
end

function M.toggle_qf()
  local qf_exists = false
  for _, win in pairs(vim.fn.getwininfo()) do
    if win["quickfix"] == 1 then
      qf_exists = true
      break
    end
  end
  if qf_exists then
    vim.cmd.cclose()
  elseif not vim.tbl_isempty(vim.fn.getqflist()) then
    vim.cmd.copen()
  end
end

-- }}}

-- OS / opening {{{

---@return "mac"|"unix"|"win"|""
local function getOs()
  if kos.is_mac then return "mac" end
  if kos.is_win then return "win" end
  if kos.is_unix then return "unix" end
  return ""
end
M._get_os = getOs

local openers = { unix = "xdg-open", mac = "open", powershell = "Start-Process", win = "explorer" }

--- Open with the system app; vim.ui.open first, the OS-specific openers as fallback.
---@param target string
local function sys_open(target)
  local ok = pcall(vim.ui.open, target)
  if ok then return end
  local os_key = getOs()
  if os_key == "win" and vim.o.shell:match "powershell" then os_key = "powershell" end
  local app = openers[os_key]
  if not app then return end
  if os_key == "win" or os_key == "powershell" then
    vim.cmd("silent! !" .. app .. " " .. vim.fn.shellescape(target, true))
  else
    vim.fn.jobstart({ app, target }, { detach = true })
  end
end
M._sys_open = sys_open

---@param str string
function M.execute(str) sys_open(str) end

function M.google()
  local keyword = vim.fn.expand "<cword>"
  M.execute("http://www.google.com/search?q=" .. keyword)
end

--- Open file/URL under cursor (or the visual selection) with the system app.
--- Falls back to the current file's directory.
---@param mode? string
function M.sys_app_open(mode)
  mode = mode or vim.api.nvim_get_mode().mode
  local path
  if mode == "v" or mode == "V" or mode == "\22" or mode == "x" then
    path = M.get_visual_selection()
  else
    path = vim.fn.expand "<cfile>"
    if not path:match "^[%a][%w+.-]*://" then path = vim.fn.fnamemodify(path, ":p") end
  end
  local is_web_address = path:match "[a-z]*://[^ >,;()]*" ~= nil
  local is_empty_path = vim.fn.empty(vim.fn.glob(path)) == 1
  if is_empty_path and not is_web_address then path = vim.fn.expand "%:p:h" end
  sys_open(path)
end

--- Open the current file's directory in the system file manager
function M.openExplorer() sys_open(vim.fn.expand "%:p:h") end

--- Clean nvim caches (asks for confirmation first).
--- Asks before deleting anything; the data dir (plugins, mason) is a separate, second question.
function M.cacheClean()
  local confirm = require("kraxli.confirm_popup").confirm
  local rm = function(dir)
    if dir and vim.fn.isdirectory(dir) == 1 then
      for _, f in ipairs(vim.fn.glob(dir .. "/*", true, true)) do
        vim.fn.delete(f, "rf")
      end
    end
  end
  if confirm("Delete Neovim cache (" .. vim.fn.stdpath "cache" .. ")?", "&Yes\n&No", 2, "Warning") ~= 1 then return end
  rm(vim.fn.stdpath "cache" --[[@as string]])
  if kos.is_win then rm(vim.fn.expand "$LOCALAPPDATA/nvim-data/cache") end
  if
    confirm("Also delete the data dir (" .. vim.fn.stdpath "data" .. ": plugins, mason)?", "&Yes\n&No", 2, "Warning")
    == 1
  then
    rm(vim.fn.stdpath "data" --[[@as string]])
  end
end

-- }}}

-- Visual selection {{{

--- Leave visual mode (so '< '> are updated) when currently in a visual mode.
local function update_visual_marks()
  local m = vim.api.nvim_get_mode().mode
  if m == "v" or m == "V" or m == "\22" then vim.cmd "normal! \27" end
end

--- Current visual selection (yanks via register v), trimmed.
---@return string
function M.get_visual_selection()
  vim.cmd 'noau normal! "vy"'
  local selection = string.gsub(vim.fn.getreg "v", "^%s*(.-)%s*$", "%1")
  return selection
end

--- Visual selection text respecting start/end columns, first/last line trimmed.
---@return string
function M.get_visual_range()
  update_visual_marks()
  local _, line_start, col_start = unpack(vim.fn.getpos "'<")
  local _, line_end, col_end = unpack(vim.fn.getpos "'>")
  local selection = vim.fn.getline(line_start, line_end)
  if #selection == 0 then return "" end
  if #selection == 1 then
    selection[1] = selection[1]:sub(col_start, col_end)
  else
    selection[1] = selection[1]:sub(col_start)
    selection[#selection] = selection[#selection]:sub(1, col_end)
  end
  selection[1] = selection[1]:gsub("^%s*(.-)%s*$", "%1")
  selection[#selection] = selection[#selection]:gsub("^%s*(.-)%s*$", "%1")
  return table.concat(selection, "\n")
end

---@return string[]
function M.get_visual_lines_tbl()
  update_visual_marks()
  local line_start = vim.fn.getpos("'<")[2]
  local line_end = vim.fn.getpos("'>")[2]
  return vim.fn.getline(line_start, line_end)
end

--- Full lines of the visual selection
---@return string
function M.get_visual_lines()
  local selection = M.get_visual_lines_tbl()
  if #selection == 0 then return "" end
  return table.concat(selection, "\n")
end

-- }}}

-- Misc {{{

---@param str string
---@return string
function M.rm_trailing_spaces(str)
  local s = string.gsub(str, "[ \t]+%f[\r\n%z]", "")
  return s
end

---@param key string
---@return fun()
function M.better_search(key)
  return function()
    local searched, error =
      pcall(vim.cmd.normal, { args = { (vim.v.count > 0 and vim.v.count or "") .. key }, bang = true })
    if not searched and type(error) == "string" then vim.notify(error, vim.log.levels.ERROR) end
  end
end

--- Insert a list bullet at the first non-blank of the current line.
---@param bullet_type? string
function M.insert_list_bullet(bullet_type)
  local bullet = (bullet_type or "-") .. " "
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  local first = (line:find "%S" or (#line + 1)) - 1
  vim.api.nvim_buf_set_text(0, row - 1, first, row - 1, first, { bullet })
  vim.api.nvim_win_set_cursor(0, { row, col + 2 })
end

---@param callback fun()
---@param offset? integer
function M.reset_cursor_pos(callback, offset, ...)
  offset = offset or 2
  local _, cursor_line, cursor_col = unpack(vim.fn.getcurpos())
  callback()
  vim.fn.setpos(".", { 0, cursor_line, cursor_col + offset, 0 })
end

-- }}}

-- Checkboxes {{{

--- list item prefix of `line` ("  - ", "* ", "1. ", "2) ", …), or the bare bullet of an item without text
---@param line string
---@return string? prefix, boolean? bare
local function list_prefix(line)
  local prefix = line:match "^%s*[-*+]%s+" or line:match "^%s*%d+[.)]%s+"
  if prefix then return prefix end
  if line:match "^%s*[-*+]$" or line:match "^%s*%d+[.)]$" then return line, true end
end

--- write `new` over line `lnum` (was `line`), keeping the cursor in place in the text after `prefix`
local function set_item(lnum, line, new, prefix)
  local row, col = unpack(vim.api.nvim_win_get_cursor(0)) -- before setline, which may clamp it
  vim.fn.setline(lnum, new)
  if lnum == row then
    if col >= #prefix then col = math.max(#prefix, col + #new - #line) end
    vim.api.nvim_win_set_cursor(0, { row, math.min(col, math.max(#new - 1, 0)) })
  end
end

--- cycle list item / checkbox of line `lnum` (default: cursor line) `count` times (default 1):
--- `x` -> `- x` -> `- [ ] x` -> `- [x] x` -> `x` (bullets - * + and numbered lists; a plain line gets
--- `- `, a done item loses bullet and checkbox; indentation is kept). Other states (`[.]`, `[/]`, `[>]`,
--- …) -> `[x]`. Markdown headings are left alone, blank lines too when `skip_blank` (ranges). The cursor
--- keeps its place in the text.
---@param lnum? integer
---@param count? integer
---@param skip_blank? boolean
function M.toggle_checkbox(lnum, count, skip_blank)
  lnum = lnum or vim.fn.line "."
  for _ = 1, math.max(count or 1, 1) do
    local line = vim.fn.getline(lnum)
    local prefix, bare = list_prefix(line)
    local new
    if not prefix then
      if line:match "^%s*#+%s" or line:match "^%s*#+$" then return end -- heading
      if skip_blank and not line:match "%S" then return end
      prefix = line:match "^%s*" -- plain line -> list item
      new = prefix .. "- " .. line:sub(#prefix + 1)
    elseif bare then
      new = prefix .. " [ ] "
      prefix = new:sub(1, #prefix + 1)
    else
      local rest = line:sub(#prefix + 1)
      local state, text = rest:match "^%[(.)%]%s?(.*)$"
      if not state then
        new = prefix .. "[ ] " .. rest
      elseif state == "x" or state == "X" then
        local indent = prefix:match "^%s*" -- done -> plain line (no list)
        new, prefix = indent .. text, indent
      else
        new = prefix .. "[x] " .. text
      end
    end
    set_item(lnum, line, new, prefix)
  end
end

--- toggle the checkboxes of the lines `line1`..`line2`, each `count` times (default 1)
---@param line1 integer
---@param line2 integer
---@param count? integer
function M.toggle_checkbox_range(line1, line2, count)
  for lnum = math.min(line1, line2), math.max(line1, line2) do
    M.toggle_checkbox(lnum, count, true)
  end
end

--- visual mode: toggle the checkboxes of the selected lines (`count` times) and leave visual mode
---@param count? integer
function M.toggle_checkbox_visual(count)
  local line1, line2 = vim.fn.line "v", vim.fn.line "."
  vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
  M.toggle_checkbox_range(line1, line2, count)
end

--- mark list item `lnum` (default: cursor line) as done: `- x` / `- [ ] x` / `- [.] x` -> `- [x] x`
---@param lnum? integer
function M.mark_done(lnum)
  lnum = lnum or vim.fn.line "."
  local line = vim.fn.getline(lnum)
  local prefix, bare = list_prefix(line)
  if not prefix then return end
  local new
  if bare then
    new = prefix .. " [x] "
    prefix = new:sub(1, #prefix + 1)
  else
    local rest = line:sub(#prefix + 1)
    local state, text = rest:match "^%[(.)%]%s?(.*)$"
    new = prefix .. "[x] " .. (state and text or rest)
  end
  set_item(lnum, line, new, prefix)
end

--- mark the list items of the lines `line1`..`line2` as done
---@param line1 integer
---@param line2 integer
function M.mark_done_range(line1, line2)
  for lnum = math.min(line1, line2), math.max(line1, line2) do
    M.mark_done(lnum)
  end
end

--- normal mode: mark `count` items from the cursor line on as done (default 1)
---@param count? integer
function M.mark_done_count(count)
  local l1 = vim.fn.line "."
  M.mark_done_range(l1, math.min(l1 + math.max(count or 1, 1) - 1, vim.fn.line "$"))
end

--- visual mode: mark the selected items as done and leave visual mode
function M.mark_done_visual()
  local line1, line2 = vim.fn.line "v", vim.fn.line "."
  vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
  M.mark_done_range(line1, line2)
end

--- checkbox states: picker (select_checkbox) and render-markdown icons (kraxli/render-markdown.lua);
--- `hl` = render-markdown highlight of the custom states ([ ] and [x] are built in)
local checkboxes = {
  { char = " ", icon = "", label = "to-do" },
  { char = ".", icon = "󰪟", label = "partly done (bullets.vim)", hl = "RenderMarkdownWarn" },
  { char = "o", icon = "󰪡", label = "half done (bullets.vim)", hl = "RenderMarkdownWarn" },
  { char = "O", icon = "󰪣", label = "mostly done (bullets.vim)", hl = "RenderMarkdownWarn" },
  { char = "/", icon = "", label = "incomplete", hl = "RenderMarkdownWarn" },
  { char = "x", icon = "", label = "done" },
  { char = ">", icon = "󰒊", label = "forwarded", hl = "RenderMarkdownInfo" },
  { char = "<", icon = "󰃭", label = "scheduling", hl = "RenderMarkdownInfo" },
  { char = "l", icon = "", label = "location", hl = "RenderMarkdownHint" },
  { char = "b", icon = "", label = "bookmark", hl = "RenderMarkdownHint" },
  { char = "u", icon = "󰔵", label = "up", hl = "RenderMarkdownSuccess" },
  { char = "d", icon = "󰔳", label = "down", hl = "RenderMarkdownError" },
}
M._checkboxes = checkboxes

function M.select_checkbox()
  if vim.bo.filetype ~= "markdown" then return end
  local pattern = "%- %[.-%] "
  local line = vim.api.nvim_get_current_line()
  if not line:match(pattern) then return end
  vim.ui.select(checkboxes, {
    prompt = "Checkboxes:",
    format_item = function(item) return string.format("%s %s", item.icon, item.label) end,
  }, function(choice)
    if not choice then return end
    local checkbox = string.format("- [%s] ", choice.char)
    vim.api.nvim_set_current_line((line:gsub(pattern, checkbox, 1)))
  end)
end

-- }}}

return M
