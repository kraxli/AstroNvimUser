-- nvim-treesitter-context, set up like the LazyVim config (extra ui.treesitter-context): the enclosing
-- function / class stays at the top of the window, toggle <Leader>ut. AstroNvim's "Toggle tabline" moves to
-- <Leader>uT.
local function toggle()
  local tsc = require "treesitter-context"
  if tsc.enabled() then
    tsc.disable()
  else
    tsc.enable()
  end
  vim.notify((tsc.enabled() and "Enabled" or "Disabled") .. " Treesitter Context", vim.log.levels.INFO, { title = "Toggle" })
end

---@type LazySpec
return {
  "nvim-treesitter/nvim-treesitter-context",
  event = "User AstroFile",
  opts = { mode = "cursor", max_lines = 3 },
  specs = {
    {
      "AstroNvim/astrocore",
      ---@param opts AstroCoreOpts
      opts = function(_, opts)
        local maps = opts.mappings
        maps.n["<Leader>ut"] = { toggle, desc = "Toggle treesitter context" }
        maps.n["<Leader>uT"] = { function() require("astrocore.toggles").tabline() end, desc = "Toggle tabline" }
      end,
    },
  },
}
