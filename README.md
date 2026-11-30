# termina dotfiles 

my dotfiles, otherwise idk what else to say go read.

## in here

- **terminal / shell / CLI**
  - `config/kitty/kitty.conf`
  - `config/ghostty/config`
  - `config/starship/starship.toml`
  - `config/fastfetch/config.jsonc`
  - `config/btop/btop.conf` + `config/btop/tokyo-night.theme`
- **desktop/app theming bits**
  - `config/gtk-3.0/settings.ini`, `config/gtk-4.0/settings.ini`
  - `plasma/color-schemes/`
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

after installing these dotfiles, set/configure the matching themes in KDE Plasma settings:

- **color scheme:** tokyo night / tokyo night storm (included in `plasma/color-schemes/`)
- **icons:** papirus dark (and apply teal folders for a closer match)
  - install `papirus-icon-theme` (and `papirus-folders` if available)
  - example: `papirus-folders -C teal --theme Papirus-Dark -o` and `papirus-folders -C teal --theme Papirus -o`
- **cursor:** simp1e tokyo night storm (package name may vary by repo/AUR)
- **gtk theme:** tokyo night GTK theme (variant/package may vary)
- **wallpapers:** included in `wallpapers/` (installer can copy to `~/Pictures/Wallpapers`)
- **fonts:** Maple Mono NF / JetBrainsMono Nerd Font / Symbols Nerd Font

## nix / hm and flakes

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
