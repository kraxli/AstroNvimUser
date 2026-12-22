-- quarto-nvim + otter (LSP in code cells) + jupytext (open .ipynb as quarto)
local prefix_r = "<leader>r"
vim.env.QUARTO_PYTHON = vim.fn.exepath "python"

return {
  {
    "quarto-dev/quarto-nvim",
    ft = { "quarto" },
    cmd = { "QuartoPreview" },
    dependencies = { { "jmbuhr/otter.nvim", dependencies = { "nvim-treesitter/nvim-treesitter" }, opts = {} } },
    opts = {
      debug = false,
      closePreviewOnExit = true,
      lspFeatures = {
        enabled = true,
        chunks = "",
        languages = { "python", "julia", "bash", "html" },
        diagnostics = { enabled = true, triggers = { "BufWritePost" } },
        completion = { enabled = true },
      },
      codeRunner = {
        enabled = true,
        default_method = "iron",
        never_run = { "yaml" },
      },
    },
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("kraxli_quarto", { clear = true }),
        pattern = { "quarto", "markdown" },
        desc = "Quarto keymaps",
        callback = function(ev)
          local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
          end
          local q = function(fn)
            return function() require("quarto")[fn]() end
          end
          map("n", "<leader>qp", q "quartoPreview", "󰐗 Quarto preview")
          map("n", "<leader>qc", q "quartoClosePreview", "󰐗 Quarto close preview")
          map("n", "<leader>qu", q "quartoUpdatePreview", "󰐗 Quarto update preview")
          map("n", "<leader>qa", "<cmd>QuartoActivate<CR>", "󰐗 Quarto activate")
          map("n", "<leader>qh", "<cmd>QuartoHelp<CR>", "󰐗 Quarto help")
          map("n", "<leader>qd", "<cmd>QuartoDiagnostics<CR>", "󰐗 Quarto diagnostics")
          map("n", prefix_r .. "c", "<cmd>QuartoSend<CR>", "Quarto run cell")
          map("n", prefix_r .. "a", "<cmd>QuartoSendAbove<CR>", "Quarto run cell & above")
          map("n", prefix_r .. "b", "<cmd>QuartoSendBelow<CR>", "Quarto run cell & below")
          map("n", prefix_r .. "A", "<cmd>QuartoSendAll<CR>", "Quarto run all cells")
          map("n", prefix_r .. "l", "<cmd>QuartoSendLine<CR>", "Quarto run line")
          map("n", prefix_r .. "s", "<cmd>QuartoSendLine<CR>", "Quarto run line")
          map({ "v", "x" }, prefix_r .. "s", "<cmd>QuartoSendRange<CR>", "Quarto run visual range")
          map(
            "n",
            prefix_r .. "E",
            function() require("quarto.runner").run_all(true) end,
            "Quarto run everything (all languages)"
          )
          local ok, wk = pcall(require, "which-key")
          -- once per buffer (FileType can fire several times); quarto keys + LazyVim's quit/session keys
          if ok and not vim.b[ev.buf].kraxli_wk_quarto then
            vim.b[ev.buf].kraxli_wk_quarto = true
            wk.add { buffer = ev.buf, mode = { "n", "v" }, { "<leader>q", group = "󰐗 Quarto / quit" } }
          end
        end,
      })
    end,
  },
  {
    -- directly open ipynb files as quarto documents
    "GCBallesteros/jupytext.nvim",
    lazy = false,
    opts = {
      custom_language_formatting = {
        python = { extension = "qmd", style = "quarto", force_ft = "quarto" },
        r = { extension = "qmd", style = "quarto", force_ft = "quarto" },
      },
    },
  },
}
