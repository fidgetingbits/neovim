return {
  {
    'codediff.nvim',
    cmd = {
      'CodeDiff',
    },
    -- keys = { { '<leader>d', '<cmd>CodeDiff<CR>', mode = { 'n' }, desc = 'Undo Tree' } },

    after = function(_)
      require('codediff').setup({})
    end,
  },
}
