-- sidekick.nvim on top of sidekick.lua: AI CLI tools (Claude, Gemini, Antigravity, Copilot) on <Leader>a
local prefix = "<Leader>a"

---@type LazySpec
return {
  "folke/sidekick.nvim",
  event = "User AstroFile", -- NES listens for edits from the start (otherwise sidekick loads only on its keys)
  ---@type sidekick.Config
  opts = {
    nes = {
      enabled = true, -- needs the Copilot LSP (astrolsp server in plugins/sidekick.lua)
      debounce = 200,
      diff = { inline = "words", show = "always" },
      signs = true,
      jumplist = true,
    },
    cli = {
      watch = true,
      mux = { enabled = false, dump = 20000 },
      tools = {
        -- vim.g.kraxli_ai_ignore as Claude Code permission deny rules (`--settings`)
        claude = { cmd = require("kraxli.ai_guard").claude_cmd { "claude" } },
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
  config = function(_, opts)
    require("sidekick").setup(opts)
    require("kraxli.ai_guard").setup_sidekick() -- no context from files on vim.g.kraxli_ai_ignore
  end,
  -- the Copilot LSP (NES) skips files on the ignore list
  init = function() require("kraxli.ai_guard").setup_lsp() end,
  specs = {
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        autocmds = {
          -- the CLI gets <Esc> itself (the global terminal <Esc> would leave terminal mode);
          -- <Esc><Esc> enters normal mode
          sidekick_esc = {
            {
              event = "FileType",
              pattern = "sidekick_terminal",
              desc = "Pass <Esc> through to the sidekick CLI",
              callback = function(args) require("kraxli.term").esc_passthrough(args.buf) end,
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
            -- <Tab>: NES jump/apply only with vim.g.kraxli_tab_nes (kraxli/astrocore.lua), else the normal <Tab> (= <C-i>)
            ["<Tab>"] = {
              function()
                if vim.g.kraxli_tab_nes and package.loaded["sidekick"] and require("sidekick").nes_jump_or_apply() then
                  return
                end
                vim.api.nvim_feedkeys(vim.keycode "<Tab>", "n", false)
              end,
              desc = "Next edit suggestion (if g:kraxli_tab_nes)",
            },
            [prefix .. "e"] = {
              function()
                if not require("sidekick.nes").apply() then
                  vim.notify("No NES suggestion", vim.log.levels.INFO, { title = "Sidekick" })
                end
              end,
              desc = "Apply NES",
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
