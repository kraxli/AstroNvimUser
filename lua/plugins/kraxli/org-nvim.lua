-- org.nvim: GTD files in vim.g.dirPkd/org, keymaps under <Leader>o
local prefix = "<leader>o"
local dir_org = (vim.g.dirPkd or ".") .. "/org"
local file_path_gtd_actions = dir_org .. "/gtd-actions.org"
local kos = require "kraxli.os"
local open_actions = function() vim.cmd.edit(vim.fn.fnameescape(vim.fn.expand(file_path_gtd_actions))) end

--- org list continuation (<CR> insert / o normal)
local function org_list_keys(buf)
  local function list_content()
    local line = vim.api.nvim_get_current_line()
    return line:match "^%s*[-+]%s+(.*)$" or line:match "^%s+%*%s+(.*)$" or line:match "^%s*%d+[.)]%s+(.*)$"
  end
  local function exit_empty_item(content)
    if content and (vim.trim(content) == "" or content:match "^%[[ Xx%-]%]%s*$") then
      vim.api.nvim_set_current_line ""
      vim.api.nvim_win_set_cursor(0, { vim.fn.line ".", 0 })
      return true
    end
  end
  local function is_task_line()
    local line = vim.api.nvim_get_current_line()
    local content = line:match "^%*+%s+(.*)$" or list_content() or vim.trim(line)
    return content:match "^TODO%f[%W]" or content:match "^DONE%f[%W]"
  end
  local function is_headline() return vim.api.nvim_get_current_line():match "^%*+%s" ~= nil end
  local function org_return()
    local line = vim.api.nvim_get_current_line()
    if line:match "^%s*|" then
      require("org").action "table_next_row"
      return
    end
    local rest = line:sub(vim.fn.col ".")
    if vim.trim(rest) == "" and (is_headline() or list_content()) then
      require("org").action "meta_return"
      return
    end
    vim.api.nvim_feedkeys(vim.keycode "<CR>", "n", false)
  end
  vim.keymap.set("i", "<CR>", function()
    if is_task_line() then
      vim.api.nvim_feedkeys(vim.keycode "<CR>", "n", false)
      return
    end
    if exit_empty_item(list_content()) then return end
    org_return()
  end, { buffer = buf, silent = true, desc = "Continue Org list or exit empty item" })
  vim.keymap.set("n", "o", function()
    local content = list_content()
    if is_task_line() then
      vim.api.nvim_feedkeys("o", "n", false)
    elseif exit_empty_item(content) then
      vim.cmd.startinsert()
    elseif content then
      require("org").action "meta_return"
    else
      vim.api.nvim_feedkeys("o", "n", false)
    end
  end, { buffer = buf, silent = true, desc = "Open line or continue Org list" })
end

--- Toggle org.nvim's column view (its own <prefix>C only opens / redraws it; `q` closes it):
--- close the table view (orgcolumns split in this tab) or the overlay view (its buffer keys are
--- described "org columns: …"), else open it.
local function toggle_column_view()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "orgcolumns" then return vim.api.nvim_win_close(win, true) end
  end
  for _, m in ipairs(vim.api.nvim_buf_get_keymap(0, "n")) do
    if (m.desc or ""):find "^org columns:" then return require("org.columns").quit() end
  end
  require("org.columns").open()
end

