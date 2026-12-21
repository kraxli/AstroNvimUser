-- Files and directories that no AI client may see (same file in ~/.config/nvim and ~/.config/nvim-astro-cl).
--
-- The list is personal: set `vim.g.kraxli_ai_ignore` in lua/user/settings.lua, e.g.
--   vim.g.kraxli_ai_ignore = { "ids.txt", "cr_ids/", "*.key", "~/Documents/private/" }
-- Entries (gitignore-like, globs allowed):
--   "name" / "*.key"   a file or directory with that name anywhere
--   "dir/"             a directory with that name anywhere (everything below it)
--   "/abs/path", "~/p" that file or directory (and everything below it); a trailing "/" is optional
-- Changes take effect at once for new requests; buffers Copilot is already attached to need :e.
--
-- Enforced (see M.setup_*): copilot.lua (ghost text + sidekick NES on its client), the Copilot LSP of
-- vim.lsp (sidekick NES in AstroNvim, <leader>al), sidekick's {file}/{this}/{selection}/... context,
-- codecompanion (buffer/file/selection context, viewport, inline edits, read_file tool, ACP file reads),
-- Claude Code started by sidekick (`--settings` deny rules). Not covered: other CLI agents (Copilot CLI,
-- Gemini, agy) reading files on their own, and shell commands that an agent runs.
local M = {}

local kos = require "kraxli.os"

local cache = { key = nil, rules = {} }

local function norm(path)
  path = vim.fs.normalize(path)
  return kos.is_win and path:lower() or path
end

