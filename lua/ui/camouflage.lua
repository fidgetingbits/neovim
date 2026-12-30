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
        vim.b.camouflage_enabled = not enabled
        require('camouflage.core').refresh()
      end, { desc = 'Hide or show all values in this buffer' })
    end,
  },
}
