{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  herdr = inputs.herdr.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  home.packages = [
    herdr
    pkgs.terminal-notifier
  ];

  xdg.configFile = {
    # Herdr writes theme, sound and notification preferences back to this file.
    "herdr/config.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.nixpkgs/modules/home-manager/herdr/config.toml";
    "herdr/plugins/config/palicand.space-groups/config.toml".source = ./space-groups.toml;
  };

  home.activation.herdrPlugins = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    for name in space-groups agent-notifications; do
      plugin="$HOME/projects/herdr-plugins/$name"
      if [ ! -f "$plugin/herdr-plugin.toml" ]; then
        echo "Skipping Herdr plugin: missing $plugin" >&2
        continue
      fi
      # Herdr skips local builds, and rustup finds the toolchain from the working directory.
      (
        cd "$plugin"
        run env PATH="${pkgs.rustup}/bin:/usr/bin:$PATH" cargo build --release --locked --target-dir target
      )
      run ${herdr}/bin/herdr plugin link "$plugin" --enabled
    done
    if [ -S "$HOME/.config/herdr/herdr.sock" ]; then
      run ${herdr}/bin/herdr server reload-config
      if [ -f "$HOME/projects/herdr-plugins/space-groups/herdr-plugin.toml" ]; then
        run ${herdr}/bin/herdr plugin action invoke palicand.space-groups.refresh
      fi
    fi
  '';
}
