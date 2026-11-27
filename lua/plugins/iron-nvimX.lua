local prefix = "<Leader>r"
local is_mswindows = vim.fn.has "win64" == 1 and true or false

-- local file_types = vim.fn.has "unix" == 1 and { "python", "R", "r" } or { "python" }
local file_types = { "python", "quarto" }

local newlines = vim.fn.has "win64" == 1 and "" or {}  -- windows: "", "r", or "\r"

-- https://www.playfulpython.com/configuring-neovim-as-a-python-ide/
-- https://github.com/akinsho/toggleterm.nvim/wiki/Tips-and-Tricks#using-toggleterm-with-powershell

-- python command
local function py_command()
  -- uv project: uv on PATH and a uv.lock in cwd or any parent directory
  if vim.fn.executable "uv" == 1 then
    local lock = vim.fs.find("uv.lock", { upward = true, path = vim.fn.getcwd() })[1]
    if lock then
      local root = vim.fs.dirname(lock)
      -- `--with ipython` makes ipython available even if it is not a project dependency
      return { "uv", "run", "--project", root, "--with", "ipython", "ipython", "--pylab=qt", "--no-autoindent" }
    end
  end

  local ipython = vim.fn.exepath "ipython"
  if ipython == "" then ipython = vim.fn.exepath "ipython3" end
  if ipython ~= "" then return { ipython, "--pylab=qt", "--no-autoindent" } end

  local python = vim.fn.exepath(is_mswindows and "python" or "python3")
  if python == "" then python = vim.fn.exepath "python" end
  if python ~= "" then return { python, "-i" } end

  error("iron.nvim: Python REPL requires ipython or python on PATH")
end
local r_command = "R"

if is_mswindows then
  --   table.insert(py_command, "--simple-prompt")
  --   py_command = {"python"}  -- use python 3.13
  r_command = "R.exe"
end

-- get variable under cursor: local variableUnderCursor = vim.fn.expand("<cword>")
-- get visual selection: https://github.com/Willem-J-an/visidata.nvim/blob/master/lua/visidata.lua
-- lua require('iron').core.send(python, 'import pyarrow; df_x.to_parquet("df_x.parquet")'); vim.cmd([[TermExec cmd='vd df_x.parquet' direction=float]])

-- TDOO:
--    R: see how r-nvim gets function to send function to terminal incl. function name
--    R: snippets

local function get_visual_selection()
  local _, line_start, col_start = unpack(vim.fn.getpos "v")
  local _, line_end, col_end = unpack(vim.fn.getpos ".")
  local selection = vim.api.nvim_buf_get_text(0, line_start - 1, col_start - 1, line_end - 1, col_end, {})
  return selection
end

local function get_vriable_name()
  local mode = vim.fn.mode()
  local var_name
  if mode == "n" or mode == "i" then
    var_name = vim.fn.expand "<cword>"
  elseif mode == "v" or mode == "x" then
    var_name = get_visual_selection()[1]
    var_name = var_name:gsub("%s+", "")
  end
  return var_name
end

