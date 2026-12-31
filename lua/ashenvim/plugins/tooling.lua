local M = {}

---@return LazyPluginSpec
function M.spec()
  return {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    cmd = {
      "MasonToolsInstall",
      "MasonToolsInstallSync",
      "MasonToolsUpdate",
      "MasonToolsUpdateSync",
    },
    opts = {
      ensure_installed = {
        "lua-language-server",
        "ruff",
        "rust-analyzer",
        "stylua",
        "tree-sitter-cli",
        "tsc",
        "ty",
      },
      run_on_start = false,
    },
  }
end

return M
