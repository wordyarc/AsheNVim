local M = {}

function M.setup()
  vim.g.mapleader = " "
  vim.g.maplocalleader = "\\"
  vim.g.markdown_recommended_style = 0

  local o = vim.o

  o.autowrite = true
  o.clipboard = vim.env.SSH_CONNECTION and "" or "unnamedplus"
  o.confirm = true
  o.cursorline = true
  o.expandtab = true
  o.fillchars = "eob: "
  o.foldlevel = 99
  o.foldmethod = "indent"
  o.foldtext = ""
  o.formatoptions = "jcroqlnt"
  o.grepformat = "%f:%l:%c:%m"
  if vim.fn.executable("rg") == 1 then
    o.grepprg = "rg --vimgrep --smart-case"
  end
  o.ignorecase = true
  o.inccommand = "nosplit"
  o.jumpoptions = "view"
  o.laststatus = 3
  o.linebreak = true
  o.list = true
  o.listchars = "tab:> ,trail:-,nbsp:+"
  o.mouse = "a"
  o.number = true
  o.pumheight = 10
  o.relativenumber = true
  o.scrolloff = 4
  o.shiftround = true
  o.shiftwidth = 2
  vim.opt.shortmess:append("IWc")
  o.sidescrolloff = 8
  o.signcolumn = "yes"
  o.smartcase = true
  o.smartindent = true
  o.smoothscroll = true
  o.splitbelow = true
  o.splitkeep = "screen"
  o.splitright = true
  o.tabstop = 2
  o.termguicolors = true
  o.timeoutlen = 300
  o.undofile = true
  o.undolevels = 10000
  -- Every external change snapshots the whole buffer into its undo file up to this many lines.
  o.undoreload = 1000
  o.updatetime = 200
  o.virtualedit = "block"
  o.wildmode = "longest:full,full"
  o.winborder = "rounded"
  o.winminwidth = 5
  o.wrap = false

  vim.diagnostic.config({
    severity_sort = true,
    underline = true,
    update_in_insert = false,
    virtual_text = {
      source = "if_many",
      spacing = 2,
    },
  })
end

return M
