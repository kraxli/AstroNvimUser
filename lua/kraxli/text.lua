--- Text helpers (formerly Vimscript in lua/raw.lua): markdown header promote / demote, numbered lists.
--- Callers: :HeaderPromote / :HeaderDemote, <leader>zh / <leader>zH (text files), :NumberedList, :Number.
--- The Vim regexes of the original functions are kept (vim.fn.match / vim.fn.substitute).
local M = {}

local header_depth_max = 6

--- add v:count1 `#` to the header on line `lnum` (default: cursor line); plain lines become headers
---@param lnum? integer
function M.header_promote(lnum)
  lnum = lnum or vim.fn.line "."
  local line = vim.fn.getline(lnum)
  local num_hashs = #vim.fn.substitute(line, [[^\(\s*#*\).*$]], [[\1]], "")
  local hashs2add = ("#"):rep(math.min(vim.v.count1 + num_hashs, header_depth_max))

  if vim.fn.match(line, [[^\s*#\{1,]] .. header_depth_max .. [[}\s]]) >= 0 then
    local pattern = [[^\(\s*\)#\{1,]] .. (header_depth_max - 1) .. [[} \(.*$\)]]
    vim.fn.setline(lnum, vim.fn.substitute(line, pattern, [[\1]] .. hashs2add .. [[ \2]], ""))
  elseif vim.fn.match(line, [=[^\s*[^#]]=]) >= 0 then
    vim.fn.setline(lnum, vim.fn.substitute(line, [[^\(\s*\)\(.*$\)]], [[\1]] .. hashs2add .. [[ \2]], ""))
  end
end

--- remove v:count1 `#` from the header on line `lnum` (default: cursor line); `# x` becomes `x`
---@param lnum? integer
function M.header_demote(lnum)
  lnum = lnum or vim.fn.line "."
  local line = vim.fn.getline(lnum)
  local hashs2subtract = vim.v.count1
  local num_hashs = #vim.fn.substitute(line, [[^\(\s*#*\).*$]], [[\1]], "")
  local num_hashs_new = num_hashs >= hashs2subtract and num_hashs - hashs2subtract or header_depth_max

  if vim.fn.match(line, [[^\s*#\{2,]] .. header_depth_max .. [[}\s]]) >= 0 then
    local pattern = [[^\(\s*#\{1,]] .. header_depth_max .. [[}\) \(.*$\)]]
    vim.fn.setline(lnum, vim.fn.substitute(line, pattern, ("#"):rep(num_hashs_new) .. [[ \2]], ""))
  elseif vim.fn.match(line, [[^\s*#\{1}\s]]) >= 0 then
    vim.fn.setline(lnum, vim.fn.substitute(line, [[^\(\s*\)# \(.*$\)]], [[\1\2]], ""))
  end
end

--- number the lines `line1`..`line2` as a list: `1. `, `2. `, … after the indent
--- (see https://github.com/kraxli/vim-mkd-org/blob/master/autoload/mkdd.vim)
---@param line1 integer
---@param line2 integer
---@param style? string separator after the number (default ".")
function M.numbered_list(line1, line2, style)
  style = style or "."
  for lnum = line1, line2 do
    local list_num = lnum - line1 + 1
    local line = vim.fn.getline(lnum)
    vim.fn.setline(lnum, vim.fn.substitute(line, [[^\(\s*\)]], [[\1]] .. list_num .. style .. " ", ""))
  end
end

return M
