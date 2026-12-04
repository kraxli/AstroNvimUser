---@type LazySpec
return {
  "HiPhish/rainbow-delimiters.nvim",
  submodules = false,
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  event = "User AstroFile",
  main = "rainbow-delimiters.setup",
  opts = {
    -- not in markdown notes: the markdown query is empty (only fenced code blocks would be coloured),
    -- but attaching parses every injected block and compiles a query per injected language on open.
    -- quarto (code-centric) keeps it.
    condition = function(bufnr)
      local buf_utils = require "astrocore.buffer"
      return buf_utils.is_valid(bufnr) and not buf_utils.is_large(bufnr) and vim.bo[bufnr].filetype ~= "markdown"
    end,
  },
  specs = {
    {
      "AstroNvim/astrocore",
      opts = {
        mappings = {
          n = {
            ["<Leader>u("] = {
              function()
                local bufnr = vim.api.nvim_get_current_buf()
                require("rainbow-delimiters").toggle(bufnr)
                require("astrocore").notify(
                  string.format(
                    "Buffer rainbow delimeters %s",
                    require("rainbow-delimiters").is_enabled(bufnr) and "on" or "off"
                  )
                )
              end,
              desc = "Toggle rainbow delimeters (buffer)",
            },
          },
        },
      },
    },
  },
}
