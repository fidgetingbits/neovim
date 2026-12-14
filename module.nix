# This module extends defaults that are part of the introdus shared wrapper.
# See https://codeberg.org/fidgetingbits/introdus/src/branch/aa/wrappers/neovim
# for the shared settings
inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # FIXME: Make this work...
  # configSource = lib.introdus.neovim.configSource ./.;
  configSource = lib.fileset.toSource {
    root = ./.;
    fileset =
      map (p: lib.optional (lib.pathExists p) p) [
        ./init.lua
        ./lua
        ./after
        ./plugin
        ./snippets
      ]
      |> lib.flatten
      |> lib.fileset.unions;
  };
in
{
  imports = [
    inputs.introdus.wrapperModules.neovim
  ];

  config = {
    settings = {
      # NOTE: The introdus wrapper loads its own lua config (settings.baseConfig)
      # before our init.lua, so we only point at our own config here.
      # When not in using hot reloading, this flakes /nix/store folder is the
      # config extending introdus
      wrappedConfig = "${configSource}";
    };

    nvim-lib.pluginInputs = [
      inputs
      inputs.introdus
    ];

    # NOTE: Specs are enabled by default
    specs = {

      # LAM tooling
      ai = {
        after = [ "ui" ];
        enable = config.settings.devMode;
        lazy = true;
        data = lib.attrValues {
          inherit (pkgs.vimPlugins)
            codecompanion-spinner-nvim
            codecompanion-history-nvim
            minuet-ai-nvim # Agent-assisted auto-complete
            ;
        };
      };

      # Extending existing spec from introdus
      ui = {
        data =
          let
            # Remove the broken help tags hook
            fixedNeovIme = config.nvim-lib.neovimPlugins.neov-ime.overrideAttrs (oldAttrs: {
              preFixup = ''
                rm -rf $out/doc
              '';
            });
          in
          lib.attrValues {
            inherit (pkgs.vimPlugins)
              marks-nvim
              nvim-highlight-colors
              scope-nvim # Per tabpage-scoped buffers
              colorful-winsep-nvim # More obvious panes
              incline-nvim
              ;
            inherit (config.nvim-lib.neovimPlugins)
              ansi
              modes
              haunt
              screenkey
              ;
          }
          ++ [ fixedNeovIme ]
          ++ lib.optionals config.settings.devMode (
            lib.attrValues {
              inherit (config.nvim-lib.neovimPlugins)
                lua-console
                ;
            }
          )
          ++ lib.optionals config.settings.terminalMode (
            lib.attrValues {
              inherit (pkgs.vimPlugins)
                toggleterm-nvim
                ;
            }
          );
      };
      editing = {
        data = lib.attrValues { inherit (pkgs.vimPlugins) nvim-early-retirement codediff-nvim; };
      };
      theme = {
        data = lib.attrValues {
          inherit (pkgs.vimPlugins)
            kanagawa-nvim
            catppuccin-nvim
            miasma-nvim
            lush-nvim
            ;
        };
      };
    };
  };
}
