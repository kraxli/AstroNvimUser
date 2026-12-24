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
-- codecompanion (buffer/file/selection context, viewport, inline edits, read_file tool, ACP file reads;
-- allowed for vim.g.kraxli_ai_ignore_model, see below),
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
--
-- `vim.g.kraxli_ai_ignore_model` (lua/user/settings.lua) = "adapter/model": only this codecompanion adapter
-- and model may see blocked files (e.g. "ollama/qwen2.5-coder:7b"); "" or unset = no model at all. The
-- adapter is codecompanion's adapter name, the model everything after the first "/".
--
-- Two layers:
--   1. readers (files, buffers, selection, viewport, inline target): blocked content only for that model
--      (the chat of the current buffer, the inline request's adapter, a new chat: the default adapters);
--   2. every request (HTTP and ACP) to any other adapter/model is refused if it contains a line of blocked
--      content read before, e.g. after switching the chat to Copilot with `ga`.

local cc_done = false
local BLOCKED = "blocked by vim.g.kraxli_ai_ignore: "
local CC = "CodeCompanion"

local function adapter_model(adapter)
  local ok, utils = pcall(require, "codecompanion.adapters.utils")
  if ok and utils.resolve_model then
    local okm, m = pcall(utils.resolve_model, adapter)
    if okm and type(m) == "string" then return m end
  end
  local m = adapter.schema and adapter.schema.model and adapter.schema.model.default
  return type(m) == "string" and m or nil
end

--- The allowed adapter and model from vim.g.kraxli_ai_ignore_model (nil = none).
function M.allowed_model()
  local v = vim.g.kraxli_ai_ignore_model
  if type(v) ~= "string" then return nil end
  local name, model = vim.trim(v):match "^([^/]+)/(.+)$"
  if not name then return nil end
  return name, model
end

--- May this codecompanion adapter (with its current model) see blocked files?
function M.cc_adapter_allowed(adapter)
  if type(adapter) ~= "table" then return false end
  local name, model = M.allowed_model()
  if not name or adapter.name ~= name then return false end
  local m = adapter_model(adapter)
  return m == model or (not model:find ":" and m == model .. ":latest")
end

-- lines of blocked content that the allowed model got: no other model may get them
local secrets = {} ---@type table<string, true>
local function record(text)
  if type(text) == "table" then
    for _, l in pairs(text) do record(l) end
    return
  end
  if type(text) ~= "string" then return end
  for line in text:gmatch "[^\n]+" do
    line = vim.trim(line)
    if #line >= 16 and line:match "%w" then secrets[line] = true end
  end
end
M._record = record
function M._forget() secrets = {} end

--- Does this payload (messages, tool output, …) contain recorded blocked content?
function M.contains_blocked(payload)
  if next(secrets) == nil then return false end
  local parts = {}
  local function walk(v, depth)
    if depth > 12 then return end
    if type(v) == "string" then
      parts[#parts + 1] = v
    elseif type(v) == "table" then
      for _, x in pairs(v) do walk(x, depth + 1) end
    end
  end
  walk(payload, 0)
  local text = table.concat(parts, "\n")
  for line in pairs(secrets) do
    if text:find(line, 1, true) then return true end
  end
  return false
end

--- Adapter of the chat in the current buffer (slash commands, #buffer, tools run there).
local function current_chat_adapter()
  local ok, cc = pcall(require, "codecompanion")
  if not ok or not cc.buf_get_chat then return end
  local okc, chat = pcall(cc.buf_get_chat, vim.api.nvim_get_current_buf())
  return okc and type(chat) == "table" and chat.adapter or nil
end

--- Are the default chat and inline adapters both the allowed model? (a new chat / inline edit from a blocked buffer)
local function defaults_allowed()
  local ok, config = pcall(require, "codecompanion.config")
  local oka, adapters = pcall(require, "codecompanion.adapters")
  if not (ok and oka) then return false end
  local i = config.interactions or {}
  for _, name in ipairs { vim.g.codecompanion_adapter or (i.chat or {}).adapter, vim.g.codecompanion_adapter or (i.inline or {}).adapter } do
    local okr, a = pcall(adapters.resolve, name)
    if not (okr and M.cc_adapter_allowed(a)) then return false end
  end
  return true
end

--- May blocked content be read now? `adapter` if known, else the current chat's adapter.
local function reading_allowed(adapter)
  if not M.allowed_model() then return false end
  adapter = adapter or current_chat_adapter()
  return adapter ~= nil and M.cc_adapter_allowed(adapter)
end

local function refuse_msg(adapter)
  return ("%s: not sent to %s, the chat contains content of a file on vim.g.kraxli_ai_ignore. Switch to vim.g.kraxli_ai_ignore_model (ga) or start a new chat."):format(
    CC,
    type(adapter) == "table" and (adapter.formatted_name or adapter.name) or "this adapter"
  )
end

--- Wraps codecompanion's file/buffer readers and its HTTP and ACP senders (see above).
function M.setup_codecompanion()
  if cc_done then return end
  local ok, files = pcall(require, "codecompanion.utils.files")
  if not ok then return end
  cc_done = true

  local read, read_lines, read_async = files.read, files.read_lines, files.read_async
  files.read = function(path, ...)
    if M.is_blocked(path) then
      if not reading_allowed() then
        M.warn(CC, path)
        error(BLOCKED .. path, 2)
      end
      local ret = read(path, ...)
      record(ret)
      return ret
    end
    return read(path, ...)
  end
  files.read_lines = function(path, ...)
    if M.is_blocked(path) then
      if not reading_allowed() then
        M.warn(CC, path)
        return nil, BLOCKED .. path
      end
      local ret, err = read_lines(path, ...)
      record(ret)
      return ret, err
    end
    return read_lines(path, ...)
  end
  files.read_async = function(path, callback, ...)
    if M.is_blocked(path) then
      if not reading_allowed() then
        M.warn(CC, path)
        return callback(nil, BLOCKED .. path)
      end
      return read_async(path, function(data, ...)
        record(data)
        return callback(data, ...)
      end, ...)
    end
    return read_async(path, callback, ...)
  end

  local buffers = require "codecompanion.utils.buffers"
  local get_content, get_visible_lines = buffers.get_content, buffers.get_visible_lines
  buffers.get_content = function(bufnr, ...)
    if M.is_blocked_buf(bufnr) then
      local name = vim.api.nvim_buf_get_name(bufnr)
      if not reading_allowed() then
        M.warn(CC, name)
        error(BLOCKED .. name, 2)
      end
      local ret = get_content(bufnr, ...)
      record(ret)
      return ret
    end
    return get_content(bufnr, ...)
  end
  buffers.get_visible_lines = function(...)
    local lines = get_visible_lines(...)
    local allowed
    for bufnr, l in pairs(lines) do
      if M.is_blocked_buf(bufnr) then
        if allowed == nil then allowed = reading_allowed() end
        if allowed then
          record(l)
        else
          lines[bufnr] = nil
        end
      end
    end
    return lines
  end

  -- the buffer context of every chat / inline / cmd request: code or selection from a blocked buffer
  -- only if the default adapters are the allowed model (the request's adapter is not known yet)
  local context = require "codecompanion.utils.context"
  local get = context.get
  context.get = function(bufnr, ...)
    local ret = get(bufnr, ...)
    if ret and M.is_blocked_buf(ret.bufnr or bufnr) then
      if defaults_allowed() then
        record(ret.lines)
      else
        ret.lines, ret.code, ret.is_visual = {}, false, false
      end
    end
    return ret
  end

  local ok_inline, Inline = pcall(require, "codecompanion.interactions.inline")
  if ok_inline and Inline.get_target then
    local get_target = Inline.get_target
    Inline.get_target = function(self, ...)
      if M.is_blocked_buf(self.bufnr) then
        local name = vim.api.nvim_buf_get_name(self.bufnr)
        if not reading_allowed(self.adapter) then
          M.warn(CC, name)
          return nil
        end
        record(vim.api.nvim_buf_get_lines(self.bufnr, 0, -1, false))
      end
      return get_target(self, ...)
    end
  end

  -- ACP agents read files themselves: never blocked files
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

  -- layer 2: no request to another adapter/model with recorded blocked content
  local function refuse(adapter)
    local msg = refuse_msg(adapter)
    vim.schedule(function() vim.notify(msg, vim.log.levels.ERROR, { title = "AI guard" }) end)
    return { message = msg, stderr = msg }
  end
  local okh, Client = pcall(require, "codecompanion.http")
  if okh then
    local request, send_sync = Client.request, Client.send_sync
    Client.request = function(self, payload, actions, opts)
      if M.contains_blocked(payload) and not M.cc_adapter_allowed(self.adapter) then
        local err = refuse(self.adapter)
        vim.schedule(function()
          if actions and actions.callback then pcall(actions.callback, err, nil) end
          if actions and actions.done then pcall(actions.done) end
        end)
        return nil
      end
      return request(self, payload, actions, opts)
    end
    Client.send_sync = function(self, payload, opts)
      if M.contains_blocked(payload) and not M.cc_adapter_allowed(self.adapter) then return nil, refuse(self.adapter) end
      return send_sync(self, payload, opts)
    end
  end
  local okp, PromptBuilder = pcall(require, "codecompanion.acp.prompt_builder")
  if okp and PromptBuilder.send then
    local send = PromptBuilder.send
    PromptBuilder.send = function(self, ...)
      if M.contains_blocked(self.messages) then
        local err = refuse(self.connection and self.connection.adapter)
        if self.handlers and self.handlers.error then vim.schedule(function() pcall(self.handlers.error, err.message) end) end
        return { cancel = function() end }
      end
      return send(self, ...)
    end
  end
end

return M
