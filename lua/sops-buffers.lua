-- Make camouflage.nvim hide everything in files opened by `sops edit`.
--
-- sops decrypts to <tmpdir>/<random digits>/<original file name>, so a
-- .camouflage.yaml next to the encrypted file is never found for them. They also
-- need stricter parsing: camouflage's own parsers only hide the values they
-- recognise, so a file that's half way through an edit can show up in plain text.
-- Here anything not recognised as a key, comment or bracket is hidden.

local M = {}

---@param path string
---@return boolean
function M.is_sops_path(path)
  path = vim.fs.normalize(path)
  local tmpdir = vim.fs.normalize(vim.env.TMPDIR or '/tmp')
  local in_tmp = vim.startswith(path, '/tmp/') or vim.startswith(path, tmpdir .. '/')
  return in_tmp and path:match('/%d+/[^/]+$') ~= nil
end

---@param path string
local function format_of(path)
  local ext = path:match('%.([^./]+)$')
  if ext == 'yaml' or ext == 'yml' or ext == 'json' then
    return 'yaml' -- Close enough to YAML for finding keys
  elseif ext == 'env' or ext == 'ini' then
    return 'env'
  end
  return 'unknown'
end

-- Does `text`, which follows an opening `quote`, contain the closing one?
local function closes(text, quote)
  if quote == '"' then
    text = text:gsub('\\.', '')
  elseif quote == "'" then
    text = text:gsub("''", '')
  end
  return text:find(quote, 1, true) ~= nil
end

