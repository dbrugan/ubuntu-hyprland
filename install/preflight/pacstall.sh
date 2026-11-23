if [[ -n ${UBUNTU_ONLINE_INSTALL:-} ]]; then
  # pacstall is not in the Ubuntu archive; it ships its own installer
  if ub-cmd-missing pacstall; then
    sudo bash -c "$(curl -fsSL https://pacstall.dev/q/install)"
  fi

  # Our pacscripts (quickshell, and friends) live in our own pacstall repo.
  # The bootstrap above resets pacstallrepo, so add ours after it runs.
  # -A takes the repo root, because pacstall probes "<repo>/packagelist"; the
  # pacscripts themselves live in the repo's packages/ directory.
  if ! grep -q "dbrugan-pacstall-programs" /usr/share/pacstall/repo/pacstallrepo; then
    sudo pacstall -A https://github.com/dbrugan/dbrugan-pacstall-programs/tree/master
  fi
fi
