#!/usr/bin/env bash
set -euo pipefail

# termina-dots installer
# Installs all dotfiles, backs up existing targets as *.bak.<timestamp>.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODE="link" # symlink by default

say() { printf '%s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

materialize_file() {
  local target="$1"
  if [ -L "$target" ]; then
    cp --dereference -- "$target" "$target.termina-tmp"
    mv -- "$target.termina-tmp" "$target"
  fi
  if [ -e "$target" ]; then
    chmod u+w -- "$target" 2>/dev/null || true
  fi
}

run_as_root() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif have sudo; then
    sudo "$@"
  else
    warn "need root for: $* (skipping)"
    return 1
  fi
}

detect_pm() {
  if have pacman; then echo pacman
  elif have dnf; then echo dnf
  elif have apt-get; then echo apt
  elif have zypper; then echo zypper
  elif have apk; then echo apk
  elif have xbps-install; then echo xbps
  else echo unknown
  fi
}

backup_if_needed() {
  local target="$1"
  if [ -e "$target" ] || [ -L "$target" ]; then
    local ts backup
    ts="$(date +%Y%m%d-%H%M%S)"
    backup="${target}.bak.${ts}"
    mv -- "$target" "$backup"
    say "  backed up: $target -> $backup"
  fi
}

install_path() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { warn "missing source: $src"; return 0; }
  mkdir -p -- "$(dirname -- "$dst")"
  backup_if_needed "$dst"
  if [ "$MODE" = "link" ]; then
    ln -s -- "$src" "$dst"
  else
    cp -a -- "$src" "$dst"
  fi
  say "  installed: $dst"
}

