-- aerial.nvim: symbols outline (<Leader>lS)
local filter_kind = {
  "Class",
  "Constructor",
  "Enum",
  "Field",
  "Function",
  "Interface",
  "Method",
  "Module",
  "Namespace",
  "Package",
  "Property",
  "Struct",
  "Trait",
}

--- quarto: <Leader>lS shows the markdown headers when the cursor is in markdown and the code symbols of
--- the cell's language when it is in a code cell (user request). In quarto buffers the only symbol
--- provider is otter-ls, which answers for the language at the cursor and returns nothing in markdown;
--- aerial ignores empty answers, so the outline showed whatever it got last (headers or code).
--- Decided once per key press (no autocmds, nothing at file open): `vim.b.aerial_backends` (aerial's own
--- per-buffer option) = treesitter/markdown (headers) or lsp (otter-ls -> the cell's language server);
--- the language is kept in `vim.b.kraxli_aerial_lang`, so moving to another cell language also switches.

--- language of the otter code cell at the cursor, or "markdown" (also when otter is not active)
local function quarto_lang(buf)
  local ok, keeper = pcall(require, "otter.keeper")
  return ok and keeper.get_current_language_context(buf) or "markdown"
end

local function symbols_outline()
  local aerial = require "aerial"
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].filetype ~= "quarto" then return aerial.toggle() end
  local lang = quarto_lang(buf)
  local changed = vim.b[buf].kraxli_aerial_lang ~= lang
  if changed then
    vim.b[buf].kraxli_aerial_lang = lang
    vim.b[buf].aerial_backends = lang == "markdown" and { "treesitter", "markdown" } or { "lsp" }
    pcall(aerial.refetch_symbols, buf)
    if aerial.is_open() then return end -- open: switch instead of closing
  end
  aerial.toggle()
end

---@type LazySpec
return {
  "stevearc/aerial.nvim",
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        opts.mappings.n["<Leader>lS"] = { symbols_outline, desc = "Symbols outline" }
      end,
    },
  },
  opts = {
    filter_kind = {
      _ = filter_kind,
      -- quarto code cells: also variables / constants (user request)
      quarto = vim.list_extend(vim.deepcopy(filter_kind), { "Variable", "Constant" }),
    },
  },
}
