-- R.nvim: options, buffer-local keymaps (<Leader>r… plus the short R keys fa, fc, fd, m, pp, pd, aa, ao,
-- r<Left>, r<Right>) and which-key groups.
local kos = require "kraxli.os"
local prefix = "<leader>r"

vim.g.R_filetypes = { "r", "rmd", "rnoweb", "rhelp" }

local r_path = kos.is_win and "C:\\Program Files\\R\\R-4.4.2\\bin\\x64" or "/usr/bin"
local pdfviewer = kos.is_win and "mupdf" or ""

local function keymap_modes(modes, command, keymap, opts)
  for _, mode in ipairs(modes) do
    vim.api.nvim_buf_set_keymap(0, mode, keymap, command, opts or {})
  end
end

local function view_object_details()
  local browser = require "r.browser"
  local lnum = vim.api.nvim_win_get_cursor(0)[1]
  local curline = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, true)[1]
  local object_name = browser.get_name(lnum, curline)
  if object_name == "" then
    require("r").warn "No object selected."
    return
  end
  vim.cmd "split"
  vim.cmd "enew"
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Details of " .. object_name })
end

-- data frames open in visidata in a floating toggleterm
local csv_app = ':TermExec cmd="' .. (kos.is_unix and "vd" or "vd.exe") .. ' %s" direction=float name=visidataTerm'

