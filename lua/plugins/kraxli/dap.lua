-- nvim-dap: F-key layout and an R adapter (vscDebugger)
local r_exe = require("kraxli.os").is_win and "R.exe" or "R"

---@type LazySpec
return {
  "mfussenegger/nvim-dap",
  specs = {
    {
      "AstroNvim/astrocore",
      ---@param opts AstroCoreOpts
      opts = function(_, opts)
        local maps = opts.mappings
        local dap = function() return require "dap" end
        maps.n["<F5>"] = { function() dap().continue() end, desc = "Debugger: Start" }
        maps.n["<F6>"] = { function() dap().pause() end, desc = "Debugger: Pause" }
        maps.n["<F7>"] = { function() dap().terminate() end, desc = "Debugger: Stop" } -- AstroNvim: toggle terminal
        maps.n["<S-F5>"] = { function() dap().terminate() end, desc = "Debugger: Stop" }
        maps.n["<C-F5>"] = { function() dap().restart_frame() end, desc = "Debugger: Restart" }
        maps.n["<F8>"] = { function() dap().toggle_breakpoint() end, desc = "Toggle Breakpoint" }
        maps.n["<F9>"] = {
          function()
            vim.ui.input({ prompt = "Condition: " }, function(condition)
              if condition then dap().set_breakpoint(condition) end
            end)
          end,
          desc = "Conditional Breakpoint",
        }
        maps.n["<F10>"] = { function() dap().step_over() end, desc = "Debugger: Step Over" }
        maps.n["<F11>"] = { function() dap().step_into() end, desc = "Debugger: Step Into" }
        maps.n["<F12>"] = { function() dap().step_out() end, desc = "Debugger: Step Out" }
      end,
    },
  },
  config = function()
    -- R: https://github.com/mfussenegger/nvim-dap/discussions/1274, https://manuelhentschel.github.io/vscDebugger/
    local dap = require "dap"
    dap.adapters.r = {
      type = "server",
      port = "18721",
      name = "R",
      executable = { command = r_exe, args = { "--slave", "-e", "vscDebugger::.vsc.listenForDAP()" } },
    }
    dap.configurations.r = {
      {
        type = "r",
        name = "Debug R-File",
        request = "attach",
        debugMode = "file",
        stopOnEntry = false,
        enableVariablesPanel = true,
      },
    }
  end,
}
