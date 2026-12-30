local M = {}

---@return LazyPluginSpec
function M.spec()
  return {
    "saghen/blink.cmp",
    version = "1.*",
    event = "VeryLazy",
    dependencies = {
      "rafamadriz/friendly-snippets",
    },
    opts = {
      keymap = {
        preset = "enter",
        ["<C-y>"] = { "select_and_accept" },
      },
      completion = {
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 200,
        },
        menu = {
          draw = {
            treesitter = { "lsp" },
          },
        },
      },
      signature = {
        enabled = true,
      },
    },
  }
end

return M
