local M = {}

local actions = {
  files = true,
  grep = true,
  grep_string = true,
  resume = true,
}

---@class AshenGeneralPicker: AshenPickerProvider
---@field on_open fun(callback: fun()) an action may finish without opening a picker

---@param general_picker AshenGeneralPicker handles every action FFF has no picker for
---@return AshenPickerProvider
function M.new(general_picker)
  local last_provider
  general_picker.on_open(function()
    last_provider = "general"
  end)

  return {
    open = function(action, opts)
      opts = opts or {}
      if not actions[action] or (action == "resume" and last_provider == "general") then
        general_picker.open(action, opts)
        return
      end

      last_provider = "fff"
      local fff = require("fff")

      if action == "files" then
        fff.find_files_in_dir(opts.cwd)
      elseif action == "grep" then
        fff.live_grep({ cwd = opts.cwd })
      elseif action == "grep_string" then
        if opts.word then
          local word = vim.fn.escape(vim.fn.expand("<cword>"), [[\.^$|?*+()[]{}]])
          fff.live_grep({
            cwd = opts.cwd,
            query = "\\b" .. word .. "\\b",
            grep = { modes = { "regex", "plain", "fuzzy" } },
          })
        else
          fff.live_grep_under_cursor({ cwd = opts.cwd })
        end
      elseif action == "resume" then
        fff.resume()
      end
    end,
  }
end

---@param opts { keys: LazyKeysSpec[] }
---@return LazyPluginSpec
function M.spec(opts)
  return {
    "dmtrKovalenko/fff.nvim",
    lazy = false,
    build = function()
      require("fff.download").download_or_build_binary()
    end,
    keys = opts.keys,
    opts = {
      lazy_sync = true,
      logging = { log_level = "warn" },
    },
  }
end

return M
