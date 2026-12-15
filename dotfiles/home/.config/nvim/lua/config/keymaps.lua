-- lua/config/keymaps.lua  -  all your key bindings in one place.
-- map(mode, keys, what-to-do)
--   'n' = normal mode, 'x' = visual mode, 't' = terminal mode

local map = vim.keymap.set

map('n', '<leader>w', '<cmd>write<cr>')    -- save
map('n', '<leader>q', '<cmd>quit<cr>')     -- quit
map('n', '<leader>e', '<cmd>Explore<cr>')  -- file browser
map('n', '<leader>f', ':find ')            -- open file
map('n', '<leader>s', ':vimgrep // **/*<Left><Left><Left><Left><Left><Left>') -- search project
map('n', '<leader>F', vim.lsp.buf.format)  -- format file
map('n', '<leader>t', '<cmd>botright 12split | terminal<cr>') -- terminal
map('t', '<Esc><Esc>', [[<C-\><C-n>]])     -- leave terminal typing
map('x', 'J', ":m '>+1<cr>gv=gv")          -- move selection down
map('x', 'K', ":m '<-2<cr>gv=gv")          -- move selection up
map('n', '<Esc>', '<cmd>nohlsearch<cr>')   -- clear search highlight
map('n', '<C-h>', '<C-w>h')                -- window left
map('n', '<C-j>', '<C-w>j')                -- window down
map('n', '<C-k>', '<C-w>k')                -- window up
map('n', '<C-l>', '<C-w>l')                -- window right
