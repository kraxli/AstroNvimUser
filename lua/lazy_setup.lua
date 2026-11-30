require("lazy").setup({
  {
    "AstroNvim/AstroNvim",
    version = "^6", -- Remove version tracking to elect for nightly AstroNvim
    -- import = "astronvim.plugins",
    -- opts = { -- AstroNvim options must be set here with the `import` key
    --   mapleader = " ", -- This ensures the leader key must be configured before Lazy is set up
    --   maplocalleader = ",", -- This ensures the localleader key must be configured before Lazy is set up
    --   icons_enabled = true, -- Set to false to disable icons (if no Nerd Font is available)
    --   pin_plugins = nil, -- Default will pin plugins when tracking `version` of AstroNvim, set to true/false to override
    --   update_notifications = true, -- Enable/disable notification about running `:Lazy update` twice to update pinned plugins
    -- },
  },
  -- { import = "community" },
  { import = "base" },
  { import = "plugins" },
  { import = "plugins.kraxli" }, -- kraxli: own specs / overrides (lua/plugins/kraxli/), merged after Micah's
  -- { import = "commands" },
} --[[@as LazySpec]], {
  dev = {
    ---@param plugin LazyPlugin
    path = function(plugin)
      local dir = plugin.url:match "^https://(.*)%.git$"
      return dir and vim.env.GIT_PATH and vim.env.GIT_PATH .. "/" .. dir or "~/projects/" .. plugin.name
    end,
    patterns = {
      -- "AstroNvim", -- local AstroNvim
    },
  },
  defaults = { lazy = true },
  diff = { cmd = "terminal_git" },

  install = { colorscheme = { "catppuccin", "astrodark", "habamax" } },
  lockfile = vim.fn.stdpath "data" .. "/lazy-lock.json",
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "zipPlugin",
      },
    },
  },
  ui = { backdrop = 100 },
} --[[@as LazyConfig]])
