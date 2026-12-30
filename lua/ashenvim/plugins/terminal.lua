local M = {}

local root = require("ashenvim.core.root")

local function terminal_cwd()
  require("snacks").terminal()
end

---snacks tells terminals apart by directory and count, so a focused terminal has to keep its own.
local function root_terminal()
  local focused = vim.b.snacks_terminal
  if focused then
    return { cwd = focused.cwd, count = vim.v.count ~= 0 and vim.v.count or focused.id }
  end
  return { cwd = root.project() }
end

local function terminal_root()
  require("snacks").terminal(nil, root_terminal())
end

local function focus_terminal_root()
  require("snacks").terminal.focus(nil, root_terminal())
end

---@return LazyPluginSpec
function M.spec()
  return {
    "folke/snacks.nvim",
    opts = {
      terminal = {},
    },
    keys = {
      { "<leader>fT", terminal_cwd, desc = "Terminal (cwd)" },
      { "<leader>ft", terminal_root, desc = "Terminal (root dir)" },
      { "<C-/>", focus_terminal_root, mode = { "n", "t" }, desc = "Terminal (root dir)" },
      -- tmux compatibility: legacy terminals encode Ctrl+/ as Ctrl+_
      { "<C-_>", focus_terminal_root, mode = { "n", "t" }, desc = "which_key_ignore" },
    },
  }
end

return M
