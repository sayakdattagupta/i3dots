#!/usr/bin/env bash
set -euo pipefail

THEME_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
ROOT="$(dirname "$THEME_DIR")"
CONF="$THEME_DIR/theme.conf"
STATE="$THEME_DIR/.state"
RELOAD=1

case "${1:-}" in
    --no-reload) RELOAD=0 ;;
    --list) ls "$THEME_DIR/palettes" | sed 's/\.palette$//'; exit 0 ;;
    -h|--help) echo "usage: apply.sh [--no-reload | --list]"; exit 0 ;;
esac

die()  { echo "theme: $*" >&2; command -v notify-send >/dev/null && notify-send -u critical "Theme error" "$*" || true; exit 1; }
warn() { echo "theme: warning: $*" >&2; }

source "$CONF"
palette_file="$THEME_DIR/palettes/$PALETTE.palette"
[[ -f $palette_file ]] || die "palette '$PALETTE' not found (have: $(ls "$THEME_DIR/palettes" | sed 's/\.palette$//' | tr '\n' ' '))"
source "$palette_file"

px()    { awk -v v="$1" -v s="$SCALE" 'BEGIN { printf "%d", v * s + 0.5 }'; }
calc()  { awk "BEGIN { printf \"%s\", $1 }"; }
alpha() { awk -v o="$1" 'BEGIN { printf "%02x", o * 255 + 0.5 }'; }
font_families=$(fc-list : family | tr ',' '\n')
has_font() { grep -qxF -- "$1" <<< "$font_families"; }
on() { [[ ${1,,} == on || ${1,,} == yes || ${1,,} == true || $1 == 1 ]]; }

if ! has_font "$FONT"; then
    warn "font '$FONT' not installed, using '$FONT_FALLBACK'"
    [[ $TERM_FONT == "$FONT" ]] && TERM_FONT="$FONT_FALLBACK"
    FONT="$FONT_FALLBACK"
fi
has_font "$TERM_FONT" || TERM_FONT="$FONT"

symbols_font=""
for f in "Symbols Nerd Font" "Symbols Nerd Font Mono"; do
    if has_font "$f"; then symbols_font="$f"; break; fi
done
nerd_available=0
[[ $FONT == *"Nerd Font"* || -n $symbols_font ]] && nerd_available=1
if [[ $ICONS == auto ]]; then
    (( nerd_available )) && ICONS=nerd || ICONS=text
elif [[ $ICONS == nerd ]] && (( ! nerd_available )); then
    warn "ICONS=nerd but no Nerd Font is installed; icons will show as boxes"
fi
source "$THEME_DIR/icons/$ICONS.sh"

dpi=$(px 96)
gaps_inner_px=$(px "$GAPS_INNER")
gaps_outer_px=$(px "$GAPS_OUTER")
border_px=$(px "$BORDER")
radius_px=$(px "$RADIUS")
radius_small_px=$(px "$(calc "$RADIUS * 0.6")")
bar_height_px=$(px "$BAR_HEIGHT")
bar_pad_px=$(px 8)
mod_gap_px=$(px 9)
icon_gap_px=$(px 4)
ws_pad_px=$(px 7)
line_px=$(px 3)
cursor_size=$(px 24)

bar_rule_px=$(px "$BAR_BORDER")
if [[ $BAR_POSITION == bottom ]]; then
    bar_bottom=true;  bar_border_top=$bar_rule_px; bar_border_bottom=0
else
    bar_bottom=false; bar_border_top=0; bar_border_bottom=$bar_rule_px
fi
bar_size_px=$(( bar_height_px + bar_rule_px ))
bar_bg="#$(alpha "$BAR_OPACITY")${bg_alt#\#}"

font_y=$(px 2)
bar_fonts=""; i=0
for f in "$FONT" "$symbols_font" "Adwaita Mono" "Noto Sans Symbols 2"; do
    [[ -n $f ]] && has_font "$f" || continue
    bar_fonts+="font-$i = \"$f:size=$FONT_SIZE;$font_y\""$'\n'; i=$(( i + 1 ))
done

ic_clock_sp=""; [[ -n $ic_clock ]] && ic_clock_sp="$ic_clock  "
if [[ $ICONS == nerd ]]; then
    ic_rofi_drun=""; ic_rofi_run=""; ic_rofi_window=""
else
    ic_rofi_drun="apps"; ic_rofi_run="run"; ic_rofi_window="windows"
fi

