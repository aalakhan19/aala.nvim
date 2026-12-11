-- where the current branch forked off the default branch (merge-base with main/master)
local M = {}

---@param quiet? boolean don't warn when there is no repo or main branch
---@param dir? string directory inside the repo (default: cwd)
---@return string? root, string? base
function M.merge_base(quiet, dir)
  local warn = function(msg)
    if not quiet then vim.notify(msg, vim.log.levels.WARN) end
  end
  local res = vim.system({ 'git', 'rev-parse', '--show-toplevel' }, { cwd = dir, text = true }):wait()
  if res.code ~= 0 then return warn 'Not in a git repo' end
  local root = vim.trim(res.stdout)
  for _, ref in ipairs { 'origin/HEAD', 'origin/main', 'main', 'origin/master', 'master' } do
    local res = vim.system({ 'git', '-C', root, 'merge-base', 'HEAD', ref }, { text = true }):wait()
    if res.code == 0 then return root, vim.trim(res.stdout) end
  end
  warn 'No main/master branch found'
end

-- git doesn't record which branch HEAD was created from; guess the branch whose merge-base with HEAD is closest
-- to HEAD (fewest commits in between). Skips HEAD's own branch, its remote copies, and branches containing HEAD.
---@param root string repo root
---@return string? base, string? branch
function M.parent_base(root)
  local run = function(args) return vim.system(vim.list_extend({ 'git', '-C', root }, args), { text = true }) end
  local out = function(job)
    local res = job:wait()
    return res.code == 0 and vim.trim(res.stdout) or nil
  end
  local head = out(run { 'rev-parse', 'HEAD' })
  if not head then return end
  local current = out(run { 'symbolic-ref', '--short', '-q', 'HEAD' })
  local refs = {}
  for ref in (out(run { 'for-each-ref', '--format=%(refname)', 'refs/heads', 'refs/remotes' }) or ''):gmatch '[^\n]+' do
    local name = ref:gsub('^refs/heads/', ''):gsub('^refs/remotes/', '')
    local own = current and (name == current or name:match('^[^/]+/(.*)$') == current)
    if not own and not name:match '/HEAD$' then refs[name] = run { 'merge-base', 'HEAD', ref } end
  end
  -- distance from each distinct merge-base to HEAD, run in parallel
  local bases, counts = {}, {}
  for name, job in pairs(refs) do
    local mb = out(job)
    if mb and mb ~= head then
      bases[name] = mb
      counts[mb] = counts[mb] or run { 'rev-list', '--count', mb .. '..HEAD' }
    end
  end
  local best, best_count
  for name, mb in pairs(bases) do
    if type(counts[mb]) ~= 'number' then counts[mb] = tonumber(out(counts[mb])) or math.huge end
    local is_main = name:match '^main$' or name:match '/main$' or name:match '^master$' or name:match '/master$'
    -- ties: prefer local branches, then main/master
    local better = not best_count or counts[mb] < best_count or (counts[mb] == best_count and (not name:find '/' and best:find '/' or is_main))
    if better then
      best, best_count = name, counts[mb]
    end
  end
  if best then return bases[best], best end
end

return M
