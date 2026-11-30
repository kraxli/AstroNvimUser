--- Web links for markdown / org (plugin-free; the `))` / <leader>zL triggers live in lua/plugins/mini-snippets.lua):
---   markdown  [text](url)      org  [[url][text]]
local M = {}

--- `text` if it is a single URL (scheme://… or www.…), else nil.
---@param text string|nil
---@return string|nil
function M.url(text)
  text = vim.trim(text or "")
  if text == "" or text:find "%s" then return nil end
  if text:match "^%a[%w+.-]*://%S+$" or text:match "^www%.%S+$" then return text end
  return nil
end

--- URL from the system clipboard, or nil.
---@return string|nil
function M.clipboard_url() return M.url(vim.fn.getreg "+") end

local function esc(s) return (s:gsub("[%$}\\]", "\\%0")) end -- snippet syntax: $ } \

--- Snippet body (mini.snippets / LSP syntax): the link text first, then the URL unless it is known.
---@param ft string "markdown" | "org" (anything else = markdown)
---@param url string|nil known URL (e.g. from the clipboard)
---@param text string|nil known link text (e.g. the visual selection)
---@return string
function M.body(ft, url, text)
  local t = text and esc(text) or "${1:text}"
  local u = url and esc(url) or ("${" .. (text and 1 or 2) .. ":https://}")
  if ft == "org" then return "[[" .. u .. "][" .. t .. "]]$0" end
  return "[" .. t .. "](" .. u .. ")$0"
end

--- Plain link text (no snippet placeholders), when both parts are known.
---@param ft string
---@param url string
---@param text string
---@return string
function M.text(ft, url, text)
  if ft == "org" then return "[[" .. url .. "][" .. text .. "]]" end
  return "[" .. text .. "](" .. url .. ")"
end

--- `))` trigger: true when the text before the cursor ends with a `)` that starts a word
--- (line start or after whitespace), so `(foo (bar))` is left alone.
---@param before string line text before the cursor
---@return boolean
function M.is_trigger(before) return before:match "^%)$" ~= nil or before:match "%s%)$" ~= nil end

return M
