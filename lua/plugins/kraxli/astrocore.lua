-- Options, globals and filetypes on top of astrocore.lua.
-- Keymaps: kraxli/mappings.lua, autocmds: kraxli/autocmds.lua, diagnostics: kraxli/diagnostics.lua.
---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    options = {
      opt = {
        relativenumber = false,
        -- magic = false dropped (user request, 2026-12-27): Neovim's runtime (help pages) and plugins assume 'magic';
        -- for a literal search of one pattern start it with \V (e.g. /\Va.b*c), \M = old nomagic rules
      },
      g = {
        autoformat = false, -- no format on save (toggle: <leader>uf buffer / <leader>uF global)
        -- <Tab> applies sidekick NES suggestions (normal + insert, like LazyVim's default); off: <Tab> = snippet /
        -- copilot / <Tab>, NES via <Leader>ae. Read on each <Tab>: `:let g:kraxli_tab_nes = v:true` switches at runtime.
        kraxli_tab_nes = false,
        python_host_prog = require("kraxli.os").is_unix and "/usr/bin/python" or nil,
        python3_host_prog = require("kraxli.os").is_unix and "/usr/bin/python3"
          or "C:/ProgramData/Anaconda3-5.2.0/python.exe",
      },
    },
    filetypes = {
      extension = {
        qmd = "quarto",
        rmd = "quarto",
        Rmd = "quarto",
      },
    },
  },
}
