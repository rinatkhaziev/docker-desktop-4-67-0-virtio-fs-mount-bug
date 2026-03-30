# Minimal VirtioFS Nested Mount Repro

Minimal setup:
- parent bind mount: `/work`
- one nested named volume mount: `/work/nested`

When the issue manifests, `docker inspect` still lists `/work/nested`, but inside the running container `/proc/mounts` only shows `/work` and `/work/nested/.volume-sentinel` is missing.

## Prereqs

- Docker Desktop on macOS
- Socket access at `/var/run/docker.sock`

## Check backend flags

```bash
./scripts/check-backend.sh
```

## Run repro

```bash
./scripts/run-loop.sh 1
```

`run-loop.sh` performs cold recreate cycles and checks from inside `app`:
- `/work/.root-sentinel` (parent bind)
- `/work/nested/.volume-sentinel` (nested volume)
- `/proc/mounts` includes both `/work` and `/work/nested`

On failure, artifacts are written to `artifacts/fail-iter-<N>-<timestamp>/`.

## Cleanup

```bash
./scripts/cleanup.sh
```
