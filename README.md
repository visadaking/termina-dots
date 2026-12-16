# termina dotfiles 

my dotfiles, otherwise idk what else to say go read.

## install

```bash
git clone https://github.com/visadaking/termina-dots.git termina-dots
cd termina-dots
./install.sh
```

`install.sh` links the configs into `$HOME` (backing up existing files as `.bak.<timestamp>`), installs the wallpapers/live wallpaper, the Termina GTK/Plasma/cursor/sound themes, and applies the Plasma style/colors/cursor.

### Bazzite / immutable Fedora

On Bazzite (and other ostree images) `install.sh` does **not** run `dnf install`. It uses:

- packages already in the image (git, btop, fastfetch, mangohud, Brew, Flatpak, ...)
- Flatpak/Bazaar for GUI apps: Brave (`com.brave.Browser`), LibreWolf (`io.gitlab.librewolf-community`), qBittorrent (`org.qbittorrent.qBittorrent`), Vesktop (`dev.vencord.Vesktop`), Telegram (`org.telegram.desktop`)
- Homebrew for CLI tools (e.g. `starship`)
- `sudo rpm-ostree install ...` only printed as a last-resort hint for missing system packages

General Bazzite rule of thumb:

1. Bazaar/Flatpak for GUI apps
2. Homebrew for CLI tools (`brew install ...`)
3. `ujust` / Bazzite Portal where available
4. Distrobox/containers next
5. `rpm-ostree install` only last resort (layering needs a reboot and can pause updates)

`install.sh` handles these Bazzite-specific things automatically:

- **Launcher/desktop icons:** Papirus theme icon names are used everywhere (`distributor-logo-fedora` for the Bazzite/Fedora launcher button, `vesktop` etc.); no custom icon files.
- **Fastfetch:** installs `fastfetch-logo.jpg` to `~/.config/fastfetch/` (not as a wallpaper) and uses portable `~/.config/fastfetch/...` / `{user-name}@{host-name}` config.
- **KDE add-ons that Bazzite does not ship:** if the live-wallpaper plugin (`luisbocanegra.smart.video.wallpaper.reborn`) is missing, the wallpaper falls back to the static image; if the `com.local.btearbuds` panel widget is missing, it is removed from the panel layout; if the KZones KWin script is missing, `kzonesEnabled` is set to `false`. These are optional: install them from KDE Store/Discover if you want them back.
- **Flatpak config paths and migration:** moves/copies existing native app data to Flatpak paths if the Flatpak path does not already exist:
  - Brave profile `~/.config/BraveSoftware` -> `~/.var/app/com.brave.Browser/config/BraveSoftware` (plus `~/.pki` -> `.var/app/com.brave.Browser/.pki`)
  - qBittorrent config -> `~/.var/app/org.qbittorrent.qBittorrent/config/qBittorrent`, data -> `~/.var/app/org.qbittorrent.qBittorrent/data/qBittorrent` (its `FileLogger\Path` is updated to the Flatpak data dir)
  - Vesktop config -> `~/.var/app/dev.vencord.Vesktop/config/vesktop`, and rewrites `vesktop.desktop` to `Exec=flatpak run dev.vencord.Vesktop %U`
  - Telegram data -> `~/.var/app/org.telegram.desktop/data/TelegramDesktop`
  - LibreWolf profile is copied to `~/.var/app/io.gitlab.librewolf-community/.librewolf` (and `user.js` is installed in both the native and Flatpak profiles)

  If a Flatpak app was already opened before running `install.sh`, its Flatpak config dir already exists, so the native dir is left untouched and a warning is printed. Close the app and merge/copy the native profile manually in that case (for example Brave's `~/.config/BraveSoftware/.` into `~/.var/app/com.brave.Browser/config/BraveSoftware/`).
- **Brave policies:** `/etc/brave/policies/managed/termina.json` is also read by Flatpak Brave (its launcher links `/etc/brave/policies` into the sandbox); fully restart Brave and check `brave://policy`.
- **Flatpak theming:** applies user Flatpak overrides for `gtk-3.0`, `gtk-4.0`, `xdg-data/themes` and `xdg-data/icons` so the Termina GTK theme/cursors are visible to Flatpaks.

### Bazzite missing/optional packages

These are not all in the Bazzite image. `install.sh` will print what is missing:

- `papirus-icon-theme` (identity/icon theme; also provides the Bazzite/Fedora launcher icon `distributor-logo-fedora`): last resort `sudo rpm-ostree install papirus-icon-theme` (reboot required). User-level alternative (no reboot): run the upstream Papirus installer with `DESTDIR="$HOME/.local/share/icons"` (upstream `install.sh` downloads/unpacks the theme; it needs `wget`/`tar`).
- `papirus-folders` (teal folder tint; optional): no Fedora package. Install the script yourself, e.g.:
  ```bash
  mkdir -p ~/.local/bin
  curl -fsSL https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/master/papirus-folders \
    -o ~/.local/bin/papirus-folders
  chmod +x ~/.local/bin/papirus-folders
  ~/.local/bin/papirus-folders -C teal --theme Papirus-Dark -o
  ~/.local/bin/papirus-folders -C teal --theme Papirus -o
  ```
- `kitty`: Fedora package exists (`sudo rpm-ostree install kitty`); not on Flathub/Brew.
- `ghostty`: not packaged in Fedora/Bazzite, Flathub, or Brew; install manually if wanted (its config is still installed).
- `kvantum`, `mangohud`, `plasma-systemmonitor`: Bazzite may already include what it needs; if missing use `rpm-ostree` last resort.
- Optional KDE add-ons from the panel/wallpaper config: Smart Video Wallpaper Reborn (`luisbocanegra.smart.video.wallpaper.reborn`), the `com.local.btearbuds` panel widget, and the KZones KWin script. `install.sh` falls back cleanly when they are missing.

Flatpak LibreWolf does not read `/etc/librewolf/policies/policies.json` (the Flatpak has no host-etc policy hook); that policy file works with native LibreWolf, and `user.js` still applies in both.

## nix / hm and flakes

The flake is a thin wrapper around the `nix/` folder. It is a Home Manager module only: use **standalone Home Manager** on Bazzite, not NixOS system modules, and do not restore old `/nix/store/...` symlinks from NixOS. The module covers terminal/app configs and Plasma themes/data; the KDE session config files (panel layout, `kwinrc`, shortcuts, lock screen, `kdeglobals`) are handled by `install.sh`.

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
