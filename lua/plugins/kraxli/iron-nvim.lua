-- iron.nvim REPL for python / quarto; helpers in lua/kraxli/iron.lua
local prefix = "<leader>r"
local file_types = { "python", "quarto" }
local I = function() return require "kraxli.iron" end

--- buffer-local REPL keymaps for python / quarto buffers
-- keys of the quarto runner (kraxli/quarto.lua), which win in quarto buffers
local quarto_owned = {
  n = { c = true, a = true, b = true, A = true, l = true, s = true, E = true },
  v = { s = true },
}

local function set_buffer_keys(buf)
  local is_quarto = vim.bo[buf].filetype == "quarto"
  local function map(mode, lhs, rhs, desc)
    if is_quarto and type(mode) == "string" and (quarto_owned[mode] or {})[lhs] then return end
    vim.keymap.set(mode, prefix .. lhs, rhs, { buffer = buf, desc = desc })
  end
  local core = function() return require "iron.core" end
  local send_raw = function(s)
    return function() require("iron").core.send(nil, s) end
  end

  -- object browser
  map("n", "ov", function() I().view_var() end, "View")
  map("n", "od", function() I().dim_shape() end, "Shape / dim")
  map("n", "os", function() I().variable_str() end, "Variable string")
  map("n", "oc", function() I().df_columns() end, "Display (col) names")
  map("n", "oS", function() I().object_summary() end, "Summary")
  map({ "n", "v" }, "oh", function() I().df_head() end, "Df head")
  map({ "n", "v" }, "ot", function() I().df_tail() end, "Df tail")
  map({ "n", "v" }, "oT", function() I().get_var_type() end, "Type")
  map({ "n", "v" }, "h", function() I().df_head() end, "Df head")
  map({ "n", "v" }, "t", function() I().df_tail() end, "Df tail")
  map("n", "Q", function() I().debug_quit() end, "Debug quit")
  map("n", "q", function() I().quit() end, "Quit REPL")
  map("n", "c", function() I().reset_clear() end, "Reset / Clear")

  -- general
  map("n", "R", "<cmd>IronRepl<CR><ESC>", " Start / toggle REPL")
  map("n", "T", "<cmd>IronRepl<CR><ESC>", " Start / toggle REPL")
  map("n", "r", "<cmd>IronRestart<CR><ESC>", " Restart REPL")
  map("n", "i", "<cmd>IronFocus<CR>", " Jump (in)to REPL")
  map("n", "H", "<cmd>IronHide<CR>", "Hide REPL")
  map("n", "F", function() core().send_file() end, "Send file")
  map("n", "f", function() I().file_run() end, "Run file")
  map("n", "l", function() core().send_line() end, "Send line")
  map("n", "s", function() core().send_line() end, "Send line")
  map("v", "l", function() core().visual_send() end, "Send selection")
  map("v", "s", function() core().visual_send() end, "Send selection")
  map("n", "xf", "<cmd>lua require('iron.core').run_motion('send_motion')<CR>af", "Send function")
  map("n", "w", "viw<cmd>lua require('iron.core').visual_send()<CR><ESC>", "Send word / variable")
  map("n", "<cr>", send_raw(string.char(13)), "Send return to repl")
  map("n", "p", function() core().send_paragraph() end, "Send paragraph")
  map("n", "b", function() core().send_paragraph() end, "Send block")
  map("n", "I", send_raw(string.char(3)), "Interrupt")
  map("n", "K", function() core().close_repl() end, "Exit / close")
  map("n", "L", send_raw(string.char(12)), "Clear")
  for _, k in ipairs { "u", "C", "xu", "xc" } do
    map("n", k, function() core().send_until_cursor() end, "Send until cursor")
  end

  -- visidata
  map({ "n", "v" }, "v", function() I().visidata "float" end, "View DF")
  map("n", "Vs", function() I().visidata "vertical size=50" end, "View DF vertical")
  map("n", "Vh", function() I().visidata "horizontal size=50" end, "View DF horizontal")

  local ok, wk = pcall(require, "which-key")
  if ok and not vim.b[buf].kraxli_wk_iron then -- once per buffer (FileType can fire several times)
    vim.b[buf].kraxli_wk_iron = true
    wk.add {
      buffer = buf,
      mode = { "n", "v" },
      { prefix, group = " REPL" },
      { prefix .. "V", group = " Visidata" },
      { prefix .. "o", group = " Object Browser" },
      { prefix .. "x", group = " Execute / run" },
    }
  end
end

return {
  "Vigemus/iron.nvim",
  ft = file_types,
  cmd = { "IronRepl", "IronPythonSelect" },
  -- stylua: ignore
  keys = {
    { prefix .. "P", function() I().select_py_backend() end, desc = "Select python REPL (uv/ipython/python)" },
  },
  specs = {
    {
      "AstroNvim/astrocore",
      -- astrocore map (a lazy `keys` entry would lose against AstroNvim's ToggleTerm python on this key)
      opts = { mappings = { n = { ["<Leader>tp"] = { "<Cmd>IronRepl<CR><Esc>", desc = "Open Iron repl vsplit" } } } },
    },
  },
  init = function()
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("kraxli_iron", { clear = true }),
      pattern = file_types,
      desc = "Iron repl keymaps",
      callback = function(ev) set_buffer_keys(ev.buf) end,
    })
  end,
  config = function()
    vim.api.nvim_create_user_command("IronPythonSelect", function(o)
      if o.args ~= "" then
        I().set_py_backend(o.args)
      else
        I().select_py_backend()
      end
    end, { nargs = "?", complete = function() return I().py_backend_order end, desc = "Select python REPL backend" })

    require("iron.core").setup {
      config = {
        scratch_repl = true,
        repl_definition = {
          sh = { command = function() return I().sh_command() end },
          python = {
            command = function() return I().py_repl_command() end,
            format = require("iron.fts.common").bracketed_paste_python,
          },
          r = { command = I().r_command },
        },
        repl_open_cmd = require("iron.view").split.vertical("40%", {
          winfixwidth = false,
          winfixheight = false,
          number = true,
        }),
      },
      keymaps = {
        send_motion = "<leader>rm",
        send_code_block = "<leader>rB",
      },
      highlight = { italic = true },
      ignore_blank_lines = true,
    }
  end,
}
