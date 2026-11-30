-- venv-selector (venv-selector.lua): <leader>vv activates a virtual environment
local prefix = "<leader>v"

---@type LazySpec
return {
  "linux-cultist/venv-selector.nvim",
  specs = {
    {
      "AstroNvim/astrocore",
      opts = {
        mappings = {
          n = {
            [prefix] = { desc = "Environment" },
            [prefix .. "v"] = { "<Cmd>VenvSelect<CR>", desc = "Activate virtual environment" },
          },
        },
      },
    },
  },
}
