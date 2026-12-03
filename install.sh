#!/usr/bin/env bash
# install.sh
#
# Fresh minimal Arch install -> Hyprland + Noctalia v5 desktop shell (with Spicetify).
# Noctalia v5 is a native Wayland shell (no Quickshell/QML), so no Qt shell deps here.
# File manager: Luciole (noctalia-dev/luciole).
# Packages live in packages/*.txt, configs in config/, system files in system/.
#
# Optional env vars:
#   OVERWRITE=0           keep existing config files (default is 1: back up to .bak and overwrite)
#   REVIEW=1              let yay prompt instead of --noconfirm
#   GPU=amd|nvidia|intel  override GPU detection

set -euo pipefail

if [[ $EUID -eq 0 ]]; then
    echo "Run this as your normal user, not root." >&2
    exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$HOME/.cache/noctalia-install"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
OVERWRITE="${OVERWRITE:-1}"
mkdir -p "$BUILD_DIR"

CONFIRM="--noconfirm"
[[ "${REVIEW:-0}" == "1" ]] && CONFIRM=""

# --- helpers ---

install_pkg() {
    yay -S --needed $CONFIRM "$@"
}

# Read a package list: one package per line, '#' starts a comment.
read_list() {
    sed 's/#.*//; s/[[:space:]]*$//' "$1" | grep -v '^$' || true
}

install_list() {
    local pkgs
    mapfile -t pkgs < <(read_list "$1")
    install_pkg "${pkgs[@]}"
}

# deploy <src> <dest>: copy a file. If dest exists and differs, back it up and
# overwrite when OVERWRITE=1, otherwise leave it alone.
deploy() {
    local src="$1" dest="$2"
    mkdir -p "$(dirname "$dest")"
    if [[ -e "$dest" ]]; then
        cmp -s "$src" "$dest" && return 0
        if [[ "$OVERWRITE" == "1" ]]; then
            mv "$dest" "$dest.bak"
            echo "    Backed up $dest to $dest.bak"
        else
            echo "    Skipped (exists): $dest"
            return 0
        fi
    fi
    cp "$src" "$dest"
    echo "    Installed: $dest"
}

# --- 0. pacman + base ---

echo "==> pacman.conf tweaks (Color, ParallelDownloads, ILoveCandy, multilib for Steam)"
sudo sed -i 's/^#Color/Color/; s/^#ParallelDownloads = 5/ParallelDownloads = 5/' /etc/pacman.conf
grep -q '^ILoveCandy' /etc/pacman.conf || sudo sed -i '/^\[options\]/a ILoveCandy' /etc/pacman.conf
sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf

echo "==> Full system update"
sudo pacman -Syu --noconfirm

echo "==> Base build tools"
sudo pacman -S --needed --noconfirm base-devel git go pciutils

if ! command -v yay &>/dev/null; then
    echo "==> Bootstrapping yay from source"
    rm -rf "$BUILD_DIR/yay"
    git clone --depth=1 https://aur.archlinux.org/yay.git "$BUILD_DIR/yay"
    (cd "$BUILD_DIR/yay" && makepkg -si --noconfirm)
fi

# --- 1. GPU detection ---

detect_gpu() {
    local info
    info="$(lspci -nn | grep -Ei 'vga|3d|display' || true)"
    if grep -qi 'nvidia' <<<"$info"; then echo nvidia
    elif grep -Eqi 'amd|ati|radeon' <<<"$info"; then echo amd
    elif grep -qi 'intel' <<<"$info"; then echo intel
    else echo none
    fi
}

GPU="${GPU:-$(detect_gpu)}"
echo "==> GPU: $GPU"

GPU_PKGS=(mesa)
case "$GPU" in
    amd)    GPU_PKGS+=(vulkan-radeon lib32-mesa lib32-vulkan-radeon) ;;
    nvidia) GPU_PKGS+=(nvidia-open-dkms nvidia-utils lib32-nvidia-utils libva-nvidia-driver linux-headers) ;;
    intel)  GPU_PKGS+=(vulkan-intel lib32-mesa lib32-vulkan-intel intel-media-driver) ;;
    none)   echo "    No GPU matched, installing mesa only." ;;
esac

# --- 2. Packages ---

echo "==> Graphics drivers"
install_pkg "${GPU_PKGS[@]}"

echo "==> Hyprland, Noctalia, portals, terminal"
install_list "$REPO_DIR/packages/shell.txt"

