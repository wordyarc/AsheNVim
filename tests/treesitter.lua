local t = require("harness")
local h = require("helpers")

local treesitter_indent = "v:lua.require'nvim-treesitter'.indentexpr()"
local treesitter_folds = "v:lua.vim.treesitter.foldexpr()"

t.describe("tree-sitter folds", function()
  t.it("stay in the buffer they were enabled for", function()
    local project = h.project({ ["module.lua"] = { "return {}" }, ["notes.txt"] = { "x" } })

    h.open(project .. "/module.lua")
    h.eq(vim.wo.foldexpr, treesitter_folds)

    h.open(project .. "/notes.txt")
    h.eq(vim.wo.foldmethod, "indent")
    h.eq(vim.wo.foldexpr, "0")
  end)
end)

t.describe("tree-sitter indentation", function()
  local function indentexpr_for(line_count)
    local lines = vim.fn["repeat"]({ "local _ = 1" }, line_count)
    h.open(h.project({ ["module.lua"] = lines }) .. "/module.lua")
    return vim.bo.indentexpr
  end

  t.it("is used in ordinary files", function()
    h.eq(indentexpr_for(5000), treesitter_indent)
  end)

  t.it("gives way to the runtime indentation in long files", function()
    h.eq(indentexpr_for(5001), "GetLuaIndent()")
  end)
end)

t.describe("tree-sitter parsers", function()
  t.it("match the installed queries", function()
    local broken = {}
    for _, lang in ipairs(require("nvim-treesitter").get_installed("parsers")) do
      for _, query in ipairs({ "highlights", "injections", "folds", "indents", "locals" }) do
        if not pcall(vim.treesitter.query.get, lang, query) then
          broken[#broken + 1] = lang .. "/" .. query
        end
      end
    end
    h.eq(broken, {})
  end)
end)

t.describe("tree-sitter build", function()
  local build = require("ashenvim.plugins.treesitter").spec().build

  local function build_failure(opts)
    h.stub(vim.fn, "executable", function()
      return opts.cli and 1 or 0
    end)
    h.stub_module("nvim-treesitter", {
      get_installed = function()
        return opts.installed or {}
      end,
      update = function()
        return {
          await = function(_, callback)
            callback(opts.err, opts.updated)
          end,
        }
      end,
    })
    local ok, err = pcall(build)
    return not ok and err or nil
  end

  t.it("succeeds once every parser is updated", function()
    h.eq(build_failure({ cli = true, updated = true }), nil)
  end)

  t.it("reports why the update stopped", function()
    local failure = build_failure({ cli = true, err = "no revision file" })
    assert(failure and failure:find("no revision file", 1, true), "the reason was swallowed")
  end)

  t.it("fails when some parsers were not updated", function()
    assert(build_failure({ cli = true, updated = false }), "the failure was swallowed")
  end)

  t.it("fails without the CLI when installed parsers would go stale", function()
    assert(build_failure({ cli = false, installed = { "lua" } }), "the failure was swallowed")
  end)

  t.it("waits for the CLI on a fresh install", function()
    h.eq(build_failure({ cli = false }), nil)
  end)
end)