local function on_filetype()
  local set = function(mode, lhs, rhs, opts) vim.api.nvim_buf_set_keymap(0, mode, lhs, rhs, opts or {}) end
  local silent = { silent = true, noremap = true }
  -- insert shortcuts (kept: intentional R typing shortcuts)
  set("i", "<m-->", "<Plug>RInsertAssign", { noremap = true })
  for _, k in ipairs { "aa", "ää", "__", ".." } do
    set("i", k, "<Plug>RInsertAssign", silent)
  end
  for _, k in ipairs { "<<", ",,", "<m-.>", "<m-,>" } do
    set("i", k, "<Plug>RInsertPipe", silent)
  end

  set(
    "n",
    prefix .. "Q",
    [[<cmd>lua require('r.send').cmd('Q')<CR>]],
    { silent = true, noremap = true, desc = "Debug quit" }
  )
  set(
    "n",
    prefix .. "W",
    [[<cmd>lua require('r.send').cmd('setwd("' .. vim.fn.expand('%:p:h'):gsub("\\", "/") .. '")')<CR>]],
    { silent = true, noremap = true, desc = "Set working dir" }
  )
  keymap_modes({ "n", "v" }, "<Cmd>lua require('r.run').start_R('R')<CR>", prefix .. "r", { desc = "R start" })
  keymap_modes(
    { "n", "v" },
    "<Cmd>lua require('r.run').start_R('custom')<CR>",
    prefix .. "R",
    { desc = "R custom start" }
  )
  keymap_modes({ "n", "v" }, "<Cmd>lua require('r.run').quit_R('nosave')<CR>", prefix .. "K", { desc = "R close" })
  keymap_modes({ "n", "v" }, "<Cmd>lua require('r.run').quit_R('save')<CR>", prefix .. "w", { desc = "R save & close" })
  keymap_modes({ "n", "v" }, "<Plug>RClearConsole", prefix .. "d", { desc = "Clear console" })
  keymap_modes({ "n", "v" }, "<Plug>RClearAll", prefix .. "D", { desc = "Clear all" })
  keymap_modes({ "n", "v" }, "<Plug>RObjectPr", prefix .. "P", { desc = "Print object" })
  keymap_modes({ "n", "v" }, "<Plug>RObjectNames", prefix .. "n", { desc = "Object names" })
  keymap_modes({ "n", "v" }, "<Plug>RObjectStr", prefix .. "t", { desc = "Object str" })
  keymap_modes({ "n", "v" }, "<Plug>RDputObj", "<leader>td", { desc = "dput object" })
  keymap_modes({ "n" }, "<Plug>RPackages", prefix .. "I", { desc = "Install missing packages" })
  keymap_modes({ "n", "v" }, "<Plug>RViewDF", prefix .. "T", { desc = "View DF" })
  keymap_modes({ "n", "v" }, "<Plug>RViewDFs", prefix .. "Vs", { desc = "View DF split" })
  keymap_modes({ "n", "v" }, "<Plug>RViewDFv", prefix .. "Vv", { desc = "View DF vsplit" })
  keymap_modes({ "n", "v" }, "<Plug>RViewDFa", prefix .. "Vh", { desc = "View DF above" })
  keymap_modes({ "n", "v" }, "<Plug>RShowArgs", prefix .. "a", { desc = "Show args" })
  keymap_modes({ "n", "v" }, "<Plug>RShowEx", prefix .. "e", { desc = "Show example" })
  keymap_modes({ "n", "v" }, "<Plug>RHelp", prefix .. "h", { desc = "Help" })
  keymap_modes({ "n", "v" }, "<Plug>RSummary", prefix .. "S", { desc = "Summary" })
  keymap_modes({ "n", "v" }, "<Plug>RPlot", prefix .. "pp", { desc = "Plot" })
  keymap_modes({ "n", "v" }, "<Plug>RSPlot", prefix .. "ps", { desc = "Plot + summary" })
  keymap_modes({ "n", "v" }, "<Plug>ROBToggle", prefix .. "o", { desc = "Object browser" })
  keymap_modes({ "n", "v" }, "<Plug>ROBOpenLists", prefix .. "=", { desc = "Open lists" })
  keymap_modes({ "n", "v" }, "<Plug>ROBCloseLists", prefix .. "-", { desc = "Close lists" })
  keymap_modes({ "n", "v" }, "<Plug>RInsertLineOutput", prefix .. "i", { desc = "Insert line output" })

  set("n", "<C-Enter>", "<Plug>RSendLine", { desc = "Send line" })
  set("v", "<C-Enter>", "<Plug>RSendSelection", { desc = "Send selection" })
  set("n", "<S-Enter>", "<Plug>RDSendLine", { desc = "Send line & down" })
  set("v", "<S-Enter>", "<Plug>RDSendSelection", { desc = "Send selection & down" })
  set("i", "<C-Enter>", "<Cmd>lua require('r.send').line(false)<CR>", { desc = "Send line" })
  set("i", "<S-Enter>", "<Cmd>lua require('r.send').line(true)<CR>", { desc = "Send line & down" })
  set("n", prefix .. "l", "<Plug>RSendLine", { desc = "Send line" })
  set("n", prefix .. "s", "<Plug>RSendLine", { desc = "Send line" })
  set("n", prefix .. "L", "<Plug>RDSendLine", { desc = "Send line & down" })
  set("v", prefix .. "l", "<Plug>RSendSelection", { desc = "Send selection" })
  set("v", prefix .. "s", "<Plug>RSendSelection", { desc = "Send selection" })
  set("v", prefix .. "L", "<Plug>RDSendSelection", { desc = "Send selection & down" })
  set("n", prefix .. "v", "viw<Plug>RSendSelection", { desc = "Send variable / word" })

  keymap_modes({ "n", "v" }, "<Plug>RSendChain", prefix .. "xc", { desc = "Send chain" })
  keymap_modes({ "n", "v" }, "<Plug>RSendAllFun", "fa", { desc = "Send all functions" })
  keymap_modes({ "n", "v" }, "<Plug>RSendCurrentFun", "fc", { desc = "Send function" })
  keymap_modes({ "n", "v" }, "<Plug>RDSendCurrentFun", "fd", { desc = "Send function & down" })
  keymap_modes({ "n", "v" }, "<Plug>RSendCurrentFun", prefix .. "xf", { desc = "Send function" })
  keymap_modes({ "n", "v" }, "<Plug>RDSendCurrentFun", prefix .. "xF", { desc = "Send function & down" })
  keymap_modes({ "n" }, "<Plug>RSendMotion", "m", { desc = "Send motion" })
  keymap_modes({ "n" }, "<Plug>RSendMotion", prefix .. "m", { desc = "Send motion" })
  keymap_modes({ "n" }, "<Plug>RNLeftPart", "r<left>", { desc = "Send left part" })
  keymap_modes({ "n" }, "<Plug>RNRightPart", "r<right>", { desc = "Send right part" })
  keymap_modes({ "i" }, "<Plug>RILeftPart", "r<left>", { desc = "Send left part" })
  keymap_modes({ "i" }, "<Plug>RILeftPart", prefix .. "x<left>", { desc = "Send left part" })
  keymap_modes({ "i" }, "<Plug>RIRightPart", "r<right>", { desc = "Send right part" })
  keymap_modes({ "i" }, "<Plug>RIRightPart", prefix .. "x<right>", { desc = "Send right part" })
  keymap_modes({ "n" }, "<Plug>RNLeftPart", prefix .. "x<left>", { desc = "Send left part" })
  keymap_modes({ "n" }, "<Plug>RNRightPart", prefix .. "x<right>", { desc = "Send right part" })
  keymap_modes({ "n" }, "<Cmd>lua require('r.send').paragraph(false)<CR>", "pp", { desc = "Send paragraph" })
  keymap_modes({ "n" }, "<Cmd>lua require('r.send').paragraph(false)<CR>", prefix .. "B", { desc = "Send paragraph" })
  keymap_modes({ "n" }, "<Cmd>lua require('r.send').paragraph(true)<CR>", "pd", { desc = "Send paragraph & down" })
  keymap_modes(
    { "n" },
    "<Cmd>lua require('r.send').paragraph(true)<CR>",
    prefix .. "b",
    { desc = "Send paragraph & down" }
  )
  keymap_modes({ "n" }, "<Cmd>lua require('r.send').paragraph(false)<CR>", prefix .. "xp", { desc = "Send paragraph" })
  keymap_modes({ "n" }, "<Cmd>lua require('r.send').paragraph(false)<CR>", prefix .. "xP", { desc = "Send paragraph" })
