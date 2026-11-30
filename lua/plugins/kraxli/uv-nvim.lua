-- uv.nvim: python projects / virtual environments (<leader>vv VenvSelect: kraxli/venv-selector.lua)
local prefix = "<leader>v"
local default_packages = {
  "matplotlib",
  "polars",
  "pyarrow",
  "pyqt5",
  "visidata",
  "openpyxl",
  "ipython",
  "fastexcel",
  "great-tables",
  "xlsxwriter",
  "pandas",
}
-- project dir: the directory nvim was started in
local start_cwd = vim.fn.getcwd()
local function project_dir() return start_cwd end
local uv_project_files = { "pyproject.toml", "uv.lock", ".venv", ".python-version" }

local function in_start_dir(cmd) return "cd " .. vim.fn.shellescape(project_dir()) .. " && " .. cmd end
local function uv_add_defaults_cmd()
  return "uv add " .. table.concat(vim.tbl_map(vim.fn.shellescape, default_packages), " ")
end
local function has_project() return vim.fn.filereadable(project_dir() .. "/pyproject.toml") == 1 end
local function check_uv()
  if vim.fn.executable "uv" == 1 then return true end
  vim.notify("uv not found on PATH", vim.log.levels.ERROR)
  return false
end

local function default_modules()
  if not check_uv() then return end
  local start_dir = project_dir()
  if not has_project() then
    return vim.notify("No uv project in " .. start_dir .. "; use UVInit first", vim.log.levels.WARN)
  end
  require("uv").run_command(in_start_dir(uv_add_defaults_cmd()))
end

local function uv_init()
  if not check_uv() then return end
  local start_dir = project_dir()
  if has_project() then
    vim.notify("uv project exists in " .. start_dir .. "; adding default packages only", vim.log.levels.INFO)
    require("uv").run_command(in_start_dir(uv_add_defaults_cmd()))
  else
    require("uv").run_command(in_start_dir("uv init --no-workspace && " .. uv_add_defaults_cmd()))
  end
end

local function delete_project()
  local start_dir = project_dir()
  local existing = vim.tbl_filter(function(f) return vim.uv.fs_stat(start_dir .. "/" .. f) ~= nil end, uv_project_files)
  if #existing == 0 then return vim.notify("No uv project files in " .. start_dir, vim.log.levels.WARN) end
  local prompt = "Delete uv project in " .. start_dir .. " (" .. table.concat(existing, ", ") .. ")?"
  vim.ui.select({ "No", "Yes" }, { prompt = prompt }, function(choice)
    if choice ~= "Yes" then return end
    for _, f in ipairs(existing) do
      vim.fn.delete(start_dir .. "/" .. f, "rf")
    end
    local venv = start_dir .. "/.venv"
    if vim.env.VIRTUAL_ENV == venv then
      vim.env.PATH = vim.env.PATH:gsub(vim.pesc(venv .. "/bin") .. ":?", "")
      vim.env.VIRTUAL_ENV = nil
    end
    vim.notify("Deleted: " .. table.concat(existing, ", "), vim.log.levels.INFO)
  end)
end

return {
  "benomahony/uv.nvim",
  ft = { "python", "quarto" },
  cmd = { "UVInit", "UVAddDefaults", "UVDeleteProject" },
  dependencies = { "folke/snacks.nvim" },
  specs = {
    { "AstroNvim/astrocore", opts = { mappings = { n = { [prefix] = { desc = "Environment" } } } } },
  },
  -- stylua: ignore
  keys = {
    { prefix .. "i", uv_init, desc = "UV Init (+ default packages)" },
    { prefix .. "M", default_modules, desc = "UV add default modules" },
    { prefix .. "D", delete_project, desc = "UV delete project" },
    { prefix .. "u", function() Snacks.picker.pick "uv_commands" end, desc = "UV commands (selection)" },
  },
  config = function()
    require("uv").setup {
      auto_activate_venv = true,
      notify_activate_venv = true,
      auto_commands = true,
      picker_integration = true,
      keymaps = {
        prefix = prefix,
        commands = false,
        run_file = true,
        run_selection = true,
        run_function = true,
        venv = true,
        init = false,
        add = true,
        remove = true,
        sync = true,
        sync_all = true,
      },
      execution = { run_command = "uv run python", notify_output = true, notification_timeout = 10000 },
    }
    vim.api.nvim_create_user_command("UVInit", uv_init, { force = true, desc = "uv init + add default packages" })
    vim.api.nvim_create_user_command("UVAddDefaults", default_modules, { desc = "uv add default packages" })
    vim.api.nvim_create_user_command("UVDeleteProject", delete_project, { desc = "delete uv project in start dir" })
  end,
}
