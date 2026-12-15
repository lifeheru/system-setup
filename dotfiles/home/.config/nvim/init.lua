-- init.lua  -  entry point. Its only job is to load the other files, in order.
--
-- require('config.options') means: "run the file lua/config/options.lua".
-- (Dots in the name become folder separators.)
-- To add a new file later, create lua/config/whatever.lua and add a
-- require('config.whatever') line below.

-- Leader key is Space. This must be set BEFORE keymaps load,
-- because mappings using <leader> read it at the moment they're created.
vim.g.mapleader = ' '

require('config.options')   -- editor settings
require('config.keymaps')   -- key bindings
require('config.autocmds')  -- "when X happens, do Y" rules
require('config.lsp')       -- language servers, completion, diagnostics
require('config.ui')        -- colors (foot theme), statusline, window look
