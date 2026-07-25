dotfiles for my vbox system running i3 on arch with xorg. launch commands not necessary for a non-vbox startup have been commented in the i3 config in this repo.

font used is [Fantasque Sans Mono](https://github.com/belluzj/fantasque-sans)

### prerequisites
i3<br>
polybar<br>
picom<br>
alacritty<br>
feh<br>
rofi<br>
dunst<br>
ttf-fantasque-sans-mono (on arch)

### instructions
- install all dependancies and copy everything in this repository to `~/.config`
- mark polybar launch script as executable `chmod +x ~/.config/polybar/launch.sh`
- configure your `~/.xinitrc` or xsessions for a i3 startup (`exec i3`) 
