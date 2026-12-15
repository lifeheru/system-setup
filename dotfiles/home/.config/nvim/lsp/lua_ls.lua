-- lsp/lua_ls.lua  -  Lua language server (with Hyprland support).
-- A file in lsp/ simply RETURNS a table of settings.

return {
  cmd = { vim.fn.expand('~/.local/bin/lua-language-server') },
  filetypes = { 'lua' },
  root_markers = { '.luarc.json', 'hyprland.lua', '.git' },
  settings = {
    Lua = {
      runtime = { version = 'LuaJIT' },
      diagnostics = { globals = { 'hl', 'vim' } },
      workspace = { library = { '/usr/share/hypr/stubs' } },
    },
  },
}
