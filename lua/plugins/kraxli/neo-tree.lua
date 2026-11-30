---@type LazySpec
return {
  "nvim-neo-tree/neo-tree.nvim",
  specs = {
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        mappings = {
          n = {
            -- AstroNvim's explorer-focus toggle moves from <Leader>o (orgmode) to <Leader>E
            ["<Leader>E"] = {
              function()
                if vim.bo.filetype == "neo-tree" then
                  vim.cmd.wincmd "p"
                else
                  vim.cmd.Neotree "focus"
                end
              end,
              desc = "Toggle Explorer Focus",
            },
          },
        },
      },
    },
  },
}
