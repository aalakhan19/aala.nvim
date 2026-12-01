-- GitHub issue / PR references for klog files (blink source in klog_refs_blink.lua): the list is cached
-- and refreshed in the background via `gh`
local M = {}

M.repos = {
  'Koelner-Abrechnungsdienst/kad-ratenzahlung',
  'Koelner-Abrechnungsdienst/kad-patienteneinwilligung',
  'Koelner-Abrechnungsdienst/KAD-Portal',
}
M.max_age = 60 * 60 -- seconds before the cache is refreshed on opening a klog file
M.file = 'aala-times.klg' -- the only klog file that gets reference completion

function M.enabled(buf)
  return vim.fs.basename(vim.api.nvim_buf_get_name(buf or 0)) == M.file
end

local cache_file = vim.fn.stdpath 'cache' .. '/klog-refs.json'
local items = nil

local function load()
  if items then return items end
  local f = io.open(cache_file)
  items = f and vim.json.decode(f:read '*a') or {}
  if f then f:close() end
  return items
end

-- re-fetch issues and PRs of all repos in parallel, then replace the cache
function M.refresh(notify)
  local fetched, pending = {}, #M.repos * 2
  for _, repo in ipairs(M.repos) do
    for _, kind in ipairs { 'issue', 'pr' } do
      vim.system(
        { 'gh', kind, 'list', '-R', repo, '--state', 'all', '--limit', '500', '--json', 'number,title,state,createdAt,closedAt,author' },
        { text = true },
        vim.schedule_wrap(function(res)
          if res.code == 0 then
            for _, it in ipairs(vim.json.decode(res.stdout, { luanil = { object = true, array = true } })) do
              table.insert(fetched, {
                number = it.number,
                repo = repo:match '[^/]+$',
                title = it.title,
                open = it.state == 'OPEN',
                pr = kind == 'pr',
                created = (it.createdAt or ''):sub(1, 10),
                closed = (it.closedAt or ''):sub(1, 10),
                author = it.author and it.author.login or '',
              })
            end
          end
          pending = pending - 1
          if pending > 0 then return end
          if #fetched == 0 then return notify and vim.notify('klog refs: gh returned nothing', vim.log.levels.WARN) end
          local f = io.open(cache_file, 'w')
          if f then f:write(vim.json.encode(fetched)); f:close() end
          items = fetched
          if notify then vim.notify('klog refs: ' .. #fetched .. ' issues/PRs cached') end
        end)
      )
    end
  end
end

local function stale()
  local st = vim.uv.fs_stat(cache_file)
  return not st or os.time() - st.mtime.sec > M.max_age
end

M.items = load

function M.attach()
  if not M.enabled() then return end
  vim.api.nvim_buf_create_user_command(0, 'KlogRefsRefresh', function() M.refresh(true) end, {})
  if stale() then M.refresh() end
end

return M
