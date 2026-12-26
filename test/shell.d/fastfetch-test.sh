#!/bin/bash
# Fastfetch must report the real Ubuntu release, not the project as an OS.
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck disable=SC1091
source "$TEST_DIR/base-test.sh"

ROOT=$(cd -- "$TEST_DIR/../.." && pwd)
config="$ROOT/config/fastfetch/config.jsonc"

jq -e '[.modules[] | select(type == "object" and .type == "os")] | length == 1' \
  "$config" >/dev/null || fail "fastfetch reports the host OS through the built-in os module"
pass "fastfetch reports the host OS through the built-in os module"

if grep -q "Ubuntu Hyprland" "$config"; then
  fail "fastfetch does not brand the OS as Ubuntu Hyprland"
fi
pass "fastfetch does not brand the OS as Ubuntu Hyprland"