end

return {
  {
    "R-nvim/R.nvim",
    lazy = false, -- R.nvim sets up its filetype hooks itself
    main = "r",
    opts = function(_, opts)
      return vim.tbl_deep_extend("force", opts, {
        R_path = r_path,
        R_args = { "--quiet" },
        min_editor_width = 72,
        rconsole_width = 78,
        pdfviewer = pdfviewer,
        open_pdf = "open",
        open_html = "open",
        disable_cmds = {},
        pipe_version = "magrittr",
        nvimpager = "split_v",
        view_df = {
          n_lines = 0,
          save_fun = "function(obj, obj_name) {f <- paste0(obj_name, '.parquet'); arrow::write_parquet(obj, f) ; f}",
          open_app = csv_app,
        },
        objbr_mappings = {
          ["<localleader>gg"] = "head({object}, 30)",
          ["<localleader>sna"] = "sum(is.na({object}))",
          a = "attributes({object})",
          c = "class({object})",
          e = view_object_details,
          d = "rm",
          g = "dplyr::glimpse({object})",
          h = "head({object}, 10)",
          l = "length({object})",
          m = "object.size",
          n = "names",
          p = "plot({object})",
          r = "rep({object})",
          s = "str({object})",
          ss = "summary({object})",
          t = "table({object})",
          v = "rep({object})",
          V = function() require("r.browser").toggle_view() end,
          q = function() require("r.browser").start() end,
        },
        rm_knit_cache = true,
        synctex = true,
        user_maps_only = false,
        auto_start = "always",
        objbr_auto_start = false,
        hook = { on_filetype = on_filetype },
      })
    end,
    init = function()
      local group = vim.api.nvim_create_augroup("kraxli_r", { clear = true })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "r" },
        callback = function(ev)
          local set = function(lhs, rhs, desc) vim.api.nvim_buf_set_keymap(0, "n", lhs, rhs, { desc = desc }) end
          set(prefix .. "l", "<Plug>RSendLine", "Send line")
          set(prefix .. "s", "<Plug>RSendLine", "Send line")
          set("aa", "<Cmd>lua require('r.send').source_file()<CR>", "Send file")
          set(prefix .. "f", "<Cmd>lua require('r.send').source_file()<CR>", "Send file")
          set("ao", "<Cmd>lua require('r').show_R_out()<CR>", "Show R out")
          set(prefix .. "O", "<Cmd>lua require('r').show_R_out()<CR>", "Show R out")
          set(prefix .. "xu", "<Plug>RSendAboveLines", "Send above lines")
          set(prefix .. "C", "<Cmd>lua require('r.send').paragraph(false)<CR>", "Send paragraph")
          set(prefix .. "c", "<Cmd>lua require('r.send').paragraph(true)<CR>", "Send paragraph & down")
          vim.api.nvim_buf_create_user_command(
            ev.buf,
            "RSetWd",
            function() require("r.send").cmd('setwd("' .. vim.fn.expand("%:p:h"):gsub("\\", "/") .. '")') end,
            { desc = "R: setwd to file dir" }
          )
        end,
      })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "rmd", "rnoweb" },
        callback = function()
          keymap_modes({ "n" }, "<Plug>RSendChunk", prefix .. "C", { desc = "Send chunk" })
          vim.keymap.set(
            { "n", "v" },
            prefix .. "c",
            "<Plug>RDSendChunk",
            { buffer = true, desc = "Send chunk & down" }
          )
          keymap_modes({ "n" }, "<Plug>RNextRChunk", prefix .. "gn", { desc = "Next chunk" })
          keymap_modes({ "n" }, "<Plug>RPreviousRChunk", prefix .. "gN", { desc = "Previous chunk" })
          keymap_modes({ "n" }, "<Plug>RSendChunkFH", prefix .. "xu", { desc = "Run chunks above" })
          keymap_modes({ "n" }, "<Plug>RSendChunkFH", prefix .. "U", { desc = "Run chunks above" })
          for lhs, plug in pairs {
            kr = "RMakeRmd",
            ka = "RMakeAll",
            kp = "RMakePDFK",
            kl = "RMakePDFKb",
            kw = "RMakeWord",
            kh = "RMakeHTML",
            ko = "RMakeODT",
            kk = "RKnit",
            kc = "RKnitRmCache",
          } do
            keymap_modes({ "n", "v" }, "<Plug>" .. plug, prefix .. lhs, { desc = plug })
          end
        end,
      })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "rnoweb" },
        callback = function()
          for lhs, plug in pairs {
            ks = "RSweave",
            kP = "RMakePDF",
            kb = "RBibTeX",
            kn = "RKnit",
            kB = "RBibTeXK",
            gp = "ROpenPDF",
            Op = "ROpenPDF",
          } do
            keymap_modes({ "n", "v" }, "<Plug>" .. plug, prefix .. lhs, { desc = plug })
          end
          keymap_modes({ "n" }, "<Plug>SyncFor", prefix .. "gs", { desc = "SyncTeX forward" })
          keymap_modes({ "n" }, "<Plug>GoToTeX", prefix .. "gt", { desc = "Go to TeX" })
          keymap_modes({ "n" }, "<Plug>GoToTeX", prefix .. "Ot", { desc = "Go to TeX" })
        end,
      })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "r", "rmd", "rnoweb", "rhelp" },
        desc = "R.nvim which-key groups",
        callback = function(ev)
          local ok, wk = pcall(require, "which-key")
          if not ok then return end
          wk.add {
            buffer = ev.buf,
            mode = { "n", "v" },
            { prefix, group = "󰟔 Rlang" },
            { "<localleader>", group = "󰟔 Rlang" },
            { prefix .. "g", group = " 󰟔 Go to" },
            { prefix .. "O", group = " 󰟔 Open" },
            { prefix .. "p", group = " 󰟔 Plots" },
            { prefix .. "x", group = " 󰟔 Execute / Send" },
            { prefix .. "k", group = "   Rmarkdown" },
            { prefix .. "V", group = " View Dataframe" },
          }
        end,
      })
    end,
  },
}
