-- Mini.nvim editing plugins (always loaded, also inside vscode-neovim)
-- UI mini modules live in lua/ui/mini.lua

-- mini.basics
Config.now(require("mini.basics").setup)

-- mini.ai
Config.later(require("mini.ai").setup)

-- mini.surround
Config.later(require("mini.surround").setup)

-- mini.pairs
Config.later(require("mini.pairs").setup)

-- mini.comment
Config.later(require("mini.comment").setup)

-- mini.trailspace
Config.later(require("mini.trailspace").setup)

-- mini.git
Config.now(require("mini.git").setup)