if [[ $WS_STYLE == dots ]]; then
    ws_focused="$ic_ws_active"; ws_unfocused="$ic_ws_occupied"; ws_urgent="$ic_ws_occupied"
    ws_focused_fg='${colors.accent}'; ws_focused_bg='${colors.background}'; ws_focused_ul='${colors.background}'
else
    ws_focused="%index%"; ws_unfocused="%index%"; ws_urgent="%index%"
    ws_focused_fg='${colors.on-accent}'; ws_focused_bg='${colors.accent}'; ws_focused_ul='${colors.accent}'
fi

battery=""; adapter=""
for b in /sys/class/power_supply/BAT*; do
    if [[ -e $b ]]; then battery=$(basename "$b"); break; fi
done
for a in /sys/class/power_supply/{AC,ADP,ACAD}*; do
    if [[ -e $a ]]; then adapter=$(basename "$a"); break; fi
done
modules_right=""
for m in ${BAR_MODULES:-pulseaudio network bluetooth battery tray power}; do
    [[ $m == battery && -z $battery ]] && continue
    [[ $m == bluetooth && -z $(ls /sys/class/bluetooth 2>/dev/null) ]] && continue
    modules_right+="$m "
done
battery=${battery:-BAT0}; adapter=${adapter:-AC}
charge_limit=$("$THEME_DIR/bin/charge-limit" get)
battery_full_at=$(( charge_limit - 2 ))

dunst_offset_x=$(calc "int($GAPS_OUTER + $GAPS_INNER + 6)")
dunst_offset_y=$(calc "int($GAPS_OUTER + $GAPS_INNER + $BAR_HEIGHT + $BAR_BORDER + 6)")
[[ $BAR_POSITION == bottom ]] && dunst_origin=bottom-right || dunst_origin=top-right
dunst_alpha=""
rofi_alpha=""
font_size_rofi=$FONT_SIZE

float_max_w=$(px 1100); float_max_h=$(px 760)
dialog_w=$(px 720);     dialog_h=$(px 480)

picom_backend=$PICOM_BACKEND
on "$VSYNC" && vsync=true || vsync=false
on "$BLUR" && [[ $PICOM_BACKEND != xrender ]] && blur=true || blur=false
on "$BLUR" && [[ $PICOM_BACKEND == xrender ]] && warn "BLUR needs PICOM_BACKEND=glx; leaving blur off"
case $SHADOWS in
    hard) shadow=true; shadow_radius=0; shadow_offset=$(px 6); shadow_opacity=0.55 ;;
    soft|on) shadow=true; shadow_radius=$(px 12); shadow_offset=-$(px 12); shadow_opacity=0.35 ;;
    *)    shadow=false; shadow_radius=0; shadow_offset=0; shadow_opacity=0 ;;
esac
inactive_dim=$INACTIVE_DIM
if [[ $INACTIVE_DIM == 0 || $INACTIVE_DIM == 0.0 ]]; then
    picom_dim_rule=""
else
    picom_dim_rule="{ match = \"window_type = 'normal' && !focused\"; dim = $INACTIVE_DIM; },"
fi

use_picom=1
[[ $ANIMATIONS == off && $shadow == false && $blur == false && $INACTIVE_DIM == 0 \
   && $TERM_OPACITY == 1* && $BAR_OPACITY == 1* ]] && use_picom=0
(( use_picom )) && picom_exec="exec --no-startup-id picom --config $ROOT/picom/picom.conf" \
                || picom_exec=""

d() { calc "$1 * $ANIM_SPEED"; }
fading=false; fade_step=$(calc "0.12 / $ANIM_SPEED")
case $ANIMATIONS in
    appear) open='preset = "appear"; scale = 0.95;'; close='preset = "disappear"; scale = 0.95;' ;;
    slide)  open='preset = "slide-in"; direction = "down";'; close='preset = "slide-out"; direction = "down";' ;;
    fly)    open='preset = "fly-in"; direction = "up";'; close='preset = "fly-out"; direction = "down";' ;;
    fade|on) fading=true; open="" ;;
    *)      open="" ;;
