return {
  {
    'incline.nvim',
    event = 'DeferredUIEnter',
    after = function(plugin)
      require('incline').setup({})
    end,
  },
}
