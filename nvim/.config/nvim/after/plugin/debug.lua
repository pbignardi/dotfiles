-- setup debug plugins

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