function visidata(direction)

  local var_name = get_vriable_name()

  -- create directory
  -- the directory variable is defined in: ~/.config/nvim/lua/global_vars.lua
  os.execute("mkdir " .. dir_vd_temp) -- require("lfs").mkdir(dir_vd_temp)
  local var_file_path = dir_vd_temp .. var_name .. ".parquet" -- os.date('%Y%m%d%H%M%S')

  if vim.bo.filetype == "python" then

     local python_cl_string = 'try: import chainladder as cl; ' .. var_name ..'.to_frame().to_parquet("' .. var_file_path .. '") if isinstance(' .. var_name .. ' , cl.core.triangle.Triangle) else ' .. var_name .. '.to_parquet("' .. var_file_path .. '");\rexcept: ' .. var_name .. '.to_parquet("' .. var_file_path .. '");'

     if is_mswindows then
       -- require("iron").core.send("python", var_name .. '.to_parquet("' .. var_file_path .. '"); \r ' )
       require("iron").core.send("python", python_cl_string .. '; \r ' )
     else
      -- require("iron").core.send("python", { var_name .. '.to_parquet("' .. var_file_path .. '")' })
      require("iron").core.send("python", { python_cl_string })
    end
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { "arrow::write_parquet(" .. var_name .. ', "' .. var_file_path .. '")' })
  end
  -- require("iron").core.send("r", { "arrow::write_parquet(" .. var_name .. ', "' .. var_file_path .. '")' })

  -- local f = io.open(var_file_path, "r")
  -- -- local f = vim.fn.filereadable(var_file_path) == 0 do
  -- while f == nil do
  --   f = io.open(var_file_path, "r")
  --   if f ~= nil then
  --     io.close(f)
  --   end
  -- end

  vim.uv.sleep(200)  -- milliseconds
  local vd_cmd = vim.fn.has "unix" == 1 and "vd" or "vd.exe"
  vd_cmd = 'TermExec cmd="' .. vd_cmd .. " " .. var_file_path .. '"   direction=' .. direction .. " name=visidataTerm"
  vim.cmd(vd_cmd)
end

function file_run()
  local file_path = vim.api.nvim_buf_get_name(0)

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { '%run "' .. file_path .. '"' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'source("' .. file_path .. '")' })
  end
end

function reset_clear()
   local file_path = vim.api.nvim_buf_get_name(0)

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { '%reset -f' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'rm(list=ls())' })
  end
end

function display_scope()
  if vim.bo.filetype == "python" then
    -- require("iron").core.send("python", { var_name .. '.to_parquet("' .. var_file_path .. '")' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'matrix(ls())' })
  end
end

function df_columns()
  local var_name = get_vriable_name()

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { var_name .. '.columns' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'names(' .. var_name .. ')' })
  end

end

function variable_str()
  local var_name = get_vriable_name()
end

function view_var()
  local var_name = get_vriable_name()

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { var_name .. '.head()' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'View(' .. var_name .. ')' })
  end

end

function df_head()
  local var_name = get_vriable_name()

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { var_name .. '.head()' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'head(' .. var_name .. ')' })
  end

end

function df_tail()
  local var_name = get_vriable_name()

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { var_name .. '.tail()' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'tail(' .. var_name .. ')' })
  end
end


function get_var_type()
  local var_name = get_vriable_name()

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { 'type(' .. var_name .. ')' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'typeof(' .. var_name .. ')' })
  end
end


function debug_quit()
  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { 'quit' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'Q' })
  end
end

function quit()
  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { 'quit()' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { "q('no')" })
  end
end

function object_summary()
  local var_name = get_vriable_name()

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { var_name .. '.describe()' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'summary(' .. var_name .. ')' })
  end
end

function dim_shape()
  local var_name = get_vriable_name()

  if vim.bo.filetype == "python" then
    require("iron").core.send("python", { var_name .. '.shape' })
  elseif vim.bo.filetype == "r" then
    require("iron").core.send("r", { 'dim(' .. var_name .. ')' })
  end
end


