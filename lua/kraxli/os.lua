--- Single source for OS checks. Never use a bare `vim.fn.has(...)` as a condition:
--- it returns 0/1 and 0 is truthy in Lua.
local M = {}

local function has(feature) return vim.fn.has(feature) == 1 end

M.is_win = has "win32" or has "win64"
M.is_mac = has "mac" or has "macunix"
M.is_unix = not M.is_win and has "unix" -- true on Linux and macOS

return M
