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
        magic = false, -- regex: special characters need a backslash (except ^ and $)
      },
      g = {
        autoformat = false, -- no format on save (toggle: <leader>uf buffer / <leader>uF global)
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
