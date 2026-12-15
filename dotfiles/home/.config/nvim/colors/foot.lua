-- colors/foot.lua  -  Neovim colorscheme matching the foot terminal.
-- Activate with:  vim.cmd.colorscheme('foot')   (done in lua/config/ui.lua)

vim.cmd('highlight clear')
if vim.fn.exists('syntax_on') == 1 then vim.cmd('syntax reset') end
vim.g.colors_name = 'foot'
vim.o.background = 'dark'
vim.o.termguicolors = true

local p = require('foot.palette')
local blend = p.blend

local function hl(name, spec) vim.api.nvim_set_hl(0, name, spec) end
local function link(name, target) vim.api.nvim_set_hl(0, name, { link = target }) end

-- Tinted backgrounds (used for selections, diagnostics, diffs)
local sel      = blend(p.accent, p.bg, 0.26)
local sel_dim  = blend(p.accent, p.bg, 0.14)
local search   = blend(p.yellow, p.bg, 0.32)

----------------------------------------------------------------------
-- Editor chrome
----------------------------------------------------------------------
hl('Normal',        { fg = p.fg, bg = p.bg })
hl('NormalNC',      { fg = p.fg, bg = p.bg })
hl('NormalFloat',   { fg = p.fg, bg = p.bg_alt })
hl('FloatBorder',   { fg = p.border, bg = p.bg_alt })
hl('FloatTitle',    { fg = p.blue, bg = p.bg_alt, bold = true })
hl('FloatFooter',   { fg = p.muted, bg = p.bg_alt })
hl('MsgArea',       { fg = p.fg, bg = p.bg })

hl('Cursor',        { fg = p.bg, bg = p.fg })
link('lCursor', 'Cursor')
link('CursorIM', 'Cursor')
link('TermCursor', 'Cursor')
hl('CursorLine',    { bg = p.bg_hl })
hl('CursorColumn',  { bg = p.bg_hl })
hl('ColorColumn',   { bg = p.bg_hl })
hl('LineNr',        { fg = p.gutter })
hl('LineNrAbove',   { fg = p.gutter })
hl('LineNrBelow',   { fg = p.gutter })
hl('CursorLineNr',  { fg = p.blue, bold = true })
hl('CursorLineSign', { bg = p.bg })          -- no stray block in the gutter
hl('CursorLineFold', { bg = p.bg, fg = p.muted })
hl('SignColumn',    { fg = p.muted, bg = p.bg })
hl('FoldColumn',    { fg = p.gutter, bg = p.bg })
hl('Folded',        { fg = p.muted, bg = p.bg_alt })
hl('EndOfBuffer',   { fg = p.bg })
hl('NonText',       { fg = p.line })
hl('Whitespace',    { fg = p.line })
hl('SpecialKey',    { fg = p.line })
hl('Conceal',       { fg = p.muted })
hl('WinSeparator',  { fg = p.line, bg = p.bg })
link('VertSplit', 'WinSeparator')
hl('WinBar',        { fg = p.fg_dim, bg = p.bg })
hl('WinBarNC',      { fg = p.muted, bg = p.bg })

hl('Visual',        { bg = sel })
hl('VisualNOS',     { bg = sel })
hl('Search',        { fg = p.fg, bg = search })
hl('CurSearch',     { fg = p.bg, bg = p.yellow, bold = true })
hl('IncSearch',     { fg = p.bg, bg = p.yellow, bold = true })
hl('Substitute',    { fg = p.bg, bg = p.red, bold = true })
hl('MatchParen',    { fg = p.bright_white, bg = blend(p.accent, p.bg, 0.40), bold = true })
hl('QuickFixLine',  { bg = sel_dim, bold = true })

hl('Directory',     { fg = p.blue })
hl('Title',         { fg = p.blue, bold = true })
hl('ErrorMsg',      { fg = p.red, bold = true })
hl('WarningMsg',    { fg = p.yellow })
hl('MoreMsg',       { fg = p.green })
hl('ModeMsg',       { fg = p.bright_blue, bold = true })
hl('Question',      { fg = p.green })
hl('SpellBad',      { undercurl = true, sp = p.red })
hl('SpellCap',      { undercurl = true, sp = p.yellow })
hl('SpellLocal',    { undercurl = true, sp = p.cyan })
hl('SpellRare',     { undercurl = true, sp = p.magenta })

-- Popup menu (completion)
hl('Pmenu',         { fg = p.fg, bg = p.bg_alt })
hl('PmenuSel',      { fg = p.bright_white, bg = sel, bold = true })
hl('PmenuKind',     { fg = p.cyan, bg = p.bg_alt })
hl('PmenuKindSel',  { fg = p.bright_cyan, bg = sel })
hl('PmenuExtra',    { fg = p.muted, bg = p.bg_alt })
hl('PmenuExtraSel', { fg = p.fg_dim, bg = sel })
hl('PmenuSbar',     { bg = p.line })
hl('PmenuThumb',    { bg = p.muted })
hl('PmenuMatch',    { fg = p.blue, bg = p.bg_alt, bold = true })
hl('PmenuMatchSel', { fg = p.bright_blue, bg = sel, bold = true })
hl('ComplMatchIns', { fg = p.muted })
hl('PmenuBorder',   { fg = p.border, bg = p.bg_alt })
link('WildMenu', 'PmenuSel')

