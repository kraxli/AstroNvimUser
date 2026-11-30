-- Popup replacement for vim.fn.confirm (e.g. "Save changes to ...?") + quit helpers using it.
--
-- vim.fn.confirm is synchronous (callers use its return value), so this cannot use the async
-- vim.ui.select; instead it draws a floating window and reads keys until a choice is made.
--
-- keys: <Left>/<Right>/h/l/<Tab>/<S-Tab> move, <CR> select, highlighted letter selects directly,
--       <Esc>/q cancel (returns 0, like vim.fn.confirm)

local M = {}

local orig_confirm = vim.fn.confirm
local ns = vim.api.nvim_create_namespace "confirm_popup"

local titles = { Error = " Error ", Question = " Question ", Info = " Info ", Warning = " Warning " }

-- "&Yes\n&No\n&Cancel" -> { { label = "Yes", key = "y" }, ... }
local function parse_choices(choices)
  local items = {}
  for choice in (choices or "&Ok"):gmatch "[^\n]+" do
    local key = choice:match "&(.)" or choice:sub(1, 1)
    items[#items + 1] = { label = (choice:gsub("&", "")), key = key:lower() }
  end
  return items
end

---Same signature/return value as vim.fn.confirm
---@param msg string
---@param choices? string
---@param default? integer
---@param type? string
---@return integer index of the chosen item (1-based), 0 if cancelled
function M.confirm(msg, choices, default, type)
  -- no UI (headless) or inside a fast event: fall back to the builtin
  if #vim.api.nvim_list_uis() == 0 or vim.in_fast_event() then return orig_confirm(msg, choices, default, type) end

  local items = parse_choices(choices)
  local sel = (default and default >= 1 and default <= #items) and default or 1

  local lines = vim.split(msg or "", "\n", { plain = true })
  table.insert(lines, "")
  table.insert(lines, "") -- buttons line, filled below
  local btn_row = #lines

  -- buttons: " Yes   No   Cancel " with column ranges for highlighting
  local btn_text, ranges = "", {}
  for i, item in ipairs(items) do
    if i > 1 then btn_text = btn_text .. "  " end
    local s = #btn_text
    btn_text = btn_text .. " " .. item.label .. " "
    ranges[i] = { s, #btn_text }
  end

  local width = #btn_text
  for _, l in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(l))
  end
  width = math.min(width + 2, vim.o.columns - 4)
  local pad = math.max(0, math.floor((width - #btn_text) / 2))
  lines[btn_row] = string.rep(" ", pad) .. btn_text

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    width = width,
    height = #lines,
    row = math.floor((vim.o.lines - #lines) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = titles[type] or " Confirm ",
    title_pos = "center",
    zindex = 250,
  })
  vim.wo[win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder"

  local function render()
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for i, r in ipairs(ranges) do
      local col = pad + r[1]
      vim.api.nvim_buf_set_extmark(buf, ns, btn_row - 1, col, {
        end_col = pad + r[2],
        hl_group = i == sel and "PmenuSel" or "Pmenu",
      })
      -- mark the shortcut letter
      local key_col = col + 1 + (items[i].label:lower():find(items[i].key, 1, true) or 1) - 1
      vim.api.nvim_buf_set_extmark(buf, ns, btn_row - 1, key_col, {
        end_col = key_col + 1,
        hl_group = "Underlined",
        priority = 300,
      })
    end
    vim.cmd.redraw()
  end

  local k = function(s) return vim.keycode(s) end
  local prev = { [k "<Left>"] = true, [k "<S-Tab>"] = true, h = true, k = true, [k "<Up>"] = true }
  local next = { [k "<Right>"] = true, [k "<Tab>"] = true, l = true, j = true, [k "<Down>"] = true }

  local result
  while result == nil do
    render()
    local ok, c = pcall(vim.fn.getcharstr)
    if not ok or c == k "<Esc>" or c == k "<C-c>" or c == "q" then
      result = 0
    elseif c == k "<CR>" or c == " " then
      result = sel
    elseif prev[c] then
      sel = sel == 1 and #items or sel - 1
    elseif next[c] then
      sel = sel == #items and 1 or sel + 1
    else
      for i, item in ipairs(items) do
        if c:lower() == item.key then
          result = i
          break
        end
      end
    end
  end

  pcall(vim.api.nvim_win_close, win, true)
  pcall(vim.api.nvim_buf_delete, buf, { force = true })
  vim.cmd.redraw()
  return result
end

-- ask for every modified buffer (Yes = save, No = discard, Cancel = abort), then quit nvim
function M.quit_all()
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(b) and vim.bo[b].modified and vim.bo[b].buftype == "" then
      local name = vim.api.nvim_buf_get_name(b)
      local display = name == "" and "Untitled" or vim.fn.fnamemodify(name, ":~:.")
      local choice = M.confirm(('Save changes to "%s"?'):format(display), "&Yes\n&No\n&Cancel", 1, "Question")
      if choice == 1 then
        if name == "" then
          return vim.notify("Untitled buffer has no file name; save it with :w <name> first", vim.log.levels.WARN)
        end
        local ok, err = pcall(vim.api.nvim_buf_call, b, function() vim.cmd.write() end)
        if not ok then return vim.notify("Save failed: " .. tostring(err), vim.log.levels.ERROR) end
      elseif choice ~= 2 then
        return -- cancelled
      end
    end
  end
  vim.cmd "qall!"
end

function M.setup()
  -- Lua callers of vim.fn.confirm (e.g. AstroNvim's buffer close "Save changes to ...?") get the popup
  vim.fn.confirm = M.confirm
end

return M
