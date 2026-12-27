#!/bin/bash
# The default bar layout and its first-party widgets: workspace dots,
# caffeine, notifications bell/center, audio, network, and session.
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck disable=SC1091
source "$TEST_DIR/base-test.sh"

ROOT=$(cd -- "$TEST_DIR/../.." && pwd)

config="$ROOT/config/ubuntu/shell.json"

# Left: menu then workspaces.
jq -e '.bar.layout.left | map(.id) == ["ubuntu.menu","ubuntu.workspaces"]' \
  "$config" >/dev/null || fail "left bar layout is menu, workspaces"
pass "left bar layout is menu, workspaces"

# Center: indicators, clock, keyboard-layout, system-update.
jq -e '.bar.layout.center | map(.id) == ["ubuntu.indicators","ubuntu.clock","ubuntu.keyboard-layout","ubuntu.system-update"]' \
  "$config" >/dev/null || fail "center bar layout is indicators, clock, keyboard-layout, system-update"
pass "center bar layout is indicators, clock, keyboard-layout, system-update"

# Right: tray, caffeine, notifications, audio, network, session. StayAwake,
# bluetooth, monitor, and power are no longer in the default layout.
jq -e '.bar.layout.right | map(.id) == ["ubuntu.tray","ubuntu.caffeine","ubuntu.notifications","ubuntu.audio","ubuntu.network","ubuntu.session"]' \
  "$config" >/dev/null || fail "right bar layout is tray, caffeine, notifications, audio, network, session"
pass "right bar layout is tray, caffeine, notifications, audio, network, session"

for id in ubuntu.bluetooth ubuntu.monitor ubuntu.power; do
  if jq -e --arg id "$id" '.bar.layout | [.left[],.center[],.right[]] | map(.id) | index($id) != null' \
     "$config" | grep -q true; then
    fail "$id is still in the default bar layout"
  fi
done
pass "bluetooth, monitor, and power are not in the default layout"

# The StayAwake indicator and its schema option are gone.
if grep -q 'StayAwake' "$ROOT/shell/plugins/bar/widgets/Indicators.qml" \
   "$ROOT/shell/plugins/bar/widgets/Indicators.manifest.json"; then
  fail "StayAwake indicator still present"
fi
pass "StayAwake indicator removed from indicators widget and schema"

# New first-party widgets ship valid manifests with barWidget entry points.
manifest="$ROOT/shell/plugins/bar/widgets/Caffeine.manifest.json"
[[ -f $manifest ]] || fail "caffeine widget manifest exists"
entry=$(jq -r '.entryPoints.barWidget' "$manifest")
[[ -f "$ROOT/shell/plugins/bar/widgets/${entry}" ]] ||
  fail "caffeine widget entry point $entry exists"
pass "caffeine widget manifest and entry point exist"

notif="$ROOT/shell/plugins/notifications/manifest.json"
jq -e '(.kinds | index("bar-widget")) != null and .entryPoints.barWidget == "BarWidget.qml"' \
  "$notif" >/dev/null || fail "notifications plugin declares a bar-widget entry point"
pass "notifications plugin declares a bar-widget entry point"

[[ -f $ROOT/shell/plugins/notifications/BarWidget.qml ]] ||
  fail "notifications bar widget exists"
pass "notifications bar widget exists"

[[ -f $ROOT/shell/plugins/panels/session/Panel.qml ]] ||
  fail "session panel exists"
[[ -f $ROOT/shell/plugins/panels/session/manifest.json ]] ||
  fail "session panel manifest exists"
pass "session panel plugin exists"

grep -q '^import QtQuick.Layouts$' "$ROOT/shell/plugins/panels/session/Panel.qml" ||
  fail "session panel imports QtQuick.Layouts for its session rows"
grep -q 'RowLayout {' "$ROOT/shell/plugins/panels/session/Panel.qml" ||
  fail "session panel uses a RowLayout for its flexible row spacer"
grep -q 'implicitWidth: button.implicitWidth' "$ROOT/shell/plugins/panels/session/Panel.qml" ||
  fail "session bar widget reports its button width"
grep -q 'implicitHeight: button.implicitHeight' "$ROOT/shell/plugins/panels/session/Panel.qml" ||
  fail "session bar widget reports its button height"
pass "session panel imports QtQuick.Layouts for its session rows"

grep -q 'onHoveredChanged:' "$ROOT/shell/plugins/panels/session/Panel.qml" ||
  fail "session panel uses a supported HoverHandler signal"
if grep -Eq 'on(Entered|Exited):' "$ROOT/shell/plugins/panels/session/Panel.qml"; then
  fail "session panel does not use unsupported HoverHandler signals"
fi
pass "session panel uses a supported HoverHandler signal"

# The builtin fallback mirrors the default layout closely enough to boot.
grep -q 'ubuntu.caffeine' "$ROOT/shell/shell.qml" || fail "builtin fallback includes caffeine"
grep -q 'ubuntu.notifications' "$ROOT/shell/shell.qml" || fail "builtin fallback includes notifications"
pass "builtin fallback carries the new bar widgets"

# YaruIcon uses Qt 5 compatibility graphical effects for its SVG tint mask.
grep -q '^import Qt5Compat.GraphicalEffects$' "$ROOT/shell/Ui/YaruIcon.qml" ||
  fail "YaruIcon imports Qt5Compat graphical effects"
pass "YaruIcon imports Qt5Compat graphical effects"

grep -Fxq 'qml6-module-qt5compat-graphicaleffects' "$ROOT/install/ubuntu-base.packages" ||
  fail "base packages include Qt5Compat graphical effects for YaruIcon"
pass "base packages include Qt5Compat graphical effects for YaruIcon"
