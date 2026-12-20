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
        -- insert inlay hints (basedpyright: types, argument names) into the buffer: kraxli/inlay_hints.lua
        ["<Leader>lt"] = {
          function() require("kraxli.inlay_hints").insert_line() end,
          desc = "Insert inlay hints (line)",
          cond = "textDocument/inlayHint",
        },
        ["<Leader>lT"] = {
          function() require("kraxli.inlay_hints").insert_buffer() end,
          desc = "Insert inlay hints (buffer)",
          cond = "textDocument/inlayHint",
        },
      },
    },
  },
}
