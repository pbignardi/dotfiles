-- debugging with nvim-dap

vim.pack.add {
  "https://github.com/mfussenegger/nvim-dap",
  "https://github.com/igorlfs/nvim-dap-view",
  "https://github.com/nvim-neotest/nvim-nio",
  "https://github.com/jay-babu/mason-nvim-dap.nvim",
  "https://github.com/theHamsta/nvim-dap-virtual-text",
}

Config.now(function()
  local dap = require "dap"
  local dapview = require "dap-view"

  dap.listeners.before.attach.dapui_config = function()
    dapview.open()
  end
  dap.listeners.before.launch.dapui_config = function()
    dapview.open()
  end
  dap.listeners.before.event_terminated.dapui_config = function()
    dapview.close()
  end
  dap.listeners.before.event_exited.dapui_config = function()
    dapview.close()
  end

  require("mason-nvim-dap").setup {
    handlers = {},
  }

  require("nvim-dap-virtual-text").setup()
end)

Config.later(function()
  local map = function(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { desc = desc, silent = true })
  end

  map("<leader>dt", ":lua require('dap').toggle_breakpoint()<CR>", "toggle breakpoint")
  map("<leader>dc", ":lua require('dap').continue()<CR>", "continue")
  map("<leader>do", ":lua require('dap').step_over()<CR>", "step over")
  map("<leader>di", ":lua require('dap').step_into()<CR>", "step into")
  map("<leader>du", ":lua require('dap').step_out()<CR>", "step out")
  map("<leader>dr", ":lua require('dap').repl.toggle()<CR>", "toggle repl")
end)
