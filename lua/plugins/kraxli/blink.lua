local is_win = require("kraxli.os").is_win

---@type LazySpec
return {
  "saghen/blink.cmp",
  version = "1.*",
  opts = {
    fuzzy = {
      implementation = is_win and "lua" or "prefer_rust",
      prebuilt_binaries = { extra_curl_args = is_win and { "-k", "--insecure", "--ssl-no-revoke" } or {} },
    },
    keymap = {
      ["<C-k>"] = { "select_prev", "fallback" },
      ["<C-j>"] = { "select_next", "fallback" },
    },
    sources = {
      providers = {
        cmdline = {
          -- typing a command name: complete from 2 characters; arguments: right away
          min_keyword_length = function(ctx)
            if ctx.mode == "cmdline" and string.find(ctx.line, " ") == nil then return 2 end
            return 0
          end,
        },
      },
    },
    completion = { ghost_text = { enabled = true } },
    cmdline = {
      enabled = true,
      completion = { menu = { auto_show = true }, ghost_text = { enabled = true } },
      keymap = {
        ["<Up>"] = { "select_prev", "fallback" },
        ["<C-k>"] = { "select_prev", "fallback" },
        ["<Down>"] = { "select_next", "fallback" },
        ["<C-j>"] = { "select_next", "fallback" },
        ["<Tab>"] = { "show", "accept", "fallback" },
        ["<Left>"] = { "cancel", "fallback" },
        ["<Esc>"] = { "cancel", "fallback" },
        ["<CR>"] = { "fallback" }, -- run the command line as typed
        ["<Right>"] = {
          function(cmp)
            -- inside the line: move the cursor (close the menu first); only at the end of the line
            -- <Right> completes: accept the ghost text, else show the menu and insert the first item
            if vim.fn.getcmdpos() <= #vim.fn.getcmdline() then
              if cmp.is_menu_visible() then cmp.hide() end
              return
            end
            if cmp.is_ghost_text_visible() and not cmp.is_menu_visible() then return cmp.accept() end
            return cmp.show_and_insert() or cmp.cancel()
          end,
          "fallback",
        },
      },
    },
  },
  specs = {
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        options = {
          g = {
            -- <Tab> in blink.lua: sidekick NES (only with vim.g.kraxli_tab_nes, kraxli/astrocore.lua), else accept a
            -- visible copilot suggestion, else an LSP inline completion
            ai_accept = function()
              if vim.g.kraxli_tab_nes and package.loaded["sidekick"] and require("sidekick").nes_jump_or_apply() then
                return true
              end
              if require("copilot.suggestion").is_visible() then
                require("kraxli.utils").create_undo()
                require("copilot.suggestion").accept()
                return true
              end
              return (vim.lsp.inline_completion and vim.lsp.inline_completion.get())
            end,
          },
        },
      },
    },
  },
}
