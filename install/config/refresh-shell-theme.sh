# Refresh the generated shell theme after repository updates. The active theme
# is copied under ~/.config/ubuntu/current, outside the repository, so a
# previously rendered shell.toml would otherwise keep old template values.
set -e

theme_name_path="$HOME/.config/ubuntu/current/theme.name"
current_theme_path="$HOME/.config/ubuntu/current/theme"

[[ -f $theme_name_path ]] || exit 0
IFS= read -r theme_name <"$theme_name_path" || true
[[ $theme_name =~ ^[a-z0-9][a-z0-9-]*$ ]] || exit 0

# Theme-owned shell.toml files are explicit customizations. Keep the active
# copy produced by ub-theme-set when either source theme supplies one.
if [[ -f $UBUNTU_PATH/themes/$theme_name/shell.toml ||
      -f $HOME/.config/ubuntu/themes/$theme_name/shell.toml ]]; then
  exit 0
fi

[[ -f $current_theme_path/colors.toml ]] || exit 0

render_dir=$(mktemp -d "$current_theme_path/.shell-theme.XXXXXX")
trap 'rm -rf "$render_dir"' EXIT
cp "$current_theme_path/colors.toml" "$render_dir/colors.toml"

# shellcheck source=/dev/null
source "$UBUNTU_PATH/bin/ub-theme-render-shell"
render_shell_toml "$render_dir" || exit 1
mv -f -- "$render_dir/shell.toml" "$current_theme_path/shell.toml"

# Repaint an already-running shell. Its user-level shell.toml remains the
# highest-priority layer and is deliberately not changed here.
colors_b64=$(base64 -w 0 "$current_theme_path/colors.toml")
shell_b64=$(base64 -w 0 "$current_theme_path/shell.toml")
ub-shell -q shell applyTheme "$colors_b64" "$shell_b64" || true
