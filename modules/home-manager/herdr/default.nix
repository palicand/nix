{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  herdr = inputs.herdr.packages.${pkgs.stdenv.hostPlatform.system}.default;
  plugins = inputs.herdr-plugins;
  buildPlugin =
    name:
    pkgs.rustPlatform.buildRustPackage {
      pname = "herdr-${name}";
      version = plugins.shortRev;
      src = plugins;
      cargoRoot = name;
      buildAndTestSubdir = name;
      cargoLock.lockFile = "${plugins}/${name}/Cargo.lock";
      postInstall = ''
        substitute ${name}/herdr-plugin.toml "$out/herdr-plugin.toml" --replace-fail "./target/release/" "./bin/"
      '';
    };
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
    for plugin in ${buildPlugin "space-groups"} ${buildPlugin "agent-notifications"}; do
      run ${herdr}/bin/herdr plugin link "$plugin" --enabled
    done
    if [ -S "$HOME/.config/herdr/herdr.sock" ]; then
      run ${herdr}/bin/herdr server reload-config
      run ${herdr}/bin/herdr plugin action invoke palicand.space-groups.refresh
    fi
  '';
}
