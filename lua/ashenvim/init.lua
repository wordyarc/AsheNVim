local M = {}

local did_setup = false

function M.setup()
  if did_setup then
    return
  end

  if vim.fn.has("nvim-0.13") == 0 then
    error("AsheNVim requires Neovim >= 0.13")
  end

  require("ashenvim.config.options").setup()
  require("ashenvim.config.autocmds").setup()
  require("ashenvim.config.keymaps").setup()

  local specs = require("ashenvim.bootstrap").build()
  require("ashenvim.core.lazy").setup(specs)
  did_setup = true
end

return M
