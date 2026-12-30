local t = require("harness")
local h = require("helpers")

local function git_project(files)
  local project = h.project(files)
  for _, command in ipairs({ { "init", "--quiet" }, { "add", "--all" } }) do
    h.eq(vim.system({ "git", "-C", project, unpack(command) }):wait().code, 0)
  end
  return project
end

---@param path string
---@return fun(expression: string): any evaluate Lua inside the started editor
local function start_with_ui(path)
  local channel = vim.fn.jobstart({ vim.v.progpath, "--embed", "-n", path }, { rpc = true })
  t.cleanup(function()
    vim.fn.jobstop(channel)
  end)
  vim.rpcrequest(channel, "nvim_ui_attach", 80, 24, {})
  return function(expression)
    return vim.rpcrequest(channel, "nvim_exec_lua", "return " .. expression, {})
  end
end

t.describe("a file given on the command line", function()
  local evaluate

  t.before_all(function()
    local project = git_project({ ["module.lua"] = { "return {}" } })
    evaluate = start_with_ui(project .. "/module.lua")
  end)

  t.it("gets its language server and mappings", function()
    h.wait_for("lua_ls did not attach", function()
      return evaluate('#vim.lsp.get_clients({ bufnr = 0, name = "lua_ls" })') == 1
    end, 30000)
    h.eq(evaluate('vim.fn.maparg("grr", "n", false, true).desc'), "References")
  end)

  t.it("shares its language server with library files", function()
    local plugin = require("ashenvim.core.lazy").path .. "/lua/lazy/init.lua"
    for _, library in ipairs({ vim.env.VIMRUNTIME .. "/lua/vim/lsp.lua", plugin }) do
      evaluate(("vim.cmd.edit(%q)"):format(library))
      h.wait_for("lua_ls did not attach to " .. library, function()
        return evaluate("#vim.lsp.get_clients({ bufnr = 0 })") == 1
      end, 10000)
    end
    h.eq(evaluate('#vim.lsp.get_clients({ name = "lua_ls" })'), 1)
    evaluate('vim.cmd("bfirst")')
  end)

  t.it("gets git signs", function()
    h.wait_for("gitsigns did not attach", function()
      return evaluate('vim.fn.maparg("]h", "n", false, true).desc') == "Next hunk"
    end, 10000)
  end)
end)
