#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURE_DIR="$ROOT_DIR/fixture"

rm -rf "$FIXTURE_DIR/root" \
  "$FIXTURE_DIR/config" \
  "$FIXTURE_DIR/log" \
  "$FIXTURE_DIR/uploads" \
  "$FIXTURE_DIR/integrations-config"

mkdir -p "$FIXTURE_DIR/root/nested"

# Sentinel that always comes from parent bind mount.
printf 'parent-bind\n' > "$FIXTURE_DIR/root/.root-sentinel"

# Ensure parent bind path does not accidentally satisfy nested-volume checks.
rm -f "$FIXTURE_DIR/root/nested/.volume-sentinel"