echo "==> Core apps and system utilities"
install_list "$REPO_DIR/packages/base.txt"

echo "==> Apps"
install_list "$REPO_DIR/packages/apps.txt"

echo "==> Login manager"
install_list "$REPO_DIR/packages/login.txt"

# --- 3. Configs ---

echo "==> Deploying configs from config/"
mkdir -p "$XDG_CONFIG_HOME/hypr"

# GPU environment, loaded by hyprland.lua (regenerated on every run).
cp "$REPO_DIR/gpu/${GPU}.lua" "$XDG_CONFIG_HOME/hypr/gpu-env.lua"

# Hyprland 0.55+ uses Lua. A leftover hyprland.conf would take over.
HYPR_CONF="$XDG_CONFIG_HOME/hypr/hyprland.conf"
if [[ -f "$HYPR_CONF" && "$OVERWRITE" == "1" ]]; then
    mv "$HYPR_CONF" "$HYPR_CONF.bak"
    echo "    Backed up hyprland.conf to hyprland.conf.bak"
fi

while IFS= read -r -d '' f; do
    rel="${f#"$REPO_DIR/config/"}"
    if [[ "$rel" == "hypr/hyprland.lua" && -f "$HYPR_CONF" ]]; then
        echo "    Found hyprland.conf; leaving Hyprland config alone (OVERWRITE=0)."
        continue
    fi
    deploy "$f" "$XDG_CONFIG_HOME/$rel"
done < <(find "$REPO_DIR/config" -type f -print0)

# --- 4. SDDM login theme driven by Noctalia's colours ---
# SDDM can't read your home directory, so Noctalia renders a theme.conf from a
# user template into ~/.cache/noctalia-sddm/ and a post_hook copies it into the
# theme dir whenever the scheme/wallpaper changes.
# Needs one manual step after first login: Noctalia Settings -> Color Scheme ->
# Templates -> Advanced -> enable "User templates".

echo "==> SDDM theme"
SDDM_THEME_DIR="/usr/share/sddm/themes/noctalia"
RENDER_DIR="$HOME/.cache/noctalia-sddm"
NOCTALIA_DIR="$XDG_CONFIG_HOME/noctalia"
mkdir -p "$RENDER_DIR"

sudo mkdir -p "$SDDM_THEME_DIR" /etc/sddm.conf.d
sudo install -m 644 "$REPO_DIR/system/sddm/Main.qml" "$SDDM_THEME_DIR/Main.qml"
sudo install -m 644 "$REPO_DIR/system/sddm/metadata.desktop" "$SDDM_THEME_DIR/metadata.desktop"
sudo install -m 644 "$REPO_DIR/system/sddm/10-theme.conf" /etc/sddm.conf.d/10-theme.conf
# theme.conf is the only file the hook rewrites, so make just that file yours.
sudo install -m 644 "$REPO_DIR/system/sddm/theme.conf" "$SDDM_THEME_DIR/theme.conf"
sudo chown "$USER" "$SDDM_THEME_DIR/theme.conf"

# Register the Noctalia user template (the template file itself comes from config/).
USER_TEMPLATES="$NOCTALIA_DIR/user-templates.toml"
mkdir -p "$NOCTALIA_DIR"
touch "$USER_TEMPLATES"
if ! grep -q '^\[templates.sddm\]' "$USER_TEMPLATES"; then
    {
        echo
        echo "[templates.sddm]"
        echo "input_path = \"$NOCTALIA_DIR/templates/sddm-theme.conf\""
        echo "output_path = \"$RENDER_DIR/theme.conf\""
        echo "post_hook = \"cp -f $RENDER_DIR/theme.conf $SDDM_THEME_DIR/theme.conf\""
    } >> "$USER_TEMPLATES"
fi

# If a scheme has already been rendered, apply it right away.
if [[ -f "$RENDER_DIR/theme.conf" ]]; then
    cp -f "$RENDER_DIR/theme.conf" "$SDDM_THEME_DIR/theme.conf"
fi

# --- 5. Wallpapers ---

WALLPAPER_REPO="${WALLPAPER_REPO:-https://github.com/Saltyfunnel/Wallpapers.git}"
WALLPAPER_SRC="$HOME/.local/share/wallpapers"
WALLPAPER_DEST="$HOME/Pictures/Wallpapers"

