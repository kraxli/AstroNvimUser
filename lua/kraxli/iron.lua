--- REPL helpers for iron.nvim (python backend selection, object inspection, visidata).
local kos = require "kraxli.os"
local M = {}

-- python commands -------------------------------------------------------------
M.ipython_args = { "--pylab=qt", "--no-autoindent" }

local function find_ipython()
  local ipython = vim.fn.exepath "ipython"
  if ipython == "" then ipython = vim.fn.exepath "ipython3" end
  return ipython ~= "" and ipython or nil
end

local function find_python()
  local python = vim.fn.exepath(kos.is_win and "python" or "python3")
  if python == "" then python = vim.fn.exepath "python" end
  return python ~= "" and python or nil
end

local function find_uv_lock() return vim.fs.find("uv.lock", { upward = true, path = vim.fn.getcwd() })[1] end

--- ipython via uv; uses the uv project (uv.lock) in cwd or a parent dir if there is one.
function M._uv_command()
  if vim.fn.executable "uv" ~= 1 then return nil end
  local cmd = { "uv", "run" }
  local lock = find_uv_lock()
  if lock then vim.list_extend(cmd, { "--project", vim.fs.dirname(lock) }) end
  return vim.list_extend(cmd, { "--with", "ipython", "ipython", unpack(M.ipython_args) })
end

function M._ipython_command()
  local ipython = find_ipython()
  return ipython and { ipython, unpack(M.ipython_args) } or nil
end

function M._python_command()
  local python = find_python()
  return python and { python, "-i" } or nil
end

--- default ("auto"): uv if in a uv project, else ipython, else plain python
function M._py_command()
  if vim.fn.executable "uv" == 1 and find_uv_lock() then return M._uv_command() end
  return M._ipython_command() or M._python_command()
end

M.py_backends = {
  auto = { desc = "auto (uv project > ipython > python)", cmd = function() return M._py_command() end },
  uv = { desc = "uv run ipython", cmd = function() return M._uv_command() end },
  ipython = { desc = "ipython", cmd = function() return M._ipython_command() end },
  python = { desc = "plain python -i", cmd = function() return M._python_command() end },
}
M.py_backend_order = { "auto", "uv", "ipython", "python" }
M.py_backend = "auto"

--- command used by iron for the python repl
function M.py_repl_command()
  local cmd = M.py_backends[M.py_backend].cmd()
  if not cmd then error("iron.nvim: python backend '" .. M.py_backend .. "' is not available (not on PATH)") end
  return cmd
end

--- switch backend; offers to restart a running python REPL so the change takes effect
---@param name string
function M.set_py_backend(name)
  if not M.py_backends[name] then return vim.notify("Unknown python backend: " .. name, vim.log.levels.ERROR) end
  if not M.py_backends[name].cmd() then
    return vim.notify("Python backend '" .. name .. "' is not available (not on PATH)", vim.log.levels.ERROR)
  end
  M.py_backend = name
  vim.notify("Iron python REPL: " .. M.py_backends[name].desc, vim.log.levels.INFO)

  local ok, state = pcall(require, "iron.state")
  if not ok then return end
  local meta = state.get_repl "python"
  if not require("iron.lowlevel").repl_exists(meta) then return end
  vim.ui.select({ "Yes", "No" }, { prompt = "Restart the running python REPL with " .. name .. "?" }, function(choice)
    if choice ~= "Yes" then return end
    vim.schedule(function()
      if require("iron.lowlevel").repl_exists(meta) then vim.api.nvim_buf_delete(meta.bufnr, { force = true }) end
      require("iron.core").repl_for "python"
    end)
  end)
end

function M.select_py_backend()
  vim.ui.select(M.py_backend_order, {
    prompt = "Python REPL (current: " .. M.py_backend .. ")",
    format_item = function(name)
      local available = M.py_backends[name].cmd() and "" or "  [not available]"
      return (name == M.py_backend and "* " or "  ") .. M.py_backends[name].desc .. available
    end,
  }, function(choice)
    if choice then vim.schedule(function() M.set_py_backend(choice) end) end
  end)
end

