#!/bin/bash
# The dock ships as a first-party service plugin, and its launcher tile must
# keep running the same command as the SUPER + SPACE binding.
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck disable=SC1091
source "$TEST_DIR/base-test.sh"

ROOT=$(cd -- "$TEST_DIR/../.." && pwd)

manifest="$ROOT/shell/plugins/dock/manifest.json"
entry="$ROOT/shell/plugins/dock/Dock.qml"
config="$ROOT/config/ubuntu/shell.json"
bindings="$ROOT/default/hypr/bindings/utilities.lua"

[[ -f $manifest ]] || fail "dock plugin ships a manifest"
jq -e '.id == "ubuntu.dock" and (.kinds | index("service")) and .entryPoints.service == "Dock.qml"' \
  "$manifest" >/dev/null || fail "dock manifest declares ubuntu.dock as a service"
[[ -f $ROOT/shell/plugins/dock/$(jq -r '.entryPoints.service' "$manifest") ]] ||
  fail "the dock service entry point exists"
pass "dock manifest declares ubuntu.dock as a service"

jq -e '.dock.apps | length > 0 and all(.[]; ((.name // "") | length > 0) and ((.cmd // "") | length > 0))' \
  "$config" >/dev/null || fail "dock config lists named apps with commands"
pass "dock config lists named apps with commands"

jq -e '.dock.apps | all(.[]; ((.glyph // "") | length > 0) or ((.icon // "") | length > 0))' \
  "$config" >/dev/null || fail "every dock app has a glyph or an icon"
pass "every dock app has a glyph or an icon"

grep -qF 'property var appLibrary' "$entry" &&
  grep -qF 'root.appLibrary.iconSource(icon)' "$entry" ||
  fail "the dock resolves icons through the shared AppLibrary index"
pass "the dock resolves icons through the shared AppLibrary index"

launcher_cmd=$(jq -r '.dock.apps | sort_by(.order) | .[0].cmd' "$config")
[[ $launcher_cmd == "ub menu summon apps" ]] ||
  fail "the first dock entry opens the apps launcher"
jq -e '.dock.apps | sort_by(.order) | .[0] | .action == true and .glyph == "\uf31b"' \
  "$config" >/dev/null || fail "the first dock entry is an action carrying the Ubuntu glyph"
pass "the first dock entry opens the apps launcher"

grep -qF "o.bind(\"SUPER + SPACE\", \"Launch apps\", \"$launcher_cmd\")" "$bindings" ||
  fail "the dock launcher matches the SUPER + SPACE binding"
pass "the dock launcher matches the SUPER + SPACE binding"

# The plugin carries a fallback copy of the shipped app list for a shell.json
# that predates the dock. Keep the two from drifting.
while IFS= read -r cmd; do
  grep -qF "cmd: \"$cmd\"" "$entry" || fail "Dock.qml fallback carries the config command: $cmd"
done < <(jq -r '.dock.apps[].cmd' "$config")
pass "Dock.qml fallback carries every shipped dock command"
