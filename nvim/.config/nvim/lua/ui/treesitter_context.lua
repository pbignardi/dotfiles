-- show the enclosing function/class at the top of the window

vim.pack.add { "https://github.com/nvim-treesitter/nvim-treesitter-context" }

Config.now(require("treesitter-context").setup)
