#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="$ROOT_DIR/compose.yml"
ARTIFACTS_DIR="$ROOT_DIR/artifacts"
ITERATIONS="${1:-30}"
PROJECT_NAME="virtiofs-mount-repro"

mkdir -p "$ARTIFACTS_DIR"
"$ROOT_DIR/scripts/prepare-fixture.sh"

compose() {
  docker --host unix:///var/run/docker.sock compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" "$@"
}

capture_failure() {
  local iter="$1"
  local detail="${2:-}"
  local outdir="$ARTIFACTS_DIR/fail-iter-${iter}-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$outdir"

  compose ps > "$outdir/compose-ps.txt" || true
  compose logs --no-color > "$outdir/compose-logs.txt" || true

  local app_cid
  app_cid="$(compose ps -q app 2>/dev/null || true)"
  if [[ -n "$app_cid" ]]; then
    docker --host unix:///var/run/docker.sock inspect "$app_cid" > "$outdir/app-inspect.json" || true
    docker --host unix:///var/run/docker.sock exec "$app_cid" sh -lc 'cat /proc/mounts | grep " /work" || true' > "$outdir/app-work-mounts.txt" 2>&1 || true
    docker --host unix:///var/run/docker.sock exec "$app_cid" sh -lc 'ls -la /work; ls -la /work/nested || true' > "$outdir/app-listing.txt" 2>&1 || true
  fi

  local seed_cid
  seed_cid="$(compose ps -q seed-volume 2>/dev/null || true)"
  if [[ -n "$seed_cid" ]]; then
    docker --host unix:///var/run/docker.sock inspect "$seed_cid" > "$outdir/seed-volume-inspect.json" || true
  fi

  docker --host unix:///var/run/docker.sock run --rm -v "${PROJECT_NAME}_nested:/v" alpine:3.20 \
    sh -lc 'ls -la /v; cat /v/.volume-sentinel' > "$outdir/volume-direct-check.txt" 2>&1 || true

  cat > "$outdir/failure-summary.txt" <<EOF
Iteration: $iter
Expected nested mount /work/nested and nested sentinel /work/nested/.volume-sentinel.
Details:
$detail
EOF

  echo "FAIL: iteration=$iter"
  echo "Captured artifacts in $outdir"
}

check_app() {
  local cid
  cid="$(compose ps -q app)"
  if [[ -z "$cid" ]]; then
    echo "service-not-found app"
    return 1
  fi

  docker --host unix:///var/run/docker.sock exec "$cid" sh -lc '
    set -eu
    fail=0

    check_file() {
      if [ ! -f "$1" ]; then
        echo "MISSING_FILE $1"
        fail=1
      fi
    }

    check_mount() {
      if ! grep -q " $1 " /proc/mounts; then
        echo "MISSING_MOUNT $1"
        fail=1
      fi
    }

    check_file /work/.root-sentinel
    check_file /work/nested/.volume-sentinel

    check_mount /work
    check_mount /work/nested

    if [ "$fail" -ne 0 ]; then
      echo "WORK_MOUNTS_BEGIN"
      grep " /work" /proc/mounts || true
      echo "WORK_MOUNTS_END"
      exit 1
    fi
  '
}

for iter in $(seq 1 "$ITERATIONS"); do
  echo "=== iteration $iter/$ITERATIONS ==="

  compose down -v --remove-orphans >/dev/null 2>&1 || true

  # Two-phase startup to mirror real-world init + app lifecycle.
  compose up -d --force-recreate seed-volume >/dev/null
  compose up -d --force-recreate app >/dev/null
  compose up -d app >/dev/null

  sleep 2

  app_check_output=""
  if ! app_check_output="$(check_app 2>&1)"; then
    echo "$app_check_output"
    capture_failure "$iter" "$app_check_output"
    exit 1
  fi

  echo "OK iteration $iter"
done

echo "PASS: no failure detected in $ITERATIONS iterations"
