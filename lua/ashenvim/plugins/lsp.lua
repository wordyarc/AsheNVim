local M = {}

---@param picker AshenPickerProvider
---@return LazyPluginSpec[]
function M.spec(picker)
  local servers = {
    lua_ls = {
      settings = {
        Lua = {
          runtime = {
            version = "LuaJIT",
          },
          completion = {
            callSnippet = "Replace",
          },
          hint = {
            enable = true,
          },
          workspace = {
            checkThirdParty = false,
            library = { vim.env.VIMRUNTIME, require("ashenvim.core.lazy").path },
          },
        },
      },
    },
    rust_analyzer = {},
  }

  return {
    {
      "mason-org/mason.nvim",
      cmd = "Mason",
      build = ":MasonUpdate",
      keys = {
        { "<leader>cm", "<cmd>Mason<cr>", desc = "Mason" },
      },
      opts = {},
    },
    {
      "neovim/nvim-lspconfig",
      event = "VeryLazy",
      dependencies = {
        "mason-org/mason.nvim",
        -- Registers its LSP client capabilities on load, so it must load before servers start.
        "saghen/blink.cmp",
      },
      config = function()
        require("ashenvim.features.lsp").setup(picker)

        vim.diagnostic.config({
          severity_sort = true,
          underline = true,
          update_in_insert = false,
          virtual_text = {
            source = "if_many",
            spacing = 2,
          },
        })

        for server, config in pairs(servers) do
          vim.lsp.config(server, config)
        end

        vim.lsp.enable(vim.tbl_keys(servers))
      end,
    },
  }
end

return M
