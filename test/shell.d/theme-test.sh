#!/bin/bash
# Theme/plymouth command surface stays consistent with ~/.config/ubuntu paths.
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck disable=SC1091
source "$TEST_DIR/base-test.sh"

ROOT=$(cd -- "$TEST_DIR/../.." && pwd)
export PATH="$ROOT/bin:$PATH"

for cmd in ub-theme-set ub-theme-bg-set ub-plymouth-set ub-plymouth-set-by-theme ub-plymouth-reset; do
  [[ -x $ROOT/bin/$cmd ]] || fail "theme command exists and is executable: $cmd"
  pass "theme command exists and is executable: $cmd"
done

if ! "$ROOT/bin/ub" commands --json | jq -e 'all(.commands[]; select(.binary | test("^ub-(theme|plymouth)")) | .summary != "undocumented")' >/dev/null; then
  fail "theme/plymouth commands are documented in the dispatcher"
fi
pass "theme/plymouth commands are documented in the dispatcher"

config_paths=$(rg -o --no-filename '\.config/ubuntu/current[^"]*' "$ROOT/bin/ub-theme-set" "$ROOT/bin/ub-theme-bg-set" | sort -u)
[[ -n $config_paths ]] || fail "theme commands reference ~/.config/ubuntu/current"
pass "theme commands reference ~/.config/ubuntu/current"

if rg -qn 'mkinitcpio|limine-mkinitcpio' "$ROOT/bin/ub-plymouth-set" "$ROOT/bin/ub-plymouth-reset"; then
  fail "plymouth commands use Arch initramfs tooling instead of update-initramfs"
fi
pass "plymouth commands rebuild initramfs with update-initramfs"

if ! grep -qx ubuntu-wallpapers "$ROOT/install/ubuntu-base.packages"; then
  fail "base packages install ubuntu-wallpapers for the official Ubuntu wallpaper"
fi
pass "base packages install ubuntu-wallpapers for the official Ubuntu wallpaper"

# First login must select the dark orange Yaru icons and refresh their cache.
grep -Fqx 'gsettings set org.gnome.desktop.interface icon-theme "Yaru-dark"' \
  "$ROOT/install/first-run/gnome-theme.sh" ||
  fail "first-run selects the Yaru-dark orange icon theme"
pass "first-run selects the Yaru-dark orange icon theme"

if grep -Fq 'Yaru-blue' "$ROOT/install/first-run/gnome-theme.sh"; then
  fail "first-run does not select the blue Yaru icon theme"
fi
pass "first-run does not select the blue Yaru icon theme"

grep -Fqx 'sudo gtk-update-icon-cache /usr/share/icons/Yaru-dark' \
  "$ROOT/install/first-run/gnome-theme.sh" ||
  fail "first-run refreshes the Yaru-dark icon cache"
pass "first-run refreshes the Yaru-dark icon cache"

# Default Hyprland active borders use an Ubuntu orange gradient.
grep -Fqx 'local active_border_color = { colors = { "rgba(e95420ee)", "rgba(f08763ee)" }, angle = 45 }' \
  "$ROOT/default/hypr/looknfeel.lua" ||
  fail "default Hyprland active borders use the Ubuntu orange gradient"
pass "default Hyprland active borders use the Ubuntu orange gradient"

if grep -Eq '33ccffee|00ff99ee' "$ROOT/default/hypr/looknfeel.lua"; then
  fail "default Hyprland borders do not use the old blue/teal gradient"
fi
pass "default Hyprland borders do not use the old blue/teal gradient"

# Both shipped themes must render the template that the dock reads. A theme
# missing a [dock] token would otherwise leave a literal {{ }} in the rendered
# shell.toml rather than failing anywhere visible.
render_root=$(mktemp -d)
seed_home=$(mktemp -d)
stub_bin=$(mktemp -d)
refresh_home=""
refresh_home_custom=""
trap 'rm -rf "$render_root" "$seed_home" "$stub_bin"; [[ -z $refresh_home ]] || rm -rf "$refresh_home"; [[ -z $refresh_home_custom ]] || rm -rf "$refresh_home_custom"' EXIT

