# Closs — Hyprland + Quickshell Rice for CachyOS

A cohesive, Apple-dark inspired **Hyprland** desktop rice ported natively to **CachyOS** (Arch Linux).

A single morphing **Quickshell Dynamic Island ("Closs")** replaces Waybar, Rofi, Mako, OSD scripts, the system tray, wallpaper daemon, and Polkit authentication agent — paired with a unified graphite + muted-sage palette across every terminal, editor, toolkit, and desktop app.

---

## Included Components

- **Compositor, Lock & Idle**: Hyprland (`config/hypr/hyprland.conf`), Hyprlock, Hypridle, Hyprsunset, Hyprtoolkit
- **Desktop Shell (`Closs`)**: Quickshell QML Dynamic Island (`config/quickshell/closs`) — Notch or Floating Pill mode, App Launcher (`=calc` & `>cmd` modes), Control Centre (Wi-Fi, Focus/DND, Bluetooth, Night Light, dynamic Refresh Rate toggle, Pomodoro, KDE Connect Phone link, Power Profiles, Tray, Brightness & PipeWire Volume sliders, MPRIS Media, Notifications), Calendar, Clipboard History (`cliphist`), Wallpaper Picker with cross-fade, Polkit prompt, and Power Menu
- **Terminal & CLI**: Kitty, Zsh (`zsh-autosuggestions` + `zsh-syntax-highlighting` + `direnv`), Tmux (top flat bar + `Alt+i` floating popup + seamless `Ctrl+h/j/k/l` Neovim navigation), Neovim (`lazy.nvim` self-bootstrapping Base16 Closs config), Yazi (`y` wrapper), Fastfetch
- **Toolkits & Viewers**: GTK 3 (`adw-gtk3-dark`) & GTK 4 / `libadwaita`, Qt5/Qt6 (`qt5ct`/`qt6ct` Fusion Closs palette), Fontconfig (`SF Compact Display`, `SF Compact Rounded`, `Terminess Nerd Font`, `Material Symbols Rounded`), `Bibata-Modern-Classic` cursor, `Papirus-Dark` icons, Swayimg, Zathura
- **App Themes**: VS Code (`Closs` extension), Zen Browser (`userChrome.css` + `userContent.css`), Vesktop (`closs.theme.css`), Spicetify (`Closs` glass vibrancy theme + `closs.js`), and Obsidian (`closs.css` snippet)

---

## Quick Install on CachyOS

Clone or copy this repository onto your CachyOS machine and run:

```bash
chmod +x install.sh
./install.sh
```

### Installer Flags

- `./install.sh` — Full installation (**automatically removes preinstalled CachyOS Noctalia shell** packages/services/configs, installs `pacman` + `paru`/`yay` packages, backs up & deploys dotfiles, configures GTK/Qt/Fonts/services, applies app themes, and hot-launches Closs if run inside Hyprland)
- `./install.sh --no-extra-apps` — Wipe Noctalia and install core desktop, terminal, and toolkit packages + all dotfiles, without installing Zen Browser / Vesktop / VS Code / Obsidian / Spotify
- `./install.sh --dotfiles-only` — Stop/wipe Noctalia user configs/services and deploy Closs dotfiles & themes (skip package installation/removal)

Any pre-existing configs in `~/.config` or `~/` are automatically backed up to `~/.config-backup-closs-<timestamp>/`.

---

## Post-Install Tips

1. **Monitors & Scaling**: Multi-monitor layouts, explicit refresh rates, or fractional scaling live in `~/.config/hypr/monitors.conf` (preserved across re-runs of `install.sh`).
2. **First-Run App Profiles**: Zen Browser, Spotify, and Obsidian create their profile/vault folders on first launch. After opening them once, run:
   ```bash
   ./scripts/apply-app-themes.sh
   ```
   *(For Spicetify on Arch/CachyOS, after logging into Spotify once: `sudo chmod a+wr /opt/spotify -R && spicetify backup apply`.)*
3. **Lock Screen Avatar**: Replace `~/.config/hypr/face.jpg` with your own square avatar image.
4. **Wallpapers**: Drop any `.jpg`, `.png`, or `.webp` images into `~/Pictures/wallpapers/` — they appear automatically in the Island wallpaper picker (`Super + G`).

---

## Keybindings (`Super` = `$mod`)

| Keybind | Action |
| :--- | :--- |
| `Super + Return` | Open Kitty terminal |
| `Super + B` | Open Zen Browser |
| `Super + Y` | Open Nautilus file manager |
| `Super + D` | Toggle Closs App Launcher (`=12*4` calculator, `>cmd` shell runner) |
| `Super + A` | Toggle Closs Control Centre |
| `Super + S` | Toggle Closs Dashboard (Media + Week strip) |
| `Super + V` | Toggle Clipboard History |
| `Super + N` | Toggle Calendar |
| `Super + '` | Toggle Pomodoro Timer |
| `Super + G` | Toggle Wallpaper Picker |
| `Super + X` | Toggle System Tray |
| `Super + M` | Lock Screen (`hyprlock`) |
| `Super + Escape` | Power Menu |
| `Super + Shift + Escape` | Exit Hyprland |
| `Super + P` | Close active window |
| `Super + U` / `Super + Space` | Toggle floating / switch focus between tiled & floating |
| `Super + I` | Toggle fullscreen |
| `Super + O` | Flip split orientation |
| `Super + H/J/K/L` (or Arrows) | Move focus (`+ Shift` to move window) |
| `Super + Z` | Enter Resize mode (`H/J/K/L` or Arrows, `Esc`/`Enter` to exit) |
| `Super + Q/W/E/R/T` | Switch to Workspaces 1–5 (`+ Shift` to move window) |
| `Super + 1..0` | Switch to Workspaces 1–10 (`+ Shift` to move window) |
| `Super + F` / `Super + Shift + F` | Toggle scratchpad / send window to scratchpad |
| `Super + C` / `Super + Shift + C` | Region screenshot / full screenshot to clipboard |
| `Print` | Save full screenshot to `~/Pictures/screenshots/` |
| `Super + Shift + G` | Reload Hyprland config |
