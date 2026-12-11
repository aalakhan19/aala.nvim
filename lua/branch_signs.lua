-- purple signs for lines the current branch changed since it forked off its base branch, or main
-- (like IDEA's branch changes); drawn below gitsigns, so uncommitted changes keep their usual signs on top
local M = { enabled = true, target = 'base' } ---@type { enabled: boolean, target: 'base'|'main' }

local ns = vim.api.nvim_create_namespace 'branch_signs'
local bases = {} ---@type table<string, { sha: string, name: string }|false> repo root -> merge-base (false: none)
local texts = {} ---@type table<integer, string|false> buf -> file contents at the merge-base (false: not tracked)

local function set_hl() vim.api.nvim_set_hl(0, 'BranchSign', { fg = '#bb9af7', default = true }) end
set_hl()

local function git(root, args)
  local res = vim.system(vim.list_extend({ 'git', '-C', root }, args), { text = true }):wait()
  return res.code == 0 and res.stdout or nil
end

local function find_base(root)
  local git_base = require 'git_base'
  if M.target == 'base' then
    local sha, name = git_base.parent_base(root)
    if sha then return { sha = sha, name = name } end
  end
  local _, sha = git_base.merge_base(true, root)
  return sha and { sha = sha, name = 'main' } or false
end

local function repo_root(buf)
  local file = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].buftype ~= '' or file == '' or not vim.uv.fs_stat(file) then return end
  local root = git(vim.fs.dirname(file), { 'rev-parse', '--show-toplevel' })
  return root and vim.trim(root), file
end

-- the file's contents at the merge-base: '' for files added on the branch, false when not tracked
local function base_text(buf)
  local root, file = repo_root(buf)
  if not root then return false end
  if bases[root] == nil then bases[root] = find_base(root) end
  if not bases[root] then return false end
  local rel = vim.fs.relpath(root, vim.fs.normalize(vim.uv.fs_realpath(file) or file))
  if not rel then return false end
  return git(root, { 'show', bases[root].sha .. ':' .. rel }) or (git(root, { 'cat-file', '-e', 'HEAD:' .. rel }) and '') or false
end

local function render(buf)
  if not vim.api.nvim_buf_is_valid(buf) then return end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  if not M.enabled then return end
  if texts[buf] == nil then texts[buf] = base_text(buf) end
  if not texts[buf] then return end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local hunks = vim.text.diff(texts[buf], table.concat(lines, '\n') .. '\n', { result_type = 'indices' })
  local last = #lines
  local function sign(lnum, text)
    vim.api.nvim_buf_set_extmark(buf, ns, lnum - 1, 0, { sign_text = text, sign_hl_group = 'BranchSign', priority = 5 })
  end
  for _, h in ipairs(hunks) do
    local _, _, start_b, count_b = unpack(h)
    if count_b == 0 then
      -- deleted lines sit between start_b and start_b + 1
      if start_b == 0 then
        if last > 0 then sign(1, '▔') end
      else
        sign(start_b, '▁')
      end
    else
      for l = start_b, math.min(start_b + count_b - 1, last) do
        sign(l, '┃')
      end
    end
  end
end

-- recompute merge-bases (e.g. after switching branches) and redraw every buffer
local function refresh()
  bases, texts = {}, {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then render(buf) end
  end
  if not M.enabled then return vim.notify 'Branch signs off' end
  local root = repo_root(0)
  local base = root and bases[root]
  vim.notify('Branch signs vs ' .. (base and base.name .. ' (' .. base.sha:sub(1, 7) .. ')' or M.target))
end

function M.toggle()
  M.enabled = not M.enabled
  refresh()
end

-- switch between the guessed base branch and main
function M.switch_target()
  M.enabled = true
  M.target = M.target == 'base' and 'main' or 'base'
  refresh()
end

local group = vim.api.nvim_create_augroup('branch_signs', {})
vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = set_hl })
vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost', 'TextChanged', 'InsertLeave' }, {
  group = group,
  callback = function(ev) render(ev.buf) end,
})
vim.api.nvim_create_autocmd('BufWipeout', { group = group, callback = function(ev) texts[ev.buf] = nil end })

return M
