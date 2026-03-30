# Docker Desktop 4.67.0: nested mount missing at runtime with VirtioFS (minimal repro)

## Summary

On Docker Desktop `4.67.0` (macOS arm64), a container with:
- parent bind mount `/work`
- nested named volume mount `/work/nested`

can start with only `/work` mounted at runtime.

`docker inspect` still shows `/work/nested` as a configured mount, but inside the running container `/proc/mounts` only lists `/work` and `/work/nested/.volume-sentinel` is missing.

## Environment

- Date observed: `2026-03-30`
- Host OS: macOS (darwin/arm64)
- Docker Desktop: `4.67.0 (222858)`
- Engine (server): `29.3.1`
- Docker Compose: `5.1.0`
- File sharing backend flags:
  - `UseVirtualizationFrameworkVirtioFS=True`
  - `UseGrpcfuse=True`

## Repro package

Files in this folder:
- `compose.yml`
- `scripts/prepare-fixture.sh`
- `scripts/run-loop.sh`
- `scripts/check-backend.sh`
- `scripts/cleanup.sh`

## Steps

```bash
./scripts/check-backend.sh
./scripts/run-loop.sh 1
```

## Expected

Inside `app` container:
- `/work/.root-sentinel` exists (parent bind)
- `/work/nested/.volume-sentinel` exists (nested volume)
- `/proc/mounts` contains both `/work` and `/work/nested`

## Actual

Failure on iteration `1`, with output similar to:

```text
MISSING_FILE /work/nested/.volume-sentinel
MISSING_MOUNT /work/nested
WORK_MOUNTS_BEGIN
/run/host_mark/Users /work fakeowner rw,nosuid,nodev,relatime,fakeowner 0 0
WORK_MOUNTS_END
```

At the same time, `app-inspect.json` still contains mount metadata for destination `/work/nested`.

## Artifacts

On failure, artifacts are written to:
- `artifacts/fail-iter-<N>-<timestamp>/`

Key files:
- `failure-summary.txt`
- `app-inspect.json`
- `app-work-mounts.txt`
- `app-listing.txt`
- `volume-direct-check.txt` (verifies the named volume still contains `.volume-sentinel` when mounted directly)

## Cleanup

```bash
./scripts/cleanup.sh
```