return {
  "Vigemus/iron.nvim",
  ft = file_types,
  -- ft = vim.fn.has('unix') == 1 and { "python", "R", "r" } or { "python" },
  cmd = { "IronRepl" },
  config = function()
    local iron = require "iron.core"
    iron.setup {
      config = {
        -- Whether a repl should be discarded or not
        scratch_repl = true,
        -- Your repl definitions come here
        repl_definition = {
          sh = {
            -- Can be a table or a function that
            -- returns a table (see below)
            command = function()
              if vim.fn.has "win64" then
                return { "powershell" }
              else
                return { "zsh" }
              end
            end,
          },
          python = {
            command = py_command,
            -- command = function()
            --   if vim.fn.has('win64') == 1 then
            --     return { "ipython", "--pylab=qt5" }
            --   else
            --     return { "ipython", "--pylab=qt5", "--no-autoindent" }
            --   end
            -- end, -- or { "ipython", "--no-autoindent" } --matplotlib=qt5

            format = require("iron.fts.common").bracketed_paste_python,
          },
          r = {
            -- command = {"radian"},
            command = r_command,
          },
        },
        -- How the repl window will be displayed
        -- See below for more information
        -- repl_open_cmd = require("iron.view").right(60),
        repl_open_cmd = require("iron.view").split.vertical("40%", {
          winfixwidth = false,
          winfixheight = false,
          -- any window-local configuration can be used here
          number = true,
          -- filetype = "ironrepl",
        }),
      },
      keymaps = {
        -- Iron doesn't set keymaps by default anymore.
        -- You can set them here or manually add keymaps to the functions in iron.core
        -- see:https://github.com/Vigemus/iron.nvim/blob/master/doc/iron.txt
        send_motion = "<leader>rm",
        send_code_block = "<leader>rB",
        -- send_code_block_and_move = "<leader>rB",
      },
      -- If the highlight is on, you can change how it looks
      -- For the available options, check nvim_set_hl
      highlight = {
        italic = true,
      },
      ignore_blank_lines = true, -- ignore blank lines when sending visual select lines
    }
  end,
  dependencies = {
    "AstroNvim/astrocore",
    ---@param opts AstroCoreOpts
    opts = {
      autocmds = {
        auto_iron = {
          {
            event = { "FileType" },
            pattern = file_types,
            -- pattern = { "python", "*.py", "*.python", "*.ipython", "*.ipy" },
            desc = "Iron repl support",
            callback = function()

              -- Own functions mappings --
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "ov", "<cmd> lua display_scope()<CR>", { expr = false, noremap = true, desc = "Display scope vars." })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "od", "<cmd> lua dim_shape()<CR>", { expr = false, noremap = true, desc = "Dispaly var. string" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "os", "<cmd> lua variable_str()<CR>", { expr = false, noremap = true, desc = "Dispaly var. string" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "oc", "<cmd> lua df_columns()<CR>", { expr = false, noremap = true, desc = "Dispaly (col) names" })  -- "on"
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "oS", "<cmd> lua object_summary()<CR>", { expr = false, noremap = true, desc = "Summary" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "ov", "<cmd> lua view_var()<CR>", { expr = false, noremap = true, desc = "View" })
              -- head / tail
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "oh", "<cmd> lua df_head()<CR>", { expr = false, noremap = true, desc = "Df head" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "ot", "<cmd> lua df_tail()<CR>", { expr = false, noremap = true, desc = "Df tail" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "oT", "<cmd> lua get_var_type()<CR>", { expr = false, noremap = true, desc = "Df tail" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "h", "<cmd> lua df_head()<CR>", { expr = false, noremap = true, desc = "Df head" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "t", "<cmd> lua df_tail()<CR>", { expr = false, noremap = true, desc = "Df tail" })
              -- visual selections head/tail
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "oh", "<cmd> lua df_head()<CR>", { expr = false, noremap = true, desc = "Df head" })
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "ot", "<cmd> lua df_tail()<CR>", { expr = false, noremap = true, desc = "Df tail" })
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "oT", "<cmd> lua get_var_type()<CR>", { expr = false, noremap = true, desc = "Df tail" })
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "h", "<cmd> lua df_head()<CR>", { expr = false, noremap = true, desc = "Df head" })
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "t", "<cmd> lua df_tail()<CR>", { expr = false, noremap = true, desc = "Df tail" })

              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "Q", "<cmd> lua debug_quit()<CR>", { expr = false, noremap = true, desc = "Debug quit" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "q", "<cmd> lua quit()<CR>", { expr = false, noremap = true, desc = "Quit REPL" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "c", "<cmd> lua reset_clear()<CR>", { expr = false, noremap = true, desc = "Reset / Clear" })

              -- General mappings --
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "R", "<cmd>IronRepl<CR><ESC>", { expr = false, noremap = true, desc = " Start / toggle REPL" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "T", "<cmd>IronRepl<CR><ESC>", { expr = false, noremap = true, desc = " Start / toggle REPL" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "r", "<cmd>IronRestart<CR><ESC>", { expr = false, noremap = true, desc = " Restart REPL" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "i", "<cmd>IronFocus<CR>", { expr = false, noremap = true, desc = " Jump (in)to REPL" }) -- i
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "H", "<cmd>IronHide<CR>", { expr = false, noremap = true, desc = "Hide REPL" }) -- i
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "F", "<cmd> lua require 'iron.core'.send_file()<CR><ESC>", { expr = false, noremap = true, desc = "Send file" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "f", "<cmd> lua file_run()<CR>", { expr = false, noremap = true, desc = "Run file" })
              -- vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "f", "<cmd>IronSend %run " .. vim.api.nvim_buf_get_name(0) .. "<CR>", { expr = false, noremap = true, desc = "Run file" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "l", "<cmd> lua require 'iron.core'.send_line()<CR><ESC>", { expr = false, noremap = true, desc = "Send line" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "s", "<cmd> lua require 'iron.core'.send_line()<CR><ESC>", { expr = false, noremap = true, desc = "Send line" })
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "l", "<cmd> lua require 'iron.core'.visual_send()<CR><ESC>", { expr = false, noremap = true, desc = "Send selection" })
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "s", "<cmd> lua require 'iron.core'.visual_send()<CR><ESC>", { expr = false, noremap = true, desc = "Send selection" })
              -- send file: aa

              -- send function
              -- vim.api.nvim_buf_set_keymap(0, "n", prefix .. "xf", "viw<localleader>sc", {desc = "Send function"})
              -- vim.api.nvim_buf_set_keymap(0, "n", prefix .. "xf", "<cmd> lua require('iron.core').run_motion('send_motion')<CR><ESC>viwaf", {desc = "Send function"})  -- so far the best
              vim.api.nvim_buf_set_keymap(
                0,
                "n",
                prefix .. "xf",
                "<cmd> lua require('iron.core').run_motion('send_motion')<CR>af",
                { desc = "Send function" }
              ) -- works for python

              -- send variable / word under cursor:
              vim.api.nvim_buf_set_keymap(
                0,
                "n",
                prefix .. "w",
                "viw<cmd> lua require 'iron.core'.visual_send()<CR><ESC>",
                { desc = "Send word / variable" }
              )

              -- core plugin mappints
              vim.api.nvim_buf_set_keymap(
                0,
                "n",
                prefix .. "<cr>",
                "<cmd> lua require('iron').core.send(nil, string.char(13))<CR><ESC>",
                { expr = false, noremap = true, desc = "Send return to repl" }
              )

              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "p", "<cmd> lua require('iron').core.send_paragraph()<CR><ESC>", { expr = false, noremap = true, desc = "Send paragrph" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "b", "<cmd> lua require('iron').core.send_paragraph()<CR><ESC>", { expr = false, noremap = true, desc = "Send block" })

              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "I", "<cmd> lua require('iron').core.send(nil, string.char(03))<CR><ESC>", { expr = false, noremap = true, desc = "Interupt" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "K", "<cmd> lua require('iron').core.close_repl<CR><ESC>", { expr = false, noremap = true, desc = "Exit / close" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "L", "<cmd> lua require('iron').core.send(nil, string.char(12))<CR><ESC>", { expr = false, noremap = true, desc = "Clear" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "u", "<cmd> lua require('iron').core.send_until_cursor()<CR><ESC>", { expr = false, noremap = true, desc = "Sent until cursor" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "C", "<cmd> lua require('iron').core.send_until_cursor()<CR><ESC>", { expr = false, noremap = true, desc = "Sent until cursor" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "xu", "<cmd> lua require('iron').core.send_until_cursor()<CR><ESC>", { expr = false, noremap = true, desc = "Sent until cursor" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "xc", "<cmd> lua require('iron').core.send_until_cursor()<CR><ESC>", { expr = false, noremap = true, desc = "Sent until cursor" })

              -- Visidata
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "v", "<cmd> lua visidata('float')<CR>", { expr = false, noremap = true, desc = "View DF" })
              vim.api.nvim_buf_set_keymap( 0, "v", prefix .. "v", "<cmd> lua visidata('float')<CR>", { expr = false, noremap = true, desc = "View DF" })

              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "Vs", "<cmd> lua visidata('vertical size=50')<CR>", { expr = false, noremap = true, desc = "View DF vertical" })
              vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "Vh", "<cmd> lua visidata('horizontal size=50')<CR>", { expr = false, noremap = true, desc = "View DF horizontal" })

              local wk = require "which-key"
              wk.add {
                mode = { "n", "v" },
                {
                  prefix,
                  group = " REPL",
                  -- expand = function()
                  -- return require("which-key.extras").expand.buf()
                  -- end
                },
                {
                  prefix .. 'V',
                  group = " Visidata",
                },
                {
                  prefix .. 'o',
                  group = " Object Browser",
                },
                {
                  prefix .. 'x',
                  group = " Execute / run",
                },
              }
              -- wk.add {
              --   mode = { "n" },
              --   {
              --     prefix,
              --     group = " REPL",
              --     -- expand = function()
              --     -- return require("which-key.extras").expand.buf()
              --     -- end
              --   },
              -- }
            end,
          },
          {
            event = { "FileType" },
            pattern = { "python", "*.py", "*.python", "*.ipython", "*.ipy" },
            callback = function()
              -- run file
              -- vim.api.nvim_buf_set_keymap( 0, "n", prefix .. "F", "<cmd>IronSend %run " .. vim.api.nvim_buf_get_name(0) .. "<CR>", { expr = false, noremap = true, desc = "Run file" })
            end,
          },
        },
      },
      mappings = {
        n = {
          -- [prefix] = { desc = " REPL" },
          -- [prefix .. "r"] = { "<cmd>IronRepl<CR>", desc = "Iron start repl" },
          -- [prefix .. "R"] = { "<cmd>IronRestart<CR>", desc = "Iron restart repl" },
          -- [prefix .. "g"] = { "<cmd>IronFocus<CR>", desc = "Iron go to repl" }, -- jump to
          -- [prefix .. "h"] = { "<cmd>IronHide<CR>", desc = "Iron hide repl" },
          -- [prefix .. "f"] = { "<cmd> lua require 'iron.core'.send_file()<CR>", desc = "File send" },
          -- [prefix .. "l"] = { '<cmd> lua require "iron.core".send_line()<CR>', desc = "Line send" },
          -- [ prefix .. 's' ] = {
          --   "<cmd>lua require('nvim-python-repl').send_statement_definition()<CR>",
          --   noremap = false,
          --   desc = "Send semantic unit to REPL",
          -- },
          -- [ prefix .. 'r' ] = {
          --   '<cmd>lua require("nvim-python-repl").open_repl()<CR>',
          --   noremap = false,
          --   desc = "Opens the REPL in a window split",
          -- },
          -- [ prefix .. 'b' ] = {
          --   "<cmd>lua require('nvim-python-repl').send_buffer_to_repl()<CR>",
          --   noremap = false,
          --   desc = "Send entire buffer to REPL",
          -- },
          -- [ prefix .. 't'] = { desc = " Python REPL toggle" },
          -- [ prefix .. 'te' ] = {
          --   "<cmd>lua require('nvim-python-repl').toggle_execute()<CR>",
          --   noremap = false,
          --   desc = "Toggle automatic command execution in REPL",
          -- },
          -- [ prefix .. 'tv' ] = {
          --   "<cmd>lua require('nvim-python-repl').toggle_vertical()<CR>",
          --   noremap = false,
          --   desc = "Toggle vertical REPL split or horizontal split",
          -- },
        },
        v = {
          -- [prefix] = { desc = " REPL" },
          -- [prefix .. "s"] = {
          --   "<cmd> lua require 'iron.core'.send(nil, core.mark_visual())<CR>",
          --   desc = "Visual send selection",
          -- },
        },
      },
    },
  },
}
