-- yanky.nvim only as yank history (same as ~/.config/nvim): <Leader>fy = picker over the last yanks (also
-- kept across restarts, shada). y / p / P / [y / ]y … stay Neovim's own keys.
---@type LazySpec
return {
  "gbprod/yanky.nvim",
  event = "User AstroFile", -- record yanks from the start
  opts = {
    ring = { history_length = 100, storage = "shada" },
    system_clipboard = { sync_with_ring = not vim.env.SSH_CONNECTION }, -- external copies join the history
    highlight = { on_put = false, on_yank = false },
  },
  keys = {
    { "<Leader>fy", function() require("snacks").picker.yanky() end, mode = { "n", "x" }, desc = "Yank history" },
  },
}
