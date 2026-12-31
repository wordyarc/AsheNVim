local M = {}

local function is_file_buffer(buf)
  return vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted and vim.bo[buf].buftype == ""
end

local function alternate_in(win)
  return vim.api.nvim_win_call(win, function()
    return vim.fn.bufnr("#")
  end)
end

local function last_used_except(target)
  local candidates = vim.tbl_filter(function(info)
    return info.bufnr ~= target and is_file_buffer(info.bufnr)
  end, vim.fn.getbufinfo({ buflisted = 1 }))
  table.sort(candidates, function(a, b)
    return a.lastused > b.lastused
  end)
  return candidates[1] and candidates[1].bufnr
end

local function replacement_for(target, win)
  local alternate = alternate_in(win)
  if alternate ~= target and is_file_buffer(alternate) then
    return alternate
  end
  return last_used_except(target) or vim.api.nvim_create_buf(true, false)
end

---@param buf? integer
---@param opts? { force?: boolean }
---@return boolean
function M.delete(buf, opts)
  buf = buf or vim.api.nvim_get_current_buf()
  opts = opts or {}

  if not vim.api.nvim_buf_is_valid(buf) then
    return false
  end
  if vim.bo[buf].modified and not opts.force then
    vim.notify("Buffer has unsaved changes", vim.log.levels.WARN)
    return false
  end

  local windows = vim.tbl_filter(function(win)
    return vim.api.nvim_win_get_buf(win) == buf
  end, vim.api.nvim_list_wins())

  for _, win in ipairs(windows) do
    vim.api.nvim_win_set_buf(win, replacement_for(buf, win))
  end

  local ok, err = pcall(vim.api.nvim_buf_delete, buf, { force = opts.force == true })
  if not ok then
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
  return ok
end

local function delete_listed(keep)
  local skipped = 0

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if buf ~= keep and vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buflisted then
      if vim.bo[buf].modified then
        skipped = skipped + 1
      else
        M.delete(buf)
      end
    end
  end

  if skipped > 0 then
    vim.notify(("Kept %d modified buffer(s)"):format(skipped), vim.log.levels.WARN)
  end
end

function M.delete_others()
  delete_listed(vim.api.nvim_get_current_buf())
end

function M.delete_all()
  delete_listed(nil)
end

return M
