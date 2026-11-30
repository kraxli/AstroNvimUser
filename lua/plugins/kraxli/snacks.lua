-- snacks.nvim on top of snacks.lua: dashboard, notifier, picker extras, spelling, terminals
local prefix_buffer = "<Leader>b"
local prefix_find = "<Leader>f"

local spell_opts = { finder = "vim_spelling", format = "text", layout = { preset = "vscode" }, confirm = "item_action" }
local spell = function() Snacks.picker.spelling(spell_opts) end

--- Picker action: copy entries to the clipboard (one per line): a v/V range in the list window, else the
--- marked entries (<Tab>, <C-a>), else the entry under the cursor (snacks' own "yank" copies only that one).
local function picker_copy(picker)
  local items = {}
  local mode = vim.fn.mode()
  if mode:find "^[vV\22]" and vim.api.nvim_get_current_buf() == picker.list.win.buf then
    vim.cmd("normal! " .. mode:sub(1, 1)) -- leave visual mode (sets '< and '>)
    local from, to = vim.fn.line "'<", vim.fn.line "'>"
    for row = math.min(from, to), math.max(from, to) do
      local it = picker.list:get(picker.list:row2idx(row))
      if it then items[#items + 1] = it end
    end
  else
    items = picker:selected { fallback = true }
  end
  local lines = {}
  for _, it in ipairs(items) do
    local v = type(it.data) == "string" and it.data or it.text
    if v then lines[#lines + 1] = v end
  end
  if #lines > 0 then require("kraxli.utils").copy(table.concat(lines, "\n")) end
end

--- Picker action (normal mode in the search field): jump into the list and start a v / V selection there
local function picker_visual(how)
  return function(picker)
    picker:focus "list"
    vim.cmd("normal! " .. how)
  end
end

---@type LazySpec
return {
  "folke/snacks.nvim",
  opts = {
    dashboard = { enabled = true },
    notifier = { top_down = false },
    picker = {
      actions = { kraxli_copy = picker_copy, kraxli_visual = picker_visual "v", kraxli_visual_line = picker_visual "V" },
      win = {
        -- copy instead of close (<Esc> still closes):
        --   <C-c> / yy        copy the marked entries or the one under the cursor
        --   v / V (normal)    jump into the list and select a range; then y / <C-c> copies it
        input = {
          keys = {
            ["<C-c>"] = { "kraxli_copy", mode = { "n", "i" } },
            ["yy"] = { "kraxli_copy", mode = "n" },
            ["v"] = { "kraxli_visual", mode = "n" },
            ["V"] = { "kraxli_visual_line", mode = "n" },
          },
        },
        list = {
          keys = {
            ["<C-c>"] = { "kraxli_copy", mode = { "n", "x" } },
            ["yy"] = "kraxli_copy",
            ["y"] = { "kraxli_copy", mode = "x" },
          },
        },
      },
    },
  },
  -- stylua: ignore
  keys = {
    { "]]", function() Snacks.words.jump(vim.v.count1) end, desc = "Next Reference", mode = { "n", "t" } },
    { "[[", function() Snacks.words.jump(-vim.v.count1) end, desc = "Prev Reference", mode = { "n", "t" } },
  },
  specs = {
    {
      "AstroNvim/astrocore",
      ---@param opts AstroCoreOpts
      opts = function(_, opts)
        local maps = opts.mappings
        -- buffers
        maps.n[prefix_buffer .. "."] = { function() Snacks.picker.buffers() end, desc = "Buffers list" }
        maps.n[prefix_buffer .. "f"] = { function() Snacks.picker.buffers() end, desc = "Buffers list" }
        -- find
        maps.n[prefix_find .. "j"] = { function() Snacks.picker.jumps() end, desc = "Jump list" }
        maps.n[prefix_find .. "/"] = { function() Snacks.picker.lines() end, desc = "Buffer Lines" }
        maps.n[prefix_find .. "u"] = { function() Snacks.picker.resume() end, desc = "Resume last" }
        maps.n[prefix_find .. "x"] = { function() Snacks.picker.resume() end, desc = "Resume last" }
        maps.n[prefix_find .. "o"] = { function() Snacks.picker.smart() end, desc = "Find buffers/recent/files" }
        maps.n[prefix_find .. "t"] = { function() require("kraxli.term").pick() end, desc = "Terminals" }
        maps.n[prefix_find .. "S"] = { function() Snacks.picker.colorschemes() end, desc = "Colorschemes" }
        -- spelling
        maps.n["z="] = { spell, desc = "Spell suggestions" }
        maps.n["=z"] = { spell, desc = "Spell suggestions" }
        maps.n[prefix_find .. "s"] = { spell, desc = "Spell suggestions" }
        maps.n["]z"] = {
          function()
            vim.cmd "normal! ]S"
            spell()
          end,
          desc = "Next spell suggestions",
        }
        maps.n["[z"] = {
          function()
            vim.cmd "normal! [S"
            spell()
          end,
          desc = "Previous spell suggestions",
        }
        -- insert: delete buffer (shadows native i_CTRL-D)
        maps.i["<C-D>"] = { function() Snacks.bufdelete() end, desc = "Delete Buffer" }
      end,
    },
  },
}
