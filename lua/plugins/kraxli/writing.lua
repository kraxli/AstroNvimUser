-- writing: spelling corrections, markdown preview, image paste, bullets, tables
local utils = function() return require "kraxli.utils" end

return {
  {
    "tpope/vim-abolish",
    lazy = true,
    cmd = { "Abolish", "Subvert", "S" },
    -- the corrections only act while typing: load on the first insert in one of these filetypes
    init = function()
      local fts = { markdown = true, text = true, vimwiki = true, R = true, r = true, tex = true }
      vim.api.nvim_create_autocmd("InsertEnter", {
        group = vim.api.nvim_create_augroup("kraxli_abolish_load", { clear = true }),
        desc = "Load vim-abolish on first insert in a text filetype",
        callback = function(ev)
          if fts[vim.bo[ev.buf].filetype] then
            require("lazy").load { plugins = { "vim-abolish" } }
            return true -- delete this autocmd
          end
        end,
      })
    end,
    config = function()
      vim.cmd [[
        Abolish {despa,sepe}rat{e,es,ed,ing,ely,ion,ions,or}  {despe,sepa}rat{}
        Abolish {seperate} {separate}
        Abolish {infal}{a,}{tion,ted} {infl}{a}{}
        Abolish {ulita,ulit,utili,utli}mate {ulti}mate
        Abolish {anly,anyla,anali}sis {analy}sis
        Abolish {alos} {also}
        Abolish {boostrap} {bootstrap}
        Abolish {exlcl,exlc,exl}ud{e,ed} {excl}ud{}
        Abolish tri{nag,ng}{el}{s} tri{ang}{le}{s}
        Abolish {highlevel} {high-level}
        Abolish {occurence} {occurrence}
        Abolish {heterogen}{ous,ious} {heterogen}{eous}
        Abolish {tain}ing{s} {train}ing{s}
        Abolish {profit}{abe,abel} {profit}{able}
        Abolish {ifrs, IfRS} {IFRS}
        Abolish {ibrn, IBRN}{s} {IBNR}{s}
        Abolish {experiance}{s} {experience}{s}
        Abolish {dpylr} {dplyr}
        Abolish {experiance} {experience}
      ]]
    end,
  },
  {
    "iamcco/markdown-preview.nvim",
    -- loads on :MarkdownPreview* (also via <leader>V, :Pv, …), not on every markdown file: its config
    -- re-runs the FileType autocmds (~340 ms on the first markdown buffer)
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    build = function()
      require("lazy").load { plugins = { "markdown-preview.nvim" } }
      vim.fn["mkdp#util#install"]()
    end,
    config = function() vim.cmd "doautocmd FileType" end, -- define its buffer-local commands now
    init = function()
      vim.g.mkdp_auto_close = 0
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("kraxli_md_preview", { clear = true }),
        pattern = { "markdown", "tex", "text", "org" },
        desc = "Markdown-preview commands and keys",
        callback = function(ev)
          local cmd = function(name, rhs) vim.api.nvim_buf_create_user_command(ev.buf, name, rhs, { desc = rhs }) end
          cmd("PreviewStart", "MarkdownPreview")
          cmd("Pv", "MarkdownPreviewToggle")
          cmd("PreviewClose", "MarkdownPreviewStop")
          cmd("Pc", "MarkdownPreviewStop")
          vim.keymap.set("n", "<leader>V", "<cmd>MarkdownPreviewToggle<CR>", { buffer = ev.buf, desc = "Preview" })
          vim.keymap.set("n", "<leader>cp", "<cmd>MarkdownPreviewToggle<CR>", { buffer = ev.buf, desc = "Preview" })
        end,
      })
    end,
  },
  {
    "Zeioth/markmap.nvim", -- mind map of a markdown file (needs markmap-cli)
    cmd = { "MarkmapOpen", "MarkmapSave", "MarkmapWatch", "MarkmapWatchStop" },
    opts = { hide_toolbar = "false" },
  },
  { "ellisonleao/glow.nvim", cmd = "Glow", opts = {} }, -- markdown preview in the terminal
  {
    "HakonHarnes/img-clip.nvim",
    ft = { "markdown", "quarto", "latex" },
    cmd = { "PasteImage", "ImgClipDebug", "ImgClipConfig" },
    -- stylua: ignore
    keys = {
      { "<leader>P", "<CMD>PasteImage<CR>", desc = "Paste image from system clipboard" },
      { "<leader>zx", "<CMD>PasteImage<CR>", desc = "Paste Image" },
    },
    opts = {
      default = {
        prompt_for_file_name = false,
        drag_and_drop = { insert_mode = true },
      },
    },
  },
  {
    "dkarter/bullets.vim",
    ft = { "markdown", "quarto", "gitcommit", "plaintex", "text", "tex" },
    init = function()
      vim.g.bullets_enabled_file_types = { "markdown", "quarto", "gitcommit", "plaintex", "text", "tex" }
      vim.g.bullets_delete_last_bullet_if_empty = 2 -- like Word: <CR> on an empty item outdents, at level 1 removes the bullet
      vim.g.bullets_auto_indent_after_colon = 1
      vim.g.bullets_max_alpha_characters = 2
      vim.g.bullets_renumber_on_change = 1
      vim.g.bullets_nested_checkboxes = 1
      vim.g.bullets_checkbox_markers = " .oOx"
      vim.g.bullets_checkbox_partials_toggle = 1
      vim.g.bullets_set_mappings = 0
      vim.g.bullets_outline_levels = { "ROM", "ABC", "num", "abc", "rom", "std-" }
      -- filetype-aware mappings (only in g:bullets_enabled_file_types)
      vim.g.bullets_custom_mappings = {
        { "imap", "<cr>", "<Plug>(bullets-newline)" },
        { "inoremap", "<C-cr>", "<cr>" },
        { "nnoremap", "<leader>x", "<Cmd>lua require('kraxli.utils').toggle_checkbox()<CR>" },
        { "noremap", "O", "k<Plug>(bullets-newline)" },
        { "nmap", "o", "<Plug>(bullets-newline)" },
        { "vmap", "gN", "<Plug>(bullets-renumber)" },
        { "nmap", "gN", "<Plug>(bullets-renumber)" },
        { "imap", "<C-t>", "<Plug>(bullets-demote)" },
        { "nmap", ">>", "<Plug>(bullets-demote)" },
        { "nmap", "> ", "<Plug>(bullets-demote)" },
        { "vmap", ">", "<Plug>(bullets-demote)" },
        { "nmap", "gD", "<Plug>(bullets-demote)" },
        { "imap", "<C-d>", "<Plug>(bullets-promote)" },
        { "nmap", "<<", "<Plug>(bullets-promote)" },
        { "vmap", "<", "<Plug>(bullets-promote)" },
        { "vmap", "< ", "<Plug>(bullets-promote)" },
        { "nmap", "gP", "<Plug>(bullets-promote)" },
      }
    end,
    -- stylua: ignore
    keys = {
      -- one checkbox toggle (kraxli/utils.lua): - x -> - [ ] x -> - [x] x -> - x; also <leader>x in list files
      { "<leader>zt", function() utils().toggle_checkbox(nil, vim.v.count1) end, desc = "Toggle checkbox ([count] states)" },
      { "<leader>zt", function() utils().toggle_checkbox_visual(vim.v.count1) end, mode = "x", desc = "Toggle checkboxes ([count] states)" },
      -- mark done: [count] items from the cursor line / the selected items -> - [x]
      { "<leader>zT", function() utils().mark_done_count(vim.v.count1) end, desc = "Mark task(s) done" },
      { "<leader>zT", function() utils().mark_done_visual() end, mode = "x", desc = "Mark tasks done" },
      { "<C-Space>", function() utils().toggle_checkbox() end, desc = "Toggle checkbox" },
      { "<C-Space>", function() utils().toggle_checkbox_visual() end, mode = "x", desc = "Toggle checkboxes" },
    },
  },
  {
    "dhruvasagar/vim-table-mode",
    enabled = true,
    -- AstroNvim lazy-loads by default (lazy = true): without a trigger table-mode never loaded.
    -- Its <localleader>t… keys (`,tm` toggle, `,tt` tableize, …) exist once it is loaded.
    ft = { "markdown", "quarto", "text", "rst", "org", "asciidoc" },
    cmd = {
      "TableModeToggle", "TableModeEnable", "TableModeDisable", "Tableize", "TableSort",
      "TableAddFormula", "TableModeRealign", "TableEvalFormulaLine",
    },
    init = function()
      -- default prefix <leader>t clashes with the terminal keys (<leader>tf / <leader>td …)
      vim.g.table_mode_map_prefix = "<localleader>t"
    end,
  },
}
