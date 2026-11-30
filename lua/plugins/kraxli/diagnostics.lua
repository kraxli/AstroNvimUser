---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    features = {
      diagnostics = { virtual_text = true, virtual_lines = false }, -- state on startup
    },
    -- passed to vim.diagnostic.config() (:h vim.diagnostic.Opts)
    diagnostics = {
      virtual_text = { current_line = true, severity = { min = vim.diagnostic.severity.HINT } },
      virtual_lines = false,
      underline = false,
      severity_sort = true,
    },
  },
}
