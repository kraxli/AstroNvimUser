---@type LazySpec
return {
  "mikesmithgh/kitty-scrollback.nvim",
  dependencies = { "AstroNvim/astrocore" },
  cmd = { "KittyScrollbackGenerateKittens", "KittyScrollbackCheckHealth", "KittyScrollbackGenerateCommandLineEditing" },
  event = "User KittyScrollbackLaunch",
  opts = {},
}
