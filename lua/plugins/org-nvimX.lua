-- xheisenbugx/org.nvim: same setup as nvim-orgmode/orgmode in orgmode-nvimX.lua
-- (settings translated with org.nvim's `:Org migrate_config`, see `:h org-migrate`)
local prefix = "<Leader>o"

local file_gtd_actions = "gtd-actions.org"
local dir_org = vim.g.dirPkd .. "/org"
file_path_gtd_actions = dir_org .. "/" .. file_gtd_actions
local cmd_open_org_actions = ":lua vim.cmd(':e ' .. file_path_gtd_actions)"

vim.api.nvim_create_user_command("OrgActions", cmd_open_org_actions, {})
vim.keymap.set("n", "<leader>oo", cmd_open_org_actions .. "<CR>", { noremap = true, desc = "Open gtd-actions" })

return {
  {
    "xheisenbugx/org.nvim",
    main = "org",
    event = "VeryLazy",
    ft = "org",
    opts = {
      org_directory = dir_org,
      agenda_files = { vim.fn.has "unix" and vim.g.dirPkd .. "/**/*" or vim.g.dirPkd .. "/org/**" },
      default_notes_file = file_path_gtd_actions, -- refile
      startup_folded = "showeverything", -- overview, content, showall, showeverything, nofold
      capture = {
        templates = { t = { description = "Task", template = "* TODO %?\nSCHEDULED: %t" } },
      },
      -- replaces nvim-orgmode/org-bullets.nvim
      ui = {
        bullets = { "◉", "○", "✸", "✿" },
        checkboxes = { " ", "", "✓" }, -- unchecked, partial, checked
      },
      mappings = {
        prefix = prefix,
        global = {
          agenda = prefix .. "a",
          capture = prefix .. "c",
        },
        org = {
          set_tags = prefix .. ":",
          todo_next = prefix .. "t",
          todo_prev = prefix .. "T",
          -- not "<prefix>o": keep <leader>oo for :OrgActions
          open_at_point = prefix .. "O",
        },
      },
    },
    dependencies = {
      "AstroNvim/astrocore",
      opts = {
        mappings = {
          n = {
            [prefix] = { desc = "Orgmode" },
          },
        },
      },
    },
    specs = {
      { "nvim-orgmode/org-bullets.nvim", enabled = false }, -- needs nvim-orgmode's tree-sitter parser
      {
        "AstroNvim/astrocore",
        ---@param opts AstroCoreOpts
        opts = function(_, opts)
          opts.autocmds.org_lists = {
            {
              event = "FileType",
              pattern = "org",
              desc = "Continue Org lists or exit empty items",
              callback = function(args)
                local function list_content()
                  local line = vim.api.nvim_get_current_line()
                  return line:match "^%s*[-+]%s+(.*)$"
                    or line:match "^%s+%*%s+(.*)$"
                    or line:match "^%s*%d+[.)]%s+(.*)$"
                end

                local function exit_empty_item(content)
                  if content and (vim.trim(content) == "" or content:match "^%[[ Xx%-]%]%s*$") then
                    vim.api.nvim_set_current_line ""
                    vim.api.nvim_win_set_cursor(0, { vim.fn.line ".", 0 })
                    return true
                  end
                end

                local function is_task_line()
                  local line = vim.api.nvim_get_current_line()
                  local content = line:match "^%*+%s+(.*)$" or list_content() or vim.trim(line)
                  return content:match "^TODO%f[%W]" or content:match "^DONE%f[%W]"
                end

                local function is_headline() return vim.api.nvim_get_current_line():match "^%*+%s" ~= nil end

                -- nvim-orgmode's org_return with org_return_uses_meta_return = true:
                -- table -> next row; nothing after the cursor on a headline / list item -> M-RET;
                -- otherwise a plain <CR>
                local function org_return()
                  local line = vim.api.nvim_get_current_line()
                  if line:match "^%s*|" then
                    require("org").action "table_next_row"
                    return
                  end
                  local rest = line:sub(vim.fn.col ".")
                  if vim.trim(rest) == "" and (is_headline() or list_content()) then
                    require("org").action "meta_return"
                    return
                  end
                  vim.api.nvim_feedkeys(vim.keycode "<CR>", "n", false)
                end

                vim.keymap.set("i", "<CR>", function()
                  if is_task_line() then
                    vim.api.nvim_feedkeys(vim.keycode "<CR>", "n", false)
                    return
                  end
                  if exit_empty_item(list_content()) then return end
                  org_return()
                end, { buffer = args.buf, silent = true, desc = "Continue Org list or exit empty item" })

                vim.keymap.set("n", "o", function()
                  local content = list_content()
                  if is_task_line() then
                    vim.api.nvim_feedkeys("o", "n", false)
                  elseif exit_empty_item(content) then
                    vim.cmd.startinsert()
                  elseif content then
                    require("org").action "meta_return"
                  else
                    vim.api.nvim_feedkeys("o", "n", false)
                  end
                end, { buffer = args.buf, silent = true, desc = "Open line or continue Org list" })
              end,
            },
          }
        end,
      },
    },
  },
}
