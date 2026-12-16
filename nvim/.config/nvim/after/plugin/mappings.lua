-- Editing mappings (always loaded, also inside vscode-neovim)
-- UI mappings live next to their plugin in lua/ui/

local map_now = function(mode, lhs, rhs, opts)
  Config.now(function()
    vim.keymap.set(mode, lhs, rhs, opts)
  end)
end

local map_later = function(mode, lhs, rhs, opts)
  Config.later(function()
    vim.keymap.set(mode, lhs, rhs, opts)
  end)
end

-- misc
map_later("n", "<leader>so", ":source %<CR>", { desc = "source current file" })
map_later("v", "<leader>xr", ":lua<CR>", { desc = "run current Lua selection" })

-- buffer
map_now("n", "j", "v:count == 0? 'gj' : 'j'", { expr = true, silent = true })
map_now("n", "k", "v:count == 0? 'gk' : 'k'", { expr = true, silent = true })
map_now("n", "<C-u>", "<C-u>zz", { desc = "half page up" })
map_now("n", "<C-d>", "<C-d>zz", { desc = "half page down" })
map_now("n", "<leader>x", ":bd<CR>", { desc = "close current buffer" })

-- trailspace trim
map_later("n", "<leader>ts", require("mini.trailspace").trim, { desc = "Trim trailing spaces" })
