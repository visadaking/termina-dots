# termina dotfiles 

my dotfiles, otherwise idk what else to say go read.

## in here

- **terminal / shell / CLI**
  - `config/kitty/kitty.conf` + `config/kitty/themes/noctalia.conf`
  - `config/ghostty/config`
  - `config/starship/starship.toml`
  - `config/fastfetch/config.jsonc`
  - `config/btop/btop.conf` + `config/btop/tokyo-night.theme`
- **desktop/app theming bits**
  - `config/gtk-3.0/settings.ini`, `config/gtk-4.0/settings.ini`
  - `config/plasma-systemmonitor/`
  - `plasma/color-schemes/`
  - `plasma/desktoptheme/termina/` (Breeze with the task indicator under app icons, flat notification header, adaptive panel)
  - `wallpapers/`
  - `assets/live-wallpapers/`
  - `assets/feishin/`
  - `assets/telegram/`
  - `assets/sable/`
- **apps/games**
  - `config/MangoHud/MangoHud.conf`
  - `config/qBittorrent/`
  - `config/vesktop/`
  - `config/applications/vesktop.desktop`
- **browsers**
  - `config/brave/policies/termina.json`
  - `config/librewolf/user.js`
  - `config/librewolf/policies.json`

## install

```bash
git clone https://github.com/visadaking/termina-dots.git termina-dots
cd termina-dots
./install.sh
```

the installer backs up existing targets as `*.bak.<timestamp>` before replacing them.

the installer uses the same package set on Arch, Fedora, Debian/Ubuntu, openSUSE, Alpine and Void. it checks each package first and skips the ones that are already installed; packages that are not available in the distro repos are skipped with a warning. on Arch it bootstraps `yay-bin` (or `paru-bin`) when no AUR helper is present, then installs `papirus-folders`, `brave-bin` and `librewolf-bin`. on openSUSE it adds the Packman repository and installs the multimedia codecs.

after installing these dotfiles, set/configure the matching themes in KDE Plasma settings:

- **plasma style:** termina (included in `plasma/desktoptheme/termina/`, the installer applies it)
- **color scheme:** tokyo night / tokyo night storm (included in `plasma/color-schemes/`)
- **icons:** papirus dark (installer applies teal folders via `papirus-folders` when available)
- **cursor:** simp1e tokyo night white (default) / tokyo night storm (dark) (package name may vary by repo/AUR)
- **gtk theme:** tokyo night GTK theme (variant/package may vary)
- **wallpapers:** included in `wallpapers/` (installer can copy to `~/Pictures/Wallpapers`)
- **fonts:** Maple Mono NF / JetBrainsMono Nerd Font / Symbols Nerd Font

## nix / hm and flakes

the flake is a thin wrapper around the `nix/` folder:

- `nix/default.nix` — flake outputs and supported systems
- `nix/module.nix` — Home Manager module for all configs
- `pkgs/simp1e-cursors.nix` — Simp1e cursor theme (Tokyo Night Storm dark + white), exposed as `packages.<system>.simp1e-cursors`

`terminaDots.kdePlasma.systemMonitor.enable` installs the KDE System Monitor pages and the `plasma-systemmonitor` package (enabled by default).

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
