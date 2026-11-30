---@type LazySpec
return {
  "okuuva/auto-save.nvim",
  cmd = "ASToggle",
  event = { "InsertLeave", "InsertEnter", "FocusLost" },
  opts = {
    enabled = true,
    trigger_events = {
      immediate_save = { "BufLeave", "FocusLost" },
      defer_save = { "InsertLeave", "TextChanged" }, -- saved after debounce_delay
      cancel_deferred_save = { "InsertEnter" },
    },
    -- only normal file buffers with a filetype (not oil, terminals, prompts or other special buffers)
    condition = function(buf) return vim.bo[buf].filetype ~= "" and vim.bo[buf].buftype == "" end,
    write_all_buffers = false,
    debounce_delay = 1000, -- ms
  },
}
