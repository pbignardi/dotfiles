-- leader keys (set first: lua/ui modules define <leader> maps before plugin/ runs)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- use _G.config from minimax for persistent data across config scripts
_G.Config = {}

-- create custom config autogroup
local gr = vim.api.nvim_create_augroup("custom-config", {})
Config.new_autocmd = function(event, pattern, callback, desc)
  local opts = { group = gr, pattern = pattern, callback = callback, desc = desc }
  vim.api.nvim_create_autocmd(event, opts)
end

-- install mini.nvim
vim.pack.add { "https://github.com/nvim-mini/mini.nvim" }

-- configure now and later functions
local misc = require "mini.misc"
Config.now = function(f)
  misc.safely("now", f)
end
Config.later = function(f)
  misc.safely("later", f)
end
Config.now_if_args = vim.fn.argc(-1) > 0 and Config.now or Config.later
Config.on_event = function(ev, f)
  misc.safely("event:" .. ev, f)
end
Config.on_filetype = function(ft, f)
  misc.safely("filetype:" .. ft, f)
end

-- UI / IDE features, skipped inside vscode-neovim.
-- Editing features live in plugin/ and are always loaded.
-- Order matters: mini (icons) before completions, lsp (mason) before debug.
if not vim.g.vscode then
  local ui_modules = {
    "options",
    "colors",
    "mini",
    "pick",
    "lsp",
    "completions",
    "conform",
    "treesitter_context",
    "ai",
    "term",
    "debug",
    "markdown",
  }
  for _, name in ipairs(ui_modules) do
    Config.now(function()
      require("ui." .. name)
    end)
  end
end
