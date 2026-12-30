return {
  {
    'camouflage',
    lazy = false, -- sops opens its file as soon as neovim starts
    after = function(_)
      require('camouflage').setup({
        -- Only for sops edits (see sops-buffers.lua) and projects that have a
        -- .camouflage.yaml with `enabled: true`
        enabled = false,
        mask_length = 8, -- Don't show how long values are
        -- Only read from .camouflage.yaml if neovim was started in that project, so
        -- patterns for other file types belong here
        custom_patterns = {
          { file_pattern = '*.nix', pattern = '"([^"]+)"', value_capture = 1 },
        },
        checks = {
          expiry = { enabled = false },
          pwned = { enabled = false }, -- Sends part of a hash of the value to a website
          weak_secret = { enabled = false },
        },
      })
      require('sops-buffers').setup()

      vim.api.nvim_create_user_command('CamouflageToggleBuffer', function()
        local enabled = require('camouflage.config').is_enabled_for_buffer(0)
        -- Presentation mode refuses to show anything, and says so itself
        if enabled and require('camouflage.present').block_reveal() then
          return
        end
        vim.b.camouflage_enabled = not enabled
        require('camouflage.core').refresh()
      end, { desc = 'Hide or show all values in this buffer' })

      local l = '<leader>H'
      vim.keymap.set('n', l .. 'l', vim.cmd.CamouflageReveal, { desc = 'Show/hide values on line' })
      vim.keymap.set(
        'n',
        l .. 'f',
        vim.cmd.CamouflageToggleBuffer,
        { desc = 'Show/hide values in file' }
      )
      vim.keymap.set('n', l .. 'p', function()
        vim.cmd.CamouflagePresent({ bang = require('camouflage.present').is_active() })
      end, { desc = 'Hide values everywhere (presentation mode)' })
    end,
  },
}