echo "==> Wallpapers"
if [[ ! -d "$WALLPAPER_SRC/.git" ]]; then
    git clone --depth=1 "$WALLPAPER_REPO" "$WALLPAPER_SRC" || true
fi

if [[ -d "$WALLPAPER_SRC" ]]; then
    mkdir -p "$WALLPAPER_DEST"
    (
        cd "$WALLPAPER_SRC"
        find . -path ./.git -prune -o -type f \
            \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print0 \
            | xargs -0 -r cp --update=none --parents -t "$WALLPAPER_DEST"
    )
fi

# --- 6. Browser & Media ---

echo "==> Default browser (Zen)"
xdg-settings set default-web-browser zen.desktop 2>/dev/null || true

echo "==> Spotify + Spicetify"
if install_pkg spotify spicetify-cli; then
    sudo chmod a+wr /opt/spotify
    sudo chmod -R a+wr /opt/spotify/Apps

    mkdir -p "$XDG_CONFIG_HOME/spotify"
    [[ -e "$XDG_CONFIG_HOME/spotify/prefs" ]] || touch "$XDG_CONFIG_HOME/spotify/prefs"

    spicetify backup apply \
        || echo "    WARN: spicetify apply failed. Launch Spotify once, then run 'spicetify backup apply'."
else
    echo "    WARN: Spotify or Spicetify installation failed."
fi

# --- 7. Colloid-Dynamic icons (your fork) ---

echo "==> Colloid-Dynamic icons"
COLLOID_SRC="$HOME/.local/share/colloid-src"
if [[ ! -d "$COLLOID_SRC/.git" ]]; then
    git clone --depth=1 https://github.com/Saltyfunnel/colloid.git "$COLLOID_SRC" \
        || echo "    WARN: couldn't clone the Colloid repo; falling back to Papirus."
fi
if [[ -f "$COLLOID_SRC/install.sh" ]]; then
    mkdir -p "$HOME/.local/share/icons"
    (cd "$COLLOID_SRC" && bash ./install.sh -d "$HOME/.local/share/icons" -n Colloid-Dynamic -s default) \
        || echo "    WARN: Colloid install failed; falling back to Papirus."
fi

# --- 8. GTK / icon theme defaults + file manager ---

echo "==> GTK / icon theme defaults"
# These can fail from a TTY with no D-Bus session; if so, run them once after first login.
gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3' \
    || echo "    WARN: gsettings failed. After first login run the gsettings lines in this script."
if [[ -d "$HOME/.local/share/icons/Colloid-Dynamic-Dark" ]]; then
    ICON_THEME='Colloid-Dynamic-Dark'
else
    ICON_THEME='Papirus-Dark'
fi
gsettings set org.gnome.desktop.interface icon-theme "$ICON_THEME" || true
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
xdg-mime default dev.noctalia.luciole.desktop inode/directory || true

# --- 9. Services ---

echo "==> Enabling system services"
sudo systemctl enable --now NetworkManager
sudo systemctl enable --now bluetooth
sudo systemctl enable --now power-profiles-daemon
sudo systemctl enable sddm

# --- 10. Shell default ---

if [[ "$(getent passwd "$USER" | cut -d: -f7)" != "/usr/bin/fish" ]]; then
    echo "==> Setting fish as default shell"
    chsh -s /usr/bin/fish
fi

xdg-user-dirs-update

echo
echo "==> Installation complete! Reboot, select Hyprland in SDDM, and Noctalia starts with the session."
echo
echo "Existing configs were backed up to .bak and overwritten (run with OVERWRITE=0 to keep yours)."
echo
echo "Keybinds: Super+Return terminal, Super+Space launcher, Super+N control center, Super+comma Noctalia settings,"
echo "Super+F Luciole, Super+B Zen, Super+C Zed, Super+S Spotify, Super+I btop, Super+Q close, Super+Escape exit."
echo
echo "After first login:"
echo "  - Noctalia Settings -> Shell -> enable Screen Corners (size is the radius in px)"
echo "  - Noctalia Settings -> Color Scheme -> Templates: toggle on GTK and Qt, and under Advanced enable User templates (SDDM theme)"
echo "  - Change the wallpaper or scheme once so the SDDM login colours render"
echo "  - qt6ct: Color Scheme tab -> pick 'noctalia' -> Apply; Icon Theme tab -> Colloid-Dynamic-Dark (Papirus-Dark if Colloid failed)"
echo "  - Check Luciole and Zen window classes with 'hyprctl clients' if opacity rules don't apply"
