local prefix = "<Leader>a"
return {
  "folke/sidekick.nvim",
  -- enables = false,
  ---@type sidekick.Config
  opts = {
    cli = {
      -- lines copied from tmux for scrollback when mux is enabled; default 2000 (user request)
      mux = { dump = 20000 },
      win = {
        keys = {
          -- <c-q> hides the CLI window in terminal mode too (like the global `t` <C-q> = :q)
          stopinsert = false,
          hide_ctrl_q = { "<c-q>", "hide", mode = "nt", desc = "hide the terminal window" },
        },
      },
    },
  },
  specs = {
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        -- options = {
        --   g = {
        --     ai_accept = function()
        --       return require("sidekick").nes_jump_or_apply()
        --         or (vim.lsp.inline_completion and vim.lsp.inline_completion.get())
        --     end,
        --   },
        -- },
        cli = {
          mux = {
            enabled = true,
          },
        },
        mappings = {
          n = {
            [prefix] = { desc = " AI" },
            -- ["<C-.>"] = {
            --   function() require("sidekick.cli").toggle { filter = { installed = true } } end,
            --   desc = "Toggle AI CLI",
            -- },
            -- [prefix .. "<CR>"] = {
            --   function() require("sidekick.cli").toggle { name = "codex", focus = true } end,
            --   desc = "Toggle Codex",
            -- },
            [prefix .. "O"] = {
              function() require("sidekick.cli").toggle { name = "opencode", focus = true } end,
              desc = "Toggle OpenCode",
            },
            [prefix .. "A"] = {
              function() require("sidekick.cli").toggle { filter = { installed = true } } end,
              desc = "Toggle AI CLI",
            },
            [prefix .. "d"] = {
              function() require("sidekick.cli").close() end,
              desc = "Detach AI CLI",
            },
            [prefix .. "s"] = {
              function() require("sidekick.cli").select { filter = { installed = true } } end,
              desc = "Select an AI CLI",
            },
            [prefix .. "t"] = {
              function() require("sidekick.cli").send { msg = "{this}" } end,
              desc = "Send This to AI CLI",
            },
            [prefix .. "f"] = {
              function() require("sidekick.cli").send { msg = "{file}" } end,
              desc = "Send File to AI CLI",
            },
            [prefix .. "p"] = {
              function() require("sidekick.cli").prompt() end,
              desc = "Send Prompt to AI CLI",
            },
            [prefix .. "l"] = {
              function()
                vim.lsp.enable("copilot", not vim.lsp.is_enabled "copilot")
                require("astrocore").notify(
                  "Copilot LSP " .. (vim.lsp.is_enabled "copilot" and "enabled" or "disabled")
                )
              end,
              desc = "Toggle Copilot LSP",
            },
            [prefix .. "P"] = {
              function()
                require("snacks").picker.files {
                  cmd = "rg",
                  ignored = true,
                  auto_confirm = true,
                  args = { "-g", "PLAN.md", "-g", "PLAN.*.md" },
                }
              end,
              desc = "Select an agent plan",
            },
          },
          x = {
            [prefix] = { desc = " AI" },
            [prefix .. "t"] = {
              function() require("sidekick.cli").send { msg = "{this}" } end,
              desc = "Send This to AI CLI",
            },
            [prefix .. "v"] = {
              function() require("sidekick.cli").send { msg = "{selection}" } end,
              desc = "Send Selection to AI CLI",
            },
            [prefix .. "p"] = {
              function() require("sidekick.cli").prompt() end,
              desc = "Send Prompt to AI CLI",
            },
            ["<C-.>"] = {
              function() require("sidekick.cli").toggle { filter = { installed = true } } end,
              desc = "Toggle AI CLI",
            },
          },
          t = {
            ["<C-.>"] = {
              function() require("sidekick.cli").toggle { filter = { installed = true } } end,
              desc = "Toggle AI CLI",
            },
          },
          i = {
            -- ["<C-CR>"] = {
            --   function()
            --     if vim.lsp.inline_completion and vim.lsp.inline_completion.get() then return end
            --     return "<C-CR>"
            --   end,
            --   expr = true,
            --   desc = "Accept inline completion",
            -- },
            ["<C-.>"] = {
              function() require("sidekick.cli").toggle { filter = { installed = true } } end,
              desc = "Toggle AI CLI",
            },
          },
        },
      },
    },
    {
      "AstroNvim/astrolsp",
      ---@type AstroLSPOpts
      opts = {
        features = { inline_completion = false },  -- MH: true (ghost text comes from copilot.lua)
        servers = { "copilot" }, -- Copilot LSP for sidekick NES (kraxli/sidekick.lua: nes.enabled)
      },
    },
    {
      "WhoIsSethDaniel/mason-tool-installer.nvim",
      opts = { ensure_installed = { "copilot-language-server" } },
    },
  },
}
