-- lua/config/autocmds.lua  -  "when this event happens, run this code".
-- (LSP-related autocmds live in lsp.lua instead, to keep them with their topic.)

-- Highlight copied text briefly
vim.api.nvim_create_autocmd('TextYankPost', {
  callback = function() vim.hl.on_yank() end,
})
