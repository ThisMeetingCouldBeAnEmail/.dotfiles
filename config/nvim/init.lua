-- small, plugin-free starting point. the look lives in colors/ios.lua.
local o = vim.opt
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = "yes"
o.termguicolors = true
o.scrolloff = 6
o.ignorecase = true
o.smartcase = true
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.undofile = true
o.splitright = true
o.splitbelow = true
o.clipboard = "unnamedplus"
o.mouse = "a"
o.laststatus = 3
o.fillchars = { eob = " ", vert = "│" }
o.list = true
o.listchars = { tab = "→ ", trail = "·", nbsp = "␣" }
vim.g.mapleader = " "

vim.cmd.colorscheme("ios")

-- a quiet statusline: mode, file, position
vim.o.statusline = " %#Title#%{toupper(mode())}%* %f %m%=%{&filetype}  %l:%c "
vim.diagnostic.config({ float = { border = "rounded" }, virtual_text = { prefix = "●" } })
vim.api.nvim_create_autocmd("TextYankPost", { callback = function() vim.highlight.on_yank({ higroup = "Visual", timeout = 150 }) end })
