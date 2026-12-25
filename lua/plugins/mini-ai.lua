-- mini.ai, set up like the LazyVim config (LazyVim's coding.lua + its `k` block object): extra text objects
-- next to AstroNvim's treesitter ones (af, ac, ak, aa, ao, a? and the i… variants, which win for their keys):
-- q quotes, b brackets, g whole file, u / U function call, d digits, e CamelCase / snake_case part, t tag,
-- an / in next, al / il last, g[ / g] go to the edge of a text object.

--- `g`: whole buffer (`ig` without leading / trailing blank lines), = LazyVim.mini.ai_buffer
local function ai_buffer(ai_type)
  local start_line, end_line = 1, vim.fn.line "$"
  if ai_type == "i" then
    local first_nonblank, last_nonblank = vim.fn.nextnonblank(start_line), vim.fn.prevnonblank(end_line)
    if first_nonblank == 0 or last_nonblank == 0 then return { from = { line = start_line, col = 1 } } end
    start_line, end_line = first_nonblank, last_nonblank
  end
  local to_col = math.max(vim.fn.getline(end_line):len(), 1)
  return { from = { line = start_line, col = 1 }, to = { line = end_line, col = to_col } }
end

--- which-key labels for the text objects (= LazyVim.mini.ai_whichkey)
local function ai_whichkey(opts)
  local objects = {
    { " ", desc = "whitespace" }, { '"', desc = '" string' }, { "'", desc = "' string" },
    { "(", desc = "() block" }, { ")", desc = "() block with ws" }, { "<", desc = "<> block" },
    { ">", desc = "<> block with ws" }, { "?", desc = "user prompt" }, { "U", desc = "use/call without dot" },
    { "[", desc = "[] block" }, { "]", desc = "[] block with ws" }, { "_", desc = "underscore" },
    { "`", desc = "` string" }, { "a", desc = "argument" }, { "b", desc = ")]} block" },
    { "c", desc = "class" }, { "d", desc = "digit(s)" }, { "e", desc = "CamelCase / snake_case" },
    { "f", desc = "function" }, { "g", desc = "entire file" }, { "i", desc = "indent" },
    { "k", desc = "block" }, { "o", desc = "block, conditional, loop" }, { "q", desc = "quote `\"'" },
    { "t", desc = "tag" }, { "u", desc = "use/call" }, { "{", desc = "{} block" }, { "}", desc = "{} with ws" },
  }
  local ret = { mode = { "o", "x" } }
  local mappings = vim.tbl_extend("force", {}, {
    around = "a", inside = "i", around_next = "an", inside_next = "in", around_last = "al", inside_last = "il",
  }, opts.mappings or {})
  mappings.goto_left, mappings.goto_right = nil, nil
  for name, prefix in pairs(mappings) do
    name = name:gsub("^around_", ""):gsub("^inside_", "")
    ret[#ret + 1] = { prefix, group = name }
    for _, obj in ipairs(objects) do
      ret[#ret + 1] = { prefix .. obj[1], desc = obj.desc }
    end
  end
  require("which-key").add(ret, { notify = false })
end

---@type LazySpec
return {
  "nvim-mini/mini.ai",
  event = "VeryLazy",
  opts = function()
    local ai = require "mini.ai"
    return {
      n_lines = 500,
      custom_textobjects = {
        o = ai.gen_spec.treesitter { -- code block
          a = { "@block.outer", "@conditional.outer", "@loop.outer" },
          i = { "@block.inner", "@conditional.inner", "@loop.inner" },
        },
        f = ai.gen_spec.treesitter { a = "@function.outer", i = "@function.inner" }, -- function
        c = ai.gen_spec.treesitter { a = "@class.outer", i = "@class.inner" }, -- class
        k = ai.gen_spec.treesitter { a = "@block.outer", i = "@block.inner" }, -- block
        t = { "<([%p%w]-)%f[^<%w][^<>]->.-</%1>", "^<.->().*()</[^/]->$" }, -- tags
        d = { "%f[%d]%d+" }, -- digits
        e = { -- word with case
          { "%u[%l%d]+%f[^%l%d]", "%f[%S][%l%d]+%f[^%l%d]", "%f[%P][%l%d]+%f[^%l%d]", "^[%l%d]+%f[^%l%d]" },
          "^().*()$",
        },
        g = ai_buffer, -- buffer
        u = ai.gen_spec.function_call(), -- u for "Usage"
        U = ai.gen_spec.function_call { name_pattern = "[%w_]" }, -- without dot in function name
      },
    }
  end,
  config = function(_, opts)
    require("mini.ai").setup(opts)
    local wk = require("lazy.core.config").plugins["which-key.nvim"]
    if wk and wk._.loaded then
      vim.schedule(function() ai_whichkey(opts) end)
    else
      vim.api.nvim_create_autocmd("User", {
        pattern = "LazyLoad",
        callback = function(ev)
          if ev.data ~= "which-key.nvim" then return end
          vim.schedule(function() ai_whichkey(opts) end)
          return true
        end,
      })
    end
  end,
}
