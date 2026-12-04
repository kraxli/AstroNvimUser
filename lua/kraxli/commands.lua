--- Plugin-free user commands and command-line abbreviations (loaded from init.lua).
--- Plugin commands live in their plugin files (lua/plugins/*.lua).
local cmd = vim.api.nvim_create_user_command
local utils = function() return require "kraxli.utils" end
local text = function() return require "kraxli.text" end

-- file explorers -------------------------------------------------------------
cmd("Nt", "Neotree position=current", { desc = "Neo-tree in the current window" })
cmd("Nexplorer", "Neotree position=current", { desc = "Neo-tree in the current window" })
cmd("E", "Oil", { desc = "Oil" })
cmd("O", "Oil", { desc = "Oil" })
cmd("Explorer", "Oil", { desc = "Oil" })

-- quit -----------------------------------------------------------------------
cmd("Q", "q", { desc = "Quit" })
cmd("Qa", "qa", { desc = "Quit all" })

-- text -----------------------------------------------------------------------
cmd("HeaderPromote", function() text().header_promote() end, { desc = "Markdown header promote" })
cmd("HeaderDemote", function() text().header_demote() end, { desc = "Markdown header demote" })
cmd(
  "Number",
  function(o) text().numbered_list(o.line1, o.line2) end,
  { range = "%", desc = "Number the lines as a list (1. 2. …)" }
)
cmd(
  "NumberedList",
  function(o) text().numbered_list(o.line1, o.line2, o.args ~= "" and o.args or nil) end,
  { range = true, nargs = "?", desc = "Number the lines as a list; optional separator (default .)" }
)
cmd(
  "WordCount",
  function() vim.api.nvim_feedkeys(vim.keycode "gvg<C-g><Esc>", "n", false) end,
  { range = true, desc = "Word count of the last visual selection" }
)
-- clean up text copied from Copilot: drop "┃" gutters (with leading spaces / " *┃"), ●/• bullets -> "-", non-breaking space -> `
cmd("CopilotFormat", function(o)
  for _, s in ipairs { { [[\m *\*\=┃]], "" }, { "●", "-" }, { "•", "-" }, { [[\%u00a0]], "`" } } do
    vim.cmd(("keeppatterns silent %d,%ds/%s/%s/ge"):format(o.line1, o.line2, s[1], s[2]))
  end
end, { range = "%", desc = "Format text copied from Copilot" })

-- paths ----------------------------------------------------------------------
cmd("CopyPathAbs", function() utils().copy_absolute_path() end, { desc = "Copy absolute path" })
cmd("CopyPathRel", function() utils().copy_relative_path() end, { desc = "Copy relative path" })
cmd("ShowPathAbs", function() utils().show_absolute_path() end, { desc = "Show absolute path" })
cmd("Pwd", function() utils().copy_dir() end, { desc = "Copy file directory" })
cmd("CopyDir", function() utils().copy_dir(false) end, { desc = "Copy file directory" })
cmd("CopyDirQuotes", function() utils().copy_dir(true) end, { desc = "Copy file directory (quoted)" })

cmd("Cd2Nvim", function() vim.fn.chdir(vim.fn.stdpath "config") end, { desc = "cd to the nvim config" })

-- personal files/dirs (need the lua/user/settings.lua globals; paths expanded at call time) -----
local function edit(path_fn)
  return function() vim.cmd.edit(vim.fn.fnameescape(vim.fn.expand(path_fn()))) end
end
local function cd(path_fn)
  return function() vim.fn.chdir(vim.fn.expand(path_fn())) end
end

if rawget(_G, "dirGdrive") and rawget(_G, "fileIds") then
  cmd("Ids", edit(function() return dirGdrive .. fileIds end), { desc = "Id file" })
end
if vim.g.dirOnedrive then
  cmd("HelpVim", edit(function() return vim.g.dirOnedrive .. "VimWiki/VimCommands_learning_Vi_Vim.wiki" end), {})
  cmd("Bash", edit(function() return vim.g.dirOnedrive .. "SoftwareTools/Linux/Shell/bash_summary.sh" end), {})
  cmd("TBash", edit(function() return vim.g.dirOnedrive .. "SoftwareTools/Linux/Shell/bash_summary.sh" end), {})
  cmd("Cd2D", cd(function() return vim.g.dirOnedrive .. "03_Coding/D" end), {})
  cmd("Cd2Python", cd(function() return vim.g.dirOnedrive .. "03_Coding/Python" end), {})
end
if vim.g.dirDbox then
  cmd(
    "InstallLinux",
    edit(function() return vim.g.dirDbox .. "LinuxInstall/A_linux_mint_install_2025_woNvim.sh" end),
    {}
  )
  cmd("InstallNvim", edit(function() return vim.g.dirDbox .. "LinuxInstall/nvim_install.sh" end), {})
end
if vim.g.dirPkd then cmd("Cd2Pkd", cd(function() return vim.g.dirPkd end), {}) end
cmd("Plugins", "edit /home/dave/.config/nvim/config/plugins.yaml", {})

-- command-line abbreviations ---------------------------------------------------
for lhs, rhs in pairs {
  Q = "q",
  Qa = "qa",
  W = "w",
  Wa = "wa",
  ww = "w!",
  wwa = "wa!",
  X = "x",
  Xa = "xa",
  XA = "xA",
  xx = "x!",
  Xx = "x!",
  XX = "x!",
  xxa = "xa!",
  qq = "q!",
  qqa = "qa!",
  ee = "e!",
} do
  -- only expand when the abbreviation is the whole ':' command line so far (i.e. at its start), so e.g.
  -- `:lua W.x` or a search for "X" are left alone
  vim.cmd(
    ("cnoreabbrev <expr> %s (getcmdtype() ==# ':' && getcmdline() ==# '%s') ? '%s' : '%s'"):format(lhs, lhs, rhs, lhs)
  )
end
