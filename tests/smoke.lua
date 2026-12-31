local t = require("harness")
local h = require("helpers")

t.describe("config", function()
  t.it("sets the leaders", function()
    h.eq(vim.g.mapleader, " ")
    h.eq(vim.g.maplocalleader, "\\")
  end)

  t.it("does not create a global facade", function()
    h.eq(rawget(_G, "AsheNVim"), nil)
  end)

  t.it("initializes lazy.nvim", function()
    h.eq(vim.fn.exists(":Lazy"), 2)
  end)

  t.it("applies the colorscheme", function()
    h.eq(vim.g.colors_name, "cyberdream")
  end)
end)

t.describe("startup", function()
  for _, module in ipairs({ "conform", "diffview", "neo-tree", "outline", "snacks", "telescope" }) do
    t.it(("leaves %s unloaded until it is used"):format(module), function()
      h.eq(package.loaded[module], nil)
    end)
  end

  for _, module in ipairs({ "blink.cmp", "fff", "gitsigns", "which-key" }) do
    t.it(("has %s ready after the first screen"):format(module), function()
      assert(package.loaded[module], module .. " is not loaded")
    end)
  end

  for _, command in ipairs({ "ConformInfo", "DiffviewOpen", "MasonToolsInstallSync", "Neotree", "Outline", "Telescope" }) do
    t.it(("offers :%s"):format(command), function()
      h.eq(vim.fn.exists(":" .. command), 2)
    end)
  end
end)

t.describe("keymaps", function()
  local expected = {
    { "<Space>?", "n", "which-key" },
    { "<Space>ff", "n", "picker" },
    { "<Space>e", "n", "explorer" },
    { "<Space>bd", "n", "buffer delete" },
    { "<Space>bo", "n", "delete other buffers" },
    { "<Space>ba", "n", "delete all buffers" },
    { "<Space>cs", "n", "outline" },
    { "<Space>cf", "n", "formatting" },
    { "<Space>ft", "n", "root terminal" },
    { "<Space>fT", "n", "cwd terminal" },
    { "<C-/>", "n", "terminal toggle" },
    { "<C-/>", "t", "terminal toggle from terminal mode" },
    { "<Space>gg", "n", "root lazygit" },
    { "<Space>gG", "n", "cwd lazygit" },
  }
  for _, mapping in ipairs(expected) do
    local lhs, mode, feature = unpack(mapping)
    t.it(("%s is bound to %s"):format(lhs, feature), function()
      assert(vim.fn.maparg(lhs, mode) ~= "", "no mapping for " .. lhs)
    end)
  end
end)

t.describe("bracket navigation", function()
  t.it("moves through buffers by count", function()
    local project = h.project({ ["a"] = {}, ["b"] = {}, ["c"] = {}, ["d"] = {} })
    local first = h.open(project .. "/a")
    h.open(project .. "/b")
    h.open(project .. "/c")
    local last = h.open(project .. "/d")
    vim.cmd.buffer(first)

    vim.api.nvim_feedkeys("3]b", "xt", false)

    h.eq(vim.api.nvim_get_current_buf(), last)
  end)

  t.it("moves through the quickfix list by count", function()
    local buf = h.open(h.project({ ["notes.txt"] = { "one", "two", "three" } }) .. "/notes.txt")
    vim.fn.setqflist({ { bufnr = buf, lnum = 1 }, { bufnr = buf, lnum = 2 }, { bufnr = buf, lnum = 3 } })
    t.cleanup(function()
      vim.fn.setqflist({})
    end)

    vim.api.nvim_feedkeys("2]q", "xt", false)

    h.eq(vim.fn.getqflist({ idx = 0 }).idx, 3)
  end)
end)

t.describe("diagnostic jumps", function()
  t.it("shows the target diagnostic in a float", function()
    local buf = h.open(h.project({ ["notes.txt"] = { "one", "two" } }) .. "/notes.txt")
    local namespace = vim.api.nvim_create_namespace("ashenvim-test")
    vim.diagnostic.set(namespace, buf, { { lnum = 1, col = 0, message = "broken" } })

    vim.fn.maparg("]d", "n", false, true).callback()

    local function float()
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_get_config(win).relative ~= "" then
          return win
        end
      end
    end
    h.wait_for("the diagnostic float did not open", function()
      return float() ~= nil
    end)
    t.cleanup(function()
      vim.api.nvim_win_close(assert(float()), true)
    end)
    h.eq(vim.api.nvim_win_get_cursor(0)[1], 2)
  end)
end)

