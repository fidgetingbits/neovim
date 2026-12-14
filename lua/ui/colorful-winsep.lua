return {
  {
    'colorful-winsep.nvim',
    event = 'DeferredUIEnter',
    after = function(plugin)
      require('colorful-winsep').setup({})
    end,
  },
}
