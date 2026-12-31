local t = require("harness")
local h = require("helpers")

local function wait_for_client(name, buf)
  h.wait_for(name .. " did not attach", function()
    return #vim.lsp.get_clients({ bufnr = buf, name = name }) == 1
  end, 120000)
  local client = vim.lsp.get_clients({ bufnr = buf, name = name })[1]
  t.cleanup(function()
    client:stop(true)
  end)
  return client
end

local function assert_parser(buf, lang)
  h.wait_for(lang .. " Tree-sitter parser did not attach", function()
    return pcall(vim.treesitter.get_parser, buf, lang)
  end, 10000)
end

local function keep_content(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  t.cleanup(function()
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  end)
end

local function assert_supports(client, buf, ...)
  for _, method in ipairs({ ... }) do
    assert(client:supports_method(method, buf), client.name .. " does not support " .. method)
  end
end

t.describe("rust", function()
  local buf, client

  t.before_all(function()
    local project = h.project({
      ["Cargo.toml"] = { "[package]", 'name = "ashenvim-smoke"', 'version = "0.1.0"', 'edition = "2024"' },
      ["src/main.rs"] = { 'fn   main(){println!("AsheNVim");}' },
    })
    buf = h.open(project .. "/src/main.rs")
    client = wait_for_client("rust_analyzer", buf)
  end)

  t.it("attaches rust-analyzer with hover and completion", function()
    assert_supports(client, buf, "textDocument/hover", "textDocument/completion")
    ---@param mapping vim.api.keyset.get_keymap
    local info = vim.iter(vim.api.nvim_buf_get_keymap(buf, "n")):find(function(mapping)
      return mapping.desc == "LSP info"
    end)
    assert(info and info.rhs:find("checkhealth vim.lsp", 1, true), "LSP info mapping is invalid")
  end)

  t.it("loads the rust parser", function()
    assert_parser(buf, "rust")
  end)

  t.it("formats with rustfmt", function()
    keep_content(buf)
    vim.cmd("Lazy load conform.nvim")
    local conform = require("conform")
    assert(conform.get_formatter_info("rustfmt", buf).available, "rustfmt is unavailable")
    local format_error
    conform.format({ bufnr = buf, async = false, lsp_format = "fallback" }, function(err)
      format_error = err
    end)
    h.eq(format_error, nil)
    h.eq(vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1], "fn main() {")
  end)
end)

local function wait_for_diagnostic(buf, source, code)
  h.wait_for(("%s did not report %s"):format(source, code), function()
    return vim.iter(vim.diagnostic.get(buf)):any(function(diagnostic)
      return tostring(diagnostic.code) == code
    end)
  end, 30000)
end

local function format_with_lsp(buf)
  keep_content(buf)
  local format_error
  require("conform").format({ bufnr = buf, async = false, timeout_ms = 10000 }, function(err)
    format_error = err
  end)
  h.eq(format_error, nil)
  return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
end

t.describe("python", function()
  local buf, ty

  t.before_all(function()
    local project = h.project({
      ["pyproject.toml"] = { "[project]", 'name = "smoke"', 'version = "0.1.0"' },
      ["main.py"] = { "import os", "", 'count: int = "one"', "print( count )" },
    })
    buf = h.open(project .. "/main.py")
    ty = wait_for_client("ty", buf)
    wait_for_client("ruff", buf)
  end)

  t.it("gets types and navigation from ty", function()
    assert_supports(ty, buf, "textDocument/hover", "textDocument/completion", "textDocument/definition")
    wait_for_diagnostic(buf, "ty", "invalid-assignment")
  end)

  t.it("gets linting from ruff", function()
    wait_for_diagnostic(buf, "ruff", "F401")
  end)

  t.it("formats with ruff", function()
    h.eq(format_with_lsp(buf)[4], "print(count)")
  end)

  t.it("loads the python parser", function()
    assert_parser(buf, "python")
  end)
end)

t.describe("typescript", function()
  local project, buf, client

  t.before_all(function()
    project = h.project({
      ["package.json"] = { "{}" },
      ["tsconfig.json"] = { '{ "compilerOptions": { "strict": true, "jsx": "preserve", "allowJs": true } }' },
      ["main.ts"] = { 'export const count: number = "one";', "console.log( count );" },
      ["view.tsx"] = { "export const View = () => null;" },
      ["script.js"] = { "export const answer = 42;" },
    })
    buf = h.open(project .. "/main.ts")
    client = wait_for_client("tsc", buf)
  end)

  t.it("gets types and navigation from tsc", function()
    assert_supports(client, buf, "textDocument/hover", "textDocument/completion", "textDocument/definition")
    wait_for_diagnostic(buf, "tsc", "2322")
  end)

  t.it("formats with tsc", function()
    h.eq(format_with_lsp(buf)[2], "console.log(count);")
  end)

  t.it("covers TSX and JavaScript with the same server", function()
    assert_parser(buf, "typescript")
    for file, lang in pairs({ ["view.tsx"] = "tsx", ["script.js"] = "javascript" }) do
      local other = h.open(project .. "/" .. file)
      h.eq(wait_for_client("tsc", other).id, client.id)
      assert_parser(other, lang)
    end
  end)
end)

t.describe("kotlin", function()
  t.it("loads the kotlin parser", function()
    local project = h.project({ ["Main.kt"] = { "fun main() {", '  println("AsheNVim")', "}" } })
    assert_parser(h.open(project .. "/Main.kt"), "kotlin")
  end)
end)
