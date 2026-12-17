-- colorscheme configuration

vim.pack.add {
  "https://github.com/TheNiteCoder/mountaineer.vim",
  "https://github.com/navarasu/onedark.nvim",
  "https://github.com/wtfox/luna.nvim",
}

Config.now(function()
  require("onedark").setup {
    style = "warm",
  }
end)

vim.cmd.colorscheme "luna"
