#!/usr/bin/env bash
set -euo pipefail

# ── Closs Hyprland Rice Installer for CachyOS / Arch Linux ──────────────────
# Installs required packages via pacman + paru/yay, backs up any existing
# conflicting configs, deploys the Closs dotfiles, configures GTK/Qt/Fonts/
# systemd services, and applies app themes.
#
# Usage:
#   ./install.sh                  # Full install (packages + configs + app themes)
#   ./install.sh --dotfiles-only  # Only deploy dotfiles & themes (skip pacman/paru)
#   ./install.sh --no-extra-apps  # Skip third-party desktop apps (Spotify/VS Code/Vesktop/Obsidian/Zen)

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config-backup-closs-$(date +%Y%m%d-%H%M%S)"

DOTFILES_ONLY=0
NO_EXTRA_APPS=0

for arg in "$@"; do
  case "$arg" in
    --dotfiles-only) DOTFILES_ONLY=1 ;;
    --no-extra-apps) NO_EXTRA_APPS=1 ;;
    -h|--help)
      sed -n '3,12p' "$0"
      exit 0
      ;;
  esac
done

info()  { printf "\n\033[1;32m==>\033[0m \033[1m%s\033[0m\n" "$*"; }
step()  { printf "\033[1;34m  ->\033[0m %s\n" "$*"; }
warn()  { printf "\033[1;33m  !\033[0m %s\n" "$*"; }
error() { printf "\033[1;31mERROR:\033[0m %s\n" "$*" >&2; exit 1; }

if [ "$(id -u)" -eq 0 ]; then
  error "Do not run install.sh as root. Run it as your regular user (it will prompt for sudo when needed)."
fi

# ── 1. Wipe Preinstalled CachyOS Noctalia Shell ─────────────────────────────
info "Removing preinstalled CachyOS Noctalia shell..."

# Stop & disable any user systemd units for Noctalia
systemctl --user disable --now noctalia.service noctalia-shell.service 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/noctalia.service" \
      "$HOME/.config/systemd/user/noctalia-shell.service" \
      "$HOME/.config/systemd/user/"*.wants/noctalia*.service 2>/dev/null || true
systemctl --user daemon-reload 2>/dev/null || true

# Terminate running Noctalia processes (native v5+ binary or v4 Quickshell)
pkill -x noctalia 2>/dev/null || true
pkill -f "[n]octalia-shell" 2>/dev/null || true
pkill -f "[q]s -c noctalia" 2>/dev/null || true

# Uninstall Noctalia & CachyOS Noctalia meta-packages without removing shared Hyprland deps
if [ "$DOTFILES_ONLY" -eq 0 ]; then
  command -v pacman >/dev/null 2>&1 || error "pacman not found. Are you running on CachyOS / Arch Linux?"

  mapfile -t NOCTALIA_PKGS < <(pacman -Qq 2>/dev/null | grep -E '^(cachyos-hypr-noctalia|cachyos-hyprland-settings|noctalia(-.*)?)$' || true)
  if [ "${#NOCTALIA_PKGS[@]}" -gt 0 ]; then
    step "Uninstalling Noctalia packages: ${NOCTALIA_PKGS[*]}"
    sudo pacman -R --noconfirm "${NOCTALIA_PKGS[@]}" 2>/dev/null || \
      sudo pacman -Rdd --noconfirm "${NOCTALIA_PKGS[@]}" || true
  else
    step "No Noctalia packages found in pacman."
  fi
fi

# Wipe Noctalia configs, Quickshell Noctalia profiles, XDG autostart entries, caches & state
rm -rf "$HOME/.config/noctalia" \
       "$HOME/.config/quickshell/noctalia-shell" \
       "$HOME/.config/quickshell/noctalia" \
       "$HOME/.cache/noctalia" \
       "$HOME/.cache/quickshell/noctalia"* \
       "$HOME/.local/share/noctalia" \
       "$HOME/.local/state/noctalia" \
       "$HOME/.config/autostart/noctalia"*.desktop 2>/dev/null || true
