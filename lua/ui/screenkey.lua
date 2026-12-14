return {
  'screenkey',
  event = 'VimEnter',
  after = function(plugin)
    require('screenkey').setup({
      display_infront = { 'Telescope' },
    })
  end,
}
