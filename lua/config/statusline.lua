-- statusline; extensions restyle it in oil, mason, quickfix and man buffers
-- octo buffers (octo://owner/repo/pull/12) show as "owner/repo PR #12"
local function octo_name(name)
  if vim.bo.filetype ~= 'octo' then return name end
  local repo, kind, nr = vim.api.nvim_buf_get_name(0):match 'octo://(.-)/(%a+)/(%d+)'
  return repo and ('%s %s #%s'):format(repo, kind == 'pull' and 'PR' or kind, nr) or name
end

require('lualine').setup {
  options = { theme = 'tokyonight' },
  sections = {
    lualine_b = {
      'branch',
      -- reuse gitsigns' hunk counts instead of a separate git diff
      {
        'diff',
        source = function()
          local g = vim.b.gitsigns_status_dict
          if g then return { added = g.added, modified = g.changed, removed = g.removed } end
        end,
      },
      'diagnostics',
    },
    lualine_c = { { 'filename', path = 1, fmt = octo_name } },
    lualine_x = {
      -- logged day / week / month totals in klog files
      { function() return require('klog').status() end, cond = function() return vim.bo.filetype == 'klog' end },
      'lsp_status',
      'filetype',
    },
    lualine_y = {},
    lualine_z = {},
  },
  extensions = { 'oil', 'mason', 'quickfix', 'man' },
}
