-- render-markdown (render-markdown.lua): also loaded in quarto buffers; no checkboxes / heading icons
---@type LazySpec
return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = function() return { "markdown", "quarto" } end, -- replaces the ft list of render-markdown.lua
  opts = {
    checkbox = { enabled = false },
    heading = { sign = false, icons = {} },
  },
  specs = {
    {
      "catppuccin",
      optional = true,
      ---@type CatppuccinOptions
      opts = { integrations = { render_markdown = true } },
    },
  },
}
