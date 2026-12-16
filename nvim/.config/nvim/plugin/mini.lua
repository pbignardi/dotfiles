-- Mini.nvim editing plugins (always loaded, also inside vscode-neovim)
-- UI mini modules live in lua/ui/mini.lua

-- mini.basics
Config.now(require("mini.basics").setup)

-- mini.ai
-- f: function, c: class, r: loop (treesitter), o: function call
Config.later(function()
  local ai = require "mini.ai"
  ai.setup {
    custom_textobjects = {
      f = ai.gen_spec.treesitter { a = "@function.outer", i = "@function.inner" },
      c = ai.gen_spec.treesitter { a = "@class.outer", i = "@class.inner" },
      r = ai.gen_spec.treesitter { a = "@loop.outer", i = "@loop.inner" },
      o = ai.gen_spec.function_call(),
    },
  }
end)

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
