local prefix = "<leader>v"

-- packages added to every new uv project (UVInit) and via default_modules()
local default_packages = { "matplotlib", "polars", "pyarrow", "pyqt5", "visidata", "openpyxl", "ipython", "fastexcel", "great-tables", "xlsxwriter", "pandas" }
-- more packages: pytest  plotnine plotly jupyter ninejs

-- directory nvim was started in (this file is read at startup by lazy.nvim);
-- all uv project commands below operate on this directory only, never on a parent
local start_dir = vim.fn.getcwd()

-- files/dirs created by `uv init` that belong to the uv project itself (removed by delete_project)
local uv_project_files = { "pyproject.toml", "uv.lock", ".venv", ".python-version" }

local function in_start_dir(cmd) return "cd " .. vim.fn.shellescape(start_dir) .. " && " .. cmd end

local function uv_add_defaults_cmd()
  return "uv add " .. table.concat(vim.tbl_map(vim.fn.shellescape, default_packages), " ")
end

local function has_project() return vim.fn.filereadable(start_dir .. "/pyproject.toml") == 1 end

local function check_uv()
  if vim.fn.executable "uv" == 1 then return true end
  vim.notify("uv not found on PATH", vim.log.levels.ERROR)
  return false
end

-- add/install the default packages to the uv project in start_dir (creates .venv if missing)
local function default_modules()
  if not check_uv() then return end
  if not has_project() then
    return vim.notify("No uv project in " .. start_dir .. "; use UVInit first", vim.log.levels.WARN)
  end
  require("uv").run_command(in_start_dir(uv_add_defaults_cmd()))
end

-- init a uv project in start_dir (if none exists there yet) and add the default packages
local function uv_init()
  if not check_uv() then return end
  if has_project() then
    vim.notify("uv project exists in " .. start_dir .. "; adding default packages only", vim.log.levels.INFO)
    require("uv").run_command(in_start_dir(uv_add_defaults_cmd()))
  else
    -- --no-workspace: never become a member of a workspace found in a parent directory
    require("uv").run_command(in_start_dir("uv init --no-workspace && " .. uv_add_defaults_cmd()))
  end
end

-- delete the uv project in start_dir (pyproject.toml, uv.lock, .venv, .python-version) after confirmation;
-- other files created by `uv init` (main.py, README.md, .gitignore, .git) are left untouched
local function delete_project()
  local existing = vim.tbl_filter(
    function(f) return vim.uv.fs_stat(start_dir .. "/" .. f) ~= nil end,
    uv_project_files
  )
  if #existing == 0 then return vim.notify("No uv project files in " .. start_dir, vim.log.levels.WARN) end

  local prompt = "Delete uv project in " .. start_dir .. " (" .. table.concat(existing, ", ") .. ")?"
  vim.ui.select({ "No", "Yes" }, { prompt = prompt }, function(choice)
    if choice ~= "Yes" then return end
    for _, f in ipairs(existing) do
      vim.fn.delete(start_dir .. "/" .. f, "rf")
    end
    -- drop the venv activation if it pointed at the deleted .venv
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
  -- also load on these keys/commands so they work from any buffer (not only python files)
  cmd = { "UVInit", "UVAddDefaults", "UVDeleteProject" },
  keys = {
    { prefix .. "i", uv_init, desc = "UV Init (+ default packages)" },
    { prefix .. "M", default_modules, desc = "UV add default modules" },
    { prefix .. "D", delete_project, desc = "UV delete project" },
    { prefix .. "u", function() Snacks.picker.pick "uv_commands" end, desc = "UV commands (selection)" },
  },
  dependencies = {
    "folke/snacks.nvim",
    -- "nvim-telescope/telescope.nvim"
  },
  opts = {
    picker_integration = true,
  },
  config = function()
    require("uv").setup {
      -- Auto-activate virtual environments when found
      auto_activate_venv = true,
      notify_activate_venv = true,

      -- Auto commands for directory changes
      auto_commands = true,

      -- Integration with snacks picker
      picker_integration = true,

      -- Keymaps to register (set to false to disable)
      -- keymaps = false  -- Disable all keymaps
      keymaps = {
        prefix = prefix, -- Main prefix for uv commands
        commands = false, -- would map <leader>v itself; uv commands menu is on <prefix>u (keys above)
        run_file = true, -- Run current file (<leader>xr)
        run_selection = true, -- Run selected code (<leader>xs)
        run_function = true, -- Run function (<leader>xf)
        venv = true, -- Environment management (<leader>xe)
        init = false, -- own UVInit / <prefix>i below (adds default packages)
        add = true, -- Add a package (<leader>xa)
        remove = true, -- Remove a package (<leader>xd)
        sync = true, -- Sync packages (<leader>xc)
        sync_all = true, -- Sync all packages, extras and groups (<leader>xC)
        -- Disable specific keymaps
        -- venv = false,
      },

      -- Execution options
      execution = {
        -- Python run command template
        run_command = "uv run python",
        --   run_command = "python -m",  -- Use standard Python instead of uv

        -- Show output in notifications
        notify_output = true,

        -- Notification timeout in ms
        notification_timeout = 10000,
      },
    }

    -- own UVInit (plugin's version fails in existing projects) + default packages
    vim.api.nvim_create_user_command("UVInit", uv_init, { force = true, desc = "uv init + add default packages" })
    vim.api.nvim_create_user_command("UVAddDefaults", default_modules, { desc = "uv add default packages" })
    vim.api.nvim_create_user_command("UVDeleteProject", delete_project, { desc = "delete uv project in start dir" })
  end,
}
