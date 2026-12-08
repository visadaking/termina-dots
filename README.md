# termina dotfiles 

my dotfiles, otherwise idk what else to say go read.

everything here uses the **Termina** theme: one palette (based on Tokyo Night Storm) shared by the KDE colour scheme, Plasma style, GTK theme, cursors, Kitty, btop, Sable, Telegram and the wallpapers.

## in here

- **terminal / shell / CLI**
  - `config/kitty/kitty.conf` + `config/kitty/themes/termina.conf`
  - `config/ghostty/config`
  - `config/starship/starship.toml`
  - `config/fastfetch/config.jsonc`
  - `config/btop/btop.conf` + `config/btop/termina.theme`
- **desktop/app theming bits**
  - `config/gtk-3.0/settings.ini`, `config/gtk-4.0/settings.ini`
  - `cursors/Termina-Morning/`, `cursors/Termina-Night/`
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
- **color scheme:** Termina (included in `plasma/color-schemes/Termina.colors`, the installer applies it)
- **icons:** papirus dark (installer applies teal folders via `papirus-folders` when available)
- **cursor:** Termina Morning (default, white) / Termina Night (dark), based on Simp1e, GPL-3.0-only (included in `cursors/`, the installer applies Termina Morning)
- **gtk theme:** Termina (included in `gtk/Termina/`, based on Tokyonight-GTK-Theme, GPL-3.0-or-later)
- **wallpapers:** included in `wallpapers/` (installer can copy to `~/Pictures/Wallpapers`)
- **fonts:** Maple Mono NF / JetBrainsMono Nerd Font / Symbols Nerd Font

## nix / hm and flakes

the flake is a thin wrapper around the `nix/` folder:

- `nix/default.nix` — flake outputs and supported systems
- `nix/module.nix` — Home Manager module for all configs
- `pkgs/termina-gtk-theme.nix` — Termina GTK theme, installed by `gtk.enable`, exposed as `packages.<system>.termina-gtk-theme`
- `pkgs/termina-cursors.nix` — Termina cursor themes (Night + Morning, based on Simp1e), installed by `gtk.enable`, exposed as `packages.<system>.termina-cursors`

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
