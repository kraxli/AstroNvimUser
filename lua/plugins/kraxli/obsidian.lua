-- obsidian.nvim for the notes vault (vim.g.dirPkd), set up like the former telekasten workflow: same
-- folders, file names, templates, plain [[links]], image paths and <Leader>z keys.
-- Helpers for what obsidian.nvim lacks (weekly notes, calendar, …): lua/kraxli/notes.lua.
local prefix = "<Leader>z"
local N = function() return require "kraxli.notes" end
local ob = function(sub)
  return function() vim.cmd("Obsidian " .. sub) end
end

local function panel()
  N().panel {
    { "find notes", ob "quick_switch" },
    { "search notes", ob "search" },
    { "find daily notes", function() N().find_daily() end },
    { "find weekly notes", function() N().find_weekly() end },
    { "goto today", ob "today" },
    { "goto this week", function() N().goto_thisweek() end },
    { "new note", ob "new" },
    { "new templated note", ob "new_from_template" },
    { "follow link", ob "follow_link" },
    { "insert link", function() require("obsidian.actions").insert_link() end },
    { "yank link to note", function() N().yank_notelink() end },
    { "show tags", ob "tags" },
    { "show backlinks", ob "backlinks" },
    { "find friends", function() N().find_friends() end },
    { "rename note", ob "rename" },
    { "paste image and link", ob "paste_img" },
    { "insert image link", function() N().insert_img_link() end },
    { "browse media", function() N().browse_media() end },
    { "preview image", function() N().preview_img() end },
    { "show calendar", function() vim.cmd "CalendarVR" end },
    { "toggle todo", function() require("kraxli.utils").toggle_checkbox() end },
  }
end

return {
  {
    "obsidian-nvim/obsidian.nvim",
    version = false,
    -- notes home must exist (obsidian resolves the workspace strictly); telekasten fell back to "."
    cond = function() return vim.fn.isdirectory(vim.fn.expand(vim.g.dirPkd or "")) == 1 end,
    -- load only for notes inside the vault, not for every markdown file (~55 ms each)
    event = function()
      pcall(require, "user.settings") -- vim.g.dirPkd (options.lua may not have run yet)
      local vault = vim.fn.expand(vim.g.dirPkd or "")
      if vault == "" then return {} end
      return { "BufReadPre " .. vault .. "/*.md", "BufNewFile " .. vault .. "/*.md" }
    end,
    cmd = { "Obsidian", "Calendar", "CalendarH", "CalendarT", "CalendarVR" }, -- calendar-vim (dependency)
    dependencies = { "nvim-telekasten/calendar-vim" },
    specs = {
      { "AstroNvim/astrocore", opts = { mappings = { n = { [prefix .. "f"] = { desc = "Find / search notes" } } } } },
    },
    -- stylua: ignore
    keys = {
      { prefix .. "#", ob "tags", desc = "Show tags" },
      { prefix .. "B", ob "backlinks", desc = "Show back links" },
      { prefix .. "c", "<cmd>CalendarVR<CR>", desc = "Show calendar" },
      { prefix .. "C", "<cmd>CalendarT<CR>", desc = "Calendar" },
      { prefix .. "f#", ob "tags", desc = "Find tags" },
      { prefix .. "fd", function() N().find_daily() end, desc = "Find daily note" },
      { prefix .. "ff", ob "quick_switch", desc = "Find note" },
      { prefix .. "fF", function() N().find_friends() end, desc = "Find friends" },
      { prefix .. "fg", ob "search", desc = "Search notes" },
      { prefix .. "fw", function() N().find_weekly() end, desc = "Find weekly note" },
      { prefix .. "i", function() require("obsidian.actions").insert_link() end, desc = "Insert link" },
      { prefix .. "I", function() N().insert_img_link() end, desc = "Insert image link" },
      { prefix .. "J", ob "paste_img", desc = "Paste img & link" },
      { prefix .. "l", ob "follow_link", desc = "Follow link" },
      { prefix .. "n", ob "new", desc = "New note" },
      { prefix .. "N", ob "new_from_template", desc = "New template note" },
      { prefix .. "m", function() N().browse_media() end, desc = "Browse media" },
      { prefix .. "p", function() N().preview_img() end, desc = "Preview img" },
      { prefix .. "r", ob "rename", desc = "Rename this note" },
      { prefix .. "D", ob "today", desc = "Goto today" },
      { prefix .. "W", function() N().goto_thisweek() end, desc = "Goto this week" },
      { prefix .. "y", function() N().yank_notelink() end, desc = "Yank note link" },
      { prefix .. "z", panel, desc = "Panel" },
      { "]]", function() require("obsidian.actions").insert_link() end, mode = "i", ft = "markdown", desc = "Insert note link" },
    },
    init = function()
      vim.g.obsidian_default_keymap = false -- telekasten set no buffer keys (<CR>, <C-a>, ]o …)
      vim.api.nvim_create_user_command("Tk", "Obsidian", { desc = "Notes (obsidian.nvim; was :Telekasten)" })
      N().setup_calendar()
    end,
    config = function(_, opts)
      require("obsidian").setup(opts)
      -- obsidian-ls runs `pcall(require, "blink.cmp")` on every note it attaches to, only to warn when
      -- blink's markdown sources lack "lsp". That loaded blink + all its sources (~85 ms) when the first
      -- note opened instead of on InsertEnter; our blink config uses the default sources (with "lsp"),
      -- so the check can never warn.
      require("obsidian.lsp.util").check_completion_availability = function() end
    end,
    opts = function()
      local notes = N()
      return {
        legacy_commands = false, -- only :Obsidian <subcommand>
        workspaces = { { name = "pkd", path = notes.home() } },
        picker = { name = "snacks.picker" },
        -- notes look exactly like telekasten's: no generated frontmatter, no UI rendering, no footer
        frontmatter = { enabled = false },
        ui = { enabled = false },
        footer = { enabled = false },
        statusline = { enabled = false },
        -- "uuid-title" file names (%Y%m%d-title); new notes next to the current note ("smart")
        note_id_func = function(title) return notes.note_id(title) end,
        new_notes_location = "current_dir",
        note = { template = "telekasten_base.md" }, -- telekasten template_new_note
        templates = {
          folder = "templates",
          date_format = "YYYY-MM-DD",
          substitutions = { uuid = function() return os.date(notes.uuid_type) end }, -- {{uuid}} in telekasten templates
        },
        daily_notes = {
          folder = "daily",
          date_format = "YYYY-MM-DD",
          default_tags = {},
          workdays_only = false,
          template = nil, -- telekasten had no template_new_daily (empty daily notes)
        },
        -- plain [[path]] links (no alias); paths relative to the notes home (subdirs_in_links = true)
        link = { style = notes.link_style, format = "absolute" },
        attachments = {
          folder = notes.image_subdir,
          img_name_func = notes.img_name,
          img_text_func = notes.img_text_func, -- ![](relative/path) (image_link_style = "markdown")
          confirm_img_paste = false,
        },
        checkbox = { order = { " ", "x" } },
      }
    end,
  },
}
