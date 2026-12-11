require('gitsigns').setup {
  on_attach = function(bufnr)
    local gitsigns = require 'gitsigns'

    local function map(mode, l, r, opts)
      opts = opts or {}
      opts.buffer = bufnr
      vim.keymap.set(mode, l, r, opts)
    end

    -- Navigation
    map('n', ']h', function()
      if vim.wo.diff then
        vim.cmd.normal { ']h', bang = true }
      else
        gitsigns.nav_hunk 'next'
      end
    end, { desc = 'Next git hunk' })

    map('n', '[h', function()
      if vim.wo.diff then
        vim.cmd.normal { '[h', bang = true }
      else
        gitsigns.nav_hunk 'prev'
      end
    end, { desc = 'Previous git hunk' })

    -- Actions
    map('n', '<leader>hs', gitsigns.stage_hunk, { desc = 'Stage hunk' })
    map('n', '<leader>hr', gitsigns.reset_hunk, { desc = 'Reset hunk' })
    map('v', '<leader>hs', function() gitsigns.stage_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = 'Stage selected lines' })
    map('v', '<leader>hr', function() gitsigns.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = 'Reset selected lines' })
    map('n', '<leader>hS', gitsigns.stage_buffer, { desc = 'Stage buffer' })
    map('n', '<leader>hR', gitsigns.reset_buffer, { desc = 'Reset buffer' })
    map('n', '<leader>hp', gitsigns.preview_hunk, { desc = 'Preview hunk' })
    map('n', '<leader>hi', gitsigns.preview_hunk_inline, { desc = 'Preview hunk inline' })
    map('n', '<leader>hb', function() gitsigns.blame_line { full = true } end, { desc = 'Blame line' })
    map('n', '<leader>hd', gitsigns.diffthis, { desc = 'Diff against index' })
    map('n', '<leader>hD', function() gitsigns.diffthis '~' end, { desc = 'Diff against last commit' })
    map('n', '<leader>hQ', function() gitsigns.setqflist 'all' end, { desc = 'All hunks to quickfix' })
    map('n', '<leader>hq', gitsigns.setqflist, { desc = 'Buffer hunks to quickfix' })

    -- Toggles
    map('n', '<leader>tb', gitsigns.toggle_current_line_blame, { desc = 'Toggle line blame' })
    map('n', '<leader>tw', gitsigns.toggle_word_diff, { desc = 'Toggle word diff' })

    -- Text object
    map({ 'o', 'x' }, 'ih', gitsigns.select_hunk, { desc = 'Git hunk' })
  end,
}

-- purple signs for changes already committed on this branch since it forked off its base branch (or main)
local branch_signs = require 'branch_signs'
vim.keymap.set('n', '<leader>tm', branch_signs.toggle, { desc = 'Toggle branch signs' })
vim.keymap.set('n', '<leader>tM', branch_signs.switch_target, { desc = 'Branch signs: base branch <-> main' })

-- GitHub PR review (uses gh auth)
-- use_local_fs: right side of reviews is the real file on disk, so LSP, edits and gd work
require('octo').setup { picker = 'telescope', use_local_fs = true }
vim.keymap.set('n', '<leader>o', '<cmd>Octo actions<CR>', { desc = 'Octo actions' })

-- Octo review diffs use :diffthis, which turns 'wrap' off; turn it back on afterwards
local FileEntry = require('octo.reviews.file-entry').FileEntry
local show_diff = FileEntry.show_diff
function FileEntry:show_diff()
  show_diff(self)
  for _, buf in ipairs { self.left_bufid, self.right_bufid } do
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.wo[win].wrap = true
    end
  end
end
