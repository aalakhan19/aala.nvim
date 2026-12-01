-- one fold per record: a record starts at its date line and ends at the blank line after it
vim.wo.foldmethod = 'expr'
vim.wo.foldexpr = [[getline(v:lnum) =~ '^\d\{4}[-/]\d\d[-/]\d\d' ? '>1' : getline(v:lnum) =~ '^\s*$' ? '0' : '=']]
vim.wo.foldtext = ''
vim.opt_local.commentstring = '# %s'

-- close everything, then open only the records of the current week and jump to the latest one
local function open_current_week()
  vim.cmd 'normal! zM'
  local t = os.date '*t'
  local monday = os.time { year = t.year, month = t.month, day = t.day - (t.wday + 5) % 7, hour = 0 }
  local last
  for lnum, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local y, m, d = line:match '^(%d%d%d%d)[-/](%d%d)[-/](%d%d)'
    if y and os.time { year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 0 } >= monday then
      vim.cmd(lnum .. 'foldopen')
      last = lnum
    end
  end
  if last then vim.api.nvim_win_set_cursor(0, { last, 0 }) end
end

vim.keymap.set('n', '<localleader>w', open_current_week, { buffer = true, desc = 'klog: show current week' })
vim.schedule(open_current_week)

require("klog_refs").attach()
