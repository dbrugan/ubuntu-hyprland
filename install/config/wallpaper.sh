# Set the default desktop background to the Ubuntu 26.04 ISO wallpaper. The
# shell reads ~/.config/ubuntu/current/background, so creating the link during
# the install means the first login already starts with the default wallpaper.
wallpaper=/usr/share/backgrounds/warty-final-ubuntu.png

if [[ ! -f $wallpaper ]]; then
  echo "Ubuntu default wallpaper not found: $wallpaper" >&2
  exit 1
fi

ub-theme-bg-set "$wallpaper"