-- Returns the position after "key:" when there is a key at `pos`
local function yaml_key(line, pos)
  local after = line:match('^"[^"]*"%s*:()', pos) or line:match("^'[^']*'%s*:()", pos)
  if after then
    return after
  end
  after = line:match('^[%w_][%w_./@ -]-:()', pos)
  if after and (after > #line or line:find('^%s', after)) then
    return after
  end
end

-- Returns the position after "key=" when there is a key at `pos`
local function env_key(line, pos)
  return line:match('^export%s+[%w_.-]+%s*=()', pos) or line:match('^[%w_.-]+%s*=()', pos)
end

--- Find the parts of a file to hide
---@param lines string[]
---@param format 'yaml'|'env'|'unknown'
---@return { row: integer, from: integer, to: integer, id: integer }[] masks 0-based, end-exclusive
---@return table<integer, integer> ids
function M.scan(lines, format)
  local masks, ids = {}, {}
  local find_key = format == 'env' and env_key or yaml_key
  local comment = format == 'env' and '^%s*[#;]+%s*()' or '^%s*#+%s*()'
  local id ---@type integer?
  local quote ---@type string? Set inside a multi-line quoted value
  local block ---@type integer? Set inside a block scalar, to its parent's column

  for row, line in ipairs(lines) do
    local start = line:find('%S')
    local function mask(from)
      if from <= #line then
        table.insert(masks, { row = row - 1, from = from - 1, to = #line, id = id })
      end
    end

    if block and start and start <= block then
      block = nil
    end

    if format == 'unknown' then
      id = 1
      mask(1)
    elseif quote then
      mask(start or 1)
      if closes(line, quote) then
        quote = nil
      end
    elseif block then
      mask(start or 1)
    elseif not start then
      id = nil
    elseif line:find(comment) then
      -- Comments stay readable, except for commented out values
      id = row
      local pos = line:match(comment)
      local item = line:match('^%-%s+()', pos)
      local after = find_key(line, item or pos)
      if after then
        mask(line:find('%S', after) or #line + 1)
      elseif item or not line:find('%s', pos) then
        mask(item or pos)
      end
      ids[row] = id
      id = nil
    elseif
      line:find('^%-%-%-%s*$')
      or line:find('^%.%.%.%s*$')
      or (format == 'env' and line:find('^%s*%[[^%]]*%]%s*$'))
    then
      id = nil
    else
      local pos, column = start, start
      if format == 'yaml' then
        local item = line:match('^%-%s+()', pos) or line:match('^%-()$', pos)
        while item do
          id, column, pos = row, pos, item
          item = line:match('^%-%s+()', pos) or line:match('^%-()$', pos)
        end
      end
      local after = find_key(line, pos)
      if after then
        id, column, pos = row, pos, line:find('%S', after) or #line + 1
      end
      id = id or row

      -- Skip over YAML tags and anchors to see what kind of value follows
      local value = line:sub(pos)
      if format == 'yaml' then
        while value:find('^[&!]%S*%s+%S') do
          value = value:gsub('^[&!]%S*%s+', '')
        end
      end

      if format == 'yaml' and value:find('^[|>][%d+-]*%s*$') then
        block = column
      elseif not (format == 'yaml' and value:find('^[%[%]{},%s]*$')) then
        mask(pos)
        local open = value:match('^"""') or value:match('^["\'`]')
        if open and not closes(value:sub(#open + 1), open) then
          quote = open
        end
      end
    end
    ids[row] = ids[row] or id
  end
  return masks, ids
end

--- Parse a decrypted file into the variables camouflage.nvim works with
---@param content string
---@param path string
---@return ParsedVariable[]
function M.parse(content, path)
  local lines = vim.split(content, '\n', { plain = true })
  local offsets, offset = {}, 0
  for i, line in ipairs(lines) do
    offsets[i] = offset
    offset = offset + #line + 1
  end

  -- Consecutive masks with the same id are one multi-line value
  local variables, previous = {}, nil
  for _, m in ipairs(M.scan(lines, format_of(path))) do
    local from, to = offsets[m.row + 1] + m.from, offsets[m.row + 1] + m.to
    local variable = variables[#variables]
    if previous == m.id then
      variable.end_index = to
      variable.is_multiline = true
    else
      local key = lines[m.id]:match('^[%s#;-]*(.-)%s*[:=]') or ''
      table.insert(variables, {
        key = key:gsub('^["\'](.*)["\']$', '%1'),
        start_index = from,
        end_index = to,
        line_number = m.row,
        is_nested = false,
        is_commented = false,
      })
      previous = m.id
    end
  end

  for _, variable in ipairs(variables) do
    local value = content:sub(variable.start_index + 1, variable.end_index)
    -- Leave the quotes out so that :CamouflageYank doesn't copy them
    local quote, inner = value:match('^(["\'])(.*)%1,?$')
    if quote and not variable.is_multiline and not closes(inner, quote) then
      variable.start_index = variable.start_index + 1
      variable.end_index = variable.start_index + #inner
      value = inner
    end
    variable.value = value
  end
  return variables
end

-- Hand sops files to M.parse, and any others to the parser that was there before
local function wrap_parsers()
  for _, entry in ipairs(require('camouflage.parsers').list()) do
    local parse = entry.parser.parse
    require('camouflage').register_parser(vim.tbl_extend('force', entry, {
      parser = {
        parse = function(content, buf, path)
          if path and M.is_sops_path(path) then
            return M.parse(content, path)
          end
          return parse(content, buf, path)
        end,
      },
    }))
  end
end

---@param buf integer
local function before_read(buf)
  -- Keep plaintext out of files that outlive the edit
  vim.bo[buf].undofile = false
  vim.bo[buf].swapfile = false
  -- Checked by blink.cmp and minuet
  vim.b[buf].completion = false
  vim.b[buf].camouflage_enabled = true
  -- Messages can quote the text they are about
  vim.diagnostic.enable(false, { bufnr = buf })

  -- camouflage only looks at file names that it has a parser for
  local path = vim.api.nvim_buf_get_name(buf)
  if not require('camouflage.parsers').is_supported(path) then
    local name = vim.fs.basename(path)
    require('camouflage').register_parser({
      name = 'sops ' .. name,
      file_patterns = { vim.fn.escape(name, '*?[]{}\\') },
      parse = function(content, _, file)
        return M.is_sops_path(file) and M.parse(content, file) or {}
      end,
    })
  end
end

---@param buf integer
local function after_read(buf)
  local group = vim.api.nvim_create_augroup('SopsBuffer' .. buf, { clear = true })
  local function on(events, callback)
    vim.api.nvim_create_autocmd(events, { group = group, buffer = buf, callback = callback })
  end

  -- camouflage waits before it looks at changes again, which shows new text for a
  -- moment. on_lines runs before the change is drawn.
  vim.api.nvim_buf_attach(buf, false, {
    on_lines = function()
      require('camouflage.core').apply_decorations(buf)
    end,
  })
  -- By default a closed fold shows its first line as is
  on({ 'BufWinEnter', 'WinEnter' }, function()
    vim.wo[0][0].foldtext = "'+-- ' .. (v:foldend - v:foldstart + 1) .. ' lines '"
  end)
  -- The :s preview window shows matching lines as is
  local inccommand
  on('CmdlineEnter', function()
    inccommand = vim.o.inccommand
    vim.o.inccommand = ''
  end)
  on('CmdlineLeave', function()
    vim.o.inccommand = inccommand or vim.o.inccommand
  end)
end

--- Call after require('camouflage').setup()
function M.setup()
  wrap_parsers()

  local group = vim.api.nvim_create_augroup('SopsBuffers', { clear = true })
  for event, callback in pairs({
    BufReadPre = before_read,
    BufReadPost = after_read,
  }) do
    vim.api.nvim_create_autocmd(event, {
      group = group,
      callback = function(args)
        if M.is_sops_path(vim.api.nvim_buf_get_name(args.buf)) then
          callback(args.buf)
        end
      end,
    })
  end
end

return M
