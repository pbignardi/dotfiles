-- editing options (always loaded, also inside vscode-neovim)
-- leader keys are set in init.lua, UI options live in lua/ui/options.lua
-- mini.basics (plugin/mini.lua) already sets undofile, breakindent,
-- ignorecase, smartcase and more: only differences from it go here

vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.expandtab = true
vim.o.clipboard = "unnamedplus"
vim.o.hlsearch = false
vim.o.swapfile = false
vim.o.completeopt = "menuone,noinsert" -- mini.basics uses noselect
