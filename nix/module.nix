{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.terminaDots.kdePlasma;
  src = ../.;
in
{
  options.terminaDots.kdePlasma = {
    enable = lib.mkEnableOption "termina dotfiles";

    kitty.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Kitty config.";
    };
    ghostty.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Ghostty config.";
    };
    btop.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install btop config and theme.";
    };
    starship.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Starship prompt config.";
    };
    fastfetch.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Fastfetch config.";
    };
    mangohud.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install MangoHud config.";
    };
    gtk.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install GTK 3/4 settings.";
    };
    plasmaColorSchemes.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Plasma color schemes.";
    };
    plasmaStyle.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the termina Plasma style (Breeze with the task indicator under app icons).";
    };
    systemMonitor.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install KDE System Monitor pages and Plasma System Monitor.";
    };
    wallpapers.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install wallpapers to ~/Pictures/Wallpapers.";
    };
    liveWallpapers.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install live wallpapers to ~/Videos/Live Wallpapers.";
    };
    qbittorrent.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install qBittorrent base config and search plugins.";
    };
    vesktop.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Vesktop settings/quick CSS.";
    };
    vesktop.desktopEntry.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Vesktop desktop entry.";
    };
    sable.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Sable theme.";
    };
    brave.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Brave managed policy reference file.";
    };
    librewolf.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install LibreWolf user.js and policies reference files.";
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.configFile = lib.mkMerge [
      (lib.mkIf cfg.kitty.enable {
        "kitty/kitty.conf".source = src + "/config/kitty/kitty.conf";
        "kitty/themes/noctalia.conf".source = src + "/config/kitty/themes/noctalia.conf";
      })
      (lib.mkIf cfg.ghostty.enable { "ghostty/config".source = src + "/config/ghostty/config"; })
      (lib.mkIf cfg.btop.enable {
        "btop/btop.conf".source = src + "/config/btop/btop.conf";
        "btop/themes/tokyo-night.theme".source = src + "/config/btop/tokyo-night.theme";
      })
      (lib.mkIf cfg.starship.enable { "starship.toml".source = src + "/config/starship/starship.toml"; })
      (lib.mkIf cfg.fastfetch.enable {
        "fastfetch/config.jsonc".source = src + "/config/fastfetch/config.jsonc";
        "fastfetch/fastfetch-logo.jpg".source = src + "/wallpapers/fastfetch-logo.jpg";
      })
      (lib.mkIf cfg.mangohud.enable {
        "MangoHud/MangoHud.conf".source = src + "/config/MangoHud/MangoHud.conf";
      })
      (lib.mkIf cfg.gtk.enable {
        "gtk-3.0/settings.ini".source = src + "/config/gtk-3.0/settings.ini";
        "gtk-4.0/settings.ini".source = src + "/config/gtk-4.0/settings.ini";
      })
      (lib.mkIf cfg.vesktop.enable {
        "vesktop/settings.json".source = src + "/config/vesktop/settings.json";
        "vesktop/settings/quickCss.css".source = src + "/config/vesktop/settings/quickCss.css";
        "vesktop/settings/settings.json".source = src + "/config/vesktop/settings/settings.json";
      })
      (lib.mkIf cfg.brave.enable {
        "brave/policies/termina.json".source = src + "/config/brave/policies/termina.json";
      })
      (lib.mkIf cfg.librewolf.enable {
        "librewolf/user.js".source = src + "/config/librewolf/user.js";
        "librewolf/policies.json".source = src + "/config/librewolf/policies.json";
      })
    ];

    xdg.dataFile = lib.mkMerge [
      (lib.mkIf cfg.plasmaColorSchemes.enable {
        "color-schemes/TokyoNight.colors".source = src + "/plasma/color-schemes/TokyoNight.colors";
        "color-schemes/TokyoNightStorm.colors".source =
          src + "/plasma/color-schemes/TokyoNightStorm.colors";
      })
      (lib.mkIf cfg.plasmaStyle.enable {
        "plasma/desktoptheme/termina".source = src + "/plasma/desktoptheme/termina";
      })
      (lib.mkIf cfg.systemMonitor.enable {
        "plasma-systemmonitor/cpu.page".source = src + "/config/plasma-systemmonitor/cpu.page";
        "plasma-systemmonitor/memory.page".source = src + "/config/plasma-systemmonitor/memory.page";
        "plasma-systemmonitor/disks.page".source = src + "/config/plasma-systemmonitor/disks.page";
        "plasma-systemmonitor/network.page".source = src + "/config/plasma-systemmonitor/network.page";
        "plasma-systemmonitor/gpu.page".source = src + "/config/plasma-systemmonitor/gpu.page";
      })
    ];

    home.packages = lib.mkIf cfg.systemMonitor.enable [
      pkgs.kdePackages.plasma-systemmonitor
    ];

    home.file = lib.mkMerge [
      (lib.mkIf cfg.wallpapers.enable {
        "Pictures/Wallpapers/715139.jpg".source = src + "/wallpapers/715139.jpg";
        "Pictures/Wallpapers/ergo-proxy-kw9yj7-1920x1080.png".source =
          src + "/wallpapers/ergo-proxy-kw9yj7-1920x1080.png";
        "Pictures/Wallpapers/ergo-proxy-ne782l-2500x1406.jpg".source =
          src + "/wallpapers/ergo-proxy-ne782l-2500x1406.jpg";
        "Pictures/Wallpapers/lain-suburban-cool-blue-wallhaven-xelyx3.jpg".source =
          src + "/wallpapers/lain-suburban-cool-blue-wallhaven-xelyx3.jpg";
        "Pictures/Wallpapers/overcast-suburban-powerlines-wallhaven-d889yo.jpg".source =
          src + "/wallpapers/overcast-suburban-powerlines-wallhaven-d889yo.jpg";
        "Pictures/Wallpapers/termina-2-slytherin-anime.jpg".source =
          src + "/wallpapers/termina-2-slytherin-anime.jpg";
        "Pictures/Wallpapers/fastfetch-logo.jpg".source = src + "/wallpapers/fastfetch-logo.jpg";
      })
      (lib.mkIf cfg.liveWallpapers.enable {
        "Videos/Live Wallpapers/default.mp4".source = src + "/assets/live-wallpapers/default.mp4";
      })
      (lib.mkIf cfg.sable.enable {
        ".local/share/sable-themes/termina-tokyo-night.sable.css".source =
          src + "/assets/sable/termina-tokyo-night.sable.css";
      })
    ];

    home.activation.terminaDotsQbittorrent = lib.mkIf cfg.qbittorrent.enable (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                        qb_dir="$HOME/.config/qBittorrent"
                        engines_dir="$qb_dir/nova3/engines"
                        conf="$qb_dir/qBittorrent.conf"
                        secrets="${config.home.homeDirectory}/Projects/termina-dots/secrets/qBittorrent.secrets.conf"
                        $DRY_RUN_CMD mkdir -p "$engines_dir"
                        if [ ! -e "$conf" ]; then
                          $DRY_RUN_CMD install -m 600 ${
                            src + "/config/qBittorrent/qBittorrent.conf"
                          } "$conf"
                        fi
                        if [ -f "$secrets" ]; then
                          ${pkgs.python3}/bin/python3 - "$conf" "$secrets" <<'PY'
        import re, sys
        from pathlib import Path
        conf_path = Path(sys.argv[1])
        secrets_path = Path(sys.argv[2])
        conf = conf_path.read_text()
        secrets = secrets_path.read_text().splitlines()
        section = None
        pending = []
        for raw in secrets:
            line = raw.rstrip('\n')
            if not line or line.lstrip().startswith('#') or line.lstrip().startswith(';'):
                continue
            m = re.match(r'^\[(.*)\]\s*$', line)
            if m:
                section = m.group(1)
                continue
            if '=' in line and section:
                key = line.split('=', 1)[0].strip()
                pending.append((section, key, line))
        for sec, key, full_line in pending:
            sec_re = re.compile(r'(?ms)^\[' + re.escape(sec) + r'\]\n(.*?)(?=^\[|\Z)')
            m = sec_re.search(conf)
            key_re = re.compile(r'(?m)^' + re.escape(key) + r'=.*$')
            if m:
                block = m.group(0)
                if key_re.search(block):
                    block = key_re.sub(full_line, block, count=1)
                else:
                    block = block.rstrip('\n') + '\n' + full_line + '\n'
                conf = conf[:m.start()] + block + conf[m.end():]
            else:
                conf = conf.rstrip() + f'\n\n[{sec}]\n{full_line}\n'
        conf_path.write_text(conf)
        PY
                        fi
                        $DRY_RUN_CMD chmod -R u+w "$engines_dir" 2>/dev/null || true
                        $DRY_RUN_CMD cp -r ${src + "/config/qBittorrent/nova3/engines"}/. "$engines_dir"/
                        $DRY_RUN_CMD chmod -R u+w "$engines_dir"
      ''
    );

    xdg.desktopEntries = lib.mkIf cfg.vesktop.desktopEntry.enable {
      vesktop = {
        name = "Vesktop";
        genericName = "Internet Messenger";
        comment = "Alternative Discord client with Vencord built-in";
        exec = "vesktop %U";
        icon = "${pkgs.papirus-icon-theme}/share/icons/Papirus/64x64/apps/vesktop.svg";
        terminal = false;
        type = "Application";
        categories = [
          "Network"
          "InstantMessaging"
          "Chat"
        ];
        mimeType = [ "x-scheme-handler/discord" ];
        settings = {
          Keywords = "discord;vencord;electron;chat";
          StartupWMClass = "Vesktop";
          Version = "1.5";
        };
      };
    };
  };
}
