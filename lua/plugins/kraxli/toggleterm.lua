-- toggleterm terminals (same behaviour as ~/.config/nvim):
--   <Leader>tf / th / tv  one shared terminal for all positions (replaces AstroNvim's :ToggleTerm keys). The first
--                         press opens it; hidden: show it at the key's position; shown there: hide it; shown
--                         elsewhere: move it there.
--   <Leader>tF / tH / tV  one terminal per position (float / bottom / right), each toggled on its own key.
--   <F7>, <C-/>           the bottom one (= <Leader>tH; LazyVim: <C-/> / <F7> terminal at the root dir)
--   <M-;>                 the right one (= <Leader>tV, as in LazyVim); <C-'> and <Leader>tl (= <Leader>gg) removed
-- Own ids (1000+), so they are not toggleterm's numbered terminals (:ToggleTerm, <Leader>tP, overseer).
local ids = { shared = 1000, float = 1001, horizontal = 1002, vertical = 1003 }
local sizes = { horizontal = 10, vertical = 80 } -- as AstroNvim's th / tv
local terms = {} ---@type table<string, Terminal>

---@param name "shared"|"float"|"horizontal"|"vertical"
---@param direction "float"|"horizontal"|"vertical"
local function term(name, direction)
  return function()
    local t = terms[name]
    if not t then
      t = require("toggleterm.terminal").Terminal:new { id = ids[name], direction = direction, hidden = true, display_name = name }
      terms[name] = t
    end
    if t:is_open() then
      if t.direction == direction then return t:close() end
      t:close()
    end
    t:open(sizes[direction], direction)
  end
end

---@type LazySpec
return {
  "akinsho/toggleterm.nvim",
  optional = true,
  specs = {
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        mappings = {
          n = {
            ["<Leader>tf"] = { term("shared", "float"), desc = "Terminal float (shared)" },
            ["<Leader>th"] = { term("shared", "horizontal"), desc = "Terminal horizontal (shared)" },
            ["<Leader>tv"] = { term("shared", "vertical"), desc = "Terminal vertical (shared)" },
            ["<Leader>tF"] = { term("float", "float"), desc = "Terminal float (own)" },
            ["<Leader>tH"] = { term("horizontal", "horizontal"), desc = "Terminal horizontal (own)" },
            ["<Leader>tV"] = { term("vertical", "vertical"), desc = "Terminal vertical (own)" },
            ["<Leader>tl"] = false, -- lazygit: <Leader>gg
            ["<F7>"] = { term("horizontal", "horizontal"), desc = "Toggle terminal" },
            ["<C-/>"] = { term("horizontal", "horizontal"), desc = "Toggle terminal" },
            ["<C-_>"] = { term("horizontal", "horizontal"), desc = "which_key_ignore" }, -- <C-/> in many terminals
            ["<M-;>"] = { term("vertical", "vertical"), desc = "Toggle terminal (right)" },
            ["<C-'>"] = false,
          },
          i = {
            ["<F7>"] = { term("horizontal", "horizontal"), desc = "Toggle terminal" },
            ["<C-'>"] = false,
          },
          t = {
            ["<F7>"] = { term("horizontal", "horizontal"), desc = "Toggle terminal" },
            ["<C-/>"] = { term("horizontal", "horizontal"), desc = "Toggle terminal" },
            ["<C-_>"] = { term("horizontal", "horizontal"), desc = "which_key_ignore" },
            ["<M-;>"] = { term("vertical", "vertical"), desc = "Toggle terminal (right)" },
            ["<C-'>"] = false,
          },
        },
      },
    },
  },
}
