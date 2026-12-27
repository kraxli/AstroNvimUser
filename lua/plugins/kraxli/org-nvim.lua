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
  local function is_item(line) return line:match "^%s*[-+]%s" or line:match "^%s+%*%s" or line:match "^%s*%d+[.)]%s" end
  --- Empty item: with `outdent` (<CR>, like Word) an indented item moves one level back (to the indent of
  --- the parent item, else one shiftwidth); an item at level 1 loses its bullet.
  local function exit_empty_item(content, outdent)
    if not (content and (vim.trim(content) == "" or content:match "^%[[ Xx%-]%]%s*$")) then return end
    local lnum, line = vim.fn.line ".", vim.api.nvim_get_current_line()
    local indent = vim.fn.indent(lnum)
    if outdent and indent > 0 then
      local target = math.max(indent - vim.fn.shiftwidth(), 0)
      for l = lnum - 1, 1, -1 do
        local above = vim.fn.getline(l)
        if above:match "^%*+%s" then break end -- headline: the list ends here
        if is_item(above) and vim.fn.indent(l) < indent then
          target = vim.fn.indent(l)
          break
        end
      end
      local new = string.rep(" ", target) .. line:gsub("^%s*", "")
      vim.api.nvim_set_current_line(new)
      vim.api.nvim_win_set_cursor(0, { lnum, #new })
      return true
    end
    vim.api.nvim_set_current_line ""
    vim.api.nvim_win_set_cursor(0, { lnum, 0 })
    return true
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
    if exit_empty_item(list_content(), true) then return end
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

--- org's table keys <prefix>T… on <prefix>|… and <prefix>7… (`|` = AltGr+7 on a Swiss keyboard; user request,
--- 2026-12-27): <prefix>T is "previous TODO state", which made every <prefix>T wait 'timeoutlen'
local function table_keys()
  local out = {}
  for name, lhs in pairs(require("org.config.mappings").mappings.org) do
    if type(lhs) == "string" and lhs:find("^<prefix>T") then
      local rest = lhs:sub(#"<prefix>T" + 1)
      out[name] = { "<prefix>|" .. rest, "<prefix>7" .. rest }
    end
  end
  return out
end

--- What new headings (M-RET, <C-CR>, subheadings, …) and the capture task template `t` get (user decision)
local new_entry = {
  created = true, -- CREATED: [now]
  scheduled = false, -- SCHEDULED: <today>
  -- CREATED as a real property in a :PROPERTIES: … :END: drawer (found by agenda / property search /
  -- column view); off: a plain `CREATED: [now]` line below the headline (+ planning line), text for org
  properties = false,
}

local PLANNING = { SCHEDULED = true, DEADLINE = true, CLOSED = true }

--- Fills a heading that org.nvim just inserted (User OrgInsertHeading) as set in `new_entry`.
--- org.nvim inserts a heading at the end of a headline directly below it, i.e. between that headline and its
--- planning line / CREATED line / property drawer: move that metadata back above the new heading first (else the new
--- heading takes over the old one's drawer).
---@param d { bufnr?: integer, lnum?: integer }
local function fill_new_heading(d)
  local buf, lnum = d.bufnr, d.lnum
  if not (buf and lnum and vim.api.nvim_buf_is_valid(buf)) then return end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  if lnum > 1 and (lines[lnum - 1] or ""):match "^%*+%s" then
    local e = lnum
    while lines[e + 1] and PLANNING[lines[e + 1]:match "^%s*(%u+):" or ""] do
      e = e + 1
    end
    if lines[e + 1] and lines[e + 1]:match "^%s*CREATED:%s" then e = e + 1 end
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
  local date = require "org.date"
  if new_entry.scheduled then -- planning line first: it must directly follow the headline
    require("org.edit").set_planning(buf, lnum, "scheduled", date.today():clone({ active = true }))
  end
  if new_entry.created then
    local stamp = date.now():clone({ active = false }):to_string()
    if new_entry.properties then
      require("org.edit").set_property(buf, lnum, "CREATED", stamp)
    else -- below the headline and its planning line
      local after = lnum
      local l = vim.api.nvim_buf_get_lines(buf, after, after + 1, false)[1]
      while l and PLANNING[l:match "^%s*(%u+):" or ""] do
        after = after + 1
        l = vim.api.nvim_buf_get_lines(buf, after, after + 1, false)[1]
      end
      local level = #((vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""):match "^%*+" or "")
      local indent = require("org.edit").body_indent(level) -- org's own indent (adapt_indentation)
      vim.api.nvim_buf_set_lines(buf, after, after, false, { indent .. "CREATED: " .. stamp })
    end
  end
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
    { "<C-c>c", desc = "org: Capture" },
    { "<C-c>l", desc = "org: Store link" },
  },
  init = function()
    -- org.nvim turns its conceal provider off when an org buffer is wiped out (deleting the file in
    -- neo-tree, :bwipeout), and Neovim raises "Conceal provider is not enabled" if it was already off
    -- (the provider switch is shared per buffer, e.g. with the treesitter highlighter). Ignore exactly
    -- that error; org.nvim reads the function when it loads, so wrap it before.
    local set_conceal = vim.api.nvim__buf_set_conceal_provider
    if set_conceal and not vim.g.kraxli_conceal_wrapped then
      vim.g.kraxli_conceal_wrapped = true
      vim.api.nvim__buf_set_conceal_provider = function(buf, enable)
        if enable then return set_conceal(buf, enable) end
        local ok, err = pcall(set_conceal, buf, enable)
        if not ok and not tostring(err):find("not enabled", 1, true) then error(err, 2) end
      end
    end
    vim.api.nvim_create_user_command("OrgActions", open_actions, { desc = "Open gtd-actions.org" })
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("kraxli_org_lists", { clear = true }),
      pattern = "org",
      desc = "Continue Org lists or exit empty items",
      callback = function(args) org_list_keys(args.buf) end,
    })
    -- new headings: keep the previous headline's metadata, add CREATED / SCHEDULED per `new_entry`
    -- (org.nvim fires User OrgInsertHeading = Emacs org-insert-heading-hook: M-RET, <C-CR>, subheadings, …)
    vim.api.nvim_create_autocmd("User", {
      group = vim.api.nvim_create_augroup("kraxli_org_created", { clear = true }),
      pattern = "OrgInsertHeading",
      desc = "Fill new org headings (CREATED / SCHEDULED per new_entry)",
      callback = function(args) fill_new_heading(args.data or {}) end,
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
        local extra = {}
        for _, s in ipairs(spec) do
          if s[1] == prefix .. "b" and s.group == "babel" then s[1] = prefix .. "B" end
          if s[1] == prefix .. "T" and s.group == "table" then
            s[1] = prefix .. "|"
            extra[#extra + 1] = vim.tbl_extend("force", s, { prefix .. "7" })
          end
        end
        vim.list_extend(spec, extra)
        return add(spec, ...)
      end
      local res = { pcall(register, ...) }
      wk.add = add
      if not res[1] then error(res[2], 0) end
      return unpack(res, 2)
    end
    require("org").setup(opts)
    -- visual <C-c> = yank: org's Emacs keys <C-c>c / <C-c>l in visual mode made it wait 'timeoutlen'
    -- (capture / store link of a selection: <leader>oc / <leader>ols)
    for _, lhs in ipairs { "<C-c>c", "<C-c>l" } do
      pcall(vim.keymap.del, "x", lhs)
    end
    -- up-to-date lists (user request, 2026-12-25): org.nvim reads loaded buffers before the files, and an
    -- open agenda view keeps what it showed when it was built.
    -- 1. before org collects its files: reload unmodified org buffers whose file changed on disk (another
    --    Neovim, a sync tool; = :checktime, which Neovim otherwise only runs on focus changes)
    local files = require "org.files"
    local agenda_files, last_check = files.agenda_files, 0
    files.agenda_files = function(...)
      local now = vim.uv.now()
      if now - last_check > 500 then
        last_check = now
        for _, b in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(b) and not vim.bo[b].modified and vim.bo[b].buftype == ""
            and vim.api.nvim_buf_get_name(b):match "%.org$" then
            pcall(vim.cmd.checktime, b)
          end
        end
      end
      return agenda_files(...)
    end
    -- 2. an agenda view refreshes when entered again after an org buffer changed (sum of the org buffers'
    --    changedticks: edits, undo, reloads from disk)
    local function org_ticks()
      local sum = 0
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(b) and vim.bo[b].filetype == "org" then
          sum = sum + b * 1e6 + vim.api.nvim_buf_get_changedtick(b)
        end
      end
      return sum
    end
    local shown = {}
    local group = vim.api.nvim_create_augroup("kraxli_org_fresh", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      pattern = "orgagenda",
      callback = function(ev) shown[ev.buf] = org_ticks() end,
    })
    vim.api.nvim_create_autocmd("BufEnter", {
      group = group,
      callback = function(ev)
        if vim.bo[ev.buf].filetype ~= "orgagenda" then return end
        local now = org_ticks()
        if shown[ev.buf] and shown[ev.buf] ~= now then
          pcall(function() require("org.agenda.view").refresh() end)
        end
        shown[ev.buf] = now
      end,
    })
    vim.api.nvim_create_autocmd("BufWipeout", { group = group, callback = function(ev) shown[ev.buf] = nil end })
  end,
  opts = function()
    return {
      org_directory = dir_org,
      -- only *.org files (user request, 2026-12-26): the *.org_archive files written by <leader>o$ stay out of
      -- the agenda, TODO lists and tag searches; the text search (<leader>oa s) still searches them
      agenda_files = { kos.is_unix and (vim.g.dirPkd or ".") .. "/**/*.org" or (vim.g.dirPkd or ".") .. "/org/**/*.org" },
      default_notes_file = file_path_gtd_actions,
      startup_folded = "showeverything",
      -- planning lines / drawers / body indented under the heading text (org-adapt-indentation = t; user request)
      adapt_indentation = true,
      -- CLOSED: [timestamp] when an entry becomes DONE (user request; = nvim-orgmode org_log_done = "time").
      log_done = "time",
      -- project / delegation states in every file (user request, 2026-12-26); after "|" = done. Letters =
      -- keys of the <C-c><C-t> / <leader>oS menu. No forced notes: add one with <C-c><C-z> when useful
      -- (`WAITING(w@/!)` would ask for a note on every change to WAITING). #+TODO: lines in a file win.
      -- Two sets so that the next-state keys (cit / <S-Right>, which walk all sets in order) go
      -- TODO -> DONE first, then NEXT -> WAITING -> CANCELLED -> none (user request)
      todo_keywords = { "TODO(t) | DONE(d)", "NEXT(n) WAITING(w) | CANCELLED(c)" },
      -- refile (<leader>or) into any heading up to level 3 of the agenda files and the current file (user
      -- request; org.nvim's default: only the level-1 headings of the current file), shown as
      -- file.org/Parent/Child and fuzzy-matched in one picker; "Target/New" creates a new heading (asks)
      refile = {
        max_level = 3,
        use_outline_path = "file",
        outline_path_complete_in_steps = false,
        allow_creating_parent_nodes = "confirm",
      },
      capture = {
        templates = {
          t = {
            description = "Task",
            -- level-1 entry: metadata indented by 2 (adapt_indentation; capture keeps template lines as they are)
            template = "* TODO %?"
              .. (new_entry.scheduled and "\n  SCHEDULED: %t" or "")
              .. (not new_entry.created and "" or new_entry.properties and "\n  :PROPERTIES:\n  :CREATED: %U\n  :END:" or "\n  CREATED: %U"),
          },
        },
      },
      agenda = {
        -- the text search (<leader>oa s / S) also looks into the archive files of the agenda files
        text_search_extra_files = { "agenda-archives" },
        -- stuck projects (<leader>oa #; user request, 2026-12-27): headings tagged :project: (not DONE / CANCELLED) with
        -- no TODO / NEXT / WAITING heading in their subtree
        stuck_projects = { match = "+project/-DONE-CANCELLED", todo_keywords = { "TODO", "NEXT", "WAITING" } },
        custom_commands = {
          -- weekly review (<leader>oa w): week agenda, everything you wait for, stuck projects
          w = {
            description = "Weekly review",
            types = {
              { type = "agenda", span = "week" },
              { type = "todo", match = "WAITING", header = "Waiting for" },
              { type = "stuck", header = "Stuck projects" },
            },
          },
        },
      },
      ui = { bullets = { "◉", "○", "✸", "✿" }, checkboxes = { " ", "", "✓" } },
      mappings = {
        prefix = prefix,
        -- org.nvim's pickers (no default keys; user request): <leader>of headlines of all agenda files (title,
        -- TODO state, tags, file), od today's agenda (deadline: oD), oN open TODOs, oG a tag then its headlines;
        -- oF headlines of this file (org buffers)
        global = {
          pick_headline_all = prefix .. "f",
          pick_agenda = prefix .. "d",
          pick_todo = prefix .. "N",
          pick_tag = prefix .. "G",
        },
        -- babel <leader>ob… -> <leader>oB…; <leader>ob = cycle TODO state (as <leader>ot) (user request)
        org = vim.tbl_extend("force", babel_keys(), table_keys(), {
          pick_headline = prefix .. "F",
          deadline = prefix .. "D", -- (org.nvim: <prefix>d, now today's agenda)
          set_tags = prefix .. ":",
          -- org.nvim's defaults kept (cit / ciT, <CR> / gx; user request, 2026-12-27) + the AstroNvim keys;
          -- not <prefix>o for open_at_point: <leader>oo opens gtd-actions
          todo_next = { "cit", prefix .. "t", prefix .. "b" },
          todo_prev = { "ciT", prefix .. "T" },
          open_at_point = { "<CR>", "gx", prefix .. "O" },
          column_view = false, -- replaced by the <leader>oC toggle (FileType autocmd in init)
        }),
      },
    }
  end,
}
