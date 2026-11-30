-- logged time per day / week / month of the klog record under the cursor, for the statusline
local M = {}

local cache = {} -- buf -> { tick, totals = { ['YYYY-MM-DD'] = minutes }, starts = { { lnum, date } } }

local function clock(h, m, ampm, shift)
  h, m = tonumber(h), tonumber(m)
  if ampm == 'pm' and h < 12 then h = h + 12 end
  if ampm == 'am' and h == 12 then h = 0 end
  return h * 60 + m + shift
end

-- minutes of one entry line (without indentation); open ranges and plain notes count as 0
local function entry_minutes(s)
  local sp, sh, sm, sa, ss, ep, eh, em, ea, es =
    s:match '^(<?)(%d%d?):(%d%d)([ap]?m?)(>?)%s*%-%s*(<?)(%d%d?):(%d%d)([ap]?m?)(>?)'
  if sh then
    local start = clock(sh, sm, sa, (sp == '<' and -1440 or 0) + (ss == '>' and 1440 or 0))
    local stop = clock(eh, em, ea, (ep == '<' and -1440 or 0) + (es == '>' and 1440 or 0))
    return math.max(stop - start, 0)
  end
  local sign, h, m = s:match '^([+-]?)(%d+)h(%d+)m'
  if not h then sign, h = s:match '^([+-]?)(%d+)h' end
  if not h then sign, m = s:match '^([+-]?)(%d+)m' end
  if not (h or m) then return 0 end
  local min = (tonumber(h) or 0) * 60 + (tonumber(m) or 0)
  return sign == '-' and -min or min
end

local function parse(buf)
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local c = cache[buf]
  if c and c.tick == tick then return c end
  c = { tick = tick, totals = {}, starts = {} }
  local date, indent
  for lnum, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local y, m, d = line:match '^(%d%d%d%d)[-/](%d%d)[-/](%d%d)'
    if y then
      date, indent = y .. '-' .. m .. '-' .. d, nil
      c.totals[date] = c.totals[date] or 0
      table.insert(c.starts, { lnum, date })
    elseif date then
      -- entries share the record's first indentation; deeper lines are summary continuations
      local ws, rest = line:match '^(%s+)(%S.*)$'
      if ws then
        indent = indent or ws
        if ws == indent then c.totals[date] = c.totals[date] + entry_minutes(rest) end
      end
    end
  end
  cache[buf] = c
  return c
end

local function fmt(min)
  local sign, h, m = min < 0 and '-' or '', math.floor(math.abs(min) / 60), math.abs(min) % 60
  if h > 0 and m > 0 then return sign .. h .. 'h' .. m .. 'm' end
  if h > 0 then return sign .. h .. 'h' end
  return sign .. m .. 'm'
end

function M.status(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local c = parse(buf)
  local cursor, date = vim.fn.line '.', nil
  for _, s in ipairs(c.starts) do
    if s[1] > cursor then break end
    date = s[2]
  end
  if not date then return '' end

  local y, m, d = date:match '(%d+)-(%d+)-(%d+)'
  local t = os.time { year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }
  local wday = (os.date('*t', t).wday + 5) % 7 -- days since Monday
  local monday = os.date('%Y-%m-%d', t - wday * 86400)
  local sunday = os.date('%Y-%m-%d', t + (6 - wday) * 86400)
  local week, month = 0, 0
  for k, min in pairs(c.totals) do
    if k >= monday and k <= sunday then week = week + min end
    if k:sub(1, 7) == date:sub(1, 7) then month = month + min end
  end
  return ('%s %s · KW%s %s · %s %s'):format(
    os.date('%d.%m.', t), fmt(c.totals[date]), os.date('%V', t), fmt(week), os.date('%b', t), fmt(month))
end

vim.api.nvim_create_autocmd('BufWipeout', { callback = function(ev) cache[ev.buf] = nil end })

return M
