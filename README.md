dotfiles for my vbox system running i3 on arch with xorg. everything (colours, fonts, gaps, scaling, wallpaper) is set from one file, `theme/theme.conf`, and `theme/apply.sh` generates the configs for every app from the templates in `theme/templates`. for a non-vbox system set `VBOX_RESIZE="off"` and `VBOX_CLIPBOARD="off"` in theme.conf.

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
libnotify<br>
ttf-jetbrains-mono-nerd (on arch)

optional: xss-lock, dex, nm-applet, pavucontrol, xorg-xsetroot, neovim + xclip, sddm, fastfetch

### instructions
- install all dependencies and clone this repository
- run `./install.sh` (backs up your existing configs to `~/.config/theme-backup-<date>` first)
- configure your `~/.xinitrc` or xsessions for a i3 startup (`exec i3`) and log back in

### theming
- `alt+shift+t` opens a menu to change the palette, wallpaper, scale and animations
- or edit `~/.config/theme/theme.conf` and run `~/.config/theme/apply.sh`
- palettes are in `theme/palettes`, copy one and change the colours to make your own
- `alt+shift+w` cycles through the wallpapers in `walls/`
- the login screen can be themed with `~/.config/theme/bin/sddm-install` (needs sudo)

### keybinds
mod is alt, the rest are the i3 defaults plus:<br>
`mod+d` app launcher<br>
`mod+tab` window switcher<br>
`mod+escape` power menu<br>
`mod+shift+x` lock<br>
`mod+shift+g` toggle gaps<br>
`mod+minus` scratchpad<br>
`mod+grave` last notification
