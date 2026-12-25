-- flash.nvim, set up like the LazyVim config (~/.config/nvim): jump on gs, treesitter on gS (s / S stay free
-- for vim-sandwich), remote r (operator-pending), treesitter search R, <C-s> toggles flash in / and ? search.
-- LazyVim's <C-Space> treesitter selection is left out: <C-Space> toggles checkboxes here (kraxli/writing.lua).
---@type LazySpec
return {
  "folke/flash.nvim",
  event = "VeryLazy",
  ---@type Flash.Config
  opts = {},
  -- stylua: ignore
  keys = {
    { "gs", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
    { "gS", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
    { "r", mode = "o", function() require("flash").remote() end, desc = "Remote Flash" },
    { "R", mode = { "o", "x" }, function() require("flash").treesitter_search() end, desc = "Treesitter Search" },
    { "<C-s>", mode = { "c" }, function() require("flash").toggle() end, desc = "Toggle Flash Search" },
  },
}
