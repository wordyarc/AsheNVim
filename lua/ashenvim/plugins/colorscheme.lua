local M = {}

-- The cache outlives plugin updates, and the running session still holds the old theme code.
local function clear_cache_on_exit()
  vim.api.nvim_create_autocmd("VimLeavePre", { once = true, command = "CyberdreamClearCache" })
end

---@return LazyPluginSpec
function M.spec()
  return {
    "scottmckendry/cyberdream.nvim",
    lazy = false,
    priority = 1000,
    build = clear_cache_on_exit,
    opts = {
      variant = "auto",
      cache = true,
    },
    config = function(_, opts)
      require("cyberdream").setup(opts)
      vim.cmd.colorscheme("cyberdream")

      -- A cold cache is only written, not applied, and its file stays unflushed until collected.
      if vim.g.colors_name ~= "cyberdream" then
        collectgarbage()
        vim.cmd.colorscheme("cyberdream")
      end
    end,
  }
end

return M