--- Compiled rules for the current vim.g.kraxli_ai_ignore (recompiled when the list changes).
local function rules()
  local list = vim.g.kraxli_ai_ignore or {}
  if type(list) == "string" then list = { list } end
  local key = table.concat(list, "\0")
  if cache.key == key then return cache.rules end
  local ret = {}
  for _, entry in ipairs(list) do
    local dir = entry:sub(-1) == "/"
    local pat = dir and entry:sub(1, -2) or entry
    if pat ~= "" then
      local anchored = pat:sub(1, 1) == "/" or pat:sub(1, 1) == "~" or pat:match "^%a:[/\\]" ~= nil
      if anchored then
        pat = norm(vim.fn.expand(pat))
        local ok1, exact = pcall(vim.glob.to_lpeg, pat)
        local ok2, below = pcall(vim.glob.to_lpeg, pat .. "/**")
        if ok1 and ok2 then ret[#ret + 1] = { entry = entry, exact = exact, below = below } end
      else
        local ok, lp = pcall(vim.glob.to_lpeg, norm(pat))
        if ok then ret[#ret + 1] = { entry = entry, name = lp, dir = dir } end
      end
    end
  end
  cache.key, cache.rules = key, ret
  return ret
end

local function match(path)
  local parts = vim.split(path, "/", { plain = true, trimempty = true })
  local isdir = vim.fn.isdirectory(path) == 1
  for _, r in ipairs(rules()) do
    if r.exact then
      if r.exact:match(path) or r.below:match(path) then return r.entry end
    else
      -- a directory rule must match a directory (a parent, or the path itself if it is one)
      for i = 1, (r.dir and not isdir) and #parts - 1 or #parts do
        if r.name:match(parts[i]) then return r.entry end
      end
    end
  end
end

--- Is `path` (a file or directory) on the ignore list? Also checks the symlink-resolved path.
---@param path? string
---@return boolean blocked, string? entry the matching list entry
function M.is_blocked(path)
  if not path or path == "" or path:match "^%a[%w+.-]+://" then return false end
  if #rules() == 0 then return false end
  local abs = norm(vim.fn.fnamemodify(vim.fn.expand(path), ":p"):gsub("[/\\]$", ""))
  local entry = match(abs)
  if not entry then
    local real = vim.uv.fs_realpath(abs)
    entry = real and real ~= abs and match(norm(real)) or nil
  end
  return entry ~= nil, entry
end

---@param buf? integer
function M.is_blocked_buf(buf)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  if not vim.api.nvim_buf_is_valid(buf) then return false end
  return M.is_blocked(vim.api.nvim_buf_get_name(buf))
end

local warned = {}
--- Tell the user (once per file and client) that something was held back.
function M.warn(client, path)
  local key = client .. "\0" .. (path or "")
  if warned[key] then return end
  warned[key] = true
  vim.schedule(function()
    vim.notify(
      ("Not shared with %s (vim.g.kraxli_ai_ignore):\n%s"):format(client, vim.fn.fnamemodify(path or "?", ":~:.")),
      vim.log.levels.WARN,
      { title = "AI guard" }
    )
  end)
end

-- ── copilot.lua ─────────────────────────────────────────────────────────────────────────────────

--- copilot.lua `should_attach`: its default (listed file buffers) and not on the ignore list.
--- A buffer Copilot never attaches to is never sent to the Copilot server (ghost text, NES on its client).
function M.copilot_should_attach(buf, bufname)
  local ok, default = pcall(require, "copilot.config.should_attach")
  if ok and not default.default(buf, bufname) then return false end
  if M.is_blocked(bufname) then
    M.warn("Copilot", bufname)
    return false
  end
  return true
end

-- ── Copilot LSP via vim.lsp (nvim-lspconfig `copilot`) ───────────────────────────────────────────

--- vim.lsp.config("copilot") root_dir that refuses blocked buffers (same root as lspconfig: .git).
function M.setup_lsp()
  vim.lsp.config("copilot", {
    root_dir = function(bufnr, on_dir)
      if M.is_blocked_buf(bufnr) then return M.warn("Copilot LSP", vim.api.nvim_buf_get_name(bufnr)) end
      on_dir(vim.fs.root(bufnr, { ".git" }))
    end,
  })
end

-- ── sidekick.nvim (context sent to CLI agents) ───────────────────────────────────────────────────

local sidekick_done = false
--- Every sidekick context ({file}, {position}, {this}, {selection}, {function}, …) is empty for a blocked
--- current buffer (sending fails), and {buffers} leaves blocked buffers out.
function M.setup_sidekick()
  if sidekick_done then return end
  local ok, Ctx = pcall(require, "sidekick.cli.context")
  local ok2, Loc = pcall(require, "sidekick.cli.context.location")
  if not (ok and ok2) then return end
  sidekick_done = true
  local is_file = Loc.is_file
  Loc.is_file = function(buf) return is_file(buf) and not M.is_blocked_buf(buf) end
  for name, fn in pairs(Ctx.context) do
    if name ~= "buffers" and name ~= "quickfix" and name ~= "diagnostics_all" then
      Ctx.context[name] = function(ctx, ...)
        if ctx and ctx.buf and M.is_blocked_buf(ctx.buf) then
          M.warn("the AI CLI", vim.api.nvim_buf_get_name(ctx.buf))
          return false
        end
        return fn(ctx, ...)
      end
    end
  end
end

--- Claude Code permission rules for the ignore list (Read also covers its Grep/Glob tools).
function M.claude_deny_rules()
  local ret = {}
  for _, entry in ipairs(vim.g.kraxli_ai_ignore or {}) do
    local pat = entry:gsub("/$", "")
    if pat ~= "" then
      local paths
      if pat:sub(1, 1) == "~" then
        paths = { pat, pat .. "/**" }
      elseif pat:sub(1, 1) == "/" then
        paths = { "/" .. pat, "/" .. pat .. "/**" }
      else
        paths = { "**/" .. pat, "**/" .. pat .. "/**" }
      end
      for _, p in ipairs(paths) do
        ret[#ret + 1] = ("Read(%s)"):format(p)
        ret[#ret + 1] = ("Edit(%s)"):format(p)
      end
    end
  end
  return ret
end

--- Command for Claude Code with the ignore list as deny rules (extra settings, merged with ~/.claude).
---@param cmd? string[]
function M.claude_cmd(cmd)
  cmd = vim.deepcopy(cmd or { "claude" })
  local deny = M.claude_deny_rules()
  if #deny > 0 then
    vim.list_extend(cmd, { "--settings", vim.json.encode { permissions = { deny = deny } } })
  end
  return cmd
end

-- ── codecompanion.nvim ────────────────────────────────────────────────────────────────────────────

local cc_done = false
local BLOCKED = "blocked by vim.g.kraxli_ai_ignore: "

--- Wraps codecompanion's file/buffer readers: blocked files can't be added as context (/file, /buffer,
--- #buffer, selections, viewport), edited inline, or read by its tools and ACP agents.
function M.setup_codecompanion()
  if cc_done then return end
  local ok, files = pcall(require, "codecompanion.utils.files")
  if not ok then return end
  cc_done = true
  local CC = "CodeCompanion"

  local read, read_lines, read_async = files.read, files.read_lines, files.read_async
  files.read = function(path, ...)
    if M.is_blocked(path) then
      M.warn(CC, path)
      error(BLOCKED .. path, 2)
    end
    return read(path, ...)
  end
  files.read_lines = function(path, ...)
    if M.is_blocked(path) then
      M.warn(CC, path)
      return nil, BLOCKED .. path
    end
    return read_lines(path, ...)
  end
  files.read_async = function(path, callback, ...)
    if M.is_blocked(path) then
      M.warn(CC, path)
      return callback(nil, BLOCKED .. path)
    end
    return read_async(path, callback, ...)
  end

  local buffers = require "codecompanion.utils.buffers"
  local get_content, get_visible_lines = buffers.get_content, buffers.get_visible_lines
  buffers.get_content = function(bufnr, ...)
    if M.is_blocked_buf(bufnr) then
      local name = vim.api.nvim_buf_get_name(bufnr)
      M.warn(CC, name)
      error(BLOCKED .. name, 2)
    end
    return get_content(bufnr, ...)
  end
  buffers.get_visible_lines = function(...)
    local lines = get_visible_lines(...)
    for bufnr in pairs(lines) do
      if M.is_blocked_buf(bufnr) then lines[bufnr] = nil end
    end
    return lines
  end

  -- the buffer context of every chat / inline / cmd request: no code or selection from a blocked buffer
  local context = require "codecompanion.utils.context"
  local get = context.get
  context.get = function(bufnr, ...)
    local ret = get(bufnr, ...)
    if ret and M.is_blocked_buf(ret.bufnr or bufnr) then
      ret.lines, ret.code, ret.is_visual = {}, false, false
    end
    return ret
  end

  local ok_inline, Inline = pcall(require, "codecompanion.interactions.inline")
  if ok_inline and Inline.get_target then
    local get_target = Inline.get_target
    Inline.get_target = function(self, ...)
      if M.is_blocked_buf(self.bufnr) then
        local name = vim.api.nvim_buf_get_name(self.bufnr)
        M.warn(CC, name)
        return nil
      end
      return get_target(self, ...)
    end
  end

  local ok_fs, acp_fs = pcall(require, "codecompanion.interactions.chat.acp.fs")
  if ok_fs and acp_fs.read_text_file then
    local read_text_file = acp_fs.read_text_file
    acp_fs.read_text_file = function(path, ...)
      if M.is_blocked(path) then
        M.warn(CC, path)
        return false, BLOCKED .. path
      end
      return read_text_file(path, ...)
    end
  end
end

return M
