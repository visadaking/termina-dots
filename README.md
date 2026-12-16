# termina dotfiles 

my dotfiles, otherwise idk what else to say go read.

## install

```bash
git clone https://github.com/visadaking/termina-dots.git termina-dots
cd termina-dots
./install.sh
```

`install.sh` sets everything up and backs up anything it replaces as `.bak.<timestamp>`.

### bazzite

works on bazzite. no dnf, uses flatpak/brew and what's already on the image. it moves old app configs into the flatpak paths and falls back if a kde addon is missing.

if you opened a flatpak app before running it, copy your old config over manually.

## nix / hm and flakes

the flake just gives you a home-manager module. on bazzite use standalone home-manager and don't restore old `/nix/store` symlinks. it handles app configs and plasma themes, while `install.sh` does the kde session stuff.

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
          home.username = "visa";
          # Bazzite's real home path is /var/home/visa (/home/visa is a symlink)
          home.homeDirectory = "/var/home/visa";
          home.stateVersion = "24.11";
          terminaDots.kdePlasma = {
            enable = true;
          };
        }
      ];
    };
  };
}
```

On Bazzite with standalone Home Manager, a config like this enables the Flatpak paths/exec and avoids installing duplicate system packages:

```nix
terminaDots.kdePlasma = {
  enable = true;
  systemMonitor.installPackage = false; # Bazzite image already has it
  qbittorrent = {
    enable = true;
    flatpak = true;
  };
  vesktop = {
    enable = true;
    flatpak = true;
    desktopEntry = {
      enable = true;
      exec = "flatpak run dev.vencord.Vesktop %U";
      # icon defaults to the theme icon name "vesktop"
    };
  };
};
```

Apply it with standalone Home Manager, e.g.:

```bash
nix run home-manager/master -- switch --flake ~/.config/home-manager#user@host
```

The `install.sh` route and the Home Manager module can both be used, but pick one as the owner of the config files to avoid fighting over symlinks. On Bazzite, run `install.sh` for the KDE session configs and Flatpak migrations; use the Home Manager module for the Nix-managed configs/themes if you want both.
