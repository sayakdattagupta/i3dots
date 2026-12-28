# Shared by the bar menus. Expects THEME_DIR and title to be set.
icons=text; [[ -f $THEME_DIR/.state ]] && source "$THEME_DIR/.state"
source "$THEME_DIR/icons/$icons.sh"

keys=$(mktemp); trap 'rm -f "$keys"' EXIT

# A new message replaces the previous one from the same menu.
# While a popup is open it shows the message itself, a notification would cover it.
say() {
    if [[ -n ${POPUP_PID:-} ]] && kill -0 "$POPUP_PID" 2>/dev/null; then echo "$1"; return; fi
    notify-send -a theme -h "string:x-dunst-stack-tag:$title" "$title" "$1"
}

# For a menu opened from another one: the click that opened it is released outside the
# new, smaller window, which rofi would take as a click to close it.
submenu=(-no-click-to-exit)

# Producers call this for each row: emit <key> <text shown>
emit() { printf '%s\n' "$1" >> "$keys"; printf '%s\n' "$2"; }

# choose <prompt> <producer> [rofi args]: prints the key of the picked row.
# Rows show up as the producer emits them, so it can keep scanning while open.
choose() {
    local prompt=$1 producer=$2 i fd feeder; shift 2
    : > "$keys"
    exec {fd}< <("$producer"); feeder=$!
    # do not add -no-custom or -selected-row: rofi then only opens once the producer is done
    i=$(rofi -dmenu -i -format i -p "$prompt" \
        -theme-str 'window { width: 26em; } element-icon { enabled: false; }' "$@" <&"$fd")
    kill "$feeder" 2>/dev/null
    exec {fd}<&-
    [[ $i =~ ^[0-9]+$ ]] && sed -n "$(( i + 1 ))p" "$keys"
}

# ask <prompt> [rofi args]: prints the typed text
ask() {
    rofi -dmenu -p "$1" "${submenu[@]}" "${@:2}" </dev/null \
        -theme-str 'window { width: 26em; } listview { enabled: false; } entry { placeholder: ""; }'
}
