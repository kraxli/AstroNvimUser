-- copilot.lua ghost-text suggestions (based on astrocommunity completion/copilot-lua-cmp).
-- Accept with <Tab> (blink.lua / ai_accept in kraxli/blink.lua); the other keys are below.

--- blink keymap command: run a copilot.suggestion action if a suggestion is visible
local function copilot_action(action)
  return function()
    local copilot = require "copilot.suggestion"
    if copilot.is_visible() then
      copilot[action]()
      return true -- handled: skip the next commands
    end
  end
end

---@type LazySpec
return {
  "zbirenbaum/copilot.lua",
  event = "User AstroFile",
  cmd = "Copilot",
  opts = {
    panel = { enabled = false },
    suggestion = {
      enabled = true,
      auto_trigger = true,
      hide_during_completion = true,
      debounce = 15,
      trigger_on_accept = true,
      keymap = {
        accept = false, -- <Tab> via blink
        accept_word = "<M-w>",
        accept_line = "<M-l>",
        next = "<M-]>",
        prev = "<M-[>",
        dismiss = "<C-]>",
        toggle_auto_trigger = false,
      },
    },
    nes = { enabled = false },
    -- never attach to files on vim.g.kraxli_ai_ignore (lua/user/settings.lua)
    should_attach = function(buf, name) return require("kraxli.ai_guard").copilot_should_attach(buf, name) end,
  },
  specs = {
    {
      "saghen/blink.cmp",
      optional = true,
      opts = function(_, opts)
        opts.keymap["<M-Down>"] = { copilot_action "next" }
        opts.keymap["<M-Up>"] = { copilot_action "prev" }
        opts.keymap["<M-w>"] = { copilot_action "accept_word" }
        opts.keymap["<M-j>"] = { copilot_action "accept_line", "select_next", "fallback" }
        opts.keymap["<M-k>"] = { copilot_action "dismiss", "select_prev", "fallback" }
        opts.keymap["<M-c>"] = { copilot_action "dismiss" }
        opts.keymap["<M-a>"] = { copilot_action "toggle_auto_trigger" }
      end,
    },
    {
      "nvim-mini/mini.icons",
      opts = function(_, opts)
        opts.lsp = opts.lsp or {}
        opts.lsp.copilot = { glyph = "\239\132\147", hl = "MiniIconsAzure" } -- nf-fa-github
      end,
    },
  },
}
