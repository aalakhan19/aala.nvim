local builtin = require 'telescope.builtin'
local telescope_conf = require('telescope.config').values
local toggle_preview = require('telescope.actions.layout').toggle_preview

require('telescope').setup {
  defaults = {
    -- long paths: show the filename first, then the dimmed directory
    path_display = { 'filename_first' },
    -- prompt on top, best match right below it
    sorting_strategy = 'ascending',
    -- stacked layout: prompt, results, then preview below (mirror flips vertical's default preview-on-top)
    layout_strategy = 'vertical',
    layout_config = { prompt_position = 'top', vertical = { mirror = true } },
    mappings = {
      i = { ['<C-o>'] = toggle_preview },
      n = { ['<C-o>'] = toggle_preview },
    },
  },
}
-- route vim.ui.select (code actions etc.) through telescope, like mini.pick did before
require('telescope').load_extension 'ui-select'
-- native fzf sorter (compiled by the PackChanged hook in config/plugins.lua)
require('telescope').load_extension 'fzf'

-- fzf scores the whole path equally, so 'entity' ranks files in an entity/ folder above RatenzahlungEntity.kt;
-- add the filename's own score on top so filename matches win (like fzf's --scheme=path)
local fzf_file_sorter = telescope_conf.file_sorter
telescope_conf.file_sorter = function(opts)
  local sorter = fzf_file_sorter(opts)
  local score_path = sorter.scoring_function
  sorter.scoring_function = function(self, prompt, line)
    local path_score = score_path(self, prompt, line)
    if path_score <= 0 then return path_score end -- -1 = filtered out
    local name_score = score_path(self, prompt, vim.fs.basename(line))
    if name_score <= 0 then return path_score end
    -- scores are 1 / fzf_score (lower is better); sum the raw fzf scores
    return 1 / (1 / path_score + 1 / name_score)
  end
  -- filename_first displays 'icon name dir' but matching runs on 'dir/name', so highlighting the display directly
  -- misses or misplaces matches; match on the rebuilt path and map the positions back onto the display
  local highlight_display = sorter.highlighter
  sorter.highlighter = function(self, prompt, display)
    -- display is '<caret or padding><icon> name dir', e.g. '> 󱈙 Foo.kt src/main'
    local prefix = display:match '^[%s>]*%S+ '
    local name, dir = display:sub(#(prefix or '') + 1):match '^(.*) (%S+)$'
    if not prefix or not name then return highlight_display(self, prompt, display) end
    local positions = {}
    -- same preference as the scoring: if the filename alone matches, highlight it there
    local name_positions = highlight_display(self, prompt, name)
    if name_positions and #name_positions > 0 then
      for _, p in ipairs(name_positions) do
        table.insert(positions, #prefix + p)
      end
      return positions
    end
    for _, p in ipairs(highlight_display(self, prompt, dir .. '/' .. name) or {}) do
      if p > #dir + 1 then
        table.insert(positions, #prefix + p - #dir - 1)
      elseif p <= #dir then
        table.insert(positions, #prefix + #name + 1 + p)
      end
    end
    return positions
  end
  return sorter
end

-- inside an Octo review tab, pick among the PR's changed files and open them in the review diff
local function find_files()
  local ok, reviews = pcall(require, 'octo.reviews')
  local layout = ok and reviews.get_current_layout()
  if not layout then return builtin.find_files() end
  local pickers, finders = require 'telescope.pickers', require 'telescope.finders'
  local actions, state = require 'telescope.actions', require 'telescope.actions.state'
  pickers
    .new({}, {
      prompt_title = 'PR Files',
      finder = finders.new_table {
        results = layout.files,
        entry_maker = function(file)
          local display = function() return require('telescope.utils').transform_path({}, file.path) end
          return { value = file, display = display, ordinal = file.path }
        end,
      },
      sorter = telescope_conf.generic_sorter {},
      attach_mappings = function(bufnr)
        actions.select_default:replace(function()
          local entry = state.get_selected_entry()
          actions.close(bufnr)
          if entry then layout:set_current_file(entry.value) end
        end)
        return true
      end,
    })
    :find()
end

-- files changed on this branch vs the default branch: committed since the merge-base, uncommitted and untracked
local function changed_files()
  local root, base = require('git_base').merge_base()
  if not base then return end
  builtin.find_files {
    prompt_title = 'Changed Files',
    cwd = root,
    find_command = { 'sh', '-c', 'git diff --name-only --diff-filter=d ' .. base .. '; git ls-files --others --exclude-standard' },
  }
end

-- dirs that are never worth searching, even when including git-ignored files
local skip_dirs = { '.git', 'node_modules', 'build', 'target', 'dist', '.gradle', '.idea', '.venv', '__pycache__' }

vim.keymap.set('n', '<leader>ff', find_files, { desc = 'Find files (PR files in Octo review)' })
vim.keymap.set('n', '<leader>fF', function()
  local patterns = {}
  for _, d in ipairs(skip_dirs) do
    local esc = vim.pesc(d)
    vim.list_extend(patterns, { '^' .. esc .. '/', '/' .. esc .. '/', '^' .. esc .. '$', '/' .. esc .. '$' })
  end
  builtin.find_files { no_ignore = true, hidden = true, file_ignore_patterns = patterns }
end, { desc = 'Find files (incl. git-ignored)' })
vim.keymap.set('n', '<leader>fc', changed_files, { desc = 'Find files changed from main' })
vim.keymap.set('n', '<leader>fp','<cmd>Telescope builtin<CR>', { desc = 'Find telescope pickers' })
vim.keymap.set('n', '<leader>fg', '<cmd>Telescope live_grep<CR>', { desc = 'Live grep' })
vim.keymap.set('n', '<leader>fG', function()
  local args = { '--no-ignore', '--hidden' }
  for _, d in ipairs(skip_dirs) do
    vim.list_extend(args, { '--glob', '!**/' .. d .. '/**', '--glob', '!**/' .. d })
  end
  builtin.live_grep { additional_args = args }
end, { desc = 'Live grep (incl. git-ignored + hidden)' })
vim.keymap.set('n', '<leader>fb', '<cmd>Telescope buffers<CR>', { desc = 'Find buffers' })
vim.keymap.set('n', '<leader>fd', '<cmd>Telescope diagnostics<CR>', { desc = 'Find diagnostics' })
vim.keymap.set('n', '<leader>fD', '<cmd>Telescope lsp_definitions<CR>', { desc = 'Find LSP definitions' })
vim.keymap.set('n', '<leader>fr', '<cmd>Telescope lsp_references<CR>', { desc = 'Find LSP references' })
vim.keymap.set('n', '<leader>fo', '<cmd>Telescope lsp_document_symbols<CR>', { desc = 'Find document symbols' })
-- replace nvim's built-in LSP maps (quickfix list) with telescope pickers
vim.keymap.set('n', 'gd', '<cmd>Telescope lsp_definitions<CR>', { desc = 'Goto definition' })
vim.keymap.set('n', 'grr', '<cmd>Telescope lsp_references<CR>', { desc = 'References' })
vim.keymap.set('n', 'gri', '<cmd>Telescope lsp_implementations<CR>', { desc = 'Implementations' })
vim.keymap.set('n', 'grt', '<cmd>Telescope lsp_type_definitions<CR>', { desc = 'Type definitions' })
vim.keymap.set('n', 'gO', '<cmd>Telescope lsp_document_symbols<CR>', { desc = 'Document symbols' })
