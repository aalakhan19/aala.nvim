-- Typst / thesis: preview, tinymist, LanguageTool and one-sentence-per-line splitting

local function find_main(path)
  return vim.fs.find('main.typ', { path = path, upward = true })[1]
end

require('typst-preview').setup {
  dependencies_bin = { ['tinymist'] = 'tinymist' },
  open_cmd = 'open -a Firefox %s',
  -- always preview the whole thesis, even when started from a chapter file
  get_main_file = function(path) return find_main(path) or path end,
  get_root = function(path) return vim.fs.dirname(find_main(path) or path) end,
}

-- remember which main file includes each file, so chapters get the bibliography
vim.lsp.config('tinymist', { settings = { projectResolution = 'lockDatabase', formatterMode = 'typstyle' } })
-- auto-pin main.typ so chapter files compile in the context of the whole thesis
local hover_scratch
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= 'tinymist' then return end
    local main = find_main(vim.api.nvim_buf_get_name(args.buf))
    if main then
      client:exec_cmd { title = 'pin', command = 'tinymist.pinMain', arguments = { main } }
    end
    if args.buf == hover_scratch then return end
    -- K: tinymist has no hover for `@key:etal` (our show rule) or citations in comments,
    -- so hover a bare `@key` in a hidden scratch buffer instead (resolved against the pinned main.typ)
    local function show(result)
      local lines = result and result.contents and vim.lsp.util.convert_input_to_markdown_lines(result.contents) or {}
      if #lines == 0 then return false end
      vim.lsp.util.open_floating_preview(lines, 'markdown')
      return true
    end
    vim.keymap.set('n', 'K', function()
      local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
      client:request('textDocument/hover', params, function(_, result)
        if show(result) then return end
        local key = vim.fn.expand('<cWORD>'):match '@([%w_%-%.]+)'
        if not key or not main then return vim.notify 'No information available' end
        if not (hover_scratch and vim.api.nvim_buf_is_valid(hover_scratch)) then
          hover_scratch = vim.api.nvim_create_buf(false, true)
          vim.api.nvim_buf_set_name(hover_scratch, vim.fs.dirname(main) .. '/.hover-scratch.typ')
        end
        vim.api.nvim_buf_set_lines(hover_scratch, 0, -1, false, { '@' .. key })
        vim.lsp.buf_attach_client(hover_scratch, client.id)
        local scratch_params = { textDocument = { uri = vim.uri_from_bufnr(hover_scratch) }, position = { line = 0, character = 1 } }
        -- tinymist needs a moment after the scratch buffer is first opened
        local function try(attempts)
          client:request('textDocument/hover', scratch_params, function(_, res)
            if show(res) then return end
            if attempts > 1 then return vim.defer_fn(function() try(attempts - 1) end, 200) end
            vim.notify 'No information available'
          end, hover_scratch)
        end
        try(10)
      end, args.buf)
    end, { buffer = args.buf, desc = 'Hover (citation fallback)' })
  end,
})

-- grammar/spell check (LanguageTool) for the thesis text
vim.lsp.config('ltex_plus', {
  -- nightly build: stable 18.7.0 mis-parses a sentence ending in a Typst @key citation
  cmd = { vim.fn.expand '~/.local/share/nvim/ltex-ls-plus-nightly/ltex-ls-plus-19.0.0-alpha.54+2026-11-03.ge2a43c10/bin/ltex-ls-plus' },
  -- only attach to thesis chapter files
  root_dir = function(bufnr, on_dir)
    local name = vim.api.nvim_buf_get_name(bufnr)
    if name:match '/chapters/[^/]+%.typ$' then on_dir(vim.fs.dirname(name)) end
  end,
  settings = {
    ltex = {
      language = 'de-DE',
      dictionary = { ['de-DE'] = { 'ECS', 'Entity', 'Component', 'Systems', 'citation', '(citatio' } },
    },
  },
})

-- one sentence per line (typst prose); typstyle keeps existing line breaks
local abbrevs = {
  'z.B', 'z. B', 'd.h', 'd. h', 'u.a', 'u. a', 'bzw', 'ca', 'vgl', 'Abb', 'Tab', 'Kap', 'Nr', 'al', 'usw', 'etc', 'bspw', 'ggf', 'inkl', 'evtl',
  's.o', 's. o', 'o.ä', 'Dr', 'Prof',
}
local function split_prose(line)
  local pieces = {}
  local indent = line:match '^%s*'
  local start = 1
  local pos = 1
  while true do
    local s, e = line:find('[.!?]%s+', pos)
    if not s then break end
    local nxt = line:sub(e + 1, e + 1)
    local before = line:sub(start, s - 1):match '[%w%.äöüÄÖÜ ]*$' or ''
    local abbr = (before:match '^%a$' or before:match '[%s%.]%a$') and line:sub(s, s) == '.'
    for _, a in ipairs(abbrevs) do
      if before:sub(-#a) == a and line:sub(s, s) == '.' then abbr = true end
    end
    if nxt:match '[A-ZÄÖÜ@#*_]' and not abbr then
      table.insert(pieces, (start == 1 and '' or indent) .. line:sub(start, s))
      start = e + 1
    end
    pos = e + 1
  end
  table.insert(pieces, (start == 1 and '' or indent) .. line:sub(start))
  return pieces
end
-- find the start of a comment (// or /*) in a line, ignoring URLs like https://
local function comment_start(line)
  local init = 1
  while true do
    local s = line:find('/[/*]', init)
    if not s then return nil end
    if line:sub(s - 1, s - 1) ~= ':' then return s end
    init = s + 2
  end
end
local function split_sentences(l1, l2)
  local out = {}
  local in_block = false
  for _, line in ipairs(vim.api.nvim_buf_get_lines(0, l1 - 1, l2, false)) do
    if in_block then
      if line:find('*/', 1, true) then in_block = false end
      table.insert(out, line)
    elseif line:match '^%s*[=#]' or line:match '^%s*$' then
      table.insert(out, line)
    else
      local cs = comment_start(line)
      local prose, rest = line, ''
      if cs then
        prose, rest = line:sub(1, cs - 1), line:sub(cs)
        if rest:sub(2, 2) == '*' and not rest:find('*/', 3, true) then in_block = true end
      end
      local pieces = split_prose(prose)
      pieces[#pieces] = pieces[#pieces] .. rest
      vim.list_extend(out, pieces)
    end
  end
  vim.api.nvim_buf_set_lines(0, l1 - 1, l2, false, out)
end
vim.api.nvim_create_user_command('SplitSentences', function(o) split_sentences(o.line1, o.line2) end, { range = '%' })
vim.keymap.set('n', '<leader>s', ':%SplitSentences<CR>', { desc = 'Split sentences (buffer)' })
vim.keymap.set('v', '<leader>s', ':SplitSentences<CR>', { desc = 'Split sentences (selection)' })
