local M = {}

---@class AshenCompletionProvider
---@field plugin string

---@param providers { picker: AshenPickerProvider, completion: AshenCompletionProvider }
---@return LazySpec
function M.spec(providers)
  local servers = {
    lua_ls = {
      settings = {
        Lua = {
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
      event = { "BufReadPre", "BufNewFile" },
      dependencies = {
        "mason-org/mason.nvim",
        -- Registers its LSP client capabilities on load, so it must load before servers start.
        providers.completion.plugin,
      },
      config = function()
        require("ashenvim.features.lsp").setup(providers.picker)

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
