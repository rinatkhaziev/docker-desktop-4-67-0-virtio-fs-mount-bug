#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

docker --host unix:///var/run/docker.sock compose \
  -f "$ROOT_DIR/compose.yml" \
  -p virtiofs-mount-repro \
  down -v --remove-orphans
