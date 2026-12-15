-- lua/config/options.lua  -  basic editor settings.
-- Pure settings only: no keys, no plugins, no language servers.

vim.o.number = true
vim.o.relativenumber = true
vim.o.mouse = 'a'
vim.o.clipboard = 'unnamedplus'   -- needs wl-clipboard
vim.o.expandtab = true            -- Tab key inserts spaces
vim.o.shiftwidth = 4
vim.o.tabstop = 4
vim.o.smartindent = true
vim.o.ignorecase = true
vim.o.smartcase = true            -- ...unless you type a capital letter
vim.o.undofile = true             -- undo history survives closing the file
vim.o.cursorline = true
vim.o.scrolloff = 8
vim.o.signcolumn = 'yes'
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.confirm = true              -- ask before losing changes
vim.opt.path:append('**')         -- :find searches subfolders
