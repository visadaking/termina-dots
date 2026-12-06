{ self, nixpkgs }:
let
  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];
  forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);
in
{
  homeModules.kde-plasma-dots = import ./module.nix;
  homeModules.default = self.homeModules.kde-plasma-dots;
  formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-rfc-style);
}
