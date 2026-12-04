-- which-key popup position: set `vim.g.whichkey_layout` before lazy.nvim starts (e.g. in
-- lua/user/settings.lua), takes effect on restart:
--   "side"    floating window in the bottom-right corner, one entry per line (LazyVim, default)
--   "bottom"  full-width panel at the bottom, several columns (AstroNvim)
-- popup cursor (lua/kraxli/whichkey.lua): <Down>/<C-j> + <Up>/<C-k> move, <CR>/<Right>/<C-l> run,
-- <Left>/<C-h> back. In visual mode the plain arrows move the text cursor as usual and the
-- <C-arrows> extend a blockwise selection (plugins/astrocore.lua); use <C-j>/<C-k>/<C-l>/<C-h>
-- there (<C-arrows> still work in sub-groups, e.g. after <leader>). The cursor needs the single-column "side" layout; with
-- "bottom", <Down>/<Up> scroll the popup.
local layouts = { side = "helix", bottom = "classic" }

---@type LazySpec
return {
  "folke/which-key.nvim",
  init = function()
    require("astrocore").on_load("which-key.nvim", function() require("kraxli.whichkey").setup() end)
  end,
  opts = {
    preset = layouts[vim.g.whichkey_layout or "side"] or "helix",
    plugins = { spelling = { enabled = false } }, -- z= uses the snacks spelling picker (kraxli/snacks.lua)
    -- popup after 300 ms (which-key default 200; same as the LazyVim config); plugin popups (marks, registers) instant
    delay = function(ctx) return ctx.plugin and 0 or 300 end,
  },
}
