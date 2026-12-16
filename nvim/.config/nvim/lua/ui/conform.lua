-- conform.nvim formatter interface

vim.pack.add { "https://github.com/stevearc/conform.nvim" }

Config.later(function()
  require("conform").setup {
    format_on_save = {
      timeout_ms = 300,
      lsp_format = "fallback",
    },
  }
end)
