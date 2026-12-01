---@type LazySpec
return {
  "folke/which-key.nvim",
  -- popup cursor: <Down>/<C-j> + <Up>/<C-k> move, <CR>/<Right>/<C-l> run, <Left>/<C-h> back
  -- (lua/kraxli/whichkey.lua)
  init = function()
    require("astrocore").on_load("which-key.nvim", function() require("kraxli.whichkey").setup() end)
  end,
  opts = {
    -- one entry per line (as in LazyVim); the cursor needs a single-column popup, with the
    -- multi-column "classic" layout (AstroNvim default) <Down>/<Up> only scroll
    preset = "helix",
    plugins = { spelling = { enabled = false } }, -- z= uses the snacks spelling picker (kraxli/snacks.lua)
  },
}
