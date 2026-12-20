#!/usr/bin/env bash
set -euo pipefail

# Applies the Closs palette to VS Code, Vesktop, Zen Browser, Spicetify, and Obsidian.
# Called automatically by install.sh, and safe to re-run anytime after first launching
# Zen Browser, Spotify, or Obsidian so newly created profiles/vaults pick up the theme.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

info() { printf "\033[1;32m==>\033[0m %s\n" "$*"; }
warn() { printf "\033[1;33m  !\033[0m %s\n" "$*"; }

# ── 1. VS Code (Code & Code - OSS) ──────────────────────────────────────────
info "Installing Closs theme extension for VS Code..."
for ext_root in "$HOME/.vscode/extensions" "$HOME/.vscode-oss/extensions"; do
  mkdir -p "$ext_root"
  rm -rf "$ext_root/local.closs-theme-1.0.0"
  cp -r "$REPO_DIR/extras/vscode-closs-theme" "$ext_root/local.closs-theme-1.0.0"
done

if command -v jq >/dev/null 2>&1; then
  for cfg_dir in "$HOME/.config/Code/User" "$HOME/.config/Code - OSS/User"; do
    if [ -d "$cfg_dir" ] || [ "$cfg_dir" = "$HOME/.config/Code/User" ]; then
      mkdir -p "$cfg_dir"
      settings="$cfg_dir/settings.json"
      [ -f "$settings" ] || echo "{}" > "$settings"
      tmp="$(mktemp)"
      if jq '.["workbench.colorTheme"] = "Closs"' "$settings" > "$tmp" 2>/dev/null; then
        mv "$tmp" "$settings"
      else
        rm -f "$tmp"
      fi
    fi
  done
fi

# ── 2. Vesktop ──────────────────────────────────────────────────────────────
info "Enabling Closs theme in Vesktop..."
mkdir -p "$HOME/.config/vesktop/themes" "$HOME/.config/vesktop/settings"
cp -f "$REPO_DIR/config/vesktop/themes/closs.theme.css" "$HOME/.config/vesktop/themes/closs.theme.css"

vesktop_settings="$HOME/.config/vesktop/settings/settings.json"
if command -v jq >/dev/null 2>&1; then
  [ -f "$vesktop_settings" ] || echo "{}" > "$vesktop_settings"
  tmp="$(mktemp)"
  if jq '.enabledThemes = ((.enabledThemes // []) + ["closs.theme.css"] | unique)' "$vesktop_settings" > "$tmp" 2>/dev/null; then
    mv "$tmp" "$vesktop_settings"
  else
    rm -f "$tmp"
  fi
fi

# ── 3. Zen Browser ──────────────────────────────────────────────────────────
apply_zen_profile() {
  local prof="$1"
  mkdir -p "$prof/chrome"
  cp -f "$REPO_DIR/extras/zen/chrome/userChrome.css" "$prof/chrome/userChrome.css"
  cp -f "$REPO_DIR/extras/zen/chrome/userContent.css" "$prof/chrome/userContent.css"

  # Merge Closs prefs into user.js without wiping other custom user_pref lines
  if [ -f "$prof/user.js" ]; then
    grep -vE 'toolkit\.legacyUserProfileCustomizations\.stylesheets|zen\.theme\.accent-color|zen\.view\.grey-out-inactive-windows|zen\.widget\.linux\.transparency|browser\.theme\.(content|toolbar)-theme|layout\.css\.prefers-color-scheme\.content-override|ui\.systemUsesDarkTheme' \
      "$prof/user.js" > "$prof/user.js.tmp" || true
    cat "$REPO_DIR/extras/zen/user.js" >> "$prof/user.js.tmp"
    mv "$prof/user.js.tmp" "$prof/user.js"
  else
    cp -f "$REPO_DIR/extras/zen/user.js" "$prof/user.js"
  fi
  info "Applied Closs theme to Zen profile: $prof"
}

zen_applied=0
for zen_root in "$HOME/.zen" "$HOME/.config/zen"; do
  if [ -f "$zen_root/profiles.ini" ]; then
    while IFS='=' read -r key val; do
      if [ "$key" = "Path" ] && [ -n "$val" ]; then
        if [[ "$val" = /* ]]; then
          target="$val"
        else
          target="$zen_root/$val"
        fi
        if [ -d "$target" ]; then
          apply_zen_profile "$target"
          zen_applied=1
        fi
      fi
    done < "$zen_root/profiles.ini"
  fi
done
if [ "$zen_applied" -eq 0 ]; then
  warn "Zen Browser profile not created yet — launch Zen once, then re-run ./scripts/apply-app-themes.sh"
fi

# ── 4. Spicetify (Spotify) ──────────────────────────────────────────────────
if command -v spicetify >/dev/null 2>&1; then
  info "Configuring Spicetify Closs theme..."
  spicetify config current_theme Closs color_scheme Closs inject_css 1 replace_colors 1 overwrite_assets 0 >/dev/null 2>&1 || true
  spicetify config extensions closs.js >/dev/null 2>&1 || true
  if [ -d /opt/spotify ] && [ -w /opt/spotify ] && [ -f "$HOME/.config/spotify/prefs" ]; then
    spicetify backup apply >/dev/null 2>&1 || warn "Run 'spicetify backup apply' after logging into Spotify once."
  else
    warn "After installing & logging into Spotify once, run: sudo chmod a+wr /opt/spotify -R && spicetify backup apply"
  fi
fi

# ── 5. Obsidian ─────────────────────────────────────────────────────────────
apply_obsidian_vault() {
  local vault="$1"
  [ -d "$vault/.obsidian" ] || return 0
  mkdir -p "$vault/.obsidian/snippets"
  cp -f "$REPO_DIR/extras/obsidian/closs.css" "$vault/.obsidian/snippets/closs.css"

  local app_json="$vault/.obsidian/appearance.json"
  if command -v jq >/dev/null 2>&1; then
    [ -f "$app_json" ] || echo "{}" > "$app_json"
    local tmp
    tmp="$(mktemp)"
    if jq '
      .enabledCssSnippets = ((.enabledCssSnippets // []) + ["closs"] | unique)
      | .accentColor = "#b4bea4"
      | .interfaceFontFamily = "SF Compact Display"
      | .theme = "obsidian"
    ' "$app_json" > "$tmp" 2>/dev/null; then
      mv "$tmp" "$app_json"
    else
      rm -f "$tmp"
    fi
  fi
  info "Applied Closs snippet to Obsidian vault: $vault"
}

if [ -f "$HOME/.config/obsidian/obsidian.json" ] && command -v jq >/dev/null 2>&1; then
  while IFS= read -r vault_path; do
    [ -n "$vault_path" ] && apply_obsidian_vault "$vault_path"
  done < <(jq -r '.vaults // {} | .[].path // empty' "$HOME/.config/obsidian/obsidian.json" 2>/dev/null)
fi
[ -d "$HOME/Documents/Vault/.obsidian" ] && apply_obsidian_vault "$HOME/Documents/Vault"

info "App themes configured!"
