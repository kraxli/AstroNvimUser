---@type LazySpec
return {
  "AstroNvim/astrolsp",
  ---@type AstroLSPOpts
  opts = {
    formatting = { format_on_save = { enabled = false } },
    mappings = {
      n = {
        ["<Leader>lu"] = {
          function() vim.lsp.buf.references() end,
          desc = "Search usage / ref.",
          cond = "textDocument/references",
        },
      },
    },
  },
}
