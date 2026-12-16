if vim.g.vscode then
  return
end

local map = function(lhs, rhs, desc)
  vim.keymap.set("n", lhs, rhs, { buffer = 0, desc = desc })
end

map("<leader>mp", "<cmd>LivePreview start<cr>", "Preview")
map("<leader>mc", "<cmd>LivePreview close<cr>", "Close preview")

-- Buffer-local mini.clue group label (merged with the global clues)
vim.b.miniclue_config = {
  clues = { { mode = "n", keys = "<Leader>m", desc = "+markdown" } },
}