step "Noctalia shell wiped."

# ── 2. Package Installation (CachyOS / Arch) ────────────────────────────────
if [ "$DOTFILES_ONLY" -eq 0 ]; then
  info "Installing official CachyOS / Arch repository packages..."
  PACMAN_PKGS=(
    # Hyprland & Quickshell desktop core
    hyprland
    hyprlock
    hypridle
    hyprsunset
    quickshell
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
    polkit

    # Wayland & Closs island utilities
    wl-clipboard
    cliphist
    grim
    slurp
    playerctl
    brightnessctl
    libnotify
    sound-theme-freedesktop
    jq
    pavucontrol
    blueman
    networkmanager
    bluez
    bluez-utils
    upower
    nautilus
    gvfs
    gvfs-mtp
    dconf
    glib2
    gnome-keyring
    libsecret
    seahorse
    kdeconnect

    # GTK / Qt / Fonts / Icons
    adw-gtk-theme
    papirus-icon-theme
    qt5ct
    qt6ct
    qt5-wayland
    qt6-wayland
    ttf-material-symbols-variable
    ttf-terminus-nerd
    ttf-iosevka-nerd
    ttf-dejavu
    noto-fonts
    noto-fonts-cjk
    noto-fonts-emoji
    fontconfig

    # Terminal, Shell, Multiplexer, Neovim & CLI
    kitty
    zsh
    zsh-autosuggestions
    zsh-syntax-highlighting
    direnv
    tmux
    neovim
    lazygit
    ripgrep
    fd
    fzf
    yazi
    fastfetch
    btop
    ncdu
    tealdeer
    unzip
    7zip
    rsync
    git
    curl
    base-devel

    # Neovim LSP servers
    bash-language-server
    pyright
    typescript-language-server
    lua-language-server
    marksman
    clang

    # Viewers & Media
    swayimg
    zathura
    zathura-pdf-mupdf
    mpv
    ffmpeg
    imagemagick
    yt-dlp
  )

  sudo pacman -S --needed "${PACMAN_PKGS[@]}"
  # Mark all core packages explicit so removing cachyos-hypr-noctalia never leaves Hyprland/Kitty as orphans
  sudo pacman -D --asexplicit "${PACMAN_PKGS[@]}" >/dev/null 2>&1 || true

  # Power profiles support for the Closs island "Power Mode" tile (avoid conflict with tuned-ppd / tlp)
  if ! pacman -Qq power-profiles-daemon tuned-ppd tlp >/dev/null 2>&1; then
    step "Installing power-profiles-daemon for the Closs Power Mode control..."
    sudo pacman -S --needed power-profiles-daemon
  fi

  # Detect or install AUR helper (paru is pre-installed on CachyOS)
  AUR_HELPER=""
  if command -v paru >/dev/null 2>&1; then
    AUR_HELPER="paru"
  elif command -v yay >/dev/null 2>&1; then
    AUR_HELPER="yay"
  else
    step "Installing paru..."
    if ! sudo pacman -S --needed --noconfirm paru 2>/dev/null; then
      tmp_aur="$(mktemp -d)"
      git clone https://aur.archlinux.org/paru-bin.git "$tmp_aur/paru-bin"
      (cd "$tmp_aur/paru-bin" && makepkg -si --noconfirm)
      rm -rf "$tmp_aur"
    fi
    AUR_HELPER="paru"
  fi

  install_aur_pkg() {
    local pkg="$1"
    step "Installing $pkg via $AUR_HELPER..."
    "$AUR_HELPER" -S --needed "$pkg" || warn "Could not install '$pkg' automatically — you can install it manually later with: $AUR_HELPER -S $pkg"
  }

  info "Installing rice fonts, cursors, and Wi-Fi GUI via $AUR_HELPER..."
  install_aur_pkg bibata-cursor-theme-bin
  install_aur_pkg nmgui-bin
  install_aur_pkg apple-fonts

  if [ "$NO_EXTRA_APPS" -eq 0 ]; then
    info "Installing themed desktop applications (Zen Browser, Vesktop, VS Code, Obsidian, Spotify + Spicetify)..."
    sudo pacman -S --needed obsidian || true

    if ! command -v zen-browser >/dev/null 2>&1 && ! command -v zen >/dev/null 2>&1; then
      install_aur_pkg zen-browser-bin
    fi
    if ! command -v vesktop >/dev/null 2>&1; then
      install_aur_pkg vesktop-bin
    fi
    if ! command -v code >/dev/null 2>&1; then
      install_aur_pkg visual-studio-code-bin
    fi
    if ! command -v spotify >/dev/null 2>&1; then
      install_aur_pkg spotify
    fi
    if ! command -v spicetify >/dev/null 2>&1; then
      install_aur_pkg spicetify-cli
    fi
  fi
