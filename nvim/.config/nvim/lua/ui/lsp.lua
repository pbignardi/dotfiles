-- lsp: nvim-lspconfig, mason, mason-lspconfig and lsp keymaps

vim.pack.add {
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/mason-org/mason.nvim",
  "https://github.com/mason-org/mason-lspconfig.nvim",
}

Config.now(function()
  require("mason").setup {
    ui = {
      icons = {
        package_installed = "",
        package_pending = "",
        package_uninstalled = "",
      },
      width = 0.65,
    },
  }
end)

Config.now(function()
  require("mason-lspconfig").setup {
    automatic_enable = true,
  }
end)

Config.later(function()
  local map = function(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { desc = desc })
  end

  map("<C-k>", vim.lsp.buf.signature_help, "signature help")
  map("<leader>gd", vim.lsp.buf.definition, "goto definition")
  map("<leader>gr", vim.lsp.buf.rename, "rename")
  map("<leader>ga", vim.lsp.buf.code_action, "code action")
  map("<leader>gR", ":Pick lsp scope='references'<CR>", "references")
  map("<leader>gi", ":Pick lsp scope='implementation'<CR>", "goto implementation")
  map("<leader>gt", ":Pick lsp scope='type_definition'<CR>", "goto type definition")
  map("<leader>gO", ":Pick lsp scope='document_symbol'<CR>", "document symbols")
  map("<leader>gS", ":Pick lsp scope='workspace_symbol_live'<CR>", "workspace symbols")
  map("<leader>gpd", ":Pick lsp scope='definition'<CR>", "pick definition")
  map("<leader>gpD", ":Pick lsp scope='declaration'<CR>", "pick declaration")
end)
