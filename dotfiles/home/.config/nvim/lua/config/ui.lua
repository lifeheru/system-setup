-- lua/config/ui.lua  -  how Neovim looks, so it matches the foot terminal.
-- Colors live in colors/foot.lua; this file handles layout and chrome:
-- flat borderless windows, a slim statusline, rounded floats, quiet gutters.
-- No plugins needed.

local M = {}

----------------------------------------------------------------------
-- Colorscheme
----------------------------------------------------------------------
vim.o.termguicolors = true
vim.cmd.colorscheme('foot')

----------------------------------------------------------------------
-- Chrome: remove clutter, keep it flat like the terminal
----------------------------------------------------------------------
vim.o.laststatus = 3          -- one global statusline instead of one per window
vim.o.showmode = false        -- the statusline shows the mode instead
vim.o.ruler = false
vim.o.showtabline = 1         -- tabline only appears when there are 2+ tabs
vim.o.cmdheight = 1
vim.o.winborder = 'rounded'   -- rounded borders on floating windows
vim.o.pumheight = 12
vim.o.shortmess = vim.o.shortmess .. 'cI'  -- no intro screen, no completion spam
vim.o.cursorlineopt = 'number'  -- only the line number lights up, no row bar
vim.o.guicursor = 'n-v-c-sm:block,i-ci-ve:ver25,r-cr-o:hor20'

-- Completion popup: one flat box, no inner border (newer Neovim only, so guarded)
pcall(function() vim.o.pumborder = 'none' end)

-- Characters used to draw windows. Plain Unicode, no special font needed.
vim.opt.fillchars = {
  eob = ' ',                  -- hide the ~ after the last line
  vert = '│', horiz = '─',
  horizup = '┴', horizdown = '┬',
  vertleft = '┤', vertright = '├', verthoriz = '┼',
  fold = ' ', foldsep = ' ', foldopen = '▾', foldclose = '▸',
  diff = '╱',
  stl = ' ', stlnc = ' ',
}

-- Quietly show tabs and trailing spaces
vim.o.list = true
vim.opt.listchars = { tab = '  ', trail = '·', nbsp = '␣' }

-- Gutter with a little breathing room, like foot's padding.
-- Layout:  [signs][right-aligned number][space]
vim.o.signcolumn = 'yes:1'
-- Number is shown only on the first row of a line, not on wrapped rows.
vim.o.statuscolumn = "%s%=%{v:virtnum == 0 ? (v:relnum ? v:relnum : v:lnum) : ''} "

-- Long lines: wrap at word boundaries, keep the indent, mark continuations
vim.o.linebreak = true
vim.o.breakindent = true
vim.o.showbreak = '↪ '

-- File browser (:Explore) without the banner
vim.g.netrw_banner = 0

----------------------------------------------------------------------
-- Diagnostics: small dots instead of letters
----------------------------------------------------------------------
vim.diagnostic.config({
  virtual_text = { prefix = '●', spacing = 2 },
  severity_sort = true,
  update_in_insert = false,
  float = { border = 'rounded', source = true },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = '●',
      [vim.diagnostic.severity.WARN]  = '●',
      [vim.diagnostic.severity.INFO]  = '●',
      [vim.diagnostic.severity.HINT]  = '●',
    },
  },
})

----------------------------------------------------------------------
-- Statusline
--   [ MODE ]  path/to/file ●                 ● 2 ● 1  lua_ls  lua  12:5  43%
----------------------------------------------------------------------
local modes = {
  n = { 'NORMAL', 'Normal' },   i = { 'INSERT', 'Insert' },
  v = { 'VISUAL', 'Visual' },   V = { 'V-LINE', 'Visual' },
  ['\22'] = { 'V-BLOCK', 'Visual' },
  s = { 'SELECT', 'Visual' },   S = { 'S-LINE', 'Visual' },
  ['\19'] = { 'S-BLOCK', 'Visual' },
  R = { 'REPLACE', 'Replace' }, c = { 'COMMAND', 'Command' },
  r = { 'PROMPT', 'Command' },  t = { 'TERMINAL', 'Terminal' },
  ['!'] = { 'SHELL', 'Terminal' },
}

local function esc(s) return (s:gsub('%%', '%%%%')) end

function M.statusline()
  local mode = modes[vim.fn.mode():sub(1, 1)] or modes.n
  local buf = vim.api.nvim_win_get_buf(vim.g.statusline_winid or 0)

  local name = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].buftype == 'terminal' then
    name = 'terminal'
  elseif name == '' then
    name = '[No Name]'
  else
    name = vim.fn.fnamemodify(name, ':~:.')
  end

  local left = {
    '%#StlMode' .. mode[2] .. '# ' .. mode[1] .. ' ',
    '%#StlFile#  ' .. esc(name),
  }
  if vim.bo[buf].modified then left[#left + 1] = '%#StlModified# ●' end
  if vim.bo[buf].readonly then left[#left + 1] = '%#StlDim# [RO]' end

  local right = {}
  local counts = vim.diagnostic.count(buf)
  local sev = vim.diagnostic.severity
  for _, item in ipairs({
    { sev.ERROR, 'StlError' }, { sev.WARN, 'StlWarn' },
    { sev.INFO, 'StlInfo' },   { sev.HINT, 'StlHint' },
  }) do
    local n = counts[item[1]]
    if n and n > 0 then right[#right + 1] = '%#' .. item[2] .. '#● ' .. n .. ' ' end
  end

  local clients = {}
  for _, c in ipairs(vim.lsp.get_clients({ bufnr = buf })) do clients[#clients + 1] = c.name end
  if #clients > 0 then right[#right + 1] = '%#StlDim# ' .. esc(table.concat(clients, ',')) .. ' ' end

  local ft = vim.bo[buf].filetype
  if ft ~= '' then right[#right + 1] = '%#StlDim# ' .. esc(ft) .. ' ' end
  right[#right + 1] = '%#StlFile# %l:%c %#StlDim#%p%% '

  return table.concat(left) .. '%#StatusLine#%=' .. table.concat(right)
end

vim.o.statusline = "%!v:lua.require'config.ui'.statusline()"

----------------------------------------------------------------------
-- Tabline (only visible with 2+ tabs)
----------------------------------------------------------------------
function M.tabline()
  local parts = {}
  local current = vim.fn.tabpagenr()
  for i = 1, vim.fn.tabpagenr('$') do
    local win = vim.fn.tabpagewinnr(i)
    local buf = vim.fn.tabpagebuflist(i)[win]
    local name = vim.fn.fnamemodify(vim.fn.bufname(buf), ':t')
    if name == '' then name = '[No Name]' end
    parts[#parts + 1] = '%' .. i .. 'T'
      .. (i == current and '%#TabLineSel#' or '%#TabLine#')
      .. ' ' .. i .. ' ' .. esc(name) .. ' '
  end
  parts[#parts + 1] = '%#TabLineFill#%T'
  return table.concat(parts)
end

vim.o.tabline = "%!v:lua.require'config.ui'.tabline()"

----------------------------------------------------------------------
-- Redraw the statusline on mode change so the mode color updates at once
----------------------------------------------------------------------
vim.api.nvim_create_autocmd('ModeChanged', {
  callback = function() vim.cmd.redrawstatus() end,
})

return M
