local M = {}

function M.setup()
  local group = vim.api.nvim_create_augroup("AsheNVim", { clear = true })

  vim.api.nvim_create_autocmd("TextYankPost", {
    group = group,
    desc = "Highlight yanked text",
    callback = function()
      vim.hl.hl_op()
    end,
  })

  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    desc = "Keep splits equally sized",
    callback = function()
      local current, previous = vim.fn.tabpagenr(), vim.fn.tabpagenr("#")
      vim.cmd("tabdo wincmd =")
      if previous > 0 then
        vim.cmd.tabnext(previous)
      end
      vim.cmd.tabnext(current)
    end,
  })

  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    desc = "Restore the last cursor position",
    callback = function(event)
      -- This runs before filetype detection, so 'filetype' is still empty here.
      local is_commit = vim.filetype.match({ buf = event.buf }) == "gitcommit"
      if is_commit or vim.b[event.buf].ashenvim_last_location then
        return
      end
      vim.b[event.buf].ashenvim_last_location = true

      local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
      if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(event.buf) then
        pcall(vim.api.nvim_win_set_cursor, 0, mark)
      end
    end,
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    desc = "Close utility windows with q",
    pattern = { "checkhealth", "help", "man", "qf" },
    callback = function(event)
      vim.bo[event.buf].buflisted = false
      vim.keymap.set("n", "q", function()
        if not pcall(vim.cmd.close) then
          vim.cmd.bdelete()
        end
      end, {
        buf = event.buf,
        silent = true,
        desc = "Close window",
      })
    end,
  })

  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    desc = "Wrap and spellcheck prose",
    pattern = { "gitcommit", "markdown", "plaintex", "text", "typst" },
    callback = function()
      vim.opt_local.wrap = true
      vim.opt_local.spell = true
    end,
  })
end

return M