fi

# ── 3. Backup & Deploy Dotfiles ─────────────────────────────────────────────
info "Deploying Closs configuration files..."
mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/Pictures/wallpapers" "$HOME/Pictures/screenshots"

backup_if_exists() {
  local target="$1"
  local rel="${target#$HOME/}"
  if [ -e "$target" ] || [ -L "$target" ]; then
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp -a "$target" "$BACKUP_DIR/$rel"
    rm -rf "$target"
  fi
}

# Deploy ~/.config/* entries
for item in "$REPO_DIR"/config/*; do
  name="$(basename "$item")"
  dest="$HOME/.config/$name"

  # Preserve existing monitors.conf if user already customized one and re-runs install.sh
  if [ "$name" = "hypr" ] && [ -f "$HOME/.config/hypr/monitors.conf" ]; then
    saved_monitors="$(cat "$HOME/.config/hypr/monitors.conf")"
  else
    saved_monitors=""
  fi

  backup_if_exists "$dest"
  cp -r "$item" "$dest"

  if [ -n "$saved_monitors" ]; then
    printf "%s\n" "$saved_monitors" > "$HOME/.config/hypr/monitors.conf"
  fi
done

# Deploy home dotfiles (~/.zshrc, ~/.gtkrc-2.0, ~/.icons)
for item in "$REPO_DIR"/home/.zshrc "$REPO_DIR"/home/.gtkrc-2.0; do
  name="$(basename "$item")"
  backup_if_exists "$HOME/$name"
  cp -f "$item" "$HOME/$name"
done

mkdir -p "$HOME/.icons/default"
cp -f "$REPO_DIR/home/.icons/default/index.theme" "$HOME/.icons/default/index.theme"

if [ -d "$BACKUP_DIR" ]; then
  step "Backed up previous configs to: $BACKUP_DIR"
fi

# Substitute @HOME@ in qt5ct.conf and qt6ct.conf (QSettings INI does not expand ~ or $HOME)
sed -i "s|@HOME@|$HOME|g" "$HOME/.config/qt5ct/qt5ct.conf" "$HOME/.config/qt6ct/qt6ct.conf"

# Adjust $browser in hyprland.conf & mimeapps.list if Zen executable/desktop uses an alternate name
if ! command -v zen-browser >/dev/null 2>&1 && command -v zen >/dev/null 2>&1; then
  sed -i 's/^\$browser = zen-browser/$browser = zen/' "$HOME/.config/hypr/hyprland.conf"
fi
if [ ! -f /usr/share/applications/zen.desktop ] && [ -f /usr/share/applications/zen-browser.desktop ]; then
  sed -i 's/=zen\.desktop/=zen-browser.desktop/g' "$HOME/.config/mimeapps.list"
fi

# Make Hyprland & helper scripts executable
chmod +x "$HOME/.config/hypr/scripts/"*.sh "$REPO_DIR/scripts/"*.sh

# ── 4. Wallpapers & Lock Screen Cache ───────────────────────────────────────
info "Installing bundled wallpapers..."
cp -n "$REPO_DIR/assets/wallpapers/"* "$HOME/Pictures/wallpapers/" 2>/dev/null || \
  cp -f "$REPO_DIR/assets/wallpapers/"* "$HOME/Pictures/wallpapers/"

mkdir -p "$HOME/.cache/closs"
ln -sfn "$HOME/Pictures/wallpapers/bedroom.jpg" "$HOME/.cache/closs/lock-wallpaper"
[ -f "$HOME/.face" ] || cp -f "$REPO_DIR/assets/face.jpg" "$HOME/.face"

# ── 5. GTK / dconf / Font Cache ─────────────────────────────────────────────
info "Applying GTK / libadwaita dconf preferences & rebuilding font cache..."
if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true
  gsettings set org.gnome.desktop.interface font-name 'SF Compact Display 11' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface document-font-name 'SF Compact Display 11' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface monospace-font-name 'Terminess Nerd Font 12' 2>/dev/null || true
  gsettings set org.gnome.desktop.wm.preferences button-layout '' 2>/dev/null || true
  gsettings set org.gnome.nautilus.preferences default-folder-viewer 'list-view' 2>/dev/null || true
  gsettings set org.gnome.nautilus.preferences show-image-thumbnails 'always' 2>/dev/null || true
  gsettings set org.gnome.nautilus.list-view default-zoom-level 'small' 2>/dev/null || true
fi

command -v fc-cache >/dev/null 2>&1 && fc-cache -f >/dev/null 2>&1 || true

# ── 6. System & User Services ───────────────────────────────────────────────
info "Configuring systemd services..."
if [ "$DOTFILES_ONLY" -eq 0 ]; then
  sudo systemctl enable --now NetworkManager.service 2>/dev/null || true
  sudo systemctl enable --now upower.service 2>/dev/null || true
  sudo systemctl enable --now bluetooth.service 2>/dev/null || true

  if pacman -Qq power-profiles-daemon >/dev/null 2>&1; then
    sudo systemctl enable --now power-profiles-daemon.service 2>/dev/null || true
  elif pacman -Qq tuned-ppd >/dev/null 2>&1; then
    sudo systemctl enable --now tuned-ppd.service 2>/dev/null || true
  fi

  # If no display manager is enabled yet (minimal CLI CachyOS install), offer Ly
  if [ ! -e /etc/systemd/system/display-manager.service ]; then
    warn "No display manager detected."
    read -r -p "  Install and enable 'ly' TUI display manager? [y/N] " ans || ans="n"
    if [[ "$ans" =~ ^[Yy]$ ]]; then
      sudo pacman -S --needed ly
      sudo systemctl enable ly.service
    fi
  fi
fi

systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable closs.service 2>/dev/null || true

# If running live inside Hyprland right now, reload Hyprland and start Closs immediately
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
  info "Active Hyprland session detected — reloading Hyprland and launching Closs island..."
  hyprctl reload >/dev/null 2>&1 || true
  "$HOME/.config/hypr/scripts/autostart.sh" >/dev/null 2>&1 &
fi

# ── 7. Apply App Themes (VS Code, Vesktop, Zen, Spicetify, Obsidian) ────────
info "Applying Closs themes to desktop apps..."
"$REPO_DIR/scripts/apply-app-themes.sh"

# ── 8. Set Zsh as Default Login Shell ───────────────────────────────────────
if command -v zsh >/dev/null 2>&1 && [ "${SHELL:-}" != "/usr/bin/zsh" ] && [ "${SHELL:-}" != "/bin/zsh" ]; then
  info "Setting Zsh as default login shell..."
  chsh -s /usr/bin/zsh || warn "Could not change shell automatically; run: chsh -s /usr/bin/zsh"
fi

printf "\n\033[1;32m✔ Closs Hyprland Rice is ready for CachyOS!\033[0m\n"
printf "  • Log out and select \033[1mHyprland\033[0m in your display manager (or run \033[1mHyprland\033[0m from a TTY).\n"
printf "  • Edit monitor layout/refresh/scale anytime in \033[1m~/.config/hypr/monitors.conf\033[0m.\n"
printf "  • After first opening Zen Browser, Spotify, or Obsidian, run \033[1m./scripts/apply-app-themes.sh\033[0m.\n\n"
