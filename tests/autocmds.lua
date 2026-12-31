local t = require("harness")
local h = require("helpers")

t.describe("last cursor position", function()
  local function reopened_line(name)
    -- The default 'shada' skips temporary directories, where the test projects live.
    h.stub(vim.o, "shada", "'100,h")
    h.stub(vim.o, "shadafile", vim.fn.tempname())
    local path = h.project({ [name] = { "one", "two", "three" } }) .. "/" .. name

    h.open(path)
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    vim.cmd.wshada({ bang = true })
    vim.cmd.bwipeout()
    vim.cmd.rshada({ bang = true })

    h.open(path)
    return vim.api.nvim_win_get_cursor(0)[1]
  end

  t.it("is restored in an ordinary file", function()
    h.eq(reopened_line("notes.txt"), 3)
  end)

  t.it("is not carried over to the next commit message", function()
    h.eq(reopened_line("COMMIT_EDITMSG"), 1)
  end)
end)

t.describe("resizing Neovim", function()
  t.it("keeps the current and the previous tab", function()
    vim.cmd.tabnew()
    vim.cmd.tabnew()
    t.cleanup(function()
      vim.cmd.tabonly()
    end)
    vim.cmd.tabnext(1)
    vim.cmd.tabnext(3)

    vim.api.nvim_exec_autocmds("VimResized", { group = "AsheNVim" })

    h.eq({ vim.fn.tabpagenr(), vim.fn.tabpagenr("#") }, { 3, 1 })
  end)
end)

t.describe("q in a utility window", function()
  local file

  t.before_each(function()
    h.wipe_buffers()
    file = h.open(h.project({ ["notes.txt"] = { "x" } }) .. "/notes.txt")
  end)

  local function press_q()
    vim.api.nvim_feedkeys("q", "xt", false)
  end

  t.it("closes the window", function()
    vim.cmd.copen()

    press_q()

    h.eq(#vim.api.nvim_list_wins(), 1)
    h.eq(vim.api.nvim_get_current_buf(), file)
  end)

  for _, command in ipairs({ "copen", "help", "checkhealth vim.deprecated" }) do
    t.it(("returns to the file when :%s fills the only window"):format(command), function()
      local notifications = h.notifications()
      vim.cmd(command)
      vim.cmd.only({ mods = { silent = true } })
      if #vim.api.nvim_list_tabpages() > 1 then
        vim.cmd.tabonly()
      end

      press_q()

      h.eq(vim.api.nvim_get_current_buf(), file)
      h.eq(notifications, {})
    end)
  end
end)
