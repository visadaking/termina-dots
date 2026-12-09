# termina dotfiles 

my dotfiles, otherwise idk what else to say go read.

## install

```bash
git clone https://github.com/visadaking/termina-dots.git termina-dots
cd termina-dots
./install.sh
```

## nix / hm and flakes

the flake is a thin wrapper around the `nix/` folder:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    termina-dots.url = "github:visadaking/termina-dots";
  };

  outputs = { nixpkgs, home-manager, termina-dots, ... }: {
    homeConfigurations."user@host" = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      modules = [
        termina-dots.homeModules.kde-plasma-dots
        {
          terminaDots.kdePlasma = {
            enable = true;
          };
        }
      ];
    };
  };
}
```
