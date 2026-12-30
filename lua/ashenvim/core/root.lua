local M = {}

local markers = {
  ".git",
  "lua",
  "package.json",
  "pyproject.toml",
  "go.mod",
  "Cargo.toml",
  "settings.gradle",
  "settings.gradle.kts",
  "build.gradle",
  "build.gradle.kts",
}

local function contains(root, path)
  root = vim.fs.normalize(root)
  path = vim.fs.normalize(path)
  return path == root or vim.startswith(path, root .. "/")
end

-- The runtime can be installed inside an unrelated repository, such as the Homebrew one.
local function is_runtime_file(path)
  return contains(vim.env.VIMRUNTIME, path)
end

---Return Neovim's effective current directory, including local directory scopes.
---@return string
function M.cwd()
  return vim.fs.normalize(vim.fn.getcwd())
end

---Resolve the root from files alone, so it does not change once a language server attaches.
---@param buf? integer
---@return string
function M.project(buf)
  local path = vim.api.nvim_buf_get_name(buf or 0)
  if is_runtime_file(path) then
    return vim.fs.normalize(vim.env.VIMRUNTIME)
  end
  local root = path ~= "" and vim.fs.root(path, markers)
  return root and vim.fs.normalize(root) or M.cwd()
end

---Resolve the most specific LSP root containing the buffer, or the project root without one.
---@param buf? integer
---@return string
function M.get(buf)
  if buf == nil or buf == 0 then
    buf = vim.api.nvim_get_current_buf()
  end
  local path = vim.api.nvim_buf_get_name(buf)
  if is_runtime_file(path) then
    return M.project(buf)
  end
  local roots = {}

  for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
    local root = client.config.root_dir
    if type(root) == "string" and (path == "" or contains(root, path)) then
      roots[#roots + 1] = root
    end

    for _, folder in ipairs(client.workspace_folders or {}) do
      ---@diagnostic disable-next-line: deprecated -- vim.uri.to_fname() requires Neovim 0.13
      local workspace = vim.uri_to_fname(folder.uri)
      if path == "" or contains(workspace, path) then
        roots[#roots + 1] = workspace
      end
    end
  end

  table.sort(roots, function(a, b)
    return #a > #b
  end)
  return roots[1] and vim.fs.normalize(roots[1]) or M.project(buf)
end

return M
