-- JSON5 parser, used by AstroNvim's nvim-dap config for .vscode/launch.json (falls back to vim.json)
---@type LazySpec
return {
  "Joakker/lua-json5",
  enabled = require("kraxli.os").is_unix,
  build = "./install.sh",
}
