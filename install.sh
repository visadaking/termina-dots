#!/usr/bin/env bash
set -euo pipefail

# termina-dots installer
# Installs all dotfiles, backs up existing targets as *.bak.<timestamp>.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MODE="link" # symlink by default

say() { printf '%s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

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
say "pm:     $PM"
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
    install_pkg_list dnf "${COMMON_PKGS[@]}" "${DISTRO_PKGS[@]}" "${EXTRA_PKGS[@]}"
    say "  note: brave-browser/librewolf may require COPR/external repos on Fedora"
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
install_path "$SCRIPT_DIR/config/ghostty/config" "$HOME/.config/ghostty/config"
install_path "$SCRIPT_DIR/config/starship/starship.toml" "$HOME/.config/starship.toml"
install_path "$SCRIPT_DIR/config/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
install_path "$SCRIPT_DIR/config/MangoHud/MangoHud.conf" "$HOME/.config/MangoHud/MangoHud.conf"
install_path "$SCRIPT_DIR/gtk/Termina" "$HOME/.local/share/themes/Termina"
install_path "$SCRIPT_DIR/cursors/Termina-Morning" "$HOME/.local/share/icons/Termina-Morning"
install_path "$SCRIPT_DIR/cursors/Termina-Night" "$HOME/.local/share/icons/Termina-Night"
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

# The panel layout points the launcher button at the NixOS snowflake. On other
# distros swap in that distro's logo from Papirus, which the dotfiles already
# install. install_path may have symlinked the file, so materialize a copy first.
launcher_icon="$(launcher_icon_name)"
appletsrc="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
if [ "$launcher_icon" != "nix-snowflake-white" ]; then
  if [ -L "$appletsrc" ]; then
    cp --dereference -- "$appletsrc" "$appletsrc.termina-tmp"
    mv -- "$appletsrc.termina-tmp" "$appletsrc"
  fi
  sed -i "s|^customButtonImage=.*|customButtonImage=$launcher_icon|" "$appletsrc"
  say "  launcher icon: $launcher_icon"
fi

install_dir_contents "$SCRIPT_DIR/plasma/color-schemes" "$HOME/.local/share/color-schemes"
install_path "$SCRIPT_DIR/plasma/desktoptheme/termina" "$HOME/.local/share/plasma/desktoptheme/termina"
install_path "$SCRIPT_DIR/assets/sounds/modern-minimal-ui-sounds" "$HOME/.local/share/sounds/modern-minimal-ui-sounds"
install_dir_contents "$SCRIPT_DIR/config/plasma-systemmonitor" "$HOME/.local/share/plasma-systemmonitor"
install_dir_contents "$SCRIPT_DIR/wallpapers" "$HOME/Pictures/Wallpapers"
install_dir_contents "$SCRIPT_DIR/assets/live-wallpapers" "$HOME/Videos/Live Wallpapers"

# qBittorrent
qb_conf="$HOME/.config/qBittorrent/qBittorrent.conf"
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
install_dir_contents "$SCRIPT_DIR/config/qBittorrent/nova3/engines" "$HOME/.config/qBittorrent/nova3/engines"

# Vesktop
mkdir -p -- "$HOME/.config/vesktop/settings"
install_path "$SCRIPT_DIR/config/vesktop/settings.json" "$HOME/.config/vesktop/settings.json"
install_path "$SCRIPT_DIR/config/vesktop/settings/quickCss.css" "$HOME/.config/vesktop/settings/quickCss.css"
install_path "$SCRIPT_DIR/config/vesktop/settings/settings.json" "$HOME/.config/vesktop/settings/settings.json"
install_path "$SCRIPT_DIR/config/applications/vesktop.desktop" "$HOME/.local/share/applications/vesktop.desktop"

# Sable
install_path "$SCRIPT_DIR/assets/sable/termina.sable.css" "$HOME/.local/share/sable-themes/termina.sable.css"
install_path "$SCRIPT_DIR/assets/telegram/Termina.tdesktop-theme" "$HOME/.local/share/TelegramDesktop/tdata/themes/Termina.tdesktop-theme"

# Brave policies (system-wide)
install_system_file "$SCRIPT_DIR/config/brave/policies/termina.json" "/etc/brave/policies/managed/termina.json"

# LibreWolf
install_system_file "$SCRIPT_DIR/config/librewolf/policies.json" "/etc/librewolf/policies/policies.json"

# LibreWolf user.js - install into default profile if found, otherwise ~/.librewolf/default
lw_base="$HOME/.librewolf"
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

if have papirus-folders; then
  say "== Applying Papirus teal folders =="
  papirus-folders -C teal --theme Papirus-Dark -o || warn "failed to apply Papirus-Dark teal folders"
  papirus-folders -C teal --theme Papirus -o || warn "failed to apply Papirus teal folders"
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
