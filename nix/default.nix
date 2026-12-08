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
  packages = forAllSystems (system: {
    simp1e-cursors = nixpkgs.legacyPackages.${system}.callPackage ../pkgs/simp1e-cursors.nix { };
    termina-gtk-theme = nixpkgs.legacyPackages.${system}.callPackage ../pkgs/termina-gtk-theme.nix { };
  });
  formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-rfc-style);
}
