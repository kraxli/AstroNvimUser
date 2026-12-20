-- Insert LSP inlay hints into the buffer (e.g. basedpyright's `-> float`, `x: float`, `width=`).
-- Uses the text edits the server sends with each hint; asks the server afresh, so it also works while
-- inlay hints are hidden (<leader>uh). Same file in ~/.config/nvim and ~/.config/nvim-astro-cl.
local M = {}

local METHOD = "textDocument/inlayHint"

---@param buf integer
---@param first integer 0-based first line
---@param last integer 0-based last line (inclusive)
local function insert(buf, first, last)
  local clients = vim.lsp.get_clients { bufnr = buf, method = METHOD }
  if #clients == 0 then
    return vim.notify("No LSP client with inlay hints", vim.log.levels.WARN, { title = "Inlay hints" })
  end
  -- range end: start of the next line, or the end of the last line (UTF-16 columns, as servers expect)
  local range_end = { line = last + 1, character = 0 }
  if last + 1 >= vim.api.nvim_buf_line_count(buf) then
    local text = vim.api.nvim_buf_get_lines(buf, last, last + 1, false)[1] or ""
    range_end = { line = last, character = vim.str_utfindex(text, "utf-16") }
  end
  local params = {
    textDocument = vim.lsp.util.make_text_document_params(buf),
    range = { start = { line = first, character = 0 }, ["end"] = range_end },
  }
  local count = 0
  for _, client in ipairs(clients) do
    local resp = client:request_sync(METHOD, params, 3000, buf)
    local edits, seen = {}, {}
    for _, hint in ipairs(resp and resp.result or {}) do
      local line = hint.position.line
      if line >= first and line <= last then
        for _, e in ipairs(hint.textEdits or {}) do
          local key = ("%d:%d:%d:%d:%s"):format(e.range.start.line, e.range.start.character, e.range["end"].line, e.range["end"].character, e.newText)
          if not seen[key] then
            seen[key] = true
            edits[#edits + 1] = e
          end
        end
      end
    end
    if #edits > 0 then
      vim.lsp.util.apply_text_edits(edits, buf, client.offset_encoding)
      count = count + #edits
    end
  end
  vim.notify(count == 0 and "No inlay hints to insert" or ("Inserted %d inlay hint(s)"):format(count), vim.log.levels.INFO, { title = "Inlay hints" })
end

--- Insert the hints of the current line.
function M.insert_line()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  insert(vim.api.nvim_get_current_buf(), row, row)
end

--- Insert all hints of the buffer.
function M.insert_buffer()
  local buf = vim.api.nvim_get_current_buf()
  insert(buf, 0, vim.api.nvim_buf_line_count(buf) - 1)
end

return M
