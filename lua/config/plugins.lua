-- build steps; must be registered before vim.pack.add so they also run on first install
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    if ev.data.spec.name == 'telescope-fzf-native.nvim' and (ev.data.kind == 'install' or ev.data.kind == 'update') then
      vim.system({ 'make' }, { cwd = ev.data.path }):wait()
    end
  end,
})
vim.pack.add {
  'https://github.com/nmac427/guess-indent.nvim',
  'https://github.com/nvim-mini/mini.icons',
  'https://github.com/nvim-mini/mini.surround',
  'https://github.com/nvim-mini/mini.ai',
  'https://github.com/nvim-lualine/lualine.nvim',
  'https://github.com/nvim-mini/mini.pairs',
  'https://github.com/chomosuke/typst-preview.nvim',
  'https://github.com/stevearc/oil.nvim',
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/lewis6991/gitsigns.nvim',
  -- pinned to stable v1: main is the in-development v2 (needs blink.lib + a build step)
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range '1.*' },
  'https://github.com/folke/tokyonight.nvim',
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/nvim-telescope/telescope.nvim',
  'https://github.com/nvim-telescope/telescope-ui-select.nvim',
  'https://github.com/nvim-telescope/telescope-fzf-native.nvim',
  'https://github.com/folke/which-key.nvim',
  'https://github.com/pwntester/octo.nvim',
  'https://github.com/folke/sidekick.nvim',
}

vim.cmd 'colorscheme tokyonight-night'

require('guess-indent').setup()
require('mini.icons').setup()
-- plugins like octo.nvim expect nvim-web-devicons
MiniIcons.mock_nvim_web_devicons()
require('mini.surround').setup()
require('mini.ai').setup { n_lines = 100 }
require('mini.pairs').setup()

require('which-key').setup()
require('which-key').add {
  { '<leader>a', group = 'AI' },
  { '<leader>f', group = 'Find' },
  { '<leader>h', group = 'Git hunks' },
  { '<leader>t', group = 'Toggle' },
}

require('oil').setup { default_file_explorer = true }
vim.keymap.set('n', '-', ':Oil<CR>', { desc = 'Open parent directory (Oil)' })

vim.cmd.packadd 'nvim.undotree'
vim.keymap.set('n', '<leader>u', '<cmd>Undotree<CR>', { desc = 'Toggle undotree' })

-- Treesitter (main branch: highlighting/indent/fold are opt-in per filetype)
require('nvim-treesitter').install { 'c', 'lua', 'vimdoc', 'c_sharp', 'templ', 'rust', 'html', 'java' }
vim.api.nvim_create_autocmd('FileType', {
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- classic renderer in nvim terminals: the fullscreen (alt-screen) one leaves no scrollback to move through
vim.env.CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN = '1'
-- sidekick has built-in tools for claude and pi
require('sidekick').setup()
local function cli() return require 'sidekick.cli' end
vim.keymap.set({ 'n', 't' }, '<C-.>', function() cli().toggle() end, { desc = 'Sidekick: toggle CLI' })
vim.keymap.set('n', '<leader>as', function() cli().select() end, { desc = 'Sidekick: select CLI' })
vim.keymap.set('n', '<leader>ac', function() cli().toggle { name = 'claude' } end, { desc = 'Sidekick: claude' })
vim.keymap.set('n', '<leader>ai', function() cli().toggle { name = 'pi' } end, { desc = 'Sidekick: pi' })
vim.keymap.set({ 'n', 'x' }, '<leader>at', function() cli().send { msg = '{this}' } end, { desc = 'Sidekick: send this' })
vim.keymap.set('n', '<leader>af', function() cli().send { msg = '{file}' } end, { desc = 'Sidekick: send file' })
vim.keymap.set('x', '<leader>av', function() cli().send { msg = '{selection}' } end, { desc = 'Sidekick: send selection' })
vim.keymap.set({ 'n', 'x' }, '<leader>ap', function() cli().prompt() end, { desc = 'Sidekick: pick prompt' })
