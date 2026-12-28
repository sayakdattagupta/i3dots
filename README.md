dotfiles for my laptop running i3 on arch with xorg. everything (colours, fonts, gaps, scaling, wallpaper) is set from one file, `theme/theme.conf`, and `theme/apply.sh` generates the configs for every app from the templates in `theme/templates`. to use it in a virtualbox vm set `VBOX_RESIZE="vmsvga"` and `VBOX_CLIPBOARD="on"` in theme.conf.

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

optional: networkmanager (wi-fi menu), bluez-utils (bluetooth menu), xss-lock, dex, nm-applet, pavucontrol, xorg-xsetroot, neovim + xclip, sddm, fastfetch

### instructions
- install all dependencies and clone this repository
- run `./install.sh` (backs up your existing configs to `~/.config/theme-backup-<date>` first)
- configure your `~/.xinitrc` or xsessions for a i3 startup (`exec i3`) and log back in

### theming
- `alt+shift+t` opens a menu to change the palette, wallpaper, scale, animations and laptop settings
- or edit `~/.config/theme/theme.conf` and run `~/.config/theme/apply.sh`
- `FONT_SIZE` sets one text size for everything, including gtk apps and firefox (restart firefox to see it)
- palettes are in `theme/palettes`, copy one and change the colours to make your own
- `alt+shift+w` cycles through the wallpapers in `walls/`
- the login screen can be themed with `~/.config/theme/bin/sddm-install` (needs sudo)

### bar
- `BAR_MODULES` in theme.conf sets what is shown on the right and in which order (`cpu` and `filesystem` are also available)
- click the wi-fi name to switch, join or forget networks
- click the bluetooth symbol to connect, pair or forget devices, connected ones show their battery if they report it

### laptop menu
- click the battery, press `alt+shift+p` or the armoury crate key: power preset, refresh rate, night light, keyboard light and charge limit
- `alt+shift+n` opens the night light directly, its warmth slider previews live and also sets how warm auto gets, `NIGHT_START` and `NIGHT_END` in theme.conf set the hours for auto
- needs `redshift` for the night light

### power presets (asus laptops)
- run `~/.config/theme/bin/laptop-power-install` once (needs sudo). it replaces `power-profiles-daemon`, which would overwrite the settings
- battery saver, quiet, balanced and performance are fixed, pick `new preset` to make your own copy and edit it
- a preset sets the asus mode, cpu boost, cpu style (energy preference), cpu top speed, three watt limits and both fan curves. battery saver also drops the refresh rate and turns the keyboard light off, and puts both back afterwards
- limits stay within what the firmware allows, and fan curves below the firmware minimum (24% at 70 degrees, 29% at 80, 52% at 90, 78% at 100) are refused
- of the three watt limits the middle one matters most: under a long full load the laptop settles there
- your presets are plain files in `~/.config/laptop-presets`

### battery charge limit
- run `~/.config/theme/bin/charge-limit-install` once (needs sudo), it restores the limit at every boot
- click the battery in the bar and pick charge limit to change it, turn it off, or charge to 100% once
- or set `CHARGE_LIMIT` in theme.conf (`20` to `100`, or `off`) and run `apply.sh`

### keybinds
mod is alt, the rest are the i3 defaults plus:<br>
`mod+d` app launcher<br>
`mod+tab` window switcher<br>
`mod+escape` power menu<br>
`mod+shift+x` lock<br>
`mod+shift+g` toggle gaps<br>
`mod+minus` scratchpad<br>
`mod+grave` last notification
