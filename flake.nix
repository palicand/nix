{
  description = "nix system configurations";

  nixConfig = { };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    # Keep PostgreSQL 14 available after its removal from unstable.
    nixpkgs-postgresql14.url = "github:NixOS/nixpkgs/2074cc672349f14240fb7ea90d509e0b643e9dd4";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew = {
      url = "github:zhaofengli/nix-homebrew";
      inputs.brew-src.follows = "brew-src";
    };

    # Override nix-homebrew's lagging release; update-all advances this stable pin.
    brew-src = {
      url = "github:Homebrew/brew/7.0.24";
      flake = false;
    };

    # Pre-built nix-index database for command-not-found
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Encrypted secrets management (age/GPG/KMS). Decrypts to /run/secrets at activation.
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # shortcut: Zig 0.16.0 fails with the current Darwin toolchain, restore follows when it builds.
    nixpkgs-herdr.url = "github:nixos/nixpkgs/ba8d2adb2e998022fcdf6ed47ef0e452204df369";

    # herdr — terminal multiplexer for AI coding agents. Not in nixpkgs; ships
    # its own flake. Pin to a release tag per upstream's install guidance.
    herdr = {
      url = "github:herdrdev/herdr/v0.9.5";
      inputs.nixpkgs.follows = "nixpkgs-herdr";
    };

    herdr-plugins = {
      url = "github:palicand/herdr-plugins";
      flake = false;
    };

  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      darwin,
      home-manager,
      nix-homebrew,
      nix-index-database,
      sops-nix,
      ...
    }:
    let
      inherit (darwin.lib) darwinSystem;
      inherit (builtins) listToAttrs;

      # generate a base darwin configuration with the
      # specified hostname, overlays, and any extraModules applied
      mkDarwinConfig =
        {
          system,
          nixpkgs ? inputs.nixpkgs,
          baseModules ? [
            home-manager.darwinModules.home-manager
            ./modules/darwin
          ],
          extraModules ? [ ],
        }:
        darwinSystem {
          inherit system;
          modules =
            baseModules
            ++ extraModules
            ++ [
              # Import nix-index-database for command-not-found with pre-built database
              {
                home-manager.sharedModules = [
                  nix-index-database.homeModules.nix-index
                ];
              }
            ];
          specialArgs = { inherit inputs nixpkgs; };
        };

      mkLlamaCppModelSyncCheck =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          modelSync = pkgs.callPackage ./modules/darwin/llama-cpp-model-sync.nix { };
        in
        pkgs.runCommand "llama-cpp-model-sync-test" { } ''
          ${pkgs.python3}/bin/python \
            ${./tests/llama-cpp-model-sync.py} \
            ${modelSync}/bin/llama-cpp-model-sync
          touch "$out"
        '';

      mkGitCleanupCheck =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          gitCleanup = pkgs.callPackage ./modules/home-manager/git/git-cleanup.nix { };
        in
        pkgs.runCommand "git-cleanup-test" { nativeBuildInputs = [ pkgs.git ]; } ''
          ${pkgs.bash}/bin/bash ${./tests/git-cleanup.sh} ${gitCleanup}/bin/git-cleanup
          touch "$out"
        '';

      mkGithubBootstrapCheck =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          githubBootstrap = pkgs.callPackage ./modules/home-manager/git/github-bootstrap.nix { };
        in
        pkgs.runCommand "github-bootstrap-test" { } ''
          ${pkgs.bash}/bin/bash ${./tests/github-bootstrap.sh} ${githubBootstrap}/bin/github-bootstrap
          touch "$out"
        '';

      mkLlamaCppModuleCheck =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgs.callPackage ./tests/llama-cpp-module.nix { };

    in
    {
      checks = listToAttrs (
        # darwin checks
        (map (system: {
          name = system;
          value = {
            darwin = self.darwinConfigurations.uber-mac.config.system.build.toplevel;
            llama-cpp-module = mkLlamaCppModuleCheck system;
            llama-cpp-model-sync = mkLlamaCppModelSyncCheck system;
            git-cleanup = mkGitCleanupCheck system;
            github-bootstrap = mkGithubBootstrapCheck system;
          }
          // nixpkgs.lib.optionalAttrs (system == "aarch64-darwin") {
            mac-2026 = self.darwinConfigurations.mac-2026.config.system.build.toplevel;
          };
        }) nixpkgs.lib.platforms.darwin)
        ++
          # linux checks
          (map (system: {
            name = system;
            value = { };
          }) nixpkgs.lib.platforms.linux)
      );

      # Per-repo dev shell. Activated by `.envrc` via nix-direnv.
      # Holds tooling that should NOT pollute the global user profile
      devShells.aarch64-darwin.default =
        let
          pkgs = nixpkgs.legacyPackages.aarch64-darwin;
        in
        pkgs.mkShell {
          packages = with pkgs; [
            sops
            ssh-to-age
            nixfmt
            statix
            deadnix
            nil
            (writeShellScriptBin "rotate" ''
              set -euo pipefail
              if [ "$#" -ne 2 ]; then
                echo "usage: rotate <key> <value>" >&2
                exit 1
              fi
              root=$(${pkgs.git}/bin/git rev-parse --show-toplevel)
              exec ${pkgs.sops}/bin/sops set "$root/secrets/tokens.yaml" \
                "[\"$1\"]" "$(printf '%s' "$2" | ${pkgs.jq}/bin/jq -Rs .)"
            '')
          ];
        };

      darwinConfigurations = {
        uber-mac = mkDarwinConfig {
          system = "aarch64-darwin";
          extraModules = [
            nix-homebrew.darwinModules.nix-homebrew
            {
              nix-homebrew = {
                enable = true;
                enableRosetta = false;
                user = "palicand";
                autoMigrate = true;
                mutableTaps = true;
              };
            }
            ./profiles/personal.nix
            ./modules/darwin/apps.nix
            ./hosts/uber-mac.nix
            { homebrew.prefix = "/opt/homebrew"; }
          ];
        };

        mac-2026 = mkDarwinConfig {
          system = "aarch64-darwin";
          extraModules = [
            nix-homebrew.darwinModules.nix-homebrew
            sops-nix.darwinModules.sops
            {
              nix-homebrew = {
                enable = true;
                enableRosetta = false;
                user = "palicand";
                autoMigrate = true;
                mutableTaps = true;
              };
            }
            ./profiles/personal.nix
            ./modules/darwin/apps.nix
            ./hosts/mac-2026.nix
            ./modules/darwin/sops.nix
            { homebrew.prefix = "/opt/homebrew"; }
          ];
        };
      };

      nixosConfigurations = { };

      homeConfigurations = { };
    };
}
