#!/bin/bash
# Nautilus uses the 64 px small-plus zoom level in icon/grid view.
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck disable=SC1091
source "$TEST_DIR/base-test.sh"

ROOT=$(cd -- "$TEST_DIR/../.." && pwd)

stub_bin=$(mktemp -d)
trap 'rm -rf "$stub_bin"' EXIT

cat >"$stub_bin/gsettings" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >>"$GSETTINGS_LOG"
EOF
chmod +x "$stub_bin/gsettings"

GSETTINGS_LOG="$stub_bin/calls" PATH="$stub_bin:$PATH" \
  bash "$ROOT/install/first-run/nautilus.sh"

grep -Fqx 'set org.gnome.nautilus.icon-view default-zoom-level small-plus' "$stub_bin/calls" ||
  fail "first-run sets Nautilus icon view to small-plus (64 px)"
pass "first-run sets Nautilus icon view to small-plus (64 px)"

grep -Fq 'bash "$UBUNTU_PATH/install/first-run/nautilus.sh"' "$ROOT/bin/ub-first-run" ||
  fail "ub-first-run invokes the Nautilus defaults script"
pass "ub-first-run invokes the Nautilus defaults script"
