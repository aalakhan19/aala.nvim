vim.g.mapleader = ' '
vim.g.maplocalleader = 'ü'

require 'config.options'
require 'config.keymaps'
require 'config.plugins' -- installs plugins; everything below may require them
require 'config.statusline'
require 'config.telescope'
require 'config.git'
require 'config.typst'
require 'config.lsp'
