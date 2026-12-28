-- Plugin-free keymaps (plus overrides of AstroNvim default keys).
-- Keymaps that call a plugin live in that plugin's file in lua/plugins/.
local utils = function() return require "kraxli.utils" end
local buffer = function() return require "astrocore.buffer" end
local prefix_buffer = "<Leader>b"

---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@param opts AstroCoreOpts
  opts = function(_, opts)
    opts = require("astrocore").extend_tbl(opts, {
      mappings = {
        n = {
          -- <C-§> toggles comments like VS Code's Ctrl+/ (Swiss German keyboard; same in ~/.config/nvim)
          ["<C-§>"] = { "gcc", remap = true, desc = "Toggle comment" },
          -- AstroNvim defaults removed / replaced
          ["<Leader>q"] = false, -- quarto prefix (buffer-local, kraxli/quarto.lua); quit = <Leader>Q
          ["X"] = "<Nop>",
          -- astrocore.lua requires "confirm_popup", which now lives in lua/kraxli/
          ["<Leader>Q"] = { function() require("kraxli.confirm_popup").quit_all() end, desc = "Exit AstroNvim" },

          -- command-line window / macros
          ["c:"] = { "q:", desc = "Command-line window" },
          -- literal search by default ('magic' stays on; user request, 2026-12-28): / and ? start with \M (nomagic):
          -- only ^ $ and \ are special, everything else is literal unless escaped (\. any character, \* repeat,
          -- \[ \] set); delete the \M for a regex search. :s/ patterns: see the c table
          ["/"] = { "/\\M", desc = "Search forward (literal)" },
          ["?"] = { "?\\M", desc = "Search backward (literal)" },
          ["<Leader>:"] = { "q:", desc = "Command history (command-line window)" },
          ["Q"] = { "q", desc = "Record macro" },
          ["gQ"] = { "@q", desc = "Play macro q" },

          -- editing
          ["diw"] = { "diwx", desc = "Delete word and space" },
          ["<C-z>"] = { "<Cmd>undo<CR>", desc = "Undo" },
          ["<F4>"] = { '"=strftime("%Y-%m-%d")<CR>P', desc = "Time stamp" },
          ["zb"] = { "viwsa*.", remap = true, desc = "Bold word" }, -- vim-sandwich `sa`, repeated with `.`
          ["sb"] = { "viwsa*.", remap = true, desc = "Bold word" },
          ["zi"] = { "viwsa_", remap = true, desc = "Italic word" },

          -- jumps
          ["<M-Right>"] = { "<C-i>", desc = "Move to next position" },
          ["<M-Left>"] = { "<C-o>", desc = "Move to previous position" },
          -- <BS> / <S-BS> = previous / next position: removed (user request, 2026-12-27)
          -- ["<BS>"] = { "<C-o>", desc = "Move to previous position" },
          -- ["<S-BS>"] = { "<C-i>", desc = "Move to next position" },

          -- buffers
          ["<C-PageDown>"] = { function() buffer().nav(vim.v.count1) end, desc = "Next buffer" },
          ["<C-PageUp>"] = { function() buffer().nav(-vim.v.count1) end, desc = "Previous buffer" },
          [prefix_buffer .. "l"] = { function() buffer().move(vim.v.count1) end, desc = "Move buffer right" },
          [prefix_buffer .. "r"] = { function() buffer().move(-vim.v.count1) end, desc = "Move buffer left" },
          [prefix_buffer .. "L"] = { function() buffer().close_left() end, desc = "Close buffers to the left" },
          [prefix_buffer .. "R"] = { function() buffer().close_right() end, desc = "Close buffers to the right" },

          -- terminals
          ["<Leader>tP"] = {
            function()
              local ipython = vim.fn.executable "ipython" == 1 and "ipython"
                or vim.fn.executable "ipython3" == 1 and "ipython3"
              if not ipython then return vim.notify("ipython not found", vim.log.levels.WARN) end
              require("astrocore").toggle_term_cmd {
                cmd = ipython .. " --pylab -i --no-autoindent",
                direction = "float",
                count = vim.api.nvim_get_current_buf(),
              }
            end,
            desc = "ToggleTerm ipython",
          },

          -- windows
          ["<Leader>uo"] = { "<C-w>o", desc = "Only this window" },
          ["<Leader>uv"] = { "<Cmd>vert split<CR>", desc = "Vertical split" },

          -- system / paths / whitespace
          ["<F3>"] = { function() utils().sys_app_open() end, desc = "Open with system app" },
          ["<Leader>y"] = { desc = "Yank" },
          ["<Leader>ya"] = { function() utils().copy_absolute_path() end, desc = "Yank absolute path" },
          ["<Leader>yr"] = { function() utils().copy_relative_path() end, desc = "Yank relative path" },
          ["<Leader>uW"] = { "<Cmd>keeppatterns %substitute/\\s\\+$//e<CR>", desc = "Clear postspace" },

          -- notes / text helpers (<Leader>z; the notes keys are in obsidian.lua)
          ["<Leader>z"] = { desc = "󰛔 Notes / text" },
          ["<Leader>zw"] = { "<Cmd>keeppatterns %substitute/\\s\\+$//e<CR>", desc = "Clear postspace" },
          ["<Leader>zb"] = { function() utils().insert_list_bullet() end, desc = "Set bullet" },
        },
        i = {
          ["<C-§>"] = { "<C-o>gcc", remap = true, desc = "Toggle comment" },
          ["jj"] = { "<Esc>", desc = "Normal mode" },
          ["jk"] = { "<Esc>", desc = "Normal mode" },
          ["<F4>"] = { '<C-R>=strftime("%Y-%m-%d")<CR>', desc = "Time stamp" },
          ["<M-Right>"] = { "<C-i>", desc = "Move to next position" },
          ["<M-Left>"] = { "<C-o>", desc = "Move to previous position" },
          -- like bash/zsh; unmapped, <M-BS> = <Esc><BS> = leave insert + jump back (<BS> = previous position)
          ["<M-BS>"] = { "<C-w>", desc = "Delete previous word" },
        },
        v = {
          ["<C-c>"] = { "y", desc = "Yank" },
          ["<F3>"] = { function() utils().sys_app_open() end, desc = "Open with system app" },
        },
        x = {
          ["<C-§>"] = { "gcgv", remap = true, desc = "Toggle comment (keep selection)" },
          ["zb"] = { "sa*.", remap = true, desc = "Bold selection" },
          ["sb"] = { "sa*.", remap = true, desc = "Bold selection" },
          ["zi"] = { "sa_", remap = true, desc = "Italic selection" },
        },
        o = {
          ["<F3>"] = { function() utils().sys_app_open() end, desc = "Open with system app" },
        },
        -- <C-c> copies what is typed on the command line (: and searches) and keeps editing; <Esc> aborts
        c = {
          ["<C-c>"] = { function() utils().copy(vim.fn.getcmdline()) end, desc = "Copy command line" },
          -- :s/, :%s/, :'<,'>s/ start the pattern with \M (nomagic, like / and ?)
          ["/"] = {
            function()
              if vim.fn.getcmdtype() == ":" and vim.fn.getcmdline():match "^['<>%d,$%%]*s$" then return "/\\M" end
              return "/"
            end,
            expr = true,
            desc = "Literal :s pattern",
          },
        },
        t = {
          -- <Esc> enters normal mode; sidekick and lazygit get <Esc> passed through and use
          -- <Esc><Esc> instead (kraxli.term.esc_passthrough, autocmds in kraxli/sidekick.lua / kraxli/autocmds.lua)
          ["<Esc>"] = { "<C-\\><C-n>", desc = "Terminal normal mode" },
          ["jj"] = { "<C-\\><C-n>", desc = "Terminal normal mode" },
          ["<C-n>"] = { "<C-\\><C-n>", desc = "Terminal normal mode" },
          ["<C-q>"] = { "<C-\\><C-n>:q<CR>", desc = "Terminal quit" },
          ["<C-x>"] = { "<C-\\><C-n>:bd!<CR>", desc = "Terminal delete" },
        },
      },
    } --[[@as AstroCoreOpts]])
    -- org.nvim prefix: replace (not merge into) AstroNvim's explorer-focus map (moved to <Leader>E)
    opts.mappings.n["<Leader>o"] = { desc = "Org" }
    return opts
  end,
}
