-- lsp/qmlls.lua  -  QML language server (for your Quickshell config).
--
-- Needs Qt's declarative tools installed. The program is called `qmlls` on
-- some distros and `qmlls6` on others, so we pick whichever exists.

local server = vim.fn.executable('qmlls6') == 1 and 'qmlls6' or 'qmlls'

return {
  cmd = { server },
  filetypes = { 'qml', 'qmljs' },

  -- Neovim walks up from the file looking for these to decide the "project
  -- root". .qmlls.ini is the file Quickshell fills with import paths so the
  -- server understands `import Quickshell`.
  root_markers = { '.qmlls.ini', 'shell.qml', '.git' },
}
