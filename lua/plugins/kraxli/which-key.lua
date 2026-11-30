---@type LazySpec
return {
  "folke/which-key.nvim",
  -- popup cursor: <Down>/<C-j> + <Up>/<C-k> move, <CR>/<Right>/<C-l> run, <Left>/<C-h> back
  -- (lua/kraxli/whichkey.lua)
  init = function()
    require("astrocore").on_load("which-key.nvim", function() require("kraxli.whichkey").setup() end)
  end,
  opts = {
    plugins = { spelling = { enabled = false } }, -- z= uses the snacks spelling picker (kraxli/snacks.lua)
  },
}
