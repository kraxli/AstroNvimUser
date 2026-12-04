-- Plugin-free autocmds. Autocmds that belong to a plugin live in that plugin's file.
local kos = require "kraxli.os"
local utils = function() return require "kraxli.utils" end

--- buffer-local keymap helper
local function bmap(buf, mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc }) end

---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    autocmds = {
      -- replaces astrocore.lua's auto_spell (same group): adds German spelling
      auto_spell = {
        {
          event = "FileType",
          desc = "Wrap, spell (de_ch, en) for text documents",
          pattern = { "gitcommit", "markdown", "markdown.*", "text", "plaintex" },
          callback = function()
            vim.opt_local.wrap = true
            vim.opt_local.spell = true
            vim.opt_local.spelllang = "de_ch,en"
          end,
        },
      },
      auto_term_insert = {
        {
          event = { "BufWinEnter", "WinEnter", "TermOpen" },
          desc = "Enter terminals in insert mode",
          pattern = "term://*",
          command = "startinsert",
        },
      },
      -- lazygit handles <Esc> itself (the global terminal <Esc> would leave terminal mode);
      -- <Esc><Esc> enters normal mode
      auto_lazygit_esc = {
        {
          event = "TermOpen",
          desc = "Pass <Esc> through to lazygit",
          callback = function(args)
            if vim.api.nvim_buf_get_name(args.buf):find("lazygit", 1, true) then
              require("kraxli.term").esc_passthrough(args.buf)
            end
          end,
        },
      },
      -- `q` closes file buffers (`Q` records macros); special buffers get the close keys below
      auto_q_close = {
        {
          event = "BufWinEnter",
          desc = "q deletes the buffer",
          callback = function(args)
            if vim.bo[args.buf].buftype == "" then
              bmap(args.buf, "n", "q", function() require("astrocore.buffer").close(args.buf) end, "Delete buffer")
            end
          end,
        },
      },
      auto_special_close = {
        {
          event = "FileType",
          desc = "q / C / <C-q> close special buffers",
          pattern = { "qf", "help", "man", "rdoc", "OverseerOutput", "toggleterm" },
          callback = function(args)
            bmap(args.buf, "n", "q", "<Cmd>quit!<CR>", "Close")
            bmap(args.buf, "n", "C", "<Cmd>bd!<CR>", "Terminate")
            bmap(args.buf, "n", "<C-q>", "<Cmd>quit!<CR>", "Close")
            bmap(args.buf, "i", "<C-q>", "<Esc><Cmd>quit!<CR>", "Close")
          end,
        },
        {
          event = "TermOpen",
          desc = "C / <C-q> close terminal buffers",
          callback = function(args)
            bmap(args.buf, "n", "C", "<Cmd>bd!<CR>", "Terminate")
            bmap(args.buf, "n", "<C-q>", "<Cmd>quit!<CR>", "Close terminal")
          end,
        },
      },
      auto_vd_cache = {
        {
          event = "TermClose",
          desc = "Clear the visidata parquet cache",
          callback = function()
            if kos.is_win then
              os.execute("powershell -Command \"Remove-Item -Path '" .. dir_vd_temp .. "*.*' -Recurse -Force\"")
            else
              os.execute("rm -rf " .. dir_vd_temp .. "*")
            end
          end,
        },
      },
      auto_text_files = {
        {
          event = "FileType",
          desc = "Pandoc commands and header promote/demote",
          pattern = { "markdown", "tex", "text", "org" },
          callback = function(args)
            for name, ext in pairs { Pandoc2Docx = "docx", Pandoc2Html = "html", Pandoc2Pdf = "pdf" } do
              vim.api.nvim_buf_create_user_command(
                args.buf,
                name,
                function() utils().pandoc2(ext) end,
                { desc = "pandoc -> " .. ext }
              )
            end
            bmap(args.buf, "n", "<Leader>zh", function() require("kraxli.text").header_promote() end, "Header promote")
            bmap(args.buf, "n", "<Leader>zH", function() require("kraxli.text").header_demote() end, "Header demote")
          end,
        },
      },
      auto_prose_diagnostics = {
        {
          event = { "FileType", "BufWinEnter" },
          desc = "No diagnostics in prose buffers",
          callback = function(args)
            if vim.tbl_contains({ "markdown", "org", "tex", "text" }, vim.bo[args.buf].filetype) then
              vim.diagnostic.enable(false, { bufnr = args.buf })
            end
          end,
        },
      },
      -- command-line window (c:): q closes, <C-c> copies, <C-v> pastes (<C-q> still does visual block)
      auto_cmdwin_copy = {
        {
          event = "CmdwinEnter",
          desc = "q closes / <C-c> copies / <C-v> pastes in the command-line window",
          callback = function(args)
            bmap(args.buf, "n", "q", "<Cmd>quit<CR>", "Close command-line window")
            bmap(args.buf, "n", "<C-c>", function() utils().copy(vim.api.nvim_get_current_line()) end, "Copy command")
            bmap(args.buf, "x", "<C-c>", "y", "Copy selection")
            bmap(args.buf, "n", "<C-v>", "p", "Paste")
            bmap(args.buf, "x", "<C-v>", "P", "Paste over selection")
            bmap(args.buf, "i", "<C-v>", '<C-r><C-o>"', "Paste")
          end,
        },
      },
    },
  },
}
