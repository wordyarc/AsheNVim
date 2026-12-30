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
