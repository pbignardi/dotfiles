-- treesitter setup
-- Configure treesitter and textobjects (context lives in lua/ui/treesitter_context.lua)

-- setup treesitter update before plugin installation
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "nvim-treesitter" and kind == "update" then
      if not ev.data.active then
        vim.cmd.packadd "nvim-treesitter"
      end
      vim.cmd "TSUpdate"
    end
  end,
})

-- install treesitter and plugins
vim.pack.add {
  "https://github.com/nvim-treesitter/nvim-treesitter",
  "https://github.com/nvim-treesitter/nvim-treesitter-textobjects",
}

Config.now(require("nvim-treesitter").setup)
Config.now(function()
  require("nvim-treesitter-textobjects").setup {
    move = {
      set_jumps = true,
    },
    select = {
      lookahead = true,
    },
  }
  vim.g.no_plugin_maps = true
end)

local ignored_langs = {
  "latex",
}

-- configure tree-sitter autoinstall parsers
Config.now(function()
  vim.api.nvim_create_autocmd("FileType", {
    callback = function(ev)
      local lang = vim.treesitter.language.get_lang(ev.match)
      local is_ignored = vim.tbl_contains(ignored_langs, lang)
      if is_ignored then
        return
      end

      local available_langs = require("nvim-treesitter").get_available()
      local is_available = vim.tbl_contains(available_langs, lang)

      if is_available then
        local installed_langs = require("nvim-treesitter").get_installed()
        local installed = vim.tbl_contains(installed_langs, lang)
        if not installed then
          require("nvim-treesitter").install(lang):wait()
        end
        vim.treesitter.start()
        vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end,
  })
end)

-- TODO: move into mappings.lua
-- define and configure textobjects
local textobject_move = {
  -- function
  { lhs = "]f", method = "goto_next_start", tag = "@function.outer", desc = "next function start" },
  { lhs = "[f", method = "goto_previous_start", tag = "@function.outer", desc = "previous function start" },
  { lhs = "]F", method = "goto_next_end", tag = "@function.outer", desc = "next function end" },
  { lhs = "[F", method = "goto_previous_end", tag = "@function.outer", desc = "previous function end" },
  -- class
  { lhs = "]c", method = "goto_next_start", tag = "@class.outer", desc = "next class start" },
  { lhs = "[c", method = "goto_previous_start", tag = "@class.outer", desc = "previous class start" },
  { lhs = "]C", method = "goto_next_end", tag = "@class.outer", desc = "next class end" },
  { lhs = "[C", method = "goto_previous_end", tag = "@class.outer", desc = "previous class end" },
  -- function parameters
  { lhs = "]v", method = "goto_next_start", tag = "@parameter.outer", desc = "next parameter" },
  { lhs = "[v", method = "goto_previous_start", tag = "@parameter.outer", desc = "previous parameter" },
  -- loop
  { lhs = "]l", method = "goto_next_start", tag = { "@loop.inner", "@loop.outer" }, desc = "next loop" },
  { lhs = "[l", method = "goto_previous_start", tag = { "@loop.inner", "@loop.outer" }, desc = "previous loop" },
}

local textobject_select = {
  { lhs = "av", method = "select_textobject", tag = "@parameter.outer", desc = "parameter" },
  { lhs = "iv", method = "select_textobject", tag = "@parameter.inner", desc = "parameter" },
  { lhs = "ial", method = "select_textobject", tag = "@assignment.lhs", desc = "assignment left side" },
  { lhs = "iar", method = "select_textobject", tag = "@assignment.rhs", desc = "assignment right side" },
}

Config.later(function()
  -- set textobjects move keymaps
  local tsmove = require "nvim-treesitter-textobjects.move"
  for _, map in ipairs(textobject_move) do
    vim.keymap.set({ "n", "x", "o" }, map.lhs, function()
      tsmove[map.method](map.tag, "textobjects")
    end, { desc = map.desc })
  end

  -- set textobjects move keymaps
  local tsselect = require "nvim-treesitter-textobjects.select"
  for _, map in ipairs(textobject_select) do
    vim.keymap.set({ "x", "o" }, map.lhs, function()
      tsselect[map.method](map.tag, "textobjects")
    end, { desc = map.desc })
  end
end)
