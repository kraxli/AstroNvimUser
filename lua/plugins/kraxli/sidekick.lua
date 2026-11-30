-- sidekick.nvim on top of sidekick.lua: AI CLI tools (Claude, Gemini, Antigravity, Copilot) on <Leader>a
local prefix = "<Leader>a"

---@type LazySpec
return {
  "folke/sidekick.nvim",
  ---@type sidekick.Config
  opts = {
    nes = {
      enabled = false,
      debounce = 200,
      diff = { inline = "words", show = "always" },
      signs = true,
      jumplist = true,
    },
    cli = {
      watch = true,
      mux = { enabled = true },
      tools = {
        claude = { cmd = { "claude" } },
        gemini = { cmd = { "gemini" } },
        antigravity = {
          cmd = { "agy" },
          is_proc = "\\<agy\\>",
          url = "https://github.com/google-gemini/antigravity",
          resume = { "--continue" },
          continue = { "--continue" },
          format = function(text)
            require("sidekick.text").transform(
              text,
              function(str) return str:gsub("([^%w/_%.%-])", "\\%1") end,
              "SidekickLocFile"
            )
          end,
        },
        copilot = { cmd = { "copilot", "--banner", "--allow-tool", "write" } },
      },
    },
  },
  specs = {
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        autocmds = {
          -- the CLI gets <Esc> itself (the global terminal <Esc> would leave terminal mode)
          sidekick_esc = {
            {
              event = "FileType",
              pattern = "sidekick_terminal",
              desc = "Pass <Esc> through to the sidekick CLI",
              callback = function(args)
                vim.keymap.set("t", "<Esc>", "<Esc>", { buffer = args.buf, nowait = true, desc = "Send <Esc> to CLI" })
              end,
            },
          },
        },
        mappings = {
          n = {
            [prefix .. "<CR>"] = {
              function() require("sidekick.cli").toggle { filter = { installed = true } } end,
              desc = "Toggle AI CLI",
            },
            [prefix .. "g"] = {
              function() require("sidekick.cli").toggle { name = "gemini", focus = true } end,
              desc = "Toggle Gemini",
            },
            [prefix .. "C"] = {
              function() require("sidekick.cli").toggle { name = "claude", focus = true } end,
              desc = "Toggle Claude",
            },
            [prefix .. "a"] = {
              function() require("sidekick.cli").toggle { name = "antigravity", focus = true } end,
              desc = "Toggle Antigravity (agy)",
            },
            [prefix .. "c"] = {
              function() require("sidekick.cli").toggle { name = "copilot", focus = true } end,
              desc = "Toggle Copilot CLI",
            },
          },
          i = {
            ["<M-CR>"] = {
              function()
                if vim.lsp.inline_completion and vim.lsp.inline_completion.get() then return end
                return "<M-CR>"
              end,
              expr = true,
              desc = "Accept inline completion",
            },
          },
        },
      },
    },
    {
      "WhoIsSethDaniel/mason-tool-installer.nvim",
      optional = true,
      opts = function(_, opts)
        opts.ensure_installed = opts.ensure_installed or {}
        if not vim.tbl_contains(opts.ensure_installed, "copilot-language-server") then
          table.insert(opts.ensure_installed, "copilot-language-server")
        end
      end,
    },
  },
}
