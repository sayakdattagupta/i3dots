#!/usr/bin/env bash
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/polybar-launch.lock"
flock 9
killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.1; done

config="/home/sdg/.config/polybar/config.ini"
if command -v xrandr >/dev/null; then
    for m in $(polybar --list-monitors | cut -d: -f1); do
        MONITOR=$m polybar -q -c "$config" main 9>&- 2>>/tmp/polybar-$UID.log &
    done
else
    polybar -q -c "$config" main 9>&- 2>>/tmp/polybar-$UID.log &
fi
disown -a
sleep 0.3
