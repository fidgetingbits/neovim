-- MP + relpath() trick explained in introdus repo
-- Not set to ... here because base init.lua isn't passed an arg

local MP = ''
-- Leader keys are set by introdus from settings.mapleader (see module.nix)
vim.g.colorscheme = 'catppuccin'
-- vim.g.colorscheme = 'kanagawa'
-- vim.g.colorscheme = 'miasma'

-- In order to keep our folders clean, we add runtime folders to allow luasnip
-- to find our snippets lazily.
-- NOTE: These are snippets in addition to the shared introdus ones, so we still
-- keep them here
local path = debug.getinfo(1, 'S').source:gsub('^@', '')
local dir = vim.fn.fnamemodify(path, ':h')
vim.opt.rtp:prepend(dir .. '/snippets/')
vim.opt.rtp:prepend(dir .. '/snippets/vscode')

-- Introdus has already been loaded at this point (by the introdus wrapper's
-- `introdus` spec, which runs before this file), so nixInfo, lze and
-- string.relpath are available.

-- FIXME: This is a temporary test to check if we can filter out lsp spam
local orig_notify = vim.notify
vim.notify = function(msg, level, opts)
  if
    type(msg) == 'string'
    and msg:find('ctags_lsp', 1, true)
    and msg:find('didChangeConfiguration', 1, true)
  then
    return
  end
  return orig_notify(msg, level, opts)
end

-- FIXME: Move this
vim.cmd('packadd nvim.difftool')
vim.cmd('packadd cfilter')

-- Load plugins (from ./lua/) that extend the shared introdus plugins
-- See https://codeberg.org/fidgetingbits/introdus/src/branch/aa/wrappers/neovim/
nixInfo.lze.load({
  {
    import = MP:relpath('ai'),
    category = 'ai',
  },
  {
    import = MP:relpath('editing'),
    category = 'editing',
  },
  {
    import = MP:relpath('format'),
    category = 'format',
  },
  {
    import = MP:relpath('git'),
    enabled = nixInfo(false, 'settings', 'devMode'),
    category = 'git',
  },
  {
    import = MP:relpath('lsp'),
    category = 'lsp',
  },
  {
    import = MP:relpath('markdown'),
    category = 'markdown',
  },
  {
    import = MP:relpath('theme'),
    category = 'theme',
  },
  {
    import = MP:relpath('ui'),
    category = 'ui',
  },
})
