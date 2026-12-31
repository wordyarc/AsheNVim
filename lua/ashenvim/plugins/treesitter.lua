local M = {}

local parsers = {
  "javascript",
  "kotlin",
  "lua",
  "luadoc",
  "markdown",
  "markdown_inline",
  "python",
  "query",
  "rust",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
}

-- nvim-treesitter reruns the indent query over the whole tree after every edit.
local max_indent_lines = 5000

local function has_query(lang, query)
  return #vim.api.nvim_get_runtime_file(("queries/%s/%s.scm"):format(lang, query), false) > 0
end

-- Mason provides the tree-sitter CLI and puts it on PATH when it loads.
local function load_cli()
  require("mason")
  return vim.fn.executable("tree-sitter") == 1
end

---@async
local function update_parsers()
  local treesitter = require("nvim-treesitter")
  if not load_cli() then
    assert(
      #treesitter.get_installed("parsers") == 0,
      "Installed parsers no longer match their queries: the tree-sitter CLI is missing.\n"
        .. "Run :MasonToolsInstall, then :Lazy build nvim-treesitter"
    )
    return
  end

  local done, err, updated = false, nil, nil
  treesitter.update():await(function(...)
    done, err, updated = true, ...
  end)
  while not done do
    coroutine.yield()
  end
  assert(updated, err or "Some parsers were not updated, see :TSLog")
end

---@return string? lang the language that could not be started, if any
local function enable(buf)
  local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
  if not lang then
    return
  end
  if not pcall(vim.treesitter.start, buf, lang) then
    return lang
  end

  if has_query(lang, "indents") and vim.api.nvim_buf_line_count(buf) <= max_indent_lines then
    vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end

  if has_query(lang, "folds") then
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.wo[win][0].foldmethod = "expr"
      vim.wo[win][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
    end
  end
end

---@return LazyPluginSpec
function M.spec()
  return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = update_parsers,
    config = function()
      local treesitter = require("nvim-treesitter")
      treesitter.setup()

      local function enable_loaded()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) then
            enable(buf)
          end
        end
      end

      local installing = false
      local function install_missing()
        if installing then
          return
        end

        local installed = treesitter.get_installed("parsers")
        local missing = vim.tbl_filter(function(parser)
          return not vim.tbl_contains(installed, parser)
        end, parsers)
        if #missing == 0 then
          enable_loaded()
          return
        end

        if not load_cli() then
          return
        end

        installing = true
        treesitter.install(missing, { force = true }):await(function()
          installing = false
          vim.schedule(enable_loaded)
        end)
      end

      local group = vim.api.nvim_create_augroup("AsheNVimTreesitter", { clear = true })
      vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
        group = group,
        callback = function(event)
          local missing = enable(event.buf)
          if missing and vim.tbl_contains(parsers, missing) then
            install_missing()
          end
        end,
      })

      install_missing()
    end,
  }
end

return M
