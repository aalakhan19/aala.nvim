-- blink.cmp source: typing `#` in a klog file offers "#82 kad-ratenzahlung" for the cached issues/PRs
local Source = {}

-- full title plus when it was opened / closed and by whom
local function doc(it)
  local lines = { it.title, '' }
  local meta = { 'erstellt ' .. (it.created or '?') }
  if it.closed and it.closed ~= '' then table.insert(meta, (it.pr and 'geschlossen/gemergt ' or 'geschlossen ') .. it.closed) end
  if it.author and it.author ~= '' then table.insert(meta, 'von ' .. it.author) end
  table.insert(lines, table.concat(meta, ' · '))
  return table.concat(lines, '\n')
end

function Source.new() return setmetatable({}, { __index = Source }) end

function Source:enabled() return require('klog_refs').enabled() end

function Source:get_trigger_characters() return { '#' } end

function Source:get_completions(ctx, callback)
  local col = ctx.cursor[2]
  local start = ctx.line:sub(1, col):find '#[^#]*$'
  if not start or (start > 1 and not ctx.line:sub(start - 1, start - 1):match '%s') then
    return callback { items = {}, is_incomplete_forward = false, is_incomplete_backward = false }
  end
  local range = {
    start = { line = ctx.cursor[1] - 1, character = start - 1 },
    ['end'] = { line = ctx.cursor[1] - 1, character = col },
  }
  local items = {}
  for _, it in ipairs(require('klog_refs').items()) do
    local ref = ('#%d %s'):format(it.number, it.repo)
    table.insert(items, {
      label = ('#%d %s'):format(it.number, it.title),
      kind = vim.lsp.protocol.CompletionItemKind.Reference,
      filterText = ref .. ' ' .. it.title,
      -- newest activity (closed, else created) first
      sortText = ('%08d%07d'):format(
        99999999 - (tonumber((((it.closed ~= '' and it.closed or it.created) or ''):gsub('-', ''))) or 0),
        9999999 - it.number
      ),
      labelDetails = { description = ('%s %s%s'):format(it.repo, it.pr and 'PR' or 'Issue', it.open and '' or ' ✓') },
      documentation = { kind = 'plaintext', value = doc(it) },
      textEdit = { newText = ref, range = range },
    })
  end
  callback { items = items, is_incomplete_forward = false, is_incomplete_backward = false }
end

return Source
