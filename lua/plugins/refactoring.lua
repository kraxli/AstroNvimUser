-- refactoring.nvim, set up like the LazyVim config (LazyVim extra editor.refactoring, keys on <Leader>R because
-- <Leader>r is the REPL). AstroNvim's "Rename file" (<Leader>R) moves to <Leader>Rn.
local function r() return require "refactoring" end
local function debug() return require "refactoring.debug" end

---@type LazySpec
return {
  { "lewis6991/async.nvim", lazy = true },
  {
    "ThePrimeagen/refactoring.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {},
    -- stylua: ignore
    keys = {
      { "<Leader>Rs", function() return r().select_refactor() end, mode = { "n", "x" }, desc = "Select Refactor" },
      { "<Leader>Ri", function() return r().inline_var() end, mode = { "n", "x" }, desc = "Inline Variable", expr = true },
      { "<Leader>RP", function() return debug().print_loc { output_location = "below" } end, desc = "Debug Print Location", expr = true },
      { "<Leader>Rp", function() return debug().print_var { output_location = "below" } .. "iw" end, mode = { "n", "x" }, desc = "Debug Print Variable", expr = true },
      { "<Leader>Rc", function() return debug().cleanup { restore_view = true } .. "ag" end, desc = "Debug Cleanup", expr = true },
      { "<Leader>Rf", function() return r().extract_func() end, mode = { "n", "x" }, desc = "Extract Function", expr = true },
      { "<Leader>RF", function() return r().extract_func_to_file() end, mode = { "n", "x" }, desc = "Extract Function To File", expr = true },
      { "<Leader>Rx", function() return r().extract_var() end, mode = { "n", "x" }, desc = "Extract Variable", expr = true },
    },
    specs = {
      {
        "AstroNvim/astrocore",
        ---@param opts AstroCoreOpts
        opts = function(_, opts)
          local maps = opts.mappings
          maps.n["<Leader>R"] = { desc = "󰑕 Refactor" }
          maps.x = maps.x or {}
          maps.x["<Leader>R"] = { desc = "󰑕 Refactor" }
          maps.n["<Leader>Rn"] = { function() require("astrocore").rename_file() end, desc = "Rename file" }
        end,
      },
    },
  },
}
