-- Web links in markdown / org (lua/kraxli/links.lua); a URL in the clipboard is filled in:
--   ))            insert mode, at the start of a word: link snippet, text first, then URL
--                 markdown [text](url)   org [[url][text]]
--   <Leader>zL    visual: turn the selection (on one line) into a link
-- No insert mapping (`)` would wait for 'timeoutlen'): the second `)` is replaced as it is typed,
-- so `(foo (bar))` is left alone.

--- `))` trigger for buffer `buf`
local function setup_trigger(buf)
  local links = require "kraxli.links"
  vim.api.nvim_create_autocmd("InsertCharPre", {
    group = vim.api.nvim_create_augroup("kraxli_web_links_" .. buf, { clear = true }),
    buffer = buf,
    callback = function()
      if vim.v.char ~= ")" then return end
      local before = vim.api.nvim_get_current_line():sub(1, vim.fn.col "." - 1)
      if not links.is_trigger(before) then return end
      vim.v.char = ""
      local ft = vim.bo[buf].filetype
      vim.schedule(function()
        local row, col = unpack(vim.api.nvim_win_get_cursor(0))
        vim.api.nvim_buf_set_text(0, row - 1, col - 1, row - 1, col, {}) -- drop the first `)`
        vim.api.nvim_win_set_cursor(0, { row, col - 1 })
        require("mini.snippets").default_insert { body = links.body(ft, links.clipboard_url()) }
      end)
    end,
  })
end

--- visual <Leader>zL: selection -> link (URL from the clipboard, else a snippet asks for it)
local function link_from_selection()
  local links = require "kraxli.links"
  vim.cmd "normal! \27" -- leave visual mode: sets '< and '>
  local s, e = vim.api.nvim_buf_get_mark(0, "<"), vim.api.nvim_buf_get_mark(0, ">")
  if s[1] ~= e[1] then return vim.notify("Select text on one line", vim.log.levels.WARN) end
  local line = vim.api.nvim_get_current_line()
  local e_col = math.min(#line, e[2] + #(vim.fn.strcharpart(line:sub(e[2] + 1), 0, 1))) -- end of the last char
  local text = line:sub(s[2] + 1, e_col)
  local ft, url = vim.bo.filetype, links.clipboard_url()
  if url then
    vim.api.nvim_buf_set_text(0, s[1] - 1, s[2], s[1] - 1, e_col, { links.text(ft, url, text) })
    return
  end
  vim.api.nvim_buf_set_text(0, s[1] - 1, s[2], s[1] - 1, e_col, {})
  vim.api.nvim_win_set_cursor(0, { s[1], s[2] })
  vim.cmd(s[2] >= #vim.api.nvim_get_current_line() and "startinsert!" or "startinsert")
  vim.schedule(function() require("mini.snippets").default_insert { body = links.body(ft, nil, text) } end)
end

---@type LazySpec
return {
  "nvim-mini/mini.snippets",
  specs = {
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        autocmds = {
          web_links = {
            {
              event = "FileType",
              pattern = { "markdown", "org" },
              desc = "Web link snippet on )) and visual <Leader>zL",
              callback = function(args)
                setup_trigger(args.buf)
                vim.keymap.set(
                  "x",
                  "<Leader>zL",
                  link_from_selection,
                  { buffer = args.buf, desc = "Web link from selection" }
                )
              end,
            },
          },
        },
      },
    },
  },
}
