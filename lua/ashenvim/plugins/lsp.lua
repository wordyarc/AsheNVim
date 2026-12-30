local M = {}

local lazy_path = require("ashenvim.core.lazy").path

local function is_library_file(buf)
  local path = vim.uv.fs_realpath(vim.api.nvim_buf_get_name(buf))
  return path ~= nil
    and vim.iter({ vim.env.VIMRUNTIME, vim.fs.dirname(lazy_path) }):any(function(directory)
      local library = vim.uv.fs_realpath(directory)
      return library ~= nil and vim.fs.relpath(library, path) ~= nil
    end)
end

-- Every library has its own root, and each one would start another server of several hundred megabytes.
local function reuse_for_libraries(client, config, buf)
  return client.name == config.name
    and not client:is_stopped()
    and (client.root_dir == config.root_dir or is_library_file(buf))
end

---@param picker AshenPickerProvider
---@return LazyPluginSpec[]
function M.spec(picker)
  local servers = {
    lua_ls = {
      reuse_client = reuse_for_libraries,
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
            library = { vim.env.VIMRUNTIME, lazy_path },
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
