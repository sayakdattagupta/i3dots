dotfiles for my vbox system running i3 on arch with xorg

DPI values have been manually adjusted to 150+ in certain areas due to scaling issues 

picom is set to xrender instead of glx

font used is [Fantasque Sans Mono](https://github.com/belluzj/fantasque-sans)

### prerequisites
i3<br>
polybar<br>
picom<br>
kitty<br>
feh<br>
rofi<br>
dunst<br>
ttf-fantasque-sans-mono (on arch)

### instructions
- install all dependancies and copy everything in this repository to `~/.config`
- mark polybar launch script as executable `chmod +x ~/.config/polybar/launch.sh`
- configure your `~/.xinitrc` or xsessions for a i3 startup (`exec i3`)
