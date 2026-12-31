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
      description = "Install the Termina GTK theme, cursor themes and GTK 3/4 settings.";
    };
    plasmaColorSchemes.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the Termina Plasma color scheme.";
    };
    plasmaStyle.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the termina Plasma style (Breeze with the task indicator under app icons).";
    };
    systemSounds.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the Modern Minimal UI sound theme.";
    };
    systemMonitor.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install KDE System Monitor pages and Plasma System Monitor.";
    };
    systemMonitor.installPackage = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Plasma System Monitor via Home Manager. Disable on Bazzite if it is already provided by the system image.";
    };
    wallpapers.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the Termina wallpapers to ~/Pictures/Wallpapers.";
    };
    qbittorrent.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install qBittorrent base config and search plugins.";
    };
    qbittorrent.flatpak = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Use the Flatpak config/data paths for qBittorrent (org.qbittorrent.qBittorrent), as on Bazzite.";
    };
    vesktop.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Vesktop settings/quick CSS.";
    };
    vesktop.flatpak = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Vesktop configs under the Flatpak path (~/.var/app/dev.vencord.Vesktop/config/vesktop).";
    };
    vesktop.desktopEntry.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Vesktop desktop entry.";
    };
    vesktop.exec = lib.mkOption {
      type = lib.types.str;
      default = "vesktop %U";
      description = "Exec line for the Vesktop desktop entry. On Bazzite with the Flatpak use \"flatpak run dev.vencord.Vesktop %U\".";
    };
    vesktop.icon = lib.mkOption {
      type = lib.types.str;
      default = "vesktop";
      description = "Icon theme name for the Vesktop desktop entry (matches Papirus).";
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
    helium.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Helium policy and profile flags reference files.";
    };
    ladybird.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Ladybird settings reference file.";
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
        "kitty/themes/termina.conf".source = src + "/config/kitty/themes/termina.conf";
      })
      (lib.mkIf cfg.ghostty.enable { "ghostty/config".source = src + "/config/ghostty/config"; })
      (lib.mkIf cfg.btop.enable {
        "btop/btop.conf".source = src + "/config/btop/btop.conf";
        "btop/themes/termina.theme".source = src + "/config/btop/termina.theme";
      })
      (lib.mkIf cfg.starship.enable { "starship.toml".source = src + "/config/starship/starship.toml"; })
      (lib.mkIf cfg.fastfetch.enable {
        "fastfetch/config.jsonc".source = src + "/config/fastfetch/config.jsonc";
        "fastfetch/logo.txt".source = src + "/config/fastfetch/logo.txt";
      })
      (lib.mkIf cfg.mangohud.enable {
        "MangoHud/MangoHud.conf".source = src + "/config/MangoHud/MangoHud.conf";
      })
      (lib.mkIf cfg.gtk.enable {
        "gtk-3.0/settings.ini".source = src + "/config/gtk-3.0/settings.ini";
        "gtk-4.0/settings.ini".source = src + "/config/gtk-4.0/settings.ini";
      })
      (lib.mkIf (cfg.vesktop.enable && !cfg.vesktop.flatpak) {
        "vesktop/settings.json".source = src + "/config/vesktop/settings.json";
        "vesktop/settings/quickCss.css".source = src + "/config/vesktop/settings/quickCss.css";
        "vesktop/settings/settings.json".source = src + "/config/vesktop/settings/settings.json";
      })
      (lib.mkIf cfg.brave.enable {
        "brave/policies/termina.json".source = src + "/config/brave/policies/termina.json";
      })
      (lib.mkIf cfg.helium.enable {
        "helium/policies/termina.json".source = src + "/config/helium/policies/termina.json";
        "helium/flags.json".source = src + "/config/helium/flags.json";
      })
      (lib.mkIf cfg.ladybird.enable {
        "ladybird/Settings.json".source = src + "/config/ladybird/Settings.json";
      })
      (lib.mkIf cfg.librewolf.enable {
        "librewolf/user.js".source = src + "/config/librewolf/user.js";
        "librewolf/policies.json".source = src + "/config/librewolf/policies.json";
      })
    ];

    xdg.dataFile = lib.mkMerge [
      (lib.mkIf cfg.plasmaColorSchemes.enable {
        "color-schemes/Termina.colors".source = src + "/plasma/color-schemes/Termina.colors";
      })
      (lib.mkIf cfg.plasmaStyle.enable {
        "plasma/desktoptheme/termina".source = src + "/plasma/desktoptheme/termina";
      })
      (lib.mkIf cfg.systemSounds.enable {
        "sounds/modern-minimal-ui-sounds".source = src + "/assets/sounds/modern-minimal-ui-sounds";
      })
      (lib.mkIf cfg.systemMonitor.enable {
        "plasma-systemmonitor/cpu.page".source = src + "/config/plasma-systemmonitor/cpu.page";
        "plasma-systemmonitor/memory.page".source = src + "/config/plasma-systemmonitor/memory.page";
        "plasma-systemmonitor/disks.page".source = src + "/config/plasma-systemmonitor/disks.page";
        "plasma-systemmonitor/network.page".source = src + "/config/plasma-systemmonitor/network.page";
        "plasma-systemmonitor/gpu.page".source = src + "/config/plasma-systemmonitor/gpu.page";
      })
    ];

    home.packages =
      lib.optionals (cfg.systemMonitor.enable && cfg.systemMonitor.installPackage) [
        pkgs.kdePackages.plasma-systemmonitor
      ]
      ++ lib.optionals cfg.gtk.enable [
        (pkgs.callPackage ../pkgs/termina-gtk-theme.nix { })
        (pkgs.callPackage ../pkgs/termina-cursors.nix { })
      ];

    home.file = lib.mkMerge [
      (lib.mkIf cfg.wallpapers.enable (
        lib.mapAttrs' (
          name: _: lib.nameValuePair "Pictures/Wallpapers/${name}" { source = src + "/wallpapers/${name}"; }
        ) (builtins.readDir (src + "/wallpapers"))
      ))
      (lib.mkIf (cfg.vesktop.enable && cfg.vesktop.flatpak) {
        ".var/app/dev.vencord.Vesktop/config/vesktop/settings.json".source =
          src + "/config/vesktop/settings.json";
        ".var/app/dev.vencord.Vesktop/config/vesktop/settings/quickCss.css".source =
          src + "/config/vesktop/settings/quickCss.css";
        ".var/app/dev.vencord.Vesktop/config/vesktop/settings/settings.json".source =
          src + "/config/vesktop/settings/settings.json";
      })
      (lib.mkIf cfg.sable.enable {
        ".local/share/sable-themes/termina.sable.css".source = src + "/assets/sable/termina.sable.css";
      })
    ];

    home.activation.terminaDotsQbittorrent = lib.mkIf cfg.qbittorrent.enable (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                        qb_dir="$HOME/.config/qBittorrent"
                        engines_dir="$qb_dir/nova3/engines"
                        engines_data_dir="$HOME/.local/share/qBittorrent/nova3/engines"
                        ${lib.optionalString cfg.qbittorrent.flatpak ''
                          qb_dir="$HOME/.var/app/org.qbittorrent.qBittorrent/config/qBittorrent"
                          engines_dir="$qb_dir/nova3/engines"
                          engines_data_dir="$HOME/.var/app/org.qbittorrent.qBittorrent/data/qBittorrent/nova3/engines"
                        ''}
                        conf="$qb_dir/qBittorrent.conf"
                        secrets="${config.home.homeDirectory}/Projects/nix/termina-dots/secrets/qBittorrent.secrets.conf"
                        $DRY_RUN_CMD mkdir -p "$engines_dir" "$engines_data_dir"
                        if [ ! -e "$conf" ]; then
                          $DRY_RUN_CMD install -m 600 ${
                            src + "/config/qBittorrent/qBittorrent.conf"
                          } "$conf"
                        fi
                        ${lib.optionalString cfg.qbittorrent.flatpak ''
                          if [ -f "$conf" ]; then
                            $DRY_RUN_CMD sed -i "s|^FileLogger\\\\Path=.*|FileLogger\\\\Path=$HOME/.var/app/org.qbittorrent.qBittorrent/data/qBittorrent/logs|" "$conf"
                          fi
                        ''}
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
                        $DRY_RUN_CMD chmod -R u+w "$engines_data_dir" 2>/dev/null || true
                        $DRY_RUN_CMD cp -r ${src + "/config/qBittorrent/nova3/engines"}/. "$engines_data_dir"/
                        $DRY_RUN_CMD chmod -R u+w "$engines_data_dir"
      ''
    );

    xdg.desktopEntries = lib.mkIf cfg.vesktop.desktopEntry.enable {
      vesktop = {
        name = "Vesktop";
        genericName = "Internet Messenger";
        comment = "Alternative Discord client with Vencord built-in";
        exec = cfg.vesktop.exec;
        icon = cfg.vesktop.icon;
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
