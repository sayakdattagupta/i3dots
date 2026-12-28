#!/usr/bin/env bash
set -euo pipefail
SRC="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DEST="$HOME/.config"
BACKUP="$DEST/theme-backup-$(date +%Y%m%d-%H%M%S)"

mkdir -p "$BACKUP"
for p in i3 polybar dunst picom alacritty rofi walls theme x11 gtk-3.0/settings.ini gtk-4.0/settings.ini nvim fastfetch popup; do
    if [[ -e $DEST/$p ]]; then
        mkdir -p "$BACKUP/$(dirname "$p")"
        cp -a "$DEST/$p" "$BACKUP/$p"
    fi
done
[[ -f $HOME/.Xresources ]] && cp -a "$HOME/.Xresources" "$BACKUP/Xresources"
echo "backup: $BACKUP"

keep_conf=""
[[ -f $DEST/theme/theme.conf ]] && keep_conf=$(<"$DEST/theme/theme.conf")
mkdir -p "$DEST/theme" "$DEST/walls"
cp -a "$SRC/theme/." "$DEST/theme/"
rm -f "$DEST/theme/.state"
[[ -n $keep_conf && ${1:-} != --fresh ]] && printf '%s\n' "$keep_conf" > "$DEST/theme/theme.conf"
cp -an "$SRC/walls/." "$DEST/walls/"
mkdir -p "$DEST/nvim"
cp -an "$SRC/nvim/init.lua" "$DEST/nvim/"

"$DEST/theme/apply.sh"
[[ -n ${DISPLAY:-} ]] && i3-msg -t get_version >/dev/null 2>&1 && i3-msg -q restart || true
echo
echo "Installed and applied. Log out and back in once so autostarted programs"
echo "and the new DPI are picked up from a clean start."
echo "Restore the old setup any time with:  cp -a $BACKUP/. ~/.config/"
echo "Theme the login screen (SDDM, needs sudo):  ~/.config/theme/bin/sddm-install"
echo "Tap to click and touchpad speed (needs sudo):  ~/.config/theme/bin/touchpad-install"
echo "Enable the battery charge limit (once, needs sudo):  ~/.config/theme/bin/charge-limit-install"
echo "Enable the power presets (once, needs sudo):  ~/.config/theme/bin/laptop-power-install"