--- org.nvim's babel keys <prefix>b… moved to <prefix>B… (user request: <prefix>b toggles the TODO state).
--- Read from org.nvim's defaults, so new babel keys move along.
local function babel_keys()
  local out = {}
  for name, lhs in pairs(require("org.config.mappings").mappings.org) do
    if type(lhs) == "string" and lhs:find("^<prefix>b") then out[name] = "<prefix>B" .. lhs:sub(#"<prefix>b" + 1) end
  end
  return out
end

local PLANNING = { SCHEDULED = true, DEADLINE = true, CLOSED = true }

--- :CREATED: [now] in a property drawer of the heading that org.nvim just inserted (User OrgInsertHeading).
--- org.nvim inserts a heading at the end of a headline directly below it, i.e. between that headline and its
--- planning line / property drawer: move that metadata back above the new heading first (else the new
--- heading takes over the old one's drawer).
---@param d { bufnr?: integer, lnum?: integer }
local function add_created(d)
  local buf, lnum = d.bufnr, d.lnum
  if not (buf and lnum and vim.api.nvim_buf_is_valid(buf)) then return end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  if lnum > 1 and (lines[lnum - 1] or ""):match "^%*+%s" then
    local e = lnum
    while lines[e + 1] and PLANNING[lines[e + 1]:match "^%s*(%u+):" or ""] do
      e = e + 1
    end
    if lines[e + 1] and lines[e + 1]:match "^%s*:PROPERTIES:%s*$" then
      local j = e + 2
      while lines[j] and not lines[j]:match "^%s*:END:%s*$" do
        j = j + 1
      end
      if lines[j] then e = j end
    end
    if e > lnum then
      local moved = vim.list_slice(lines, lnum + 1, e)
      moved[#moved + 1] = lines[lnum]
      vim.api.nvim_buf_set_lines(buf, lnum - 1, e, false, moved)
      for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        local c = vim.api.nvim_win_get_cursor(win)
        if c[1] == lnum then vim.api.nvim_win_set_cursor(win, { e, c[2] }) end
      end
      lnum = e
    end
  end
  local stamp = require("org.date").now():clone({ active = false }):to_string()
  require("org.edit").set_property(buf, lnum, "CREATED", stamp)
end

return {
  "xheisenbugx/org.nvim",
  main = "org",
  -- load on .org files, :Org and org's global keys (not on VeryLazy: ~40 ms after every startup).
  -- The key stubs load org.nvim, which then installs its own mappings and replays the key.
  ft = "org",
  cmd = { "Org" },
  -- stylua: ignore
  keys = {
    { prefix .. "o", open_actions, desc = "Open gtd-actions" },
    { prefix .. "a", desc = "org: Agenda" },
    { prefix .. "c", mode = { "n", "x" }, desc = "org: Capture" },
    { prefix .. "g", desc = "org: Go to heading" },
    { prefix .. "ls", mode = { "n", "x" }, desc = "org: Store link" },
    { prefix .. "xj", desc = "org: Clock goto" },
    { prefix .. "xo", desc = "org: Clock out" },
    { prefix .. "xq", desc = "org: Clock cancel" },
    { "<C-c>a", desc = "org: Agenda" },
    { "<C-c>c", mode = { "n", "x" }, desc = "org: Capture" },
    { "<C-c>l", mode = { "n", "x" }, desc = "org: Store link" },
  },
  init = function()
    vim.api.nvim_create_user_command("OrgActions", open_actions, { desc = "Open gtd-actions.org" })
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("kraxli_org_lists", { clear = true }),
      pattern = "org",
      desc = "Continue Org lists or exit empty items",
      callback = function(args) org_list_keys(args.buf) end,
    })
    -- user request: every new heading gets a :PROPERTIES: drawer with :CREATED: [inactive timestamp]
    -- (org.nvim fires User OrgInsertHeading = Emacs org-insert-heading-hook: M-RET, <C-CR>, subheadings, …)
    vim.api.nvim_create_autocmd("User", {
      group = vim.api.nvim_create_augroup("kraxli_org_created", { clear = true }),
      pattern = "OrgInsertHeading",
      desc = "Add :CREATED: to new org headings",
      callback = function(args) add_created(args.data or {}) end,
    })
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("kraxli_org_columns", { clear = true }),
      pattern = "org",
      desc = "<leader>oC toggles the org column view",
      callback = function(args)
        vim.keymap.set("n", prefix .. "C", toggle_column_view, { buffer = args.buf, desc = "Toggle column view" })
      end,
    })
  end,
  -- org.nvim's which-key groups are hardcoded ("<prefix>b" = babel): move that group label to <prefix>B
  -- with the babel keys (wraps its registration instead of adding a second, duplicate spec)
  config = function(_, opts)
    local orgmaps = require("org.mappings")
    local register = orgmaps.register_which_key
    orgmaps.register_which_key = function(...)
      local ok, wk = pcall(require, "which-key")
      if not (ok and wk.add) then return register(...) end
      local add = wk.add
      wk.add = function(spec, ...)
        for _, s in ipairs(spec) do
          if s[1] == prefix .. "b" and s.group == "babel" then s[1] = prefix .. "B" end
        end
        return add(spec, ...)
      end
      local res = { pcall(register, ...) }
      wk.add = add
      if not res[1] then error(res[2], 0) end
      return unpack(res, 2)
    end
    require("org").setup(opts)
  end,
  opts = function()
    return {
      org_directory = dir_org,
      agenda_files = { kos.is_unix and (vim.g.dirPkd or ".") .. "/**/*" or (vim.g.dirPkd or ".") .. "/org/**" },
      default_notes_file = file_path_gtd_actions,
      startup_folded = "showeverything",
      -- CLOSED: [timestamp] when an entry becomes DONE (user request; = nvim-orgmode org_log_done = "time").
      -- todo_keywords: org.nvim's default { "TODO | DONE" } is what was asked for, so not repeated here
      log_done = "time",
      capture = { templates = { t = { description = "Task", template = "* TODO %?\nSCHEDULED: %t\n:PROPERTIES:\n:CREATED: %U\n:END:" } } },
      ui = { bullets = { "◉", "○", "✸", "✿" }, checkboxes = { " ", "", "✓" } },
      mappings = {
        prefix = prefix,
        -- babel <leader>ob… -> <leader>oB…; <leader>ob = cycle TODO state (as <leader>ot) (user request)
        org = vim.tbl_extend("force", babel_keys(), {
          set_tags = prefix .. ":",
          todo_next = { prefix .. "t", prefix .. "b" },
          todo_prev = prefix .. "T",
          open_at_point = prefix .. "O", -- not <prefix>o: <leader>oo opens gtd-actions
          column_view = false, -- replaced by the <leader>oC toggle (FileType autocmd in init)
        }),
      },
    }
  end,
}