t.describe("redraw mapping", function()
  t.it("clears multicursors, since <C-l> moves between windows", function()
    h.open(h.project({ ["notes.txt"] = { "one", "two" } }) .. "/notes.txt")
    local namespace = vim.api.nvim_create_namespace("nvim.multicursor")
    local function cursors()
      return #vim.api.nvim_buf_get_extmarks(0, namespace, 0, -1, {})
    end
    vim.api.nvim_feedkeys("Qj", "xt", false)
    h.eq(cursors(), 1)

    vim.api.nvim_feedkeys(vim.keycode("<leader>ur"), "xt", false)

    h.eq(cursors(), 0)
  end)
end)

local bootstrap = require("ashenvim.bootstrap")
local specs = bootstrap.build()
local function spec(name)
  return h.spec(specs, name)
end
local function snacks_spec(feature)
  for _, candidate in ipairs(specs) do
    if candidate[1] == "folke/snacks.nvim" and candidate.opts[feature] then
      return candidate
    end
  end
  error("snacks spec is missing: " .. feature)
end

t.describe("bootstrap.build", function()
  t.it("returns a fresh spec list on every call", function()
    local rebuilt = bootstrap.build()
    assert(specs ~= rebuilt, "same list returned twice")
    for index, entry in ipairs(specs) do
      assert(entry ~= rebuilt[index], "same spec table returned twice: " .. tostring(entry[1]))
    end
  end)

  t.it("does not take the Telescope hook away from the running picker", function()
    local function hook()
      return vim.api.nvim_get_autocmds({ group = "AsheNVimTelescope" })[1].id
    end
    local running = hook()
    bootstrap.build()
    h.eq(hook(), running)
  end)
end)

---@param filetype string
---@return integer? win
local function window_of(filetype)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == filetype then
      return win
    end
  end
end

local function column_of(win)
  return vim.api.nvim_win_get_position(win)[2]
end

t.describe("side panels", function()
  t.it("shows the explorer on the right with hidden files", function()
    local project = h.project({ [".git"] = {}, [".hidden"] = {}, ["notes.txt"] = { "x" } })
    h.open(project .. "/notes.txt")
    t.cleanup(function()
      vim.cmd("Neotree close")
    end)

    h.press(spec("nvim-neo-tree/neo-tree.nvim"), "<leader>e")

    h.wait_for("the explorer did not list the hidden file", function()
      local win = window_of("neo-tree")
      local lines = win and vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false) or {}
      return table.concat(lines, "\n"):find(".hidden", 1, true) ~= nil
    end)
    assert(column_of(window_of("neo-tree")) > 0, "the explorer is not on the right")
  end)

  t.it("shows the outline on the left", function()
    h.open(h.project({ ["notes.md"] = { "# One", "", "## Two" } }) .. "/notes.md")
    t.cleanup(function()
      vim.cmd("OutlineClose")
    end)

    vim.cmd("Outline")

    h.wait_for("the outline did not open", function()
      return window_of("Outline") ~= nil
    end)
    h.eq(column_of(window_of("Outline")), 0)
  end)
end)