-- Statusline (see lua/config/ui.lua for the layout)
hl('StatusLine',    { fg = p.fg_dim, bg = p.bg })
hl('StatusLineNC',  { fg = p.muted, bg = p.bg })
hl('StatusLineTerm',   { fg = p.fg_dim, bg = p.bg })
hl('StatusLineTermNC', { fg = p.muted, bg = p.bg })

local function stl_mode(name, color)
  hl('StlMode' .. name, { fg = color, bg = p.bg, bold = true })
end
stl_mode('Normal',  p.blue)
stl_mode('Insert',  p.green)
stl_mode('Visual',  p.magenta)
stl_mode('Replace', p.red)
stl_mode('Command', p.yellow)
stl_mode('Terminal', p.cyan)

hl('StlFile',     { fg = p.fg, bg = p.bg })
hl('StlModified', { fg = p.yellow, bg = p.bg })
hl('StlDim',      { fg = p.muted, bg = p.bg })
hl('StlError',    { fg = p.red, bg = p.bg })
hl('StlWarn',     { fg = p.yellow, bg = p.bg })
hl('StlInfo',     { fg = p.blue, bg = p.bg })
hl('StlHint',     { fg = p.cyan, bg = p.bg })

-- Tabline
hl('TabLine',       { fg = p.muted, bg = p.bg })
hl('TabLineSel',    { fg = p.blue, bg = p.bg, bold = true })
hl('TabLineFill',   { bg = p.bg })

----------------------------------------------------------------------
-- Classic syntax groups
----------------------------------------------------------------------
hl('Comment',       { fg = p.muted, italic = true })
hl('Constant',      { fg = p.yellow })
hl('String',        { fg = p.green })
hl('Character',     { fg = p.green })
hl('Number',        { fg = p.yellow })
hl('Boolean',       { fg = p.yellow })
hl('Float',         { fg = p.yellow })
hl('Identifier',    { fg = p.fg })
hl('Function',      { fg = p.blue })
hl('Statement',     { fg = p.magenta })
hl('Conditional',   { fg = p.magenta })
hl('Repeat',        { fg = p.magenta })
hl('Label',         { fg = p.magenta })
hl('Operator',      { fg = p.white })
hl('Keyword',       { fg = p.magenta })
hl('Exception',     { fg = p.magenta })
hl('PreProc',       { fg = p.bright_blue })
hl('Include',       { fg = p.magenta })
hl('Define',        { fg = p.magenta })
hl('Macro',         { fg = p.bright_blue })
hl('PreCondit',     { fg = p.magenta })
hl('Type',          { fg = p.cyan })
hl('StorageClass',  { fg = p.magenta })
hl('Structure',     { fg = p.cyan })
hl('Typedef',       { fg = p.cyan })
hl('Special',       { fg = p.bright_cyan })
hl('SpecialChar',   { fg = p.bright_cyan })
hl('Tag',           { fg = p.red })
hl('Delimiter',     { fg = p.fg_dim })
hl('SpecialComment', { fg = p.muted, italic = true })
hl('Debug',         { fg = p.red })
hl('Underlined',    { fg = p.blue, underline = true })
hl('Bold',          { bold = true })
hl('Italic',        { italic = true })
hl('Ignore',        { fg = p.muted })
hl('Error',         { fg = p.red })
hl('Todo',          { fg = p.bg, bg = p.yellow, bold = true })

