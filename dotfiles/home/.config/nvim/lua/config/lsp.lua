-- lua/config/lsp.lua  -  shared LSP behavior.
--
-- The settings for each individual server live in their own files:
--     ~/.config/nvim/lsp/lua_ls.lua
--     ~/.config/nvim/lsp/qmlls.lua
-- Neovim finds any file in a folder named `lsp/` automatically; the file name
-- is the server name. This file just turns the servers on and sets up
-- things every server shares (completion, keys, diagnostics).

-- Turn on the servers. To add another language later:
--   1. create ~/.config/nvim/lsp/<name>.lua
--   2. add '<name>' to this list
vim.lsp.enable({ 'lua_ls', 'qmlls' })

-- Completion
vim.o.autocomplete = true
vim.o.completeopt = 'menuone,noselect,popup'

-- Runs every time ANY language server attaches to a file.
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    vim.lsp.completion.enable(true, ev.data.client_id, ev.buf)
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, { buffer = ev.buf })
  end,
})

vim.diagnostic.config({ virtual_text = true })
