local plugins_dir = vim.fn.stdpath("data") .. "/lazy/"
local lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json"
local lock = vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n"))

local revisions = {}
for name in pairs(lock) do
  local dir = plugins_dir .. name
  if vim.uv.fs_stat(dir) then
    revisions[name] = vim.system({ "git", "-C", dir, "rev-parse", "HEAD" }, { text = true })
  end
end

local drifted = {}
for name, revision in pairs(revisions) do
  if vim.trim(revision:wait().stdout) ~= lock[name].commit then
    drifted[#drifted + 1] = name
  end
end

if #drifted > 0 then
  table.sort(drifted)
  io.stderr:write(
    ("%d installed plugins differ from lazy-lock.json:\n  %s\nRestore them with:\n  %s\n"):format(
      #drifted,
      table.concat(drifted, ", "),
      ("XDG_CONFIG_HOME='%s' NVIM_APPNAME='%s' nvim --headless '+Lazy! restore' +qa"):format(
        vim.env.XDG_CONFIG_HOME,
        vim.env.NVIM_APPNAME
      )
    )
  )
  vim.cmd("cquit 1")
end
