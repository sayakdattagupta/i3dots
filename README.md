dotfiles for my laptop running i3 on arch with xorg. everything (colours, fonts, gaps, scaling, wallpaper) is set from one file, `theme/theme.conf`, and `theme/apply.sh` generates the configs for every app from the templates in `theme/templates`. the configs in the other folders (`i3/`, `polybar/` and so on) are only an example of the output, `install.sh` does not use them. to use it in a virtualbox vm set `VBOX_RESIZE="vmsvga"` and `VBOX_CLIPBOARD="on"` in theme.conf.

font used is [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts) (falls back to [Fantasque Sans Mono](https://github.com/belluzj/fantasque-sans) if it isn't installed)

### prerequisites
i3<br>
polybar<br>
picom<br>
alacritty<br>
feh<br>
rofi<br>
dunst<br>
i3lock<br>
perl<br>
xorg-xrdb<br>
brightnessctl<br>
libnotify<br>
ttf-jetbrains-mono-nerd (on arch)

optional: networkmanager (wi-fi menu), bluez-utils (bluetooth menu), tk (sound, wi-fi, bluetooth and battery menus), redshift (night light), xorg-xset + xss-lock (sleep settings), xorg-xinput (touchpad and mouse speed in the menu), libpulse (volume keys and sound menu), dex, nm-applet, pavucontrol (mixer), xorg-xsetroot, neovim + xclip, sddm, fastfetch

### instructions
- install all dependencies and clone this repository
- run `./install.sh` (backs up your existing configs to `~/.config/theme-backup-<date>` first)
- configure your `~/.xinitrc` or xsessions for a i3 startup (`exec i3`) and log back in
- one time extras, each asks for your sudo password: `sddm-install` (login screen), `touchpad-install` (tap to click and touchpad speed), `charge-limit-install` (battery charge limit) and `laptop-power-install` (power presets), all in `~/.config/theme/bin`
- running `./install.sh` again updates everything but keeps your installed `theme.conf`. use `./install.sh --fresh` to replace that with the one from the repository too

### theming
- `alt+shift+t` opens a menu to change the palette, wallpaper, scale, animations and laptop settings
- or edit `~/.config/theme/theme.conf` and run `~/.config/theme/apply.sh`
- `FONT_SIZE` sets one text size for everything, including gtk apps and firefox (restart firefox to see it). the terminal has its own, `TERM_FONT_SIZE`
- palettes are in `theme/palettes`, copy one and change the colours to make your own
- `alt+shift+w` cycles through the wallpapers in `walls/`
- the login screen can be themed with `~/.config/theme/bin/sddm-install` (needs sudo)

### bar
- `BAR_MODULES` in theme.conf sets what is shown on the right and in which order (`cpu`, `memory` and `filesystem` are also available)
- click the volume for the sound menu: volume, microphone and app sliders, output and input devices, mute. middle click mutes, right click opens the mixer, scrolling changes the volume
- click the wi-fi name to switch, join or forget networks (`···` next to a saved one)
- click the bluetooth symbol to connect, pair or forget devices, connected ones show their battery if they report it
- click the battery for quick settings: brightness, night light, power preset, refresh rate, keyboard light and keep awake. right click it for the full laptop menu
- these are small windows made with `tk`. without it the wi-fi, bluetooth and battery menus use rofi and the volume opens the mixer

### laptop menu
- the top shows cpu, memory, storage, fans, power use and battery
- right click the battery, press `alt+shift+p` or the armoury crate key, or pick `all settings` in the quick settings: power preset, refresh rate, brightness, night light, keyboard light, graphics memory, touchpad and mouse speed, sleep and lid, and charge limit
- `alt+shift+n` opens the night light directly, its warmth slider previews live and also sets how warm auto gets, `NIGHT_START` and `NIGHT_END` in theme.conf set the hours for auto
- graphics memory sets how much ram an amd apu reserves for graphics, like the tuning tab in amd adrenalin. it asks for your sudo password, works after a reboot and is shared with windows. shut windows down fully before changing it, not hibernated

### sleep and lid
- in the laptop menu. screen off, sleep and what shutting the lid does are set separately for plugged in and on battery
- `lid opened` sets if you need your password after shutting the lid, `lock on` covers every other case
- `keep awake` stops the screen turning off and the idle sleep until you turn it off or restart
- playing sound holds off the idle sleep, and shutting the lid does nothing while an external screen is connected
- settings are in `~/.config/laptop-sleep.conf`. if something is off, look at `$XDG_RUNTIME_DIR/sleep-settings.log`

### power presets (asus laptops)
- run `~/.config/theme/bin/laptop-power-install` once (needs sudo). it replaces `power-profiles-daemon`, which would overwrite the settings
- battery saver, quiet, balanced and performance are fixed, pick `new preset` to make your own copy and edit it
- a preset sets the asus mode, cpu boost, cpu style (energy preference), cpu top speed, three watt limits and both fan curves. battery saver also drops the refresh rate and turns the keyboard light off, and puts both back afterwards
- limits stay within what the firmware allows, and fan curves below the firmware minimum (24% at 70 degrees, 29% at 80, 52% at 90, 78% at 100) are refused
- of the three watt limits the middle one matters most: under a long full load the laptop settles there
- your presets are plain files in `~/.config/laptop-presets`

### battery charge limit
- run `~/.config/theme/bin/charge-limit-install` once (needs sudo), it restores the limit at every boot
- open the laptop menu and pick charge limit to change it, turn it off, or charge to 100% once
- or set `CHARGE_LIMIT` in theme.conf (`20` to `100`, or `off`) and run `apply.sh`

### touchpad and mouse
- `~/.config/theme/bin/touchpad-install` turns on tap to click and sets the speed to `TOUCHPAD_SPEED` from theme.conf
- with `xorg-xinput` installed, touchpad and mouse speed can be changed live in the laptop menu. they are saved in theme.conf (`TOUCHPAD_SPEED`, `MOUSE_SPEED`, `-1` to `1`) and set again at login

### keybinds
mod is alt, the rest are the i3 defaults plus:<br>
`mod+d` app launcher<br>
`mod+tab` window switcher<br>
`mod+escape` power menu<br>
`mod+shift+x` lock<br>
`mod+shift+t` theme menu<br>
`mod+shift+w` next wallpaper<br>
`mod+shift+p` laptop menu<br>
`mod+shift+n` night light<br>
`mod+shift+g` toggle gaps<br>
`mod+minus` scratchpad<br>
`mod+grave` last notification
