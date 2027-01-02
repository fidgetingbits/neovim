return {
  {
    'haunt',
    event = 'DeferredUIEnter',
    after = function(plugin)
      require('haunt').setup({ })
    local haunt = require("haunt.api")
    local haunt_picker = require("haunt.picker")
    local l = "<leader>h"

    -- annotations
    vim.keymap.set("n", l .. "a", haunt.annotate, { desc = "Annotate" })
    vim.keymap.set("n", l .. "t", haunt.toggle_annotation, { desc = "Toggle annotation" })
    vim.keymap.set("n", l .. "T", haunt.toggle_all_lines , { desc = "Toggle all annotations" })
    vim.keymap.set("n", l .. "d", haunt.delete , { desc = "Delete bookmark" })
    vim.keymap.set("n", l .. "C", haunt.clear_all , { desc = "Delete all bookmarks" })

    -- move
    vim.keymap.set("n", l .. "p", haunt.prev , { desc = "Previous bookmark" })
    vim.keymap.set("n", l .. "n", haunt.next , { desc = "Next bookmark" })

    -- picker
    vim.keymap.set("n", l .. "l", haunt_picker.show , { desc = "Show Picker" })

    -- quickfix 
    vim.keymap.set("n", l .. "q", function()
      haunt.to_quickfix({ current_buffer = true })
    end, { desc = "Send Hauntings to QF List (buffer)" })
    vim.keymap.set("n", l .. "Q", haunt.to_quickfix , { desc = "Send Hauntings to QF List (all)" })

    -- yank
    vim.keymap.set("n", l .. "y", function()
      haunt.yank_locations({current_buffer = true})
    end, { desc = "Send Hauntings to Clipboard (buffer)" })
    vim.keymap.set("n", l .. "Y", haunt.yank_locations , { desc = "Send Hauntings to Clipboard (all)" })

  end,
  },
}