esac
if [[ -n $open ]]; then
    picom_animations="animations = (
    { triggers = [ \"open\" ]; $open duration = $(d 0.15); },
    { triggers = [ \"close\" ]; $close duration = $(d 0.12); },
);"
else
    picom_animations="animations = ();"
fi

vbox_exec=""
case $VBOX_RESIZE in
    vmsvga)  vbox_exec="exec --no-startup-id VBoxClient --vmsvga" ;;
    display) vbox_exec="exec --no-startup-id VBoxClient --display" ;;
esac
on "$VBOX_CLIPBOARD" && vbox_exec+=$'\n'"exec --no-startup-id VBoxClient --clipboard"

(( dark )) && gtk_dark=1 || gtk_dark=0
(( dark )) && nvim_background=dark || nvim_background=light
gtk_font=$FONT
term_opacity=$TERM_OPACITY
mod=$MOD; terminal=$TERMINAL; scale=$SCALE
font=$FONT; font_size=$FONT_SIZE; term_font=$TERM_FONT; term_font_size=$TERM_FONT_SIZE
border=$BORDER; radius=$RADIUS
clock_format=$CLOCK_FORMAT; clock_format_alt=$CLOCK_FORMAT_ALT
on "$SMART_GAPS" && smart_gaps=on || smart_gaps=off
root=$ROOT

ansi() { printf '38;2;%d;%d;%d' "0x${1:1:2}" "0x${1:3:2}" "0x${1:5:2}"; }
ff_accent=$(ansi "$accent"); ff_accent2=$(ansi "$accent2"); ff_fg=$(ansi "$fg"); ff_muted=$(ansi "$muted")
ff_ok=$(ansi "$ok"); ff_warn=$(ansi "$warn"); ff_urgent=$(ansi "$urgent")
palette_name=$name

vars=(root scale dpi mod terminal font font_size font_size_rofi
      term_font term_font_size gtk_font gtk_dark nvim_background cursor_size
      bg bg_alt surface overlay fg fg_dim muted accent accent2 on_accent urgent warn ok
      color0 color1 color2 color3 color4 color5 color6 color7 color8 color9 color10
      color11 color12 color13 color14 color15
      border border_px radius radius_px radius_small_px picom_exec gaps_inner_px gaps_outer_px smart_gaps
      float_max_w float_max_h dialog_w dialog_h vbox_exec
      bar_bg bar_size_px bar_height_px bar_bottom bar_border_top bar_border_bottom bar_pad_px
      mod_gap_px icon_gap_px line_px bar_fonts modules_right battery adapter battery_full_at
      ws_focused ws_unfocused ws_urgent ws_focused_fg ws_focused_bg ws_focused_ul ws_pad_px
      clock_format clock_format_alt ic_clock_sp ic_rofi_drun ic_rofi_run ic_rofi_window
      dunst_origin dunst_offset_x dunst_offset_y dunst_alpha rofi_alpha term_opacity
      picom_backend vsync shadow shadow_radius shadow_offset shadow_opacity blur inactive_dim fading fade_step
      picom_animations picom_dim_rule
      ff_accent ff_accent2 ff_fg ff_muted ff_ok ff_warn ff_urgent palette_name)
while IFS= read -r v; do vars+=("$v"); done < <(grep -o '^ic_[a-z0-9_]*' "$THEME_DIR/icons/$ICONS.sh")
for v in "${vars[@]}"; do export "TPL_$v=${!v}"; done

render() {
    local tpl="$THEME_DIR/templates/$1" out="$ROOT/$2"
    mkdir -p "$(dirname "$out")"
    perl -pe 's/\{\{(\w+)\}\}/exists $ENV{"TPL_$1"} ? $ENV{"TPL_$1"} : die "undefined placeholder {{$1}} in $ARGV\n"/ge' \
        "$tpl" > "$out.tmp"
    mv "$out.tmp" "$out"
}

render i3.config            i3/config
render polybar.ini          polybar/config.ini
render polybar-launch.sh    polybar/launch.sh
render dunstrc              dunst/dunstrc
render picom.conf           picom/picom.conf
render alacritty.toml       alacritty/alacritty.toml
render rofi-config.rasi     rofi/config.rasi
render rofi-theme.rasi      rofi/theme.rasi
render Xresources           x11/Xresources
render gtk3-settings.ini    gtk-3.0/settings.ini
render gtk3-settings.ini    gtk-4.0/settings.ini
render nvim-colors.lua      nvim/colors/palette.lua
render fastfetch.jsonc      fastfetch/config.jsonc
render popup.json           popup/theme.json
render sddm-Main.qml        sddm/Main.qml
render sddm-theme.conf      sddm/theme.conf
render sddm-metadata.desktop sddm/metadata.desktop
chmod +x "$ROOT/polybar/launch.sh"

sddm_installed=/usr/share/sddm/themes/palette
if [[ -d $sddm_installed ]] && ! diff -rq "$ROOT/sddm" "$sddm_installed" >/dev/null 2>&1; then
    warn "login screen is out of date; run $THEME_DIR/bin/sddm-install"
fi

if [[ $ROOT == "$HOME/.config" ]]; then
    xres="$HOME/.Xresources"; touch "$xres"
    sed -i '/^! >>> theme/,/^! <<< theme/d; /^Xft\.dpi:/d' "$xres"
    printf '! >>> theme (managed by ~/.config/theme/apply.sh)\nXft.dpi: %s\nXcursor.size: %s\n! <<< theme\n' \
        "$dpi" "$cursor_size" >> "$xres"
    "$THEME_DIR/bin/charge-limit" sync || warn "could not set the charge limit"
    # the bar has its own Wi-Fi menu; nm-applet keeps running for password prompts, without its icon
    if [[ " $modules_right" == *" network "* ]] && command -v nm-applet >/dev/null; then
        gsettings set org.gnome.nm-applet show-applet false || true
    fi
fi

# Firefox already follows Xft.dpi for its scale and the GTK font for its interface, so only
# code text on web pages needs setting (12pt is 16px there; code is kept slightly smaller).
if [[ $ROOT == "$HOME/.config" ]]; then
    for prefs in "$HOME"/.config/mozilla/firefox/*/prefs.js "$HOME"/.mozilla/firefox/*/prefs.js; do
        [[ -f $prefs ]] || continue
        userjs="${prefs%/*}/user.js"; touch "$userjs"
        sed -i '/^\/\/ >>> theme/,/^\/\/ <<< theme/d' "$userjs"
        printf '// >>> theme (managed by ~/.config/theme/apply.sh)\nuser_pref("font.name.monospace.x-western", "%s");\nuser_pref("font.size.monospace.x-western", %s);\n// <<< theme\n' \
            "$TERM_FONT" "$(calc "int($FONT_SIZE * 7 / 6 + 0.5)")" >> "$userjs"
    done
fi

resolve_path() { [[ $1 == /* ]] && echo "$1" || echo "$ROOT/$1"; }
wall=$(resolve_path "$WALLPAPER")
if [[ -d $wall ]]; then
    wall=$(find "$wall" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | shuf -n1)
fi
[[ -f $wall ]] || warn "wallpaper '$WALLPAPER' not found"
printf 'wall=%q\nmode=%q\nbg=%q\ndpi=%q\nicons=%q\npalette=%q\n' \
    "$wall" "$WALLPAPER_MODE" "$bg" "$dpi" "$ICONS" "$PALETTE" > "$STATE.new"

prev_dpi=""; [[ -f $STATE ]] && prev_dpi=$(sed -n 's/^dpi=//p' "$STATE")
mv "$STATE.new" "$STATE"

echo "theme: rendered '$name' (scale $SCALE, dpi $dpi, font '$FONT', icons $ICONS) into $ROOT"

(( RELOAD )) || exit 0
[[ -n ${DISPLAY:-} ]] || exit 0
[[ $ROOT == "$HOME/.config" ]] || { echo "theme: not installed in ~/.config, skipping reload"; exit 0; }

xrdb -merge "$ROOT/x11/Xresources"
"$THEME_DIR/bin/wallpaper" restore || true

if i3-msg -t get_version >/dev/null 2>&1; then
    if [[ -n $prev_dpi && $prev_dpi != "$dpi" ]]; then
        i3-msg -q restart
    else
        i3-msg -q reload
    fi
    (sleep 0.5; i3-msg -q "[class=\".*\"] border pixel $border_px") &
fi
"$ROOT/polybar/launch.sh" >/dev/null 2>&1 &

if pgrep -x dunst >/dev/null; then
    killall -q dunst; while pgrep -x dunst >/dev/null; do sleep 0.05; done
fi
setsid -f dunst -conf "$ROOT/dunst/dunstrc" >/dev/null 2>&1

if pgrep -x picom >/dev/null; then
    killall -q picom; while pgrep -x picom >/dev/null; do sleep 0.05; done
fi
(( use_picom )) && setsid -f picom --config "$ROOT/picom/picom.conf" >/dev/null 2>&1

if command -v nvim >/dev/null; then
    while IFS= read -r sock; do
        timeout 2 nvim --server "$sock" --remote-expr \
            "execute(get(g:, 'colors_name', '') ==# 'palette' ? 'colorscheme palette' : '')" \
            >/dev/null 2>&1 &
    done < <(find "${XDG_RUNTIME_DIR:-/tmp}" -maxdepth 3 -type s -name 'nvim.*' 2>/dev/null)
fi

(sleep 0.6; notify-send -a theme "Theme applied" "$name  ·  scale $SCALE  ·  $FONT") &
