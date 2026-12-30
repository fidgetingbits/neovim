-- Show the camouflage.nvim value under the cursor until the cursor leaves it.
-- Unlike :CamouflageReveal, which works on single lines, this shows all of a
-- multi-line value.

local M = {}

local ns = vim.api.nvim_create_namespace('reveal-value')
local group = vim.api.nvim_create_augroup('RevealValue', { clear = true })

---@type { buf: integer, mark: integer, hook: integer }?
local revealed

-- Rows (0-based, inclusive) of the values on `row`, or nil if there are none. The
-- `key: |` line above a YAML block counts as part of the block.
---@return integer? first
---@return integer? last
local function value_rows(buf, row)
  local position = require('camouflage.position')
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local offsets = position.compute_line_offsets(lines)

  local first, last
  for _, var in ipairs(require('camouflage.state').get_variables(buf)) do
    local from = position.index_to_position(buf, var.start_index, lines, offsets)
    local to = position.index_to_position(buf, var.end_index, lines, offsets)
    if from and to then
      local top, bottom = from.row, to.row
      if to.col == 0 and bottom > top then
        bottom = bottom - 1
      end
      local above = lines[top]
      if above and var.is_multiline and above:find('[|>][%d+-]*%s*$') then
        top = top - 1
      end
      if top <= row and row <= bottom then
        first, last = math.min(first or top, top), math.max(last or bottom, bottom)
      end
    end
  end
  return first, last
end

-- Where the revealed value is now, which edits can change
local function revealed_rows()
  local mark = vim.api.nvim_buf_get_extmark_by_id(revealed.buf, ns, revealed.mark, {})
  if mark[1] then
    return value_rows(revealed.buf, mark[1])
  end
end

-- Remove the masks from the revealed value, including the temporary ones that
-- camouflage puts on lines while they are being edited
local function clear_masks()
  local first, last = revealed_rows()
  if first then
    for _, namespace in ipairs({
      require('camouflage.state').namespace,
      require('camouflage.guard').namespace,
    }) do
      vim.api.nvim_buf_clear_namespace(revealed.buf, namespace, first, last + 1)
    end
  end
end

function M.hide()
  if not revealed then
    return
  end
  local buf = revealed.buf
  require('camouflage').off('after_decorate', revealed.hook)
  vim.api.nvim_clear_autocmds({ group = group })
  revealed = nil
  if vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    require('camouflage.core').apply_decorations(buf)
  end
end

function M.toggle()
  if revealed then
    M.hide()
    return
  end
  -- Presentation mode refuses to show anything, and says so itself
  if require('camouflage.present').block_reveal() then
    return
  end

  local buf = vim.api.nvim_get_current_buf()
  local first = value_rows(buf, vim.api.nvim_win_get_cursor(0)[1] - 1)
  if not first then
    vim.notify('No hidden value on this line', vim.log.levels.WARN)
    return
  end

  revealed = {
    buf = buf,
    mark = vim.api.nvim_buf_set_extmark(buf, ns, first, 0, {}),
    hook = require('camouflage').on('after_decorate', function(decorated)
      if revealed and decorated == revealed.buf then
        if require('camouflage.present').is_active() then
          vim.schedule(M.hide)
        else
          clear_masks()
        end
      end
    end),
  }
  clear_masks()

  local this = revealed
  vim.api.nvim_buf_attach(buf, false, {
    on_lines = function()
      if revealed ~= this then
        return true
      end
      clear_masks()
    end,
  })
  vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
    group = group,
    buffer = buf,
    callback = function()
      local row = vim.api.nvim_win_get_cursor(0)[1] - 1
      local top, bottom = revealed_rows()
      if not top or row < top or row > bottom then
        M.hide()
      end
    end,
  })
  vim.api.nvim_create_autocmd({ 'BufLeave', 'WinLeave' }, {
    group = group,
    buffer = buf,
    callback = M.hide,
  })
end

return M
