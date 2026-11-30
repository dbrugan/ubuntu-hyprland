# Install the Ubuntu plymouth boot splash as the default theme.
#
# The theme is removed before copying rather than copied over the top:
# `cp -r src dest/` makes dest a copy of src the first time, but nests
# src/ inside dest/ on every later run.
#
# Ubuntu 26.04's plymouth package no longer ships plymouth-set-default-theme,
# so register the theme in the default.plymouth alternative that the initramfs
# hooks read, then rebuild the initrd.
theme_path="/usr/share/plymouth/themes/ubuntu/ubuntu.plymouth"
current_theme=$(update-alternatives --query default.plymouth 2>/dev/null | sed -n 's/^Value: //p')
if [[ $current_theme != $theme_path ]]; then
  sudo rm -rf /usr/share/plymouth/themes/ubuntu
  sudo cp -r "$UBUNTU_PATH/default/plymouth" /usr/share/plymouth/themes/ubuntu
  sudo update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth "$theme_path" 100
  sudo update-alternatives --set default.plymouth "$theme_path"
  sudo /usr/libexec/plymouth/plymouth-update-initrd
fi