----------------------------------------------------------------------
-- Treesitter
----------------------------------------------------------------------
hl('@variable',              { fg = p.fg })
hl('@variable.builtin',      { fg = p.bright_cyan })
hl('@variable.parameter',    { fg = p.white, italic = true })
hl('@variable.member',       { fg = p.fg })
hl('@property',              { fg = p.fg })
hl('@module',                { fg = p.fg_dim })
hl('@module.builtin',        { fg = p.bright_cyan })
hl('@constant',              { fg = p.yellow })
hl('@constant.builtin',      { fg = p.yellow })
hl('@constant.macro',        { fg = p.bright_blue })
hl('@string',                { fg = p.green })
hl('@string.escape',         { fg = p.bright_cyan })
hl('@string.special',        { fg = p.bright_cyan })
hl('@string.regexp',         { fg = p.yellow })
hl('@character',             { fg = p.green })
hl('@number',                { fg = p.yellow })
hl('@boolean',               { fg = p.yellow })
hl('@function',              { fg = p.blue })
hl('@function.builtin',      { fg = p.bright_blue })
hl('@function.call',         { fg = p.blue })
hl('@function.method',       { fg = p.blue })
hl('@function.method.call',  { fg = p.blue })
hl('@constructor',           { fg = p.cyan })
hl('@keyword',               { fg = p.magenta })
hl('@keyword.function',      { fg = p.magenta })
hl('@keyword.return',        { fg = p.magenta, italic = true })
hl('@keyword.operator',      { fg = p.magenta })
hl('@operator',              { fg = p.white })
hl('@type',                  { fg = p.cyan })
hl('@type.builtin',          { fg = p.bright_cyan })
hl('@attribute',             { fg = p.bright_blue })
hl('@label',                 { fg = p.magenta })
hl('@punctuation.delimiter', { fg = p.muted })
hl('@punctuation.bracket',   { fg = p.fg_dim })
hl('@punctuation.special',   { fg = p.bright_cyan })
hl('@comment',               { fg = p.muted, italic = true })
hl('@comment.todo',          { fg = p.bg, bg = p.yellow, bold = true })
hl('@comment.note',          { fg = p.bg, bg = p.blue, bold = true })
hl('@comment.warning',       { fg = p.bg, bg = p.yellow, bold = true })
hl('@comment.error',         { fg = p.bg, bg = p.red, bold = true })
hl('@tag',                   { fg = p.red })
hl('@tag.attribute',         { fg = p.yellow })
hl('@tag.delimiter',         { fg = p.muted })
hl('@markup.heading',        { fg = p.blue, bold = true })
hl('@markup.strong',         { bold = true })
hl('@markup.italic',         { italic = true })
hl('@markup.strikethrough',  { strikethrough = true })
hl('@markup.underline',      { underline = true })
hl('@markup.link',           { fg = p.blue })
hl('@markup.link.url',       { fg = p.blue, underline = true })
hl('@markup.link.label',     { fg = p.bright_blue })
hl('@markup.raw',            { fg = p.green })
hl('@markup.list',           { fg = p.red })
hl('@diff.plus',             { fg = p.green })
hl('@diff.minus',            { fg = p.red })
hl('@diff.delta',            { fg = p.blue })

-- LSP semantic tokens that need a nudge
hl('@lsp.type.comment',         {})   -- keep comment color from treesitter/syntax
hl('@lsp.type.parameter',       { fg = p.white, italic = true })
hl('@lsp.typemod.function.defaultLibrary', { fg = p.bright_blue })
hl('@lsp.typemod.variable.defaultLibrary', { fg = p.bright_cyan })
hl('@lsp.typemod.variable.global',         { fg = p.fg })

----------------------------------------------------------------------
-- Diagnostics
----------------------------------------------------------------------
local diag = {
  Error = p.red,
  Warn  = p.yellow,
  Info  = p.blue,
  Hint  = p.cyan,
  Ok    = p.green,
}
for name, color in pairs(diag) do
  hl('Diagnostic' .. name,           { fg = color })
  hl('DiagnosticVirtualText' .. name, { fg = color, bg = blend(color, p.bg, 0.10) })
  hl('DiagnosticVirtualLines' .. name, { fg = color })
  hl('DiagnosticUnderline' .. name,  { undercurl = true, sp = color })
  hl('DiagnosticFloating' .. name,   { fg = color, bg = p.bg_alt })
  hl('DiagnosticSign' .. name,       { fg = color })
end
hl('DiagnosticUnnecessary', { fg = p.muted })
hl('DiagnosticDeprecated',  { fg = p.muted, strikethrough = true })

hl('LspReferenceText',  { bg = sel_dim })
hl('LspReferenceRead',  { bg = sel_dim })
hl('LspReferenceWrite', { bg = sel_dim, underline = true })
hl('LspInlayHint',      { fg = p.muted, bg = p.bg_alt })
hl('LspSignatureActiveParameter', { fg = p.yellow, bold = true })

----------------------------------------------------------------------
-- Diff / git
----------------------------------------------------------------------
hl('DiffAdd',     { bg = blend(p.green, p.bg, 0.16) })
hl('DiffDelete',  { fg = blend(p.red, p.bg, 0.55), bg = blend(p.red, p.bg, 0.14) })
hl('DiffChange',  { bg = blend(p.blue, p.bg, 0.12) })
hl('DiffText',    { bg = blend(p.blue, p.bg, 0.34) })
hl('Added',       { fg = p.green })
hl('Removed',     { fg = p.red })
hl('Changed',     { fg = p.blue })

----------------------------------------------------------------------
-- :terminal uses the same 16 colors as foot
----------------------------------------------------------------------
local ansi = {
  p.black, p.red, p.green, p.yellow, p.blue, p.magenta, p.cyan, p.white,
  p.bright_black, p.bright_red, p.bright_green, p.bright_yellow,
  p.bright_blue, p.bright_magenta, p.bright_cyan, p.bright_white,
}
for i, color in ipairs(ansi) do
  vim.g['terminal_color_' .. (i - 1)] = color
end
