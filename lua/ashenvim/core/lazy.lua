local M = {}

M.path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

local function bootstrap()
  if vim.uv.fs_stat(M.path) then
    return
  end

  local output = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    M.path,
  })

  if vim.v.shell_error ~= 0 then
    error("Failed to install lazy.nvim:\n" .. output)
  end
end

---@param spec LazySpec
function M.setup(spec)
  bootstrap()
  vim.opt.rtp:prepend(M.path)

  require("lazy").setup({ spec = spec })
end

return M
