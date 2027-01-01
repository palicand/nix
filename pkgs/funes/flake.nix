{
  description = "Funes CLI";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    {
      packages.aarch64-darwin = rec {
        funes = nixpkgs.legacyPackages.aarch64-darwin.callPackage ./default.nix { };
        default = funes;
      };

      apps.aarch64-darwin.default = {
        type = "app";
        program = "${self.packages.aarch64-darwin.funes}/bin/funes";
      };
    };
}
