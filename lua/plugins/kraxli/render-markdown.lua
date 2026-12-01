-- render-markdown (render-markdown.lua): also loaded in quarto buffers; no heading icons;
-- checkbox icons for [ ], [x] and the custom states of lua/kraxli/utils.lua ([.] [o] [O] [/] [>] …)
---@type LazySpec
return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = function() return { "markdown", "quarto" } end, -- replaces the ft list of render-markdown.lua
  opts = function(_, opts)
    local custom = {}
    for _, box in ipairs(require("kraxli.utils")._checkboxes) do
      if box.hl then
        custom["kraxli_" .. box.label:gsub("%W", "_")] =
          { raw = "[" .. box.char .. "]", rendered = box.icon .. " ", highlight = box.hl }
      end
    end
    return vim.tbl_deep_extend("force", opts, {
      checkbox = { enabled = true, custom = custom },
      heading = { sign = false, icons = {} },
    })
  end,
  specs = {
    {
      "catppuccin",
      optional = true,
      ---@type CatppuccinOptions
      opts = { integrations = { render_markdown = true } },
    },
  },
}
