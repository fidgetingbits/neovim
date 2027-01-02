-- Personal keymaps on top of introdus plugin/21_keymaps.lua, which runs first.
-- Only maps that introdus doesn't already define (or that override it) go here.

-- stylua: ignore start

--
-- [[ Copy / Paste ]]
--
local function paste_inline(after)
  local text = vim.trim(vim.fn.getreg(vim.v.register)):gsub("%s*\n%s*", " ")
  vim.api.nvim_put({ text }, "c", after, false)
end

vim.keymap.set("n", "gP", function() paste_inline(false) end, { desc = "Paste line without breaks before cursor" })
vim.keymap.set("n", "gp", function() paste_inline(true) end, { desc = "Paste line without breaks after cursor" })

--
-- [[ Notifications ]]
--

-- Overrides the introdus version to also dismiss minuet virtual text
local function dismiss_all()
  require("noice").cmd("dismiss")
  require("notify").dismiss({ silent = true })
  vim.cmd("noh")
  -- We do this here, because otherwise it hijacks it it seems
  local ok, vt = pcall(require, 'minuet.virtualtext')
  if ok and vt.action and vt.action.dismiss then
    vt.action.dismiss()
  end
end

vim.keymap.set("n", "<Esc>", dismiss_all, { desc = "Dismiss all notifications and clear hlsearch" })
-- blink uses <c-e> to close pop-up so same idea
vim.keymap.set({ "v", "n", "t", "c"}, "<A-e>", dismiss_all, { desc = "Dismiss all notifications and clear hlsearch" })

--
-- [[ Search and replace ]]
--
-- substitute current word
vim.keymap.set(
  'n',
  '<leader>sr',
  ':%s/<c-r><c-w>//g<left><left>',
  { desc = 'substitute the word you are currently on' }
)

--
-- [[ Experimental ]]
--
-- Stuff I'm trying, but don't know if I'll keep

-- Fix most recent spelling mistake. Operations
-- 1. Set undo breakpoint
-- 2. Switch to normal mode and auto-select first spell suggestion
-- 3. Return to after last text changed
-- 4. Set undo breakpoint
-- From: https://github.com/theopn/dotfiles/blob/c96a769b/vim/.vimrc
-- NOTE: introdus maps the same thing to <C-s>
vim.keymap.set("i", "<C-S-s>", "<C-g>u<ESC>[s1z=`]a<C-g>u", { desc = "Auto-spell correct"})
vim.keymap.set("n", "<C-S-s>", "m'[s1z=``", { desc = "Auto-spell correct"})

-- sudo save
vim.keymap.set(
    'c',
    'w!!',
    '<cmd>w !sudo tee > /dev/null %<cr>',
    { desc = '`sudo save` privileged files' }
  )

-- One less key to press? :P
vim.keymap.set({ 'n', 'x' }, ';', ':')

vim.keymap.set({ 'i', 'n', 'o' }, '<A-]>', '<cmd>cnext<CR>', { desc = 'Quickfix Next' })
vim.keymap.set({ 'i', 'n', 'o' }, '<A-[>', '<cmd>cprev<CR>', { desc = 'Quickfix Previous' })

-- stylua: ignore end