install_dir_contents() {
  local src_dir="$1" dst_dir="$2"
  [ -d "$src_dir" ] || { warn "missing source dir: $src_dir"; return 0; }
  mkdir -p -- "$dst_dir"
  local f
  for f in "$src_dir"/*; do
    [ -e "$f" ] || continue
    install_path "$f" "$dst_dir/$(basename -- "$f")"
  done
}

# Like install_path, but always copies: used for Flatpak app settings that the
# sandboxed app must keep writable (symlinking into the read-only home fails).
install_copy() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { warn "missing source: $src"; return 0; }
  mkdir -p -- "$(dirname -- "$dst")"
  backup_if_needed "$dst"
  cp -a -- "$src" "$dst"
  say "  installed: $dst"
}

# fastfetch uses the official Bazzite D-pad ASCII logo, resampled from the
# system 37x19 grid to 44x19 columns so it stays square with Maple Mono NF's
# 0.6em x 1.32em cell aspect. Color slots 1-6 map to the terminal palette.
install_fastfetch_ascii_logo() {
  local ff_dir="$HOME/.config/fastfetch"
  mkdir -p -- "$ff_dir"
  install_path "$SCRIPT_DIR/config/fastfetch/logo.txt" "$ff_dir/logo.txt"
}

install_system_file() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { warn "missing source: $src"; return 0; }
  if run_as_root mkdir -p -- "$(dirname -- "$dst")"; then
    if run_as_root test -e "$dst" || run_as_root test -L "$dst"; then
      local ts backup
      ts="$(date +%Y%m%d-%H%M%S)"
      backup="${dst}.bak.${ts}"
      run_as_root mv -- "$dst" "$backup"
      say "  backed up: $dst -> $backup"
    fi
    run_as_root cp -a -- "$src" "$dst"
    say "  installed: $dst"
  fi
}

PM="$(detect_pm)"

# Identify the distro so package names that belong to other distros are never
# installed or attempted.
DISTRO_ID=""
DISTRO_LIKE=""
DISTRO_NAME="unknown"
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  DISTRO_ID="${ID:-}"
  DISTRO_LIKE="${ID_LIKE:-}"
  DISTRO_NAME="${PRETTY_NAME:-${NAME:-$DISTRO_ID}}"
fi

detect_family() {
  case "$1" in
    arch | cachyos | endeavouros | manjaro | garuda | artix | arcolinux | rebornos) echo arch ;;
    debian | ubuntu | linuxmint | pop | elementary | zorin | kali | neon | raspbian | mx) echo debian ;;
    fedora | nobara | bazzite | rhel | centos | rocky | almalinux) echo fedora ;;
    opensuse* | suse | sles | sled) echo opensuse ;;
    alpine | postmarketos) echo alpine ;;
    void) echo void ;;
    *) return 1 ;;
  esac
}

DISTRO_FAMILY="$(detect_family "$DISTRO_ID" || true)"
if [ -z "$DISTRO_FAMILY" ]; then
  for like in $DISTRO_LIKE; do
    DISTRO_FAMILY="$(detect_family "$like" || true)"
    [ -n "$DISTRO_FAMILY" ] && break
  done
fi
if [ -z "$DISTRO_FAMILY" ]; then
  case "$PM" in
    pacman) DISTRO_FAMILY=arch ;;
    apt) DISTRO_FAMILY=debian ;;
    dnf) DISTRO_FAMILY=fedora ;;
    zypper) DISTRO_FAMILY=opensuse ;;
    apk) DISTRO_FAMILY=alpine ;;
    xbps) DISTRO_FAMILY=void ;;
    *) DISTRO_FAMILY=unknown ;;
  esac
fi

# Immutable / ostree systems (Bazzite, Fedora Atomic, Silverblue, Kinoite, ...)
# must not run dnf install; packages come from the image, Flatpak/Bazaar (GUI),
# or Homebrew (CLI), with rpm-ostree layering only as a last resort.
IS_IMMUTABLE=0
if [ -e /run/ostree-booted ]; then
  IS_IMMUTABLE=1
else
  case "$DISTRO_ID" in
    bazzite | kinoite | silverblue | bluefin | aurora | coreos | fedora-atomic*) IS_IMMUTABLE=1 ;;
  esac
fi

flatpak_in_use() {
  local appid="$1"
  [ "$IS_IMMUTABLE" -eq 1 ] || { have flatpak && flatpak info "$appid" >/dev/null 2>&1; }
}

migrate_dir_to_flatpak() {
  local src="$1" dst="$2" label="$3"
  [ -d "$src" ] || return 0
  if [ -e "$dst" ]; then
    warn "$label: both $src and $dst exist; leaving them untouched"
    return 0
  fi
  mkdir -p -- "$(dirname -- "$dst")"
  mv -- "$src" "$dst"
  say "  migrated $label to Flatpak path: $src -> $dst"
}

# Plasma application launcher button: show the logo of the distro the dots run
# on instead of the snowflake the panel layout was designed around. Papirus
# ships distributor-logo-<distro>; unknown distros keep the KDE start icon.
launcher_icon_name() {
  case "$DISTRO_ID" in
    nixos) echo nix-snowflake-white ;;
    arch) echo distributor-logo-archlinux ;;
    artix) echo distributor-logo-artix ;;
    arcolinux) echo distributor-logo-arcolinux ;;
    endeavouros) echo distributor-logo-endeavouros ;;
    manjaro) echo distributor-logo-manjaro ;;
    cachyos | garuda | rebornos) echo distributor-logo-archlinux ;;
    debian | elementary | pureos) echo distributor-logo-debian ;;
    ubuntu | neon) echo distributor-logo-ubuntu ;;
    linuxmint) echo distributor-logo-linux-mint ;;
    pop) echo distributor-logo-pop-os ;;
    zorin) echo distributor-logo-zorin ;;
    kali) echo distributor-logo-kali-linux ;;
    raspbian) echo distributor-logo-raspbian ;;
    mx) echo distributor-logo-mx ;;
    fedora | nobara | bazzite) echo distributor-logo-fedora ;;
    rhel | centos | rocky | almalinux) echo distributor-logo-rhel ;;
    opensuse* | suse | sles | sled) echo distributor-logo-opensuse ;;
    alpine | postmarketos) echo distributor-logo-alpine ;;
    void) echo distributor-logo-void ;;
    *) echo start-here-kde ;;
  esac
}

say "== termina-dots installer =="
say "source: $SCRIPT_DIR"
say "mode:   $MODE"
say "distro: $DISTRO_NAME ($DISTRO_FAMILY)"
if [ "$IS_IMMUTABLE" -eq 1 ]; then
  say "pm:     rpm-ostree (immutable; Flatpak/Brew)"
else
  say "pm:     $PM"
fi
say

say "== Package install (best effort) =="

# Package sets are selected by distro family. Only the array for the detected
# distro is installed, so package names that belong to other distros are never
# attempted. Missing packages are warned about individually.
COMMON_PKGS=(
  git
  kitty
  ghostty
  btop
  fastfetch
  starship
  mangohud
  papirus-icon-theme
  kvantum
  qbittorrent
)

DISTRO_PKGS=()
EXTRA_PKGS=()
AUR_PKGS=()
PACKMAN_PKGS=()

case "$DISTRO_FAMILY" in
  arch)
    DISTRO_PKGS=(plasma-systemmonitor)
    AUR_PKGS=(papirus-folders brave-bin librewolf-bin)
    ;;
  debian)
    DISTRO_PKGS=(plasma-systemmonitor)
    EXTRA_PKGS=(papirus-folders brave-browser librewolf)
    ;;
  fedora)
    DISTRO_PKGS=(plasma-systemmonitor)
    EXTRA_PKGS=(papirus-folders brave-browser librewolf)
    ;;
  opensuse)
    DISTRO_PKGS=(plasma6-systemmonitor)
    EXTRA_PKGS=(papirus-folders brave-browser librewolf)
    PACKMAN_PKGS=(
      ffmpeg
      gstreamer-plugins-good
      gstreamer-plugins-bad
      gstreamer-plugins-ugly
      gstreamer-plugins-libav
      libavcodec-full
      vlc-codecs
    )
    ;;
  alpine | void)
    # these distros do not carry the browsers or the folders helper in their repos
    DISTRO_PKGS=(plasma-systemmonitor)
    ;;
esac

is_installed() {
  local pm="$1" pkg="$2"
  case "$pm" in
    pacman) pacman -Qq "$pkg" >/dev/null 2>&1 ;;
    apt) dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed" ;;
    dnf | zypper) rpm -q "$pkg" >/dev/null 2>&1 ;;
    apk) apk info -e "$pkg" >/dev/null 2>&1 ;;
    xbps) xbps-query -p pkgver "$pkg" >/dev/null 2>&1 ;;
    *) return 1 ;;
  esac
}

install_pkgs_batch() {
  local pm="$1"
  shift
  case "$pm" in
    pacman) run_as_root pacman -S --needed --noconfirm "$@" ;;
    apt) run_as_root apt-get install -y "$@" ;;
    dnf) run_as_root dnf install -y "$@" ;;
    zypper) run_as_root zypper --non-interactive install "$@" ;;
    apk) run_as_root apk add "$@" ;;
    xbps) run_as_root xbps-install -Sy "$@" ;;
    *) return 1 ;;
  esac
}

install_pkg() {
  local pm="$1" pkg="$2"
  case "$pm" in
    pacman) run_as_root pacman -S --needed --noconfirm "$pkg" ;;
    apt) run_as_root apt-get install -y "$pkg" ;;
    dnf) run_as_root dnf install -y "$pkg" ;;
    zypper) run_as_root zypper --non-interactive install "$pkg" ;;
    apk) run_as_root apk add "$pkg" ;;
    xbps) run_as_root xbps-install -Sy "$pkg" ;;
    *) return 1 ;;
  esac
}

install_pkg_list() {
  local pm="$1"
  shift
  local pkg
  local missing=()

  for pkg in "$@"; do
    if is_installed "$pm" "$pkg"; then
      say "  already installed: $pkg"
    else
      missing+=("$pkg")
    fi
  done

  if [ ${#missing[@]} -eq 0 ]; then
    return 0
  fi

  if install_pkgs_batch "$pm" "${missing[@]}"; then
    return 0
  fi
  warn "batch install failed; retrying packages individually"
  for pkg in "${missing[@]}"; do
    install_pkg "$pm" "$pkg" || warn "could not install $pkg"
  done
}

# Arch-only. Other distros keep using their native package manager and skip
# packages that are not available in their repos.
install_aur_helper() {
  if have yay; then
    AUR_HELPER="$(command -v yay)"
    return 0
  fi
  if have paru; then
    AUR_HELPER="$(command -v paru)"
    return 0
  fi

  if [ "$(id -u)" -eq 0 ]; then
    warn "run the installer as a normal user so yay/paru can be built"
    return 1
  fi

  say "  bootstrapping yay-bin from the AUR"
  pacman -Qg base-devel >/dev/null 2>&1 || install_pkg pacman base-devel || warn "could not install base-devel"
  is_installed pacman git || install_pkg pacman git || warn "could not install git"

  local pkg dir
  for pkg in yay-bin paru-bin; do
    dir="$(mktemp -d)"
    if git clone --depth=1 "https://aur.archlinux.org/${pkg}.git" "$dir/$pkg" \
      && (cd "$dir/$pkg" && makepkg -si --noconfirm); then
      rm -rf "$dir"
      AUR_HELPER="$(command -v yay || command -v paru || true)"
      [ -n "$AUR_HELPER" ] && return 0
    fi
    rm -rf "$dir"
    warn "failed to build $pkg"
  done

  return 1
}

install_aur_pkg_list() {
  local pkg
  for pkg in "$@"; do
    if is_installed pacman "$pkg"; then
      say "  already installed: $pkg"
      continue
    fi
    "$AUR_HELPER" -S --needed --noconfirm "$pkg" || warn "could not install AUR package $pkg"
  done
}

# openSUSE only: Packman provides the multimedia codecs.
add_packman_repo() {
  local id="" version="" repo=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    id="${ID:-}"
    version="${VERSION_ID:-}"
  fi

  case "$id" in
    opensuse-tumbleweed) repo="https://ftp.gwdg.de/pub/linux/misc/packman/suse/openSUSE_Tumbleweed/" ;;
    opensuse-leap) repo="https://ftp.gwdg.de/pub/linux/misc/packman/suse/openSUSE_Leap_${version}/" ;;
    opensuse-slowroll) repo="https://ftp.gwdg.de/pub/linux/misc/packman/suse/openSUSE_Slowroll/" ;;
    *) warn "unknown openSUSE release; skipping Packman repo"; return 1 ;;
  esac

  if run_as_root zypper --non-interactive repos packman >/dev/null 2>&1; then
    say "  Packman repo already present"
  else
    run_as_root zypper --non-interactive addrepo --check --refresh --priority 90 "$repo" packman \
      || { warn "could not add Packman repo"; return 1; }
  fi
  run_as_root zypper --non-interactive --gpg-auto-import-keys refresh packman \
    || warn "could not refresh Packman repo"
}

install_packman_pkg_list() {
  local pkg vendor
  for pkg in "$@"; do
    vendor="$(rpm -q --qf '%{VENDOR}' "$pkg" 2>/dev/null || true)"
    if is_installed zypper "$pkg" && printf '%s' "$vendor" | grep -qi packman; then
      say "  already installed from Packman: $pkg"
      continue
    fi
    run_as_root zypper --non-interactive install --from packman --allow-vendor-change "$pkg" \
      || warn "could not install $pkg from Packman"
  done
}

# Immutable (ostree / Bazzite) package handling.
rpm_installed() {
  have rpm && rpm -q "$1" >/dev/null 2>&1
}

brew_bin() {
  if have brew; then
    command -v brew
  elif [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    echo /home/linuxbrew/.linuxbrew/bin/brew
  fi
}

brew_install_pkg() {
  local b
  b="$(brew_bin || true)"
  if [ -z "$b" ]; then
    warn "Homebrew not found; install manually: $*"
    return 0
  fi
  say "  installing via Homebrew: $*"
  "$b" install "$@" || warn "brew install $* failed"
}

flatpak_install_app() {
  local appid="$1" label="$2"
  if ! have flatpak; then
    warn "$label: Flatpak is not available; install $appid manually"
    return 0
  fi
  if flatpak info "$appid" >/dev/null 2>&1; then
    say "  already installed (flatpak): $label"
    return 0
  fi
  say "  installing Flatpak: $label ($appid)"
  if flatpak install --noninteractive -y flathub "$appid" >/dev/null 2>&1 \
    || {
      flatpak remote-add --user --if-not-exists flathub \
        https://flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 \
        && flatpak install --user --noninteractive -y flathub "$appid" >/dev/null 2>&1
    }; then
    say "  installed (flatpak): $label"
  else
    warn "could not install $appid automatically; install it from Bazaar or run: flatpak install flathub $appid"
  fi
}

install_ostree_packages() {
  say "  immutable/ostree system detected; not using dnf"
  say "  using existing image packages, Flatpak for GUI apps, and Homebrew for CLI tools"

  if have git; then say "  already installed: git"; else brew_install_pkg git; fi
  if have btop; then say "  already installed: btop"; else brew_install_pkg btop; fi
  if have fastfetch; then say "  already installed: fastfetch"; else brew_install_pkg fastfetch; fi
  if have starship; then say "  already installed: starship"; else brew_install_pkg starship; fi

  flatpak_install_app com.brave.Browser "Brave"
  flatpak_install_app io.gitlab.librewolf-community "LibreWolf"
  flatpak_install_app org.qbittorrent.qBittorrent "qBittorrent"
  flatpak_install_app dev.vencord.Vesktop "Vesktop"
  flatpak_install_app org.telegram.desktop "Telegram"

  local -a rpm_ostree_missing=()
  if ! have kitty; then rpm_ostree_missing+=(kitty); fi
  if ! have ghostty; then
    warn "ghostty: not in Fedora/Bazzite repos, Flathub, or Homebrew; install manually if you want it (config is still installed)"
  fi
  if ! have mangohud; then rpm_ostree_missing+=(mangohud); fi
  if ! have kvantummanager && ! rpm_installed kvantum; then rpm_ostree_missing+=(kvantum); fi
  if [ ! -f /usr/share/icons/Papirus-Dark/index.theme ] \
    && [ ! -f "$HOME/.local/share/icons/Papirus-Dark/index.theme" ] \
    && [ ! -f /run/current-system/sw/share/icons/Papirus-Dark/index.theme ]; then
    rpm_ostree_missing+=(papirus-icon-theme)
  else
    say "  already installed: papirus-icon-theme"
  fi
  if ! have plasma-systemmonitor && ! rpm_installed plasma-systemmonitor; then
    rpm_ostree_missing+=(plasma-systemmonitor)
  fi

  if [ ${#rpm_ostree_missing[@]} -gt 0 ]; then
    say "  Missing system packages not available via Flatpak/Brew:"
    say "    ${rpm_ostree_missing[*]}"
    say "  Last resort on Bazzite (layering; needs a reboot and can pause updates):"
    say "    sudo rpm-ostree install ${rpm_ostree_missing[*]}"
    case " ${rpm_ostree_missing[*]} " in
      *" papirus-icon-theme "*)
        say "  Tip: Papirus can also be installed user-level (see README) instead of layering it."
        ;;
    esac
  fi

  if ! have papirus-folders && [ ! -x "$HOME/.local/bin/papirus-folders" ]; then
    warn "papirus-folders not found; teal folder colors will be skipped (install the user-level script; see README)"
  fi
}

case "$DISTRO_FAMILY" in
  arch)
    install_pkg_list pacman "${COMMON_PKGS[@]}" "${DISTRO_PKGS[@]}"
    if install_aur_helper; then
      install_aur_pkg_list "${AUR_PKGS[@]}"
    else
      warn "${AUR_PKGS[*]} need an AUR helper (yay or paru)"
    fi
    ;;
  debian)
    run_as_root apt-get update || warn "apt-get update failed"
    install_pkg_list apt "${COMMON_PKGS[@]}" "${DISTRO_PKGS[@]}" "${EXTRA_PKGS[@]}"
    say "  note: brave-browser/librewolf may require external repos on Debian/Ubuntu"
    ;;
  fedora)
    if [ "$IS_IMMUTABLE" -eq 1 ]; then
      install_ostree_packages
    else
      install_pkg_list dnf "${COMMON_PKGS[@]}" "${DISTRO_PKGS[@]}" "${EXTRA_PKGS[@]}"
      say "  note: brave-browser/librewolf may require COPR/external repos on Fedora"
    fi
    ;;
  opensuse)
    add_packman_repo
    install_pkg_list zypper "${COMMON_PKGS[@]}" "${DISTRO_PKGS[@]}" "${EXTRA_PKGS[@]}"
    install_packman_pkg_list "${PACKMAN_PKGS[@]}"
    say "  note: brave-browser/librewolf may require OBS/external repos on openSUSE"
    ;;
  alpine)
    install_pkg_list apk "${COMMON_PKGS[@]}" "${DISTRO_PKGS[@]}"
    say "  note: some KDE/desktop packages may be unavailable on Alpine"
    ;;
  void)
    install_pkg_list xbps "${COMMON_PKGS[@]}" "${DISTRO_PKGS[@]}"
    say "  note: some packages may be unavailable on Void"
    ;;
  *)
    warn "unknown distro (pm: $PM); install packages manually."
    ;;
esac
say

say "== Installing configs =="
install_path "$SCRIPT_DIR/config/btop/btop.conf" "$HOME/.config/btop/btop.conf"
install_path "$SCRIPT_DIR/config/btop/termina.theme" "$HOME/.config/btop/themes/termina.theme"
install_path "$SCRIPT_DIR/config/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
install_dir_contents "$SCRIPT_DIR/config/kitty/themes" "$HOME/.config/kitty/themes"
install_path "$SCRIPT_DIR/config/starship/starship.toml" "$HOME/.config/starship.toml"
install_path "$SCRIPT_DIR/config/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
install_fastfetch_ascii_logo
install_path "$SCRIPT_DIR/config/MangoHud/MangoHud.conf" "$HOME/.config/MangoHud/MangoHud.conf"
install_path "$SCRIPT_DIR/config/environment.d/99-proton-fsr4.conf" "$HOME/.config/environment.d/99-proton-fsr4.conf"
install_path "$SCRIPT_DIR/config/zed/settings.json" "$HOME/.config/zed/settings.json"
install_path "$SCRIPT_DIR/config/zed/keymap.json" "$HOME/.config/zed/keymap.json"
install_path "$SCRIPT_DIR/config/sunshine-screen.conf" "$HOME/.config/sunshine-screen.conf"
install_path "$SCRIPT_DIR/gtk/Termina" "$HOME/.local/share/themes/Termina"
install_path "$SCRIPT_DIR/cursors/Termina-Morning" "$HOME/.local/share/icons/Termina-Morning"
install_path "$SCRIPT_DIR/cursors/Termina-Night" "$HOME/.local/share/icons/Termina-Night"
# KDE's Pointers KCM scans ~/.icons; keep symlinks there too so Termina shows up.
install_path "$SCRIPT_DIR/cursors/Termina-Morning" "$HOME/.icons/Termina-Morning"
install_path "$SCRIPT_DIR/cursors/Termina-Night" "$HOME/.icons/Termina-Night"
install_path "$SCRIPT_DIR/config/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
install_path "$SCRIPT_DIR/config/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"

# KDE Plasma config files. install_path backs up any existing target as
# *.bak.<timestamp> first, so a previous setup can be restored by renaming it back.
install_path "$SCRIPT_DIR/config/kde/kdeglobals" "$HOME/.config/kdeglobals"
install_path "$SCRIPT_DIR/config/kde/kglobalshortcutsrc" "$HOME/.config/kglobalshortcutsrc"
install_path "$SCRIPT_DIR/config/kde/kcminputrc" "$HOME/.config/kcminputrc"
install_path "$SCRIPT_DIR/config/kde/kscreenlockerrc" "$HOME/.config/kscreenlockerrc"
install_path "$SCRIPT_DIR/config/kde/kwinrc" "$HOME/.config/kwinrc"
install_path "$SCRIPT_DIR/config/kde/plasma-org.kde.plasma.desktop-appletsrc" "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"

# Kwi terminal (Flatpak): Termina palette, Zsh preset and terminal settings.
if flatpak_in_use org.kde.kwi; then
  kwi_config_dir="$HOME/.var/app/org.kde.kwi/config"
  kwi_data_dir="$HOME/.var/app/org.kde.kwi/data/kwi"
  install_copy "$SCRIPT_DIR/config/kwi/kwiterminalrc" "$kwi_config_dir/kwiterminalrc"
  install_copy "$SCRIPT_DIR/config/kwi/color-schemes/termina.colorscheme" "$kwi_data_dir/color-schemes/user/termina.colorscheme"
  install_copy "$SCRIPT_DIR/config/kwi/presets/zsh.preset" "$kwi_data_dir/presets/zsh.preset"
fi

install_path "$SCRIPT_DIR/config/kwin/tabbox/org.kde.windowsmodern.alttab" "$HOME/.local/share/kwin/tabbox/org.kde.windowsmodern.alttab"

# The panel layout points the launcher button at the NixOS snowflake. On other
# distros swap in that distro's logo from Papirus, which the dotfiles already
# install. install_path may have symlinked the file, so materialize a copy first.
launcher_icon="$(launcher_icon_name)"
appletsrc="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
kwinrc="$HOME/.config/kwinrc"

have_btearbuds=0
if [ -d "$HOME/.local/share/plasma/plasmoids/com.local.btearbuds" ] \
  || [ -d /usr/share/plasma/plasmoids/com.local.btearbuds ] \
  || [ -d /run/current-system/sw/share/plasma/plasmoids/com.local.btearbuds ]; then
  have_btearbuds=1
fi
have_kzones=0
if [ -d "$HOME/.local/share/kwin/scripts/kzones" ] \
  || [ -d /usr/share/kwin/scripts/kzones ] \
  || [ -d /run/current-system/sw/share/kwin/scripts/kzones ]; then
  have_kzones=1
fi

if [ "$launcher_icon" != "nix-snowflake-white" ]; then
  materialize_file "$appletsrc"
  sed -i "s|^customButtonImage=.*|customButtonImage=$launcher_icon|" "$appletsrc"
  say "  launcher icon: $launcher_icon"
fi

if [ "$have_btearbuds" -eq 0 ] && [ -f "$appletsrc" ]; then
  materialize_file "$appletsrc"
  if have python3; then
    python3 - "$appletsrc" <<'PY'
import re, sys
from pathlib import Path
conf = Path(sys.argv[1])
out = []
skip = False
for line in conf.read_text().splitlines(keepends=True):
    if line.startswith('['):
        skip = line.startswith('[Containments][2][Applets][39]')
    if not skip:
        out.append(line)
text = ''.join(out)
def reorder(match):
    parts = [part for part in match.group(1).split(';') if part and part != '39']
    return 'AppletOrder=' + ';'.join(parts) + '\n'
text = re.sub(r'(?m)^AppletOrder=([^\n]*)\n?', reorder, text, count=1)
conf.write_text(text)
PY
    say "  panel widget com.local.btearbuds not installed; removed it from the panel layout"
  else
    warn "com.local.btearbuds is not installed; remove applet 39 from $appletsrc manually"
  fi
fi

if [ "$have_kzones" -eq 0 ] && [ -f "$kwinrc" ]; then
  materialize_file "$kwinrc"
  sed -i 's/^kzonesEnabled=true$/kzonesEnabled=false/' "$kwinrc"
  say "  KZones KWin script not installed; disabled kzones (optional)"
fi

install_dir_contents "$SCRIPT_DIR/plasma/color-schemes" "$HOME/.local/share/color-schemes"
install_path "$SCRIPT_DIR/plasma/desktoptheme/termina" "$HOME/.local/share/plasma/desktoptheme/termina"
install_path "$SCRIPT_DIR/assets/sounds/modern-minimal-ui-sounds" "$HOME/.local/share/sounds/modern-minimal-ui-sounds"
install_dir_contents "$SCRIPT_DIR/config/plasma-systemmonitor" "$HOME/.local/share/plasma-systemmonitor"
for wallpaper in "$SCRIPT_DIR/wallpapers"/*; do
  [ -e "$wallpaper" ] || continue
  install_path "$wallpaper" "$HOME/Pictures/Wallpapers/$(basename -- "$wallpaper")"
done

# qBittorrent (Flatpak config/data paths on Bazzite/immutable systems)
qb_flatpak_id="org.qbittorrent.qBittorrent"
qb_uses_flatpak=0
if flatpak_in_use "$qb_flatpak_id"; then
  qb_uses_flatpak=1
  qb_config_dir="$HOME/.var/app/$qb_flatpak_id/config/qBittorrent"
  qb_data_dir="$HOME/.var/app/$qb_flatpak_id/data/qBittorrent"
  migrate_dir_to_flatpak "$HOME/.config/qBittorrent" "$qb_config_dir" "qBittorrent config"
  migrate_dir_to_flatpak "$HOME/.local/share/qBittorrent" "$qb_data_dir" "qBittorrent data"
else
  qb_config_dir="$HOME/.config/qBittorrent"
  qb_data_dir="$HOME/.local/share/qBittorrent"
fi
qb_conf="$qb_config_dir/qBittorrent.conf"
qb_secrets="$SCRIPT_DIR/secrets/qBittorrent.secrets.conf"
if [ ! -e "$qb_conf" ]; then
  install_path "$SCRIPT_DIR/config/qBittorrent/qBittorrent.conf" "$qb_conf"
else
  say "  existing config kept: $qb_conf"
fi
if [ -f "$qb_secrets" ] && have python3; then
  python3 - "$qb_conf" "$qb_secrets" <<'PY'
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
  say "  merged local secrets: $qb_secrets"
fi
if [ "$qb_uses_flatpak" -eq 1 ] && [ -f "$qb_conf" ]; then
  materialize_file "$qb_conf"
  sed -i "s|^FileLogger\\\\Path=.*|FileLogger\\\\Path=$qb_data_dir/logs|" "$qb_conf"
fi
# qBittorrent looks for search plugins in the data dir on newer versions and in
# the config dir on older ones, so keep both in sync.
install_dir_contents "$SCRIPT_DIR/config/qBittorrent/nova3/engines" "$qb_config_dir/nova3/engines"
install_dir_contents "$SCRIPT_DIR/config/qBittorrent/nova3/engines" "$qb_data_dir/nova3/engines"

# Vesktop
vesktop_desktop="$HOME/.local/share/applications/vesktop.desktop"
if flatpak_in_use dev.vencord.Vesktop; then
  vesktop_config_dir="$HOME/.var/app/dev.vencord.Vesktop/config/vesktop"
  migrate_dir_to_flatpak "$HOME/.config/vesktop" "$vesktop_config_dir" "Vesktop config"
else
  vesktop_config_dir="$HOME/.config/vesktop"
fi
mkdir -p -- "$vesktop_config_dir/settings"
install_path "$SCRIPT_DIR/config/vesktop/settings.json" "$vesktop_config_dir/settings.json"
install_path "$SCRIPT_DIR/config/vesktop/settings/quickCss.css" "$vesktop_config_dir/settings/quickCss.css"
install_path "$SCRIPT_DIR/config/vesktop/settings/settings.json" "$vesktop_config_dir/settings/settings.json"
install_path "$SCRIPT_DIR/config/applications/vesktop.desktop" "$vesktop_desktop"
if ! have vesktop && flatpak_in_use dev.vencord.Vesktop; then
  materialize_file "$vesktop_desktop"
  sed -i 's|^Exec=.*|Exec=flatpak run dev.vencord.Vesktop --ozone-platform-hint=auto --enable-blink-features=MiddleClickAutoscroll %U|' "$vesktop_desktop"
  say "  vesktop desktop entry: using Flatpak dev.vencord.Vesktop"
fi

# Sable
install_path "$SCRIPT_DIR/assets/sable/termina.sable.css" "$HOME/.local/share/sable-themes/termina.sable.css"

# Telegram theme
if flatpak_in_use org.telegram.desktop; then
  telegram_data_dir="$HOME/.var/app/org.telegram.desktop/data/TelegramDesktop"
  migrate_dir_to_flatpak "$HOME/.local/share/TelegramDesktop" "$telegram_data_dir" "Telegram data"
else
  telegram_data_dir="$HOME/.local/share/TelegramDesktop"
fi
install_path "$SCRIPT_DIR/assets/telegram/Termina.tdesktop-theme" "$telegram_data_dir/tdata/themes/Termina.tdesktop-theme"

# Brave policies (system-wide). Flatpak Brave has --filesystem=host-etc and its
# launcher links /etc/brave/policies into the sandbox, so this path works too.
install_system_file "$SCRIPT_DIR/config/brave/policies/termina.json" "/etc/brave/policies/managed/termina.json"
# Migrate the native Brave profile and certificate DB to the Flatpak locations.
if flatpak_in_use com.brave.Browser; then
  migrate_dir_to_flatpak "$HOME/.config/BraveSoftware" "$HOME/.var/app/com.brave.Browser/config/BraveSoftware" "Brave profile"
  migrate_dir_to_flatpak "$HOME/.pki" "$HOME/.var/app/com.brave.Browser/.pki" "Brave NSS certificates"
fi

# Helium policies (system-wide, Chromium policy path).
install_system_file "$SCRIPT_DIR/config/helium/policies/termina.json" "/etc/chromium/policies/managed/termina.json"
# Helium per-profile flags (Local State). Merge instead of replacing the file;
# it contains profile state that is not shipped in the dotfiles.
helium_local_state="$HOME/.config/net.imput.helium/Local State"
if [ -f "$helium_local_state" ]; then
  if pgrep -x helium >/dev/null 2>&1; then
    warn "Helium is running; skipping profile flags (close Helium and re-run to apply)"
  elif have python3; then
    ts="$(date +%Y%m%d-%H%M%S)"
    cp -a -- "$helium_local_state" "${helium_local_state}.bak.${ts}"
    say "  backed up: $helium_local_state -> ${helium_local_state}.bak.${ts}"
    python3 - "$helium_local_state" "$SCRIPT_DIR/config/helium/flags.json" <<'PY'
import json
import os
import sys

target, flags_path = sys.argv[1], sys.argv[2]
with open(target) as f:
    state = json.load(f)
with open(flags_path) as f:
    wanted = json.load(f)["browser"]["enabled_labs_experiments"]
browser = state.setdefault("browser", {})
current = browser.get("enabled_labs_experiments", [])
names = {token.split("@", 1)[0] for token in wanted}
current = [token for token in current if token.split("@", 1)[0] not in names]
current.extend(wanted)
browser["enabled_labs_experiments"] = current
tmp = target + ".termina-tmp"
with open(tmp, "w") as f:
    json.dump(state, f, separators=(",", ":"))
os.replace(tmp, target)
PY
    say "  installed: $helium_local_state flags"
  else
    warn "python3 not found; skipping Helium profile flags"
  fi
else
  warn "Helium profile not found; launch Helium once, then re-run to apply flags"
fi

# Ladybird sanitized settings template (profile data is not included).
if pgrep -x ladybird-hub >/dev/null 2>&1 || pgrep -x ladybird >/dev/null 2>&1; then
  warn "Ladybird is running; skipping Settings.json (close Ladybird and re-run to apply)"
else
  install_copy "$SCRIPT_DIR/config/ladybird/Settings.json" "$HOME/.config/Ladybird/Profiles/default/Settings.json"
fi

# LibreWolf
install_system_file "$SCRIPT_DIR/config/librewolf/policies.json" "/etc/librewolf/policies/policies.json"

# LibreWolf Flatpak stores the ~/.librewolf profile under .var/app because of --persist=.librewolf.
lw_bases=("$HOME/.librewolf")
if flatpak_in_use io.gitlab.librewolf-community; then
  lw_flatpak_base="$HOME/.var/app/io.gitlab.librewolf-community/.librewolf"
  if [ -d "$HOME/.librewolf" ]; then
    mkdir -p -- "$lw_flatpak_base"
    if [ ! -e "$lw_flatpak_base/profiles.ini" ]; then
      say "  copying LibreWolf profile to Flatpak path"
      cp -a --no-clobber -- "$HOME/.librewolf"/. "$lw_flatpak_base"/ || warn "could not fully copy the LibreWolf profile"
    else
      warn "LibreWolf: both native $HOME/.librewolf and Flatpak $lw_flatpak_base exist; leaving them untouched"
    fi
  fi
  lw_bases+=("$lw_flatpak_base")
fi

# LibreWolf user.js - install into default profile if found, otherwise default
for lw_base in "${lw_bases[@]}"; do
  lw_profile=""
  if [ -f "$lw_base/profiles.ini" ]; then
    lw_profile="$(awk -F= '/^Default=/{print $2; exit}' "$lw_base/profiles.ini" || true)"
    if [ -n "$lw_profile" ] && [ -d "$lw_base/$lw_profile" ]; then
      lw_profile="$lw_base/$lw_profile"
    else
      lw_profile=""
    fi
  fi
  if [ -z "$lw_profile" ]; then
    lw_profile="$(find "$lw_base" -maxdepth 1 -type d -name '*.default*' 2>/dev/null | head -n1 || true)"
  fi
  if [ -z "$lw_profile" ]; then
    lw_profile="$lw_base/default"
    mkdir -p -- "$lw_profile"
  fi
  install_path "$SCRIPT_DIR/config/librewolf/user.js" "$lw_profile/user.js"
done

# Give Flatpaks access to the custom GTK theme/cursors and GTK settings.
if have flatpak; then
  say "== Flatpak theming overrides =="
  flatpak override --user \
    --filesystem=xdg-config/gtk-3.0:ro \
    --filesystem=xdg-config/gtk-4.0:ro \
    --filesystem=xdg-data/themes:ro \
    --filesystem=xdg-data/icons:ro \
    || warn "failed to set Flatpak theme/icon overrides; add them with Flatseal or flatpak override"
  say "  applied user Flatpak overrides for GTK theme/icon access"
fi

pf="$(command -v papirus-folders || true)"
if [ -z "$pf" ] && [ -x "$HOME/.local/bin/papirus-folders" ]; then
  pf="$HOME/.local/bin/papirus-folders"
fi
if [ -n "$pf" ]; then
  say "== Applying Papirus teal folders =="
  "$pf" -C teal --theme Papirus-Dark -o || warn "failed to apply Papirus-Dark teal folders"
  "$pf" -C teal --theme Papirus -o || warn "failed to apply Papirus teal folders"
else
  say "  papirus-folders not found; skipping Papirus teal folders"
fi

if have plasma-apply-desktoptheme; then
  say "== Applying termina Plasma style =="
  plasma-apply-desktoptheme termina || warn "failed to apply the termina Plasma style"
fi
if have plasma-apply-colorscheme; then
  plasma-apply-colorscheme Termina || warn "failed to apply the Termina color scheme"
fi
if have plasma-apply-cursortheme; then
  say "== Applying the Termina Night cursor =="
  plasma-apply-cursortheme Termina-Night --size 24 || warn "failed to apply the Termina Night cursor"
fi

say
say "Done. Backups (*.bak.*) were created before replacements where needed."
say "Note: to revert a file, move its matching *.bak.<timestamp> backup back into place."
say
say "Reboot (or log out and back in) so everything applies correctly."
