if [[ -n ${UBUNTU_ONLINE_INSTALL:-} ]]; then
  sudo apt-get update
  # curl and gnupg are tooling the later preflight stages call: pacstall.sh
  # fetches pacstall's bootstrap over the network, and mozilla.sh imports and
  # verifies the Mozilla signing key. Both are Priority: optional, so a
  # debootstrap base does not have them.
  ub-pkg-add build-essential software-properties-common curl gnupg

  # Third-party repositories for packages Ubuntu does not ship
  sudo add-apt-repository -y ppa:jdxcode/mise
  sudo add-apt-repository -y ppa:cppiber/hyprland

  sudo apt-get update

  # The cpiber PPA rebuilds the Hyprland stack under new package names that
  # ship the same file paths as the Ubuntu packages they supersede:
  #
  #   libhyprcursor1 -> /usr/lib/.../libhyprcursor.so.0  (libhyprcursor0)
  #   libudis86.1    -> /usr/lib/.../libudis86.so.0.0.0  (libudis86-0)
  #   hyprland-data  -> /usr/share/hypr/*.png            (hyprland 0.53)
  #
  # None of them declare Replaces, so dpkg aborts the unpack on the overwrite
  # and leaves every later apt call refusing to run. Remove the Ubuntu
  # packages in the same apt call as the install, so dpkg removes them before
  # unpacking the PPA equivalents. This has to happen before the upgrade
  # below, which is what trips over the conflict otherwise. The libs are also
  # installed alongside Ubuntu's hyprland, so they gate the whole migration.
  if ub-pkg-present libhyprcursor0 || ub-pkg-present libudis86-0; then
    sudo apt-get install -y \
      hyprland- libhyprcursor0- libudis86-0- \
      libhyprcursor1 libudis86.1 hyprland-data
    ub-pkg-add hyprland
  fi

  # Upgrade last, once the Hyprland stack can no longer conflict
  sudo apt-get upgrade -y
fi
