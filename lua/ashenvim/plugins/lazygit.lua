local M = {}

local root = require("ashenvim.core.root")

local function ensure_lazygit()
  if vim.fn.executable("lazygit") == 1 then
    return true
  end
  vim.notify("lazygit is not installed", vim.log.levels.WARN)
  return false
end

local function lazygit_cwd()
  if ensure_lazygit() then
    require("snacks").lazygit()
  end
end

local function lazygit_root()
  if ensure_lazygit() then
    require("snacks").lazygit({ cwd = root.project() })
  end
end

---@return LazyPluginSpec
function M.spec()
  return {
    "folke/snacks.nvim",
    opts = {
      lazygit = {},
    },
    keys = {
      { "<leader>gg", lazygit_root, desc = "Lazygit (root dir)" },
      { "<leader>gG", lazygit_cwd, desc = "Lazygit (cwd)" },
    },
  }
end

return M
