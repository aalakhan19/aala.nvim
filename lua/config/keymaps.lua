-- move by screen line on wrapped text, but keep counts (5j) and relative-number jumps working
vim.keymap.set({ 'n', 'x' }, 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, desc = 'Down (screen line)' })
vim.keymap.set({ 'n', 'x' }, 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, desc = 'Up (screen line)' })

local function feed(key)
  return function()
    local k = vim.api.nvim_replace_termcodes(key, true, false, true)
    vim.api.nvim_feedkeys(k, 'm', false)
  end
end

vim.keymap.set('n', 'ö', feed '[', { desc = '[ (prev motions)' })
vim.keymap.set('n', 'ä', feed ']', { desc = '] (next motions)' })
vim.keymap.set({ 'i', 'c', 't' }, '<D-l>', '@', { desc = '@' })

vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Clear search highlight' })
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })
vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })
vim.keymap.set('n', '<C-u>', '<C-u>zz', { silent = true, desc = 'Half page up (centered)' })
vim.keymap.set('n', '<C-d>', '<C-d>zz', { silent = true, desc = 'Half page down (centered)' })
vim.keymap.set('n', '<leader>w', ':write<CR>', { desc = 'Write file' })
vim.keymap.set('n', '<leader>q', ':quit<CR>', { desc = 'Quit window' })
-- formats the selection in visual mode
vim.keymap.set({ 'n', 'v' }, '<leader>F', vim.lsp.buf.format, { desc = 'Format buffer / selection' })
vim.keymap.set('n', '<leader>e', vim.diagnostic.open_float, { desc = 'Show line diagnostics' })