t.describe("terminal and lazygit", function()
  local terminal = snacks_spec("terminal")
  local lazygit = snacks_spec("lazygit")
  local project

  t.before_each(function()
    project = h.project({ [".git"] = {}, ["notes.txt"] = { "x" } })
    h.open(project .. "/notes.txt")
  end)

  t.it("hides the focused terminal even when Neovim runs outside the project", function()
    h.stub(vim.o, "shell", "cat")
    t.cleanup(function()
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].buftype == "terminal" then
          vim.api.nvim_buf_delete(buf, { force = true })
        end
      end
    end)
    assert(vim.fn.getcwd() ~= project, "the test needs a foreign cwd")

    h.press(terminal, "<C-/>")
    h.eq(vim.bo.buftype, "terminal")
    h.eq(#vim.api.nvim_list_wins(), 2)

    h.press(terminal, "<C-/>")
    h.eq(vim.bo.buftype, "")
    h.eq(#vim.api.nvim_list_wins(), 1)
  end)

  t.it("opens terminals in the project root or cwd", function()
    local calls = {}
    h.stub_module("snacks", {
      terminal = setmetatable({
        focus = function(_, opts)
          calls[#calls + 1] = { action = "focus", opts = opts }
        end,
      }, {
        __call = function(_, _, opts)
          calls[#calls + 1] = { action = "toggle", opts = opts }
        end,
      }),
    })

    h.press(terminal, "<leader>fT")
    h.press(terminal, "<leader>ft")
    h.press(terminal, "<C-/>")

    h.eq(calls, {
      { action = "toggle" },
      { action = "toggle", opts = { cwd = project } },
      { action = "focus", opts = { cwd = project } },
    })
  end)

  local function lazygit_calls()
    local calls = {}
    h.stub_module("snacks", {
      lazygit = function(opts)
        calls[#calls + 1] = { opts = opts }
      end,
    })
    return calls
  end

  t.it("opens lazygit in the Git root or cwd", function()
    h.stub(vim.fn, "executable", function()
      return 1
    end)
    local calls = lazygit_calls()

    h.press(lazygit, "<leader>gg")
    h.press(lazygit, "<leader>gG")

    h.eq(calls, { { opts = { cwd = project } }, {} })
  end)

  t.it("warns instead of opening when lazygit is missing", function()
    h.stub(vim.fn, "executable", function()
      return 0
    end)
    local calls = lazygit_calls()
    local notifications = h.notifications()

    h.press(lazygit, "<leader>gg")
    h.press(lazygit, "<leader>gG")

    local warning = { message = "lazygit is not installed", level = vim.log.levels.WARN }
    h.eq(calls, {})
    h.eq(notifications, { warning, warning })
  end)
end)

t.describe("git specs", function()
  t.it("draws a sign for every kind of hunk", function()
    local opts = spec("lewis6991/gitsigns.nvim").opts
    for _, signs in ipairs({ opts.signs, opts.signs_staged }) do
      for kind, sign in pairs(signs) do
        assert(sign.text ~= "", kind .. " has an empty sign")
      end
    end
  end)

  t.it("closes diffview with q from every main panel", function()
    local opts = spec("sindrets/diffview.nvim").opts --[[@as fun(): table]]
    local keymaps = opts().keymaps
    local close = { "n", "q", require("diffview.actions").close, { desc = "Close diff view" } }
    for _, panel in ipairs({ "view", "file_panel", "file_history_panel" }) do
      h.eq(keymaps[panel][1], close)
    end
  end)
end)

t.describe("formatting", function()
  t.it("picks a formatter per filetype", function()
    local project = h.project({ ["module.lua"] = {}, ["main.rs"] = {} })
    local conform = require("conform")
    h.eq(conform.list_formatters_for_buffer(h.open(project .. "/module.lua")), { "stylua" })
    h.eq(conform.list_formatters_for_buffer(h.open(project .. "/main.rs")), { "rustfmt" })
  end)
end)

local function recording_picker()
  local calls = {}
  local picker = {
    open = function(action, opts)
      calls[#calls + 1] = { action = action, opts = opts }
    end,
  }
  return calls, picker
end

t.describe("picker feature", function()
  t.it("uses the injected provider", function()
    local calls, picker = recording_picker()
    local keys = require("ashenvim.features.picker").keys(picker)
    keys[1][2]()
    h.eq(calls[1].action, "buffers")
  end)

  t.it("resolves the directory on every press", function()
    local calls, picker = recording_picker()
    local feature = { keys = require("ashenvim.features.picker").keys(picker) }
    local projects = { h.project({ [".git"] = {}, ["a"] = {} }), h.project({ [".git"] = {}, ["a"] = {} }) }

    for _, project in ipairs(projects) do
      h.open(project .. "/a")
      h.press(feature, "<leader>ff")
    end

    h.eq({ calls[1].opts.cwd, calls[2].opts.cwd }, projects)
  end)
end)

t.describe("fff provider", function()
  local calls, fff_calls, provider

  t.before_each(function()
    local general_picker
    calls, general_picker = recording_picker()
    provider = require("ashenvim.providers.picker.fff").new(general_picker)
    fff_calls = {}
    h.stub_module("fff", {
      find_files_in_dir = function(directory)
        fff_calls[#fff_calls + 1] = { action = "files", cwd = directory }
      end,
      live_grep = function(opts)
        fff_calls[#fff_calls + 1] = { action = "grep", opts = opts }
      end,
      live_grep_under_cursor = function(opts)
        fff_calls[#fff_calls + 1] = { action = "grep_string", opts = opts }
      end,
      resume = function()
        fff_calls[#fff_calls + 1] = { action = "resume" }
      end,
    })
  end)

  t.it("searches files and text in the given directory", function()
    provider.open("files", { cwd = "/tmp/project" })
    provider.open("grep", { cwd = "/tmp/project" })
    h.eq(fff_calls, {
      { action = "files", cwd = "/tmp/project" },
      { action = "grep", opts = { cwd = "/tmp/project" } },
    })
  end)

  t.it("translates the word under the cursor into a regex query", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "needle.rs" })
    vim.api.nvim_set_current_buf(buf)
    t.cleanup(function()
      vim.api.nvim_buf_delete(buf, { force = true })
    end)

    provider.open("grep_string", { cwd = "/tmp/project", word = true })

    h.eq(fff_calls[1].opts.query, "\\bneedle\\b")
    h.eq(fff_calls[1].opts.grep.modes[1], "regex")
  end)

  t.it("hands other actions to the general picker and resumes there", function()
    provider.open("grep", { cwd = "/tmp/project" })
    provider.open("buffers", { sort = "mru", ignore_current = true })
    provider.on_general_open()
    provider.open("resume")
    h.eq({ calls[1], calls[2] }, {
      { action = "buffers", opts = { sort = "mru", ignore_current = true } },
      { action = "resume", opts = {} },
    })
  end)

  t.it("still resumes its own search after a jump that opened no picker", function()
    provider.open("grep", { cwd = "/tmp/project" })
    provider.open("definitions")
    provider.open("resume")
    h.eq(#calls, 1)
    h.eq(fff_calls[2], { action = "resume" })
  end)
end)

t.describe("telescope provider", function()
  t.it("translates buffer picker options", function()
    local received
    h.stub_module("telescope.builtin", {
      buffers = function(opts)
        received = opts
      end,
    })
    require("ashenvim.providers.picker.telescope").open("buffers", { sort = "mru", ignore_current = true })
    h.eq(received.sort_mru, true)
    h.eq(received.sort_lastused, true)
    h.eq(received.ignore_current_buffer, true)
  end)

  t.it("reports the pickers it opens", function()
    local telescope = require("ashenvim.providers.picker.telescope")
    local opened = 0
    local telescope_spec = telescope.spec({
      on_open = function()
        opened = opened + 1
      end,
    })
    telescope_spec.init(telescope_spec)

    telescope.open("registers")
    t.cleanup(function()
      require("telescope.actions").close(vim.api.nvim_get_current_buf())
    end)

    h.eq(opened, 1)
  end)
end)

t.describe("lsp feature", function()
  t.it("routes definitions through the injected picker on attach", function()
    local calls, picker = recording_picker()
    require("ashenvim.features.lsp").setup(picker)
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_current_buf(buf)
    t.cleanup(function()
      vim.api.nvim_buf_delete(buf, { force = true })
    end)

    h.fake_lsp(buf, { root_dir = vim.fn.getcwd(), capabilities = { definitionProvider = true } })

    local mapping = vim.fn.maparg("gd", "n", false, true)
    h.eq(type(mapping.callback), "function")
    mapping.callback()
    h.eq(calls[#calls].action, "definitions")
  end)

  t.it("advertises completion capabilities to every server", function()
    h.open(h.project({ ["notes.txt"] = { "x" } }) .. "/notes.txt")
    h.eq(vim.lsp.config["*"].capabilities, require("blink.cmp").get_lsp_capabilities())
  end)

  t.it("shares lua_ls with library files but not between projects", function()
    local project, other = h.project({ ["a.txt"] = {} }), h.project({ ["b.txt"] = {} })
    local client = h.fake_lsp(h.open(project .. "/a.txt"), { name = "lua_ls", root_dir = project })
    local function reused(path, root_dir)
      return vim.lsp.config.lua_ls.reuse_client(client, { name = "lua_ls", root_dir = root_dir }, h.open(path))
    end

    h.eq(reused(project .. "/a.txt", project), true)
    h.eq(reused(other .. "/b.txt", other), false)
    h.eq(reused(vim.env.VIMRUNTIME .. "/filetype.lua", "/elsewhere"), true)
    h.eq(reused(require("ashenvim.core.lazy").path .. "/README.md", "/elsewhere"), true)
  end)

  t.it("stops highlighting references once no client supports it", function()
    local project = h.project({ ["notes.txt"] = { "x" } })
    local buf = h.open(project .. "/notes.txt")
    local highlighter = h.fake_lsp(buf, {
      name = "highlighter",
      root_dir = project,
      capabilities = { documentHighlightProvider = true },
    })
    h.fake_lsp(buf, { name = "plain", root_dir = project })
    local function highlight_autocmds()
      return #vim.api.nvim_get_autocmds({ group = "AsheNVimLsp", event = "CursorHold", buf = buf })
    end
    h.eq(highlight_autocmds(), 1)

    highlighter:stop(true)
    h.wait_for("the highlighting client did not detach", function()
      return #vim.lsp.get_clients({ bufnr = buf }) == 1
    end)

    h.eq(highlight_autocmds(), 0)
  end)
end)