UBUNTU_PATH="$ROOT"
# shellcheck disable=SC1091
source "$ROOT/bin/ub-theme-render-shell"

for theme_dir in "$ROOT"/themes/*/; do
  theme=$(basename "$theme_dir")

  background="$theme_dir/backgrounds/0-ubuntu-26.04.png"
  [[ -L $background ]] || fail "theme ships the official wallpaper link: $theme"
  [[ $(readlink "$background") == /usr/share/backgrounds/warty-final-ubuntu.png ]] ||
    fail "theme links to the Ubuntu 26.04 default wallpaper: $theme"
  pass "theme links to the Ubuntu 26.04 default wallpaper: $theme"

  cp -R "$theme_dir" "$render_root/$theme"
  [[ -f $render_root/$theme/colors.toml ]] || fail "theme ships colors.toml: $theme"
  render_shell_toml "$render_root/$theme" || fail "theme renders shell.toml: $theme"

  rendered="$render_root/$theme/shell.toml"
  grep -q '^\[dock\]$' "$rendered" || fail "rendered shell.toml has a [dock] section: $theme"
  grep -Eq '^background[[:space:]]*=[[:space:]]*"#000000"$' "$rendered" ||
    fail "rendered bar uses the reference black panel: $theme"
  grep -Eq '^text[[:space:]]*=[[:space:]]*"#ffffff"$' "$rendered" ||
    fail "rendered bar uses the reference white foreground: $theme"
  grep -Eq '^size-horizontal[[:space:]]*=[[:space:]]*29$' "$rendered" ||
    fail "rendered bar uses the reference 29px height: $theme"
  grep -Eq '^hover-alpha[[:space:]]*=[[:space:]]*0\.17$' "$rendered" ||
    fail "rendered bar uses the reference hover opacity: $theme"
  grep -Eq '^pressed-alpha[[:space:]]*=[[:space:]]*0\.28$' "$rendered" ||
    fail "rendered bar uses the reference pressed opacity: $theme"
  pass "rendered bar carries the reference panel colors and states: $theme"
  if grep -q '{{' "$rendered"; then
    printf 'Unresolved template tokens in %s:\n' "$rendered" >&2
    grep -n '{{' "$rendered" >&2
    fail "rendered shell.toml leaves no unresolved tokens: $theme"
  fi
  pass "rendered shell.toml has a themed [dock] section: $theme"
done

# Re-running the config stage refreshes generated shell.toml in the active
# theme, but does not touch theme-owned shell.toml or the user override file.
refresh_home=$(mktemp -d)
refresh_home_custom=$(mktemp -d)
ipc_capture="$render_root/theme-refresh-ipc.txt"
mkdir -p "$refresh_home/.config/ubuntu/current/theme"
cp "$ROOT/themes/tokyo-night/colors.toml" "$refresh_home/.config/ubuntu/current/theme/colors.toml"
printf 'tokyo-night\n' >"$refresh_home/.config/ubuntu/current/theme.name"
printf '# old generated theme\n[bar]\nbackground = "#222222"\n' \
  >"$refresh_home/.config/ubuntu/current/theme/shell.toml"
mkdir -p "$refresh_home/.config/ubuntu"
printf '[bar]\nbackground = "#123456"\n' >"$refresh_home/.config/ubuntu/shell.toml"
cp "$refresh_home/.config/ubuntu/shell.toml" "$render_root/user-shell.toml"
cat >"$stub_bin/ub-shell" <<'EOF'
#!/bin/bash
printf '%s\n' "$@" >"$UBUNTU_TEST_CAPTURE"
EOF
chmod +x "$stub_bin/ub-shell"

PATH="$stub_bin:$ROOT/bin:$PATH" HOME="$refresh_home" UBUNTU_PATH="$ROOT" \
  UBUNTU_TEST_CAPTURE="$ipc_capture" bash -c 'source "$1"' _ \
    "$ROOT/install/config/refresh-shell-theme.sh" ||
  fail "config refresh updates the active generated shell theme"
grep -Eq '^background[[:space:]]*=[[:space:]]*"#000000"$' \
  "$refresh_home/.config/ubuntu/current/theme/shell.toml" ||
  fail "config refresh replaces stale generated bar background with black"
pass "config refresh replaces stale generated bar background with black"
cmp -s "$render_root/user-shell.toml" "$refresh_home/.config/ubuntu/shell.toml" ||
  fail "config refresh preserves the user shell.toml override"
pass "config refresh preserves the user shell.toml override"
mapfile -t refresh_ipc_args <"$ipc_capture"
[[ ${refresh_ipc_args[2]:-} == applyTheme && -n ${refresh_ipc_args[4]:-} ]] ||
  fail "config refresh applies the generated theme to the running shell"
printf '%s' "${refresh_ipc_args[4]}" | base64 -d >"$render_root/applied-shell.toml" ||
  fail "config refresh sends a decodable shell.toml payload"
grep -Eq '^background[[:space:]]*=[[:space:]]*"#000000"$' "$render_root/applied-shell.toml" ||
  fail "live shell payload has the refreshed black bar"
pass "config refresh applies the refreshed black bar to a running shell"

mkdir -p "$refresh_home_custom/.config/ubuntu/current/theme" \
  "$refresh_home_custom/.config/ubuntu/themes/tokyo-night"
printf 'tokyo-night\n' >"$refresh_home_custom/.config/ubuntu/current/theme.name"
printf '[bar]\nbackground = "#654321"\n' \
  >"$refresh_home_custom/.config/ubuntu/themes/tokyo-night/shell.toml"
cp "$refresh_home_custom/.config/ubuntu/themes/tokyo-night/shell.toml" \
  "$refresh_home_custom/.config/ubuntu/current/theme/shell.toml"
PATH="$stub_bin:$ROOT/bin:$PATH" HOME="$refresh_home_custom" UBUNTU_PATH="$ROOT" \
  UBUNTU_TEST_CAPTURE="$ipc_capture" bash -c 'source "$1"' _ \
    "$ROOT/install/config/refresh-shell-theme.sh" ||
  fail "config refresh leaves theme-owned shell.toml alone"
cmp -s "$refresh_home_custom/.config/ubuntu/themes/tokyo-night/shell.toml" \
  "$refresh_home_custom/.config/ubuntu/current/theme/shell.toml" ||
  fail "config refresh preserves theme-owned shell.toml"
pass "config refresh preserves theme-owned shell.toml"

grep -Fqx 'run_logged $UBUNTU_INSTALL/config/refresh-shell-theme.sh' "$ROOT/install/config/all.sh" ||
  fail "config install refreshes the active generated shell theme"
pass "config install refreshes the active generated shell theme"

# The installer must set the shell's background link before boot.sh returns,
# not defer it to first login. Stub ub-shell so the test never talks to a live
# shell instance.
grep -Fqx 'run_logged $UBUNTU_INSTALL/config/wallpaper.sh' "$ROOT/install/config/all.sh" ||
  fail "install config runs wallpaper.sh so the wallpaper is set when boot.sh finishes"
pass "install config runs wallpaper.sh so the wallpaper is set when boot.sh finishes"

printf '#!/bin/bash\nexit 0\n' >"$stub_bin/ub-shell"
chmod +x "$stub_bin/ub-shell"

PATH="$stub_bin:$ROOT/bin:$PATH" HOME="$seed_home" UBUNTU_PATH="$ROOT" \
  bash -c 'source "$1"' _ "$ROOT/install/config/wallpaper.sh" >/dev/null 2>&1 ||
  fail "wallpaper.sh sets the default background"
[[ $(readlink "$seed_home/.config/ubuntu/current/background") == /usr/share/backgrounds/warty-final-ubuntu.png ]] ||
  fail "wallpaper.sh links the official Ubuntu 26.04 wallpaper"
pass "wallpaper.sh links the official Ubuntu 26.04 wallpaper"
