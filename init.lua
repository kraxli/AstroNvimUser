-- personal settings (vim.g.dirPkd, vim.g.fileIds, vim.g.kraxli_ai_ignore, …); optional, see lua/user/
pcall(require, "user.settings")
dir_vd_temp = "~/.vd_temp/" -- parquet cache for the visidata helpers (lua/kraxli/iron.lua)

-- bootstrap lazy.nvim, AstroNvim and the user plugins
local lazypath = vim.env.LAZY or vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
if not (vim.env.LAZY or vim.uv.fs_stat(lazypath)) then
  -- stylua: ignore
  vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
end
vim.opt.rtp:prepend(lazypath)

if not pcall(require, "lazy") then
  -- stylua: ignore
  vim.api.nvim_echo({ { ("Unable to load lazy from: %s\n"):format(lazypath), "ErrorMsg" }, { "Press any key to exit...", "MoreMsg" } }, true, {})
  vim.fn.getchar()
  vim.cmd.quit()
end

require "lazy_setup"

-- plugin-free user commands / cmdline abbreviations and the "Save changes?" popup
require "kraxli.commands"
pcall(function() require("kraxli.confirm_popup").setup() end)
-- done list items (`- [x] …`) italic and faded in markdown / text / org (same as ~/.config/nvim)
pcall(function() require("kraxli.done_items").setup() end)

-- Windows: PowerShell as shell
if require("kraxli.os").is_win then
  local powershell_options = {
    shell = vim.fn.executable "pwsh" == 1 and "pwsh" or "powershell",
    shellcmdflag = "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.Encoding]::UTF8;",
    shellredir = "-RedirectStandardOutput %s -NoNewWindow -Wait",
    shellpipe = "2>&1 | Out-File -Encoding UTF8 %s; exit $LastExitCode",
    shellquote = "",
    shellxquote = "",
  }
  for option, value in pairs(powershell_options) do
    vim.opt[option] = value
  end
end