M.r_command = kos.is_win and "R.exe" or "R"
--- sh REPL: powershell on Windows, zsh elsewhere
function M.sh_command() return kos.is_win and { "powershell" } or { "zsh" } end

-- helpers -----------------------------------------------------------------------
local function send(ft, code) require("iron").core.send(ft, code) end

local function get_visual_selection()
  local _, line_start, col_start = unpack(vim.fn.getpos "v")
  local _, line_end, col_end = unpack(vim.fn.getpos ".")
  return vim.api.nvim_buf_get_text(0, line_start - 1, col_start - 1, line_end - 1, col_end, {})
end

--- variable under cursor (n/i) or visual selection (v/x)
function M.get_vriable_name()
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "x" then return (get_visual_selection()[1]:gsub("%s+", "")) end
  return vim.fn.expand "<cword>"
end
M.get_variable_name = M.get_vriable_name

--- python / R snippet per filetype
local function by_ft(py, r)
  local ft = vim.bo.filetype
  if ft == "python" then
    if py then send("python", { py }) end
  elseif ft == "r" then
    if r then send("r", { r }) end
  end
end

--- export variable to parquet via the REPL and open it in visidata
---@param direction string "float" | "vertical size=50" | "horizontal size=50"
function M.visidata(direction)
  local var_name = M.get_vriable_name()
  vim.fn.mkdir(vim.fn.expand(dir_vd_temp), "p")
  local var_file_path = dir_vd_temp .. var_name .. ".parquet"
  local ft = vim.bo.filetype
  if ft == "python" then
    local code = "try: import chainladder as cl; "
      .. var_name
      .. '.to_frame().to_parquet("'
      .. var_file_path
      .. '") if isinstance('
      .. var_name
      .. " , cl.core.triangle.Triangle) else "
      .. var_name
      .. '.to_parquet("'
      .. var_file_path
      .. '");\rexcept: '
      .. var_name
      .. '.to_parquet("'
      .. var_file_path
      .. '");'
    send("python", kos.is_win and (code .. "; \r ") or { code })
  elseif ft == "r" then
    send("r", { "arrow::write_parquet(" .. var_name .. ', "' .. var_file_path .. '")' })
  end
  vim.uv.sleep(200)
  M.open_visidata(vim.fn.expand(var_file_path), direction)
end

--- open visidata on a file in a snacks terminal
---@param file string
---@param direction? string
function M.open_visidata(file, direction)
  local vd = kos.is_unix and "vd" or "vd.exe"
  direction = direction or "float"
  local dir, size = direction:match "^(%a+)%s*size=(%d+)"
  require("kraxli.term").open({ vd, file }, { direction = dir or direction, size = tonumber(size) })
end

function M.file_run()
  local file_path = vim.api.nvim_buf_get_name(0)
  by_ft('%run "' .. file_path .. '"', 'source("' .. file_path .. '")')
end

function M.reset_clear() by_ft("%reset -f", "rm(list=ls())") end
function M.display_scope() by_ft(nil, "matrix(ls())") end
function M.df_columns()
  local v = M.get_vriable_name()
  by_ft(v .. ".columns", "names(" .. v .. ")")
end
function M.variable_str() return M.get_vriable_name() end
function M.view_var()
  local v = M.get_vriable_name()
  by_ft(v .. ".head()", "View(" .. v .. ")")
end
function M.df_head()
  local v = M.get_vriable_name()
  by_ft(v .. ".head()", "head(" .. v .. ")")
end
function M.df_tail()
  local v = M.get_vriable_name()
  by_ft(v .. ".tail()", "tail(" .. v .. ")")
end
function M.get_var_type()
  local v = M.get_vriable_name()
  by_ft("type(" .. v .. ")", "typeof(" .. v .. ")")
end
function M.debug_quit() by_ft("quit", "Q") end
function M.quit() by_ft("quit()", "q('no')") end
function M.object_summary()
  local v = M.get_vriable_name()
  by_ft(v .. ".describe()", "summary(" .. v .. ")")
end
function M.dim_shape()
  local v = M.get_vriable_name()
  by_ft(v .. ".shape", "dim(" .. v .. ")")
end

return M
