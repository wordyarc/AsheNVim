local M = {}

---@return LazyPluginSpec[]
function M.build()
  local general_picker = require("ashenvim.providers.picker.telescope")
  local picker = require("ashenvim.providers.picker.fff").new(general_picker)

  local specs = {
    require("ashenvim.plugins.colorscheme").spec(),
    require("ashenvim.plugins.completion").spec(),
    require("ashenvim.plugins.diffview").spec(),
    require("ashenvim.plugins.formatting").spec(),
    require("ashenvim.plugins.gitsigns").spec(),
    require("ashenvim.plugins.lazygit").spec(),
    require("ashenvim.plugins.neo_tree").spec(),
    require("ashenvim.plugins.outline").spec(),
    require("ashenvim.plugins.terminal").spec(),
    require("ashenvim.plugins.tooling").spec(),
    require("ashenvim.plugins.treesitter").spec(),
    require("ashenvim.plugins.which_key").spec(),
    require("ashenvim.providers.picker.fff").spec({
      keys = require("ashenvim.features.picker").keys(picker),
    }),
    general_picker.spec({ on_open = picker.on_general_open }),
  }

  return vim.list_extend(specs, require("ashenvim.plugins.lsp").spec(picker))
end

return M
