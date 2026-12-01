-- noice: messages -> nvim-notify popups, prompts (e.g. ":q" -> "Save changes? [Y]es, (N)o, (C)ancel")
-- -> centered "confirm" popup. Cmdline stays at the bottom; LSP hover/signature/progress untouched.
-- (Lua calls to vim.fn.confirm are already handled by lua/kraxli/confirm_popup.lua.)
---@type LazySpec
return {
  "folke/noice.nvim",
  enabled = false,
  event = "VeryLazy",
  opts = {
    cmdline = { view = "cmdline" },
    messages = { enabled = true, view = "notify", view_error = "notify", view_warn = "notify" },
    popupmenu = { enabled = false }, -- keep blink.cmp for the cmdline completion
    lsp = {
      progress = { enabled = false },
      hover = { enabled = false },
      signature = { enabled = false },
      message = { enabled = false },
    },
    presets = { long_message_to_split = true }, -- very long output (e.g. :messages, :lua =...) in a split
    views = {
      notify = { timeout = 3000 }, -- nvim-notify's own timeout is 0 (sticky), see nvim-notify.lua
      confirm = { position = { row = "50%", col = "50%" } },
    },
    routes = {
      { filter = { event = "msg_show", find = "%d+L,%s%d+B" }, view = "mini" }, -- "written" messages
      { filter = { event = "msg_show", find = "^%d+ more lines" }, opts = { skip = true } },
      { filter = { event = "msg_show", find = "^%d+ fewer lines" }, opts = { skip = true } },
      { filter = { event = "msg_show", find = "^%d+ lines yanked" }, opts = { skip = true } },
      { filter = { find = "lspconfig.*deprecated" }, opts = { skip = true } },
    },
  },
  specs = {
    { "rcarriga/nvim-notify", init = false, config = true },
    {
      "catppuccin",
      optional = true,
      ---@type CatppuccinOptions
      opts = { integrations = { noice = true } },
    },
  },
}
