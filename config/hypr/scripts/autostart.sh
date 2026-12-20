#!/usr/bin/env bash
# Closs Hyprland Session Autostart (CachyOS)

# 1. Propagate Wayland & Hyprland session variables to D-Bus and systemd user services
#    BEFORE launching Quickshell so GlobalShortcuts, icons, and portals work immediately.
dbus-update-activation-environment --systemd --all 2>/dev/null || \
  dbus-update-activation-environment --systemd \
    WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE \
    HYPRLAND_INSTANCE_SIGNATURE PATH QT_QPA_PLATFORMTHEME \
    XCURSOR_THEME XCURSOR_SIZE

systemctl --user import-environment \
  WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE \
  HYPRLAND_INSTANCE_SIGNATURE PATH QT_QPA_PLATFORMTHEME \
  XCURSOR_THEME XCURSOR_SIZE 2>/dev/null || true

# 2. Ensure default lock-screen wallpaper link exists on first boot
mkdir -p "$HOME/.cache/closs"
if [ ! -e "$HOME/.cache/closs/lock-wallpaper" ] && [ -f "$HOME/Pictures/wallpapers/bedroom.jpg" ]; then
  ln -sfn "$HOME/Pictures/wallpapers/bedroom.jpg" "$HOME/.cache/closs/lock-wallpaper"
fi

# 3. Unlock / start Secret Service keyring if available
if command -v gnome-keyring-daemon >/dev/null 2>&1; then
  eval "$(gnome-keyring-daemon --start --components=secrets 2>/dev/null)" || true
  export SSH_AUTH_SOCK
fi

# 4. Start Closs Quickshell island (handles bar/notch, notifications, OSD, polkit, wallpaper, tray)
if systemctl --user list-unit-files closs.service >/dev/null 2>&1; then
  systemctl --user restart closs.service
else
  pgrep -f "qs -c closs" >/dev/null 2>&1 || qs -c closs &
fi

# 5. Start Hypridle
if systemctl --user list-unit-files hypridle.service >/dev/null 2>&1; then
  systemctl --user start hypridle.service
else
  pgrep -x hypridle >/dev/null 2>&1 || hypridle &
fi

# 6. Clipboard history watchers (cliphist)
if command -v cliphist >/dev/null 2>&1 && command -v wl-paste >/dev/null 2>&1; then
  pgrep -f "wl-paste --type text --watch cliphist store" >/dev/null 2>&1 || \
    wl-paste --type text --watch cliphist store &
  pgrep -f "wl-paste --type image --watch cliphist store" >/dev/null 2>&1 || \
    wl-paste --type image --watch cliphist store &
fi

# 7. KDE Connect daemon (for the Closs island's Phone link)
if [ -x /usr/lib/kdeconnectd ]; then
  pgrep -x kdeconnectd >/dev/null 2>&1 || /usr/lib/kdeconnectd &
fi
