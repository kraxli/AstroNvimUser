---@type LazySpec

local prefix = "<leader>v"

return {
  "linux-cultist/venv-selector.nvim",
  -- branch = "regexp",

  specs = {
    {
      "AstroNvim/astrocore",
      opts = {
        mappings = {
          n = {
            [prefix] = { desc = "Environment" }, -- group only: no mapping on <leader>v itself
            [prefix .. "v"] = { "<Cmd>VenvSelect<CR>", desc = "Activate virtual environment" },
          },
        },
      },
    },
  },
}
