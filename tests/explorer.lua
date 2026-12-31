local t = require("harness")
local h = require("helpers")

t.describe("opening a directory", function()
  t.it("shows only the explorer next to the previous file", function()
    local project = h.project({ [".git"] = {}, ["notes.txt"] = { "x" } })
    local notes = h.open(project .. "/notes.txt")
    h.eq(package.loaded["neo-tree"], nil)

    vim.cmd.edit(project)

    local function shown()
      return vim.tbl_map(function(win)
        local buf = vim.api.nvim_win_get_buf(win)
        return vim.bo[buf].filetype == "neo-tree" and "explorer" or buf
      end, vim.api.nvim_list_wins())
    end
    h.wait_for("the explorer did not replace the directory listing", function()
      return vim.deep_equal(shown(), { notes, "explorer" })
    end)

    -- Neovim exits with code 1 when it quits before the first scan has started its file watcher.
    h.wait_for("the explorer did not list the directory", function()
      local listing = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(vim.fn.win_getid(2)), 0, -1, false)
      return table.concat(listing, "\n"):find("notes.txt", 1, true) ~= nil
    end)
  end)
end)
