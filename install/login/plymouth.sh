# Select the stock Plymouth Spinner theme as the default boot splash.
#
# plymouth-theme-spinner ships spinner.plymouth, but its postinst only
# registers the bgrt alternative. Ubuntu 26.04's plymouth package no longer
# ships plymouth-set-default-theme, so register and select Spinner through
# the default.plymouth alternative that the initramfs hooks read.
theme_path="/usr/share/plymouth/themes/spinner/spinner.plymouth"

if [[ ! -f $theme_path ]]; then
  echo "Error: Plymouth Spinner theme not found at $theme_path (is plymouth-theme-spinner installed?)" >&2
  exit 1
fi

current_theme=$(update-alternatives --query default.plymouth 2>/dev/null | sed -n 's/^Value: //p')
sudo update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth "$theme_path" 200
if [[ $current_theme != "$theme_path" ]]; then
  sudo update-alternatives --set default.plymouth "$theme_path"
  sudo /usr/libexec/plymouth/plymouth-update-initrd
fi
